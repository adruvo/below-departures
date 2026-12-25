"""Dune Gate, day: "Shade at Noon", seven eighths in D for harp and thumb piano, 236 eighths a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BELLS, DARK_NYLON, HARP, PIPE, SHAKERS, SKINS, THUMBS
from mixdown import Piece
from pads import FELT
from players import Bass, Drums, Glints, Pad, Wheel

# Seven is three, two and two; one beat here is an eighth.
TUNE_A = """
    A4:2 D5:1 F#5:2 E5:2 | D5:3 C5:2 A4:2 | B4:2 D5:1 G5:2 F#5:2 | E5:5 -:2
  | A5:3 E5:2 F#5:2 | E5:2 D5:1 C5:2 E5:2 | D5:3 B4:2 A4:2 | D5:5 -:2"""
TUNE_A2 = """
    F#5:1 E5:1 A5:1 D5:4 | E5:2 G5:1 C5:2 -:2 | B4:1 D5:1 G5:1 B5:2 A5:2 | G5:3 E5:2 -:2
  | F#5:2 A5:1 D6:2 A5:2 | C6:3 G5:2 E5:2 | B5:2 A5:1 G5:2 D5:2 | E5:3 -:4"""
TUNE_B = """
    D5:3 F5:2 A5:2 | G5:2 F5:1 D5:2 -:2 | C5:3 E5:2 G5:2 | A5:5 -:2
  | Bb5:3 A5:2 F5:2 | G5:2 E5:1 C5:4 | F5:1 G5:1 A5:1 C6:2 A5:2 | E5:2 G5:1 C#5:2 -:2"""
TUNE_C = """
    A5:7 | =:3 F#5:2 D5:2 | E5:7 | =:3 -:4 | G5:7 | =:3 D5:2 B4:2 | F#5:3 E5:2 D5:2 | A4:5 -:2"""

RUN = ["0 2 4 3 5 4 2", "0 3 2 4 . 5 3", "0 2 . 4 3 . 5", "1 2 4 . 5 3 2"]
SPARE = ["0 . 2 3 . 4 .", "0 . . 3 . 5 .", "0 2 . 4 . . 3"]
THUMB = [". 2 4 . 3 . 5", "3 . 2 . 4 . 3", ". 3 . 5 . 4 2", "2 . 4 3 . . 5"]
GROUND = [
    ((0, 2.7, 1, 0), (3, 1.8, 5, -2), (5, 1.7, 1, -2)),
    ((0, 2.7, 1, 0), (5, 1.6, "to", -2)),
    ((0, 1.7, 1, 0), (2, 0.8, 1, -5), (3, 3.5, 5, -1)),
]
FRAME = [
    {"frame_low": "7.....5...4...", "frame_small": "..3.4...4.3.5."},
    {"frame_low": "7.....5.......", "frame_small": "..3.4.b...4.53"},
    {"frame_low": "7...b.5...4...", "frame_small": "..4...3.4...5."},
]
CLAY = [
    {"darbuka_low": "6.....4.......", "darbuka_high": "..3.5...3.5.3."},
    {"darbuka_low": "6.....4...3...", "darbuka_high": "..3.5..34...5b"},
    {"darbuka_low": "6.........4...", "darbuka_high": "....5.3.5.3.4."},
]
SAND = [{"shaker_soft": "5.3.3.5.3.5.3."}, {"shaker_soft": "5.3.3.5.3.5.3c"}, {"shaker_soft": "5.3.b.5.3.4.3."}]

SONG = Song(
    piece=Piece(
        "shade_at_noon",
        "Shade at Noon",
        tempo=236,
        beats=7,
        steps=2,
        masks=("x.....x.......", "x.....x...x...", "x...x.x...x.x."),
        gong=(71, 69, 76, 74),
    ),
    scale="D E F# G A B C",
    chairs={
        "harp": Chair(-25, Wheel("harp", (50, 76), {"": RUN, "still": SPARE}, 3.5, 0.06), -0.25, -14, 0.8, HARP),
        "air": Chair(-34, Pad("", (57, 74), (0, 2), every=2, partials=FELT), 0.1, -9, 1, AIR),
        "bass": Chair(-28, Bass("bass", 28, GROUND), 0, -22, 0.15, BASS),
        "frame": Chair(-31.5, Drums(FRAME), 0.1, -14, 0.5, SKINS),
        "thumbs": Chair(-31, Wheel("kalimba", (62, 86), THUMB, 2.5, 0.12), 0.4, -12, 0.7, THUMBS),
        "clay": Chair(-34, Drums(CLAY), -0.4, -14, 0.6, SKINS),
        "sand": Chair(-40, Drums(SAND), 0.35, -16, 0.5, SHAKERS),
        "bells": Chair(-39, Glints("chimes", 74, 0.3, 2, 6), -0.3, -8, 0.8, BELLS),
        "thumb_tune": Chair(-24.5, None, 0.12, -11, 0.6, THUMBS),
        "harp_tune": Chair(-25, None, -0.08, -11, 0.7, HARP),
        "pipe": Chair(-26, None, 0, -9, 0.5, PIPE),
        "guitar_tune": Chair(-26, None, 0.05, -12, 0.6, DARK_NYLON),
    },
    singers={
        "thumb_tune": Singer("kalimba", legato=1.5, release=0.3, grace=0.08),
        "harp_tune": Singer("harp", legato=2, release=0.5, grace=0.06),
        "pipe": Singer("recorder", legato=0.08, release=0.15, grace=0.12, late=0.02),
        "guitar_tune": Singer("guitar", legato=0.5, grace=0.1),
    },
    layers={
        "calm": ("harp", "air"),
        "run": ("bass", "frame"),
        "busy": ("thumbs", "clay", "sand", "bells"),
        "tune": ("thumb_tune", "harp_tune", "pipe", "guitar_tune"),
    },
    parts=[
        Part("Dadd9 | Dadd9 | C6 | C6", feel="still", out=("clay",), swell=-2),
        Part("D | D7 | G | C69 | D | C | G/B | D", TUNE_A, ("thumb_tune",)),
        Part("D | C | G | C6 | D/F# | C | G | A7sus", TUNE_A2, ("harp_tune", "thumb_tune")),
        Part("Dadd9 | C6/D | G/D | Dadd9 | Bm7 | C6 | Gadd9 | A7sus", swell=-0.5),
        Part("Dm7 | Bbmaj7 | C6 | Fmaj7 | Bbmaj7 | C6 | F | A7", TUNE_B, ("guitar_tune",), swell=1),
        Part("D | Bm7 | A7sus | A7sus | Em7 | G | D/F# | A7sus", TUNE_C, ("pipe",), feel="still", out=("clay",), swell=-1.5),
        Part("Dadd9 | C6 | G/B | Dadd9 | Em7 | G | A7sus | A7", swell=0),
        Part("D | C | G | C6 | D/F# | C | G | D", TUNE_A2.replace("E5:3 -:4", "D5:3 -:4").replace("E5:2 G5:1 C5:2 -:2", "G5:2 E5:1 C5:2 -:2"),
             ("pipe", "harp_tune"), swell=1),
        Part("Dadd9 | C6 | Gadd9 | C6 | Dadd9 | C6 | G/B | A7sus", feel="still", swell=-1),
    ],
    room={"seconds": 1.9, "seed": 61, "early": 0.032, "dark": 0.5, "bright": 9000},
    lufs=-20.5,
)
