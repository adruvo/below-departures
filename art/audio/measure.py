"""Ears made of numbers: loudness, peaks, clicks and bands of a sound. Nobody has to listen for a test."""

import os

for name in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS", "NUMBA_NUM_THREADS"):
    os.environ.setdefault(name, "2")

import warnings

import numpy as np
import pyloudnorm
import soundfile
from scipy.signal import resample_poly

# pyloudnorm warns about every sound that peaks above 0 dB while it is still being worked on.
warnings.filterwarnings("ignore", module="pyloudnorm")

BANDS = {
    "sub": (20, 60),
    "bass": (60, 250),
    "low mid": (250, 800),
    "mid": (800, 2500),
    "presence": (2500, 6000),
    "air": (6000, 16000),
}
# The shortest sound that has a loudness, in seconds.
SHORTEST = 0.45


def load(path):
    """Always two sides, whatever the file has."""
    sound, rate = soundfile.read(path, always_2d=True, dtype="float64")
    return (np.repeat(sound, 2, 1) if sound.shape[1] == 1 else sound[:, :2]), rate


def db(value):
    return 20 * np.log10(max(float(value), 1e-9))


def loudness(sound, rate):
    """Integrated loudness in LUFS."""
    missing = int(rate * SHORTEST) - len(sound)
    if missing > 0:
        sound = np.concatenate([sound, np.zeros((missing, 2))])
    return pyloudnorm.Meter(rate, block_size=0.4).integrated_loudness(sound)


def short_term(sound, rate, window=3.0, hop=1.0):
    """The loudness of every three seconds."""
    meter = pyloudnorm.Meter(rate)
    size = int(window * rate)
    starts = range(0, max(1, len(sound) - size), int(hop * rate))
    return np.array([meter.integrated_loudness(sound[start : start + size]) for start in starts])


def loudest_moment(sound, rate):
    """Loudness of the loudest 50 ms with the ear's weighting: how a short sound is levelled."""
    weighted = sound.copy()
    for stage in pyloudnorm.Meter(rate)._filters.values():
        weighted = np.stack([stage.apply_filter(weighted[:, side]) for side in (0, 1)], 1)
    width = int(0.05 * rate)
    power = np.convolve((weighted**2).sum(1), np.ones(width) / width, "full")
    return 10 * np.log10(power.max() + 1e-12) - 0.7


def true_peak(sound):
    return db(np.max(np.abs(resample_poly(sound, 4, 1, axis=0))))


def shares(sound, rate):
    """How much of the energy lies in each band, in dB of all."""
    middle = sound.mean(1)
    freqs = np.fft.rfftfreq(len(middle), 1 / rate)
    power = np.abs(np.fft.rfft(middle)) ** 2
    whole = power[(freqs > 20) & (freqs < 16000)].sum() + 1e-20
    return {
        name: 10 * np.log10(power[(freqs >= low) & (freqs < high)].sum() / whole + 1e-9)
        for name, (low, high) in BANDS.items()
    }


def fall(sound, rate):
    """How many dB the spectrum falls in an octave, from 125 Hz to 4 kHz. Records of sixty years: about 5."""
    middle = sound.mean(1)
    freqs = np.fft.rfftfreq(len(middle), 1 / rate)
    power = np.abs(np.fft.rfft(middle)) ** 2
    centres = (125, 250, 500, 1000, 2000, 4000)
    levels = [power[(freqs > c / 1.414) & (freqs < c * 1.414)].sum() / c for c in centres]
    return -np.polyfit(range(len(centres)), 10 * np.log10(np.array(levels) + 1e-12), 1)[0]


def ends(sound):
    """Level of the first and the last sample: a sound that starts or ends away from zero clicks."""
    return db(np.max(np.abs(sound[0]))), db(np.max(np.abs(sound[-1])))


def seam(sound, rate):
    """For loops: the jump over the seam against the usual step between two samples near it."""
    jump = np.max(np.abs(sound[0] - sound[-1]))
    near = np.concatenate([sound[-rate // 20 :], sound[: rate // 20]])
    return float(jump / (np.percentile(np.abs(np.diff(near, axis=0)), 99) + 1e-9))


def clicks(sound, rate):
    """Sudden jumps: the second difference far above what is usual around it."""
    bend = np.abs(np.diff(sound.mean(1), 2))
    width = int(rate * 0.01)
    usual = np.sqrt(np.convolve(bend**2, np.ones(width) / width, "same")) + 1e-6
    found = np.where((bend > 14 * usual) & (bend > 0.02))[0]
    return 0 if len(found) == 0 else int(1 + (np.diff(found) > rate * 0.02).sum())


def mono(sound):
    return np.repeat(sound.mean(1, keepdims=True), 2, 1)
