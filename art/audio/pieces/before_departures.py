"""The menu: "Before Departures" in C, 76 beats a minute. A piano in an empty hall and somebody who hums with the
vibraphone: quiet enough to stay on for an hour."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, BRUSHES, PIANO, VIBES
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Glints, Pad

TUNE_A = """
    A4:1 G4:1 D5:2 | C5:3 -:1 | -:4 | E5:1 D5:1 G5:1.5 E5:.5 | A4:1 C5:1 E5:2 | D5:1.5 C5:.5 G4:1 -:1 | -:4 | -:4"""
TUNE_B = """
    -:2 C5:.5 E5:.5 G5:1 | A5:2 G5:1 E5:1 | F5:1.5 E5:.5 C5:2 | -:4
  | -:2 A4:.5 C5:.5 E5:1 | D5:2 F5:1 C5:1 | B4:1 D5:1 G4:1.5 -:.5 | -:4"""
TUNE_C = """
    E5:3 G5:1 | F#5:1.5 E5:.5 B4:2 | C5:3 E5:1 | D5:2 -:2 | A5:2 G5:.5 E5:1.5 | C5:1 D5:1 F5:2 | E5:1 D5:1 A4:1 C5:1 | D5:2.5 -:1.5"""

HANDS = [
    ((0, 3.4, -3, "low"), (1, 2.6, -1, "top")),
    ((0, 1.8, -2, "all"), (2.5, 1.3, -3, "top")),
    ((0, 3.6, -1, "up"),),
    ((0, 1.4, -3, "low"), (1.5, 2.3, -1, "top")),
]
STEPS = [((0, 2.8, 1, 0),), ((0, 2.4, 1, 0), (3, 0.9, 5, -4)), ((0, 1.9, 1, 0), (2, 1.8, 5, -3))]
SWEEP = [{"brush": "3..5..3..5.."}, {"brush": "3..5.23..5.."}, {"brush": "3..5..3..5.b"}]

SONG = Song(
    piece=Piece(
        "before_departures",
        "Before Departures",
        tempo=76,
        beats=4,
        steps=3,
        masks=("x....x......", "x....x..x...", "x....x..x..x"),
        gong=(69, 67, 74, 72),
    ),
    scale="C D E F G A B",
    swing=0.58,
    chairs={
        "piano": Chair(-25, Comp("piano", (48, 69), HANDS, 0.02, release=0.5), -0.15, -9, 0.9, PIANO),
        "air": Chair(-31, Pad("", (55, 76), (1, 3), every=2, partials=FELT, early=0.8), 0.1, -6, 1, AIR),
        "glints": Chair(-36, Glints("chimes", 74, 0.35, 2, 4), 0.4, -6, 0.8, VIBES),
        "bass": Chair(-29.5, Bass("bass", 28, STEPS), 0, -20, 0.15, BASS),
        "brushes": Chair(-38, Drums(SWEEP), -0.2, -12, 0.7, BRUSHES),
        "vibes": Chair(-26.5, None, 0.1, -8, 0.7, VIBES),
        "piano_tune": Chair(-25.5, None, -0.05, -9, 0.8, PIANO),
    },
    singers={
        "vibes": Singer("vibes", legato=0.4, release=0.8, late=0.02),
        "piano_tune": Singer("piano", legato=0.3, release=0.4, grace=0.08, late=0.01),
    },
    layers={"calm": ("piano", "air", "glints"), "run": ("bass", "brushes"), "tune": ("piano_tune", "vibes")},
    parts=[
        Part("Fmaj9 | Cmaj7 | Dm9 | Cmaj7 | Fmaj9 | G9sus | Am9 | G9sus", TUNE_A, ("piano_tune",), swell=-1),
        Part("Cmaj7 | Am7 | Dm9 | G9sus | Fmaj9 | Dm9 | G9 | Cmaj9", TUNE_B, ("vibes",)),
        Part("Am9 | D9 | Fmaj7 | G9sus", swell=-1),
        Part("Cmaj9 | Em9 | Am7 | Bm7 | Fmaj7 | Dm7 | Am7 | G9sus", TUNE_C, ("piano_tune",)),
        Part("Fmaj9 | Em7 | Dm9 | Cmaj7 | Bbmaj7 | Am7 | Dm9 | G9sus", swell=-1.5),
    ],
    room={"seconds": 2.4, "seed": 91, "early": 0.02, "dark": 0.65, "bright": 8000},
    lufs=-22,
    fall=5.6,
)
