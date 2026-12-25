"""Old Harbour City, day: "Lamps on the Quay", a waltz in D minor, 132 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BELLS, BUTTONS, DARK_NYLON, HANDS, NYLON, PIANO, SHAKERS, VIBES
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Glints, Pad

TUNE_A = """
    A4:2 D5:1 | F5:2 E5:1 | D5:1 E5:1 F5:1 | A5:2 G5:1 | Bb5:2 A5:1 | G5:1 D5:1 Bb4:1 | E5:3 | -:1 C#5:1 E5:1
  | G5:2 E5:1 | C5:1 E5:1 Bb5:1 | A5:3 | F5:2 -:1 | E5:1 G5:1 Bb5:1 | A5:1 G5:1 C#5:1 | D5:3 | =:1 -:2"""
TUNE_B = """
    C5:1 F5:1 A5:1 | C6:2 A5:1 | G5:1 E5:1 C5:1 | Bb5:2 G5:1 | A5:1 F5:1 D5:1 | F5:2 E5:1 | D5:3 | =:1 -:1 D5:1
  | G5:2 D5:1 | Bb4:1 D5:1 F5:1 | A5:2 F5:1 | D5:1 A4:1 -:1 | G#4:1 B4:1 F5:1 | E5:1 D5:1 B4:1 | A4:1 C#5:1 E5:1 | G5:2 -:1"""
TUNE_C = """
    F5:3 | =:2 D5:1 | E5:3 | C5:2 -:1 | D5:3 | =:1 F5:1 G5:1 | A5:3 | =:1 -:2
  | Bb5:3 | =:1 A5:1 G5:1 | A5:2 F5:1 | D5:2 -:1 | E5:1 F5:.5 G5:1.5 | C#5:2 E5:1 | D5:3 | -:3"""
TUNE_A2 = """
    D5:1.5 E5:.5 F5:1 | A5:2 D5:1 | C#5:1.5 D5:.5 A5:1 | F5:3 | D5:1 G5:1 Bb5:1 | D6:2 Bb5:1 | A5:1.5 G5:.5 E5:1 | C#5:2 -:1
  | E5:1 G5:1 C6:1 | Bb5:1.5 G5:.5 E5:1 | F5:1 A5:1 C6:1 | A5:2 -:1 | Bb5:1 G5:1 E5:1 | C#5:1 E5:1 G5:1 | F5:2 D5:1 | A4:1 -:2"""

ONE_TWO_THREE = [
    ((1, 0.6, 0, "all"), (2, 0.5, -1, "all")),
    ((1, 0.6, 0, "all"), (2, 0.4, -2, "all"), (2.5, 0.3, -5, "up")),
    ((1, 1.4, 0, "all"),),
    ((0, 0.8, -4, "low"), (1, 0.6, 0, "top"), (2, 0.5, -1, "top")),
]
STILL = [((0, 2.6, -1, "up"),), ((0, 1.2, -3, "low"), (1, 1.6, -1, "top"))]
STEPS = [((0, 1.6, 1, 0),), ((0, 1.4, 1, 0), (2, 0.8, "to", -3)), ((0, 2.4, 5, -1),), ((0, 1.4, 1, 0), (2, 0.7, 5, -4))]
SQUEEZE = [((1, 0.4, 0, "all"), (2, 0.4, -1, "all")), ((0, 2.3, -2, "all"),), ((1, 1.3, 0, "all"),)]
SHUFFLE = [
    {"brush": "6...4.4...4.", "cajon_low": "6..........."},
    {"brush": "6...4.4.b.4.", "cajon_low": "6.......b..."},
    {"brush": "5...5.4...3.", "cajon_low": "6....c......"},
]

SONG = Song(
    piece=Piece(
        "lamps_on_the_quay",
        "Lamps on the Quay",
        tempo=132,
        beats=3,
        steps=4,
        masks=("x.......x...", "x...x...x.x.", "x.x.x.x.x.xx"),
        gong=(74, 72, 79, 77),
    ),
    scale="D E F G A Bb C",
    chairs={
        "guitar": Chair(-25.5, Comp("guitar", (50, 70), {"": ONE_TWO_THREE, "still": STILL}, 0.012), 0.25, -15, 0.6, NYLON),
        "air": Chair(-35, Pad("", (57, 74), (0, 2), every=2, partials=FELT), -0.1, -9, 1, AIR),
        "bass": Chair(-28, Bass("bass", 28, STEPS), 0, -23, 0.15, BASS),
        "brushes": Chair(-33, Drums(SHUFFLE), -0.15, -15, 0.6, HANDS),
        "bellows": Chair(-32, Comp("accordion", (59, 76), SQUEEZE, 0.004), -0.4, -13, 0.6, BUTTONS),
        "lamps": Chair(-36, Glints("vibes", 72, 0.35, 2, 4), 0.45, -9, 0.8, VIBES),
        "tambourine": Chair(-41, Drums([{"tambourine_shake": "3...5...4..."}, {"tambourine_shake": "3...5...4.b."}]), 0.4, -15, 0.5, SHAKERS),
        "accordion": Chair(-24.5, None, -0.05, -12, 0.5, BUTTONS),
        "guitar_tune": Chair(-24.5, None, 0.12, -13, 0.6, DARK_NYLON),
        "piano_tune": Chair(-25, None, -0.15, -12, 0.7, PIANO),
        "bell": Chair(-33, None, 0.2, -8, 0.7, BELLS),
    },
    singers={
        "accordion": Singer("accordion", legato=0.03, release=0.1, grace=0.15, late=0.015),
        "guitar_tune": Singer("guitar", grace=0.2),
        "piano_tune": Singer("piano", grace=0.12),
        "bell": Singer("glock", down=-12, legato=1, release=0.6, velocity=1),
    },
    layers={
        "calm": ("guitar", "air"),
        "run": ("bass", "brushes"),
        "busy": ("bellows", "lamps", "tambourine"),
        "tune": ("accordion", "guitar_tune", "piano_tune", "bell"),
    },
    parts=[
        Part("Dm | Dm/A | Dm | A7", feel="still", out=("brushes",), swell=-2),
        Part("Dm | Dm | Dm/C | Dm | Gm7 | Gm6 | A7 | A7 | C7 | C7 | Fmaj7 | Fmaj7 | Gm6 | A7 | Dm | Dm", TUNE_A, ("accordion",)),
        Part("F | F/A | C7 | C7 | Dm7 | Bbmaj7 | Gm7 | Gm7 | Gm7 | Gm7/F | Dm | Dm | E7b9 | E7 | A7 | A7", TUNE_B, ("piano_tune",), swell=0.5),
        Part("Dm | Dm/C | Bbmaj7 | A7 | Gm7 | C7 | Fmaj7 | A7", swell=-0.5),
        Part(
            "Bbmaj7 | Bbmaj7 | C7 | C7 | Gm7 | Gm7 | F | F/A | Gm7 | Gm6 | Dm | Dm | A7 | A7 | Dm | Dm/C",
            TUNE_C, ("guitar_tune",), feel="still", swell=-1.5,
        ),
        Part("Dm | Dm | A7 | Dm | Gm7 | Gm7 | A7 | A7 | C7 | C7 | F | F | Gm6 | A7 | Dm | Dm", TUNE_A2, ("accordion", "bell"), swell=1),
        Part("Gm7 | Dm/F | Em7b5 | A7", feel="still", swell=-1.5),
    ],
    room={"seconds": 1.5, "seed": 42, "early": 0.02, "dark": 0.5, "bright": 9000},
    lufs=-21,
)
