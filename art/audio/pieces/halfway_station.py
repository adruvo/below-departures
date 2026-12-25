"""Alpine Halt, day: "Halfway Station", a slow walk uphill in E minor and G, 88 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BELLS, BOWED, HANDS, NYLON, PIPE, STEEL, WOOD, ZITHER
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Glints, Pad, Wheel

A = "Em9 | Cmaj7 | G | D | Em7 | Am7 | Cmaj7 | D7sus"
TUNE_A = """
    B4:1.5 D5:.5 E5:2 | G5:1 E5:.5 D5:1.5 -:1 | B4:.5 D5:.5 G5:1.5 F#5:.5 D5:1 | A4:3 -:1
  | G5:1.5 F#5:.5 E5:1 B4:1 | C5:1 E5:.5 G5:1.5 A5:1 | B5:1.5 A5:.5 G5:.5 E5:1.5 | D5:2 -:2"""
TUNE_A2 = """
    E5:1 D5:.5 A5:1.5 G5:1 | E5:1 -:1 G5:.5 A5:.5 B5:1 | D6:1.5 B5:.5 G5:2 | F#5:1 A5:.5 D5:1.5 -:1
  | B4:.5 E5:.5 G5:1 F#5:.5 E5:1.5 | A5:1 G5:.5 E5:.5 C5:2 | B4:1 C5:.5 E5:1.5 G5:1 | A5:2 D5:1 -:1"""
TUNE_B = """
    G5:2 A5:.5 B5:1.5 | A5:1.5 F#5:.5 D5:2 | G5:1 E5:1 C5:.5 D5:.5 E5:1 | D5:1.5 B4:.5 G4:1 -:1
  | A4:1 C5:.5 E5:1.5 G5:1 | F#5:1 D5:.5 B4:1.5 -:1 | E5:1 G5:.5 B5:1.5 A5:1 | F#5:1 E5:.5 D5:1.5 -:1"""
TUNE_C = """
    C5:3 E5:1 | D5:2 B4:2 | C5:1.5 E5:.5 A5:2 | G5:1.5 F#5:.5 E5:1 -:1
  | F5:3 A5:1 | G5:2 E5:2 | D5:1 E5:1 G5:1 A5:1 | F#5:2 -:2"""

WALK = ["0 . 2 3 . 4 2 .", "0 2 . 3 4 . 3 .", "0 . 3 . 2 4 . 3"]
SOFT = ["0 . 2 . 3 . 4 .", "0 . . 2 . 4 . .", "1 . 3 . 4 . . 2"]
PLUCK = [
    ((0, 1.4, -2, "low"), (1, 0.8, 0, "top"), (2.5, 1.2, -2, "top")),
    ((0, 1.4, -2, "low"), (1.5, 1.2, -1, "top"), (3, 0.8, -1, "top")),
    ((0, 2.8, -1, "all"), (3, 0.8, -4, "up")),
]
STEPS = [
    ((0, 1.4, 1, 0), (1.5, 0.4, 5, -4), (2, 1.6, 1, -2)),
    ((0, 1.8, 1, 0), (2, 0.9, 5, -2), (3, 0.8, "to", -3)),
    ((0, 2.6, 1, 0), (3, 0.8, 5, -4)),
]
BOOTS = [
    {"cajon_low": "6.......5.b.....", "wood": "....4..c....5..."},
    {"cajon_low": "6.....b.5.......", "wood": "....4.......5.c."},
    {"cajon_low": "6.......5.......", "wood": "..c.4.......5..3"},
]
FROST = [{"shaker_soft": "4.3.5.3.4.3.5.3c", "sleigh": "....3.......4..."}, {"shaker_soft": "4.3.5.3.4..35.3.", "sleigh": "....4.......3..."}]

SONG = Song(
    piece=Piece(
        "halfway_station",
        "Halfway Station",
        tempo=88,
        beats=4,
        steps=4,
        masks=("x.....x.x.......", "x..x..x.x...x...", "x..xx.x.x..xx.x."),
        gong=(64, 62, 69, 67),
    ),
    scale="E F# G A B C D",
    chairs={
        "guitar": Chair(-26, Comp("guitar", (50, 71), PLUCK, 0.016), 0.25, -13, 0.7, NYLON),
        "zither": Chair(-29, Wheel("psaltery", (60, 84), {"": SOFT}, 1.8, 0.12), -0.35, -10, 0.8, ZITHER),
        "air": Chair(-33, Pad("", (55, 74), (0, 2), partials=FELT), 0, -8, 1, AIR),
        "bass": Chair(-28.5, Bass("bass", 28, STEPS), 0, -22, 0.15, BASS),
        "boots": Chair(-33, Drums(BOOTS), 0.1, -15, 0.5, HANDS),
        "frost": Chair(-40, Drums(FROST), -0.45, -14, 0.6, BELLS),
        "strings": Chair(-30.5, Wheel("strumstick", (62, 81), WALK, 0.9, 0.12, velocity=1), 0.45, -13, 0.6, STEEL),
        "bells": Chair(-36, Glints("chimes", 74, 0.4, 2, 3), -0.2, -8, 0.8, WOOD),
        "pipe": Chair(-24.5, None, -0.05, -9, 0.5, PIPE),
        "zither_tune": Chair(-25, None, 0.05, -10, 0.6, ZITHER),
        "bow": Chair(-26.5, None, 0.15, -8, 0.6, BOWED),
    },
    singers={
        "pipe": Singer("recorder", legato=0.03, release=0.12, grace=0.18, late=0.02),
        "zither_tune": Singer("psaltery", legato=0.6, release=0.5, grace=0.2),
        "bow": Singer("psaltery_bowed", legato=0.1, release=0.3, late=0.03),
    },
    layers={
        "calm": ("guitar", "zither", "air"),
        "run": ("bass", "boots"),
        "busy": ("frost", "strings", "bells"),
        "tune": ("pipe", "zither_tune", "bow"),
    },
    parts=[
        Part("Em9 | Cmaj7 | Em9 | D7sus", out=("boots", "strings"), swell=-2),
        Part(A, TUNE_A, ("zither_tune",)),
        Part("Em9 | Cmaj7 | G | D | Em7 | Am7 | Cmaj7 | D7sus", TUNE_A2, ("pipe",), early=0.15),
        Part("G | D/F# | Cmaj7 | G/B | Am7 | Bm7 | Cmaj7 | D", TUNE_B, ("pipe", "zither_tune"), swell=1),
        Part("Em7 | D | Cmaj7 | G/B | Am7 | G/B | Cmaj7 | Dsus4", swell=-0.5),
        Part("Am7 | G | Am9 | Em7 | Fmaj7 | Cmaj7/G | Em7 | D", TUNE_C, ("bow",), out=("boots", "strings"), swell=-1),
    ],
    room={"seconds": 1.6, "seed": 32, "early": 0.014, "dark": 0.55, "bright": 9000},
    lufs=-21,
)
