"""The interface and the hand of the player: dry, small, close to the ear. Loud things are rare things.

python art/audio/interface.py
"""

import numpy as np
from strokes import Sound, air, bump, mix, motor, tap, write_table
from studio import tone


def ui_hover(dice, index):
    return tap("wood", dice, 0.03, 5 + index * 0.4, 1200)


def ui_click(dice, index):
    return mix(
        (0, tap("wood", dice, 0.07, -3 + index * 0.3, 500)),
        (0.004, tap("cajon_mid", dice, 0.06, 9), -8),
        (0.055, tap("wood", dice, 0.03, 2, 1500), -13),
    )


def ui_confirm(dice, _):
    """Two bars, a fifth up."""
    return mix(
        (0, tap("wood", dice, 0.06, 0, 500), -9),
        (0, tone("marimba", 74, 0.18, dice, 1)),
        (0.085, tone("marimba", 81, 0.3, dice, 2)),
        (0.085, tone("vibes", 81, 0.35, dice, 1, 0.3), -9),
    )


def ui_back(dice, _):
    return mix(
        (0, tap("wood", dice, 0.06, -2, 500), -9),
        (0, tone("marimba", 81, 0.12, dice, 1)),
        (0.085, tone("marimba", 74, 0.25, dice, 1), -1),
    )


def ui_open(dice, _):
    """A page is laid on the desk."""
    return mix(
        (0, air(dice, 0.16, 1200, 7000, lambda time: np.sin(np.pi * time) ** 1.2), -17),
        (0.13, tap("cajon_mid", dice, 0.09, 6)),
        (0.135, tone("marimba", 78, 0.2, dice, 1), -5),
    )


def ui_error(dice, _):
    return mix(
        (0, tap("cajon_mid", dice, 0.12, 2)),
        (0, tone("slit", 50, 0.12, dice, 2), -2),
        (0.115, tap("cajon_mid", dice, 0.16, 0)),
        (0.115, tone("slit", 48, 0.16, dice, 2), -1),
    )


def place(dice, index):
    """A belt snaps into the floor."""
    return mix(
        (0, tap("cajon_slap", dice, 0.1, 3 + index * 0.25)),
        (0.012, tap("wood", dice, 0.05, -4, 700), -5),
        (0.03, tap("brake", dice, 0.09, 7, 1800), -14),
    )


def place_machine(dice, _):
    """It lands, turns once and is bolted down."""
    return mix(
        (0, tap("bassdrum", dice, 0.35, 3), -2),
        (0, tap("cajon_low", dice, 0.25)),
        (0.05, motor(dice, 0.2, 170, 260, bump), -4),
        (0.24, tap("cajon_slap", dice, 0.09, 5, 300), -3),
        (0.27, tap("brake", dice, 0.4, 3, 700), -11),
    )


def erase(dice, index):
    return mix(
        (0, air(dice, 0.13, 700, 6500, lambda time: time**2.5), -14),
        (0.115, tap("cajon_mid", dice, 0.1, 6 + index * 0.3), 0),
        (0.12, tap("wood", dice, 0.05, -6, 400), -4),
    )


def rule(dice, _):
    """A lever and a small bar: the machine has understood."""
    return mix(
        (0, tap("wood", dice, 0.05, 1, 600)),
        (0.03, tone("marimba", 78, 0.15, dice, 1), -2),
        (0.035, tap("ratchet", dice, 0.08, 0, 1200), -12),
    )


def stamp(dice, _):
    """Air before it, paper after it."""
    return mix(
        (0, air(dice, 0.07, 900, 5000, lambda time: time), -18),
        (0.06, tap("cajon_low", dice, 0.3, -2)),
        (0.06, tap("frame_low", dice, 0.3, -3), -3),
        (0.06, tap("slap", dice, 0.09, -8, 500, 5000), -8),
        (0.2, air(dice, 0.13, 1500, 7000, lambda time: (1 - time) * np.sin(np.pi * time) ** 0.4), -24),
    )


def flap(dice, index):
    return mix(
        (0, tap("slap", dice, 0.035, 3 + (index % 4) * 0.7, 900, 9000)),
        (0.004, tap("wood", dice, 0.03, -7 + index * 0.3, 500, 3500), -6),
    )


def flap_board(dice, _, cells=14, seconds=1.1):
    """A row of the board turns: every cell a few flaps, they slow down and stop one after the other."""
    parts = []
    for cell in range(cells):
        at, gap = cell * 0.012, 0.032 + dice.random.uniform(0, 0.012)
        while at < seconds * (0.45 + 0.55 * cell / cells):
            level = -6 + dice.random.normal(0, 2.5) - (3 if at < 0.3 else 0)
            parts.append((at, flap(dice, int(dice.random.integers(8))), level))
            at += gap
            gap *= 1.09
    return mix(*parts)


def money(dice, _):
    """The drawer, and three small bells."""
    bells = [
        (0.12 + step * 0.055, tone("glock", note, 0.5, dice, 1, 0.25), -5 - step)
        for step, note in enumerate((86, 90, 93))
    ]
    return mix(
        (0, tap("ratchet", dice, 0.13, 0, 900), -10),
        (0.05, tap("cajon_mid", dice, 0.1, 5), -4),
        *bells,
    )


def hint(dice, _):
    """Somebody taps on your shoulder: a fourth on the vibraphone, played softly."""
    return mix(
        (0, tone("vibes", 76, 0.3, dice, 1, 0.4)),
        (0.14, tone("vibes", 81, 0.7, dice, 1, 0.6), -1),
    )


def medal(dice, _):
    """A ribbon, metal on cloth, and a small bright chord."""
    chord = [
        (0.1 + step * 0.07, tone("glock", note, 1.0, dice, 1, 0.5), -5 - step * 0.5)
        for step, note in enumerate((74, 78, 81, 86))
    ]
    return mix(
        (0, tap("cajon_mid", dice, 0.12, 3)),
        (0.02, tap("brake", dice, 0.2, 9, 1500), -14),
        (0.1, tone("vibes", 74, 1.2, dice, 1, 0.6), -4),
        *chord,
    )


def gear(first, second):
    """A clock that is told to run faster or slower."""

    def make(dice, index):
        return mix(
            (0, tap("ratchet", dice, 0.07, 2 + index * 0.4, 1000), -7),
            (0.02, tone("marimba", first, 0.1, dice, 1)),
            (0.09, tone("marimba", second, 0.2, dice, 1), 1),
        )

    return make


INTERFACE = {
    "ui_hover": Sound(5, -40, ui_hover),
    "ui_click": Sound(4, -30, ui_click, (200, 2)),
    "ui_confirm": Sound(2, -27, ui_confirm),
    "ui_back": Sound(2, -29, ui_back),
    "ui_open": Sound(2, -29, ui_open, (160, 2)),
    "ui_error": Sound(3, -27, ui_error, (170, 8)),
    "place": Sound(6, -25, place, (150, 7)),
    "place_machine": Sound(3, -23, place_machine, (70, 4)),
    "erase": Sound(4, -27, erase, (150, 5)),
    "rule": Sound(3, -29, rule),
    "stamp": Sound(3, -22, stamp, (70, 3)),
    "flap": Sound(8, -36, flap),
    "flap_board": Sound(3, -33, flap_board),
    "money": Sound(3, -27, money, (160, 0)),
    "hint": Sound(2, -29, hint),
    "medal": Sound(2, -26, medal, (150, 2)),
    "speed_up": Sound(2, -31, gear(74, 81)),
    "speed_down": Sound(2, -31, gear(81, 74)),
}


if __name__ == "__main__":
    write_table("interface", INTERFACE)
