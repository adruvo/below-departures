"""The tower store: a high-bay rack for 100 bags beside its belt, and the crane in its aisle.

The game draws the bags. Undersides at z = 0.45 + 0.6 * level, columns at x = 0.1 + 0.7 * column.
"""

import math

from belting import GLOW, GRAPHITE, SHELL, STONE, WIDTH, ZINC, leg, rail
from kit import BELT, DARK, STEEL, WHITE, Model, line
from shapes import arrow, digits, round_way

COLUMNS = [0.1 + 0.7 * k for k in range(5)]
LEVELS = [0.45 + 0.6 * k for k in range(5)]
ROWS = (-0.95, -1.5, -2.7, -3.25)
AISLE = -2.1
BAYS = [-0.25 + 0.7 * k for k in range(6)]
"""The uprights stand between the columns."""
POSTS = (-0.66, -1.79, -2.41, -3.54)

WARM, FLOOR = "d9c4a2", "6e675c"
"""The light under the shelves, and what of it lies on the floor."""


def tower():
    m = Model("tower")
    m.strip(line((-0.5, 0, 0), (1.5, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((1.5, 0, 0), (3.5, 0, 0)), WIDTH, BELT, 3)
    rail(m, line((-0.5, 0, 0), (3.5, 0, 0)), 1)
    for start, end in ((-0.5, -0.22), (0.42, 2.58), (3.22, 3.5)):
        rail(m, line((start, 0, 0), (end, 0, 0)), -1)
    m.box((1.5, 0, 0.33), (3.96, 0.6, 0.12), DARK, "paint", 0.01)
    for x in range(4):
        leg(m, x)
    _rack(m)
    _shell(m)
    _door(m, COLUMNS[0], -90)
    _door(m, COLUMNS[4], 90)
    _board(m)
    _lookout(m)
    return m


def _rack(m):
    """Uprights and rails that hold the bags, thin enough to look through from above."""
    m.box((1.5, AISLE, 0.09), (3.98, 2.96, 0.18), GRAPHITE, "paint", 0.03, 2)
    m.box((1.5, AISLE, 0.2), (3.8, 0.07, 0.05), STEEL, "metal", 0.01)
    for middle in (-1.225, -2.975):
        m.box((1.5, middle, 0.19), (3.7, 1.02, 0.02), FLOOR, "lamp", 0)
    for x in BAYS:
        for y in POSTS:
            m.box((x, y, 1.8), (0.036, 0.034, 3.3), ZINC, "paint", 0.006)
        for level in LEVELS:
            for middle in (-1.225, -2.975):
                m.box((x, middle, level - 0.05), (0.022, 1.1, 0.026), ZINC, "paint", 0)
    for level in LEVELS:
        for row in ROWS:
            for side in (-0.15, 0.15):
                m.box((1.5, row + side, level - 0.022), (3.5, 0.028, 0.024), "77797b", "paint", 0)
        for y, out in zip(POSTS, (1, -1, 1, -1)):
            # A line of light under each shelf, on both sides of it.
            m.box((1.5, y + out * 0.012, level - 0.045), (3.5, 0.024, 0.036), ZINC, "paint", 0)
            m.box((1.5, y + out * 0.03, level - 0.045), (3.44, 0.008, 0.02), WARM, "lamp", 0)


def _shell(m):
    """Four corners, a crown around the top, and the rail that guides the crane."""
    for x in (-0.42, 3.42):
        for y in (-0.68, -3.5):
            m.box((x, y, 1.78), (0.15, 0.15, 3.3), SHELL, "paint", 0.04, 2)
            m.box((x, y, 0.32), (0.18, 0.18, 0.3), GRAPHITE, "paint", 0.03)
            side = 1 if y > AISLE else -1
            m.box((x, y + side * 0.077, 1.9), (0.045, 0.008, 2.5), GLOW, "lamp", 0)
    crown = round_way(-0.52, 3.52, -3.6, -0.58, 0.2)
    m.sweep([(-0.09, 3.36), (0.07, 3.36), (0.07, 3.5), (0.04, 3.54), (-0.06, 3.54), (-0.09, 3.5)], crown, SHELL, caps=False)
    m.sweep([(-0.06, 3.26), (0.05, 3.26), (0.05, 3.36), (-0.06, 3.36)], crown, GRAPHITE, caps=False)
    m.sweep([(0.02, 3.235), (0.07, 3.235), (0.07, 3.26), (0.02, 3.26)], crown, WARM, "lamp", caps=False)
    m.box((1.5, AISLE, 3.45), (3.95, 0.09, 0.09), STEEL, "metal", 0.012)
    for x in BAYS[1:5]:
        m.box((x, AISLE, 3.42), (0.034, 2.9, 0.045), STONE, "paint", 0)


def _lookout(m):
    """A small control tower on the crown: somebody up there loves this machine."""
    m.at(3.2, -3.27, 3.5, 22.5)
    m.tube((0, 0, 0), (0, 0, 0.16), 0.2, SHELL, "paint", 8, 0.27)
    m.tube((0, 0, 0.16), (0, 0, 0.2), 0.34, GRAPHITE, "paint", 8)
    m.tube((0, 0, 0.2), (0, 0, 0.42), 0.27, GLOW, "lamp", 8, 0.33)
    m.tube((0, 0, 0.42), (0, 0, 0.5), 0.4, SHELL, "paint", 8, 0.36)
    m.tube((0, 0, 0.5), (0, 0, 0.55), 0.3, GRAPHITE, "paint", 8, 0.22)
    for step in range(8):
        a = math.tau * step / 8
        m.tube((math.cos(a) * 0.275, math.sin(a) * 0.275, 0.2), (math.cos(a) * 0.335, math.sin(a) * 0.335, 0.42), 0.018, SHELL, "paint", 4)
    m.tube((0, 0, 0.55), (0, 0, 0.8), 0.012, STEEL, "metal", 6)
    m.ball((0, 0, 0.82), (0.08, 0.08, 0.08), "ff4a35", "lamp", 8)
    m.at()


def _door(m, x, turn):
    """Where bags change between belt and rack: rollers, a small roof with an arrow, lights."""
    m.box((x, -0.52, BELT - 0.05), (0.62, 0.34, 0.06), STEEL, "metal", 0.01)
    for step in range(4):
        m.tube((x - 0.24, -0.4 - step * 0.075, BELT - 0.018), (x + 0.24, -0.4 - step * 0.075, BELT - 0.018), 0.02, DARK, "rubber", 6)
    for side in (-0.35, 0.35):
        m.box((x + side, 0.45, 0.62), (0.08, 0.07, 1.24), SHELL, "paint", 0.02)
        m.box((x + side, -0.64, 0.74), (0.03, 0.03, 0.56), GLOW, "lamp", 0)
        m.box((x + side, -0.12, 1.22), (0.08, 1.2, 0.08), SHELL, "paint", 0.02)
    m.box((x, -0.02, 1.27), (0.66, 0.8, 0.05), GRAPHITE, "paint", 0.02)
    arrow(m, (x, -0.02, 1.296), 0.62, WHITE, "paint", turn)


def _board(m):
    """The number board on the crown. Its dark field is free for a count, see `tower_number`."""
    for x in (0.75, 2.25):
        m.box((x, -0.66, 3.6), (0.06, 0.1, 0.2), STEEL, "metal", 0.01)
    m.at(1.5, -0.66, 3.78, 0, 0, 40)
    m.box((0, 0, -0.03), (2.0, 0.62, 0.08), SHELL, "paint", 0.03, 2)
    m.box((0, 0, 0.012), (1.88, 0.5, 0.012), DARK, "paint", 0)
    # A suitcase, so that everybody knows what is counted.
    m.box((-0.62, -0.05, 0.022), (0.46, 0.28, 0.014), GLOW, "lamp", 0)
    m.box((-0.62, 0.185, 0.022), (0.22, 0.04, 0.014), GLOW, "lamp", 0)
    for side in (-0.09, 0.09):
        m.box((-0.62 + side, 0.13, 0.022), (0.04, 0.09, 0.014), GLOW, "lamp", 0)
    m.box((-0.62, -0.05, 0.031), (0.46, 0.035, 0.006), DARK, "paint", 0)
    m.box((-0.62, -0.05, 0.034), (0.09, 0.09, 0.006), DARK, "paint", 0)
    m.at()


def tower_number():
    """How many bags fit in, for the board. Same origin as the tower."""
    m = Model("tower_number")
    m.at(1.83, -0.66, 3.78, 0, 0, 40)
    m.place = m.place @ _lift(0.025)
    digits(m, "100", 0.36, GLOW)
    m.at()
    return m


def _lift(height):
    from mathutils import Matrix

    return Matrix.Translation((0, 0, height))


def tower_crane():
    """The mast. The bag hangs over the origin, the mast stands behind it."""
    m = Model("tower_crane")
    m.box((-0.02, 0, 0.29), (0.84, 0.3, 0.1), SHELL, "paint", 0.03, 2)
    m.box((-0.02, 0, 0.345), (0.5, 0.06, 0.012), DARK, "hazard", 0)
    for x in (-0.32, 0.28):
        m.tube((x, -0.08, 0.265), (x, 0.08, 0.265), 0.05, DARK, "rubber", 12)
    for y in (-0.13, 0.13):
        m.box((-0.29, y, 1.86), (0.08, 0.06, 3.06), SHELL, "paint", 0.012)
        m.box((-0.245, y, 1.86), (0.012, 0.03, 3.0), STEEL, "metal", 0)
    for step in range(9):
        m.box((-0.31, 0, 0.55 + step * 0.33), (0.03, 0.22, 0.03), SHELL, "paint", 0)
    m.box((-0.38, 0, 0.62), (0.1, 0.3, 0.46), GRAPHITE, "paint", 0.02)
    m.box((-0.38, 0, 0.87), (0.08, 0.2, 0.05), "4dffa6", "lamp", 0.01)
    # The head runs along the rail in the crown.
    m.box((-0.2, 0, 3.44), (0.5, 0.34, 0.12), SHELL, "paint", 0.03, 2)
    m.box((-0.2, 0, 3.505), (0.3, 0.2, 0.02), GRAPHITE, "paint", 0.006)
    for y in (-0.1, 0.1):
        m.tube((-0.05, y, 3.36), (-0.05, y, 3.46), 0.045, STEEL, "metal", 10)
    m.tube((-0.29, 0, 3.51), (-0.29, 0, 3.62), 0.07, "ffb020", "lamp", 12, 0.05)
    return m


def tower_carriage():
    """The fork. The origin is the underside of the bag it carries."""
    m = Model("tower_carriage")
    m.box((-0.29, 0, 0.07), (0.17, 0.38, 0.28), STONE, "paint", 0.03, 2)
    m.box((-0.2, 0, 0.07), (0.02, 0.24, 0.14), GRAPHITE, "paint", 0)
    m.box((0.02, 0, -0.05), (0.5, 0.44, 0.05), STONE, "paint", 0.015)
    for x in (-0.1, 0.12):
        m.box((x, 0, -0.012), (0.09, 0.52, 0.024), STEEL, "metal", 0.006)
    for y in (-0.225, 0.225):
        m.box((0.02, y, -0.05), (0.44, 0.012, 0.03), GLOW, "lamp", 0)
    return m


def models():
    for build in (tower, tower_number, tower_crane, tower_carriage):
        yield build()
