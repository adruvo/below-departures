"""Aurora North, day: "Breath on the Window", a very slow waltz in B minor, 66 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BELLS, BOWED, HARP, MALLETS, SKINS, VIBES
from mixdown import Piece
from pads import FROST
from players import Bass, Drums, Glints, Pad, Wheel

TUNE_A = """
    B4:1 A4:1 E5:1 | D5:2.5 -:.5 | F#5:1 E5:.5 D5:1.5 | A5:2 -:1
  | G5:1.5 F#5:.5 D5:1 | B4:2 -:1 | C#5:1 E5:1 G5:1 | F#5:2.5 -:.5"""
TUNE_B = """
    A5:1 B5:.5 D6:1.5 | C#6:1 A5:1 -:1 | G5:1 A5:.5 B5:1.5 | F#5:2 -:1
  | E5:1 G5:1 B5:1 | A5:1.5 F#5:.5 D5:1 | E5:1 B4:1 D5:1 | C#5:2.5 -:.5"""
TUNE_C = """
    D5:3 | =:1 E5:1 F#5:1 | B4:3 | -:3 | G5:3 | =:1 F#5:1 D5:1 | E5:3 | -:3"""

HARPS = ["0 2 4 3 5 4", "0 3 2 4 . 5", "0 2 . 5 4 3", "0 . 3 4 5 ."]
SPARE = ["0 . 3 . 4 .", "0 . . 4 . 3"]
STEPS = [((0, 2.6, 1, 0),), ((0, 1.7, 1, 0), (2, 0.9, 5, -4))]
SNOW = [{"frame_low": "6.....", "triangle": "...4.."}, {"frame_low": "6...4.", "triangle": "......"}, {"frame_low": "6...c.", "triangle": ".....3"}]
WOOD = [". 2 . 4 . 3 . 5 . 4 . 2", ". 3 . 2 . 4 . . . 5 . 3"]

SONG = Song(
    piece=Piece(
        "breath_on_the_window",
        "Breath on the Window",
        tempo=66,
        beats=3,
        steps=4,
        masks=("x.....x.....", "x..x..x...x.", "x.x.x.x.xx.x"),
        gong=(71, 69, 76, 74),
    ),
    scale="B C# D E F# G A",
    chairs={
        "frost": Chair(-28, Pad("", (55, 76), (0, 1, 3), partials=FROST, early=0.8), 0, -6, 1, AIR),
        "bowed": Chair(-29.5, Pad("vibes_bowed", (62, 79), (2,), every=2, early=0.6, release=2), -0.3, -5, 0.8, VIBES),
        "harp": Chair(-28, Wheel("harp", (47, 76), {"": HARPS, "still": SPARE}, 2.5, 0.08), 0.3, -10, 0.8, HARP),
        "glints": Chair(-37, Glints("glock", 78, 0.5, 2, 2), -0.4, -6, 0.9, BELLS),
        "bass": Chair(-34, Bass("bass", 28, STEPS), 0, -18, 0.15, BASS),
        "snow": Chair(-38, Drums(SNOW), 0.2, -8, 0.7, SKINS),
        "steps": Chair(-38, Wheel("marimba", (62, 81), WOOD, 0.5, 0.2, velocity=1), -0.45, -9, 0.7, MALLETS),
        "chimes": Chair(-26, None, 0.05, -7, 0.7, VIBES),
        "glass": Chair(-28, None, -0.1, -6, 0.7, AIR),
        "bow": Chair(-29, None, 0.15, -6, 0.6, BOWED),
    },
    singers={
        "chimes": Singer("chimes", legato=1, release=1, late=0.02),
        "glass": Singer("glass", legato=0.4, release=1, late=0.04),
        "bow": Singer("psaltery_bowed", legato=0.2, release=0.5, late=0.04),
    },
    layers={
        "calm": ("frost", "bowed"),
        "run": ("harp", "glints"),
        "busy": ("bass", "snow", "steps"),
        "tune": ("chimes", "glass", "bow"),
    },
    parts=[
        Part("Bm9 | Bm9 | Gmaj7 | Gmaj7", feel="still", swell=-1.5),
        Part("Bm7 | Bm9 | D | D/F# | Gmaj7 | Em7 | A7sus | Bm7", TUNE_A, ("chimes",)),
        Part("Gmaj7 | A6 | Em9 | Bm7", feel="still", swell=-1),
        Part("Gmaj7 | A6 | Em7 | Bm7 | Cmaj7 | D | Em9 | A6", TUNE_B, ("chimes", "bow"), swell=1),
        Part("Bm9 | D/A | Gmaj7 | Em9", swell=-0.5),
        Part("Gmaj7 | Gmaj7 | Em9 | Em9 | Cmaj7 | Cmaj7#11 | A6 | A7sus", TUNE_C, ("glass",), feel="still", swell=-1),
        Part("Bm9 | Bm9 | Gmaj7 | A6", swell=-1),
    ],
    room={"seconds": 3.4, "seed": 72, "early": 0.03, "dark": 0.62, "low": 160, "bright": 11000},
    lufs=-21.5,
    fall=5.2,
)
