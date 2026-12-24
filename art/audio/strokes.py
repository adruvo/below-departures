"""What short sounds are made of, and how they get to the game: every sound in several takes, all of one loudness.

A file is written as loud as it can be, because vorbis loses the detail of quiet ones. How far the game has to
turn it down again stands in content/bank.
"""

import json
from collections import namedtuple
from pathlib import Path

import numpy as np
import pyloudnorm
from ogg import write_short
from studio import RATE, Dice, bell_eq, eq, gain, hit

BANK = Path(__file__).resolve().parents[2] / "content" / "bank"
# Highest peak in a file.
PEAK = 0.7
# How many takes there are, how loud the loudest 50 ms are for an ear (dB), how take number i is made, and the
# edge: chest below so many hertz is taken away and so many dB are added around 1500, because a laptop plays
# nothing below 250 Hz.
Sound = namedtuple("Sound", "takes level make edge", defaults=(None,))


def air(dice, seconds, low, high, shape, spread=0.5):
    """Something pushes air aside; `shape` is its swell from 0 to 1."""
    count = int(seconds * RATE)
    noise = dice.random.standard_normal((count, 2))
    middle = noise.mean(1, keepdims=True)
    return eq(middle + (noise - middle) * spread, low, high) * shape(np.linspace(0, 1, count))[:, None]


def motor(dice, seconds, start, end, shape, rough=0.3):
    """A small electric motor: teeth, not a sine. The teeth are partials that beat a little."""
    count = int(seconds * RATE)
    time = np.linspace(0, 1, count)
    phase = np.cumsum(start * (end / start) ** time) / RATE * 2 * np.pi
    teeth = ((1, 0.5), (2, 1), (3, 0.35), (5, 0.3), (8, 0.22), (11, 0.12))
    sound = sum(level * np.sin(partial * phase + dice.random.uniform(0, 6)) for partial, level in teeth)
    sound *= 1 + rough * np.sin(phase / 3.1)
    sound = sound + eq(dice.random.standard_normal((count, 1)), 900, 5000)[:, 0] * 0.25
    return np.repeat((sound * shape(time))[:, None], 2, 1) * 0.12


def bump(time):
    """Swells and is gone."""
    return np.sin(np.pi * time) ** 0.6


def mix(*parts):
    """Adds (second, sound, decibels) parts; the decibels may be left out."""
    out = np.zeros((max(int(part[0] * RATE) + len(part[1]) for part in parts), 2))
    for at, sound, *level in parts:
        start = int(at * RATE)
        out[start : start + len(sound)] += sound * gain(level[0] if level else 0)
    return out


def shut(sound, milliseconds=8):
    """No sound begins or ends away from zero."""
    sound = sound.copy()
    fade = min(int(milliseconds / 1000 * RATE), len(sound))
    sound[-fade:] *= np.linspace(1, 0, fade)[:, None]
    sound[:24] *= np.linspace(0, 1, 24)[:, None]
    return sound


def short(sound, seconds):
    """Damped by a hand after so many seconds."""
    sound = sound[: int(seconds * RATE)]
    time = np.arange(len(sound)) / RATE
    return shut(sound * np.minimum(1, np.exp(-(time - seconds * 0.4) / (seconds * 0.18)))[:, None], 6)


def tap(instrument, dice, seconds, pitch=0.0, low=None, high=None):
    """A damped stroke on a drum, coloured."""
    return eq(short(hit(instrument, dice, pitch=pitch), seconds), low, high)


def loudest(sound):
    """Loudness of the loudest 50 ms, weighted like an ear."""
    for stage in pyloudnorm.Meter(RATE)._filters.values():
        sound = np.stack([stage.apply_filter(sound[:, side]) for side in (0, 1)], 1)
    width = int(0.05 * RATE)
    energy = np.convolve((sound**2).sum(1), np.ones(width) / width, "full")
    return 10 * np.log10(energy.max() + 1e-12) - 0.7


def laptop_loses(sound):
    """How many dB of it a small loudspeaker does not play."""
    return loudest(sound) - loudest(eq(sound, 250, order=4))


def takes_of(name, sound):
    """All takes of a sound at the level at which the game plays them."""
    dice = Dice(sum(map(ord, name)))
    takes = []
    for index in range(sound.takes):
        take = sound.make(dice, index)
        if sound.edge:
            chest, lift = sound.edge
            take = bell_eq(eq(take, chest), 1500, lift, 0.45)
        take = shut(take)
        takes.append(take * gain(sound.level - loudest(take)))
    return takes


def keep(folder, name, takes):
    """Writes the takes with one gain for all of them; says what the game has to know."""
    peak = max(np.abs(take).max() for take in takes)
    for number, take in enumerate(takes, 1):
        write_short(f"{folder}/{name}_{number}", take * PEAK / peak)
    seconds = max(len(take) for take in takes) / RATE
    return {
        "takes": len(takes),
        "gain": round(float(20 * np.log10(peak / PEAK)), 2),
        "seconds": round(seconds, 2),
    }


def write_bank(folder, entries):
    """The list of what lies in a folder of assets/audio."""
    BANK.mkdir(parents=True, exist_ok=True)
    lines = ",\n".join(f"  {json.dumps(name)}: {json.dumps(entry)}" for name, entry in entries.items())
    (BANK / f"{folder}.json").write_bytes(("{\n" + lines + "\n}\n").encode("utf-8"))


def write_table(folder, table):
    entries = {}
    for name, sound in table.items():
        takes = takes_of(name, sound)
        entries[name] = keep(folder, name, takes)
        lost = max(laptop_loses(take) for take in takes)
        print(f"  {name:14} {len(takes)} takes, {entries[name]['seconds']:.2f} s, a laptop loses {lost:.1f} dB")
    write_bank(folder, entries)
