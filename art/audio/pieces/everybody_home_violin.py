"""The violin of the ending. It plays over "Everybody Home", beat for beat, in a career in which it came down from
the shelf of lost things and went back to its owner. Without it the piece is whole as well.
"""

from dataclasses import replace

from band import Chair, Part, Singer
from colours import BOWED
from pieces import everybody_home as whole

REST_2, REST_4 = "-:4 | -:4", "-:4 | -:4 | -:4 | -:4"
FIRST = f"{REST_4} | {REST_2} | A4:1 B4:.5 C5:.5 E5:2 | =:1 D5:2 -:1"
ALONE = "C5:2 A4:2 | G4:1 B4:1 E5:2 | F5:1.5 E5:.5 D5:2 | B4:3 -:1"
UNDER = "C5:2 E5:2 | D5:3 B4:1 | C5:2 F5:2 | G5:3 -:1 | A5:2 G5:2 | E5:3 C5:1 | F5:2 D5:2 | D5:3 -:1"
HOME = "C5:2 A4:2 | G4:3 E5:1 | F5:2 A5:2 | G5:3 B4:1 | A4:1 C5:1 F5:2 | D5:2 B5:2 | C6:2 A5:2 | G5:3 -:1"
HIGH = "A5:4 | G5:2 B5:2 | A5:1 F5:1 D6:2 | D5:2 F5:2 | A5:2 C6:2 | B5:3 A5:1 | C6:2 E6:2 | D6:3 -:1"
LAST = "C6:4 | A5:4 | G5:2 D6:2"


def bows(part, tune):
    """The same bars, and nobody plays but the violin."""
    return Part(part.chords, feel=part.feel, swell=part.swell, solos={"bow": tune} if tune else {})


TUNES = {1: FIRST, 2: ALONE, 4: UNDER, 7: HOME, 8: HIGH, 9: LAST, 10: "E6:4"}

SONG = replace(
    whole.SONG,
    piece=replace(whole.SONG.piece, name="everybody_home_violin", title="Everybody Home, violin"),
    chairs={"bow": Chair(-24, None, 0.12, -7, 0.7, BOWED)},
    singers={"bow": Singer("psaltery_bowed", legato=0.2, release=0.5, late=0.03)},
    layers={"all": ("bow",)},
    parts=[bows(part, TUNES.get(index)) for index, part in enumerate(whole.SONG.parts)],
    lufs=-27.0,
)
