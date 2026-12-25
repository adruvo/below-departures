"""Alpine Halt, day: "Snow on the Timetable", a waltz in G for a zither and small bells, 96 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BELLS, BOWED, NYLON, PIPE, WOOD, ZITHER
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Glints, Pad, Wheel

TUNE_A = """
    B4:1 D5:1 G5:1 | E5:2 D5:1 | E5:1.5 G5:.5 B5:1 | A5:2 -:1
  | B5:1 A5:.5 G5:.5 D5:1 | E5:1 C5:1 G5:1 | E5:1.5 D5:.5 C5:1 | D5:2 -:1"""
TUNE_A2 = """
    E5:1 D5:1 A5:1 | G5:2 -:1 | C5:.5 E5:.5 G5:1 B5:1 | A5:1.5 F#5:.5 D5:1
  | D5:1 G5:1 B5:1 | C6:1.5 B5:.5 G5:1 | A5:1 E5:1 C5:1 | D5:1.5 A4:.5 -:1"""
TUNE_B = """
    G5:1.5 F#5:.5 E5:1 | B4:2 E5:1 | C5:1 E5:1 A5:1 | F#5:2 -:1
  | G5:1 F#5:.5 E5:.5 D5:1 | E5:1.5 G5:.5 C6:1 | B5:1 A5:1 E5:1 | F#5:2 -:1"""
TUNE_C = """
    G5:3 | =:1 D5:1 Bb4:1 | C5:1.5 Eb5:.5 Bb5:1 | G5:2 -:1
  | F5:3 | =:1 D5:1 Bb4:1 | A4:1 C5:1.5 E5:.5 | D5:2 -:1"""
TUNE_D = """
    -:1 B4:.5 D5:.5 G5:1 | F#5:1 E5:.5 B4:.5 -:1 | -:1 C5:.5 E5:.5 G5:1 | F#5:1 A5:1 -:1
  | -:1 D5:.5 G5:.5 B5:1 | A5:1 G5:.5 E5:.5 -:1 | C5:1 D5:1 E5:1 | A5:1.5 F#5:.5 D5:1"""
TUNE_A3 = """
    D5:.5 G5:.5 B5:1.5 A5:.5 | G5:1 E5:1 B4:1 | C5:1 G5:1 E5:1 | F#5:1 D5:1 A4:1
  | G4:.5 B4:.5 D5:1 G5:1 | E5:.5 G5:.5 C6:2 | B5:.5 A5:.5 E5:1 C5:1 | A4:1 D5:1 -:1"""

WHEEL = ["0 2 4 3 5 2", "0 3 2 4 . 3", "0 . 3 5 4 2", "1 2 4 . 3 5"]
SOFT_WHEEL = ["0 . 3 . 4 .", "0 2 . 4 . .", "1 . . 3 . 5"]
OOM_PAH = [
    ((1, 0.7, 0, "all"), (2, 0.6, -2, "all")),
    ((1, 0.7, 0, "all"), (2, 0.4, -2, "all"), (2.5, 0.4, -4, "up")),
    ((1, 1.6, 0, "up"),),
]
STEPS = [((0, 1.8, 1, 0),), ((0, 1.6, 1, 0), (2, 0.8, "to", -3)), ((0, 1.6, 1, 0), (2, 0.8, 5, -3))]
CLOCK = [
    {"wood_low": "6...........", "wood": "....5...4.c."},
    {"wood_low": "6.........c.", "wood": "....5...4..."},
    {"wood_low": "6.....b.....", "wood": "....4.b.5..."},
]
SLEIGH = [{"sleigh": "5...3...4..."}, {"sleigh": "5...3.b.4.b."}, {"sleigh": "5.....3.4..."}]

SONG = Song(
    piece=Piece(
        "snow_on_the_timetable",
        "Snow on the Timetable",
        tempo=96,
        beats=3,
        steps=4,
        masks=("x...x...x...", "x..xx...x.x.", "x.xxx.x.x.x."),
        gong=(64, 62, 69, 67),
    ),
    scale="G A B C D E F#",
    chairs={
        "zither": Chair(-25, Wheel("psaltery", (55, 81), {"": WHEEL, "still": SOFT_WHEEL}, 1.6, 0.08), -0.25, -12, 0.8, ZITHER),
        "air": Chair(-33, Pad("", (55, 74), (0, 2), every=2, partials=FELT), 0.1, -8, 1, AIR),
        "bass": Chair(-29, Bass("bass", 28, STEPS), 0, -22, 0.15, BASS),
        "clock": Chair(-36, Drums(CLOCK), 0.4, -12, 0.5, WOOD),
        "guitar": Chair(-30, Comp("guitar", (52, 71), OOM_PAH, 0.012), 0.3, -14, 0.6, NYLON),
        "sleigh": Chair(-41, Drums(SLEIGH), -0.45, -13, 0.6, BELLS),
        "bells": Chair(-35, Glints("glock", 79, 0.55, 3, 2.5), 0.45, -9, 0.8, BELLS),
        "pipe": Chair(-24.5, None, 0.05, -9, 0.5, PIPE),
        "zither_tune": Chair(-24.5, None, -0.1, -10, 0.6, ZITHER),
        "bow": Chair(-27, None, 0.2, -8, 0.6, BOWED),
        "bell_tune": Chair(-28, None, 0.15, -8, 0.7, BELLS),
    },
    singers={
        "pipe": Singer("recorder", legato=0.03, release=0.12, grace=0.12, late=0.02),
        "zither_tune": Singer("psaltery", legato=0.6, release=0.5, grace=0.15),
        "bow": Singer("psaltery_bowed", legato=0.1, release=0.3, late=0.03),
        "bell_tune": Singer("glock", down=-12, legato=1.0, release=0.6, velocity=1),
    },
    layers={
        "calm": ("zither", "air"),
        "run": ("bass", "clock"),
        "busy": ("guitar", "sleigh", "bells"),
        "tune": ("pipe", "zither_tune", "bow", "bell_tune"),
    },
    parts=[
        Part("G | Cmaj7 | G/B | D7sus", feel="still", out=("clock", "sleigh"), swell=-2),
        Part("G | Em7 | Cmaj7 | D | G/B | C | Am7 | D7sus", TUNE_A, ("pipe",)),
        Part("Gadd9 | Em7 | Cmaj7 | D7 | G/B | Cmaj7 | Am7 | D7sus", TUNE_A2, ("zither_tune",)),
        Part("Em7 | Em7/B | Am7 | D7 | G/B | Cmaj7 | Am9 | D7", TUNE_B, ("pipe",), swell=1),
        Part("G | D/F# | Em7 | Bm7 | Cmaj7 | G/B | Am7 | D7sus", swell=-0.5),
        Part("Gm7 | Gm7 | Cm7 | Cm7 | Bbmaj7 | Gm7 | Am7 | D7sus", TUNE_C, ("bow",), feel="still", out=("sleigh", "clock"), swell=-1),
        Part("G | Em7 | Cmaj7 | D7 | G/B | Cmaj7 | Am7 | D7", TUNE_D, ("zither_tune", "bell_tune")),
        Part("G | Em7 | Cmaj7 | D | G/B | Cmaj7 | Am7 | D7sus", TUNE_A3, ("pipe",), swell=1),
        Part("Cmaj7 | G/B | Am7 | D7sus", feel="still", out=("sleigh",), swell=-1.5),
    ],
    room={"seconds": 1.6, "seed": 31, "early": 0.014, "dark": 0.55, "bright": 9000},
    lufs=-21,
)
