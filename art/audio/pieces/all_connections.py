"""Meridian International, day: "All Connections" in D, 120 beats a minute. Everybody who was heard on the way is
here, and for two bars each plays what was played at home."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BRUSHES, BUTTONS, DARK_NYLON, HANDS, HARP, KICK, MALLETS, NYLON, PIANO, SHAKERS, THUMBS, VIBES, ZITHER
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Pad, Wheel

TUNE_A = """
    F#5:1 A5:.5 B5:1.5 A5:1 | F#5:1.5 E5:.5 D5:1 -:1 | G5:1 F#5:.5 E5:1.5 B4:1 | C#5:1.5 E5:.5 A5:1 -:1
  | D5:.5 F#5:.5 B5:1.5 A5:.5 F#5:1 | G5:1 B5:.5 D6:1.5 B5:1 | A5:1.5 G5:.5 E5:1 C#5:1 | D5:2.5 -:1.5"""
TUNE_A2 = """
    -:.5 A4:.5 D5:.5 F#5:1.5 E5:1 | D5:1 F#5:.5 A5:1.5 -:1 | B5:1 G5:.5 E5:1.5 F#5:1 | E5:1 C#5:.5 A4:1.5 -:1
  | B4:.5 D5:.5 F#5:1 A5:1.5 F#5:.5 | B5:1.5 A5:.5 G5:1 D5:1 | E5:.5 G5:.5 C#6:1.5 B5:.5 G5:1 | A5:1 F#5:2 -:1"""
# Puddleton, Alpine Halt, Costa Mirage and Old Harbour; then Fogmoor, Dune Gate, Aurora North and the gong of all.
KETTLE = "-:.5 B4:.5 A4:.5 E5:1.5 F#5:1 | D5:1.5 C5:.5 A4:1 -:1 | -:4 | -:4 | -:4 | -:4 | -:4 | -:4"
SNOW = "-:4 | -:4 | F#5:1 A5:1 D6:2 | B5:2 A5:1 -:1 | -:4 | -:4 | -:4 | -:4"
SUITCASE = """-:4 | -:4 | -:4 | -:4 | D5:.5 F#5:.5 -:.5 A5:.5 -:.5 F#5:.5 -:.5 E5:.5
  | -:.5 C5:.5 -:.5 E5:.5 -:.5 G5:1 -:.5 | -:4 | -:4"""
CRANE = "-:4 | -:4 | -:4 | -:4 | -:4 | -:4 | B4:1 D5:.5 F#5:1.5 E5:.5 D5:.5 | G5:1.5 F#5:.5 E5:1 -:1"
FOG = "-:.5 F#4:.5 B4:.5 D5:1.5 C#5:1 | B4:2.5 -:1.5 | -:4 | -:4 | -:4 | -:4 | -:4 | -:4"
SHADE = "-:4 | -:4 | A4:1 D5:.5 F#5:1 E5:1.5 | D5:1.5 C5:1 A4:1.5 | -:4 | -:4 | -:4 | -:4"
ICE = "-:4 | -:4 | -:4 | -:4 | C5:1 B4:1 F#5:2 | E5:3.5 -:.5 | -:4 | -:4"
GONG = "-:4 | -:4 | -:4 | -:4 | -:4 | -:4 | B4:1 A4:1 E5:2 | D5:3 -:1"

STROKES = [
    ((0, 0.9, -2, "all"), (1.5, 0.4, -1, "top"), (2.5, 0.4, -2, "top"), (3, 0.8, -1, "all")),
    ((0, 0.9, -2, "all"), (1, 0.4, -3, "up"), (1.5, 1.2, 0, "all"), (3.5, 0.4, -3, "up")),
    ((0.5, 0.4, -3, "up"), (1, 0.8, -1, "all"), (2.5, 1.2, 0, "all")),
]
LONG = [((0, 3.6, -1, "all"),), ((0, 1.8, -1, "all"), (2, 1.8, -3, "top"))]
WHEEL = ["0 2 4 . 3 5 . 4", "0 . 2 4 5 . 3 2", ". 2 3 5 . 4 2 3"]
LINE = [
    ((0, 1.4, 1, 0), (1.5, 0.4, 1, -4), (2, 0.9, 5, -1), (3, 0.8, "to", -2)),
    ((0, 1.4, 1, 0), (1.5, 0.9, 8, -3), (2.5, 1.3, 5, -1)),
    ((0, 0.9, 1, 0), (1, 0.4, 1, -5), (2, 1.4, 5, -1), (3.5, 0.4, "to", -4)),
]
BEAT = [
    {"kick": "7.....4.6.......", "brush": "3.4.7.4.3.4.7.4c"},
    {"kick": "7.....4.6..4....", "brush": "3.4.7.4.3.b.7.4."},
    {"kick": "7.......6.....4.", "brush": "3.4.7.43..4.7..4"},
]
HAND = [{"conga_mute": "4..3..4...34....", "conga": "......4...5....4"}, {"conga_mute": "4..3....4..3..4.", "conga": "......5.......54"}]
MALLET = [". 2 . 4 3 . 5 .", "1 . 3 . . 4 . 2", ". 3 . . 5 . 4 2"]

SONG = Song(
    piece=Piece(
        "all_connections",
        "All Connections",
        tempo=120,
        beats=4,
        steps=4,
        masks=("x.....x...x.....", "x..x..x.x...x...", "x.xx..x.x.xx..x."),
        gong=(71, 69, 76, 74),
    ),
    scale="D E F# G A B C#",
    chairs={
        "guitar": Chair(-26.5, Comp("guitar", (50, 71), {"": STROKES, "still": LONG}, 0.009), 0.25, -13, 0.7, NYLON),
        "piano": Chair(-28, Comp("piano", (55, 76), LONG, 0.012), -0.25, -11, 0.8, PIANO),
        "air": Chair(-34, Pad("", (57, 76), (1, 3), every=2, partials=FELT), 0, -7, 1, AIR),
        "bass": Chair(-28, Bass("bass", 28, LINE), 0, -22, 0.15, BASS),
        "beat": Chair(-31.5, Drums(BEAT, fill={"brush": "4.5.6.5.6.566778"}, seconds={"kick": 0.4}), 0, -15, 0.7, KICK),
        "harp": Chair(-31, Wheel("harp", (62, 86), WHEEL, 1.5, 0.1), 0.45, -10, 0.8, HARP),
        "hands": Chair(-34, Drums(HAND), -0.4, -13, 0.6, HANDS),
        "marimba": Chair(-33, Wheel("marimba", (62, 86), MALLET, 1.0, 0.15), -0.5, -11, 0.7, MALLETS),
        "shaker": Chair(-39, Drums([{"shaker_a": "5.23.4.35.2.34.3"}, {"shaker_a": "5.23.4.35.3.24.b"}]), 0.4, -15, 0.4, SHAKERS),
        "vibes": Chair(-25.5, None, -0.05, -9, 0.7, VIBES),
        "piano_tune": Chair(-26, None, -0.15, -10, 0.7, PIANO),
        "zither": Chair(-31, None, 0.25, -9, 0.6, ZITHER),
        "marimba_tune": Chair(-32, None, 0.15, -11, 0.6, MALLETS),
        "accordion": Chair(-29, None, -0.2, -10, 0.5, BUTTONS),
        "guitar_tune": Chair(-31, None, 0.1, -11, 0.6, DARK_NYLON),
        "thumbs": Chair(-31.5, None, 0.3, -10, 0.6, THUMBS),
        "chimes": Chair(-32, None, 0, -7, 0.7, VIBES),
    },
    singers={
        "vibes": Singer("vibes", legato=0.3, release=0.4, grace=0.08),
        "piano_tune": Singer("piano", grace=0.1),
        "zither": Singer("psaltery", legato=0.6, release=0.5),
        "marimba_tune": Singer("marimba", legato=0.2),
        "accordion": Singer("accordion", legato=0.02, release=0.09, grace=0.15),
        "guitar_tune": Singer("guitar", grace=0.2),
        "thumbs": Singer("kalimba", legato=1, release=0.3),
        "chimes": Singer("chimes", legato=1, release=0.9),
    },
    layers={
        "calm": ("guitar", "piano", "air"),
        "run": ("bass", "beat"),
        "busy": ("harp", "hands", "marimba", "shaker"),
        "tune": ("vibes", "piano_tune", "zither", "marimba_tune", "accordion", "guitar_tune", "thumbs", "chimes"),
    },
    parts=[
        Part("D69 | Gmaj7 | D69 | A9sus", feel="still", out=("beat", "hands"), swell=-2),
        Part("D69 | Bm7 | Em7 | A7 | Bm7 | Gmaj7 | A13 | D69", TUNE_A, ("vibes",)),
        Part("D | D9 | D | Bm7 | D69 | C6 | Bm7 | Em7", solos={"piano_tune": KETTLE, "zither": SNOW, "marimba_tune": SUITCASE, "accordion": CRANE}, out=("piano",)),
        Part("Dmaj7 | Bm7 | Em9 | A7sus | Bm7 | Gmaj7 | A9 | Dmaj7", TUNE_A2, ("piano_tune",), swell=0.5, early=0.2),
        Part("Gmaj7 | A6 | F#m7 | Bm7 | Em7 | A7 | D69 | A9sus", swell=-0.5),
        Part("Bm9 | Bm7/A | D | D7 | Cmaj7#11 | Em9 | A9sus | D", feel="still", swell=-1, out=("hands",),
             solos={"guitar_tune": FOG, "thumbs": SHADE, "chimes": ICE, "vibes": GONG}),
        Part("Gmaj7 | Gm6 | F#m7 | B7b9 | Em7 | A13 | D69 | A9sus", swell=-0.5),
        Part("D69 | Bm7 | Em7 | A7 | Bm7 | Gmaj7 | A13 | D69", TUNE_A, ("vibes", "accordion"), swell=1, early=0.3),
        Part("Gmaj7 | A9sus | D69 | A9sus", feel="still", out=("beat",), swell=-1.5),
    ],
    room={"seconds": 2.6, "seed": 81, "early": 0.028, "dark": 0.6, "bright": 9500},
    lufs=-20.5,
)
