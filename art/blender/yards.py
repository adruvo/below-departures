"""What stands in the open yards of Dune Gate and Aurora North before money builds there, and beside it.

Every plot has a life of its own until its landmark comes: a dig where the fountain will be, a camp where
the caravan will rest, seedlings where the water garden will grow. Run: see docs/art-bible.md.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from aurora import AMBER, BIRCH, BIRCH_DARK, FROST, ICE, NAVY, ORANGE, SNOW, husky_at  # noqa: E402
from craft import cloth, cushion, flat, lathe  # noqa: E402
from dune import BRASS, CANVAS, CLARET, INDIGO, IVORY, OCHRE, SAND, WALNUT, frond_crown, lantern_at  # noqa: E402
from forms import facets, hoop, rock, rod, triangles  # noqa: E402
from kit import DARK, GRAPHITE, WHITE, Model, export  # noqa: E402

STONE, STONE_DARK, TEAL = "c9ac7c", "a98d62", "2f8f8c"
GOAT = ("efe6d6", "8a5f40", "3f3833")
BULBS = ("ffcf73", "ff8f5a", "7fe0ff", "ffe9b0", "9dffb8")


# Dune Gate

def well():
    """A round well under a beam, the bucket half way up, a trough for whoever has four legs."""
    m = Model("well")
    rng = random.Random(3)
    for level in range(3):
        for step in range(12):
            angle = math.tau * (step + 0.5 * (level % 2)) / 12
            m.at(math.cos(angle) * 0.78, math.sin(angle) * 0.78, 0, math.degrees(angle))
            m.box((0, 0, 0.13 + level * 0.23), (0.27, 0.38, 0.215), rng.choice((STONE, STONE_DARK, "d8bd8c")), "cloth", 0.03)
    m.at()
    m.tube((0, 0, 0.3), (0, 0, 0.34), 0.68, "1f5b60", "glass", 16)
    for y in (-0.86, 0.86):
        m.tube((0, y, 0), (0, y, 1.85), 0.07, WALNUT, "wood", 7)
        m.tube((0.34, y, 0), (0, y, 0.9), 0.04, WALNUT, "wood", 6)
    m.tube((0, -1.05, 1.8), (0, 1.05, 1.8), 0.075, WALNUT, "wood", 8)
    m.tube((0, -0.2, 1.8), (0, 0.2, 1.8), 0.14, "8f6a45", "wood", 10)
    m.tube((0.13, 0, 1.8), (0.13, 0, 0.95), 0.014, IVORY, "cloth", 4)
    lathe(m, [(0.1, 0), (0.16, 0.24), (0.14, 0.24), (0.09, 0.03), (0, 0.03)], "8f6a45", "wood", 10, (0.13, 0, 0.72))
    m.box((1.5, 0, 0.2), (0.5, 1.4, 0.4), STONE, "cloth", 0.05)
    m.box((1.5, 0, 0.405), (0.32, 1.2, 0.02), TEAL, "glass", 0)
    return m


def goat_at(m, x, y, z, coat, turn=0.0, eats=False):
    m.at(x, y, z, turn)
    m.box((0, 0, 0.42), (0.58, 0.26, 0.28), coat, "cloth", 0.09, 2)
    for leg_x in (-0.2, 0.2):
        for leg_y in (-0.08, 0.08):
            m.tube((leg_x, leg_y, 0), (leg_x, leg_y, 0.34), 0.03, coat, "cloth", 6)
            m.tube((leg_x, leg_y, 0), (leg_x, leg_y, 0.05), 0.036, DARK, "cloth", 6)
    head = (0.44, 0, 0.2) if eats else (0.42, 0, 0.72)
    m.tube((0.22, 0, 0.46), (head[0] - 0.04, 0, head[2]), 0.075, coat, "cloth", 8)
    m.box((head[0] + 0.05, 0, head[2]), (0.25, 0.13, 0.14), coat, "cloth", 0.04, 2)
    for side in (-1, 1):
        rod(m, [(head[0], side * 0.04, head[2] + 0.06), (head[0] - 0.08, side * 0.07, head[2] + 0.19), (head[0] - 0.19, side * 0.1, head[2] + 0.2)], 0.02, STONE_DARK, "cloth", 5)
        m.box((head[0] - 0.02, side * 0.1, head[2] + 0.02), (0.05, 0.1, 0.03), coat, "cloth", 0)
    m.tube((head[0] + 0.09, 0, head[2] - 0.06), (head[0] + 0.06, 0, head[2] - 0.19), 0.03, WHITE, "cloth", 5, 0.006)
    m.tube((-0.29, 0, 0.52), (-0.36, 0, 0.64), 0.028, coat, "cloth", 5)
    m.at()


def goats():
    """Three goats. One has found the highest place there is, as they do."""
    m = Model("goats")
    m.box((-0.6, 0.35, 0.22), (0.72, 0.6, 0.44), "a9794a", "wood", 0.02)
    m.box((-0.6, 0.35, 0.6), (0.52, 0.46, 0.32), "b98a58", "wood", 0.02)
    goat_at(m, -0.6, 0.35, 0.76, GOAT[0], -35)
    goat_at(m, 0.35, -0.4, 0, GOAT[1], 160, True)
    goat_at(m, 0.65, 0.6, 0, GOAT[2], -100)
    for x, y in ((-0.05, -0.45), (0.05, -0.3), (-0.12, -0.32)):
        m.ball((x, y, 0.03), (0.2, 0.14, 0.1), "b7a24e", "cloth", 6)
    return m


def awning(m, half, deep, height, colors):
    def roof(u, v):
        x, y = (u - 0.5) * 2 * deep, (v - 0.5) * 2 * half
        return (x, y, height + 0.34 * (1 - u) - 0.1 * math.sin(u * math.pi) + (-0.06 if u > 0.99 else 0))

    cloth(m, roof, 6, 12, colors[0], stripes=colors)
    for y in (-half + 0.08, half - 0.08):
        m.tube((-deep + 0.1, y, 0), (-deep + 0.1, y, height + 0.32), 0.04, WALNUT, "wood", 6)
        m.tube((deep - 0.1, y, 0), (deep - 0.1, y, height), 0.04, WALNUT, "wood", 6)


def spice_stall():
    """Spices in cones, each in a bowl of its own."""
    m = Model("spice_stall")
    awning(m, 1.35, 0.85, 1.85, (CLARET, IVORY))
    m.box((0.2, 0, 0.36), (0.95, 2.3, 0.72), "9a6f48", "wood", 0.02)
    m.box((0.2, 0, 0.74), (1.08, 2.44, 0.05), WALNUT, "wood", 0.01)
    spices = ("c8401f", "e0a020", "7d8f2f", "8a4f2a", "d9762b", "b3243c", "e8c65a", "5f7f5a")
    for index, spice in enumerate(spices):
        x, y = 0.45 - 0.5 * (index % 2), -0.96 + 0.64 * (index // 2)
        lathe(m, [(0.14, 0), (0.22, 0.1), (0.2, 0.1), (0, 0.09)], BRASS, "metal", 10, (x, y, 0.77))
        lathe(m, [(0.2, 0.09), (0.06, 0.28), (0, 0.32)], spice, "cloth", 10, (x, y, 0.77))
    for y, color in ((-0.7, OCHRE), (0.0, TEAL), (0.7, "b3243c")):
        cushion(m, (-1.02, y * 0.9, 0.2), (0.4, 0.5, 0.4), color)
    lantern_at(m, 0.55, -1.1, 1.3, 1.0)
    lantern_at(m, 0.55, 1.1, 1.3, 1.0)
    return m


def lamp_stall():
    """Lamps and pots in every blue there is."""
    m = Model("lamp_stall")
    awning(m, 1.35, 0.85, 1.85, (INDIGO, IVORY))
    for level, (x, high) in enumerate(((0.45, 0.34), (0.05, 0.68), (-0.35, 1.02))):
        m.box((x, 0, high / 2), (0.4, 2.4, high), "9a6f48", "wood", 0.015)
        for index in range(5):
            y = -0.96 + index * 0.48
            tone = ("2f8f8c", "3a6ea8", "d98a3a", "4fb0ae", "e8dcc4")[(index + level * 2) % 5]
            size = 0.85 + 0.25 * ((index * 7 + level * 3) % 3) / 2
            lathe(m, [(0.08 * size, 0), (0.15 * size, 0.12 * size), (0.13 * size, 0.24 * size), (0.06 * size, 0.3 * size), (0.09 * size, 0.36 * size), (0, 0.35 * size)], tone, "paint", 10, (x, y, high))
    for index in range(4):
        lantern_at(m, 0.6, -0.96 + index * 0.64, 1.2 + 0.12 * (index % 2), 0.85)
    return m


def dig():
    """Somebody found an old star of tiles under the sand. One day water will run there."""
    m = Model("dig")
    m.box((0, 0, 0.012), (5.6, 4.6, 0.024), "8d6a43", "cloth", 0)
    points = []
    for step in range(16):
        reach = 1.75 if step % 2 == 0 else 1.32
        angle = math.tau * step / 16
        points.append((math.cos(angle) * reach, math.sin(angle) * reach, 0.05))
    m.face(points, "e8dcc4", "paint")
    for step in range(8):
        a = math.tau * step / 8
        inner, wide = 0.55, math.tau / 32
        # Two tiles are still missing, one lies beside.
        if step not in (2, 5):
            m.face([(math.cos(a - wide) * inner, math.sin(a - wide) * inner, 0.062), (math.cos(a) * 1.5, math.sin(a) * 1.5, 0.062), (math.cos(a + wide) * inner, math.sin(a + wide) * inner, 0.062)], TEAL if step % 2 else "3a6ea8", "paint")
    m.tube((0, 0, 0.05), (0, 0, 0.075), 0.42, OCHRE, "paint", 8)
    rng = random.Random(8)
    for x, y, long in ((-2.5, 2.0, 1.7), (2.55, -1.9, 1.5), (-2.3, -2.1, 1.3), (1.3, 1.75, 1.5)):
        m.ball((x, y, 0), (long, long * 0.72, 0.62), rng.choice((SAND, "b98f5c", "c49a66")), "cloth", 9)
    for y in (-2.45, 2.45):
        for x in (-2.95, 0.0, 2.95):
            m.tube((x, y, 0), (x, y, 0.55), 0.03, WALNUT, "wood", 5)
        m.tube((-2.95, y, 0.48), (2.95, y, 0.48), 0.012, WHITE, "cloth", 4)
    for x in (-2.95, 2.95):
        m.tube((x, -2.45, 0.48), (x, 2.45, 0.48), 0.012, WHITE, "cloth", 4)
    # A column that lies down, a jar that waits, a sieve, a spade.
    m.tube((-2.3, 0.7, 0.2), (-1.5, -0.8, 0.2), 0.2, IVORY, "cloth", 12)
    m.tube((-2.36, 0.81, 0.2), (-2.28, 0.66, 0.2), 0.27, IVORY, "cloth", 12)
    lathe(m, [(0.05, 0), (0.2, 0.25), (0.17, 0.46), (0.08, 0.56), (0.11, 0.62), (0, 0.6)], "b5673c", "cloth", 12, (2.2, 0.6, 0.02))
    m.box((2.1, -0.75, 0.62), (0.9, 0.62, 0.1), WALNUT, "wood", 0.01)
    m.box((2.1, -0.75, 0.63), (0.76, 0.48, 0.02), GRAPHITE, "metal", 0)
    for x in (1.72, 2.48):
        for y in (-1.0, -0.5):
            m.tube((x, y, 0), (x, y, 0.6), 0.025, WALNUT, "wood", 5)
    m.tube((-0.9, 1.9, 0.3), (-0.55, 1.95, 1.25), 0.025, WALNUT, "wood", 5)
    m.box((-0.98, 1.89, 0.2), (0.05, 0.24, 0.32), "8b949c", "metal", 0.01)
    return m


def camp_fire():
    """A fire between stones with a kettle over it, sticks for later and carpets to sit on."""
    m = Model("camp_fire")
    rng = random.Random(6)
    for step in range(9):
        angle = math.tau * step / 9
        m.ball((math.cos(angle) * 0.46, math.sin(angle) * 0.46, 0.06), (0.25, 0.2, 0.2), rng.choice((STONE_DARK, "8d7f6c")), "cloth", 6)
    for step in range(5):
        angle = math.tau * step / 5
        m.tube((math.cos(angle) * 0.32, math.sin(angle) * 0.32, 0.03), (0, 0, 0.26), 0.045, "5a3b26", "wood", 6)
    for x, y, tall, color in ((0, 0, 0.62, "ff9a3c"), (0.1, 0.06, 0.42, "ffd36b"), (-0.1, -0.05, 0.38, "ff7a2c")):
        m.tube((x, y, 0.08), (x * 0.4, y * 0.4, tall), 0.13, color, "lamp", 6, 0.004)
    for x in (-0.7, 0.7):
        m.tube((x, 0, 0), (x * 0.16, 0, 1.3), 0.026, WALNUT, "wood", 5)
    m.tube((0, 0.62, 0), (0, 0.08, 1.3), 0.026, WALNUT, "wood", 5)
    m.tube((0, 0, 1.24), (0, 0, 0.98), 0.01, GRAPHITE, "metal", 4)
    lathe(m, [(0.08, 0), (0.15, 0.08), (0.13, 0.2), (0.05, 0.26), (0, 0.29)], GRAPHITE, "metal", 10, (0, 0, 0.72))
    for x, y, turn, color in ((1.7, 0.2, 90, CLARET), (-1.65, 0.5, 80, INDIGO), (0.1, -1.7, 5, OCHRE)):
        m.at(x, y, 0, turn)
        m.box((0, 0, 0.015), (1.5, 0.95, 0.03), color, "cloth", 0)
        flat(m, 0, 0, 0.034, 1.25, 0.7, IVORY)
        flat(m, 0, 0, 0.038, 1.12, 0.57, color)
        cushion(m, (0.42, 0.1, 0.13), (0.45, 0.42, 0.24), OCHRE if color != OCHRE else TEAL)
    m.at()
    return m


def date_nursery():
    """Seedlings in rows between low walls of clay, a wheel lifts the water for them."""
    m = Model("date_nursery")
    m.box((0, 0, 0.03), (7.0, 4.4, 0.06), "7c5a3a", "cloth", 0.02)
    for y in (-2.25, 2.25):
        m.box((0, y, 0.12), (7.3, 0.2, 0.26), STONE, "cloth", 0.04)
    for x in (-3.55, 3.55):
        m.box((x, 0, 0.12), (0.2, 4.7, 0.26), STONE, "cloth", 0.04)
    for y in (-0.75, 0.75):
        m.box((0, y, 0.068), (6.8, 0.26, 0.02), TEAL, "glass", 0)
    for row in range(3):
        for column in range(6):
            x, y = -2.9 + column * 1.16, -1.5 + row * 1.5
            m.ball((x, y, 0.05), (0.5, 0.5, 0.2), "8d6a43", "cloth", 7)
            tall = 0.24 + 0.14 * ((row * 5 + column * 3) % 4) / 3
            m.tube((x, y, 0.1), (x, y, 0.1 + tall), 0.05, "8f6a45", "wood", 5)
            frond_crown(m, x, y, 0.1 + tall, 0.42 + tall * 0.4, 5, row * 7 + column)
    hoop(m, (4.35, 0, 0.72), 0.7, 0.05, "8f6a45", "wood", "y", 16, 5)
    for step in range(8):
        a = math.tau * step / 8
        m.tube((4.35, 0, 0.72), (4.35 + math.cos(a) * 0.7, 0, 0.72 + math.sin(a) * 0.7), 0.025, WALNUT, "wood", 5)
        m.box((4.35 + math.cos(a) * 0.78, 0, 0.72 + math.sin(a) * 0.78), (0.16, 0.28, 0.16), "b5673c", "cloth", 0.02)
    for y in (-0.3, 0.3):
        m.tube((4.0, y, 0), (4.35, y, 0.8), 0.045, WALNUT, "wood", 6)
        m.tube((4.7, y, 0), (4.35, y, 0.8), 0.045, WALNUT, "wood", 6)
    return m


def bunting():
    """Two poles, four fields apart, and a line of little flags between them."""
    m = Model("bunting")
    for x in (-2.0, 2.0):
        m.ball((x, 0, 0), (0.4, 0.4, 0.2), STONE_DARK, "cloth", 7)
        m.tube((x, 0, 0), (x, 0, 2.5), 0.045, WALNUT, "wood", 6)
        m.ball((x, 0, 2.54), (0.14, 0.14, 0.14), BRASS, "metal", 7)
    line = [(-2.0 + 0.25 * step, 0, 2.42 - 0.42 * (1 - (step / 8 - 1) ** 2)) for step in range(17)]
    for a, b in zip(line, line[1:]):
        m.tube(a, b, 0.012, IVORY, "cloth", 4)
    for index in range(15):
        x, _, z = line[index + 1]
        color = (CLARET, IVORY, TEAL, OCHRE, INDIGO)[index % 5]
        for side in (-1, 1):
            corners = [(x - 0.1, side * 0.004, z), (x + 0.1, side * 0.004, z), (x, side * 0.004, z - 0.27)]
            m.face(corners if side < 0 else corners[::-1], color, "cloth")
    return m


def bread_oven():
    """A dome of clay with bread on a stone in front of it."""
    m = Model("bread_oven")
    lathe(m, [(0.78, 0), (0.8, 0.3), (0.66, 0.66), (0.36, 0.92), (0.16, 1.0), (0.16, 1.16), (0.11, 1.16), (0, 1.0)], "b98a5e", "cloth", 14)
    m.tube((0.62, 0, 0.34), (0.8, 0, 0.32), 0.27, "4a3324", "cloth", 12)
    m.tube((0.72, 0, 0.27), (0.806, 0, 0.27), 0.17, "ff9a3c", "lamp", 10)
    m.box((1.35, 0, 0.28), (0.6, 1.3, 0.56), STONE, "cloth", 0.05)
    for y, z in ((-0.4, 0), (0.0, 0), (0.4, 0), (-0.38, 0.05), (0.02, 0.05), (-0.36, 0.1)):
        m.tube((1.35, y, 0.565 + z), (1.35, y, 0.605 + z), 0.19, "d9a45c" if z else "c98f48", "cloth", 9)
    m.tube((0.9, 0.95, 0), (1.05, 0.75, 1.5), 0.024, WALNUT, "wood", 5)
    m.box((1.07, 0.72, 1.6), (0.04, 0.26, 0.3), WALNUT, "wood", 0.01)
    for index in range(7):
        m.tube((-0.7 + 0.17 * (index % 4) + 0.08 * (index // 4), 0.9, 0.09 + 0.15 * (index // 4)), (-0.7 + 0.17 * (index % 4) + 0.08 * (index // 4), 1.5, 0.09 + 0.15 * (index // 4)), 0.075, "6f4a30", "wood", 6)
    return m


# Aurora North

def snow_figure(m, x, y, size, turn=0.0, scarf=ORANGE, hat=NAVY):
    m.at(x, y, 0, turn)
    for z, wide in ((0.3, 0.78), (0.8, 0.58), (1.18, 0.42)):
        m.ball((0, 0, z * size), (wide * size, wide * size, wide * 0.92 * size), SNOW, "cloth", 12)
    m.tube((0.17 * size, 0, 1.2 * size), (0.46 * size, 0, 1.16 * size), 0.045 * size, ORANGE, "cloth", 7, 0.006)
    for side in (-1, 1):
        m.ball((0.18 * size, side * 0.08 * size, 1.28 * size), (0.05 * size,) * 3, DARK, "cloth", 6)
        rod(m, [(0, side * 0.24 * size, 0.88 * size), (0.08 * size, side * 0.52 * size, 1.06 * size), (0.16 * size, side * 0.66 * size, 1.24 * size)], 0.018 * size, "5a3b26", "wood", 5)
    for z in (0.68, 0.82, 0.96):
        m.ball((0.275 * size, 0, z * size), (0.05 * size,) * 3, DARK, "cloth", 6)
    hoop(m, (0, 0, 1.02 * size), 0.19 * size, 0.055 * size, scarf, "cloth", "z", 14, 6)
    m.box((0.2 * size, 0.12 * size, 0.88 * size), (0.05 * size, 0.12 * size, 0.3 * size), scarf, "cloth", 0.01)
    m.tube((0, 0, 1.33 * size), (0, 0, 1.52 * size), 0.17 * size, hat, "cloth", 10, 0.13 * size)
    m.ball((0, 0, 1.56 * size), (0.13 * size,) * 3, WHITE, "cloth", 7)
    m.at()


def snow_family():
    """Father, mother, child and a dog of snow. The child got the biggest carrot."""
    m = Model("snow_family")
    snow_figure(m, 0, 0.62, 1.25, -10)
    snow_figure(m, 0.12, -0.5, 1.08, 8, "2f8f8c", "b3243c")
    snow_figure(m, 0.75, 0.1, 0.62, 0, "ffc21f", ORANGE)
    for x, y, z, wide in ((0.55, -1.25, 0.22, 0.5), (0.82, -1.25, 0.42, 0.32)):
        m.ball((x, y, z), (wide, wide * 0.8, wide * 0.8), SNOW, "cloth", 9)
    for y in (-1.37, -1.13):
        m.ball((0.78, y, 0.58), (0.1, 0.07, 0.18), "5a3b26", "cloth", 6)
    m.ball((0.99, -1.25, 0.43), (0.07, 0.07, 0.07), DARK, "cloth", 6)
    return m


def snow_fort():
    """Two walls with teeth and a heap of snowballs behind each."""
    m = Model("snow_fort")
    for side, color in ((-1, ORANGE), (1, "2f8f8c")):
        for step in range(7):
            angle = math.radians(-54 + step * 18)
            x, y = side * (3.3 - math.cos(angle) * 1.5), math.sin(angle) * 1.5
            m.at(x, y, 0, math.degrees(math.atan2(y, -side * math.cos(angle))))
            tall = 0.78 if step % 2 == 0 else 0.56
            m.box((0, 0, tall / 2), (0.36, 0.5, tall), SNOW if step % 2 else ICE, "cloth", 0.06, 2)
            m.at()
        for index, (x, y, z) in enumerate(((0, 0, 0.1), (0.19, 0.04, 0.1), (0.08, 0.19, 0.1), (0.09, 0.07, 0.25))):
            m.ball((side * (2.9 + x), -0.2 + y, z), (0.2, 0.2, 0.2), WHITE, "cloth", 7)
        m.tube((side * 3.3, 0.5, 0), (side * 3.3, 0.5, 1.5), 0.028, BIRCH_DARK, "wood", 5)
        m.box((side * 3.3 + 0.24, 0.5, 1.32), (0.46, 0.022, 0.3), color, "cloth", 0)
    for x, y in ((0.4, 0.5), (-0.7, -0.4), (0.2, -0.9), (-0.3, 0.9)):
        m.ball((x, y, 0.04), (0.17, 0.17, 0.12), WHITE, "cloth", 6)
    return m


def igloo():
    """Blocks of snow laid in a spiral, somebody has put the light on inside."""
    m = Model("igloo")
    levels, radius = 5, 1.55
    for level in range(levels):
        low, high = math.radians(level * 17), math.radians(level * 17 + 16.2)
        count = max(5, round(15 * math.cos(low)))
        for step in range(count):
            a = math.tau * (step + 0.5 * (level % 2)) / count
            wide = math.tau / count * 0.485
            if level < 2 and abs((math.degrees(a) + 180) % 360 - 180) < 20:
                continue
            corners = []
            for reach in (radius, radius - 0.2):
                for angle, lift in ((a - wide, low), (a + wide, low), (a + wide, high), (a - wide, high)):
                    corners.append((math.cos(angle) * math.cos(lift) * reach, math.sin(angle) * math.cos(lift) * reach, math.sin(lift) * reach * 1.02))
            color = (SNOW, ICE, "e9f3f9")[(step * 3 + level) % 3]
            facets(m, [[corners[i] for i in side] for side in ((0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0))], color, "cloth")
    m.tube((0, 0, 1.46), (0, 0, 1.6), 0.36, SNOW, "cloth", 8)
    for step in range(7):
        a = math.pi * step / 6
        m.at(1.75, 0, 0)
        y, z = math.cos(a) * 0.56, math.sin(a) * 0.72
        m.box((0, y, z + 0.08), (0.75, 0.3, 0.3), (SNOW, ICE)[step % 2], "cloth", 0.05)
        m.at()
    m.tube((1.45, 0, 0.32), (1.5, 0, 0.32), 0.42, AMBER, "lamp", 12)
    m.tube((2.45, -0.75, 0), (2.45, -0.75, 0.72), 0.03, BIRCH_DARK, "wood", 5)
    m.ball((2.45, -0.75, 0.8), (0.2, 0.2, 0.24), AMBER, "lamp", 8)
    m.box((2.2, 0.85, 0.42), (0.04, 0.24, 0.84), ORANGE, "paint", 0.02)
    m.box((2.2, 1.12, 0.42), (0.04, 0.12, 0.84), BIRCH, "wood", 0.02)
    return m


def ice_rink():
    """A pond that was swept, 10 fields long, with a bank of snow around it and lines of blades in the ice."""
    m = Model("ice_rink")
    rng = random.Random(12)
    half, deep, count = 5.0, 1.95, 40

    def rim(angle, more=0.0):
        wave = 1.0 + 0.03 * math.sin(angle * 3 + 1) + 0.02 * math.sin(angle * 7)
        return (math.cos(angle) * (half + more) * wave, math.sin(angle) * (deep + more) * wave)

    outer = [rim(math.tau * step / count, 0.1) for step in range(count)]
    for share, height, color in ((1.0, 0.02, "7fb9d6"), (0.86, 0.024, "93c8e0"), (0.55, 0.028, "a9d6e8")):
        m.face([(x * share, y * share, height) for x, y in outer], color, "glass")
    for index in range(26):
        angle, reach, turn = rng.uniform(0, math.tau), rng.uniform(0.35, 0.85), rng.uniform(0.25, 0.7)
        previous = None
        for step in range(5):
            here = angle + turn * step / 4
            x, y = math.cos(here) * half * reach, math.sin(here) * deep * reach
            if previous:
                px, py = previous
                across = (-(y - py), x - px)
                size = math.hypot(*across) or 1.0
                ox, oy = across[0] / size * 0.022, across[1] / size * 0.022
                m.face([(px - ox, py - oy, 0.032), (x - ox, y - oy, 0.032), (x + ox, y + oy, 0.032), (px + ox, py + oy, 0.032)], "e2f3fa", "cloth")
            previous = (x, y)
    for step in range(count):
        angle = math.tau * step / count
        # Open towards the hut, where one steps on the ice.
        if abs((math.degrees(angle) + 180) % 360 - 180) < 14:
            continue
        x, y = rim(angle, 0.38)
        long = 0.95 * rng.uniform(0.85, 1.15)
        m.ball((x, y, 0.0), (long, 0.62 * rng.uniform(0.9, 1.2), 0.42 * rng.uniform(0.8, 1.25)), SNOW, "cloth", 8)
    for y in (-0.9, 0.9):
        m.tube((5.5, y, 0), (5.5, y, 1.0), 0.05, BIRCH_DARK, "wood", 6)
        m.box((5.5, y, 1.02), (0.16, 0.16, 0.1), ORANGE, "paint", 0.02)
    return m


def cocoa_hut():
    """An orange hut on skis that sells one thing, hot, with steam."""
    m = Model("cocoa_hut")
    for y in (-0.62, 0.62):
        m.box((0, y, 0.06), (2.1, 0.14, 0.08), BIRCH_DARK, "wood", 0.02)
        m.tube((1.05, y, 0.07), (1.3, y, 0.26), 0.05, BIRCH_DARK, "wood", 6)
    m.box((0, 0, 0.62), (1.5, 1.7, 1.0), ORANGE, "paint", 0.05, 2)
    m.box((-0.72, 0, 1.45), (0.08, 1.7, 0.8), ORANGE, "paint", 0.02)
    for y in (-0.81, 0.81):
        m.box((0, y, 1.45), (1.5, 0.08, 0.8), ORANGE, "paint", 0.02)
    m.box((-0.66, 0, 1.45), (0.04, 1.5, 0.7), AMBER, "lamp", 0)
    m.box((0.78, 0, 1.12), (0.42, 1.8, 0.07), BIRCH, "wood", 0.02)
    for x, z, tilt in ((-0.02, 1.98, 0),):
        m.box((x, 0, z), (1.95, 2.05, 0.12), WHITE, "paint", 0.03)
        m.ball((x, 0, z + 0.05), (2.0, 2.1, 0.42), SNOW, "cloth", 12)
    for index in range(7):
        m.ball((0.95, -0.9 + index * 0.3, 1.9), (0.1, 0.1, 0.1), BULBS[index % 5], "lamp", 6)
    lathe(m, [(0.16, 0), (0.2, 0.05), (0.2, 0.28), (0.13, 0.34), (0, 0.36)], "b9c2c9", "metal", 12, (0.76, -0.45, 1.16))
    for y in (0.05, 0.27, 0.49):
        m.tube((0.84, y, 1.16), (0.84, y, 1.29), 0.055, (WHITE, "2f8f8c", ORANGE)[round(y * 4.5) % 3], "paint", 8)
    # The sign: a mug as big as a child.
    m.tube((-0.1, 0, 2.2), (-0.1, 0, 2.62), 0.24, WHITE, "paint", 14)
    m.tube((-0.1, 0, 2.6), (-0.1, 0, 2.635), 0.2, "6a3d22", "paint", 14)
    hoop(m, (-0.1, 0.3, 2.42), 0.11, 0.035, WHITE, "paint", "x", 12, 6)
    return m


def light_line(name="light_line", foot=SNOW):
    """Two poles, four fields apart, and warm bulbs between them."""
    m = Model(name)
    for x in (-2.0, 2.0):
        m.ball((x, 0, 0), (0.75, 0.7, 0.34) if foot == SNOW else (0.4, 0.4, 0.24), foot, "cloth", 8)
        m.tube((x, 0, 0), (x, 0, 2.5), 0.05, BIRCH_DARK, "wood", 6)
        m.box((x, 0, 2.5), (0.12, 0.5, 0.07), BIRCH_DARK, "wood", 0.01)
    line = [(-2.0 + 0.25 * step, 0, 2.44 - 0.5 * (1 - (step / 8 - 1) ** 2)) for step in range(17)]
    for a, b in zip(line, line[1:]):
        m.tube(a, b, 0.014, DARK, "cloth", 4)
    for index in range(1, 16, 2):
        x, _, z = line[index]
        m.tube((x, 0, z), (x, 0, z - 0.07), 0.028, DARK, "cloth", 5)
        m.ball((x, 0, z - 0.13), (0.14, 0.14, 0.16), BULBS[(index // 2) % 5], "lamp", 7)
    return m


def bar_lights():
    """The same by the sea, in two pots of sand."""
    return light_line("bar_lights", "c98f5a")


def ice_goose():
    """The goose of Puddleton, cut out of one block of ice by somebody who misses it."""
    m = Model("ice_goose")
    m.box((0, 0, 0.3), (1.5, 1.1, 0.6), FROST, "glass", 0.06)
    m.box((0, 0, 0.62), (1.7, 1.3, 0.1), SNOW, "cloth", 0.04)
    m.ball((-0.08, 0, 1.12), (1.25, 0.74, 0.72), "a9dcef", "glass", 12)
    m.tube((-0.55, 0, 1.2), (-0.95, 0, 1.5), 0.2, "a9dcef", "glass", 8, 0.04)
    rod(m, [(0.36, 0, 1.24), (0.56, 0, 1.62), (0.52, 0, 2.08)], 0.12, "a9dcef", "glass", 9)
    m.ball((0.58, 0, 2.2), (0.36, 0.28, 0.28), "c4ebf7", "glass", 10)
    m.tube((0.7, 0, 2.19), (0.98, 0, 2.14), 0.08, "8fd0ea", "glass", 7, 0.03)
    for side in (-1, 1):
        m.ball((-0.12, side * 0.36, 1.18), (0.86, 0.14, 0.46), "c4ebf7", "glass", 9)
        m.tube((0.05, side * 0.18, 0.66), (0.02, side * 0.18, 0.88), 0.06, "8fd0ea", "glass", 6)
    for x, y in ((0.95, 0.6), (-0.9, -0.62), (0.7, -0.8)):
        rock(m, (x, y, 0), (0.34, 0.3, 0.22), FROST, "glass", random.Random(x * 9), 5, 2)
    return m


def fishing_hole():
    """A stool, a rod, a bucket and all the time in the world."""
    m = Model("fishing_hole")
    m.tube((0, 0, 0), (0, 0, 0.03), 1.0, "a9d6e8", "glass", 16)
    m.tube((0, 0, 0.02), (0, 0, 0.04), 0.3, "123b50", "glass", 12)
    hoop(m, (0, 0, 0.05), 0.36, 0.07, SNOW, "cloth", "z", 14, 6)
    m.box((-1.05, 0, 0.3), (0.4, 0.4, 0.07), BIRCH, "wood", 0.02)
    for x in (-1.18, -0.92):
        for y in (-0.13, 0.13):
            m.tube((x, y, 0), (x, y, 0.28), 0.025, BIRCH_DARK, "wood", 5)
    m.tube((-0.75, 0.0, 0.15), (0.0, 0.0, 0.95), 0.02, BIRCH_DARK, "wood", 5, 0.008)
    m.tube((0, 0, 0.95), (0, 0, 0.04), 0.006, WHITE, "cloth", 4)
    lathe(m, [(0.14, 0), (0.19, 0.32), (0.17, 0.32), (0.12, 0.04), (0, 0.04)], ORANGE, "paint", 10, (-0.9, 0.62, 0))
    for index, (x, y) in enumerate(((-0.35, 0.8), (-0.1, 0.95), (0.18, 0.86))):
        m.ball((x, y, 0.06), (0.3, 0.1, 0.09), ("8fa7b5", "c9836a", "8fa7b5")[index], "paint", 8)
        m.box((x - 0.17, y, 0.06), (0.09, 0.02, 0.12), "6f8796", "paint", 0)
    husky_at(m, 0.95, -0.75, 0, "56616d", 140, True)
    return m


def models():
    for build in (
        well, goats, spice_stall, lamp_stall, dig, camp_fire, date_nursery, bunting, bread_oven,
        snow_family, snow_fort, igloo, ice_rink, cocoa_hut, light_line, bar_lights, ice_goose, fishing_hole,
    ):
        yield build()


if __name__ == "__main__":
    export("yards", triangles(list(models())))
