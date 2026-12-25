"""Notes, chords and tunes as text, so that a piece can be read and checked before anybody plays it.

A tune is written in bars: "A4:1 G4:1 D5:2 | C5:3 -:1". The number says how many beats, "-" rests and "=" holds the
note before it. Chords are written like in any song book: "Fmaj9 | Dm7 | Gm9 | C13", one for each bar.
"""

import itertools
import re
from dataclasses import dataclass

from recordings import STEPS

OCTAVE = 12
# Of every kind of chord: the tones over the root that a player takes, the most telling first, and those that the
# machine may use, best first.
KINDS = {
    "": ((4, 0, 7), (4, 7, 0, 2)),
    "5": ((0, 7, 2), (7, 0, 2)),
    "add9": ((4, 2, 7, 0), (2, 4, 7, 0)),
    "6": ((4, 9, 7, 0), (9, 4, 7, 0)),
    "69": ((4, 9, 2, 7), (2, 9, 4, 7)),
    "maj7": ((4, 11, 7, 0), (11, 4, 7, 2)),
    "maj9": ((4, 11, 2, 7), (2, 11, 4, 7)),
    "maj7#11": ((4, 11, 6, 2), (6, 11, 4, 2)),
    "m": ((3, 0, 7), (3, 7, 0, 2)),
    "madd9": ((3, 2, 7, 0), (2, 3, 7, 0)),
    "m6": ((3, 9, 7, 0), (9, 3, 7, 0)),
    "m7": ((3, 10, 7, 0), (3, 10, 7, 0)),
    "m9": ((3, 10, 2, 7), (2, 10, 3, 7)),
    "m11": ((3, 10, 5, 7), (5, 10, 3, 7)),
    "m7b5": ((3, 6, 10, 0), (3, 10, 6, 0)),
    "mmaj7": ((3, 11, 7, 2), (3, 7, 2, 11)),
    "7": ((4, 10, 7, 0), (4, 10, 7, 0)),
    "9": ((4, 10, 2, 7), (4, 2, 10, 7)),
    "13": ((4, 10, 9, 2), (4, 9, 10, 2)),
    "7b9": ((4, 10, 1, 7), (4, 10, 7, 1)),
    "7#5": ((4, 10, 8, 2), (4, 8, 10, 2)),
    "7#11": ((4, 10, 6, 2), (4, 6, 10, 2)),
    "sus2": ((2, 7, 0), (2, 7, 0)),
    "sus4": ((5, 7, 0), (5, 7, 0)),
    "7sus": ((5, 10, 7, 0), (5, 10, 7, 0)),
    "9sus": ((5, 10, 2, 7), (5, 2, 10, 7)),
    "13sus": ((5, 10, 9, 2), (5, 9, 10, 2)),
    "dim7": ((0, 3, 6, 9), (3, 6, 9, 0)),
}
# Two tones of a voicing lie at least so far apart, low ones further, and one hand reaches so far.
CLOSE, CLOSE_LOW, LOW, REACH = 2, 4, 53, 17


@dataclass(frozen=True)
class Chord:
    name: str
    root: int
    bass: int
    tones: tuple
    machine: tuple

    def has(self, note):
        return note % OCTAVE in self.tones or note % OCTAVE == self.bass


def step_of(letter):
    """ "F#" and "Bb" as steps of the scale of twelve."""
    return (STEPS[letter[0]] + {"#": 1, "b": -1, "": 0}[letter[1:]]) % OCTAVE


def note(name):
    """ "C#5" as a number, C4 is 60."""
    letter, octave = re.fullmatch(r"([A-G][#b]?)(\d)", name).groups()
    number = STEPS[letter[0]] + {"#": 1, "b": -1, "": 0}[letter[1:]]
    return number + OCTAVE * (int(octave) + 1)


def notes(text):
    return tuple(note(name) for name in text.split())


def chord(name):
    symbol, _, bass = name.partition("/")
    letter, kind = re.fullmatch(r"([A-G][#b]?)(.*)", symbol).groups()
    root = step_of(letter)
    tones, machine = KINDS[kind]
    return Chord(
        name,
        root,
        step_of(bass) if bass else root,
        tuple((root + step) % OCTAVE for step in tones),
        tuple((root + step) % OCTAVE for step in machine),
    )


def chords(text):
    return [chord(name.strip()) for name in text.split("|")]


def tune(text, beats):
    """(bar, beat, beats, note) of every note. Bars that are not full are a mistake."""
    out = []
    for bar, words in enumerate(text.split("|")):
        at = 0.0
        for word in words.split():
            name, length = word.split(":")
            length = float(length)
            if name == "=":
                out[-1] = (*out[-1][:2], out[-1][2] + length, out[-1][3])
            elif name != "-":
                out.append((bar, at, length, note(name)))
            at += length
        if abs(at - beats) > 0.01:
            raise ValueError(f"bar {bar + 1} has {at:g} beats, not {beats}: {words}")
    return out


def near(tone, about):
    """The note with this name that lies next to another one."""
    above = (tone - about) % OCTAVE
    return about + (above if above <= OCTAVE // 2 else above - OCTAVE)


def low(tone, bottom):
    """The lowest note of this name that is not under the bottom."""
    return bottom + (tone - bottom) % OCTAVE


def voicing(of, before, bottom, top, count=4):
    """The notes one hand takes for a chord: as near as it can to those it holds, no mud, no clusters."""
    names = of.tones[:count]
    middle = (bottom + top) / 2
    places = [range(low(name, bottom), top + 1, OCTAVE) for name in names]
    best, least = None, None
    for hand in itertools.product(*places):
        hand = tuple(sorted(hand))
        gaps = [high - low_one for low_one, high in zip(hand, hand[1:])]
        if any(gap < (CLOSE_LOW if low_one < LOW else CLOSE) for gap, low_one in zip(gaps, hand)):
            continue
        if hand[-1] - hand[0] > REACH:
            continue
        move = sum(abs(one - other) for one, other in zip(hand, before)) if before else 0
        cost = move + 0.5 * abs(sum(hand) / len(hand) - middle)
        if least is None or cost < least:
            best, least = hand, cost
    if best is None:
        return voicing(of, before, bottom, top, count - 1)
    return best


def voicings(of, bottom, top, count=4):
    """One hand for every chord of a piece. The last one leads back to the first."""
    out, hand = [], None
    for name in of:
        hand = voicing(name, hand, bottom, top, count)
        out.append(hand)
    return out
