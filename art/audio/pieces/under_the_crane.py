"""Old Harbour City, day: "Under the Crane", a street tune in A minor for an accordion, 112 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BUTTONS, DARK_NYLON, HANDS, KICK, NYLON, PIANO, REEDS, SHAKERS, WOOD
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Pad, Wheel

TUNE_A = """
    A4:1 C5:.5 E5:1.5 D5:.5 C5:.5 | F5:1.5 E5:.5 D5:1 -:1 | G#4:.5 B4:.5 D5:1 F5:1 E5:1 | C5:2 A4:1 -:1
  | A5:1.5 G5:.5 F5:.5 E5:.5 D5:1 | G5:1 B4:.5 D5:1.5 F5:1 | E5:1.5 D5:.5 B4:1 G#4:1 | A4:2.5 -:1.5"""
TUNE_A2 = """
    E5:.5 D5:.5 C5:1 A5:1.5 -:.5 | A5:1 F5:.5 D5:1.5 A4:1 | B4:1 E5:.5 G#5:1.5 F5:1 | E5:1.5 C5:.5 A4:1 -:1
  | F5:1 A5:.5 C6:1.5 A5:1 | G5:1 F5:.5 D5:.5 B4:2 | D5:.5 F5:.5 B5:1 A5:.5 G#5:1.5 | A5:1 E5:1 A4:1 -:1"""
TUNE_B = """
    G5:1.5 E5:.5 C5:1 E5:1 | A5:1 G5:.5 D5:1.5 B4:1 | F5:.5 E5:.5 F5:1 A5:1.5 -:.5 | G5:1 E5:1 C5:2
  | D5:1 F5:.5 A5:1.5 G5:1 | E5:1.5 C5:.5 A4:1 -:1 | F5:1 D#5:.5 A4:.5 C5:1 F#5:1 | G#5:1 E5:1 -:2"""
TUNE_C = """
    E5:3 C5:1 | D5:1.5 E5:.5 F5:2 | E5:1 D5:1 B4:1 G4:1 | C5:3 -:1
  | A5:3 F5:1 | E5:1.5 D5:.5 C5:1 A4:1 | B4:1 C5:.5 D5:1.5 F5:1 | E5:3 -:1"""

BELLOWS = [
    ((0.5, 0.4, -1, "all"), (1.5, 0.4, 0, "all"), (2.5, 0.4, -1, "all"), (3.5, 0.3, -2, "all")),
    ((0.5, 0.4, -1, "all"), (1.5, 0.9, 0, "all"), (3, 0.3, -3, "all"), (3.5, 0.3, -1, "all")),
    ((1, 0.4, 0, "all"), (2.5, 0.4, -2, "all"), (3, 0.6, 0, "all")),
]
LONG = [((0, 3.6, -1, "all"),), ((0, 1.8, -1, "all"), (2, 1.7, -2, "all"))]
STROKES = [
    ((0, 0.6, -3, "low"), (1, 0.5, 0, "top"), (2, 0.6, -3, "low"), (3, 0.5, 0, "top")),
    ((0, 0.6, -3, "low"), (1, 0.5, 0, "top"), (1.5, 0.3, -4, "up"), (2, 0.6, -3, "low"), (3, 0.4, -1, "top"), (3.5, 0.3, -4, "up")),
    ((0, 0.6, -3, "low"), (0.5, 0.3, -4, "up"), (1, 0.5, 0, "top"), (2.5, 0.4, -1, "all"), (3.5, 0.3, -3, "up")),
]
ROLL = [((0, 3, -1, "all"),), ((0, 1.7, -1, "all"), (2, 0.8, -4, "low"), (3, 0.8, -3, "top"))]
QUAY = [
    ((0, 1.2, 1, 0), (2, 1.1, 5, -1)),
    ((0, 0.9, 1, 0), (1.5, 0.4, 1, -5), (2, 0.9, 5, -1), (3, 0.8, "to", -2)),
    ((0, 1.4, 1, 0), (1.5, 0.4, 3, -4), (2, 1.3, 5, -1), (3.5, 0.4, "to", -4)),
]
CRATES = [
    {"cajon_low": "7.....4.6.......", "cajon_slap": "....5.......5..c"},
    {"cajon_low": "7.......6..4....", "cajon_slap": "....5..b....5..."},
    {"cajon_low": "7.....4.6.......", "cajon_slap": "....5.......4.5."},
]
ROPE = [{"tambourine_shake": "4.3.5.3.4.3.5.3."}, {"tambourine_shake": "4.3.5.3.4.b.5.34"}]

SONG = Song(
    piece=Piece(
        "under_the_crane",
        "Under the Crane",
        tempo=112,
        beats=4,
        steps=4,
        masks=("x...x...x...x...", "x..x..x.x..x..x.", "x.xx..x.x.xx..xx"),
        gong=(69, 67, 74, 72),
    ),
    scale="A B C D E F G",
    swing=0.53,
    chairs={
        "guitar": Chair(-25.5, Comp("guitar", (45, 67), {"": STROKES, "still": ROLL}, 0.009), 0.25, -16, 0.6, NYLON),
        "air": Chair(-36, Pad("", (57, 74), (0, 2), every=2, partials=FELT), -0.1, -9, 1, AIR),
        "bass": Chair(-28, Bass("bass", 28, QUAY), 0, -24, 0.15, BASS),
        "crates": Chair(-32, Drums(CRATES, fill={"cajon_mid": "........4..4.5.6"}), -0.15, -16, 0.5, HANDS),
        "bellows": Chair(-31.5, Comp("accordion", (57, 74), {"": BELLOWS, "still": LONG}, 0.004), -0.4, -14, 0.6, BUTTONS),
        "rope": Chair(-40, Drums(ROPE), 0.4, -16, 0.5, SHAKERS),
        "hammer": Chair(-38, Drums([{"claves_soft": "..5...4...5....."}, {"claves_soft": "..5......4..5..."}]), 0.5, -12, 0.4, WOOD),
        "kick": Chair(-36, Drums([{"kick": "6.......5......."}], seconds={"kick": 0.4}), 0, -24, 0.2, KICK),
        "accordion": Chair(-24, None, -0.05, -13, 0.5, BUTTONS),
        "guitar_tune": Chair(-25, None, 0.15, -13, 0.6, DARK_NYLON),
        "harmonica": Chair(-26, None, 0.05, -11, 0.5, REEDS),
        "piano_tune": Chair(-27, None, -0.2, -13, 0.7, PIANO),
    },
    singers={
        "accordion": Singer("accordion", legato=0.02, release=0.09, grace=0.22, late=0.015),
        "guitar_tune": Singer("guitar", grace=0.25),
        "harmonica": Singer("harmonica", legato=0.02, release=0.12, grace=0.15, late=0.025),
        "piano_tune": Singer("piano", down=12, grace=0.1),
    },
    layers={
        "calm": ("guitar", "air"),
        "run": ("bass", "crates"),
        "busy": ("bellows", "rope", "hammer", "kick"),
        "tune": ("accordion", "guitar_tune", "harmonica", "piano_tune"),
    },
    parts=[
        Part("Am | Am/C | Dm | E7", feel="still", out=("crates",), swell=-2),
        Part("Am | Dm6 | E7b9 | Am | Dm7 | G7 | E7 | Am", TUNE_A, ("accordion",)),
        Part("Am | Dm | E7b9 | Am | Fmaj7 | G7 | E7b9 | Am", TUNE_A2, ("guitar_tune",), early=0.15),
        Part("C | G/B | Dm7 | C | Dm7 | Am | D7b9/F# | E7", TUNE_B, ("accordion", "piano_tune"), swell=1),
        Part("Am | E7/G# | Gm6 | D7/F# | Fmaj7 | Am/E | Bm7b5 | E7", swell=-0.5),
        Part("Am | Dm7 | G7 | Cmaj7 | Fmaj7 | Am | Dm6 | E7", TUNE_C, ("harmonica",), feel="still", out=("hammer", "crates"), swell=-1.5),
        Part("Am | Dm6 | E7b9 | Am | Dm7 | G7 | E7 | Am", TUNE_A2.replace("A5:1 E5:1 A4:1 -:1", "E5:1 C5:.5 A4:1.5 -:1"),
             ("accordion", "guitar_tune"), swell=1, early=0.25),
        Part("Dm7 | Am | E7 | Am", swell=-1),
    ],
    room={"seconds": 1.5, "seed": 41, "early": 0.02, "dark": 0.5, "bright": 9000},
)
