"""Alpine Halt: field stone and larch, copper pipes, snow on everything outside.

Walls are modules of four tiles, five high, with the room at +x, like those in airport.py.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from kit import DARK, GRAPHITE, STEEL, WHITE, YELLOW, Model, export, line  # noqa: E402
from shapes import flat, lathe  # noqa: E402

GLASS = "0d1a26"
LARCH, BEAM, PALE_WOOD = "a8713f", "5e3b22", "c9935a"
STONES = ("8b8d90", "77797d", "9a9a98", "6b6e74", "a3a09a")
SNOW = "f3f7fb"
COPPER, IRON, BRASS = "c06b3e", "23262b", "c69a3f"


def boards(m, y, bottom, top, color=LARCH, count=8):
    """Upright planks behind the beams, no two quite alike."""
    width = 4.0 / count
    for step in range(count):
        shade = (color, PALE_WOOD, color, "986236")[(step * 3 + int(y)) % 4]
        m.box((0.0, -2.0 + (step + 0.5) * width, (bottom + top) / 2), (0.05, width - 0.02, top - bottom), shade, "wood", 0.006)


def wall(kind):
    m = Model(f"wall_{kind}")
    rng = random.Random(kind)
    m.box((-0.1, 0, 2.5), (0.2, 4.0, 5.0), "4d4f54", "cloth", 0)
    # Field stones up to the hip, larch above.
    z = 0.0
    for row in range(4):
        high = (0.46, 0.42, 0.38, 0.4)[row]
        y = -2.0
        while y < 1.99:
            wide = min(rng.uniform(0.42, 0.86), 2.0 - y)
            if 2.0 - y - wide < 0.25:
                wide = 2.0 - y
            deep = rng.uniform(0.1, 0.17)
            m.box((deep / 2 - 0.02, y + wide / 2, z + high / 2), (deep, wide - 0.03, high - 0.03), rng.choice(STONES), "cloth", 0.05, 2)
            y += wide
        z += high
    boards(m, 0, 1.78, 4.9)
    m.box((0.09, 0, 1.74), (0.22, 4.0, 0.2), BEAM, "wood", 0.02)
    m.box((0.09, 0, 4.86), (0.24, 4.0, 0.26), BEAM, "wood", 0.02)
    for y in (-1.88, 1.88):
        m.box((0.09, y, 3.3), (0.2, 0.22, 3.0), BEAM, "wood", 0.02)
    if kind == "brace":
        for side in (-1, 1):
            m.at(0.07, side * 0.93, 3.28, 0, 0, side * 32)
            m.box((0, 0, 0), (0.13, 0.17, 3.2), BEAM, "wood", 0.02)
        m.at()
        m.tube((0.12, 0, 3.3), (0.2, 0, 3.3), 0.16, IRON, "metal", 10)
    elif kind == "window":
        m.box((0.08, 0, 3.25), (0.12, 2.1, 1.5), BEAM, "wood", 0.02)
        m.box((0.13, 0, 3.25), (0.04, 1.84, 1.24), "ffcf87", "lamp", 0)
        for y in (-0.62, 0, 0.62):
            m.box((0.16, y, 3.25), (0.05, 0.06, 1.26), BEAM, "wood", 0)
        m.box((0.16, 0, 3.25), (0.05, 1.86, 0.06), BEAM, "wood", 0)
        for side in (-1, 1):
            m.box((0.12, side * 1.34, 3.25), (0.07, 0.5, 1.5), "3c6b4f", "wood", 0.012)
            m.box((0.165, side * 1.34, 3.35), (0.012, 0.2, 0.2), "e9dcc0", "paint", 0)
        m.box((0.2, 0, 2.42), (0.3, 1.9, 0.2), PALE_WOOD, "wood", 0.02)
        for step in range(7):
            m.ball((0.22, -0.8 + step * 0.27, 2.6), (0.24, 0.26, 0.24), ("d8434f", "e5574d", "f2f2ee")[step % 3], "cloth", 7)
    elif kind == "skis":
        for z in (2.35, 3.9):
            m.box((0.14, 0, z), (0.16, 3.2, 0.12), PALE_WOOD, "wood", 0.015)
        paints = ("e5484d", "2f8fe0", "ffc21f", "2fa36b", "f2f2ee", "f0742b")
        for pair in range(6):
            y = -1.35 + pair * 0.54
            for side in (-0.08, 0.08):
                m.box((0.27, y + side, 3.05), (0.03, 0.12, 2.3), paints[pair], "shell", 0.01)
                m.box((0.255, y + side, 4.24), (0.03, 0.09, 0.2), paints[pair], "shell", 0.01)
                m.box((0.3, y + side, 2.95), (0.06, 0.1, 0.3), DARK, "rubber", 0.01)
    elif kind == "heater":
        # Copper pipes and a big ribbed radiator: the only warm corner.
        for z, radius in ((4.15, 0.13), (3.82, 0.09)):
            m.tube((0.24, -2.0, z), (0.24, 2.0, z), radius, COPPER, "metal", 14)
            for y in (-1.5, 0.0, 1.5):
                m.tube((0.24, y - 0.05, z), (0.24, y + 0.05, z), radius * 1.3, IRON, "metal", 14)
        for step in range(11):
            m.box((0.27, -1.0 + step * 0.2, 2.55), (0.2, 0.13, 1.1), "c9c4b6", "paint", 0.05, 2)
        m.box((0.2, 0, 2.02), (0.1, 2.3, 0.05), IRON, "metal", 0.01)
        m.tube((0.26, 1.2, 2.2), (0.26, 1.2, 3.8), 0.05, COPPER, "metal", 10)
        m.tube((0.3, 1.2, 2.9), (0.42, 1.2, 2.9), 0.13, "e5484d", "paint", 14)
    elif kind == "clock":
        m.slab([(-0.5, 0), (0.5, 0), (0.5, 0.85), (0.66, 0.85), (0, 1.45), (-0.66, 0.85), (-0.5, 0.85)], 0.0, 0.01, BEAM)
        m.at(0.1, 0, 2.6)
        m.box((0.08, 0, 0.45), (0.3, 0.92, 0.95), LARCH, "wood", 0.02)
        for side in (-1, 1):
            m.at(0.2, side * 0.32, 3.72, 0, 0, side * 42)
            m.box((0, 0, 0), (0.44, 0.9, 0.07), BEAM, "wood", 0.012)
        m.at(0.1, 0, 2.6)
        m.tube((0.22, 0, 0.5), (0.26, 0, 0.5), 0.3, WHITE, "paint", 24)
        m.box((0.27, 0, 0.6), (0.012, 0.03, 0.2), DARK, "paint", 0)
        m.box((0.27, 0.08, 0.5), (0.012, 0.17, 0.03), DARK, "paint", 0)
        m.box((0.24, 0, 0.93), (0.03, 0.2, 0.17), "3c6b4f", "wood", 0)
        for y, low in ((-0.2, -0.6), (0.2, -0.4)):
            m.tube((0.15, y, 0), (0.15, y, low), 0.012, IRON, "metal", 6)
            m.tube((0.15, y, low), (0.15, y, low - 0.22), 0.05, BRASS, "metal", 8, 0.03)
        m.at()
    return m


def pillar():
    m = Model("pillar")
    m.box((0, 0, 0.3), (0.84, 0.84, 0.6), STONES[1], "cloth", 0.08, 2)
    m.box((0, 0, 1.85), (0.46, 0.46, 2.6), BEAM, "wood", 0.03)
    for turn in range(4):
        m.at(0, 0, 0, turn * 90)
        m.box((0.24, 0, 0.95), (0.03, 0.5, 0.12), IRON, "metal", 0.008)
        m.at(math.cos(math.radians(turn * 90)) * 0.42, math.sin(math.radians(turn * 90)) * 0.42, 2.72, turn * 90, 42)
        m.box((0, 0, 0), (0.14, 0.16, 0.95), LARCH, "wood", 0.015)
    m.at()
    m.box((0, 0, 3.12), (0.44, 0.44, 0.012), PALE_WOOD, "wood", 0)
    return m


def lamp():
    """An iron lantern with four warm panes."""
    m = Model("lamp")
    m.tube((0, 0, 0.3), (0, 0, 1.6), 0.014, IRON, "metal", 6)
    m.tube((0, 0, 0.12), (0, 0, 0.32), 0.34, IRON, "metal", 4, 0.05)
    m.tube((0, 0, -0.3), (0, 0, 0.12), 0.2, "ffcf87", "lamp", 4, 0.25)
    m.tube((0, 0, -0.34), (0, 0, -0.29), 0.24, IRON, "metal", 4)
    for turn in range(4):
        angle = math.radians(turn * 90)
        x, y = math.cos(angle), math.sin(angle)
        m.tube((x * 0.21, y * 0.21, -0.3), (x * 0.26, y * 0.26, 0.12), 0.018, IRON, "metal", 6)
    return m


def ski_rack():
    m = Model("ski_rack")
    for y in (-0.8, 0.8):
        m.box((0, y, 0.06), (0.7, 0.09, 0.1), BEAM, "wood", 0.015)
        m.box((0, y, 0.6), (0.09, 0.09, 1.1), BEAM, "wood", 0.015)
    for z in (0.5, 1.1):
        m.box((0, 0, z), (0.12, 1.7, 0.09), PALE_WOOD, "wood", 0.012)
    paints = ("2f8fe0", "e5484d", "ffc21f", "f2f2ee", "2fa36b")
    for index in range(5):
        for side in (-0.06, 0.06):
            m.at(0.17, -0.62 + index * 0.31 + side, 0.88, 0, -9)
            m.box((0, 0, 0), (0.03, 0.095, 1.7), paints[index], "shell", 0.01)
        m.at()
    return m


def sled():
    m = Model("sled")
    for y in (-0.2, 0.2):
        m.box((0, y, 0.05), (1.1, 0.04, 0.05), IRON, "metal", 0.01)
        m.at(0.62, y, 0.14, 0, -45)
        m.box((0, 0, 0), (0.25, 0.04, 0.05), IRON, "metal", 0.01)
        m.at()
        for x in (-0.35, 0.3):
            m.box((x, y, 0.16), (0.05, 0.04, 0.2), PALE_WOOD, "wood", 0)
    for step in range(4):
        m.box((0, -0.21 + step * 0.14, 0.28), (1.05, 0.11, 0.03), LARCH, "wood", 0.006)
    m.box((-0.1, 0, 0.42), (0.62, 0.42, 0.25), "b5433f", "cloth", 0.08, 2)
    m.box((-0.1, 0, 0.42), (0.06, 0.44, 0.27), DARK, "strap", 0.02)
    return m


def logs():
    m = Model("logs")
    for row, count in enumerate((4, 3, 2)):
        for index in range(count):
            y = (index - (count - 1) / 2) * 0.27
            m.tube((-0.55, y, 0.14 + row * 0.23), (0.55, y, 0.14 + row * 0.23), 0.13, "7a5231", "wood", 9)
            for x in (-0.556, 0.556):
                m.tube((x - 0.004, y, 0.14 + row * 0.23), (x + 0.004, y, 0.14 + row * 0.23), 0.11, "dcb27c", "paint", 9)
    return m


def barrel():
    m = Model("barrel")
    m.tube((0, 0, 0), (0, 0, 0.42), 0.26, LARCH, "wood", 14, 0.33)
    m.tube((0, 0, 0.42), (0, 0, 0.84), 0.33, LARCH, "wood", 14, 0.26)
    for z, radius in ((0.08, 0.282), (0.36, 0.33), (0.5, 0.33), (0.76, 0.282)):
        m.tube((0, 0, z), (0, 0, z + 0.05), radius, IRON, "metal", 14)
    m.tube((0, 0, 0.84), (0, 0, 0.845), 0.23, PALE_WOOD, "wood", 14)
    return m


def snow_heap():
    m = Model("snow_heap")
    for x, y, size in ((0, 0, 1.6), (0.7, 0.3, 1.0), (-0.65, 0.2, 1.1), (0.1, -0.5, 0.9)):
        m.ball((x, y, 0), (size, size * 0.8, size * 0.62), SNOW, "cloth", 10)
    m.box((0.35, -0.1, 0.62), (0.05, 0.05, 0.9), PALE_WOOD, "wood", 0)
    m.box((0.35, -0.1, 0.24), (0.06, 0.34, 0.3), "e5484d", "paint", 0.02)
    return m


def snow_fir():
    m = Model("tree_snow")
    m.tube((0, 0, 0), (0, 0, 0.6), 0.1, "5b3f2b", "cloth", 8, 0.07)
    for z, radius, high in ((0.4, 0.8, 0.95), (0.95, 0.63, 0.85), (1.5, 0.44, 0.9)):
        m.tube((0, 0, z), (0, 0, z + high), radius, "2f5f4d", "cloth", 9, 0.03)
        m.tube((0, 0, z + high * 0.38), (0, 0, z + high + 0.02), radius * 0.68, SNOW, "cloth", 9, 0.02)
    return m


def mountains():
    """A ridge for the horizon, 60 tiles long, snow above the tree line."""
    m = Model("mountains")
    rng = random.Random(4)
    for index in range(9):
        x = -27 + index * 5.6 + rng.uniform(-1.4, 1.4)
        y = rng.uniform(-2.5, 2.5)
        high = rng.uniform(7.5, 13.5)
        wide = high * rng.uniform(0.62, 0.8)
        turn = rng.uniform(0, 60)
        m.at(x, y, 0, turn)
        m.tube((0, 0, -1), (0, 0, high), wide, rng.choice(("8794a5", "7c8a9c", "939dab")), "cloth", 6, 0.05)
        # The cap lies a little outside, its rim ragged by the turn against the rock.
        m.at(x, y, 0, turn + 14)
        m.tube((0, 0, high * 0.28), (0, 0, high + 0.2), wide * 0.77, SNOW, "cloth", 7, 0.04)
    m.at()
    return m


def chalet():
    m = Model("chalet")
    m.box((0, 0, 0.7), (4.4, 5.4, 1.4), STONES[0], "cloth", 0.04)
    m.box((0, 0, 2.1), (4.6, 5.6, 1.5), LARCH, "wood", 0.03)
    m.sweep([(-3.3, 2.7), (0, 4.5), (3.3, 2.7), (3.3, 2.95), (0, 4.78), (-3.3, 2.95)], line((-2.9, 0, 0), (2.9, 0, 0)), BEAM, "wood")
    m.sweep([(-3.34, 2.95), (0, 4.78), (3.34, 2.95), (3.34, 3.2), (0, 5.05), (-3.34, 3.2)], line((-2.8, 0, 0), (2.8, 0, 0)), SNOW, "cloth")
    m.sweep([(-2.8, 2.8), (0, 4.4), (2.8, 2.8)], line((-2.2, 0, 0), (2.25, 0, 0)), PALE_WOOD, "wood")
    m.box((2.4, 0, 1.6), (0.5, 5.7, 0.12), BEAM, "wood", 0.02)
    for step in range(12):
        m.box((2.62, -2.7 + step * 0.49, 1.86), (0.05, 0.09, 0.5), PALE_WOOD, "wood", 0)
    m.box((2.62, 0, 2.12), (0.08, 5.6, 0.08), BEAM, "wood", 0.01)
    for y in (-1.8, -0.6, 0.6, 1.8):
        m.box((2.32, y, 2.3), (0.05, 0.6, 0.66), GLASS, "window", 0.02)
        for side in (-0.42, 0.42):
            m.box((2.34, y + side, 2.3), (0.05, 0.18, 0.7), "3c6b4f", "wood", 0)
        m.box((2.24, y, 0.8), (0.05, 0.7, 0.7), GLASS, "window", 0.02)
    m.box((-1, 1.3, 4.6), (0.6, 0.6, 1.3), STONES[2], "cloth", 0.03)
    m.box((-1, 1.3, 5.3), (0.72, 0.72, 0.14), SNOW, "cloth", 0.04)
    return m


def cable_car():
    """A pylon with its rope over the apron and one red cabin."""
    m = Model("cable_car")
    for x, y in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
        m.tube((x, y, 0), (x * 0.35, y * 0.35, 8.4), 0.07, STEEL, "metal", 6)
    for z in (1.6, 3.4, 5.2, 7.0):
        size = 1.0 - z * 0.078
        m.box((0, 0, z), (size + 0.1, 0.06, 0.06), STEEL, "metal", 0)
        m.box((0, 0, z), (0.06, size + 0.1, 0.06), STEEL, "metal", 0)
    m.box((0, 0, 8.45), (0.4, 2.6, 0.18), GRAPHITE, "paint", 0.03)
    for y in (-1.15, 1.15):
        m.tube((-24, y, 7.2), (0, y, 8.6), 0.025, DARK, "rubber", 5)
        m.tube((0, y, 8.6), (26, y, 11.5), 0.025, DARK, "rubber", 5)
    m.at(-7.5, 1.15, 0)
    m.tube((0, 0, 6.9), (0, 0, 8.15), 0.04, GRAPHITE, "paint", 6)
    m.box((0, 0, 6.2), (1.7, 1.1, 1.4), "d8343c", "shell", 0.16, 3)
    m.box((0, 0, 6.42), (1.72, 1.12, 0.52), GLASS, "window", 0.05)
    m.box((0, 0, 5.62), (1.5, 0.98, 0.1), WHITE, "paint", 0.03)
    m.at()
    return m


def snow_plough():
    m = Model("snow_plough")
    m.box((-0.2, 0, 0.42), (1.7, 0.72, 0.34), "f0742b", "paint", 0.04)
    m.box((0.2, 0, 0.92), (0.72, 0.68, 0.7), "f0742b", "paint", 0.06, 2)
    m.box((0.24, 0, 1.0), (0.7, 0.7, 0.34), GLASS, "window", 0.03)
    m.box((-0.65, 0, 0.82), (0.8, 0.7, 0.44), SNOW, "cloth", 0.08, 2)
    m.tube((0.2, 0, 1.27), (0.2, 0, 1.38), 0.07, "ffb020", "lamp", 10)
    m.at(0.95, 0, 0.32, 18)
    m.box((0, 0, 0), (0.1, 1.3, 0.56), YELLOW, "hazard", 0.03)
    m.at()
    for x in (-0.75, 0.35):
        for y in (-0.36, 0.36):
            m.tube((x, y - 0.07, 0.24), (x, y + 0.07, 0.24), 0.24, DARK, "rubber", 14, bevel=0.03)
    return m


def timber_front():
    """Two tiles of terminal front: glass between glued beams, a little roof with snow."""
    m = Model("timber_front")
    m.box((0, 0, 1.35), (0.03, 1.94, 2.3), "a9c8d6", "glass", 0)
    for y in (-1.0, 1.0):
        m.box((0, y, 1.5), (0.2, 0.16, 3.0), LARCH, "wood", 0.02)
        m.at(0.32, y, 2.55, 0, 45)
        m.box((0, 0, 0), (0.12, 0.12, 0.9), LARCH, "wood", 0.012)
        m.at()
    m.box((0, 0, 0.12), (0.18, 2.0, 0.24), STONES[1], "cloth", 0.02)
    m.box((0, 0, 1.75), (0.12, 2.0, 0.1), LARCH, "wood", 0.01)
    m.box((0.2, 0, 3.0), (1.3, 2.0, 0.12), BEAM, "wood", 0.01)
    m.box((0.2, 0, 3.14), (1.26, 2.0, 0.18), SNOW, "cloth", 0.05, 2)
    return m


def wood_bench():
    m = Model("wood_bench")
    for step in range(3):
        m.box((-0.1 + step * 0.13, 0, 0.27), (0.11, 1.7, 0.05), PALE_WOOD, "wood", 0.01)
    for step in range(2):
        m.box((-0.2, 0, 0.42 + step * 0.14), (0.04, 1.7, 0.11), PALE_WOOD, "wood", 0.01)
    for y in (-0.68, 0.68):
        m.box((0, y, 0.13), (0.4, 0.08, 0.26), BEAM, "wood", 0.015)
    return m


def rug():
    """Knitted by somebody's grandmother, wide as a room."""
    m = Model("rug")
    m.box((0, 0, 0.015), (4.4, 3.2, 0.03), "764645", "cloth", 0)
    knit = "d3cab6"
    for side in (-1, 1):
        flat(m, 0, side * 1.42, 0.036, 4.2, 0.09, knit)
        for step in range(28):
            flat(m, -2.02 + step * 0.15, side * (1.2 + 0.075 * (step % 2)), 0.036, 0.15, 0.075, knit)
            flat(m, -2.02 + step * 0.15, side * (1.05 - 0.075 * (step % 2)), 0.036, 0.15, 0.06, "53665a")
        for step in range(18):
            m.box((side * 2.26, -1.5 + step * 0.177, 0.01), (0.16, 0.06, 0.016), knit, "cloth", 0)
    star_rows = ("...#.....#...", "...##...##...", "...###.###...", "####.#.#.####", ".####.#.####.", "..###.#.###..", "......#......", "..###.#.###..", ".####.#.####.", "####.#.#.####", "...###.###...", "...##...##...", "...#.....#...")
    for middle in (-1.25, 1.25):
        for row, stitches in enumerate(star_rows):
            for column, stitch in enumerate(stitches):
                if stitch == "#":
                    flat(m, middle + (column - 6) * 0.12, (row - 6) * 0.12, 0.036, 0.12, 0.12, knit)
    for step in range(5):
        flat(m, 0, -0.48 + step * 0.24, 0.036, 0.12, 0.12, knit)
    return m


def tiled_stove():
    """The warm heart of the hall, with a bench around it."""
    m = Model("tiled_stove")
    m.box((0, 0, 0.12), (2.2, 1.7, 0.24), STONES[1], "cloth", 0.04)
    m.box((0, 0, 0.5), (2.3, 1.8, 0.08), PALE_WOOD, "wood", 0.02)
    for x in (-1.0, 1.0):
        m.box((x, -0.7, 0.35), (0.12, 0.12, 0.24), LARCH, "wood", 0.01)
    m.box((0, 0.1, 1.15), (1.3, 1.1, 1.25), "2f6b57", "shell", 0.03)
    for row in range(4):
        for step in range(5):
            m.box((-0.52 + step * 0.26, -0.46, 0.72 + row * 0.27), (0.235, 0.03, 0.245), "3a8069" if (row + step) % 3 else "46957b", "shell", 0)
        for step in range(4):
            for side in (-1, 1):
                m.box((side * 0.66, -0.29 + step * 0.26, 0.72 + row * 0.27), (0.03, 0.235, 0.245), "3a8069" if (row + step) % 3 else "46957b", "shell", 0)
    m.box((0, 0.1, 1.83), (1.5, 1.3, 0.12), "e9dcc0", "shell", 0.04)
    m.box((0, 0.15, 2.15), (1.0, 0.85, 0.54), "3a8069", "shell", 0.03)
    m.box((0, 0.15, 2.46), (1.16, 1.0, 0.1), "e9dcc0", "shell", 0.03)
    m.tube((0, 0.15, 2.5), (0, 0.15, 3.1), 0.14, IRON, "metal", 12)
    m.box((0, -0.49, 0.9), (0.5, 0.06, 0.42), IRON, "metal", 0.02)
    m.box((0, -0.525, 0.9), (0.38, 0.02, 0.3), "ff9340", "lamp", 0)
    for step in range(3):
        m.box((-0.1 + step * 0.1, -0.54, 0.9), (0.02, 0.02, 0.3), IRON, "metal", 0)
    for x, color in ((-0.8, "b5433f"), (0.85, "e0b04a")):
        m.box((x, -0.55, 0.6), (0.42, 0.4, 0.14), color, "cloth", 0.05, 2)
    for step in range(3):
        m.tube((0.9, 0.2 + step * 0.2, 0.62), (1.05, 0.2 + step * 0.2, 0.62), 0.09, "e9dcc0", "wood", 9)
    return m


def gondola():
    """The first cabin of the old cable car. Four seats, no wind, a kettle."""
    m = Model("gondola")
    m.box((0, 0, 0.1), (2.5, 1.8, 0.14), BEAM, "wood", 0.02)
    m.box((0, 0, 0.55), (2.3, 1.6, 0.76), "c8433a", "paint", 0.1, 3)
    m.box((0, 0, 0.62), (2.33, 1.63, 0.12), "f3ead6", "paint", 0.05)
    m.box((0, 0.0, 1.3), (2.16, 1.46, 0.8), "ffd79a", "lamp", 0.02)
    for x in (-1.09, -0.36, 0.36, 1.09):
        for y in (-0.75, 0.75):
            m.box((x, y, 1.3), (0.11, 0.08, 0.84), "c8433a", "paint", 0.015)
    for x in (-1.1, 1.1):
        m.box((x, 0, 1.3), (0.07, 0.09, 0.84), "c8433a", "paint", 0.015)
    m.box((0, 0, 1.76), (2.42, 1.72, 0.14), "f3ead6", "paint", 0.06, 2)
    m.box((0, 0, 1.86), (2.0, 1.3, 0.1), "c8433a", "paint", 0.05, 2)
    m.box((0, 0, 2.2), (0.16, 0.14, 0.7), IRON, "metal", 0.02)
    m.box((0, 0, 2.55), (1.1, 0.12, 0.14), IRON, "metal", 0.02)
    for x in (-0.42, 0.42):
        m.tube((x, -0.1, 2.68), (x, 0.1, 2.68), 0.17, YELLOW, "metal", 16)
    m.box((0.0, -0.83, 0.55), (0.62, 0.04, 0.7), "a8342d", "paint", 0.02)
    m.box((0.22, -0.86, 0.6), (0.05, 0.04, 0.16), BRASS, "metal", 0.01)
    m.tube((-0.72, -0.82, 0.55), (-0.72, -0.86, 0.55), 0.17, "f3ead6", "paint", 16)
    m.box((0, -1.05, 0.08), (0.8, 0.4, 0.12), PALE_WOOD, "wood", 0.02)
    return m


def fondue_table():
    m = Model("fondue_table")
    m.box((0, 0, 0.72), (1.9, 0.95, 0.08), PALE_WOOD, "wood", 0.02)
    m.box((0, 0, 0.765), (0.5, 0.96, 0.012), "b5433f", "cloth", 0)
    for x in (-0.7, 0.7):
        for side in (-1, 1):
            m.at(x, side * 0.02, 0.36, 0, 0, side * 32)
            m.box((0, 0, 0), (0.09, 0.09, 0.86), LARCH, "wood", 0.01)
        m.at()
    for y in (-0.78, 0.78):
        m.box((0, y, 0.44), (1.8, 0.32, 0.07), LARCH, "wood", 0.015)
        for x in (-0.65, 0.65):
            m.box((x, y, 0.2), (0.08, 0.26, 0.42), BEAM, "wood", 0.01)
        for x in (-0.5, 0.45):
            m.box((x, y, 0.49), (0.5, 0.3, 0.05), "e9dcc0" if x < 0 else "3c6b4f", "cloth", 0.02)
    lathe(m, [(0.1, 0.77), (0.19, 0.86), (0.2, 0.98), (0.17, 0.98), (0, 0.95)], "c8433a", "shell", 14)
    m.tube((0, 0, 0.94), (0, 0, 0.96), 0.165, "f5cf6a", "shell", 14)
    m.tube((0.18, 0, 0.93), (0.42, 0, 0.97), 0.025, BEAM, "wood", 7)
    for x, y in ((-0.6, 0.25), (-0.55, -0.25), (0.6, 0.22), (0.62, -0.25)):
        m.tube((x, y, 0.76), (x, y, 0.775), 0.13, WHITE, "shell", 12)
        m.tube((x + 0.2, y, 0.76), (x + 0.2, y, 0.88), 0.045, "3c6b4f", "shell", 8)
    return m


def snowmobile():
    m = Model("snowmobile")
    m.box((-0.25, 0, 0.2), (1.5, 0.42, 0.3), DARK, "rubber", 0.1, 2)
    m.box((-0.3, 0, 0.5), (1.3, 0.4, 0.2), "f0742b", "paint", 0.07, 2)
    m.box((-0.45, 0, 0.64), (0.95, 0.36, 0.14), DARK, "strap", 0.05, 2)
    m.slab([(0.3, -0.36), (0.95, -0.24), (1.15, 0), (0.95, 0.24), (0.3, 0.36)], 0.34, 0.66, "f0742b", "paint", 0.05, 2)
    m.box((0.5, 0, 0.7), (0.5, 0.46, 0.12), "f0742b", "paint", 0.05, 2)
    m.at(0.56, 0, 0.9, 0, -28)
    m.box((0, 0, 0), (0.03, 0.5, 0.34), "9fd0de", "glass", 0.01)
    m.at()
    m.tube((0.3, -0.36, 0.95), (0.3, 0.36, 0.95), 0.025, DARK, "rubber", 7)
    m.tube((0.45, 0, 0.6), (0.3, 0, 0.95), 0.03, STEEL, "metal", 7)
    for y in (-0.42, 0.42):
        m.box((0.75, y, 0.05), (1.2, 0.16, 0.05), YELLOW, "paint", 0.015)
        m.box((1.38, y, 0.12), (0.2, 0.16, 0.05), YELLOW, "paint", 0.015)
        m.tube((0.75, y, 0.08), (0.7, y * 0.5, 0.42), 0.035, STEEL, "metal", 7)
    for y in (-0.12, 0.12):
        m.box((1.08, y, 0.54), (0.06, 0.12, 0.09), "fff2cc", "lamp", 0.01)
    return m


def models():
    for kind in ("plain", "brace", "window", "skis", "heater", "clock"):
        yield wall(kind)
    for build in (pillar, lamp, ski_rack, sled, logs, barrel, snow_heap, snow_fir, mountains, chalet, cable_car, snow_plough, timber_front, wood_bench, rug, tiled_stove, gondola, fondue_table, snowmobile):
        yield build()


if __name__ == "__main__":
    export("alpine", list(models()))
