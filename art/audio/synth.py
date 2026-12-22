"""Building blocks for all sounds of the game: oscillators, noise, filters, envelopes, room.

Everything is mono float at RATE unless it says otherwise. Results are reproducible: noise
comes from one seeded generator.
"""

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

RATE = 44100
random = np.random.default_rng(20261221)


def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def sine(freq, length, phase=0.0):
    """`freq` is a number or one value per sample."""
    steps = np.broadcast_to(freq, (int(length * RATE),))
    return np.sin(2 * np.pi * np.cumsum(steps) / RATE + phase)


def glide(start, end, length):
    return start * (end / start) ** (seconds(length) / length)


def noise(length):
    return random.standard_normal(int(length * RATE)) * 0.35


def band(sound, low=None, high=None, order=2):
    if low and high:
        sos = butter(order, [low, high], "bandpass", fs=RATE, output="sos")
    elif low:
        sos = butter(order, low, "highpass", fs=RATE, output="sos")
    else:
        sos = butter(order, high, "lowpass", fs=RATE, output="sos")
    return sosfilt(sos, sound)


def decay(sound, half_life, attack=0.002):
    t = np.arange(len(sound)) / RATE
    return sound * np.exp(-t * np.log(2) / half_life) * np.minimum(t / attack, 1.0)


def mix(*layers):
    """Adds (start in seconds, sound) pairs."""
    size = max(int(start * RATE) + len(sound) for start, sound in layers)
    out = np.zeros(size)
    for start, sound in layers:
        at = int(start * RATE)
        out[at : at + len(sound)] += sound
    return out


def bell(freq, length, half_life, partials=((1, 1.0), (2.76, 0.4), (5.4, 0.16), (8.9, 0.06))):
    """Struck metal bar: the partials of a real one, the high ones die first."""
    out = np.zeros(int(length * RATE))
    for ratio, level in partials:
        out += decay(sine(freq * ratio, length), half_life / ratio**0.6) * level
    return out


def room(sound, length=0.9, wet=0.25, bright=5000):
    """A plain hall: noise that dies away, stereo from two different ones."""
    tail = [band(decay(noise(length), length / 7), 180, bright) for _ in range(2)]
    padded = np.concatenate([sound, np.zeros(int(length * RATE))])
    sides = [padded + wet * fftconvolve(padded, side)[: len(padded)] * 0.12 for side in tail]
    return np.stack(sides, axis=1)


def seamless(sound, fade=1.0):
    """Makes a loop by blending its end into its beginning."""
    size = int(fade * RATE)
    ramp = np.linspace(0.0, 1.0, size)
    if sound.ndim == 2:
        ramp = ramp[:, None]
    head = sound[:size] * np.sqrt(ramp) + sound[-size:] * np.sqrt(1 - ramp)
    return np.concatenate([head, sound[size:-size]])
