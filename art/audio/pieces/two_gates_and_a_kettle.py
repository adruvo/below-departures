"""Puddleton Regional, day: "Two Gates and a Kettle", an easy swing in F, 104 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BRUSHES, KICK, PIANO, REEDS, STEEL, WOOD
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Pad

A = "Fmaj7 | Dm7 | Gm7 | C9 | Am7 | D7b9 | Gm9 | C13"
TUNE_A = """
    D5:1.5 C5:.5 G5:2 | F5:2.5 -:.5 A5:1 | Bb5:1.5 A5:.5 G5:1 F5:1 | G5:1.5 E5:.5 D5:1 -:1
  | E5:1 G5:1 C6:2 | A5:1.5 F#5:.5 Eb5:1 D5:1 | Bb4:1 D5:1 A5:1.5 G5:.5 | E5:2 -:2"""
TUNE_A2 = """
    -:.5 D5:.5 C5:.5 G5:1.5 A5:1 | F5:1.5 Eb5:.5 C5:1 -:1 | D5:1 F5:.5 A5:1.5 G5:1 | F5:1 Db5:1.5 Bb4:.5 C5:1
  | C5:1 F5:.5 A5:1.5 C6:1 | Eb6:1 C6:.5 A5:1.5 F#5:1 | G5:1 E5:.5 D5:1.5 Bb4:1 | C5:1 A4:.5 F5:1.5 -:1"""
TUNE_B = """
    D5:1 D5:.5 F5:1.5 A5:1 | G#5:1.5 F5:.5 D5:1 B4:1 | C5:1 F5:1 A5:2 | F#5:1.5 A5:.5 C6:1 A5:1
  | Bb5:1 Bb5:.5 D6:1.5 C6:1 | B5:1.5 G5:.5 F5:1 D5:1 | G5:2 F5:1 D5:1 | E5:1.5 D5:.5 C5:1 -:1"""
TUNE_C = """
    -:1 A5:1 E5:2 | =:.5 D5:.5 F5:1 E5:2 | -:1 A5:1 C6:2 | B5:1.5 A5:.5 E5:2
  | -:1 Bb5:1 A5:2 | =:.5 G5:.5 Bb5:1 D5:2 | C#5:1 E5:1 G5:1 Bb5:1 | A5:2 G5:1 -:1"""
TUNE_A3 = """
    D5:1.5 C5:.5 G5:1 A5:1 | F5:3 -:1 | D5:.5 F5:.5 Bb5:1.5 A5:.5 F5:1 | G5:1 E5:1 -:2
  | E5:.5 G5:.5 A5:1 C6:2 | Eb6:1 D6:.5 C6:.5 A5:1 F#5:1 | Bb5:1.5 A5:.5 F5:1 D5:1 | A5:1.5 G5:.5 E5:1 -:1"""

STRIDE = [
    ((0, 0.9, -4, "low"), (1, 0.4, -1, "top"), (2.5, 0.5, -2, "top")),
    ((0, 0.9, -4, "low"), (1.5, 0.9, 0, "top"), (3, 0.4, -3, "top")),
    ((0.5, 0.5, -3, "top"), (2, 1.2, 0, "all")),
    ((0, 1.6, -1, "all"), (2.5, 0.4, -3, "top"), (3.5, 0.5, -2, "top")),
]
HELD = [((0, 3.4, -1, "all"),), ((0, 1.8, -2, "all"), (2.5, 1.3, -1, "top"))]
STRUM = [
    ((0.5, 0.3, -3, "up"), (1, 0.5, 0, "all"), (2.5, 0.3, -3, "up"), (3, 0.5, 0, "all"), (3.5, 0.3, -4, "up")),
    ((1, 0.5, 0, "all"), (1.5, 0.3, -4, "up"), (3, 0.5, -1, "all")),
    ((0, 0.4, -5, "all"), (1, 0.5, 0, "all"), (2.5, 0.3, -3, "up"), (3, 0.6, 0, "all")),
]
WALK = [
    ((0, 0.9, 1, 0), (1, 0.8, 3, -2), (2, 0.9, 5, -1), (3, 0.8, "to", -2)),
    ((0, 1.8, 1, 0), (2, 0.9, 5, -1), (3, 0.8, "to", -2)),
    ((0, 1.4, 1, 0), (1.5, 0.4, 1, -5), (2, 1.6, 5, -1)),
]
TWO = [((0, 1.7, 1, 0), (2, 1.6, 5, -2)), ((0, 2.8, 1, 0), (3, 0.8, "to", -4))]
CLOPS = [
    {"wood": "..4...6...3.", "wood_low": "6.....5....d"},
    {"wood": "..5..3..6...", "wood_low": "5.....6..3.."},
    {"wood": "c.4...5..3..", "wood_low": "6....4......"},
]
SWEEPS = [
    {"brush": "3..7.43..7.4", "hat_foot": "...5.....5.."},
    {"brush": "3..7..3.47.b", "hat_foot": "...5.....5.."},
    {"brush": "4..6.4c..7.4", "hat_foot": "...5.....5.."},
]
FEET = [{"kick": "6.....5....."}, {"kick": "6....45....."}]

SONG = Song(
    piece=Piece(
        "two_gates_and_a_kettle",
        "Two Gates and a Kettle",
        tempo=104,
        beats=4,
        steps=3,
        masks=("x....x......", "x....x..x...", "x....x..x..x"),
        gong=(74, 72, 79, 77),
    ),
    scale="F G A Bb C D E",
    swing=0.62,
    chairs={
        "piano": Chair(-25, Comp("piano", (50, 69), {"": STRIDE, "still": HELD}, release=0.12), -0.2, -15, 0.8, PIANO),
        "air": Chair(-36, Pad("", (55, 74), (1, 2), every=2, partials=FELT), 0.1, -8, 1, AIR),
        "bass": Chair(-28, Bass("bass", 29, {"": WALK, "still": TWO}), 0, -26, 0.15, BASS),
        "blocks": Chair(-34, Drums(CLOPS, fill={"wood": "5.45.46.57.6"}), 0.45, -14, 0.5, WOOD),
        "brushes": Chair(-33, Drums(SWEEPS), -0.1, -16, 0.7, BRUSHES),
        "strums": Chair(-29.5, Comp("strumstick", (57, 76), STRUM, 0.012, velocity=1), 0.4, -15, 0.6, STEEL),
        "kick": Chair(-36, Drums(FEET, seconds={"kick": 0.4}), 0, -24, 0.2, KICK),
        "piano_tune": Chair(-23.5, None, 0.05, -13, 0.7, PIANO),
        "harmonica": Chair(-25.5, None, -0.15, -10, 0.5, REEDS),
        "pick_tune": Chair(-26.5, None, 0.25, -13, 0.6, STEEL),
    },
    singers={
        "piano_tune": Singer("piano", grace=0.15),
        "harmonica": Singer("harmonica", legato=0.02, release=0.1, grace=0.2, late=0.02),
        "pick_tune": Singer("strumstick", down=12, grace=0.1),
    },
    layers={
        "calm": ("piano", "air"),
        "run": ("bass", "blocks", "brushes"),
        "busy": ("strums", "kick"),
        "tune": ("piano_tune", "harmonica", "pick_tune"),
    },
    parts=[
        Part("F6 | Dm7 | Gm7 | C9", feel="still", out=("blocks",), swell=-2),
        Part(A, TUNE_A, ("piano_tune",)),
        Part("Fmaj7 | F9 | Bbmaj7 | Bbm6 | F/A | D7b9 | C13 | F69", TUNE_A2, ("harmonica",), early=0.2),
        Part("Bbmaj7 | Bdim7 | F/C | D7 | Gm7 | G9 | C9sus | C13", TUNE_B, ("piano_tune", "pick_tune"), swell=1),
        Part("F6 | D7 | G9 | C9 | F6 | D7 | Gm7 | C9", swell=-0.5),
        Part("Dm9 | G13 | Dm9 | G13 | Gm9 | C9 | A7b9 | C13", TUNE_C, ("harmonica",), feel="still", out=("strums",), swell=-1.5),
        Part(A, TUNE_A3, ("piano_tune", "harmonica"), swell=1, early=0.3),
        Part("Fmaj7 | Dm7 | Gm7 | C9sus", feel="still", out=("strums",), swell=-1.5),
    ],
    room={"seconds": 0.9, "seed": 21, "early": 0.01, "dark": 0.5, "bright": 8500},
)
