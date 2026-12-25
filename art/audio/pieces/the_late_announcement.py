"""Fogmoor, day: "The Late Announcement", an easy bossa in F minor behind thick glass, 92 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BRUSHES, DARK_NYLON, FM, HANDS, NYLON, PIANO, SHAKERS, VIBES
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Glints, Pad

TUNE_A = """
    C5:1 Ab4:.5 F5:1.5 -:1 | Eb5:.5 F5:.5 Ab5:1.5 G5:.5 Eb5:1 | Db5:2 F5:1 Bb4:1 | C5:.5 Db5:.5 G5:1.5 E5:.5 -:1
  | -:.5 F5:.5 G5:.5 Ab5:1.5 C5:1 | Bb4:1.5 Db5:.5 F5:1 Ab5:1 | G5:1 F5:.5 Db5:1.5 Bb4:1 | C5:1 E5:.5 G4:1.5 -:1"""
TUNE_A2 = """
    -:1 F5:.5 G5:.5 Ab5:1 G5:.5 F5:.5 | C5:2.5 -:1.5 | -:.5 Db5:.5 F5:.5 Ab5:.5 C6:1.5 Ab5:.5 | Bb5:1 G5:.5 E5:1.5 -:1
  | Ab5:1 F5:.5 C5:1.5 Eb5:1 | F5:1.5 Db5:.5 Bb4:2 | -:.5 G4:.5 Bb4:.5 Db5:.5 F5:1.5 Eb5:.5 | E5:1 Db5:.5 C5:1.5 -:1"""
TUNE_B = """
    F5:1.5 Eb5:.5 Db5:1 Ab4:1 | C5:1 Eb5:.5 G5:1.5 -:1 | C5:1 Db5:.5 F5:1.5 Ab5:1 | G5:1 Eb5:1 Bb4:1.5 -:.5
  | Ab5:1.5 F5:.5 Db5:1 C5:1 | B4:.5 D5:.5 F5:1 Ab5:1.5 -:.5 | G5:1 Eb5:.5 C5:1.5 D5:1 | E5:1.5 G5:.5 Bb5:1 -:1"""
TUNE_C = """
    Ab4:3 C5:1 | F5:2.5 -:1.5 | G4:3 Bb4:1 | Eb5:2.5 -:1.5
  | F5:3 Ab5:1 | Db5:1.5 C5:.5 Bb4:2 | G4:1 Bb4:1 F5:1 Db5:1 | C5:2.5 -:1.5"""

BOSSA = [
    ((0, 0.8, -3, "low"), (0.5, 0.5, 0, "top"), (1.5, 0.8, -1, "top"), (3, 0.8, -1, "top")),
    ((0, 0.8, -3, "low"), (1, 0.5, 0, "top"), (2, 0.8, -4, "low"), (2.5, 1.1, 0, "top")),
    ((0, 0.8, -3, "low"), (0.5, 0.5, -1, "top"), (2, 0.8, -4, "low"), (2.5, 0.5, 0, "top"), (3.5, 0.5, -2, "top")),
]
STILL = [((0, 3.4, -1, "up"),), ((0, 1.6, -2, "low"), (1, 2.6, -1, "top"))]
KEYS = [((0, 1.4, -1, "all"), (2.5, 1.3, -2, "all")), ((1.5, 2.2, 0, "all"),), ((0.5, 0.8, -1, "all"), (2, 1.6, -1, "top"))]
LINE = [
    ((0, 1.4, 1, 0), (1.5, 0.4, 5, -4), (2, 1.4, 5, -1), (3.5, 0.4, "to", -4)),
    ((0, 1.4, 1, 0), (2, 1.7, 5, -1)),
    ((0, 1.4, 1, 0), (1.5, 0.4, 1, -5), (2, 0.9, 5, -1), (3, 0.8, "to", -3)),
]
STIR = [
    {"brush": "5.3.4.35.3.4.3.4", "cajon_low": "6.....4.6.....b."},
    {"brush": "5.3.4.35.3.4.b.4", "cajon_low": "6.....4.6......."},
    {"brush": "5.3.4.3.5.34.3.4", "cajon_low": "6..c....6....4.."},
]
CROSS = [{"wood": "5.....5.....4...", "shaker_soft": "4.3.5.3.4.3.5.3."}, {"wood": "5..4......5.....", "shaker_soft": "4.3.5.3.4.3b5.3."}]

SONG = Song(
    piece=Piece(
        "the_late_announcement",
        "The Late Announcement",
        tempo=92,
        beats=4,
        steps=4,
        masks=("x.....x...x.....", "x..x..x...x..x..", "x..xx.x.x.x..x.x"),
        gong=(65, 63, 70, 68),
    ),
    scale="F G Ab Bb C Db Eb",
    chairs={
        "guitar": Chair(-25.5, Comp("guitar", (48, 69), {"": BOSSA, "still": STILL}, 0.01), 0.25, -13, 0.7, NYLON),
        "air": Chair(-33, Pad("", (56, 76), (1, 3), every=2, partials=FELT), -0.1, -7, 1, AIR),
        "bass": Chair(-28, Bass("bass", 28, LINE), 0, -22, 0.15, BASS),
        "brushes": Chair(-33, Drums(STIR), -0.1, -14, 0.7, HANDS),
        "keys": Chair(-31.5, Comp("fm_piano", (55, 75), KEYS, 0.006, release=0.3), -0.4, -10, 0.8, FM),
        "cross": Chair(-40, Drums(CROSS), 0.45, -13, 0.5, SHAKERS),
        "lamps": Chair(-35, Glints("vibes_bowed", 72, 0.4, 1, 5), 0.3, -6, 0.8, BRUSHES),
        "vibes": Chair(-24.5, None, -0.1, -9, 0.7, VIBES),
        "guitar_tune": Chair(-24.5, None, 0.1, -11, 0.6, DARK_NYLON),
        "piano_tune": Chair(-25.5, None, 0, -10, 0.7, PIANO),
    },
    singers={
        "vibes": Singer("vibes", legato=0.3, release=0.5, late=0.02, grace=0.1),
        "guitar_tune": Singer("guitar", grace=0.2, late=0.015),
        "piano_tune": Singer("piano", grace=0.1, late=0.015),
    },
    layers={
        "calm": ("guitar", "air"),
        "run": ("bass", "brushes"),
        "busy": ("keys", "cross", "lamps"),
        "tune": ("vibes", "guitar_tune", "piano_tune"),
    },
    parts=[
        Part("Fm9 | Bbm9 | Fm9 | C7#5", feel="still", out=("brushes",), swell=-2),
        Part("Fm7 | Ab6 | Bbm7 | C7b9 | Fm9 | Bbm7 | Gm7b5 | C7", TUNE_A, ("vibes",), early=0.15),
        Part("Fm9 | Fm7 | Dbmaj7 | C7 | Fm7 | Bbm7 | Gm7b5 | C7b9", TUNE_A2, ("piano_tune",), early=0.15),
        Part("Dbmaj7 | Cm7 | Dbmaj7 | Eb9 | Bbm9 | Bdim7 | Cm7 | C7", TUNE_B, ("guitar_tune", "vibes"), swell=1),
        Part("Fm9 | Fm/Eb | Dbmaj7 | C7 | Bbm7 | Eb9 | Gm7b5 | C7#5", swell=-0.5),
        Part("Dbmaj7 | Fm7 | Cm7 | Abmaj7 | Bbm9 | Bbm7 | Gm7b5 | C7", TUNE_C, ("piano_tune",), feel="still", out=("cross",), swell=-1.5),
        Part("Fm9 | Dbmaj7 | Gm7b5 | C7#5", swell=-1),
    ],
    room={"seconds": 2.2, "seed": 52, "early": 0.02, "dark": 0.7, "bright": 7000},
    lufs=-21,
    fall=5.2,
)
