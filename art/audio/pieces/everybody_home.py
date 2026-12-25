"""The ending: "Everybody Home" in C, 88 beats a minute, three minutes, played once.

A gong asks as it did at every gate. A piano takes the question up, one instrument of every airport comes in, each says
once more what it played at home, and all of them together give the answer.
"""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BELLS, BUTTONS, HARP, KICK, MALLETS, NYLON, PIANO, PIPE, SHAKERS, THUMBS, VIBES, ZITHER, cut
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Glints, Pad, Wheel

CHORDS = "Fmaj9 | Cmaj7/E | Dm7 | G7 | F | G9 | Am9 | G9sus"
TUNE = """
    A4:1 G4:1 D5:2 | C5:3 B4:.5 C5:.5 | E5:1 D5:1 A5:2 | G5:2.5 -:.5 E5:1
  | F5:1 E5:1 C6:2 | B5:1.5 A5:.5 G5:2 | A5:1.5 G5:.5 E5:1 C5:1 | D5:2 B4:1.5 -:.5"""
TUNE_2 = """
    A4:1 G4:.5 D5:2.5 | E5:1.5 D5:.5 B4:1 -:1 | F5:.5 E5:.5 D5:1 A5:2 | B5:1 A5:.5 G5:1.5 -:1
  | C6:1 A5:.5 F5:1.5 E5:1 | D5:1 F5:1 B5:1.5 A5:.5 | G5:1 E5:.5 C5:1.5 E5:1 | D5:2.5 -:1.5"""
BRIDGE = """
    E5:1.5 F5:.5 G5:2 | B5:1.5 A5:.5 G5:1 E5:1 | A5:1.5 G5:.5 F5:1 D5:1 | E5:2.5 -:1.5
  | F5:1 A5:1 C6:1 E6:1 | D6:1.5 C6:.5 A5:2 | G5:1 F5:1 D5:1 A4:1 | B4:2 D5:1 -:1"""
LAST = "A4:1 G4:1 D5:2 | C5:3.5 -:.5 | A5:1 G5:1 D6:2 | C6:4 | -:4 | -:4"
ASK = "A4:1 G4:1 D5:2 | -:4 | -:4 | -:4"
ANSWER = "-:4 | -:4 | A4:1 G4:1 D5:2 | =:2 C5:2"
REST = "-:4 | -:4 | "
KETTLE = "-:.5 A4:.5 G4:.5 D5:1.5 E5:1 | C5:1.5 Bb4:.5 G4:1 -:1 | " + REST + REST + "-:4 | -:4"
SNOW = REST + "E5:1 G5:1 C6:2 | A5:2 G5:1 -:1 | " + REST + "-:4 | -:4"
SUITCASE = REST + REST + "C5:.5 E5:.5 -:.5 G5:.5 -:.5 E5:.5 -:.5 D5:.5 | -:.5 Bb4:.5 -:.5 D5:.5 -:.5 F5:1 -:.5 | -:4 | -:4"
CRANE = REST + REST + REST + "A4:1 C5:.5 E5:1.5 D5:.5 C5:.5 | F5:1.5 E5:.5 D5:1 -:1"
FOG = "-:.5 E4:.5 A4:.5 C5:1.5 B4:1 | A4:2.5 -:1.5 | " + REST + REST + "-:4 | -:4"
SHADE = REST + "G4:1 C5:.5 E5:1 D5:1.5 | C5:1.5 Bb4:1 G4:1.5 | " + REST + "-:4 | -:4"
ICE = REST + REST + "Bb4:1 A4:1 E5:2 | D5:3.5 -:.5 | -:4 | -:4"
HALL = REST + REST + REST + "E5:1 G5:.5 A5:1.5 G5:1 | E5:1.5 D5:.5 C5:1 -:1"

ONCE = [((0, 8, 0, "up"),)]
PIANO_HANDS = [
    ((0, 3.4, -2, "low"), (1, 2.6, -1, "top")),
    ((0, 1.8, -1, "all"), (2.5, 1.3, -3, "top")),
    ((0, 1.4, -2, "low"), (1.5, 2.3, -1, "top")),
]
STROKES = [
    ((0, 0.9, -1, "all"), (1.5, 0.9, 0, "all"), (3, 0.8, -1, "all")),
    ((0, 0.9, -2, "all"), (1, 0.4, -4, "up"), (2.5, 1.2, 0, "all")),
    ((0.5, 0.4, -3, "up"), (1, 1.2, -1, "all"), (2.5, 1.2, 0, "all")),
]
HARPS = ["0 2 4 3 5 4 2 3", "0 3 2 5 4 . 3 4", "0 2 . 4 3 5 . 2"]
MALLET = [". 2 . 4 3 . 5 .", "1 . 3 . . 4 . 2", ". 3 . . 5 . 4 2"]
LINE = [
    ((0, 1.9, 1, 0), (2, 0.9, 5, -1), (3, 0.8, "to", -2)),
    ((0, 1.4, 1, 0), (1.5, 0.4, 1, -5), (2, 1.8, 5, -1)),
]
SOFT_BEAT = [{"brush": "3.4.6.4.3.4.6.4c"}, {"brush": "3.4.6.4.3.b.6.4."}]
BEAT = [
    {"kick": "7.....4.6.......", "brush": "3.4.7.4.3.4.7.4c"},
    {"kick": "7.....4.6..4....", "brush": "3.4.7.4.3.b.7.4."},
    {"kick": "7.......6.....4.", "brush": "3.4.7.43..4.7..4"},
]
LAST_BEAT = [{"kick": "9...............", "ride": "7...............", "marktree": "3..............."}]

CHAIRS = {
    "piano": Chair(-25, Comp("piano", (48, 69), {"": PIANO_HANDS, "last": ONCE}, 0.014, release=0.4), -0.15, -10, 0.9, PIANO),
    "air": Chair(-32, Pad("", (55, 76), (1, 3), every=2, partials=FELT, early=0.8), 0, -6, 1, AIR),
    "harp": Chair(-30, Wheel("harp", (55, 81), {"": HARPS, "last": ["0 1 2 3 4 5 6 7"]}, 2, 0.08), 0.4, -10, 0.8, HARP),
    "guitar": Chair(-29.5, Comp("guitar", (50, 71), {"": STROKES, "last": ONCE}, 0.009), -0.4, -13, 0.7, NYLON),
    "marimba": Chair(-32, Wheel("marimba", (62, 86), MALLET, 0.8, 0.15), 0.35, -12, 0.7, MALLETS),
    "bass": Chair(-27, Bass("bass", 28, {"": LINE, "last": [((0, 7, 1, 0),)]}), 0, -22, 0.15, BASS),
    "beat": Chair(-31, Drums({"": BEAT, "soft": SOFT_BEAT, "last": LAST_BEAT}, seconds={"kick": 0.5}), 0, -13, 0.7, KICK),
    "shaker": Chair(-39, Drums([{"shaker_a": "5.23.4.35.2.34.3"}, {"shaker_a": "5.23.4.35.3.24.b"}]), 0.4, -15, 0.4, SHAKERS),
    "glints": Chair(-38, Glints("glock", 79, 0.5, 2, 2.5), 0.45, -7, 0.8, BELLS),
    "gong": Chair(-31, None, 0, -6, 0.8, cut(200)),
    "piano_tune": Chair(-26, None, -0.05, -10, 0.8, PIANO),
    "vibes": Chair(-25.5, None, 0.1, -9, 0.7, VIBES),
    "pipe": Chair(-29, None, 0.2, -9, 0.5, PIPE),
    "accordion": Chair(-29, None, -0.25, -11, 0.5, BUTTONS),
    "zither": Chair(-32, None, 0.3, -9, 0.6, ZITHER),
    "marimba_tune": Chair(-34, None, 0.2, -11, 0.6, MALLETS),
    "glass": Chair(-33, None, -0.1, -6, 0.7, AIR),
    "thumbs": Chair(-34, None, 0.3, -10, 0.6, THUMBS),
    "chimes": Chair(-30, None, 0, -7, 0.7, VIBES),
}


def only(*playing):
    """Everybody but these listens."""
    return tuple(name for name, chair in CHAIRS.items() if chair.player and name not in playing)


SONG = Song(
    piece=Piece(
        "everybody_home",
        "Everybody Home",
        tempo=88,
        beats=4,
        steps=4,
        masks=("x.....x...x.....", "x..x..x...x...x.", "x.x...x.x.x...x."),
        gong=(69, 67, 74, 72),
    ),
    scale="C D E F G A B",
    chairs=CHAIRS,
    singers={
        "gong": Singer("tubular", legato=3, release=1.2),
        "piano_tune": Singer("piano", legato=0.3, release=0.4, grace=0.08),
        "vibes": Singer("vibes", legato=0.3, release=0.4),
        "pipe": Singer("recorder", legato=0.04, release=0.15, grace=0.1, late=0.02),
        "accordion": Singer("accordion", legato=0.02, release=0.1, grace=0.1, late=0.015),
        "zither": Singer("psaltery", legato=0.6, release=0.5),
        "marimba_tune": Singer("marimba", legato=0.2),
        "glass": Singer("glass", legato=0.4, release=1, late=0.03),
        "thumbs": Singer("kalimba", legato=1, release=0.3),
        "chimes": Singer("chimes", legato=1, release=0.9),
    },
    layers={"all": tuple(CHAIRS)},
    parts=[
        Part("Fmaj9 | Fmaj9 | Fmaj9 | Cmaj7", solos={"gong": ASK, "piano_tune": ANSWER}, out=only()),
        Part(CHORDS, TUNE, ("piano_tune",), out=only("piano", "air"), swell=-2),
        Part("Fmaj9 | Em7 | Dm7 | G9", solos={"vibes": "-:.5 G4:.5 A4:1 D5:2 | E5:1 D5:.5 B4:1.5 -:1 | F5:1.5 E5:.5 D5:1 A5:1 | B5:1.5 A5:.5 G5:1 -:1"},
             out=only("piano", "air", "harp", "bass"), swell=-1),
        Part("F | G7 | Am7 | G9sus", solos={"vibes": "C6:1.5 A5:.5 F5:1 E5:1 | D5:1 F5:.5 B5:1.5 A5:1 | G5:1 E5:.5 C5:1.5 E5:1 | D5:2 A4:1 -:1"},
             feel="soft", out=only("piano", "air", "harp", "bass", "guitar", "beat")),
        Part("Cmaj7 | Em7 | Dm7 | C69 | Fmaj7 | Am7 | Dm7 | G9sus", BRIDGE, ("pipe", "vibes"), swell=0.5),
        Part("Cmaj7 | C9 | C | Am7 | C69 | Bb6 | Am | Dm7", out=("piano", "beat"), swell=-0.5,
             solos={"piano_tune": KETTLE, "zither": SNOW, "marimba_tune": SUITCASE, "accordion": CRANE}),
        Part("Am9 | Am7/G | C | C7 | Bbmaj7 | Dm9 | C69 | G9sus", feel="soft", out=("guitar", "marimba", "shaker"), swell=-1,
             solos={"glass": FOG, "thumbs": SHADE, "chimes": ICE, "vibes": HALL.replace("E5:1.5 D5:.5 C5:1 -:1", "E5:1 D5:2 -:1")}),
        Part(CHORDS, TUNE, ("vibes", "accordion"), swell=0.5),
        Part("Fmaj9 | Em7 | Dm7 | G9 | F | G7 | Am7 | G9sus", TUNE_2, ("vibes", "pipe", "chimes"), swell=1.5, early=0.15),
        Part("Fmaj9 | Am7 | G9sus", solos={"vibes": "A4:1 G4:1 D5:2 | C5:3.5 -:.5 | A5:1 G5:1 D6:2", "chimes": "A4:1 G4:1 D5:2 | C5:3.5 -:.5 | A5:1 G5:1 D6:2",
                                       "gong": "A4:1 G4:1 D5:2 | C5:3.5 -:.5 | A4:1 G4:1 D5:2"}, swell=1.5),
        Part("Cmaj9", feel="last", swell=1, out=("marimba", "shaker"), solos={"vibes": "C6:4", "chimes": "C6:4", "gong": "C5:4"}),
        Part("Cmaj9 | Cmaj9", out=only()),
    ],
    room={"seconds": 2.6, "seed": 13, "early": 0.022, "dark": 0.62},
    lufs=-19.5,
    once=181.0,
    tail=10,
)
