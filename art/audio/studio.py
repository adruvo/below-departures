"""A small studio: plays the kit, puts it into a room, mixes and masters. No clock, no global random."""

import json
from functools import lru_cache

import numpy as np
import soundfile
from kit import BOOK, KIT, RATE
from measure import loudness
from numba import njit
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt


def gain(decibels):
    return 10 ** (decibels / 20)


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


class Dice:
    """One seeded source of chance for a piece; never the same take twice in a row."""

    def __init__(self, seed):
        self.random = np.random.default_rng(seed)
        self._last = {}

    def take(self, key, count):
        pick = int(self.random.integers(count))
        if count > 1 and self._last.get(key) == pick:
            pick = (pick + 1) % count
        self._last[key] = pick
        return pick


# ---- instruments


@lru_cache(None)
def _cents():
    book = json.loads(BOOK.read_text(encoding="utf-8"))["files"]
    return {name: entry["cents"] for name, entry in book.items()}


@lru_cache(None)
def _shelf(instrument):
    """What there is of an instrument: {velocity: {note: [names]}}"""
    shelf = {}
    for path in sorted((KIT / instrument).glob("*.flac")):
        note, velocity, _ = map(int, path.stem.split("_"))
        shelf.setdefault(velocity, {}).setdefault(note, []).append(path.stem)
    return shelf


@lru_cache(400)
def _recording(instrument, name):
    """Twice the rate, so that a shift in pitch stays clean."""
    sound, _ = soundfile.read(KIT / instrument / f"{name}.flac", always_2d=True)
    return resample_poly(sound, 2, 1, axis=0)


@njit(cache=False)
def _shift(sound, step, count):
    """Reads a sound with another speed, cubic interpolation."""
    out = np.zeros((count, sound.shape[1]))
    size = len(sound)
    for i in range(count):
        at = i * step
        k = int(at)
        f = at - k
        if k < 1 or k + 2 >= size:
            continue
        for side in range(sound.shape[1]):
            a, b, d, e = sound[k - 1, side], sound[k, side], sound[k + 1, side], sound[k + 2, side]
            out[i, side] = b + 0.5 * f * (d - a + f * (2 * a - 5 * b + 4 * d - e + f * (3 * (b - d) + e - a)))
    return out


def tone(instrument, note, seconds, dice, velocity=2, release=0.12):
    """One tone, let go after `seconds`."""
    shelf = _shelf(instrument)
    layer = shelf[min(shelf, key=lambda known: abs(known - velocity))]
    near = min(layer, key=lambda known: abs(known - note))
    names = layer[near]
    name = names[dice.take((instrument, near), len(names))]
    sound = _recording(instrument, name)
    step = 2 * 2 ** ((note - near - _cents()[f"{instrument}/{name}"] / 100) / 12)
    count = min(int((seconds + release) * RATE), int(len(sound) / step) - 2)
    # Nothing sounds below its own tone but rumble.
    sound = eq(_shift(sound, step, count), 0.62 * hertz(note))
    shape = np.ones(count)
    held = int(seconds * RATE)
    if held < count:
        shape[held:] = np.exp(-np.arange(count - held) / (release * RATE) * 4.6)
    fade = min(300, count)
    shape[-fade:] *= np.linspace(1, 0, fade)
    return sound * shape[:, None]


def hit(instrument, dice, seconds=None, pitch=0.0):
    """One stroke on a drum, `pitch` in half tones."""
    names = _shelf(instrument)[1][0]
    sound = _recording(instrument, names[dice.take(instrument, len(names))])
    step = 2 * 2 ** (pitch / 12)
    count = int(len(sound) / step) - 2
    if seconds:
        count = min(count, int(seconds * RATE))
    out = _shift(sound, step, count)
    fade = min(int(0.02 * RATE), count)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return out


# ---- filters and rooms


def eq(sound, low=None, high=None, order=2):
    """Takes away what is below `low` and above `high`."""
    if low:
        sound = sosfilt(butter(order, low, "highpass", fs=RATE, output="sos"), sound, axis=0)
    if high:
        sound = sosfilt(butter(order, high, "lowpass", fs=RATE, output="sos"), sound, axis=0)
    return sound


def bell_eq(sound, freq, decibels, width=1.0):
    """Lifts or lowers what is around one frequency."""
    amp = 10 ** (decibels / 40)
    turn = 2 * np.pi * freq / RATE
    alpha = np.sin(turn) / (2 * width)
    middle = -2 * np.cos(turn)
    first = 1 + alpha / amp
    above = [(1 + alpha * amp) / first, middle / first, (1 - alpha * amp) / first]
    below = [1, middle / first, (1 - alpha / amp) / first]
    return sosfilt(np.array([above + below]), sound, axis=0)


def room(seconds, seed, early=0.018, dark=0.55, low=140, bright=9000):
    """The answer of a room, out of noise in five bands: the high ones die first. A handful of early
    walls stands in front of it."""
    random = np.random.default_rng(seed)
    count = int(seconds * 1.3 * RATE)
    time = np.arange(count) / RATE
    out = np.zeros((count, 2))
    edges = (low, 400, 1200, 3000, 6000, bright)
    for i, band in enumerate(zip(edges[:-1], edges[1:])):
        noise = random.standard_normal((count, 2))
        sos = butter(2, band, "bandpass", fs=RATE, output="sos")
        out += sosfilt(sos, noise, axis=0) * np.exp(-6.9 * time / (seconds * dark ** (i * 0.5)))[:, None]
    out *= np.minimum(time / (early * 1.6), 1)[:, None] ** 1.5
    out /= np.sqrt((out**2).sum(0).mean())
    for wall in range(7):
        at = int((early * (0.4 + 0.55 * wall) + random.uniform(0, 0.006)) * RATE)
        out[at, wall % 2] += 0.22 * 0.8**wall
        out[at + int(0.0007 * RATE), 1 - wall % 2] += 0.12 * 0.8**wall
    return out


def wet(sound, answer):
    """The sound as the room gives it back."""
    return np.stack([fftconvolve(sound[:, side], answer[:, side])[: len(sound)] for side in (0, 1)], 1)


# ---- the master


@njit(cache=False)
def _follow(level, up, down):
    now = 0.0
    out = np.empty_like(level)
    for i in range(len(level)):
        value = level[i]
        now = value + (now - value) * (up if value > now else down)
        out[i] = now
    return out


def press(sound, threshold, ratio, attack=0.02, release=0.18):
    """A compressor for both sides together."""
    level = _follow(np.abs(sound).max(1), np.exp(-1 / (attack * RATE)), np.exp(-1 / (release * RATE)))
    over = np.maximum(20 * np.log10(level + 1e-9) - threshold, 0)
    return sound * gain(-over * (1 - 1 / ratio))[:, None]


def limit(sound, ceiling=-1.5):
    """No peak above the ceiling, also between two samples."""
    peak = np.abs(resample_poly(sound, 2, 1, axis=0)).max(1)
    peak = np.maximum(peak[::2], peak[1::2])[: len(sound)]
    need = np.minimum(gain(ceiling - 0.3) / np.maximum(peak, 1e-9), 1)
    width = int(0.004 * RATE)
    soft = uniform_filter1d(minimum_filter1d(need, 2 * width + 1), width)
    soft = 1 - _follow(1 - soft, 0.0, np.exp(-1 / (0.08 * RATE)))
    return sound * np.minimum(soft, need * 1.02)[:, None]


def to_lufs(sound, target):
    return sound * gain(target - loudness(sound, RATE))


# ---- playing together


# How long a tone may ring on into the next round, and how many samples a cut one needs to come up.
RINGS, EDGE = 8.0, 441


class Track:
    """One chair of the band: its place, and how much of it goes into the room."""

    def __init__(self, count, pan=0.0, send=-14.0, narrow=0.6, turn=0):
        self.sound = np.zeros((count, 2))
        self.pan, self.send, self.narrow = pan, send, narrow
        # Samples of one round of a loop, 0 for what is played once.
        self.turn = turn
        # Second and decibels of everything that was played, for who checks how it was played.
        self.strokes = []

    def add(self, at, sound, volume=0.0, pan=0.0):
        """Plays a sound from the second `at` on."""
        self.strokes.append((at, volume))
        start = int(round(at * RATE))
        if start < 0 and self.turn:
            # What comes in before the first beat is heard at the end of the round before.
            start += self.turn
        elif start < 0:
            sound = sound[-start:]
            edge = min(EDGE, len(sound))
            sound = np.concatenate([sound[:edge] * np.linspace(0, 1, edge)[:, None], sound[edge:]])
            start = 0
        sound = sound[: max(len(self.sound) - start, 0)]
        if not len(sound):
            return
        middle = sound.mean(1, keepdims=True)
        sound = middle + (sound - middle) * self.narrow
        angle = (np.clip(self.pan + pan, -1, 1) + 1) * np.pi / 4
        sides = np.array([np.cos(angle), np.sin(angle)]) * 1.414
        self.sound[start : start + len(sound)] += sound * sides * gain(volume)


class Score:
    """Pace and tracks of one piece: bars and beats in, seconds out. In a swing the second half of a beat comes
    later: 0.5 is straight, 0.66 a full triplet."""

    def __init__(self, tempo, beats, bars, seed, tail=6.0, swing=0.5, is_loop=True):
        self.beat = 60 / tempo
        self.beats = beats
        self.bars = bars
        self.swing = swing
        self.size = int(round(bars * beats * self.beat * RATE))
        # A long tone that begins just before the end needs room to ring as well.
        self.count = self.size + int((tail + (RINGS if is_loop else 0)) * RATE)
        self.is_loop = is_loop
        self.dice = Dice(seed)
        self.tracks = {}

    def track(self, name, **place):
        self.tracks[name] = Track(self.count, turn=self.size if self.is_loop else 0, **place)
        return self.tracks[name]

    def at(self, bar, beat, loose=0.006):
        """When a beat comes, played by people."""
        whole, half = divmod(beat, 1)
        half = half * 2 * self.swing if half <= 0.5 else 1 - (1 - half) * 2 * (1 - self.swing)
        return (bar * self.beats + whole + half) * self.beat + self.dice.random.normal(0, loose)

    def wrap(self, sound):
        """A loop: what rings after the last bar belongs to the first one of the next round."""
        out = sound[: self.size].copy()
        rest = sound[self.size :]
        out[: len(rest)] += rest
        return out
