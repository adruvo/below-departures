"""The bags, the heroes of the picture. Each kind has its own outline, material and height, so that it
can be told from far above. They are a little shorter than their length in content/bags.json; that
is the gap between two bags. They may be wider than the belt.

The body of a bag has the coat its owner bought. What belongs to its flight is the strap around it
and the big tag on top.

`<kind>` is the close model. `<kind>_mid` keeps the outline and everything that tells the kinds
apart from the distance where people play, without rounded edges. `<kind>_far` is for views of the
whole airport.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from kit import DARK, STEEL, WHITE, Model, export, write_paints  # noqa: E402

COAT = "ffffff"
"""Takes one of the coats in bag.gdshader."""
FLIGHT = "fffffe"
"""Takes the color of the flight."""
CARD, TAPE, FEATHER, BEAK = "a08f74", "c4b89c", "d2cbbb", "a8875a"
"""No paint here may look like a flight, not even in the corner of an eye."""
PAINTS = [COAT, FLIGHT]


def wheels(m, x, side, radius):
    for y in (-side, side):
        m.tube((x, y - 0.025, radius), (x, y + 0.025, radius), radius, DARK, "rubber", 10)
        m.tube((x, y - 0.028, radius), (x, y + 0.028, radius), radius * 0.5, STEEL, "metal", 8)


def band(m, x, width, across, bottom, top, color=FLIGHT):
    """A strap all the way round a bag of this size."""
    m.box((x, 0, (bottom + top) / 2), (width, across + 0.02, top - bottom + 0.02), color, "strap", 0.008)


def cabin():
    m = Model("cabin", PAINTS)
    # Upright ribs, a grip that is still pulled out behind.
    m.box((0.02, 0, 0.165), (0.44, 0.46, 0.25), COAT, "shell", 0.06, 3)
    for y in (-0.17, -0.105, 0.105, 0.17):
        m.box((0.02, y, 0.292), (0.34, 0.032, 0.02), COAT, "shell", 0.009)
    for x in (-0.206, 0.246):
        m.box((x, 0, 0.165), (0.014, 0.36, 0.16), DARK, "rubber", 0.004)
    m.box((0.02, 0, 0.165), (0.446, 0.466, 0.016), DARK, "rubber", 0.004)
    band(m, 0.02, 0.07, 0.46, 0.04, 0.29)
    for y in (-0.1, 0.1):
        m.tube((-0.2, y, 0.2), (-0.3, y, 0.2), 0.012, STEEL, "metal", 6)
    m.box((-0.3, 0, 0.2), (0.03, 0.26, 0.045), DARK, "rubber", 0.012)
    wheels(m, 0.21, 0.17, 0.05)
    m.plate((0.02, 0, 0.312), (0.27, 0.27))
    return m


def trolley():
    m = Model("trolley", PAINTS)
    # The big one: deep ribs across, corners in rubber, four wheels to the side.
    m.box((0, 0, 0.23), (0.72, 0.56, 0.36), COAT, "shell", 0.085, 4)
    for x in (-0.26, -0.18, 0.18, 0.26):
        m.box((x, 0, 0.408), (0.045, 0.46, 0.022), COAT, "shell", 0.01)
        for y in (-0.282, 0.282):
            m.box((x, y, 0.23), (0.045, 0.022, 0.24), COAT, "shell", 0.01)
    for x in (-0.31, 0.31):
        for y in (-0.235, 0.235):
            m.ball((x, y, 0.36), (0.14, 0.14, 0.12), DARK, "rubber", 10)
            m.ball((x, y, 0.1), (0.14, 0.14, 0.12), DARK, "rubber", 10)
    m.box((0, 0, 0.23), (0.732, 0.572, 0.02), STEEL, "metal", 0.005)
    band(m, 0, 0.12, 0.56, 0.05, 0.41)
    m.box((0, -0.3, 0.27), (0.24, 0.035, 0.045), DARK, "rubber", 0.012)
    for x in (-0.27, 0.27):
        m.tube((x, 0.2, 0.05), (x, 0.3, 0.05), 0.05, DARK, "rubber", 10)
        m.tube((x, -0.3, 0.05), (x, -0.2, 0.05), 0.05, DARK, "rubber", 10)
    m.plate((0, 0, 0.432), (0.31, 0.31))
    return m


def duffel():
    m = Model("duffel", PAINTS)
    # Soft: thick in the middle, it sags at both ends.
    m.ball((0, 0, 0.215), (0.84, 0.52, 0.42), COAT, "cloth", 20)
    m.tube((-0.3, 0, 0.21), (0.3, 0, 0.21), 0.225, COAT, "cloth", 18, bevel=0.06)
    for x in (-0.3, 0.3):
        m.tube((x - 0.018, 0, 0.21), (x + 0.018, 0, 0.21), 0.226, DARK, "strap", 18)
    m.tube((-0.05, 0, 0.21), (0.05, 0, 0.21), 0.236, FLIGHT, "strap", 18)
    m.box((0, 0.1, 0.42), (0.6, 0.018, 0.014), STEEL, "metal", 0.003)
    for side in (-1, 1):
        loop = [(-0.17, 0.2 * side, 0.3), (-0.12, 0.17 * side, 0.45), (0.12, 0.17 * side, 0.45), (0.17, 0.2 * side, 0.3)]
        for start, end in zip(loop, loop[1:]):
            m.tube(start, end, 0.018, DARK, "strap", 6)
    m.box((0.41, 0, 0.23), (0.03, 0.16, 0.05), DARK, "strap", 0.01)
    m.plate((0, 0, 0.452), (0.25, 0.25))
    return m


def box():
    m = Model("box", PAINTS)
    # A removal box that has travelled before: tape, a label, flaps that do not close.
    m.box((0, 0, 0.24), (0.68, 0.58, 0.46), CARD, "cloth", 0.012)
    m.box((0, 0, 0.471), (0.685, 0.09, 0.005), TAPE, "paint", 0)
    for x in (-0.3415, 0.3415):
        m.box((x, 0, 0.39), (0.004, 0.09, 0.16), TAPE, "paint", 0)
    m.box((0.16, 0.16, 0.482), (0.34, 0.25, 0.012), CARD, "cloth", 0.003)
    m.box((0.2, -0.2915, 0.2), (0.16, 0.004, 0.2), DARK, "paint", 0)
    m.box((0.2, -0.293, 0.2), (0.13, 0.004, 0.17), WHITE, "paint", 0)
    band(m, -0.08, 0.1, 0.58, 0.01, 0.47)
    m.plate((-0.08, 0, 0.485), (0.31, 0.31))
    m.box((0.22, -0.18, 0.474), (0.18, 0.13, 0.006), "5c4a40", "paint", 0)
    return m


def outline(points):
    return points + [(x, -y) for x, y in reversed(points)]


CELLO = [
    (-0.58, 0.14), (-0.55, 0.25), (-0.45, 0.32), (-0.3, 0.32), (-0.19, 0.235), (-0.1, 0.205),
    (0.0, 0.24), (0.09, 0.25), (0.18, 0.2), (0.24, 0.1), (0.44, 0.085), (0.55, 0.095), (0.59, 0.06),
]


def instrument():
    m = Model("instrument", PAINTS)
    m.slab(outline(CELLO), 0.03, 0.27, COAT, "shell", 0.045, 3)
    m.slab(outline([(x * 0.62 - 0.1, y * 0.62) for x, y in CELLO[:9]]), 0.26, 0.3, COAT, "shell", 0.015)
    m.slab(outline([(x * 1.012, y * 1.03) for x, y in CELLO]), 0.14, 0.17, STEEL, "metal")
    m.box((-0.05, -0.245, 0.16), (0.24, 0.05, 0.045), DARK, "rubber", 0.014)
    for x, y in ((-0.45, 0.325), (0.05, 0.25), (0.48, 0.095)):
        for side in (-1, 1):
            m.box((x, y * side, 0.155), (0.06, 0.025, 0.07), STEEL, "metal", 0.006)
    band(m, 0.33, 0.12, 0.19, 0.03, 0.27)
    band(m, -0.14, 0.07, 0.46, 0.03, 0.27)
    m.plate((-0.36, 0, 0.304), (0.33, 0.33))
    return m


def pram():
    m = Model("pram", PAINTS)
    # Big wheels, a tub and the folded hood.
    m.box((0.02, 0, 0.27), (0.62, 0.4, 0.17), COAT, "cloth", 0.07, 3)
    for step, (x, radius) in enumerate(((-0.3, 0.17), (-0.22, 0.215), (-0.12, 0.225))):
        m.tube((x, -0.21 - step * 0.004, 0.3), (x, 0.21 + step * 0.004, 0.3), radius, COAT, "cloth", 14, bevel=0.02)
    m.tube((-0.03, -0.226, 0.3), (-0.03, 0.226, 0.3), 0.21, FLIGHT, "strap", 14)
    m.tube((0.0, -0.2, 0.31), (0.0, 0.2, 0.31), 0.19, DARK, "cloth", 14)
    for y in (-0.23, 0.23):
        m.tube((-0.4, y, 0.14), (0.3, y, 0.3), 0.017, STEEL, "metal", 6)
        m.tube((0.3, y, 0.3), (0.47, y, 0.46), 0.017, STEEL, "metal", 6)
    m.tube((0.47, -0.24, 0.46), (0.47, 0.24, 0.46), 0.028, DARK, "rubber", 8)
    for x, radius in ((-0.32, 0.17), (0.24, 0.13)):
        m.tube((x, -0.3, radius), (x, 0.3, radius), 0.014, STEEL, "metal", 6)
        for y in (-0.285, 0.285):
            m.tube((x, y - 0.024, radius), (x, y + 0.024, radius), radius, DARK, "rubber", 18)
            m.tube((x, y - 0.028, radius), (x, y + 0.028, radius), radius * 0.72, WHITE, "paint", 14)
            m.tube((x, y - 0.034, radius), (x, y + 0.034, radius), radius * 0.2, STEEL, "metal", 8)
    m.plate((0.2, 0, 0.372), (0.27, 0.27))
    return m


def skis():
    m = Model("skis", PAINTS)
    body = [(-0.92, 0.1), (-0.86, 0.13), (0.66, 0.13), (0.8, 0.1), (0.86, 0.05)]
    m.slab(outline(body), 0.02, 0.21, COAT, "cloth", 0.045, 3)
    for x in (-0.6, 0.62):
        band(m, x, 0.06, 0.26, 0.02, 0.21, DARK)
    for x in (-0.3, 0.3):
        band(m, x, 0.1, 0.26, 0.02, 0.21)
    m.tube((-0.22, -0.09, 0.235), (0.22, -0.09, 0.235), 0.018, DARK, "strap", 6)
    # Tips that look out of the bag, and the baskets of the poles.
    for y, color in ((-0.045, "8f8674"), (0.045, "5c4a40")):
        m.box((0.88, y, 0.12), (0.12, 0.06, 0.018), color, "paint", 0.006)
        m.box((0.95, y, 0.15), (0.05, 0.055, 0.016), color, "paint", 0.006)
        m.tube((-0.93, y, 0.12), (-0.915, y, 0.12), 0.045, DARK, "rubber", 8)
    m.plate((0, 0, 0.2155), (0.25, 0.25))
    return m


def pet_crate(name="pet_crate", paints=PAINTS, coat=COAT, strap=FLIGHT, has_tag=True):
    m = Model(name, paints)
    m.box((0, 0, 0.11), (0.82, 0.58, 0.18), coat, "shell", 0.045, 2)
    m.box((-0.09, 0, 0.47), (0.6, 0.56, 0.08), coat, "shell", 0.035, 2)
    for x in (-0.36, -0.24, -0.12, 0.0, 0.12, 0.2):
        for y in (-0.26, 0.26):
            m.box((x, y, 0.32), (0.026, 0.026, 0.26), WHITE, "paint", 0.005)
    for y in (-0.17, -0.06, 0.06, 0.17):
        m.box((-0.37, y, 0.32), (0.026, 0.026, 0.26), WHITE, "paint", 0.005)
    band(m, -0.09, 0.1, 0.58, 0.02, 0.2, strap)
    m.box((-0.09, 0, 0.47), (0.1, 0.57, 0.09), strap, "strap", 0.008)
    # The goose: body inside, neck out in front, never impressed.
    m.ball((0.06, 0, 0.3), (0.56, 0.36, 0.3), FEATHER, "cloth", 14)
    m.tube((0.29, 0, 0.32), (0.36, 0, 0.68), 0.066, FEATHER, "cloth", 10, 0.05)
    m.ball((0.38, 0, 0.72), (0.18, 0.13, 0.14), FEATHER, "cloth", 12)
    m.tube((0.45, 0, 0.71), (0.56, 0, 0.68), 0.045, BEAK, "paint", 8, 0.016)
    for y in (-0.06, 0.06):
        m.ball((0.415, y, 0.75), (0.028, 0.02, 0.028), DARK, "glass", 6)
    if has_tag:
        m.plate((-0.12, 0, 0.516), (0.27, 0.27))
    return m


POUCH, SEAL, SOAKED = "3d3830", "b09a6c", "71654f"


def pouch_shape():
    """A sack that is tied up at one end."""
    return outline([(-0.3, 0.16), (-0.24, 0.25), (0.1, 0.27), (0.2, 0.2), (0.25, 0.08), (0.31, 0.13)])


def pouch():
    m = Model("pouch", PAINTS)
    # The dark red sack of an embassy: a gold cord, a seal, nobody asks.
    m.slab(pouch_shape(), 0.03, 0.27, POUCH, "cloth", 0.07)
    m.tube((0.245, 0, 0.03), (0.245, 0, 0.27), 0.095, SEAL, "metal", 10)
    m.tube((0.29, -0.06, 0.25), (0.29, -0.06, 0.3), 0.055, SEAL, "metal", 12)
    band(m, -0.05, 0.09, 0.54, 0.03, 0.27)
    m.plate((-0.05, 0, 0.292), (0.28, 0.28))
    return m


def wet_box():
    m = Model("wet_box", PAINTS)
    # It stood in the rain: a dark foot, a sagging lid, tape that gave up.
    m.box((0, 0, 0.11), (0.7, 0.62, 0.2), SOAKED, "cloth", 0.05, 2)
    m.box((0, 0, 0.29), (0.64, 0.55, 0.22), CARD, "cloth", 0.025)
    m.box((-0.17, 0.14, 0.41), (0.31, 0.3, 0.02), SOAKED, "cloth", 0.004)
    m.box((0.2, -0.12, 0.405), (0.26, 0.34, 0.02), CARD, "cloth", 0.004)
    m.box((0.0, 0.05, 0.415), (0.66, 0.07, 0.008), TAPE, "paint", 0)
    band(m, -0.04, 0.1, 0.62, 0.01, 0.4)
    m.plate((-0.04, 0, 0.425), (0.29, 0.29))
    return m


def mid_wheels(m, places, radius, out):
    for x in places:
        for y in (-out, out):
            m.tube((x, y - 0.025, radius), (x, y + 0.025, radius), radius, DARK, "rubber", 10)


def mid_cabin():
    m = Model("cabin_mid", PAINTS)
    m.box((0.02, 0, 0.165), (0.44, 0.46, 0.25), COAT, "shell", 0.05)
    for y in (-0.14, 0.14):
        m.box((0.02, y, 0.292), (0.34, 0.06, 0.02), COAT, "shell", 0)
    band(m, 0.02, 0.07, 0.46, 0.04, 0.29)
    for y in (-0.1, 0.1):
        m.box((-0.25, y, 0.2), (0.12, 0.028, 0.028), STEEL, "metal", 0)
    m.box((-0.3, 0, 0.2), (0.04, 0.27, 0.05), DARK, "rubber", 0)
    mid_wheels(m, (0.21,), 0.05, 0.19)
    m.plate((0.02, 0, 0.312), (0.27, 0.27))
    return m


def mid_trolley():
    m = Model("trolley_mid", PAINTS)
    m.box((0, 0, 0.23), (0.72, 0.56, 0.36), COAT, "shell", 0.07)
    for x in (-0.22, 0.22):
        m.box((x, 0, 0.408), (0.1, 0.46, 0.022), COAT, "shell", 0)
    for x in (-0.32, 0.32):
        for y in (-0.24, 0.24):
            m.box((x, y, 0.23), (0.11, 0.11, 0.38), DARK, "rubber", 0.03)
    band(m, 0, 0.12, 0.56, 0.05, 0.41)
    m.box((0, -0.3, 0.27), (0.24, 0.045, 0.05), DARK, "rubber", 0)
    m.plate((0, 0, 0.432), (0.31, 0.31))
    return m


def mid_duffel():
    m = Model("duffel_mid", PAINTS)
    m.ball((0, 0, 0.215), (0.84, 0.52, 0.42), COAT, "cloth", 10)
    m.tube((-0.3, 0, 0.21), (0.3, 0, 0.21), 0.225, COAT, "cloth", 10)
    for x in (-0.3, 0.3):
        m.tube((x - 0.02, 0, 0.21), (x + 0.02, 0, 0.21), 0.232, DARK, "strap", 10)
    m.tube((-0.05, 0, 0.21), (0.05, 0, 0.21), 0.238, FLIGHT, "strap", 10)
    for y in (-0.17, 0.17):
        m.box((0, y, 0.43), (0.3, 0.035, 0.04), DARK, "strap", 0)
    m.plate((0, 0, 0.452), (0.25, 0.25))
    return m


def mid_box():
    m = Model("box_mid", PAINTS)
    m.box((0, 0, 0.24), (0.68, 0.58, 0.46), CARD, "cloth", 0)
    m.box((0, 0, 0.472), (0.685, 0.1, 0.006), TAPE, "paint", 0)
    m.box((0.16, 0.16, 0.482), (0.34, 0.25, 0.012), CARD, "cloth", 0)
    m.box((0.2, -0.293, 0.2), (0.14, 0.004, 0.18), WHITE, "paint", 0)
    m.box((0.22, -0.18, 0.476), (0.18, 0.13, 0.006), "5c4a40", "paint", 0)
    band(m, -0.08, 0.1, 0.58, 0.01, 0.47)
    m.plate((-0.08, 0, 0.485), (0.31, 0.31))
    return m


def mid_instrument():
    m = Model("instrument_mid", PAINTS)
    m.slab(outline(CELLO), 0.03, 0.27, COAT, "shell", 0.03)
    m.slab(outline([(x * 1.012, y * 1.03) for x, y in CELLO]), 0.13, 0.17, STEEL, "metal")
    band(m, 0.33, 0.12, 0.19, 0.03, 0.27)
    band(m, -0.14, 0.07, 0.46, 0.03, 0.27)
    m.plate((-0.36, 0, 0.285), (0.33, 0.33))
    return m


def mid_pram():
    m = Model("pram_mid", PAINTS)
    m.box((0.02, 0, 0.27), (0.62, 0.4, 0.17), COAT, "cloth", 0.04)
    m.tube((-0.18, -0.215, 0.3), (-0.18, 0.215, 0.3), 0.225, COAT, "cloth", 12)
    m.tube((-0.03, -0.226, 0.3), (-0.03, 0.226, 0.3), 0.21, FLIGHT, "strap", 12)
    for y in (-0.23, 0.23):
        m.box((0.385, y, 0.38), (0.24, 0.03, 0.03), STEEL, "metal", 0)
    m.tube((0.47, -0.24, 0.42), (0.47, 0.24, 0.42), 0.032, DARK, "rubber", 6)
    mid_wheels(m, (-0.32,), 0.17, 0.285)
    mid_wheels(m, (0.24,), 0.13, 0.285)
    for x, radius in ((-0.32, 0.12), (0.24, 0.09)):
        for y in (-0.285, 0.285):
            m.tube((x, y - 0.03, radius + 0.045), (x, y + 0.03, radius + 0.045), radius, WHITE, "paint", 10)
    m.plate((0.2, 0, 0.372), (0.27, 0.27))
    return m


def mid_skis():
    m = Model("skis_mid", PAINTS)
    m.slab(outline([(-0.92, 0.1), (-0.86, 0.13), (0.66, 0.13), (0.8, 0.1), (0.86, 0.05)]), 0.02, 0.21, COAT, "cloth", 0.03)
    for x in (-0.6, 0.62):
        band(m, x, 0.06, 0.26, 0.02, 0.21, DARK)
    for x in (-0.3, 0.3):
        band(m, x, 0.1, 0.26, 0.02, 0.21)
    for y, color in ((-0.045, "8f8674"), (0.045, "5c4a40")):
        m.box((0.9, y, 0.135), (0.15, 0.065, 0.03), color, "paint", 0)
    m.plate((0, 0, 0.2155), (0.25, 0.25))
    return m


def mid_pet_crate():
    m = Model("pet_crate_mid", PAINTS)
    m.box((0, 0, 0.11), (0.82, 0.58, 0.18), COAT, "shell", 0.03)
    m.box((-0.09, 0, 0.47), (0.6, 0.56, 0.08), COAT, "shell", 0.02)
    for x in (-0.36, -0.17, 0.02, 0.2):
        for y in (-0.26, 0.26):
            m.box((x, y, 0.32), (0.032, 0.032, 0.26), WHITE, "paint", 0)
    band(m, -0.09, 0.1, 0.58, 0.02, 0.2)
    m.box((-0.09, 0, 0.47), (0.1, 0.57, 0.09), FLIGHT, "strap", 0)
    m.ball((0.06, 0, 0.3), (0.56, 0.36, 0.3), FEATHER, "cloth", 8)
    m.tube((0.29, 0, 0.32), (0.36, 0, 0.68), 0.066, FEATHER, "cloth", 7, 0.05)
    m.ball((0.38, 0, 0.72), (0.18, 0.13, 0.14), FEATHER, "cloth", 8)
    m.tube((0.45, 0, 0.71), (0.56, 0, 0.68), 0.045, BEAK, "paint", 6, 0.016)
    m.plate((-0.12, 0, 0.516), (0.27, 0.27))
    return m


def mid_pouch():
    m = Model("pouch_mid", PAINTS)
    m.slab(pouch_shape(), 0.03, 0.27, POUCH, "cloth", 0.03)
    m.tube((0.245, 0, 0.03), (0.245, 0, 0.275), 0.095, SEAL, "metal", 6)
    band(m, -0.05, 0.09, 0.54, 0.03, 0.27)
    m.plate((-0.05, 0, 0.292), (0.28, 0.28))
    return m


def mid_wet_box():
    m = Model("wet_box_mid", PAINTS)
    m.box((0, 0, 0.11), (0.7, 0.62, 0.2), SOAKED, "cloth", 0)
    m.box((0, 0, 0.29), (0.64, 0.55, 0.22), CARD, "cloth", 0)
    m.box((-0.17, 0.14, 0.41), (0.31, 0.3, 0.02), SOAKED, "cloth", 0)
    band(m, -0.04, 0.1, 0.62, 0.01, 0.4)
    m.plate((-0.04, 0, 0.425), (0.29, 0.29))
    return m


def crate(name, corner, has_planks):
    """What a box machine makes: twelve bags of one flight in the color of that flight, wide as the belt."""
    m = Model(name, PAINTS)
    m.box((0, 0, 0.31), (0.9, 0.76, 0.54), FLIGHT, "cloth", corner)
    for x in (-0.42, 0.42):
        for y in (-0.35, 0.35):
            m.box((x, y, 0.32), (0.09, 0.09, 0.6), CARD, "wood", corner / 2)
    for z in (0.05, 0.58):
        for y in (-0.37, 0.37):
            m.box((0, y, z), (0.92, 0.05, 0.08), CARD, "wood", corner / 2)
        for x in (-0.44, 0.44):
            m.box((x, 0, z), (0.05, 0.76, 0.08), CARD, "wood", corner / 2)
    if has_planks:
        for y in (-0.385, 0.385):
            m.box((0, y, 0.315), (0.76, 0.02, 0.07), CARD, "wood", 0.004)
        for x in (-0.12, 0.12):
            m.box((x * 2.6, 0, 0.592), (0.05, 0.72, 0.014), DARK, "strap", 0.003)
    m.plate((0, 0, 0.603), (0.5, 0.5))
    return m


def mid_models():
    return [
        mid_cabin(), mid_trolley(), mid_duffel(), mid_box(),
        mid_instrument(), mid_pram(), mid_skis(), mid_pet_crate(),
        mid_pouch(), mid_wet_box(), crate("full_box_mid", 0, False),
    ]


def far(name, size, extra=()):
    """The same outline from above in a few faces. The color and the symbol of the flight cover the top."""
    m = Model(f"{name}_far", PAINTS)
    m.box((0, 0, size[2] / 2 + 0.01), size, COAT, "shell", 0.04)
    lid(m, size)
    for center, part, color, mat in extra:
        m.box(center, part, color, mat, 0)
    return m


def lid(m, size, share=0.74):
    m.box((0, 0, size[2] + 0.012), (size[0] * share, size[1] * 0.8, 0.02), FLIGHT, "paint", 0)
    side = min(size[0] * share, size[1] * 0.8)
    m.plate((0, 0, size[2] + 0.024), (side, side))


def far_models():
    pram_wheels = [((x, y, 0.15), (0.28, 0.05, 0.28), DARK, "rubber") for x in (-0.32, 0.24) for y in (-0.28, 0.28)]
    goose = [((0.36, 0, 0.6), (0.14, 0.12, 0.34), FEATHER, "cloth"), ((0.49, 0, 0.7), (0.13, 0.07, 0.06), BEAK, "paint")]
    return [
        far("cabin", (0.46, 0.46, 0.28), [((-0.28, 0, 0.2), (0.07, 0.26, 0.05), DARK, "rubber")]),
        far("trolley", (0.72, 0.56, 0.39)),
        far("duffel", (0.82, 0.46, 0.41), [((x, 0, 0.215), (0.05, 0.47, 0.42), DARK, "strap") for x in (-0.3, 0.3)]),
        far_box(),
        far_instrument(),
        far("pram", (0.66, 0.42, 0.46), pram_wheels),
        far("skis", (1.8, 0.26, 0.19)),
        far("pet_crate", (0.78, 0.57, 0.48), goose),
        far_pouch(),
        far_wet_box(),
        far("full_box", (0.9, 0.76, 0.6)),
    ]


def far_box():
    m = Model("box_far", PAINTS)
    m.box((0, 0, 0.24), (0.68, 0.58, 0.46), CARD, "cloth", 0.012)
    lid(m, (0.68, 0.58, 0.46), 0.5)
    return m


def far_instrument():
    m = Model("instrument_far", PAINTS)
    m.slab(outline(CELLO[::2]), 0.02, 0.27, COAT, "shell")
    m.slab(outline([(x * 0.8, y * 0.72) for x, y in CELLO[::2]]), 0.27, 0.29, FLIGHT, "paint")
    return m


def far_pouch():
    m = Model("pouch_far", PAINTS)
    m.slab(pouch_shape(), 0.02, 0.27, POUCH, "cloth")
    m.box((-0.05, 0, 0.28), (0.3, 0.4, 0.02), FLIGHT, "paint", 0)
    m.box((0.245, 0, 0.16), (0.08, 0.2, 0.26), SEAL, "metal", 0)
    return m


def far_wet_box():
    m = Model("wet_box_far", PAINTS)
    m.box((0, 0, 0.11), (0.7, 0.62, 0.2), SOAKED, "cloth", 0)
    m.box((0, 0, 0.29), (0.64, 0.55, 0.22), CARD, "cloth", 0)
    lid(m, (0.64, 0.55, 0.4), 0.5)
    return m


if __name__ == "__main__":
    export("bags", [cabin(), trolley(), duffel(), box(), instrument(), pram(), skis(), pet_crate(), pouch(), wet_box(), crate("full_box", 0.02, True), *mid_models(), *far_models()])
    write_paints(PAINTS)
