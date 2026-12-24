"""Plays a song: who sits where, what they play in which part, who has the tune.

A song is data, see pieces/. It is written with `theory`, played by `players` and mixed by `mixdown`.
"""

from dataclasses import dataclass, field
from typing import Callable

import numpy as np
import theory
from measure import fall, loudness
from mixdown import Piece, finish, stems, write_chart
from ogg import MUSIC, write, write_layers
from studio import RATE, Score, eq, tone

# A singer breathes: after a rest of so many beats a new phrase begins.
BREATH = 0.45
# Loudness of a phrase: it swells by so much, high notes and long ones gain, what is beside the beat loses, and
# no hand plays evenly.
SWELLS, HIGH, LONG, BESIDE, HAND = 3.0, 1.8, 0.8, 1.1, 1.3
# A small note before a long one: how long it lasts and how soft it is.
GRACE_SECONDS, GRACE_LEVEL = 0.075, -6.0

# How many dB the spectrum of a finished piece falls in an octave, how far the mixer may turn one broad knob for that,
# and what a dB on it does.
FALL, SHINES, TURNS = 4.9, (-5.0, 9.0), 0.17
MIXES, NEAR_ENOUGH = 3, 0.25


@dataclass
class Chair:
    """`loud` is how loud it is by itself in the finished mix, in LUFS: the mixer levels it."""

    loud: float
    player: object = None
    pan: float = 0.0
    send: float = -12.0
    narrow: float = 0.6
    colour: Callable = lambda sound: eq(sound, 60)


@dataclass
class Singer:
    """How somebody plays the tune. `down` half tones lower, `grace` is how often a small note leads into a long one."""

    instrument: str
    down: int = 0
    velocity: int = 2
    release: float = 0.2
    legato: float = 0.15
    grace: float = 0.0
    late: float = 0.008
    soft: float = 0.0


@dataclass
class Part:
    """Some bars of a song. `who` has the tune, `solos` gives tunes of their own to more of them, `out` are the chairs that listen, `feel` picks other patterns,
    `swell` makes everybody louder or softer, `early` is how often a note of the tune comes before its beat."""

    chords: str
    tune: str = ""
    who: tuple = ()
    out: tuple = ()
    feel: str = ""
    swell: float = 0.0
    early: float = 0.0
    solos: dict = field(default_factory=dict)


@dataclass
class Bar:
    number: int
    part: Part
    index: int
    chord: theory.Chord
    follows: theory.Chord
    is_last: bool


@dataclass
class Song:
    piece: Piece
    scale: str
    chairs: dict
    singers: dict
    layers: dict
    parts: list
    room: dict
    lufs: float = -20.5
    fall: float = FALL
    swing: float = 0.5
    tail: float = 7.0
    # A piece that is played once and ends, so many seconds long. 0 is a loop in layers.
    once: float = 0.0
    bars: list = field(init=False)

    def __post_init__(self):
        everywhere = [(part, index, name) for part in self.parts for index, name in enumerate(theory.chords(part.chords))]
        sizes = [len(theory.chords(part.chords)) for part in self.parts for _ in theory.chords(part.chords)]
        self.bars = [
            Bar(number, part, index, name, everywhere[(number + 1) % len(everywhere)][2], index == sizes[number] - 1)
            for number, (part, index, name) in enumerate(everywhere)
        ]

    def steps(self):
        """The scale of the song as steps of twelve."""
        return tuple(theory.step_of(name) for name in self.scale.split())

    def tunes(self):
        """(first bar, part, who sings, notes) for every tune of every part."""
        first = 0
        for part in self.parts:
            if part.tune:
                yield first, part, part.who, theory.tune(part.tune, self.piece.beats)
            for name, text in part.solos.items():
                yield first, part, (name,), theory.tune(text, self.piece.beats)
            first += len(theory.chords(part.chords))


class Band:
    def __init__(self, song, seed):
        self.song = song
        piece = song.piece
        self.score = Score(piece.tempo, piece.beats, len(song.bars), seed, song.tail, song.swing, not song.once)
        self.dice, self.random = self.score.dice, self.score.dice.random
        self._hands = {}
        for name, chair in song.chairs.items():
            self.score.track(name, pan=chair.pan, send=chair.send, narrow=chair.narrow)

    def hand(self, number, bottom, top, count):
        """The voicing of a bar for whoever plays between these notes."""
        key = (bottom, top, count)
        if key not in self._hands:
            self._hands[key] = theory.voicings([bar.chord for bar in self.song.bars], bottom, top, count)
        return self._hands[key][number]

    def ladder(self, number, bottom, top):
        """All tones of the chord of a bar between two notes, from low to high."""
        return [note for note in range(bottom, top + 1) if note % theory.OCTAVE in self.song.bars[number].chord.tones]

    def play(self):
        for bar in self.song.bars:
            for name, chair in self.song.chairs.items():
                if chair.player and name not in bar.part.out:
                    chair.player.play(self, name, bar)
        for first, part, who, notes in self.song.tunes():
            for name in who:
                self.sing(name, self.song.singers[name], first, part, notes)
        return self.score

    def sing(self, chair, singer, first, part, notes):
        """Plays a tune from a bar on."""
        beats = self.song.piece.beats
        track = self.score.tracks[chair]
        for phrase in phrases(notes, beats):
            middle = np.mean([note for *_, note in phrase])
            for index, (bar, beat, length, note) in enumerate(phrase):
                level = SWELLS * np.sin(np.pi * (index + 0.7) / (len(phrase) + 0.4)) - SWELLS / 2
                level += HIGH * (note - middle) / theory.OCTAVE + LONG * (length >= 1.9) - BESIDE * (beat % 1 > 0)
                level += part.swell - singer.soft + self.random.normal(0, HAND)
                if part.early and index and beat % 1 == 0 and phrase[index - 1][2] >= 1:
                    early = 0.5 if self.random.random() < part.early else 0
                    beat, length = beat - early, length + early
                bar_at, beat_at = (bar, beat) if beat >= 0 else (bar - 1, beat + beats)
                start = self.score.at(first + bar_at, beat_at, 0.009) + singer.late
                seconds = (length + singer.legato) * self.score.beat
                if singer.grace and length >= 0.9 and self.random.random() < singer.grace:
                    small = self._neighbour(note) - singer.down
                    sound = tone(singer.instrument, small, GRACE_SECONDS, self.dice, 1, 0.05)
                    track.add(start - GRACE_SECONDS, sound, level + GRACE_LEVEL)
                sound = tone(singer.instrument, note - singer.down, seconds, self.dice, singer.velocity, singer.release)
                track.add(start, sound, level)

    def _neighbour(self, note):
        """The next note of the scale, from above or from below."""
        step = 1 if self.random.random() < 0.5 else -1
        small = note + step
        while small % theory.OCTAVE not in self.song.steps():
            small += step
        return small


def phrases(notes, beats):
    """Cuts a tune where the singer breathes."""
    out, end = [], None
    for bar, beat, length, note in notes:
        start = bar * beats + beat
        if end is None or start - end > BREATH:
            out.append([])
        out[-1].append((bar, beat, length, note))
        end = start + length
    return out


def balanced(song, score):
    """Decibels for every chair, so that each is as loud as the song wants it."""
    levels = {}
    for name, chair in song.chairs.items():
        heard = loudness(chair.colour(score.tracks[name].sound), RATE)
        levels[name] = chair.loud - heard if np.isfinite(heard) else 0.0
    return levels


def mixed(song, seed=1):
    """The layers of a song, ready for the game, or the one sound of a song that ends. The mixer listens and turns
    the brightness until it is right."""
    score = Band(song, seed).play()
    colours = {name: chair.colour for name, chair in song.chairs.items()}
    levels, shine = balanced(song, score), 2.0
    for _ in range(MIXES):
        if song.once:
            layers = {"": finish(score, levels, colours, song.room, song.lufs, song.once, shine)}
        else:
            layers = stems(score, song.layers, levels, colours, song.room, song.lufs, shine)
        off = fall(sum(layers.values()), RATE) - song.fall
        if abs(off) < NEAR_ENOUGH:
            break
        shine = float(np.clip(shine + off / TURNS, *SHINES))
    return layers


def make(song, seed=1):
    layers = mixed(song, seed)
    if song.once:
        write(f"music/{song.piece.name}", layers[""], MUSIC)
        return
    write_layers(song.piece.name, layers)
    chart = [(bar.chord.name, bar.chord.bass, list(bar.chord.machine)) for bar in song.bars]
    write_chart(song.piece, song.layers, chart)
