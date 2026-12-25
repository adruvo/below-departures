"""Makes the instruments out of the recordings: trimmed, tuned, without hiss, one loudness.

    python art/audio/kit.py

Writes <instrument>/<note>_<velocity>_<take>.flac and kit.json (how many cents each one is off) into a folder
outside of git. It is made again whenever this script, recordings.py or samples.json has changed.
"""

import hashlib
import json
import shutil
from pathlib import Path

import numpy as np
import soundfile
from fetch import FOLDER as RECORDINGS
from fetch import PINNED, pinned
from measure import load
from recordings import DRUMS, KNOWN_CENTS, PITCHED, files_of, note_of
from scipy.signal import istft, resample_poly, stft

HERE = Path(__file__).resolve().parent
KIT = HERE.parents[1] / "out" / "kit"
BOOK = KIT / "kit.json"
RATE = 44100
# Level of the first 0.35 s of everything, and the highest peak.
LEVEL, PEAK = 0.1, 0.89
# Played with a bow, a finger or air: they begin slowly and are as loud in the middle as at the start.
SLOW = ("vibes_bowed", "glass", "accordion", "harmonica", "recorder", "psaltery_bowed")
# Recorded too short for a long note: the steady part between these shares goes round, seams of so many seconds.
HELD, STEADY, SEAM = ("accordion",), (0.45, 0.88), 0.15
# A recording is not further off than this, or something else was measured.
MOST_CENTS = 58


def read(path):
    sound, rate = load(path)
    return sound if rate == RATE else resample_poly(sound, RATE // 100, rate // 100, axis=0)


def level(sound):
    return np.sqrt((sound[: min(len(sound), int(0.35 * RATE))] ** 2).mean())


def without_hiss(sound, strong=1.6, floor=0.08):
    """The colour of the hiss is measured where the tone has died, in the last 0.4 s, and taken away."""
    if len(sound) < 1.2 * RATE:
        return sound
    size = int(0.4 * RATE)
    tail = sound[-size:] if np.abs(sound[-size:]).max() > 1e-6 else sound[-3 * size : -2 * size]
    if np.sqrt((tail**2).mean()) > 0.06 * level(sound):
        # It still rings: nothing to measure.
        return sound
    out = np.zeros_like(sound)
    for side in (0, 1):
        spectrum = stft(sound[:, side], RATE, nperseg=2048, noverlap=1536)[2]
        noise = stft(tail[:, side], RATE, nperseg=2048, noverlap=1536)[2]
        hiss = np.sqrt((np.abs(noise) ** 2).mean(1))[:, None]
        gain = np.maximum(1 - (strong * hiss / (np.abs(spectrum) + 1e-12)) ** 2, floor**2) ** 0.5
        gain[:, 1:] = np.maximum(gain[:, 1:], gain[:, :-1] * 0.6)
        clean = istft(spectrum * gain, RATE, nperseg=2048, noverlap=1536)[1]
        length = min(len(clean), len(sound))
        out[:length, side] = clean[:length]
    # The stroke itself stays as it was recorded.
    edge = int(0.004 * RATE)
    onset = int(np.argmax(np.abs(sound).max(1) > 0.06 * np.abs(sound).max()))
    start = max(onset - edge, 0)
    out[start : onset + edge] = sound[start : onset + edge]
    return out


def trimmed(sound, seconds, is_slow=False):
    """From just before the stroke, with a soft end."""
    sound = sound - sound.mean(0)
    size = np.abs(sound).max(1)
    onset = int(np.argmax(size > size.max() * (0.02 if is_slow else 0.06)))
    start = max(onset - int(0.0015 * RATE), 0)
    sound = sound[start : start + int(seconds * RATE)].copy()
    fade = min(len(sound) // 3, int(0.25 * seconds * RATE))
    sound[-fade:] *= (np.cos(np.linspace(0, np.pi, fade)) * 0.5 + 0.5)[:, None]
    rise = int(0.001 * RATE)
    sound[:rise] *= np.linspace(0, 1, rise)[:, None]
    return sound


def held(sound, seconds):
    """A long breath out of a short one. Every round joins where the waves fit best."""
    first, last, seam = (int(value) for value in (STEADY[0] * len(sound), STEADY[1] * len(sound), SEAM * RATE))
    ramp = np.linspace(0, np.pi / 2, seam)[:, None]
    end = sound[last - seam : last]
    fits = np.correlate(sound[first : first + 3 * seam].mean(1), end.mean(1), "valid")
    first += int(np.argmax(fits))
    out = [sound[: last - seam]]
    while sum(map(len, out)) < seconds * RATE:
        joint = end * np.cos(ramp) ** 2 + sound[first : first + seam] * np.sin(ramp) ** 2
        out += [joint, sound[first + seam : last - seam]]
    return np.concatenate(out)


def cents_off(sound, note):
    """How far it is out of tune, measured where its first or second partial should be."""
    piece = sound.mean(1)[int(0.05 * RATE) : int(1.2 * RATE)]
    spectrum = np.abs(np.fft.rfft(piece * np.hanning(len(piece)), 2**19))
    freqs = np.fft.rfftfreq(2**19, 1 / RATE)
    strongest, cents = 0, 0
    for partial in (1, 2):
        wanted = 440 * 2 ** ((note - 69) / 12) * partial
        near = np.where((freqs > wanted * 2 ** (-0.6 / 12)) & (freqs < wanted * 2 ** (0.6 / 12)))[0]
        peak = near[np.argmax(spectrum[near])]
        if spectrum[peak] > strongest:
            strongest, cents = spectrum[peak], 1200 * np.log2(freqs[peak] / wanted)
    return cents if abs(cents) < MOST_CENTS else 0.0


def keep(book, instrument, name, sound, cents, source):
    folder = KIT / instrument
    folder.mkdir(parents=True, exist_ok=True)
    soundfile.write(folder / f"{name}.flac", sound, RATE, subtype="PCM_16")
    book[f"{instrument}/{name}"] = {"cents": cents, "source": source}


def cut_pitched(book, instrument, paths):
    takes = {}
    for path in files_of(instrument, paths):
        note, velocity = note_of(instrument, path)
        is_slow = instrument in SLOW
        seconds = PITCHED[instrument].seconds
        sound = without_hiss(read(RECORDINGS / path))
        sound = trimmed(held(sound, seconds + 1) if instrument in HELD else sound, seconds, is_slow)
        loud = np.sqrt((sound**2).mean()) if is_slow else level(sound)
        gain = min(LEVEL / loud, PEAK / np.abs(sound).max())
        take = takes[(note, velocity)] = takes.get((note, velocity), 0) + 1
        known = KNOWN_CENTS.get(instrument)
        cents = known[note] if known else round(float(cents_off(sound, note)), 1)
        keep(book, instrument, f"{note}_{velocity}_{take}", sound * gain, cents, path)


def cut_drum(book, instrument, paths):
    for take, path in enumerate(files_of(instrument, paths), 1):
        sound = trimmed(without_hiss(read(RECORDINGS / path)), DRUMS[instrument].seconds)
        sound *= min(LEVEL / level(sound), PEAK / np.abs(sound).max())
        keep(book, instrument, f"0_1_{take}", sound, 0, path)


def state():
    """Changes with everything the kit depends on."""
    parts = [PINNED, HERE / "recordings.py", HERE / "kit.py"]
    return hashlib.sha256(b"".join(part.read_bytes() for part in parts)).hexdigest()


def is_ready():
    return BOOK.exists() and json.loads(BOOK.read_text(encoding="utf-8"))["state"] == state()


def main():
    if KIT.exists():
        shutil.rmtree(KIT)
    book = {}
    paths = list(pinned())
    for instrument in PITCHED:
        cut_pitched(book, instrument, paths)
    for instrument in DRUMS:
        cut_drum(book, instrument, paths)
    BOOK.write_text(json.dumps({"state": state(), "files": book}, indent=0), encoding="utf-8")
    print(f"{len(book)} recordings cut into {len(PITCHED) + len(DRUMS)} instruments")


if __name__ == "__main__":
    main()
