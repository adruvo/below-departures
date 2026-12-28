"""Dune Gate Hub: rammed earth and sandstone, deep niches, screens of stars with light behind them,
brass lanterns, a court with palms, and sand to the end of the world.

Walls are modules of four tiles, five high, with the room at +x, like those in airport.py. The
strong turquoise and cobalt stay high up or small: down in the pit the bags are the color.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from kit import DARK, STEEL, Model, export, line  # noqa: E402
from machines import person  # noqa: E402
from craft import arch, around, cloth, cushion, flat, front, lathe, lattice, prism, star, wall_around  # noqa: E402

EARTH = ("b99c76", "ac8e69", "c3a780", "a58561", "b69670")
SAND, PALE, SHADE = "c9ae86", "dcc7a2", "8a6d4d"
BRASS, OLD_BRASS = "c79a45", "8f6d35"
TURQUOISE, COBALT, IVORY = "2f9c98", "2f5597", "ece0c6"
CLARET, INDIGO, OCHRE = "6d4a43", "4a505c", "a3895d"
WALNUT, DARK_WALNUT = "6d472c", "46301f"
GLOW, WARM = "ffd493", "ffb866"
FROND, FROND_DARK, TRUNK = "5f8a4c", "47703d", "8d6c49"
CANVAS = "efe4cd"
CAMEL, CAMEL_DARK = "bb935f", "8c6a42"


def band(m, x, z, tall, step=0.25, y0=-2.0, y1=2.0):
    """A row of small star tiles. Cheap: a ground and a lozenge on each tile."""
    m.box((x, (y0 + y1) / 2, z), (0.03, y1 - y0, tall), IVORY, "shell", 0)
    count = round((y1 - y0) / step)
    for index in range(count):
        y = y0 + (index + 0.5) * step
        color = (TURQUOISE, COBALT)[index % 2]
        a, b = step * 0.46, tall * 0.42
        m.face([(x + 0.018, y - a, z), (x + 0.018, y, z - b), (x + 0.018, y + a, z), (x + 0.018, y, z + b)], color, "shell")


def base(kind, solid=True):
    """What all walls share: earth in layers, a plinth, tiles and a cornice up high."""
    m = Model(f"wall_{kind}")
    rng = random.Random(kind)
    m.box((-0.1, 0, 2.5), (0.2, 4.0, 5.0), SHADE, "cloth", 0)
    if solid:
        z = 0.3
        while z < 3.78:
            tall = min(rng.uniform(0.22, 0.5), 3.84 - z)
            deep = rng.choice((0.12, 0.14, 0.16))
            m.box((deep / 2, 0, z + tall / 2), (deep, 4.0, tall), rng.choice(EARTH), "cloth", 0)
            z += tall
    m.box((0.11, 0, 0.15), (0.22, 4.0, 0.3), PALE, "cloth", 0.03)
    band(m, 0.18, 4.05, 0.36)
    for z in (3.84, 4.26):
        m.box((0.13, 0, z), (0.26, 4.0, 0.07), PALE, "cloth", 0.01)
    # Beams of palm wood carry the roof, light hides between them.
    m.box((0.1, 0, 4.62), (0.2, 4.0, 0.66), EARTH[2], "cloth", 0)
    for step in range(5):
        y = -1.6 + step * 0.8
        m.tube((0, y, 4.58), (0.62, y, 4.58), 0.085, WALNUT, "wood", 8)
    m.box((0.24, 0, 4.38), (0.06, 3.9, 0.05), GLOW, "lamp", 0)
    m.box((0.2, 0, 4.9), (0.4, 4.0, 0.2), PALE, "cloth", 0.03)
    return m


def opened(m, half, spring, rise, y=0.0, width=4.0, back=SHADE, bottom=0.3):
    """The front layer of a wall with a pointed niche in it and a rim of pale stone."""
    outline = arch(half, spring, rise, 7, bottom)
    wall_around(m, outline, width / 2, 3.84, 0.0, 0.2, EARTH[2], "cloth", bottom, y)
    around(m, outline, 0.13, 0.18, 0.25, PALE, "cloth", y)
    m.face([(0.012, y - half, bottom), (0.012, y + half, bottom), (0.012, y + half, spring + rise), (0.012, y - half, spring + rise)], back, "cloth")
    return outline


def lantern_at(m, x, y, z, size=1.0):
    """Pierced brass with a flame inside."""
    s = size
    lathe(m, [(0, 0.0), (0.05 * s, 0.03 * s), (0.13 * s, 0.1 * s), (0.13 * s, 0.13 * s)], BRASS, "metal", 8, (x, y, z))
    m.tube((x, y, z + 0.12 * s), (x, y, z + 0.38 * s), 0.105 * s, GLOW, "lamp", 8)
    for step in range(8):
        a = math.tau * (step + 0.5) / 8
        px, py = x + math.cos(a) * 0.12 * s, y + math.sin(a) * 0.12 * s
        m.tube((px, py, z + 0.12 * s), (px, py, z + 0.38 * s), 0.014 * s, BRASS, "metal", 4)
    lathe(m, [(0.16 * s, 0.37 * s), (0.13 * s, 0.42 * s), (0.09 * s, 0.53 * s), (0.03 * s, 0.6 * s), (0.02 * s, 0.7 * s), (0, 0.7 * s)], BRASS, "metal", 8, (x, y, z))


def wall_plain():
    m = base("plain")
    for y in (-1.0, 1.0):
        front(m, 0.17, y, 3.3, 0.7, 0.7, PALE, "cloth")
        m.face([(0.18, y + a, 3.3 + b) for a, b in star(0.3)], OLD_BRASS, "metal")
    for y in (-1.96, 1.96):
        m.box((0.11, y, 2.05), (0.24, 0.12, 3.5), PALE, "cloth", 0.02)
    return m


def wall_niche():
    """One deep niche with a tall jar in its own light."""
    m = base("niche", False)
    opened(m, 0.85, 1.75, 1.35, back="7a5d40")
    for y in (-1.5, 1.5):
        inner = arch(0.24, 2.2, 0.42, 5, 1.2)
        prism(m, inner, 0.2, 0.215, SHADE, "cloth", y)
        lantern_at(m, 0.26, y, 1.45, 0.9)
    m.box((0.1, 0, 2.7), (0.05, 0.5, 0.05), WARM, "lamp", 0)
    lathe(m, [(0.1, 0.3), (0.2, 0.5), (0.27, 0.9), (0.2, 1.25), (0.1, 1.42), (0.14, 1.56), (0.1, 1.56)], IVORY, "shell", 12, (0.12, 0, 0.1), 1.0)
    lathe(m, [(0.262, 0.82), (0.274, 0.9), (0.262, 1.0)], COBALT, "shell", 12, (0.12, 0, 0.1))
    return m


def wall_screen():
    """A lattice of stars, and evening sun or lamps behind it."""
    m = base("screen", False)
    half, spring, rise, low = 1.45, 2.0, 1.45, 0.75
    outline = opened(m, half, spring, rise, bottom=0.3)
    front(m, 0.03, 0, 2.05, 2.5, 2.6, GLOW, "lamp")

    def is_inside(y, z):
        if z < spring:
            return True
        radius = (half * half + rise * rise) / (2 * half)
        return math.hypot(abs(y) - (half - radius), z - spring) < radius + 0.1

    lattice(m, 0.15, (-half, low), (half, low + 2.7), 0.41, WALNUT, "wood", 0.4, is_inside)
    m.box((0.16, 0, 0.52), (0.12, half * 2, 0.46), PALE, "cloth", 0.02)
    del outline
    return m


def wall_family():
    """A wide window beside a carousel. Behind it people wait for those who come home."""
    m = base("family", False)
    half, spring, rise, low = 1.5, 2.0, 0.75, 0.62
    outline = arch(half, spring, rise, 7, low)
    wall_around(m, outline, 2.0, 3.84, 0.0, 0.2, EARTH[2], "cloth", 0.3, 0.0)
    m.box((0.1, 0, (0.3 + low) / 2), (0.2, half * 2, low - 0.3), EARTH[1], "cloth", 0)
    around(m, outline, 0.13, 0.18, 0.25, PALE, "cloth", 0.0)
    m.box((0.2, 0, low), (0.2, half * 2 + 0.2, 0.09), PALE, "cloth", 0.02)
    # The room: a warm wall, a floor, and tiles at the height of the eyes.
    front(m, 0.006, 0, 1.75, half * 2, 2.1, "f2dcae", "cloth")
    for step in range(12):
        y = -1.43 + step * 0.26
        m.face([(0.012, y - 0.11, 1.2), (0.012, y, 1.09), (0.012, y + 0.11, 1.2), (0.012, y, 1.31)], (TURQUOISE, COBALT)[step % 2], "shell")
    # The back of the carousel: a rim, and the bags that have come by already.
    m.box((0.05, 0, low + 0.1), (0.16, half * 2, 0.1), DARK, "rubber", 0.02)
    m.box((0.12, 0, low + 0.09), (0.03, half * 2, 0.13), STEEL, "metal", 0.006)
    for y, wide, tall, color in ((-1.15, 0.36, 0.26, "2f7d78"), (-0.3, 0.3, 0.34, "b5562a"), (0.78, 0.42, 0.24, "6b4a7a")):
        m.box((0.05, y, low + 0.15 + tall / 2), (0.12, wide, tall), color, "shell", 0.03)
        m.box((0.05, y, low + 0.17 + tall), (0.03, wide * 0.36, 0.03), DARK, "rubber", 0.008)
    # Grandmother, a father, and one who has grown since.
    for y, size, coat, skin, hair, arms in ((-0.72, 1.0, "8f4a2c", "a86b42", "cfcac0", 0), (0.2, 1.14, "2f6f8a", "a86b42", "2a1f1c", 1), (1.12, 0.74, "e0a030", "c98a58", "3a2a22", 2)):
        foot = low + 0.2
        front(m, 0.026, y, foot + 0.34 * size, 0.46 * size, 0.62 * size, coat, "cloth")
        m.ball((0.03, y, foot + 0.62 * size), (0.06, 0.46 * size, 0.16 * size), coat, "cloth", 12)
        m.ball((0.04, y, foot + 0.9 * size), (0.08, 0.34 * size, 0.36 * size), skin, "cloth", 14)
        m.ball((0.025, y, foot + 0.98 * size), (0.08, 0.37 * size, 0.28 * size), hair, "cloth", 12)
        for side in (-1, 1):
            m.ball((0.082, y + side * 0.07 * size, foot + 0.9 * size), (0.012, 0.035 * size, 0.05 * size), "2a2c33", "shell", 7)
        if arms == 1:
            # A sign with a heart: nobody has to be able to read it.
            m.box((0.09, y, foot + 0.4), (0.02, 0.6, 0.36), IVORY, "cloth", 0.01)
            for side in (-1, 1):
                m.ball((0.103, y + side * 0.052, foot + 0.44), (0.012, 0.13, 0.12), "c8402f", "cloth", 12)
                m.ball((0.09, y + side * 0.3, foot + 0.4), (0.06, 0.1, 0.1), skin, "cloth", 9)
            m.face([(0.106, y - 0.112, foot + 0.425), (0.106, y, foot + 0.27), (0.106, y + 0.112, foot + 0.425)], "c8402f", "cloth")
        if arms == 2:
            m.tube((0.03, y + 0.2, foot + 0.6), (0.05, y + 0.27, foot + 0.98), 0.035, coat, "cloth", 7)
            m.ball((0.05, y + 0.27, foot + 1.0), (0.05, 0.09, 0.09), skin, "cloth", 9)
            m.tube((0.05, y + 0.27, foot + 1.0), (0.05, y + 0.2, foot + 1.32), 0.006, IVORY, "cloth", 4)
            m.ball((0.06, y + 0.2, foot + 1.46), (0.1, 0.25, 0.3), "2f9e5b", "shell", 14)
    lantern_at(m, 0.28, -1.78, 2.55, 0.8)
    lantern_at(m, 0.28, 1.78, 2.55, 0.8)
    del outline
    return m


def welcome():
    """The same family beside the carousel in the east, where there is no wall between. They look to -x."""
    m = Model("welcome")
    m.box((0, 0, 0.012), (1.1, 2.3, 0.024), "9b2c3f", "cloth", 0.01)
    m.box((0, 0, 0.016), (0.94, 2.14, 0.024), "c9822b", "cloth", 0.01)
    skins = ("a86b42", "a86b42", "c98a58")
    person(m, 0.0, -0.72, 172, "8f4a2c", "5a3324", skins[0], "cfcac0", style="bun")
    person(m, 0.12, 0.0, 180, "2f6f8a", "2c3340", skins[1], "2a1f1c")
    person(m, -0.06, 0.74, 188, "e0a030", "3e6f8e", skins[2], "3a2a22", style="short")
    m.box((-0.12, 0.0, 0.42), (0.02, 0.5, 0.3), IVORY, "cloth", 0.01)
    for side in (-1, 1):
        m.ball((-0.132, side * 0.044, 0.452), (0.014, 0.11, 0.1), "c8402f", "cloth", 12)
    m.face([(-0.136, 0.095, 0.44), (-0.136, 0.0, 0.31), (-0.136, -0.095, 0.44)], "c8402f", "cloth")
    m.tube((-0.12, 0.9, 0.34), (-0.1, 0.96, 1.05), 0.006, IVORY, "cloth", 4)
    m.ball((-0.1, 0.96, 1.2), (0.25, 0.25, 0.3), "2f9e5b", "shell", 14)
    return m


def wall_twin():
    """Two arches on a slim column, rugs of light in them."""
    m = base("twin", False)
    for y in (-0.98, 0.98):
        opened(m, 0.68, 1.9, 1.05, y, 1.96, "94744f")
        lantern_at(m, 0.16, y, 1.75, 1.15)
        m.tube((0.16, y, 2.5), (0.16, y, 2.9), 0.01, BRASS, "metal", 4)
        for step in range(3):
            front(m, 0.022, y, 0.62 + step * 0.3, 1.3, 0.24, (OCHRE, SAND, OCHRE)[step], "cloth")
    m.box((0.1, 0, 2.05), (0.2, 0.1, 3.5), EARTH[2], "cloth", 0)
    lathe(m, [(0.13, 0.3), (0.09, 0.42), (0.08, 1.7), (0.15, 1.92), (0.15, 2.0), (0, 2.0)], PALE, "cloth", 10, (0.2, 0, 0))
    return m


def wall_tiles():
    """A great star of tiles, high enough to stay away from the bags."""
    m = base("tiles")
    m.box((0.17, 0, 2.55), (0.05, 3.2, 2.3), PALE, "cloth", 0.02)
    m.box((0.19, 0, 2.55), (0.05, 3.0, 2.1), "3c5a78", "shell", 0)
    for index, (radius, color) in enumerate(((0.98, IVORY), (0.88, TURQUOISE), (0.62, IVORY), (0.54, COBALT), (0.3, IVORY), (0.2, BRASS))):
        m.face([(0.217 + index * 0.003, a, 2.55 + b) for a, b in star(radius, 8, turn=math.pi / 8 * (index // 2))], color, "shell")
    for y in (-1.27, 1.27):
        for z in (1.78, 2.55, 3.32):
            m.face([(0.217, y + a, z + b) for a, b in star(0.26)], IVORY, "shell")
            m.face([(0.22, y + a, z + b) for a, b in star(0.18)], TURQUOISE, "shell")
    return m


def wall_lanterns():
    """Lanterns of three sizes on a beam."""
    m = base("lanterns")
    m.tube((0.3, -1.85, 3.62), (0.3, 1.85, 3.62), 0.05, WALNUT, "wood", 8)
    for y in (-1.6, 1.6):
        m.box((0.2, y, 3.62), (0.3, 0.1, 0.1), WALNUT, "wood", 0.01)
    for index, (y, drop, size) in enumerate(((-1.35, 0.5, 1.0), (-0.75, 0.85, 1.4), (-0.05, 0.4, 1.05), (0.62, 0.95, 1.5), (1.3, 0.55, 1.1))):
        m.tube((0.3, y, 3.62), (0.3, y, 3.62 - drop + 0.02), 0.01, OLD_BRASS, "metal", 4)
        lantern_at(m, 0.3, y, 3.62 - drop - 0.68 * size, size)
    return m


def wall_majlis():
    """A long low seat under an arch, cushions, a tray with tea."""
    m = base("majlis", False)
    opened(m, 1.6, 1.5, 1.5, back="96795a")
    m.box((0.5, 0, 0.17), (0.9, 3.4, 0.34), WALNUT, "wood", 0.03)
    for y in (-1.12, 0, 1.12):
        cushion(m, (0.55, y, 0.44), (0.82, 1.08, 0.2), CLARET, bevel=0.35)
        m.at(0.22, y, 0.78, 0, -14)
        cushion(m, (0, 0, 0), (0.18, 1.0, 0.46), (INDIGO, OCHRE, INDIGO)[round(y / 1.12) + 1], bevel=0.35)
        m.at()
    for y, color in ((-0.6, IVORY), (0.62, IVORY)):
        m.at(0.42, y, 0.7, 20, -30)
        cushion(m, (0, 0, 0), (0.12, 0.36, 0.34), color)
        m.at()
    lathe(m, [(0, 0.42), (0.36, 0.42), (0.38, 0.46), (0, 0.44)], BRASS, "metal", 14, (1.25, 0.2, 0))
    m.tube((1.25, 0.2, 0), (1.25, 0.2, 0.42), 0.05, WALNUT, "wood", 8)
    tea(m, 1.25, 0.2, 0.44)
    lantern_at(m, 0.3, 0, 2.1, 1.3)
    m.tube((0.3, 0, 3.0), (0.3, 0, 3.3), 0.01, BRASS, "metal", 4)
    return m


def tea(m, x, y, z):
    """A pot with a long beak and three small glasses."""
    lathe(m, [(0.06, 0), (0.1, 0.06), (0.09, 0.13), (0.04, 0.19), (0.05, 0.21), (0.01, 0.28), (0, 0.28)], BRASS, "metal", 10, (x, y, z))
    m.tube((x + 0.08, y, z + 0.07), (x + 0.2, y, z + 0.19), 0.02, BRASS, "metal", 6, 0.01)
    for step in range(3):
        a = 1.3 + step * 1.5
        m.tube((x + math.cos(a) * 0.22, y + math.sin(a) * 0.22, z), (x + math.cos(a) * 0.22, y + math.sin(a) * 0.22, z + 0.09), 0.03, "b5653a", "shell", 7)


def wall_shelf():
    """The tea kitchen of the crew: pots, glasses, sacks of spice."""
    m = base("shelf")
    m.box((0.42, 0, 0.45), (0.72, 3.4, 0.9), WALNUT, "wood", 0.03)
    for y in (-1.13, 0, 1.13):
        m.box((0.79, y, 0.45), (0.03, 0.95, 0.66), DARK_WALNUT, "wood", 0.01)
        m.face([(0.81, y + a, 0.45 + b) for a, b in star(0.22)], BRASS, "metal")
    m.box((0.43, 0, 0.93), (0.8, 3.5, 0.06), PALE, "shell", 0.01)
    for z in (1.75, 2.45):
        m.box((0.3, 0, z), (0.34, 3.2, 0.06), WALNUT, "wood", 0.01)
        for step in range(9):
            y = -1.4 + step * 0.35
            if (step + round(z)) % 3 == 0:
                lathe(m, [(0.08, 0.03), (0.13, 0.12), (0.12, 0.22), (0.05, 0.3), (0.07, 0.34), (0, 0.4)], BRASS, "metal", 8, (0.3, y, z))
            elif (step + round(z)) % 3 == 1:
                m.tube((0.3, y, z + 0.03), (0.3, y, z + 0.27), 0.1, (IVORY, OCHRE, "8a9a90")[step % 3], "shell", 8)
            else:
                m.box((0.3, y, z + 0.13), (0.18, 0.2, 0.2), (CLARET, PALE)[step % 2], "cloth", 0.02)
        m.box((0.46, 0, z - 0.05), (0.03, 3.1, 0.03), WARM, "lamp", 0)
    tea(m, 0.5, -1.1, 0.96)
    tea(m, 0.5, 0.95, 0.96)
    for index, color in enumerate((OCHRE, CLARET, "7d7a4e")):
        y = -0.45 + index * 0.42
        lathe(m, [(0.15, 0.96), (0.18, 1.1), (0.17, 1.2), (0.0, 1.28)], color, "cloth", 9, (0.45, y, 0))
    return m


def falcon(m, x, y, z, turn=0.0, hood=True):
    """Sits very straight and thinks of pigeons."""
    m.at(x, y, z, turn)
    m.ball((-0.02, 0, 0.22), (0.2, 0.18, 0.36), "8b7458", "cloth", 8)
    m.ball((0.05, 0, 0.2), (0.14, 0.13, 0.28), "e4d6ba", "cloth", 7)
    m.ball((0.03, 0, 0.43), (0.15, 0.14, 0.15), CLARET if hood else "6e5a44", "cloth", 7)
    m.tube((0.09, 0, 0.42), (0.15, 0, 0.385), 0.025, "3a352e", "shell", 5, 0.004)
    for side in (-1, 1):
        m.box((-0.05, side * 0.09, 0.19), (0.12, 0.03, 0.32), "6e5a44", "cloth", 0.01)
        m.tube((0.03, side * 0.04, 0.0), (0.03, side * 0.04, 0.08), 0.018, BRASS, "metal", 5)
    m.box((-0.11, 0, 0.02), (0.05, 0.12, 0.22), "5e4c39", "cloth", 0.01)
    if hood:
        m.tube((0.0, 0, 0.5), (0.0, 0, 0.57), 0.015, BRASS, "metal", 5)
    m.at()


def wall_falcons():
    """Three falcons with their own departure times."""
    m = base("falcons", False)
    opened(m, 1.55, 1.7, 1.35, back="8e7354")
    m.box((0.45, 0, 0.36), (0.5, 3.0, 0.1), WALNUT, "wood", 0.02)
    for y in (-1.3, 1.3):
        m.box((0.45, y, 0.18), (0.34, 0.1, 0.36), WALNUT, "wood", 0.02)
    for index, y in enumerate((-0.95, 0.0, 0.95)):
        lathe(m, [(0.14, 0.4), (0.05, 0.5), (0.045, 0.95), (0.15, 1.08), (0.15, 1.15), (0, 1.15)], BRASS, "metal", 10, (0.48, y, 0))
        lathe(m, [(0.155, 1.08), (0.155, 1.16), (0, 1.17)], "6f7f5c", "cloth", 10, (0.48, y, 0))
        falcon(m, 0.48, y, 1.16, (12, -8, 25)[index], index != 1)
    for y in (-0.5, 0.5):
        lantern_at(m, 0.2, y, 2.25, 1.0)
    return m


def wall_fountain():
    """Water runs down tiles into a basin."""
    m = base("fountain", False)
    opened(m, 1.05, 1.7, 1.35, back="5f7f80")
    for row in range(7):
        for step in range(6):
            if (row + step) % 2:
                m.face([(0.03, -0.85 + step * 0.34 + a, 0.75 + row * 0.34 + b) for a, b in star(0.15)], (TURQUOISE, IVORY, COBALT)[(row + step * 2) % 3], "shell")
    m.box((0.055, 0, 1.35), (0.03, 0.44, 1.5), "bfe0dd", "glass", 0)
    m.box((0.14, 0, 2.16), (0.26, 0.6, 0.12), PALE, "cloth", 0.03)
    for y in (-1.15, 1.15):
        m.box((0.62, y, 0.29), (0.9, 0.18, 0.58), PALE, "cloth", 0.03)
    m.box((1.0, 0, 0.29), (0.18, 2.48, 0.58), PALE, "cloth", 0.03)
    band(m, 1.1, 0.3, 0.24, 0.24, -1.2, 1.2)
    m.box((0.5, 0, 0.42), (0.86, 2.1, 0.04), "5fb3ae", "glass", 0)
    for y in (-1.62, 1.62):
        lantern_at(m, 0.32, y, 2.3, 1.1)
    return m


def wall_carpets():
    """Carpets hang from a rail like pictures."""
    m = base("carpets")
    m.tube((0.24, -1.8, 3.4), (0.24, 1.8, 3.4), 0.035, BRASS, "metal", 8)
    for y, wide, low, ground, second in ((-1.2, 1.0, 1.1, CLARET, IVORY), (0.0, 1.2, 0.75, INDIGO, OCHRE), (1.2, 1.0, 1.25, OCHRE, CLARET)):
        m.box((0.2, y, (3.42 + low) / 2), (0.04, wide, 3.42 - low), ground, "cloth", 0)
        front(m, 0.224, y, (3.3 + low) / 2, wide - 0.16, 3.0 - low, second, "cloth")
        front(m, 0.227, y, (3.3 + low) / 2, wide - 0.24, 2.9 - low, ground, "cloth")
        count = 3
        for step in range(count):
            z = low + 0.55 + step * (2.6 - low) / (count - 0.6)
            m.face([(0.23, y + a, z + b) for a, b in star(wide * 0.27)], second, "cloth")
            m.face([(0.233, y + a, z + b) for a, b in star(wide * 0.17)], ground, "cloth")
        for step in range(7):
            m.box((0.2, y - wide / 2 + (step + 0.5) * wide / 7, low - 0.05), (0.02, 0.03, 0.1), IVORY, "cloth", 0)
    return m


def pillar():
    """A palm of stone: ribs that open under a star."""
    m = Model("pillar")
    lathe(m, [(0.48, 0), (0.48, 0.28), (0.4, 0.34), (0.3, 0.36), (0.26, 0.6), (0.24, 1.9), (0.3, 2.2), (0.46, 2.6), (0.74, 2.98), (0.76, 3.1), (0, 3.1)], SAND, "cloth", 16)
    for step in range(8):
        m.at(0, 0, 0, step * 45)
        m.box((0.26, 0, 1.25), (0.05, 0.06, 1.7), PALE, "cloth", 0.01)
        m.tube((0.29, 0, 2.1), (0.7, 0, 3.0), 0.035, PALE, "cloth", 5)
    m.at()
    m.slab([(a, b) for a, b in star(0.62)], 3.1, 3.125, COBALT, "shell")
    m.slab([(a, b) for a, b in star(0.44)], 3.12, 3.14, IVORY, "shell")
    m.tube((0, 0, 1.96), (0, 0, 2.06), 0.29, BRASS, "metal", 16)
    lathe(m, [(0.5, 0.1), (0.505, 0.16), (0.5, 0.22)], TURQUOISE, "shell", 16)
    return m


def lamp():
    """A pierced star of brass."""
    m = Model("lamp")
    m.tube((0, 0, 0.42), (0, 0, 1.6), 0.014, OLD_BRASS, "metal", 6)
    m.ball((0, 0, 0), (0.42, 0.42, 0.4), GLOW, "lamp", 12)
    for step in range(8):
        a = math.tau * step / 8
        m.tube((math.cos(a) * 0.2, math.sin(a) * 0.2, 0), (math.cos(a) * 0.42, math.sin(a) * 0.42, 0), 0.085, "d8b066", "paint", 4, 0.005)
    lathe(m, [(0.24, 0.1), (0.18, 0.26), (0.06, 0.38), (0.03, 0.44), (0, 0.44)], "d8b066", "paint", 12)
    return m


def screen_front():
    """Two tiles of terminal front: a pointed arch, a star screen above the doors."""
    m = Model("screen_front")
    outline = arch(0.8, 1.45, 1.1, 6)
    wall_around(m, outline, 1.0, 3.0, -0.14, 0.14, SAND, "cloth")
    around(m, outline, 0.09, 0.12, 0.19, PALE, "cloth")
    m.box((0, 0, 1.2), (0.02, 1.6, 2.4), "9fc4c4", "glass", 0)
    lattice(m, 0.06, (-0.72, 1.35), (0.72, 2.07), 0.36, WALNUT, "wood", 0.38)
    m.box((0.02, 0, 3.08), (0.5, 2.0, 0.16), PALE, "cloth", 0.03)
    for y in (-0.66, 0.0, 0.66):
        m.box((0.02, y, 3.24), (0.3, 0.32, 0.18), SAND, "cloth", 0.02)
    m.box((0.16, 0, 2.8), (0.03, 1.96, 0.14), TURQUOISE, "shell", 0)
    return m


def bench():
    m = Model("bench")
    m.box((0, 0, 0.18), (0.56, 1.9, 0.12), WALNUT, "wood", 0.02)
    for y in (-0.75, 0.75):
        m.box((0, y, 0.07), (0.46, 0.14, 0.14), DARK_WALNUT, "wood", 0.02)
    for y in (-0.47, 0.47):
        cushion(m, (0.02, y, 0.32), (0.54, 0.92, 0.17), CLARET, bevel=0.35)
    for y, color in ((-0.8, INDIGO), (0.8, OCHRE)):
        m.tube((-0.22, y, 0.5), (0.24, y, 0.5), 0.12, color, "cloth", 10)
    return m


def frond_crown(m, x, y, z, reach, count, seed):
    """Leaves of a date palm: a spine that bends, and blades on both sides of it."""
    rng = random.Random(seed)
    for step in range(count):
        turn = math.tau * step / count + rng.uniform(-0.15, 0.15)
        lift = rng.choice((0.5, 0.25, 0.05))
        size = reach * rng.uniform(0.85, 1.1)
        points = []
        for part in range(5):
            share = part / 4
            points.append((x + math.cos(turn) * size * share, y + math.sin(turn) * size * share, z + size * (lift * share * 1.6 - 0.9 * share * share)))
        side = (-math.sin(turn), math.cos(turn))
        for part in range(4):
            a, b = points[part], points[part + 1]
            wide = (0.1, 0.24, 0.2, 0.12)[part] * reach / 1.6
            tip = (0.24, 0.2, 0.12, 0.01)[part] * reach / 1.6
            color = (FROND, FROND_DARK)[step % 2]
            for way in (-1, 1):
                ring = [a, (a[0] + side[0] * wide * way, a[1] + side[1] * wide * way, a[2] - wide * 0.45), (b[0] + side[0] * tip * way, b[1] + side[1] * tip * way, b[2] - tip * 0.45), b]
                m.face(ring if way < 0 else ring[::-1], color, "cloth")
                m.face(ring[::-1] if way < 0 else ring, FROND_DARK, "cloth")


def potted_palm():
    m = Model("potted_palm")
    lathe(m, [(0.24, 0), (0.33, 0.22), (0.34, 0.42), (0.38, 0.46), (0.3, 0.46), (0.28, 0.4), (0, 0.4)], IVORY, "shell", 14)
    lathe(m, [(0.336, 0.2), (0.345, 0.28), (0.346, 0.34)], COBALT, "shell", 14)
    m.tube((0, 0, 0.38), (0.03, 0, 0.85), 0.07, TRUNK, "wood", 7, 0.055)
    frond_crown(m, 0.03, 0, 0.85, 0.95, 10, 4)
    return m


def date_palm(name, height, seed):
    m = Model(name)
    x, z, rng = 0.0, 0.0, random.Random(seed)
    for step in range(9):
        following = x + 0.016 * step
        tall = height / 9
        m.tube((x, 0, z), (following, 0, z + tall * 1.05), 0.16 - step * 0.004, TRUNK if step % 2 else "7a5c3d", "wood", 8, 0.19 - step * 0.006)
        x, z = following, z + tall
    for step in range(4):
        a = step * 1.6 + rng.random()
        m.ball((x + math.cos(a) * 0.24, math.sin(a) * 0.24, z - 0.22), (0.22, 0.22, 0.42), "a8642f", "cloth", 7)
    frond_crown(m, x, 0, z, 1.95, 13, seed)
    return m


def floor_lantern():
    m = Model("floor_lantern")
    lathe(m, [(0.28, 0), (0.28, 0.05), (0.08, 0.1), (0.06, 0.16)], OLD_BRASS, "metal", 10)
    lantern_at(m, 0, 0, 0.12, 2.1)
    lantern_at(m, 0.42, 0.22, 0, 1.1)
    return m


def rug():
    """Made by hand in the village behind the third dune. Quiet colors."""
    m = Model("rug")
    m.box((0, 0, 0.012), (4.4, 3.0, 0.024), CLARET, "cloth", 0)
    for index, (wide, deep, color) in enumerate(((4.1, 2.7, IVORY), (4.0, 2.6, INDIGO), (3.4, 2.0, OCHRE), (3.32, 1.92, CLARET))):
        flat(m, 0, 0, 0.026 + index * 0.002, wide, deep, color)
    for x in (-1.15, 0, 1.15):
        for index, (radius, color) in enumerate(((0.62 if x == 0 else 0.44, IVORY), (0.52 if x == 0 else 0.35, INDIGO), (0.3 if x == 0 else 0.2, OCHRE))):
            m.face([(x + a, b, 0.036 + index * 0.002) for a, b in star(radius)], color, "cloth")
    for step in range(15):
        x = -1.85 + step * 3.7 / 14
        for y in (-1.15, 1.15):
            m.face([(x - 0.09, y, 0.035), (x, y - 0.09, 0.035), (x + 0.09, y, 0.035), (x, y + 0.09, 0.035)], IVORY if step % 2 else OCHRE, "cloth")
    for step in range(20):
        for x in (-2.24, 2.24):
            m.box((x, -1.42 + step * 2.84 / 19, 0.008), (0.1, 0.03, 0.012), IVORY, "cloth", 0)
    return m


def divan():
    """Low seat with many cushions. Its back is on the left."""
    m = Model("divan")
    m.box((0, 0, 0.1), (2.4, 0.95, 0.2), WALNUT, "wood", 0.03)
    for x in (-0.79, 0, 0.79):
        cushion(m, (x, -0.04, 0.3), (0.77, 0.88, 0.22), "93796a", bevel=0.35)
        m.at(x, 0.34, 0.58, 0, 0, -14)
        cushion(m, (0, 0, 0), (0.74, 0.18, 0.44), (INDIGO, CLARET, INDIGO)[round(x / 0.79) + 1], bevel=0.35)
        m.at()
    for x, color in ((-0.42, OCHRE), (0.44, IVORY)):
        m.at(x, 0.16, 0.56, 14, 0, -26)
        cushion(m, (0, 0, 0), (0.36, 0.13, 0.34), color)
        m.at()
    for x in (-1.12, 1.12):
        m.tube((x, -0.4, 0.5), (x, 0.36, 0.5), 0.12, OCHRE, "cloth", 10)
    return m


def tea_table():
    m = Model("tea_table")
    for step in range(6):
        a = math.tau * step / 6
        m.tube((math.cos(a) * 0.36, math.sin(a) * 0.36, 0), (math.cos(a + 0.5) * 0.36, math.sin(a + 0.5) * 0.36, 0.34), 0.025, WALNUT, "wood", 5)
    lathe(m, [(0, 0.34), (0.55, 0.34), (0.6, 0.4), (0.57, 0.4), (0.53, 0.37), (0, 0.37)], BRASS, "metal", 20)
    tea(m, 0.02, 0.05, 0.37)
    m.tube((-0.3, 0.12, 0.37), (-0.3, 0.12, 0.42), 0.13, IVORY, "shell", 10)
    for step in range(5):
        m.ball((-0.3 + math.cos(step * 1.3) * 0.06, 0.12 + math.sin(step * 1.3) * 0.06, 0.44), (0.07, 0.05, 0.05), "6b3f24", "shell", 6)
    return m


def pouf():
    m = Model("pouf")
    for x, y, size, color in ((-0.25, 0.0, 1.0, "93796a"), (0.42, 0.3, 0.85, CLARET)):
        lathe(m, [(0.0, 0), (0.28 * size, 0.02), (0.36 * size, 0.18 * size), (0.29 * size, 0.33 * size), (0, 0.36 * size)], color, "cloth", 12, (x, y, 0))
        m.slab([(x + a, y + b) for a, b in star(0.2 * size)], 0.35 * size, 0.365 * size, IVORY, "cloth")
    return m


def jars():
    m = Model("jars")
    for x, y, size, color in ((-0.3, 0.1, 1.0, SAND), (0.32, 0.24, 0.78, "9d7450"), (0.12, -0.34, 0.6, "6d8a88")):
        lathe(m, [(0.12, 0), (0.24, 0.2), (0.3, 0.45), (0.22, 0.72), (0.12, 0.84), (0.16, 0.94), (0.12, 0.94), (0.08, 0.8), (0, 0.8)], color, "cloth", 12, (x * 1.1, y * 1.1, 0), 1.0) if size == 1.0 else lathe(
            m, [(0.12 * size, 0), (0.28 * size, 0.24 * size), (0.32 * size, 0.5 * size), (0.18 * size, 0.78 * size), (0.2 * size, 0.88 * size), (0.13 * size, 0.88 * size), (0, 0.76 * size)], color, "cloth", 12, (x * 1.1, y * 1.1, 0)
        )
    return m


def carpet_rolls():
    m = Model("carpet_rolls")
    for x, z, color, second in ((-0.32, 0.17, CLARET, IVORY), (0.03, 0.17, OCHRE, CLARET), (0.37, 0.17, INDIGO, OCHRE), (-0.14, 0.46, INDIGO, IVORY), (0.2, 0.46, "93796a", IVORY)):
        m.tube((x, -0.8, z), (x, 0.8, z), 0.17, color, "cloth", 11)
        for y in (-0.55, 0.0, 0.55):
            m.tube((x, y - 0.05, z), (x, y + 0.05, z), 0.175, second, "cloth", 11)
        for y in (-0.805, 0.805):
            m.tube((x, y - 0.006, z), (x, y + 0.006, z), 0.1, IVORY, "cloth", 8)
    return m


def date_baskets():
    m = Model("date_baskets")
    for x, y, size, fruit in ((-0.28, 0.05, 1.0, "7a4524"), (0.34, 0.2, 0.85, "a8763a"), (0.1, -0.42, 0.75, "8a5a50")):
        lathe(m, [(0.2 * size, 0), (0.3 * size, 0.26 * size), (0.33 * size, 0.28 * size), (0.3 * size, 0.31 * size), (0.27 * size, 0.26 * size)], "b59763", "cloth", 12, (x, y, 0))
        lathe(m, [(0.28 * size, 0.25 * size), (0.16 * size, 0.35 * size), (0, 0.39 * size)], fruit, "cloth", 10, (x, y, 0))
    return m


def falcon_perch():
    m = Model("falcon_perch")
    lathe(m, [(0.3, 0), (0.3, 0.05), (0.06, 0.12), (0.045, 0.85), (0.17, 0.98), (0.17, 1.06), (0, 1.06)], BRASS, "metal", 12)
    lathe(m, [(0.176, 0.98), (0.176, 1.07), (0, 1.08)], "6f7f5c", "cloth", 12)
    falcon(m, 0, 0, 1.07, 0, True)
    m.box((-0.1, 0.42, 0.14), (0.3, 0.3, 0.28), WALNUT, "wood", 0.02)
    m.tube((-0.1, 0.42, 0.28), (-0.1, 0.42, 0.33), 0.1, IVORY, "shell", 9)
    return m


def fountain():
    """An eight pointed basin. The sound alone is worth two degrees."""
    m = Model("fountain")
    outer, inner = star(1.4), star(1.18)
    count = len(outer)
    for s in range(count):
        t = (s + 1) % count
        quad = [outer[s], outer[t], inner[t], inner[s]]
        m.slab(quad, 0, 0.42, PALE, "cloth", 0)
    m.slab([(a * 1.012, b * 1.012) for a, b in outer], 0.12, 0.27, "4f8f8e", "shell")
    m.slab(inner, 0.02, 0.3, "5aa9a6", "glass")
    m.slab(star(0.55), 0.3, 0.32, "3d6a86", "shell")
    lathe(m, [(0.24, 0.05), (0.12, 0.3), (0.1, 0.75), (0.5, 0.95), (0.54, 1.02), (0.48, 1.0), (0.1, 0.9)], PALE, "cloth", 16)
    lathe(m, [(0.46, 0.98), (0, 0.985)], "a8d6d2", "glass", 16)
    lathe(m, [(0.05, 0.95), (0.04, 1.3), (0.09, 1.38), (0, 1.44)], BRASS, "metal", 8)
    for step in range(8):
        a = math.tau * step / 8
        for (r0, z0), (r1, z1) in (((0.05, 1.42), (0.22, 1.5)), ((0.22, 1.5), (0.36, 1.3)), ((0.36, 1.3), (0.42, 1.0))):
            m.tube((math.cos(a) * r0, math.sin(a) * r0, z0), (math.cos(a) * r1, math.sin(a) * r1, z1), 0.014, "e4f4f2", "glass", 4)
    return m


def tent():
    """A tent for the crew: poles, wool in stripes, carpets, lanterns."""
    m = Model("tent")
    half, deep = 1.9, 1.35

    def roof(u, v):
        x, y = (u - 0.5) * 2 * half, (v - 0.5) * 2 * deep
        peak = max(0.0, 1 - abs(x) / half * 0.75) * (1 - 0.35 * abs(v - 0.5) * 2)
        return (x, y, 1.45 + 0.95 * peak - 0.12 * math.sin(v * math.pi * 3) ** 2)

    cloth(m, roof, 12, 8, "7d6654", stripes=("7d6654", "7d6654", IVORY, "7d6654", CLARET, IVORY))
    for x in (-half, half):
        for y in (-deep, deep):
            m.tube((x, y, 0), (x, y, 1.62), 0.045, WALNUT, "wood", 7)
            m.tube((x, y, 1.55), (x * 1.16, y * 1.16, 0.0), 0.012, IVORY, "cloth", 4)
    m.tube((0, 0, 0), (0, 0, 2.4), 0.055, WALNUT, "wood", 8)
    m.box((0, 0, 0.012), (3.4, 2.3, 0.024), CLARET, "cloth", 0)
    flat(m, 0, 0, 0.027, 3.1, 2.0, OCHRE)
    flat(m, 0, 0, 0.03, 2.9, 1.8, INDIGO)
    for x in (-1.0, 0.0, 1.0):
        cushion(m, (x, 0.95, 0.2), (0.9, 0.5, 0.32), ("93796a", CLARET, "93796a")[round(x) + 1])
    lathe(m, [(0, 0.24), (0.36, 0.24), (0.38, 0.28), (0, 0.26)], BRASS, "metal", 14, (0.7, -0.25, 0))
    m.tube((0.7, -0.25, 0), (0.7, -0.25, 0.24), 0.05, WALNUT, "wood", 6)
    tea(m, 0.7, -0.25, 0.26)
    lantern_at(m, -0.9, -0.6, 0.02, 1.3)
    return m


def star_screen():
    """A folding screen that throws stars on the floor."""
    m = Model("star_screen")
    for index, turn in enumerate((28, -28, 28)):
        m.at((index - 1) * 0.92, 0, 0, turn + 90)
        for y in (-0.47, 0.47):
            m.box((0, y, 0.95), (0.06, 0.06, 1.9), WALNUT, "wood", 0.01)
        for z in (0.12, 0.55, 1.88):
            m.box((0, 0, z), (0.05, 0.92, 0.07), WALNUT, "wood", 0.01)
        m.box((0, 0, 0.33), (0.03, 0.9, 0.38), DARK_WALNUT, "wood", 0)
        for back in (0, 180):
            m.at((index - 1) * 0.92, 0, 0, turn + 90 + back)
            lattice(m, 0.012, (-0.44, 0.58), (0.44, 1.86), 0.44, "845a38", "wood", 0.4)
    m.at()
    return m


def sand_heap():
    """It comes in through every door. Somebody sweeps."""
    m = Model("sand_heap")
    lathe(m, [(0.95, 0.0), (0.7, 0.12), (0.35, 0.36), (0.1, 0.5), (0, 0.51)], "cbae7f", "cloth", 14, squeeze=0.8)
    lathe(m, [(0.5, 0.0), (0.3, 0.14), (0, 0.22)], "bf9f70", "cloth", 10, (0.75, 0.4, 0))
    m.tube((-0.1, -0.7, 0.03), (0.55, 0.1, 1.25), 0.022, WALNUT, "wood", 6)
    m.box((-0.12, -0.74, 0.08), (0.34, 0.1, 0.16), "9b7a45", "cloth", 0.02)
    return m


def stone_blocks():
    m = Model("stone_blocks")
    rng = random.Random(6)
    for x, y, z, turn in ((-0.4, 0, 0.2, 4), (0.42, 0.05, 0.2, -6), (0.0, 0.03, 0.6, 12)):
        m.at(x, y, z, turn)
        m.box((0, 0, 0), (0.76, 0.6, 0.39), rng.choice((SAND, PALE, EARTH[2])), "cloth", 0.03)
        m.at()
    m.at(0.75, -0.6, 0.12, 35)
    m.box((0, 0, 0), (0.5, 0.36, 0.24), PALE, "cloth", 0.03)
    m.face([(a, b, 0.123) for a, b in star(0.14)], SHADE, "cloth")
    m.at()
    return m


# The world above


def dune(name, length, height, seed):
    """A crescent with a sharp crest: gentle on the side of the wind, steep in its lee."""
    m = Model(name)
    rng = random.Random(seed)
    bend = rng.uniform(0.2, 0.34)

    def spot(u, v):
        x = (u - 0.5) * length
        crest = height * math.cos((u - 0.5) * math.pi) ** 1.3 * (1 + 0.1 * math.sin(u * 9 + seed))
        across = -1 + 2 * v
        peak = 0.25
        if across < peak:
            share = (across + 1) / (1 + peak)
            tall = crest * share**1.7
        else:
            share = (across - peak) / (1 - peak)
            tall = crest * (1 - share) ** 1.35
        y = across * height * 2.4 - bend * length * (2 * (u - 0.5)) ** 2 * 0.6
        return (x, y, tall - 0.03)

    cloth(m, spot, 22, 14, "d0a66c", thick=0.0)
    return m


def camel(name, sits):
    """Looks down on everyone."""
    m = Model(name)
    lift = 0.0 if sits else 0.95
    lathe(m, [(0, -0.36), (0.3, -0.25), (0.4, 0.0), (0.3, 0.25), (0, 0.36)], CAMEL, "cloth", 10, (0, 0, lift + 0.42))
    m.ball((0, 0, lift + 0.42), (1.5, 0.66, 0.72), CAMEL, "cloth", 12)
    m.ball((-0.05, 0, lift + 0.82), (0.72, 0.42, 0.62), CAMEL, "cloth", 10)
    m.box((-0.05, 0, lift + 0.82), (0.66, 0.5, 0.2), CLARET, "cloth", 0.06)
    m.box((-0.05, 0, lift + 0.6), (0.52, 0.72, 0.4), OCHRE, "cloth", 0.05)
    m.box((-0.05, 0, lift + 0.58), (0.54, 0.735, 0.08), COBALT, "cloth", 0)
    neck = ((0.62, 0.42), (0.95, 0.36), (1.18, 0.66), (1.26, 1.06), (1.3, 1.3))
    for index, (a, b) in enumerate(zip(neck, neck[1:])):
        m.tube((a[0], 0, lift + a[1]), (b[0], 0, lift + b[1]), 0.19 - index * 0.022, CAMEL, "cloth", 8, 0.17 - index * 0.022)
        m.ball((b[0], 0, lift + b[1]), (0.34 - index * 0.04,) * 3, CAMEL, "cloth", 8)
    m.ball((1.42, 0, lift + 1.36), (0.46, 0.22, 0.24), CAMEL, "cloth", 9)
    m.ball((1.6, 0, lift + 1.31), (0.2, 0.18, 0.17), "d0aa76", "cloth", 8)
    for side in (-1, 1):
        m.ball((1.26, side * 0.1, lift + 1.5), (0.08, 0.05, 0.12), CAMEL_DARK, "cloth", 6)
        m.ball((1.45, side * 0.1, lift + 1.42), (0.05, 0.03, 0.05), DARK, "shell", 6)
        for x in (-0.48, 0.48):
            if sits:
                m.box((x, side * 0.3, 0.1), (0.62, 0.18, 0.2), CAMEL_DARK, "cloth", 0.06)
            else:
                m.tube((x, side * 0.19, lift + 0.3), (x + 0.03, side * 0.19, 0.5), 0.11, CAMEL, "cloth", 7, 0.065)
                m.tube((x + 0.03, side * 0.19, 0.52), (x, side * 0.19, 0.05), 0.065, CAMEL, "cloth", 7, 0.05)
                m.ball((x + 0.03, side * 0.19, 0.05), (0.2, 0.16, 0.1), CAMEL_DARK, "cloth", 7)
    m.tube((-0.74, 0, lift + 0.5), (-0.86, 0, lift + 0.05), 0.03, CAMEL_DARK, "cloth", 5, 0.05)
    return m


def shade_sail(name, color, second):
    """A sail between four masts, for people who wait on the hot concrete."""
    m = Model(name)
    corners = ((-2.6, -1.9, 2.5), (2.6, -1.9, 3.5), (2.6, 1.9, 2.5), (-2.6, 1.9, 3.5))

    def spot(u, v):
        # Straight between the corners, pulled in at the rims and hanging in the middle.
        pull = 0.12
        su = u + pull * (0.5 - u) * math.sin(v * math.pi)
        sv = v + pull * (0.5 - v) * math.sin(u * math.pi)
        a = [corners[0][k] * (1 - su) + corners[1][k] * su for k in range(3)]
        b = [corners[3][k] * (1 - su) + corners[2][k] * su for k in range(3)]
        return tuple(a[k] * (1 - sv) + b[k] * sv for k in range(3))

    cloth(m, spot, 12, 10, color, stripes=(color, color, color, second))
    for x, y, z in corners:
        lean = 1.1
        m.tube((x * lean, y * lean, 0), (x, y, z + 0.06), 0.06, STEEL, "metal", 8, 0.045)
        m.tube((x * lean, y * lean, 0), (x * lean, y * lean, 0.14), 0.17, PALE, "cloth", 10)
        m.ball((x, y, z + 0.1), (0.13, 0.13, 0.13), BRASS, "metal", 7)
    return m


def gate():
    """The gate that gave the airport its name. Older than flying."""
    m = Model("gate")
    outline = arch(1.9, 3.4, 2.9, 9)
    prism(m, [(3.6, 0), (3.6, 7.6), (-3.6, 7.6), (-3.6, 0)] + outline[::-1], -0.9, 0.9, SAND, "cloth")
    for back, ahead in ((0.86, 1.06), (-1.06, -0.86)):
        around(m, outline, 0.42, back, ahead, PALE, "cloth")
        around(m, [(a * 1.24, b + 0.42 * (b > 3.4)) for a, b in outline], 0.16, back, ahead - 0.04 if back > 0 else ahead, TURQUOISE, "shell")
    for side in (-1, 1):
        y = side * 4.1
        m.slab([(-1.35, y - 1.05), (1.35, y - 1.05), (1.35, y + 1.05), (-1.35, y + 1.05)], 0, 0.5, EARTH[1], "cloth")
        lathe(m, [(1.32, 0.5), (1.1, 4.4), (1.02, 8.0), (1.24, 8.3), (1.24, 8.7), (0, 8.7)], EARTH[2], "cloth", 16, (0, y, 0))
        for z, color in ((3.0, TURQUOISE), (6.4, COBALT)):
            lathe(m, [(1.17 - z * 0.02 + 0.03, z), (1.17 - z * 0.02 + 0.03, z + 0.4)], color, "shell", 16, (0, y, 0))
        for step in range(8):
            a = math.tau * step / 8
            m.at(math.cos(a) * 1.08, y + math.sin(a) * 1.08, 8.95, math.degrees(a))
            m.box((0, 0, 0), (0.26, 0.46, 0.5), PALE, "cloth", 0.04)
        m.at()
        lathe(m, [(0.62, 8.7), (0.72, 9.2), (0.6, 9.8), (0.2, 10.2), (0.04, 10.5), (0, 10.9)], TURQUOISE, "shell", 14, (0, y, 0))
        for z in (2.0, 5.2):
            for x in (-1, 1):
                m.box((x * 1.13, y, z), (0.12, 0.36, 0.8), GLOW, "window", 0)
    for x in (-0.93, 0.93):
        for step in range(9):
            y = -2.8 + step * 0.7
            tips = [(x, y + a, 7.05 + b) for a, b in star(0.26)]
            m.face(tips if x > 0 else tips[::-1], COBALT if step % 2 else TURQUOISE, "shell")
    for step in range(9):
        m.box((0, -3.2 + step * 0.8, 7.85), (1.7, 0.46, 0.5), PALE, "cloth", 0.05)
    lantern_at(m, 0, 0, 3.6, 3.0)
    m.tube((0, 0, 5.6), (0, 0, 6.3), 0.03, BRASS, "metal", 5)
    return m


def village():
    """Houses of clay with towers that catch the wind."""
    m = Model("village")
    houses = ((-3.4, 0.4, 2.6, 2.4, 2.3), (-0.8, -0.6, 2.4, 3.0, 1.8), (1.9, 0.5, 2.8, 2.6, 2.7), (4.3, -0.4, 1.9, 2.2, 1.7), (-1.2, 2.2, 3.0, 1.8, 2.9), (2.6, 2.6, 2.2, 1.7, 1.9))
    for index, (x, y, wide, deep, tall) in enumerate(houses):
        color = EARTH[index % 5]
        m.box((x, y, tall / 2), (wide, deep, tall), color, "cloth", 0.08)
        for a, b, c, d in ((0, 1, wide, 0.14), (0, -1, wide, 0.14), (1, 0, 0.14, deep), (-1, 0, 0.14, deep)):
            m.box((x + a * (wide / 2 - 0.07), y + b * (deep / 2 - 0.07), tall + 0.12), (c, d, 0.26), color, "cloth", 0.03)
        for step in range(3):
            px = x - wide / 2 + (step + 0.5) * wide / 3
            m.box((px, y - deep / 2 - 0.01, tall * 0.62), (0.24, 0.05, 0.42), GLOW, "window", 0)
            m.tube((px - 0.2, y - deep / 2 - 0.22, tall - 0.2), (px - 0.2, y, tall - 0.2), 0.045, WALNUT, "wood", 5)
        m.box((x + 0.1, y - deep / 2 - 0.02, 0.5), (0.5, 0.08, 1.0), (TURQUOISE, WALNUT, COBALT)[index % 3], "wood", 0.01)
    for x, y, tall in ((-3.0, 1.0, 5.0), (2.2, 0.9, 5.8), (-0.6, 2.4, 4.6)):
        m.box((x, y, tall / 2), (1.0, 1.0, tall), EARTH[2], "cloth", 0.05)
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            for step in (-0.25, 0.0, 0.25):
                m.box((x + a * 0.5 + abs(b) * step, y + b * 0.5 + abs(a) * step, tall - 0.85), (0.05 + abs(b) * 0.09, 0.05 + abs(a) * 0.09, 1.1), DARK_WALNUT, "cloth", 0)
        m.box((x, y, tall + 0.05), (1.16, 1.16, 0.14), PALE, "cloth", 0.03)
        for a in (-0.4, 0.4):
            m.tube((x - 0.75, y + a, tall - 1.7), (x + 0.75, y + a, tall - 1.7), 0.04, WALNUT, "wood", 5)
    lathe(m, [(0.95, 2.9), (1.0, 3.3), (0.8, 3.9), (0.3, 4.3), (0.04, 4.6), (0, 4.9)], TURQUOISE, "shell", 16, (-1.9, 2.2, 0))
    return m


def rocks():
    """Sandstone in layers, polished by the wind."""
    m = Model("rocks")
    rng = random.Random(8)
    for x, y, size, tall in ((0, 0, 1.5, 2.4), (1.6, 0.6, 1.0, 1.4), (-1.3, 0.8, 0.8, 0.9)):
        profile, z = [], 0.0
        while z < tall:
            wide = size * (1 - 0.3 * z / tall) * rng.uniform(0.82, 1.08)
            step = rng.uniform(0.18, 0.34)
            profile += [(wide, z), (wide * 1.03, z + step * 0.85)]
            z += step
        lathe(m, profile + [(0, z)], ("b98a5c", "c79a6a", "ad7c50")[round(x) % 3], "cloth", 9, (x, y, 0), 0.75)
    return m


def scrub():
    """The plant that needs nobody."""
    m = Model("scrub")
    rng = random.Random(2)
    for step in range(22):
        a, reach, up = rng.uniform(0, math.tau), rng.uniform(0.25, 0.6), rng.uniform(0.2, 0.55)
        m.tube((0, 0, 0), (math.cos(a) * reach, math.sin(a) * reach, up), 0.03, rng.choice(("8a8a58", "9b9464", "6f7848")), "cloth", 4, 0.012)
    return m


def channel():
    """Four tiles of water in stone, along x."""
    m = Model("channel")
    for y in (-0.42, 0.42):
        m.box((0, y, 0.09), (4.0, 0.22, 0.18), PALE, "cloth", 0.03)
        for step in range(8):
            m.box((-1.75 + step * 0.5, y, 0.183), (0.2, 0.12, 0.012), TURQUOISE if step % 2 else COBALT, "shell", 0)
    m.box((0, 0, 0.06), (4.0, 0.64, 0.08), "58aaa8", "glass", 0)
    return m


def court_door():
    """The way from the yard to the planes: a pointed door full of evening light."""
    m = Model("court_door")
    outline = arch(0.95, 1.9, 1.25, 7)
    around(m, outline, 0.26, 0.18, 0.42, PALE, "cloth")
    around(m, [(a * 1.27, b + 0.26 * (b > 1.9)) for a, b in outline], 0.1, 0.18, 0.4, TURQUOISE, "shell")
    prism(m, outline, 0.2, 0.26, "e9b676", "window")
    m.box((0.6, 0, 0.03), (0.9, 2.4, 0.06), PALE, "cloth", 0.02)
    for y in (-1.6, 1.6):
        lantern_at(m, 0.4, y, 1.9, 1.7)
    return m


def models():
    for build in (wall_plain, wall_niche, wall_screen, wall_family, wall_twin, wall_tiles, wall_lanterns, wall_majlis, wall_shelf, wall_falcons, wall_fountain, wall_carpets):
        yield build()
    for build in (welcome, pillar, lamp, screen_front, bench, potted_palm, floor_lantern, rug, divan, tea_table, pouf, jars, carpet_rolls, date_baskets, falcon_perch, fountain, tent, star_screen, sand_heap, stone_blocks):
        yield build()
    yield dune("dune_long", 22.0, 2.6, 3)
    yield dune("dune_small", 11.0, 1.5, 5)
    yield camel("camel", False)
    yield camel("camel_sitting", True)
    yield shade_sail("sail_white", CANVAS, "e2d2b2")
    yield shade_sail("sail_blue", "4f8f94", CANVAS)
    yield date_palm("tree_date", 3.8, 1)
    yield date_palm("tree_date_low", 2.4, 9)
    for build in (gate, village, rocks, scrub, channel, court_door):
        yield build()


if __name__ == "__main__":
    export("dune", list(models()))
