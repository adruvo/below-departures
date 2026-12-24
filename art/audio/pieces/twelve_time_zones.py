"""Meridian International, day: "Twelve Time Zones" in B minor and D, 96 beats a minute: a hall where it is
always morning somewhere."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BOWED, DARK_NYLON, FM, HARP, KICK, NYLON, PIANO, SHAKERS, THUMBS, VIBES
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Glints, Pad, Wheel

TUNE_A = """
    B4:.5 D5:.5 F#5:2 E5:1 | D5:1 B4:.5 A4:1.5 -:1 | G4:.5 B4:.5 D5:1.5 F#5:.5 G5:1 | F#5:1.5 E5:.5 C#5:1 -:1
  | D5:.5 F#5:.5 A5:2 B5:1 | F#5:1 D5:.5 E5:1.5 B4:1 | E5:1 G5:.5 B5:1.5 A5:1 | F#5:1 E5:1 C#5:1 -:1"""
TUNE_A2 = """
    F#5:1.5 A5:.5 B5:2 | A5:1 F#5:.5 D5:1.5 -:1 | B5:1 G5:.5 D5:1.5 E5:1 | C#5:1 E5:.5 A5:1.5 -:1
  | A5:.5 B5:.5 D6:1.5 A5:.5 F#5:1 | B4:.5 D5:.5 F#5:1.5 E5:.5 D5:1 | G5:1.5 F#5:.5 E5:1 B4:1 | C#5:1 D5:.5 E5:2.5"""
TUNE_B = """
    B5:1.5 A5:.5 G5:1 D5:1 | E5:1 G5:.5 C#5:1.5 -:1 | A5:1.5 F#5:.5 C#5:1 E5:1 | D5:1 F#5:.5 B4:1.5 -:1
  | G5:1 B5:.5 D6:1.5 B5:1 | C#6:1.5 A5:.5 E5:1 G5:1 | F#5:2 A#4:1 C#5:1 | E5:1.5 D5:.5 C#5:1 -:1"""
TUNE_C = """
    D5:3 E5:1 | F#5:2 B4:2 | E5:3 D5:1 | B4:2.5 -:1.5 | G5:3 F#5:1 | E5:1.5 D5:.5 A4:2 | B4:1 A4:1 E5:2 | D5:2.5 -:1.5"""

CLOCKS = ["0 2 4 3 5 4 2 3", "0 3 2 5 4 . 3 4", "0 2 . 4 3 5 . 2", "1 3 2 4 . 5 3 2"]
SPARE = ["0 . 2 . 4 . 3 .", "0 . . 3 . 5 . 2"]
KEYS = [((0, 1.4, -1, "all"), (2.5, 1.3, -2, "all")), ((0, 3.4, -1, "all"),), ((0.5, 2.8, 0, "all"),)]
GUITAR = [
    ((0.5, 0.4, -2, "up"), (1.5, 0.8, 0, "all"), (3, 0.8, -1, "all")),
    ((1, 0.4, -1, "all"), (1.5, 0.4, -4, "up"), (2.5, 1.2, 0, "all")),
]
LINE = [
    ((0, 1.9, 1, 0), (2.5, 0.4, 1, -4), (3, 0.9, 5, -2)),
    ((0, 1.4, 1, 0), (1.5, 0.4, 5, -4), (2, 1.8, 1, -1)),
    ((0, 1.9, 1, 0), (2, 0.9, 5, -1), (3, 0.8, "to", -2)),
]
BEAT = [
    {"kick": "7.....4...6.....", "brush": "....6..3....6..c", "hat_foot": "..3...3...3...3."},
    {"kick": "7.........6..4..", "brush": "....6..b....6...", "hat_foot": "..3...3...3...3."},
    {"kick": "7.....4...6.....", "brush": "....6..3.3..6.3.", "hat_foot": "..3...3...3....."},
]
SAND = [{"shaker_soft": "5.3.4.3.5.3.4.3c"}, {"shaker_soft": "5.3.4.35..3.4.3."}]

SONG = Song(
    piece=Piece(
        "twelve_time_zones",
        "Twelve Time Zones",
        tempo=96,
        beats=4,
        steps=4,
        masks=("x...x.....x.....", "x..x..x...x...x.", "x.x.x.xx..x.x.x."),
        gong=(71, 69, 76, 74),
    ),
    scale="B C# D E F# G A",
    chairs={
        "clocks": Chair(-27, Wheel("harp", (54, 81), {"": CLOCKS, "still": SPARE}, 1.6, 0.05), 0.3, -10, 0.8, HARP),
        "keys": Chair(-27.5, Comp("fm_piano", (52, 73), KEYS, 0.006, release=0.4), -0.25, -9, 0.8, FM),
        "air": Chair(-34, Pad("", (57, 76), (1, 3), partials=FELT), 0, -7, 1, AIR),
        "bass": Chair(-28, Bass("bass", 28, LINE), 0, -22, 0.15, BASS),
        "beat": Chair(-31.5, Drums(BEAT, seconds={"kick": 0.4}), 0, -14, 0.7, KICK),
        "guitar": Chair(-31.5, Comp("guitar", (55, 74), GUITAR, 0.009), -0.45, -12, 0.6, NYLON),
        "sand": Chair(-40, Drums(SAND), 0.4, -14, 0.4, SHAKERS),
        "thumbs": Chair(-35, Glints("kalimba", 74, 0.7, 3, 1.5), 0.5, -9, 0.7, THUMBS),
        "piano_tune": Chair(-24.5, None, 0, -10, 0.7, PIANO),
        "vibes": Chair(-25.5, None, 0.1, -8, 0.7, VIBES),
        "guitar_tune": Chair(-26, None, -0.1, -11, 0.6, DARK_NYLON),
        "bow": Chair(-28.5, None, 0.15, -7, 0.6, BOWED),
    },
    singers={
        "piano_tune": Singer("piano", grace=0.1),
        "vibes": Singer("vibes", legato=0.3, release=0.5, late=0.01),
        "guitar_tune": Singer("guitar", grace=0.2),
        "bow": Singer("psaltery_bowed", legato=0.1, release=0.4, late=0.03),
    },
    layers={
        "calm": ("clocks", "keys", "air"),
        "run": ("bass", "beat"),
        "busy": ("guitar", "sand", "thumbs"),
        "tune": ("piano_tune", "vibes", "guitar_tune", "bow"),
    },
    parts=[
        Part("Bm9 | Gmaj7 | Bm9 | A9sus", feel="still", out=("beat",), swell=-2),
        Part("Bm9 | Bm7 | Gmaj7 | A6 | D | Bm7 | Em9 | F#7sus", TUNE_A, ("piano_tune",)),
        Part("Bm7 | D/A | Gmaj7 | A7sus | Dmaj7 | Bm7 | Em7 | A7sus", TUNE_A2, ("vibes",), early=0.2),
        Part("Gmaj7 | A7 | F#m7 | Bm7 | Gmaj7 | A7 | F#7 | F#7sus", TUNE_B, ("piano_tune", "bow"), swell=1),
        Part("Bm9 | A6 | Gmaj7 | D/F# | Em9 | D | Gmaj7 | A9sus", swell=-0.5),
        Part("Gmaj9 | Bm7 | Em9 | Em7 | Cmaj7 | D | A9sus | D", TUNE_C, ("guitar_tune", "bow"), feel="still", out=("beat", "guitar"), swell=-1.5),
        Part("Bm9 | Gmaj7 | Em9 | F#7sus", swell=0),
    ],
    room={"seconds": 2.6, "seed": 82, "early": 0.028, "dark": 0.6, "bright": 9500},
    lufs=-20.5,
)
