"""The music of the films for the store: "One Suitcase" in C, 112 beats a minute, one version for every film.

    python art/audio/film.py [trailer|short|demo ...]

It is written for the cuts in store/cuts.py, bar by bar: one suitcase alone, the belts start, every airport answers with its
own instrument, the lights go out, somebody looks for the reason, and at the goal the gong gets its answer.
"""

import sys
from pathlib import Path

from band import Chair, Part, Singer, Song, mixed
from colours import AIR, BASS, BELLS, BUTTONS, HARP, KICK, MALLETS, NYLON, PIANO, SHAKERS, THUMBS, VIBES, ZITHER, cut
from mixdown import Piece
from ogg import MUSIC, write
from pads import FELT
from players import Bass, Comp, Drums, Pad, Wheel

TARGET = Path(__file__).resolve().parents[2] / "store" / "music"

RINGS = [((0, 7, 0, "up"),)]
GUITAR = {
    "": [
        ((0, 0.7, -1, "all"), (0.75, 0.4, -3, "top"), (1.5, 0.8, 0, "all"), (2.5, 0.4, -1, "all"), (3, 0.8, -1, "all")),
        ((0, 0.7, -1, "all"), (1.5, 0.4, -1, "all"), (2, 0.4, -4, "low"), (2.5, 0.8, 0, "all"), (3.5, 0.4, -2, "up")),
        ((0, 0.4, -1, "all"), (0.5, 0.8, -2, "top"), (1.5, 0.8, 0, "all"), (3, 0.4, -2, "all"), (3.5, 0.4, -1, "up")),
    ],
    "half": [((0, 0.7, -1, "all"), (0.75, 0.4, -3, "top"), (1.5, 0.4, 0, "all"))],
    "end": RINGS,
}
LINE = {
    "": [
        ((0, 1.4, 1, 0), (1.5, 0.4, 1, -4), (2, 0.9, 5, -1), (3, 0.8, "to", -2)),
        ((0, 0.7, 1, 0), (0.75, 0.6, 8, -4), (1.5, 0.9, 5, -2), (2.5, 1.2, 1, -1)),
        ((0, 1.4, 1, 0), (1.5, 0.4, 5, -4), (2, 1.3, 1, -1), (3.5, 0.4, "to", -4)),
    ],
    "half": [((0, 1.4, 1, 0), (1.5, 0.3, 1, -3))],
    "still": [((0, 3.8, 1, -2),)],
    "end": [((0, 7, 1, 1),)],
}
BEAT = {
    "": [
        {"kick": "8.....5.7..4....", "brush": "4.4.8.4.4.5.8.4c"},
        {"kick": "8..4....7.....5.", "brush": "4.4.8.4.4.b.8.45"},
        {"kick": "8.....5.7.......", "brush": "4.5.8.4.4.5.8.4."},
    ],
    "half": [{"kick": "8.....5.........", "brush": "4.4.8.5........."}],
    "rise": [{"kick": "7...7...7...7.7.", "cajon_mid": "3.4.4.5.56566778"}],
    "end": [{"kick": "9...............", "ride": "7...............", "marktree": "3..............."}],
}
HANDS = {
    "": [{"conga_mute": "4..3..4...34....", "conga": "......5...5....5"}, {"conga_mute": "4..3....4..3..4.", "conga": "......5.......65"}],
    "half": [{"conga_mute": "4..3..4.........", "conga": "......5........."}],
}
SHAKE = {
    "": [{"shaker_a": "5.23.4.35.2.34.3"}, {"shaker_a": "5.23.4.35.3.24.b"}],
    "half": [{"shaker_a": "5.23.4.3........"}],
}
WHEEL = ["0 2 4 . 3 5 . 4", "0 . 2 4 5 . 3 2", "0 2 3 5 . 4 2 3"]
MALLET = {
    "": [". 2 . 4 3 . 5 .", "1 . 3 . . 4 . 2", ". 3 . . 5 . 4 2"],
    "build": ["0 2 4 2 5 2 4 2", "0 3 2 4 5 3 2 4", "0 2 3 5 4 2 5 3"],
}

CHAIRS = {
    "guitar": Chair(-26, Comp("guitar", (50, 71), GUITAR, 0.008), 0.3, -14, 0.7, NYLON),
    "piano": Chair(-30, Comp("piano", (52, 74), {"": [((0, 3.4, -1, "all"),)], "end": RINGS}, 0.012), -0.3, -11, 0.8, PIANO),
    "air": Chair(-33, Pad("", (55, 76), (0, 1, 3), partials=FELT, early=0.3), 0, -6, 1, AIR),
    "bass": Chair(-26.5, Bass("bass", 28, LINE), 0, -22, 0.15, BASS),
    "beat": Chair(-29, Drums(BEAT, seconds={"kick": 0.4}), 0, -14, 0.7, KICK),
    "hands": Chair(-32, Drums(HANDS), -0.4, -14, 0.6, MALLETS),
    "shaker": Chair(-37, Drums(SHAKE), 0.4, -15, 0.4, SHAKERS),
    "marimba": Chair(-29, Wheel("marimba", (62, 86), MALLET, 0.8, 0.05), -0.45, -12, 0.7, MALLETS),
    "harp": Chair(-31, Wheel("harp", (60, 84), WHEEL, 1.5, 0.05), 0.45, -10, 0.8, HARP),
    "gong": Chair(-32, None, 0, -6, 0.8, cut(200)),
    "piano_tune": Chair(-27, None, 0, -9, 0.8, PIANO),
    "vibes": Chair(-25.5, None, 0.05, -10, 0.7, VIBES),
    "zither": Chair(-34, None, 0.2, -10, 0.6, ZITHER),
    "marimba_tune": Chair(-34, None, -0.1, -12, 0.6, MALLETS),
    "accordion": Chair(-31, None, -0.15, -12, 0.5, BUTTONS),
    "glass": Chair(-34, None, 0.1, -7, 0.7, AIR),
    "thumbs": Chair(-34, None, 0.15, -11, 0.6, THUMBS),
    "chimes": Chair(-31, None, 0, -7, 0.7, BELLS),
}
SINGERS = {
    "gong": Singer("tubular", legato=2, release=1.2),
    "piano_tune": Singer("piano", legato=0.3, release=0.4),
    "vibes": Singer("vibes", legato=0.3, release=0.4),
    "zither": Singer("psaltery", legato=0.6, release=0.5),
    "marimba_tune": Singer("marimba", legato=0.2),
    "accordion": Singer("accordion", legato=0.02, release=0.1, grace=0.1, late=0.01),
    "glass": Singer("glass", legato=0.3, release=0.8, late=0.02),
    "thumbs": Singer("kalimba", legato=0.8, release=0.3),
    "chimes": Singer("chimes", legato=1, release=0.9),
}
ALONE = "A4:1 G4:1 D5:2"
ANSWER = {"vibes": "A5:1 G5:1 D6:2", "gong": "A4:1 G4:1 D5:2", "chimes": "A4:1 G4:1 D5:2"}
HOME = {"vibes": "C6:4", "gong": "C5:4", "chimes": "C5:4"}


def only(*playing):
    """Everybody but these listens."""
    return tuple(name for name, chair in CHAIRS.items() if chair.player and name not in playing)


TRAILER = [
    # One suitcase. Then eleven thousand more.
    Part("Fmaj9", ALONE, ("piano_tune",), out=only()),
    Part("C69 | G/B | Am7 | Fmaj7", "-:4 | -:4 | E5:1 G5:.5 A5:1.5 G5:1 | E5:1.5 D5:.5 C5:1 -:1", ("vibes",), out=("harp", "piano")),
    # The machine is built.
    Part("C | Em7", "G5:1.5 E5:.5 D5:2 | B4:1 D5:1 G5:2", ("piano_tune",), feel="build", out=("harp", "hands", "guitar")),
    # A cut and an instrument every six beats: Alpine Halt, Costa Mirage, Old Harbour, Fogmoor, Dune Gate.
    Part(
        "Fmaj7 | C | Am7 | D9 | Fmaj7 | Fm6 | C/G | Bb6",
        out=("piano", "marimba"),
        solos={
            "zither": "-:2 A4:.5 C5:.5 F5:1 | E5:1 G5:1 C6:1.5 -:.5 | -:4 | -:4 | -:4 | -:4 | -:4 | -:4",
            "marimba_tune": "-:4 | -:4 | C5:.5 E5:.5 -:.5 G5:.5 -:.5 E5:.5 -:.5 A5:.5 | -:.5 F#5:.5 -:.5 E5:.5 -:2 | -:4 | -:4 | -:4 | -:4",
            "accordion": "-:4 | -:4 | -:4 | -:2 A4:.5 C5:.5 E5:1 | F5:1.5 E5:.5 C5:1 A4:1 | -:4 | -:4 | -:4",
            "glass": "-:4 | -:4 | -:4 | -:4 | -:4 | C5:1 D5:1 Ab5:2 | G5:2 -:2 | -:4",
            "thumbs": "-:4 | -:4 | -:4 | -:4 | -:4 | -:4 | -:2 G4:.5 C5:.5 E5:1 | D5:1.5 C5:.5 Bb4:1 G4:1",
        },
    ),
    # One fuse: the lights go out in the middle of the bar.
    Part("G7sus", feel="half", out=("piano", "air", "marimba", "harp")),
    Part("Am9 | Fmaj9", "-:2 E5:1 D5:1 | A4:2.5 -:1.5", ("piano_tune",), out=only("air"), swell=-1),
    # The true reason.
    Part("Am7 | Dm9", "C5:1 E5:1 B4:2 | F5:1 E5:1 A4:2", ("piano_tune",), feel="still", out=only("air", "harp", "bass"), swell=-1),
    Part("Fmaj7", feel="build", out=("hands", "guitar", "beat")),
    Part("G9sus", feel="rise", out=("hands", "guitar"), swell=1),
    # The goal, and the name of the game.
    Part("Fmaj9", solos=ANSWER, swell=1.5, out=("piano",)),
    Part("Cmaj9", solos=HOME, swell=1.5, out=("piano",)),
    Part("C69", feel="end", swell=1, out=("hands", "shaker", "marimba", "harp")),
    Part("C69", out=only()),
]
SHORT = [
    Part("Fmaj9", ALONE, ("piano_tune",), out=only()),
    Part("C69 | G/B", "E5:1 G5:.5 A5:1.5 G5:1 | D5:1.5 B4:.5 G4:1 -:1", ("vibes",), out=("harp", "piano")),
    Part("Am7", out=("piano", "marimba"), solos={"marimba_tune": "C5:.5 E5:.5 -:.5 G5:.5 -:2", "thumbs": "-:2 E5:.5 G5:.5 A5:1"}),
    Part("G7sus", feel="half", out=("piano", "air", "marimba", "harp")),
    Part("Fmaj9", solos=ANSWER, swell=1.5, out=("piano",)),
    Part("Cmaj9", feel="end", solos=HOME, swell=1.5, out=("hands", "shaker", "marimba", "harp")),
    Part("Cmaj9", out=only()),
]
DEMO = [
    Part("C69 | G/B | Am7 | Fmaj7", "-:4 | E5:1 G5:.5 A5:1.5 G5:1 | E5:1.5 D5:.5 C5:1 A4:1 | C5:1 E5:1 A5:1.5 -:.5", ("vibes",), out=("harp", "piano")),
    Part("Am9", "E5:1 D5:1 B4:2", ("piano_tune",), feel="still", out=only("air", "harp", "bass"), swell=-1),
    Part("G9sus", feel="rise", out=("hands", "guitar")),
    Part("Fmaj9", solos=ANSWER, swell=1.5, out=("piano",)),
    Part("Cmaj9", feel="end", solos=HOME, swell=1.5, out=("hands", "shaker", "marimba", "harp")),
    Part("Cmaj9", out=only()),
]
# Bars of a film; the piece rings half a second longer.
FILMS = {"trailer": (TRAILER, 25.5), "short": (SHORT, 7), "demo": (DEMO, 8)}


def song(name):
    parts, bars = FILMS[name]
    piece = Piece(f"one_suitcase_{name}", "One Suitcase", tempo=112, beats=4, steps=4, masks=("x" * 16,), gong=(69, 67, 74, 72))
    return Song(
        piece=piece,
        scale="C D E F G A B",
        chairs=CHAIRS,
        singers=SINGERS,
        layers={},
        parts=parts,
        room={"seconds": 1.6, "seed": 101, "early": 0.018, "dark": 0.55, "bright": 10000},
        lufs=-17,
        once=bars * 4 * 60 / 112 + 0.5,
        tail=8,
    )


def main(wanted):
    for name in wanted or FILMS:
        write(f"one_suitcase_{name}", mixed(song(name))[""], MUSIC, TARGET)
        print(f"  one_suitcase_{name}")


if __name__ == "__main__":
    main(sys.argv[1:])
