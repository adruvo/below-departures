"""Costa Mirage, day: "Terrace at Six", a slow samba in G when the heat goes, 104 beats a minute."""

from band import Chair, Part, Singer, Song
from colours import AIR, BASS, DARK_NYLON, HANDS, KICK, MALLETS, NYLON, SHAKERS, VIBES, WOOD
from mixdown import Piece
from pads import FELT
from players import Bass, Comp, Drums, Pad, Wheel

TUNE_A = """
    -:.5 B4:.5 D5:.5 F#5:1.5 E5:1 | D5:2.5 -:.5 E5:.5 G5:.5 | A5:1.5 G5:.5 E5:1 C5:1 | B4:.5 C5:.5 F#5:1.5 E5:.5 -:1
  | -:.5 D5:.5 F#5:.5 A5:1.5 F#5:1 | G#5:1.5 F5:.5 E5:1 D5:1 | C5:.5 E5:.5 G5:1 B5:1.5 A5:.5 | F#5:1 E5:.5 C5:1.5 -:1"""
TUNE_A2 = """
    E5:1.5 D5:.5 A5:1.5 G5:.5 | F#5:1 D5:1 B4:1 -:1 | -:.5 C5:.5 E5:.5 G5:.5 B5:1.5 G5:.5 | A5:1 F#5:.5 E5:1.5 -:1
  | F#5:1 A5:.5 D6:1.5 A5:1 | B5:1 G#5:.5 F5:1.5 D5:1 | E5:.5 G5:.5 C5:1 B4:1 E5:1 | D5:2.5 -:1.5"""
TUNE_B = """
    B5:2 G5:1 E5:1 | D5:.5 F5:.5 Bb5:1.5 A5:.5 F5:1 | F#5:1.5 A5:.5 D5:2 | F5:1 G#5:.5 B4:1.5 -:1
  | E5:1 G5:.5 C#5:1.5 B4:1 | A4:.5 C#5:.5 E5:1 G5:1.5 -:.5 | E5:1.5 D5:.5 C5:1 G5:1 | F#5:1 Eb5:1 C5:1 -:1"""
TUNE_C = """
    -:1 D5:1 G5:1.5 F#5:.5 | D5:2 -:2 | -:1 C5:1 A5:1.5 G5:.5 | E5:2 -:2
  | -:1 E5:1 B5:1.5 G5:.5 | F#5:1 E5:1 C#5:2 | C5:1.5 E5:.5 G5:1 B5:1 | A5:2 -:2"""

THUMB = [
    ((0, 1.3, -2, "low"), (0.5, 0.4, 0, "top"), (1.5, 0.8, -1, "top"), (2, 1.3, -3, "low"), (3, 0.6, 0, "top")),
    ((0, 1.3, -2, "low"), (1, 0.4, -1, "top"), (1.5, 0.9, 0, "top"), (2, 0.9, -3, "low"), (2.5, 1.2, -1, "top")),
    ((0, 1.3, -2, "low"), (0.75, 0.6, -1, "top"), (2, 1.3, -3, "low"), (2.5, 0.4, 0, "top"), (3.5, 0.6, -1, "top")),
]
STILL = [((0, 3, -1, "all"),), ((0, 1.6, -1, "all"), (2.5, 1.2, -3, "top"))]
SURDO = [
    ((0, 0.7, 1, -4), (1.5, 0.4, 5, -5), (2, 1.5, 5, 0)),
    ((0, 1.3, 1, -3), (2, 1.2, 5, 0), (3.5, 0.4, "to", -4)),
    ((0, 1.3, 1, -3), (1.5, 0.4, 1, -5), (2, 1.6, 1, 0)),
]
HAND = [
    {"conga_mute": "4..3..4.b..34...", "conga": "......c...5....4", "tumba": "......b.6......."},
    {"conga_mute": "4..3....4..3..4.", "conga": "......5.......54", "tumba": "........6......."},
    {"conga_mute": "4.b3..4....34...", "quinto": "......4....3....", "tumba": "........6.....3."},
]
SHAKE = [{"shaker_a": "5.23.4.35.2.34.3"}, {"shaker_a": "5.23.4.35.3.24.b"}, {"shaker_b": "4..35..34..35.b."}]
MALLET = [". 2 . 4 3 . 5 .", "1 . 3 . . 4 . 2", ". 3 . . 5 . 4 2"]

SONG = Song(
    piece=Piece(
        "terrace_at_six",
        "Terrace at Six",
        tempo=104,
        beats=4,
        steps=4,
        masks=("x.....x...x.....", "x..x..x...x..x..", "x..x..x.x.xx.x.x"),
        gong=(64, 62, 69, 67),
    ),
    scale="G A B C D E F#",
    chairs={
        "guitar": Chair(-25, Comp("guitar", (50, 71), {"": THUMB, "still": STILL}, 0.01), 0.2, -15, 0.7, NYLON),
        "air": Chair(-35, Pad("", (57, 76), (1, 3), every=2, partials=FELT), -0.15, -8, 1, AIR),
        "bass": Chair(-28, Bass("bass", 28, SURDO), 0, -24, 0.15, BASS),
        "hands": Chair(-32, Drums(HAND), -0.3, -15, 0.6, HANDS),
        "shaker": Chair(-37, Drums(SHAKE), 0.4, -17, 0.4, SHAKERS),
        "marimba": Chair(-31, Wheel("marimba", (62, 86), MALLET, 1.0, 0.12), -0.45, -13, 0.7, MALLETS),
        "rim": Chair(-39, Drums([{"claves_soft": "5.....5.....4..."}, {"claves_soft": "5..4......5....."}]), 0.35, -13, 0.4, WOOD),
        "kick": Chair(-36, Drums([{"kick": "3.......6......."}], seconds={"kick": 0.5}), 0, -24, 0.2, KICK),
        "vibes": Chair(-24.5, None, -0.05, -12, 0.7, VIBES),
        "guitar_tune": Chair(-24, None, 0.08, -13, 0.6, DARK_NYLON),
    },
    singers={
        "vibes": Singer("vibes", legato=0.3, release=0.4, grace=0.12),
        "guitar_tune": Singer("guitar", down=0, grace=0.2),
    },
    layers={
        "calm": ("guitar", "air"),
        "run": ("bass", "hands", "shaker"),
        "busy": ("marimba", "rim", "kick"),
        "tune": ("vibes", "guitar_tune"),
    },
    parts=[
        Part("Gmaj9 | Cmaj9 | Gmaj9 | D13sus", feel="still", out=("hands",), swell=-2),
        Part("Gmaj7 | Bm7 | Am7 | D9 | Bm7 | E7b9 | Am9 | D9", TUNE_A, ("guitar_tune",), early=0.2),
        Part("G69 | Bm7 | Cmaj7 | D9 | Bm7 | E7b9 | Am9 | D13sus", TUNE_A2, ("vibes",), early=0.2),
        Part("Cmaj7 | Bb6 | Bm7 | Bdim7 | A9 | A9 | Am7 | D7b9", TUNE_B, ("vibes", "guitar_tune"), swell=1),
        Part("Gmaj7 | G13 | Cmaj7 | Cm6 | Bm7 | E9 | Am7 | D9sus", swell=-0.5),
        Part("Gmaj7 | Gmaj7 | Am7 | Am7 | Em9 | A9 | Cmaj7 | D13sus", TUNE_C, ("guitar_tune",), feel="still", swell=-1),
        Part("Gmaj7 | Bm7 | Cmaj7 | Cm6 | G/B | E7 | Am9 | D13", swell=0),
    ],
    room={"seconds": 1.25, "seed": 8, "early": 0.014, "dark": 0.6, "bright": 10000},
    lufs=-20.5,
)
