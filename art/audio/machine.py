"""The bodies of the machine: wood, rubber and air, what the eye sees at that moment.

    python art/audio/machine.py

Their voices, the tones that some of them have, are in tones.py: the game plays them on the next sixteenth.
"""

import numpy as np
from strokes import Sound, air, bump, mix, motor, tap, write_table
from studio import RATE, eq, hit


def bag_drop(dice, index):
    """A suitcase falls onto rubber: chest, skin, handle."""
    return mix(
        (0, tap("cajon_low", dice, 0.28, index * 0.5 - 1)),
        (0.008, tap("frame_low", dice, 0.16, 4, 90), -5),
        (0.055, tap("cajon_mid", dice, 0.1, 4, 200), -9),
        (0.02, tap("shaker_soft", dice, 0.1, -7, 700), -13),
    )


def read(dice, index):
    return tap("claves_soft", dice, 0.045, 6 + index * 0.2, 1500)


def push(dice, index):
    """Air, then a rubber pad against the side of a case."""
    return mix(
        (0, air(dice, 0.1, 900, 5500, lambda time: time**0.5 * (1 - time) ** 1.5), -13),
        (0.05, tap("cajon_mid", dice, 0.13, 2 + index * 0.4)),
        (0.055, tap("slap", dice, 0.05, -10, 300, 3500), -12),
    )


def scan_in(dice, _):
    """A curtain of rubber, and a low hum behind it."""
    curtain = eq(hit("stir", dice, 0.4, pitch=-3), 700) * np.hanning(int(0.4 * RATE))[:, None]
    return mix(
        (0, curtain),
        (0.1, motor(dice, 0.9, 146.8, 148, lambda time: np.sin(np.pi * time) ** 0.7, 0.1), -12),
    )


def store(dice, index):
    return mix(
        (0, motor(dice, 0.16, 260, 350, bump), -9),
        (0.13, tap("wood_low", dice, 0.09, -9 + index * 0.4, 180, 3500)),
        (0.135, tap("cajon_mid", dice, 0.07, 7), -6),
    )


def release(dice, index):
    return mix(
        (0, tap("wood_low", dice, 0.07, -5 + index * 0.4, 250, 4500)),
        (0.02, motor(dice, 0.18, 330, 230, bump), -9),
    )


def second_look(dice, index):
    """A case is turned over on a table: a slide and a knock."""
    return mix(
        (0, air(dice, 0.22, 600, 4000, lambda time: np.sin(np.pi * time) ** 1.5), -15),
        (0.2, tap("cajon_mid", dice, 0.14, -1 + index * 0.5)),
        (0.21, tap("wood_low", dice, 0.07, -4, 250), -6),
    )


def opened(dice, index):
    """Two locks spring open."""
    return mix(
        (0, tap("claves_soft", dice, 0.05, 1 + index * 0.4, 700)),
        (0.004, tap("brake", dice, 0.05, 9, 1800), -12),
        (0.11, tap("claves_soft", dice, 0.06, -1 + index * 0.4, 600), 1),
        (0.115, tap("cajon_mid", dice, 0.1, 5), -5),
    )


def load(dice, index):
    """The dull one: a case among cases in the belly of a plane."""
    return mix(
        (0, tap("bassdrum", dice, 0.3, 5 + index * 0.3), -4),
        (0, tap("cajon_low", dice, 0.3, -3 + index * 0.4)),
        (0.03, tap("cajon_slap", dice, 0.1, -7, 200, 2500), -10),
        (0.09, tap("shaker_soft", dice, 0.12, -9, 500, 4000), -14),
    )


def wrapping(dice, index):
    """Foil goes round a case: a roll that runs, and a rustle that comes round three times."""
    rustle = air(dice, 1.1, 2200, 9500, lambda time: (0.35 + 0.65 * np.sin(np.pi * 3 * time) ** 2) * np.sin(np.pi * time) ** 0.5)
    grains = np.minimum(dice.random.random(len(rustle)) ** 9 * 2.2, 1)
    return mix(
        (0, motor(dice, 1.1, 210 + index * 8, 236, bump, 0.2), -11),
        (0, rustle * grains[:, None]),
        (0, rustle, -13),
    )


def wrapped(dice, index):
    """The foil is torn off and pressed down."""
    return mix(
        (0, air(dice, 0.16, 1800, 9000, lambda time: time**1.5 * (1 - time) ** 0.3), -4),
        (0.15, tap("slap", dice, 0.04, 4 + index, 900, 7000), -4),
        (0.2, tap("cajon_mid", dice, 0.09, 5, 180), -3),
    )


def box_closing(dice, index):
    """Three flaps of card fold in, one after the other, and a roll of tape runs over them."""
    flaps = [(number * 0.09, tap("cajon_slap", dice, 0.08, -4 + number + index * 0.4, 260, 5000), -3 - number) for number in range(3)]
    return mix(
        *flaps,
        (0.3, air(dice, 0.3, 1500, 7000, lambda time: time**0.6 * (1 - time) ** 0.2), -5),
        (0.6, tap("claves_soft", dice, 0.03, 4, 1400), -4),
    )


def box_out(dice, index):
    """A heavy box slides out over rollers, and settles on the belt."""
    rollers = [(number * 0.045, tap("wood_low", dice, 0.05, 3 + (number + index) % 3, 300), -8 - number) for number in range(6)]
    return mix(*rollers, (0.0, tap("cajon_low", dice, 0.26, -2 + index * 0.4)), (0.24, tap("bassdrum", dice, 0.2, 7), -7))


def rebooked(dice, index):
    """A needle printer writes a line, and a hand slaps the new tag on."""
    needles = [(number * 0.021, tap("claves_soft", dice, 0.014, 7 + (number * 5 + index) % 4, 2200), -5 - 3 * (number % 3 == 1)) for number in range(16)]
    return mix(
        *needles,
        (0.0, motor(dice, 0.36, 520, 560, bump, 0.15), -17),
        (0.44, tap("slap", dice, 0.05, -4, 300, 5000), 1),
        (0.445, tap("cajon_mid", dice, 0.1, 3 + index * 0.4, 170), 0),
    )


def lift(dice, _):
    def shape(time):
        return np.minimum(time / 0.1, 1) * np.minimum((1 - time) / 0.12, 1).clip(0) ** 0.7

    return mix(
        (0, motor(dice, 1.05, 98, 147, shape), -3),
        (0, eq(hit("ratchet_slow", dice, 1.0), 900, 6000), -13),
        (1.02, tap("cajon_mid", dice, 0.12, 3), 1),
    )


def cart_go(dice, _):
    """The latch lets go, the wheels sing higher, and it is gone."""
    return mix(
        (0, tap("brake", dice, 0.2, 5, 500), -9),
        (
            0.03,
            air(dice, 0.9, 300, 4200, lambda time: np.minimum(time / 0.22, 1) ** 1.8 * (1 - time) ** 1.6),
            -9,
        ),
        (0.03, motor(dice, 0.9, 147, 440, lambda time: np.minimum(time / 0.12, 1) * (1 - time) ** 1.2, 0.15), -4),
    )


def cart_stop(dice, _):
    def comes(sharp):
        return lambda time: time ** (1.5 if sharp else 0.7) * np.minimum((1 - time) / (0.12 if sharp else 0.1), 1).clip(
            0
        )

    return mix(
        (0, air(dice, 0.6, 300, 3200, comes(True)), -10),
        (0, motor(dice, 0.6, 392, 147, comes(False), 0.15), -5),
        (0.57, tap("cajon_low", dice, 0.25, 3), 1),
    )


MACHINE = {
    "bag_drop": Sound(6, -24, bag_drop, (85, 4)),
    "read": Sound(6, -34, read),
    "push": Sound(6, -29, push, (150, 9)),
    "scan_in": Sound(6, -34, scan_in),
    "store": Sound(5, -31, store, (160, 3)),
    "release": Sound(5, -32, release),
    "second_look": Sound(4, -29, second_look, (150, 6)),
    "opened": Sound(4, -28, opened, (150, 4)),
    "load": Sound(6, -23, load, (62, 4)),
    "lift": Sound(3, -31, lift, (150, 6)),
    "cart_go": Sound(3, -27, cart_go),
    "cart_stop": Sound(3, -28, cart_stop, (110, 3)),
    "wrapping": Sound(3, -31, wrapping, (210, 2)),
    "wrapped": Sound(3, -29, wrapped, (180, 3)),
    "box_closing": Sound(3, -29, box_closing, (120, 3)),
    "box_out": Sound(3, -26, box_out, (90, 3)),
    "rebooked": Sound(4, -29, rebooked, (170, 3)),
}


if __name__ == "__main__":
    write_table("machine", MACHINE)
