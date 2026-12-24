"""Dune Gate, day: "Wells and Runways", a camel's walk in E, half dark, 100 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, DARK_NYLON, HARP, NYLON, PIPE, SHAKERS, SKINS, STEEL, THUMBS
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Pad, Wheel

# The scale has the narrow second step of the desert, F over E, and G sharp as well as G.
TUNE_A = """
    E5:1.5 F5:.5 E5:.5 D5:.5 B4:1 | C5:1 D5:.5 E5:1.5 -:1 | F5:1 E5:.5 C5:.5 A4:2 | B4:2.5 -:1.5
  | G#4:.5 B4:.5 E5:1 D5:1.5 C5:.5 | A4:1 C5:.5 E5:1.5 C5:1 | D5:.5 F5:.5 A5:1 F5:.5 D5:1.5 | E5:3 -:1"""
TUNE_A2 = """
    B5:1 A5:.5 G#5:1.5 E5:1 | F5:.5 E5:.5 C5:1 A5:1.5 -:.5 | A5:1 F5:.5 E5:.5 C5:1 A4:1 | G#4:1 B4:.5 D5:1.5 -:1
  | E5:.5 G#5:.5 B5:1.5 A5:.5 G#5:1 | A5:1.5 E5:.5 C5:1 E5:1 | F5:1 D5:.5 A4:.5 D5:1 F5:1 | E5:1 B4:2 -:1"""
TUNE_B = """
    E5:1 G5:.5 C6:1.5 B5:1 | A5:1.5 G5:.5 D5:1 B4:1 | A4:.5 C5:.5 E5:1 A5:2 | G5:1 E5:.5 B4:1.5 -:1
  | F5:1 A5:1 C6:1.5 A5:.5 | G5:1 E5:.5 C5:1.5 D5:1 | F5:1.5 E5:.5 D5:1 A4:1 | B4:1 D5:.5 G#5:1.5 -:1"""
TUNE_C = """
    E5:4 | =:1 F5:.5 E5:1.5 C5:1 | A4:4 | =:1 -:3 | D5:3 F5:1 | A5:1.5 F5:.5 E5:1 D5:1 | E5:3 C5:1 | B4:3 -:1"""

STEP = [
    ((0, 1.1, 1, 0), (1.5, 0.4, 5, -4), (2.5, 1.2, 1, -1)),
    ((0, 1.1, 1, 0), (1.5, 0.9, 5, -3), (3, 0.8, 1, -2)),
    ((0, 1.1, 1, 0), (2, 0.4, 8, -5), (2.5, 1.2, 5, -1)),
]
HARPS = ["0 . 2 3 . 4 2 .", "0 2 . 3 . 4 . 2", "0 . 3 . 4 2 . 3"]
SPARE = ["0 . . 2 . . 4 .", "0 . 3 . . 2 . ."]
OUD = [
    ((0, 0.4, -2, "low"), (0.75, 0.3, -4, "low"), (1.5, 0.5, 0, "top"), (3, 0.5, -1, "top")),
    ((0, 0.4, -2, "low"), (1, 0.4, -1, "top"), (1.5, 0.4, -3, "top"), (2.5, 0.8, 0, "all")),
    ((0.5, 0.4, -2, "top"), (1.5, 0.4, 0, "top"), (2.5, 0.4, -3, "low"), (3, 0.6, 0, "top")),
]
HOOVES = [
    {"frame_low": "7.....5...6.....", "frame_small": "....4.......5..3"},
    {"frame_low": "7.....5...6...b.", "frame_small": "...34.......5..."},
    {"frame_low": "7.........6.....", "frame_small": "....4..3....5.3."},
]
CLAY = [
    {"darbuka_low": "6.....5...6.....", "darbuka_high": "...34.3.4...5.33"},
    {"darbuka_low": "6.....5...6.....", "darbuka_high": "..3.4..3..3.5..b"},
]
SAND = [{"tambourine_shake": "4.3.5.3.4.3.5.3."}, {"tambourine_shake": "4.3.5.3.4.b.5.34"}]
THUMB = [". . 2 . 4 . 3 .", ". 3 . 5 . . 4 .", "4 . . 3 . 5 . ."]

SONG = Song(
    piece=Piece(
        "wells_and_runways",
        "Wells and Runways",
        tempo=100,
        beats=4,
        steps=4,
        masks=("x.....x...x.....", "x..x..x...x.x...", "x..xx.x.x.x.x..x"),
        gong=(69, 67, 74, 72),
    ),
    scale="E F G A B C D",
    chairs={
        "harp": Chair(-25.5, Wheel("harp", (52, 76), {"": HARPS, "still": SPARE}, 2, 0.08), -0.25, -13, 0.8, HARP),
        "air": Chair(-33, Pad("", (57, 74), (0, 2), every=2, partials=FELT), 0.1, -9, 1, AIR),
        "bass": Chair(-28, Bass("bass", 28, STEP), 0, -22, 0.15, BASS),
        "hooves": Chair(-31.5, Drums(HOOVES), 0.1, -14, 0.5, SKINS),
        "oud": Chair(-30.5, Comp("guitar", (52, 71), OUD, 0.007), 0.35, -14, 0.6, NYLON),
        "clay": Chair(-34, Drums(CLAY), -0.4, -14, 0.6, SKINS),
        "sand": Chair(-41, Drums(SAND), 0.4, -16, 0.5, SHAKERS),
        "thumbs": Chair(-34, Wheel("kalimba", (64, 86), THUMB, 2, 0.2), -0.45, -11, 0.7, THUMBS),
        "guitar_tune": Chair(-24.5, None, 0.1, -12, 0.6, DARK_NYLON),
        "strings_tune": Chair(-25.5, None, -0.1, -12, 0.6, STEEL),
        "pipe": Chair(-25.5, None, 0, -8, 0.5, PIPE),
        "thumb_tune": Chair(-27, None, 0.2, -11, 0.6, THUMBS),
    },
    singers={
        "guitar_tune": Singer("guitar", grace=0.3),
        "strings_tune": Singer("strumstick", down=12, grace=0.3),
        "pipe": Singer("recorder", legato=0.04, release=0.15, grace=0.25, late=0.02),
        "thumb_tune": Singer("kalimba", legato=1, release=0.3),
    },
    layers={
        "calm": ("harp", "air"),
        "run": ("bass", "hooves"),
        "busy": ("oud", "clay", "sand", "thumbs"),
        "tune": ("guitar_tune", "strings_tune", "pipe", "thumb_tune"),
    },
    parts=[
        Part("E | Fmaj7 | E | E7", feel="still", out=("clay",), swell=-2),
        Part("E | Am | Fmaj7 | E7 | E7 | Am | Dm | E", TUNE_A, ("guitar_tune",)),
        Part("E | Am | Fmaj7 | E7 | E | Am | Dm7 | E", TUNE_A2, ("pipe",)),
        Part("C | G | Am | Em7 | Fmaj7 | C | Dm7 | E7", TUNE_B, ("strings_tune", "thumb_tune"), swell=1),
        Part("E | Fmaj7 | Dm7 | E | Am | G6 | Fmaj7 | E7", swell=-0.5),
        Part("Am | Am/G | Fmaj7 | Fmaj7 | Dm7 | Dm7 | Am/E | E7", TUNE_C, ("pipe",), feel="still", out=("clay", "sand"), swell=-1.5),
        Part("E | Fmaj7 | Dm7 | E | Am | Fmaj7", swell=0),
    ],
    room={"seconds": 1.9, "seed": 62, "early": 0.032, "dark": 0.5, "bright": 9000},
    lufs=-20.5,
)
