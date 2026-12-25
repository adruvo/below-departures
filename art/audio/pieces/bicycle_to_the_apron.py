"""Puddleton Regional, day: "Bicycle to the Apron", a light two-beat in B flat, 116 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BRUSHES, KICK, PIANO, PIPE, SHAKERS, STEEL, WOOD
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Pad, Wheel

A = "Bb6 | Gm7 | Cm7 | F9 | Dm7 | G7b9 | Cm9 | F13"
TUNE_A = """
    F5:.5 D5:.5 G5:1 F5:1 C5:1 | Bb4:2 -:1 D5:.5 F5:.5 | G5:1 Eb5:.5 D5:.5 C5:1 G4:1 | A4:1.5 C5:.5 Eb5:1 -:1
  | D5:.5 F5:.5 A5:1.5 F5:.5 C5:1 | B4:1 D5:.5 F5:.5 Ab5:1 G5:1 | Bb5:1.5 G5:.5 Eb5:1 D5:1 | F5:1 D5:1 -:2"""
TUNE_A2 = """
    -:1 F5:.5 G5:.5 Bb5:1.5 G5:.5 | F5:1 D5:.5 Bb4:1.5 -:1 | -:.5 C5:.5 Eb5:.5 G5:.5 Bb5:1 A5:1 | G5:1.5 F5:.5 C5:2
  | A5:1 F5:.5 D5:1.5 E5:1 | F5:1 D5:1 B4:1 D5:1 | Eb5:.5 D5:.5 Eb5:.5 G5:.5 Bb5:2 | A5:1 D5:1.5 -:1.5"""
TUNE_B = """
    G5:2 Eb5:1 Bb4:1 | C5:.5 Eb5:.5 Gb5:1 Bb5:1.5 -:.5 | A5:1 F5:1 D5:2 | F5:.5 D5:.5 B4:1 G5:1.5 -:.5
  | G5:1 E5:1 C5:1 Bb4:1 | D5:.5 E5:.5 G5:1 Bb5:2 | A5:1.5 G5:.5 F5:1 Eb5:1 | C5:1 Eb5:.5 A4:1.5 -:1"""
TUNE_C = """
    D5:3 F5:1 | Bb5:2 A5:1 F5:1 | G5:3 -:1 | Bb5:1.5 G5:.5 Eb5:2
  | D5:1.5 Bb4:.5 F5:2 | E5:1.5 D5:.5 Bb4:1 -:1 | C5:1 D5:1 Eb5:1 G5:1 | A5:2 -:2"""
TUNE_A3 = """
    G5:.5 F5:.5 C6:1 Bb5:1.5 -:.5 | D5:1 F5:.5 G5:.5 Bb5:2 | Eb5:1.5 D5:.5 C5:1 Bb4:1 | C5:.5 Eb5:.5 G5:1 A5:1 -:1
  | F5:1 A5:.5 C6:1.5 A5:1 | Ab5:1 F5:.5 D5:1.5 B4:1 | C5:.5 D5:.5 Eb5:1 G5:1 Bb5:1 | A5:.5 G5:.5 F5:1.5 -:1.5"""

STRUM = [
    ((0, 0.4, -5, "low"), (1, 0.4, 0, "all"), (1.5, 0.3, -4, "up"), (2.5, 0.3, -3, "up"), (3, 0.5, -1, "all")),
    ((0, 0.4, -5, "low"), (1, 0.4, 0, "all"), (2, 0.4, -5, "low"), (3, 0.4, 0, "all"), (3.5, 0.3, -4, "up")),
    ((0.5, 0.3, -4, "up"), (1, 0.5, 0, "all"), (2.5, 0.3, -2, "up"), (3.5, 0.4, -2, "all")),
]
SLOW_STRUM = [((0, 1.8, -1, "all"), (2, 1.6, -3, "up")), ((0, 1.4, -1, "all"), (1.5, 0.4, -5, "up"), (3, 0.9, -3, "all"))]
WHEEL = ["0 . 2 . 3 . 4 2", ". 1 . 3 . 2 4 .", "0 2 . 4 . 3 . 1"]
SOFT_WHEEL = ["0 . 2 . 4 . 3 .", "1 . 3 . . 4 2 ."]
TWO_BEAT = [
    ((0, 1.2, 1, 0), (2, 1.1, 5, -1)),
    ((0, 1.2, 1, 0), (2, 0.8, 5, -1), (3, 0.7, "to", -3)),
    ((0, 0.9, 1, 0), (1.5, 0.4, 5, -4), (2, 1.2, 5, -1)),
]
SPOKES = [
    {"wood": "..3..5..3.c.5...", "wood_low": "6.......5......c"},
    {"wood": "..3..5....4.5..3", "wood_low": "6..b....5......."},
    {"wood": "c.3...5.3...5.c.", "wood_low": "6.......5..4...."},
]
BRUSH = [{"brush": "3.4.7.4.3.4.7.4c"}, {"brush": "3.4.7.4.3.b.7.4."}, {"brush": "4..37.4.3.4.7..4"}]

SONG = Song(
    piece=Piece(
        "bicycle_to_the_apron",
        "Bicycle to the Apron",
        tempo=116,
        beats=4,
        steps=4,
        masks=("x...x.....x.....", "x..x..x...x..x..", "x..x..x.x.x..xx."),
        gong=(67, 65, 72, 70),
    ),
    scale="Bb C D Eb F G A",
    swing=0.55,
    chairs={
        "strums": Chair(-26, Comp("strumstick", (55, 74), {"": STRUM, "still": SLOW_STRUM}, 0.013), 0.25, -15, 0.6, STEEL),
        "air": Chair(-35, Pad("", (55, 74), (0, 2), every=2, partials=FELT), -0.1, -8, 1, AIR),
        "bass": Chair(-28, Bass("bass", 29, TWO_BEAT), 0, -26, 0.15, BASS),
        "spokes": Chair(-34, Drums(SPOKES, fill={"wood": "5.4.55.4.6.56.7."}), 0.45, -14, 0.5, WOOD),
        "brushes": Chair(-33.5, Drums(BRUSH), -0.15, -16, 0.7, BRUSHES),
        "piano": Chair(-30, Wheel("piano", (58, 82), {"": WHEEL, "still": SOFT_WHEEL}, 0.8, 0.15), -0.35, -14, 0.8, PIANO),
        "shaker": Chair(-39, Drums([{"shaker_a": "5.3.6.3.5.3.6.3b"}]), -0.4, -18, 0.4, SHAKERS),
        "kick": Chair(-36, Drums([{"kick": "6...4...5...4..."}], seconds={"kick": 0.4}), 0, -24, 0.2, KICK),
        "whistle": Chair(-24.5, None, 0.1, -11, 0.5, PIPE),
        "piano_tune": Chair(-24, None, -0.05, -13, 0.7, PIANO),
        "pick_tune": Chair(-26, None, 0.2, -13, 0.6, STEEL),
    },
    singers={
        "whistle": Singer("recorder", legato=0.04, release=0.1, grace=0.15, late=0.02),
        "piano_tune": Singer("piano", grace=0.12),
        "pick_tune": Singer("strumstick", down=12, grace=0.1),
    },
    layers={
        "calm": ("strums", "air"),
        "run": ("bass", "spokes", "brushes"),
        "busy": ("piano", "shaker", "kick"),
        "tune": ("whistle", "piano_tune", "pick_tune"),
    },
    parts=[
        Part("Bb6 | Ebmaj7 | Bb/D | F9sus", feel="still", out=("brushes",), swell=-2),
        Part(A, TUNE_A, ("whistle",)),
        Part("Bb6 | Gm7 | Cm7 | F9 | Dm7 | G7b9 | Cm9 | F13", TUNE_A2, ("piano_tune",), early=0.2),
        Part("Ebmaj7 | Ebm6 | Bb/D | G7 | C9 | C9 | Cm7 | F9", TUNE_B, ("whistle", "pick_tune"), swell=1),
        Part("Bb6 | Bbdim7 | Cm7 | F9 | Dm7 | Dbdim7 | Cm7 | F13", swell=-0.5),
        Part("Gm9 | Bbmaj7 | Ebmaj9 | Ebm6 | Bb/D | C9 | Cm7 | F13sus", TUNE_C, ("pick_tune",), feel="still", swell=-1.5),
        Part(A, TUNE_A3, ("whistle", "piano_tune"), swell=1, early=0.2),
        Part("Ebmaj7 | Ebm6 | Dm7 | G7b9 | Cm7 | F9sus | Bb6 | F13", swell=-0.5),
        Part("Bb6 | Gm7 | Cm9 | F9sus", feel="still", out=("brushes",), swell=-1.5),
    ],
    room={"seconds": 0.9, "seed": 22, "early": 0.01, "dark": 0.5, "bright": 8500},
)
