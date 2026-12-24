"""Aurora North, day: "Lights Under the Ice", E dorian, 72 beats a minute, 36 bars, loops.

python art/audio/aurora.py [seed]      another seed is another take of the same piece
"""

import sys

import numpy as np
from mixdown import Piece, stems, write_chart
from ogg import write_layers
from studio import RATE, Score, bell_eq, eq, hertz, hit, tone

PIECE = Piece(
    "lights_under_the_ice",
    "Lights Under the Ice",
    tempo=72,
    beats=4,
    steps=4,
    masks=("x.....x.........", "x..x..x.........", "x..x..x.x.x...x."),
    gong=(72, 71, 78, 76),
)
# Bass, voicing, and the tones the machine may use, best first.
CHORDS = {
    "Cmaj7#11": (36, [59, 64, 66, 71], [6, 11, 4, 7]),
    "Em9": (40, [59, 62, 66, 67], [6, 11, 7, 2, 4]),
    "G6": (43, [59, 62, 64, 69], [2, 11, 4, 7, 9]),
    "D/F#": (42, [57, 62, 66, 69], [2, 6, 9]),
    "Cmaj9": (36, [59, 62, 64, 67], [11, 2, 4, 7]),
    "Am9": (45, [59, 60, 64, 67], [0, 11, 4, 7, 9]),
    "Bm7": (47, [57, 62, 66, 69], [2, 6, 9, 11]),
    "Emadd9": (40, [59, 64, 66, 71], [6, 11, 4, 7]),
    "A/E": (40, [57, 61, 64, 69], [1, 4, 9]),
    "B7sus": (47, [57, 59, 64, 66], [4, 9, 6, 11]),
    "Fmaj7#11": (41, [57, 60, 64, 71], [11, 4, 9, 0]),
}
A = ["Cmaj7#11", "Em9", "G6", "D/F#", "Cmaj9", "Am9", "Bm7", "Emadd9"]
B = ["Am9", "Bm7", "Cmaj9", "G6", "Am9", "D/F#", "Fmaj7#11", "B7sus"]
ICE = ["Emadd9", "A/E", "Emadd9", "A/E"]
FORM = [
    ("ice", ICE),
    ("a1", A),
    ("b1", B),
    ("a2", A),
    ("still", ["Cmaj7#11", "Em9", "Fmaj7#11", "B7sus"]),
    ("out", ICE),
]
BARS = [(part, index, chord) for part, chords in FORM for index, chord in enumerate(chords)]
# The same tune as everywhere, 6 5 2 1, here cold: C B F# E.
TUNE_A = [
    (0, 0, 1, 72),
    (0, 1, 1, 71),
    (0, 2, 2, 78),
    (1, 0, 3.6, 76),
    (2, 0, 1, 74),
    (2, 1, 1, 71),
    (2, 2, 2, 81),
    (3, 0, 2.5, 78),
    (3, 2.5, 1.4, 74),
    (4, 0, 1, 79),
    (4, 1, 1, 78),
    (4, 2, 1.9, 83),
    (5, 0, 1.5, 83),
    (5, 1.5, 0.5, 81),
    (5, 2, 1.9, 76),
    (6, 0, 1, 78),
    (6, 1, 1, 74),
    (6, 2, 1.9, 71),
    (7, 0, 3.8, 76),
]
TUNE_B = [
    (0, 1, 1, 76),
    (0, 2, 2, 72),
    (1, 1, 1, 78),
    (1, 2, 2, 74),
    (2, 1, 1, 79),
    (2, 2, 1, 78),
    (2, 3, 1, 74),
    (3, 0, 3.5, 71),
    (4, 1, 1, 83),
    (4, 2, 2, 79),
    (5, 0, 1.5, 78),
    (5, 1.5, 2, 81),
    (6, 0, 1.5, 76),
    (6, 1.5, 2.2, 83),
    (7, 0, 3.8, 81),
]
TUNE_STILL = TUNE_A[:3] + [(1, 0, 3.8, 76)]
TUNES = {"a1": TUNE_A, "a2": TUNE_A, "b1": TUNE_B, "still": TUNE_STILL}

LAYERS = {
    "calm": ("frost", "bowed", "glass", "felt"),
    "run": ("harp", "glints"),
    "busy": ("bass", "drum", "marimba", "wind"),
    "tune": ("chimes", "bowed_tune"),
}
LEVELS = {
    "frost": -5,
    "bowed": -10,
    "glass": -12,
    "felt": -5,
    "harp": -7,
    "glints": -9,
    "bass": -5,
    "drum": -7,
    "marimba": -9,
    "wind": -10,
    "chimes": -5,
    "bowed_tune": -9,
}
COLOURS = {
    "frost": lambda sound: eq(sound, 160, 9000),
    "bowed": lambda sound: eq(sound, 200),
    "glass": lambda sound: eq(sound, 300),
    "felt": lambda sound: bell_eq(eq(sound, 45, 3800, 1), 300, -2),
    "harp": lambda sound: bell_eq(eq(sound, 120), 3500, 4, 0.6),
    "glints": lambda sound: eq(sound, 900),
    "bass": lambda sound: bell_eq(eq(sound, 36, 4000), 800, 3, 0.7),
    "drum": lambda sound: eq(sound, 40),
    "marimba": lambda sound: bell_eq(eq(sound, 80), 2500, 4, 0.6),
    "wind": lambda sound: eq(sound, 900, 9000),
    "chimes": lambda sound: bell_eq(eq(sound, 200), 3000, 4, 0.6),
    "bowed_tune": lambda sound: eq(sound, 300),
}
ROOM = {"seconds": 3.4, "seed": 11, "early": 0.03, "dark": 0.62, "low": 160, "bright": 11000}
LUFS, SHINE = -21.0, 5.0
# Three, three, two: these sixteenths carry the figure.
STRONG = (0, 3, 6)
# Tone of the chord on every sixteenth, in even and in odd bars.
WHEELS = ((0, 3, 5, 2, 4, 6, 3, 1, 0, 2, 5, 3, 6, 4, 2, 1), (0, 2, 4, 1, 3, 5, 2, 4, 0, 3, 5, 1, 4, 6, 3, 5))
# Sixteenth, drum, level.
FRAME_DRUM = (
    (0, "frame_low", -4),
    (3, "frame_small", -17),
    (6, "frame_low", -11),
    (8, "frame_low", -14),
    (11, "frame_low", -8),
    (14, "frame_small", -13),
)
# The glass sings one of its own notes, by the best tone of the chord.
GLASS = {6: 78, 11: 83, 4: 76, 9: 81}
# Partials of the frost and their strength.
FROST = ((1, 1), (2, 0.5), (3, 0.32), (4, 0.12), (5, 0.13), (7, 0.05), (9, 0.03))


def frost(note, seconds, dice):
    """A pad of slow, slightly wandering partials: the only voice that is computed."""
    random = dice.random
    count = int(seconds * RATE)
    time = np.arange(count) / RATE
    turn = 2 * np.pi * time
    out = np.zeros((count, 2))
    for partial, strength in FROST:
        for side in (0, 1):
            freq = hertz(note) * partial * 2 ** (random.normal(0, 4) / 1200)
            swell = 1 + 0.4 * np.sin(random.uniform(0.05, 0.22) * turn + random.uniform(0, 6.3))
            drift = 2.5 * np.sin(random.uniform(0.08, 0.2) * turn)
            out[:, side] += strength * swell * np.sin(freq * turn + drift + random.uniform(0, 6.3))
    edge = np.minimum(np.minimum(time / 1.6, (seconds - time) / 2.0), 1)
    return out * (np.sin(edge * np.pi / 2) ** 2)[:, None] * 0.06


class Band:
    """Plays the whole piece once. Every method is one player in one bar."""

    def __init__(self, seed):
        self.score = Score(PIECE.tempo, PIECE.beats, len(BARS), seed, tail=9)
        self.dice = self.score.dice
        self.random = self.dice.random
        self.beat = self.score.beat
        track = self.score.track
        self.frost = track("frost", send=-10, narrow=1)
        self.bowed = track("bowed", pan=-0.3, send=-6)
        self.glass = track("glass", pan=0.35, send=-5)
        self.felt = track("felt", pan=-0.1, send=-9, narrow=0.8)
        self.harp = track("harp", pan=0.28, send=-9, narrow=0.8)
        self.glints = track("glints", pan=-0.45, send=-4)
        self.bass = track("bass", send=-20, narrow=0.15)
        self.drum = track("drum", pan=0.05, send=-9)
        self.marimba = track("marimba", pan=-0.3, send=-11)
        self.wind = track("wind", pan=0.1, send=-8, narrow=1)
        self.chimes = track("chimes", pan=0.08, send=-7, narrow=0.8)
        self.bowed_tune = track("bowed_tune", pan=0.2, send=-6)

    def play(self):
        for bar, (part, _, chord) in enumerate(BARS):
            root, voicing, tones = CHORDS[chord]
            self._play_pads(bar, voicing, tones)
            self._play_felt(bar, root, voicing)
            self._play_harp(bar, part, voicing)
            self._play_glints(bar, part, tones)
            self._play_low(bar, root)
            if bar % 2 == 0:
                start = self._at(bar, 0, 0.05) - 0.3
                self.wind.add(start, hit("stir", self.dice, 7.5 * self.beat, pitch=-5), -14)
        self._play_tune()
        return self.score

    def _at(self, bar, beat, loose):
        return self.score.at(bar, beat, loose)

    def _loose(self, spread):
        return self.random.normal(0, spread)

    def _tone(self, instrument, note, beats, **more):
        return tone(instrument, note, beats * self.beat, self.dice, **more)

    def _play_pads(self, bar, voicing, tones):
        for note, level, pan in ((voicing[0], -1, -0.5), (voicing[2], -2, 0.5), (voicing[1] + 12, -5, 0)):
            start = self._at(bar, 0, 0.02) - 0.7
            self.frost.add(start, frost(note, 4 * self.beat + 2.6, self.dice), level, pan)
        if bar % 2 == 0:
            note = voicing[1] + 12 if voicing[1] < 62 else voicing[1]
            self.bowed.add(self._at(bar, 0, 0.02) - 0.6, self._tone("vibes_bowed", note, 7.6, release=1.8), -4)
        if bar % 4 == 1:
            start = self._at(bar, 1, 0.05)
            self.glass.add(start, self._tone("glass", GLASS.get(tones[0], 78), 8, velocity=1, release=2.5), -6)

    def _play_felt(self, bar, root, voicing):
        """Two soft hands, wide apart, more silence than notes."""
        low = root + 12 if root < 40 else root
        self.felt.add(self._at(bar, 0, 0.012), self._tone("piano", low, 3.6, release=0.5), -3)
        for beat, note in ((1, voicing[1]), (1.5, voicing[2])) if bar % 2 else ((1.5, voicing[3]), (2.5, voicing[2])):
            start = self._at(bar, beat, 0.016)
            self.felt.add(start, self._tone("piano", note, 2.4, release=0.5), -8 + self._loose(1))

    def _play_harp(self, bar, part, voicing):
        """Sixteenths, the wheels under the ice. The figure turns over every other bar."""
        tones = sorted({note + step for note in voicing for step in (0, 12) if 59 <= note + step <= 86})
        for step, place in enumerate(WHEELS[bar % 2]):
            is_strong = step % 8 in STRONG
            if self.random.random() < (0.2 if is_strong else 0.34):
                continue
            self.harp.add(
                self._at(bar, step / 4, 0.008),
                self._tone("harp", tones[place % len(tones)], 1.6, release=0.5),
                (0 if is_strong else -5) + self._loose(1.2) - (2 if part == "still" else 0),
            )

    def _play_glints(self, bar, part, tones):
        is_still = part in ("ice", "still", "out")
        if self.random.random() >= (0.4 if is_still else 0.75):
            return
        for _ in range(int(self.random.integers(1, 4))):
            start = self._at(bar, int(self.random.integers(4, 14)) / 4, 0.01)
            note = 84 + tones[int(self.random.integers(len(tones)))]
            glint = tone("glock", note, 2.5, self.dice, velocity=1, release=0.8)
            self.glints.add(start, glint, -9 + self._loose(2))

    def _play_low(self, bar, root):
        """Bass, frame drum and marimba move as one."""
        self.bass.add(self._at(bar, 0, 0.006), self._tone("bass", root, 2.6, release=0.12), 0)
        if bar % 2:
            fifth = root + 7 if root < 43 else root - 5
            self.bass.add(self._at(bar, 2.75, 0.008), self._tone("bass", fifth, 1.1, release=0.1), -4)
        for step, drum, level in FRAME_DRUM:
            self.drum.add(self._at(bar, step / 4, 0.008), hit(drum, self.dice, pitch=-1), level + self._loose(1))
        for step, *_ in FRAME_DRUM:
            note = root + (19 if step % 8 == 6 and root > 36 else 12)
            level = -3 - (3 if step % 8 else 0)
            start = self._at(bar, step / 4, 0.007)
            self.marimba.add(start, self._tone("marimba", note, 0.5, velocity=1, release=0.2), level + self._loose(1))

    def _play_tune(self):
        first = 0
        for part, chords in FORM:
            for bar, beat, beats, note in TUNES.get(part, []):
                start = self._at(first + bar, beat, 0.015)
                level = self._loose(0.8)
                if part in ("a1", "still"):
                    self.felt.add(start, self._tone("piano", note, beats + 0.4, release=0.6), 1 + level)
                if part != "still":
                    soft = 5 if part == "a1" else 0
                    self.chimes.add(start, self._tone("chimes", note, beats + 0.6, release=0.9), level - soft)
                if part in ("a2", "b1") and beats >= 1.9:
                    bow = self._tone("vibes_bowed", note, beats + 0.4, release=1.0)
                    self.bowed_tune.add(start - 0.25, bow, level - 5)
            first += len(chords)


def main(seed=1):
    score = Band(seed).play()
    write_layers(PIECE.name, stems(score, LAYERS, LEVELS, COLOURS, ROOM, LUFS, SHINE))
    chords = [(chord, CHORDS[chord][0], CHORDS[chord][2]) for _, _, chord in BARS]
    write_chart(PIECE, LAYERS, chords)


if __name__ == "__main__":
    main(*map(int, sys.argv[1:]))
