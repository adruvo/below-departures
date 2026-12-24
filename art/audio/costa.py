"""Costa Mirage, day: "Second Suitcase", a bossa in D, 126 beats a minute, 64 bars, loops.

python art/audio/costa.py [seed]      another seed is another take of the same piece
"""

import sys

from ogg import write_layers
from mixdown import Piece, stems, write_chart
from studio import Score, bell_eq, eq, hit, tone

PIECE = Piece(
    "second_suitcase",
    "Second Suitcase",
    tempo=126,
    beats=4,
    steps=4,
    masks=("x.....x...x.....", "x..x..x...x..x..", "x..x..x.x.x..x.x"),
    gong=(71, 69, 76, 74),
)
# Bass, voicing of the guitar, and the tones the machine may use, best first.
CHORDS = {
    "Gmaj9": (43, [59, 62, 66, 69], [2, 6, 9, 11, 7]),
    "F#m7": (42, [57, 61, 64, 69], [9, 1, 4, 6]),
    "D/F#": (42, [57, 62, 66, 69], [6, 2, 9, 1]),
    "Em9": (40, [59, 62, 66, 67], [7, 11, 2, 6, 4]),
    "A13": (45, [55, 61, 66, 71], [1, 6, 9, 11, 7]),
    "A7b9": (45, [55, 61, 64, 70], [1, 4, 7, 9]),
    "Dmaj9": (38, [57, 61, 64, 66], [6, 9, 1, 4, 2]),
    "B7b9": (47, [57, 60, 63, 66], [3, 6, 9, 11]),
    "Bm9": (47, [57, 62, 66, 73], [2, 6, 9, 1, 11]),
    "E9": (40, [56, 62, 66, 71], [8, 2, 6, 11, 4]),
    "Gm9": (43, [58, 62, 65, 69], [10, 2, 5, 9, 7]),
    "C9": (48, [58, 62, 64, 67], [4, 10, 2, 7]),
    "Dsus": (38, [55, 60, 64, 69], [7, 0, 4, 9, 2]),
    "A9sus": (45, [55, 59, 62, 67], [2, 7, 11, 9, 4]),
}
A = ["Gmaj9", "D/F#", "Em9", "A13", "Dmaj9", "B7b9", "Em9", "A9sus"]
B = ["Bm9", "E9", "Bm9", "E9", "Gmaj9", "Gm9", "F#m7", "A7b9"]
R = ["Dmaj9", "Dsus", "Dmaj9", "Dsus", "Bm9", "E9", "Em9", "A9sus"]
FORM = [
    ("intro", ["Dmaj9", "Dsus", "Dmaj9", "Dsus"]),
    ("a1", A),
    ("b1", B),
    ("a2", A),
    ("riff", R),
    ("a3", A),
    ("b2", B),
    ("a4", A),
    ("out", ["Dmaj9", "Dsus", "Em9", "A9sus"]),
]
BARS = [(part, index, chord) for part, chords in FORM for index, chord in enumerate(chords)]
# The tune: (bar, beat, beats, note). It opens with the gong of the airport, 6 5 2 1.
TUNE_A = [
    (0, 0, 1.5, 71),
    (0, 1.5, 0.5, 69),
    (0, 2, 2.4, 76),
    (1, 0.5, 1.5, 74),
    (1, 2, 0.5, 73),
    (1, 2.5, 1.4, 69),
    (2, 0, 1.5, 78),
    (2, 1.5, 0.5, 76),
    (2, 2, 2.4, 83),
    (3, 0.5, 1, 81),
    (3, 1.5, 0.5, 78),
    (3, 2.5, 1.2, 76),
    (4, 0, 1.5, 73),
    (4, 1.5, 0.5, 74),
    (4, 2, 1.5, 81),
    (4, 3.5, 1.4, 78),
    (5, 1.5, 0.5, 75),
    (5, 2, 1, 72),
    (5, 3, 0.9, 69),
    (6, 0, 2.4, 71),
    (6, 2.5, 0.5, 74),
    (6, 3, 0.9, 78),
    (7, 0, 3, 76),
]

TUNE_B = [
    (0, 0.5, 2.8, 78),
    (0, 3.5, 0.5, 76),
    (1, 0, 1.4, 74),
    (1, 1.5, 2, 71),
    (2, 0.5, 1, 73),
    (2, 1.5, 0.5, 74),
    (2, 2, 1.9, 78),
    (3, 0, 1.4, 80),
    (3, 1.5, 2, 76),
    (4, 0, 1.5, 81),
    (4, 1.5, 0.5, 78),
    (4, 2, 1.9, 74),
    (5, 0, 1.5, 82),
    (5, 1.5, 0.5, 79),
    (5, 2, 1.9, 74),
    (6, 0, 1.4, 73),
    (6, 1.5, 0.5, 76),
    (6, 2, 1.5, 81),
    (7, 0, 1.4, 79),
    (7, 1.5, 1, 76),
    (7, 2.5, 1.2, 73),
]

RIFF = [
    (0, 0, 0.5, 74),
    (0, 0.5, 0.5, 78),
    (0, 1.5, 0.5, 81),
    (0, 2.5, 0.5, 78),
    (0, 3.5, 0.5, 76),
    (1, 0.5, 0.5, 72),
    (1, 1.5, 0.5, 76),
    (1, 2.5, 0.8, 79),
]

# Who has the tune in which part.
SINGERS = {
    "a1": ("vibes",),
    "b1": ("vibes",),
    "a2": ("guitar",),
    "riff": ("marimba",),
    "a3": ("vibes", "guitar"),
    "b2": ("vibes",),
    "a4": ("vibes", "marimba"),
}
LAYERS = {
    "calm": ("guitar", "glow"),
    "run": ("bass", "shaker", "brushes", "feet"),
    "busy": ("congas", "clave", "marimba"),
    "tune": ("vibes", "guitar_tune"),
}
LEVELS = {
    "guitar": -2,
    "glow": -15,
    "bass": -4.5,
    "shaker": -9,
    "brushes": -6.5,
    "feet": -9,
    "congas": -7,
    "clave": -11,
    "marimba": -4.5,
    "vibes": -5.5,
    "guitar_tune": -2.5,
}
COLOURS = {
    "guitar": lambda sound: bell_eq(bell_eq(eq(sound, 75), 220, -4, 0.8), 4200, 6, 0.6),
    "glow": lambda sound: eq(sound, 300, 6000),
    "bass": lambda sound: bell_eq(bell_eq(eq(sound, 38, 5000), 95, 1.5, 0.8), 850, 3.5, 0.7),
    "shaker": lambda sound: eq(sound, 2500),
    "brushes": lambda sound: eq(sound, 260),
    "feet": lambda sound: eq(sound, 45),
    "congas": lambda sound: bell_eq(eq(sound, 150, order=4), 1800, 6, 0.6),
    "clave": lambda sound: eq(sound, 600, 9000),
    "marimba": lambda sound: bell_eq(eq(sound, 140), 3000, 5, 0.6),
    "vibes": lambda sound: bell_eq(eq(sound, 180), 3200, 5, 0.6),
    "guitar_tune": lambda sound: bell_eq(eq(sound, 130), 3600, 6, 0.6),
}
ROOM = {"seconds": 1.25, "seed": 7, "early": 0.014, "dark": 0.6, "bright": 10000}
LUFS, SHINE = -20.0, 4.0
SHAKER = (-3, -9, -6, -8, -3, -9, -5, -7)
# A light tumbao: eighth, drum, level.
TUMBAO = [
    (0, "conga_mute", -9),
    (1, "conga_mute", -13),
    (2, "conga_mute", -6),
    (3, "conga_mute", -13),
    (4, "conga_mute", -9),
    (5, "conga_mute", -13),
    (6, "conga", -3),
    (7, "conga", -4),
]
# Eighths of the marimba and the tone of the chord on each, in even and in odd bars.
ARPEGGIO = (((0, 2), (1, 4), (3, 3), (4, 1), (6, 4)), ((1, 2), (2, 4), (4, 5), (5, 3), (7, 2)))


def tune_of(part):
    """The tune over a part of the form."""
    if part == "riff":
        return [(bar + 2 * turn, beat, beats, note) for turn in range(4) for bar, beat, beats, note in RIFF]
    return {"a": TUNE_A, "b": TUNE_B}.get(part[0], [])


class Band:
    """Plays the whole piece once. Every method is one player in one bar."""

    def __init__(self, seed):
        self.score = Score(PIECE.tempo, PIECE.beats, len(BARS), seed)
        self.dice = self.score.dice
        self.random = self.dice.random
        self.beat = self.score.beat
        track = self.score.track
        self.guitar = track("guitar", pan=-0.22, send=-16, narrow=0.7)
        self.glow = track("glow", pan=0.15, send=-9)
        self.bass = track("bass", send=-26, narrow=0.15)
        self.shaker = track("shaker", pan=0.42, send=-20)
        self.brushes = track("brushes", pan=0.12, send=-16)
        self.feet = track("feet", send=-24, narrow=0.2)
        self.congas = track("congas", pan=-0.38, send=-15)
        self.clave = track("clave", pan=0.55, send=-12)
        self.marimba = track("marimba", pan=0.34, send=-13)
        self.vibes = track("vibes", pan=0.05, send=-10, narrow=0.9)
        self.guitar_tune = track("guitar_tune", pan=-0.12, send=-11, narrow=0.8)

    def play(self):
        for bar, (part, index, chord) in enumerate(BARS):
            root, voicing, _ = CHORDS[chord]
            follows = CHORDS[BARS[(bar + 1) % len(BARS)][2]][0]
            self._play_guitar(bar, part, root, voicing)
            if bar % 2 == 0:
                note = voicing[2] + (12 if voicing[2] < 64 else 0)
                self.glow.add(self._at(bar, 0, 0.01) - 0.35, self._tone("vibes_bowed", note, 7.2, release=1.2), -9)
            self._play_bass(bar, root, follows)
            self._play_drums(bar)
            self._play_congas(bar, part, index)
            for eighth in (2, 5) if bar % 2 else (0, 3, 6):
                self.clave.add(self._at(bar, eighth / 2, 0.004), hit("claves_soft", self.dice), -12 + self._loose(0.7))
            self._play_marimba(bar, part, voicing)
        self._play_tune()
        return self.score

    def _at(self, bar, beat, loose):
        return self.score.at(bar, beat, loose)

    def _loose(self, spread):
        return self.random.normal(0, spread)

    def _tone(self, instrument, note, beats, **more):
        return tone(instrument, note, beats * self.beat, self.dice, **more)

    def _play_guitar(self, bar, part, root, voicing):
        """The thumb walks, the fingers answer off the beat, never all strings at once."""
        for beat, note, level in ((0, root, -1), (2, root + 7 if root + 7 < 53 else root - 5, -3)):
            string = note if note >= 40 else note + 12
            self.guitar.add(
                self._at(bar, beat, 0.005), self._tone("guitar", string, 1.7, release=0.08), level + self._loose(0.6)
            )
        for eighth in (2, 5, 7) if bar % 2 else (0, 3, 6):
            if part == "intro" and eighth == 7:
                continue
            start = self._at(bar, eighth / 2, 0.006)
            beats = 1.3 if eighth in (0, 3) else 0.9
            for string, note in enumerate(voicing):
                self.guitar.add(
                    start + string * 0.007 + self.random.uniform(0, 0.004),
                    self._tone("guitar", note, beats * self.random.uniform(0.8, 1.05), release=0.07),
                    -6 - (eighth % 2) + self._loose(0.9) + (1.5 if string == 3 else 0),
                )

    def _play_bass(self, bar, root, follows):
        """Two in a bar, and a step into the next chord."""
        low = root if root >= 38 else root + 12
        fifth = low + 7 if low < 43 else low - 5
        self.bass.add(self._at(bar, 0, 0.004), self._tone("bass", low, 1.45, release=0.05), 0)
        self.bass.add(self._at(bar, 1.5, 0.005), self._tone("bass", fifth, 0.42, release=0.04), -4)
        self.bass.add(self._at(bar, 2, 0.004), self._tone("bass", fifth, 1.3, release=0.05), -1)
        if self.random.random() < 0.7:
            goal = follows if follows >= 38 else follows + 12
            start = self._at(bar, 3.5, 0.005)
            step = 1 if self.random.random() < 0.4 else -1 if self.random.random() < 0.5 else 0
            self.bass.add(start, self._tone("bass", goal + step, 0.42, release=0.04), -3.5)

    def _play_drums(self, bar):
        for eighth, level in enumerate(SHAKER):
            late = 0.012 if eighth % 2 else 0
            self.shaker.add(
                self._at(bar, eighth / 2, 0.004) + late,
                hit("shaker_b" if eighth % 2 else "shaker_a", self.dice),
                level + self._loose(0.8),
            )
        if bar % 2 == 0:
            self.brushes.add(self._at(bar, 0, 0.01) - 0.1, hit("stir", self.dice, 8.2 * self.beat), -19)
        for eighth in (2, 5) if bar % 2 else (3, 7):
            self.brushes.add(self._at(bar, eighth / 2, 0.006), hit("brush", self.dice), -9 + self._loose(1.2))
        for beat in (1, 3):
            self.feet.add(self._at(bar, beat, 0.004), hit("hat_foot", self.dice), -11)
        for beat, level in ((0, -5), (1.5, -12), (2, -7), (3.5, -12)):
            self.feet.add(self._at(bar, beat, 0.004), hit("kick", self.dice, 0.4), level)

    def _play_congas(self, bar, part, index):
        for eighth, drum, level in TUMBAO:
            seconds = 0.34 if drum == "conga" else 0.16
            self.congas.add(self._at(bar, eighth / 2, 0.005), hit(drum, self.dice, seconds), level + self._loose(1))
        if bar % 2 and self.random.random() < 0.6:
            self.congas.add(self._at(bar, 3, 0.005), hit("tumba", self.dice, 0.4), -5)
            self.congas.add(self._at(bar, 3.5, 0.005), hit("tumba", self.dice, 0.4), -6)
        if part in ("riff", "a4") and index % 4 == 3:
            for step, pitch in enumerate((0, 2, 0, -2)):
                self.congas.add(self._at(bar, 3 + step / 4, 0.004), hit("quinto", self.dice, pitch=pitch), -6 + step)

    def _play_marimba(self, bar, part, voicing):
        """The machine in the band: an arpeggio with holes in it."""
        tones = sorted({note + step for note in voicing for step in (0, 12) if 57 <= note + step <= 84})
        for eighth, place in ARPEGGIO[bar % 2]:
            if part != "riff" and self.random.random() < 0.15:
                continue
            self.marimba.add(
                self._at(bar, eighth / 2, 0.005),
                self._tone("marimba", tones[place % len(tones)], 0.45, release=0.12),
                -8 + self._loose(1.2),
            )

    def _play_tune(self):
        first = 0
        for part, chords in FORM:
            for bar, beat, beats, note in tune_of(part):
                start = self._at(first + bar, beat, 0.009) + 0.008
                level = self._loose(0.8) - (1.5 if beat % 1 else 0)
                if "vibes" in SINGERS[part]:
                    self.vibes.add(start, self._tone("vibes", note, min(beats + 0.25, 4), release=0.3), level)
                if "guitar" in SINGERS[part]:
                    # Alone it sings in its own register, under the vibraphone an octave lower.
                    down, soft = (0, 0) if part == "a2" else (12, 3)
                    self.guitar_tune.add(
                        start + 0.004, self._tone("guitar", note - down, beats, release=0.1), level - soft
                    )
                if "marimba" in SINGERS[part]:
                    self.marimba.add(start, self._tone("marimba", note, beats, release=0.15), level - 2)
            first += len(chords)


def main(seed=1):
    score = Band(seed).play()
    write_layers(PIECE.name, stems(score, LAYERS, LEVELS, COLOURS, ROOM, LUFS, SHINE))
    chords = [(chord, CHORDS[chord][0], CHORDS[chord][2]) for _, _, chord in BARS]
    write_chart(PIECE, LAYERS, chords)


if __name__ == "__main__":
    main(*map(int, sys.argv[1:]))
