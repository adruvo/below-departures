"""Fogmoor, day: "Visibility Forty Metres", a slow swing in C minor with glasses in the fog, 84 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BRUSHES, DARK_NYLON, FM, KICK, VIBES
from mixdown import Piece
from pads import FROST
from players import Bass, Comp, Drums, Glints, Pad

TUNE_A = """
    -:.5 G4:.5 C5:.5 Eb5:1.5 D5:1 | C5:2.5 -:1.5 | -:.5 Ab4:.5 C5:.5 F5:1.5 Eb5:1 | D5:1.5 Bb4:.5 Ab4:1 -:1
  | G5:1.5 F5:.5 Eb5:1 Bb4:1 | C5:2 -:.5 Eb5:.5 G5:1 | F5:1 D5:.5 Ab4:1.5 C5:1 | B4:2.5 -:1.5"""
TUNE_A2 = """
    G5:2 F5:.5 Eb5:1.5 | D5:1 C5:.5 G4:1.5 -:1 | C5:.5 Eb5:.5 G5:1 F5:1.5 -:.5 | D5:1 F5:.5 C5:1.5 Bb4:1
  | -:1 Bb4:.5 Eb5:.5 G5:1.5 F5:.5 | Eb5:1 C5:1 Ab4:2 | -:.5 C5:.5 D5:.5 F5:.5 Ab5:1.5 F5:.5 | Eb5:1 D5:.5 B4:1.5 -:1"""
TUNE_B = """
    Eb5:1 G5:.5 Bb5:1.5 G5:1 | F5:2 D5:1 -:1 | Eb5:1.5 C5:.5 Ab4:1 C5:1 | D5:1 F5:.5 Bb4:1.5 -:1
  | Ab5:1.5 G5:.5 Eb5:1 C5:1 | F5:1 Eb5:.5 C5:1.5 A4:1 | Ab4:1 C5:1 F5:1 Eb5:1 | D5:1.5 F5:.5 G5:1 -:1"""
TUNE_C = """
    C5:3.5 -:.5 | Bb4:1.5 G4:.5 D5:2 | F5:3 D5:1 | C5:2 -:2
  | Eb5:3 F5:1 | G5:1.5 Eb5:.5 C5:2 | D5:1 F5:1 Ab5:2 | G5:2 -:2"""

CHOP = [
    ((0, 1.2, -1, "all"), (2.5, 0.6, -2, "top")),
    ((1, 0.5, -1, "all"), (2.5, 1.2, 0, "all")),
    ((0.5, 1.0, -1, "all"), (3, 0.7, -3, "top")),
    ((0, 2.4, 0, "all"), (3.5, 0.4, -4, "top")),
]
STILL = [((0, 3.6, -1, "all"),), ((0, 2.2, -1, "all"), (2.5, 1.3, -4, "top"))]
WALK = [
    ((0, 0.95, 1, 0), (1, 0.9, 3, -2), (2, 0.95, 5, -1), (3, 0.85, "to", -2)),
    ((0, 1.9, 1, 0), (2, 0.95, 5, -1), (3, 0.85, "to", -2)),
    ((0, 0.95, 1, 0), (1, 0.9, 5, -2), (2, 0.95, 8, -2), (3, 0.85, "to", -2)),
]
TWO = [((0, 1.9, 1, 0), (2, 1.8, 5, -2)), ((0, 2.9, 1, 0), (3, 0.8, "to", -4))]
SWEEP = [
    {"brush": "4..7.43..7.4", "hat_foot": "...5.....5.."},
    {"brush": "4..7..4.37..", "hat_foot": "...5.....5.."},
    {"brush": "4.36.4c..7.3", "hat_foot": "...5.....5.."},
]
RIDE = [{"ride": "6..5.36..5.3"}, {"ride": "6..5..6..5.3"}, {"ride": "6..5.36..5.."}]

SONG = Song(
    piece=Piece(
        "visibility_forty_metres",
        "Visibility Forty Metres",
        tempo=84,
        beats=4,
        steps=3,
        masks=("x....x......", "x..x.x..x..x", "x.xx.xx.xx.x"),
        gong=(72, 70, 77, 75),
    ),
    scale="C D Eb F G Ab Bb",
    swing=0.62,
    chairs={
        "keys": Chair(-25.5, Comp("fm_piano", (51, 71), {"": CHOP, "still": STILL}, 0.006, release=0.3), -0.2, -11, 0.8, FM),
        "fog": Chair(-31, Pad("", (55, 77), (1, 3), every=2, partials=FROST), 0.1, -7, 1, AIR),
        "bass": Chair(-27.5, Bass("bass", 28, {"": WALK, "still": TWO}), 0, -22, 0.15, BASS),
        "brushes": Chair(-33, Drums(SWEEP), -0.1, -14, 0.7, BRUSHES),
        "ride": Chair(-39, Drums(RIDE), 0.4, -14, 0.6, BRUSHES),
        "lamps": Chair(-33, Glints("glass", 70, 0.6, 2, 5), 0.4, -6, 0.8, AIR),
        "kick": Chair(-37, Drums([{"kick": "5.....4....."}, {"kick": "5....3......"}], seconds={"kick": 0.4}), 0, -22, 0.2, KICK),
        "guitar_tune": Chair(-24.5, None, 0.1, -11, 0.6, DARK_NYLON),
        "vibes": Chair(-25.5, None, -0.1, -9, 0.7, VIBES),
        "glass": Chair(-27, None, 0.05, -7, 0.7, AIR),
    },
    singers={
        "guitar_tune": Singer("guitar", grace=0.2, late=0.02),
        "vibes": Singer("vibes", legato=0.3, release=0.5, late=0.02),
        "glass": Singer("glass", legato=0.3, release=0.8, late=0.03),
    },
    layers={
        "calm": ("keys", "fog"),
        "run": ("bass", "brushes"),
        "busy": ("ride", "lamps", "kick"),
        "tune": ("guitar_tune", "vibes", "glass"),
    },
    parts=[
        Part("Cm9 | Abmaj7 | Cm9 | G7#5", feel="still", out=("brushes",), swell=-2),
        Part("Cm9 | Cm7/Bb | Fm9 | Bb13 | Ebmaj7 | Abmaj7 | Dm7b5 | G7#5", TUNE_A, ("guitar_tune",), early=0.15),
        Part("Cm9 | Cm9 | Fm9 | Bb9 | Ebmaj9 | Abmaj7 | Dm7b5 | G7#5", TUNE_A2, ("vibes",), early=0.15),
        Part("Ebmaj7 | Bb/D | Abmaj7 | Bb9 | Abmaj7 | F9 | Fm7 | G7sus", TUNE_B, ("guitar_tune", "vibes"), swell=1),
        Part("Cm9 | Abmaj7 | Fm9 | Bb13 | Ebmaj9 | Abmaj7 | Dm7b5 | G7#5", swell=-0.5),
        Part("Fm9 | Ebmaj7 | Bb9 | Fm7 | Abmaj7 | Cm9 | Dm7b5 | G7sus", TUNE_C, ("glass",), feel="still", out=("ride",), swell=-1.5),
    ],
    room={"seconds": 2.2, "seed": 51, "early": 0.02, "dark": 0.7, "bright": 7000},
    lufs=-21,
    fall=5.3,
)
