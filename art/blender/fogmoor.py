"""Fogmoor International: the pride of 1964 on a moor that nobody has ever seen from the air.
Concrete with the marks of its boards, teak, brass, mustard and bottle green, warm globes of light.

Walls are modules of four tiles, five high, with the room at +x, like those in airport.py.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bmesh  # noqa: E402
from kit import DARK, GRAPHITE, STEEL, WHITE, YELLOW, Model, export, line  # noqa: E402
from craft import arch, around, cloth, cushion, flat, front, lathe, prism  # noqa: E402

CONCRETE = ("b0a68f", "a59b84", "b9af98", "9c927c", "aca28b")
LEDGE, DEEP = "c6bca4", "746b5a"
TEAK, DARK_TEAK, PALE_TEAK = "9a5c30", "5c3820", "b87a45"
BRASS, IRON = "cf9f3c", "23262b"
# Duller than the yellow, green and orange of the flights: the bags are the color of the hall.
MUSTARD, BOTTLE, CREAM, RUST = "b8934a", "47584e", "e6dcc6", "9a5d44"
GLOBE, SODIUM = "ffe3ae", "ffb64a"
GLASS = "0d1a26"
HEATHER, PEAT, MOSS = "8a4f86", "4a3626", "6f7440"
GRANITE = ("8d8f8c", "7c7f7d", "9b9c96")


def blob(m, center, size, color, rng, mat="cloth", rough=0.12, blocky=1.0, detail=2):
    """A stone, a bush or a sheep: a ball that was pushed around. `blocky` below 1 gives corners."""
    part = bmesh.new()
    bmesh.ops.create_icosphere(part, subdivisions=detail, radius=1.0)
    for vert in part.verts:
        for axis in range(3):
            value = vert.co[axis]
            shaped = math.copysign(abs(value) ** blocky, value)
            vert.co[axis] = center[axis] + shaped * size[axis] / 2 * (1 + rng.uniform(-rough, rough))
    m._add(part, color, mat)


def globe(m, at, size, cap=True):
    m.ball(at, (size, size, size), GLOBE, "lamp", 12)
    if cap:
        m.tube((at[0], at[1], at[2] + size * 0.42), (at[0], at[1], at[2] + size * 0.6), size * 0.24, BRASS, "metal", 10, size * 0.14)


# The hall


def wall(kind):
    m = Model(f"wall_{kind}")
    rng = random.Random(kind)
    m.box((-0.1, 0, 2.5), (0.2, 4.0, 5.0), CONCRETE[1], "cloth", 0)
    # The boards of the formwork, printed into the concrete.
    for step in range(11):
        wide = 4.0 / 11
        deep = rng.choice((0.02, 0.035, 0.05))
        m.box((deep / 2, -2.0 + (step + 0.5) * wide, 2.85), (deep, wide - 0.02, 3.6), rng.choice(CONCRETE), "cloth", 0)
    # Glazed mosaic up to the hip, a brass line above.
    m.box((0.03, 0, 0.55), (0.06, 4.0, 1.0), "35443c", "shell", 0)
    for row in range(3):
        for step in range(12):
            shade = (BOTTLE, "4d6155", BOTTLE, "56695d")[(row * 5 + step * 3) % 4]
            m.box((0.065, -2.0 + (step + 0.5) / 3, 0.22 + row * 0.32), (0.014, 0.315, 0.3), shade, "shell", 0)
    m.box((0.07, 0, 1.08), (0.1, 4.0, 0.06), BRASS, "metal", 0)
    m.box((0.06, 0, 0.04), (0.1, 4.0, 0.08), IRON, "paint", 0)
    # Ribs that grow out into the vault above, which the picture leaves out.
    for y in (-1.94, 1.94):
        rib = [(0.0, 0.0), (0.12, 0.0), (0.14, 2.6), (0.22, 3.6), (0.4, 4.4), (0.66, 5.0), (0.0, 5.0)]
        m.at(0, y, 0, 90)
        m.sweep([(-a, b) for a, b in rib], line((-0.06, 0, 0), (0.06, 0, 0)), LEDGE, "cloth")
        m.at()
    m.box((0.16, 0, 4.86), (0.32, 3.8, 0.28), LEDGE, "cloth", 0.03)
    m.box((0.2, 0, 4.69), (0.18, 3.7, 0.06), GLOBE, "lamp", 0)
    if kind == "vault":
        for y in (-0.93, 0.93):
            opening = arch(0.68, 2.0, 1.5, 8, 1.15)
            prism(m, opening, 0.0, 0.07, MUSTARD if y < 0 else RUST, "cloth", y)
            around(m, opening, 0.15, 0.02, 0.2, LEDGE, "cloth", y)
            m.box((0.12, y, 1.2), (0.2, 1.5, 0.08), LEDGE, "cloth", 0.02)
            globe(m, (0.2, y, 2.55), 0.34)
            m.tube((0.02, y, 2.78), (0.2, y, 2.78), 0.022, BRASS, "metal", 6)
    elif kind == "window":
        m.box((0.05, 0, 2.95), (0.1, 3.4, 2.1), DARK_TEAK, "wood", 0.02)
        m.box((0.095, 0, 2.95), (0.02, 3.2, 1.9), "cfe0df", "lamp", 0)
        for y in (-1.6, -0.8, 0.0, 0.8, 1.6):
            m.box((0.13, y, 2.95), (0.08, 0.07, 1.96), TEAK, "wood", 0)
        for z in (2.0, 3.42, 3.9):
            m.box((0.13, 0, z), (0.07, 3.26, 0.06), TEAK, "wood", 0)
        m.box((0.19, 0, 1.86), (0.3, 3.5, 0.09), PALE_TEAK, "wood", 0.015)
        for step in range(8):
            y = -1.45 + step * 0.41
            m.tube((0.2, y, 1.9), (0.2, y, 2.04), 0.09, (MUSTARD, CREAM, RUST)[step % 3], "shell", 9, 0.11)
            blob(m, (0.2, y, 2.16), (0.24, 0.28, 0.28), ("4b7a3a", "5d8a44")[step % 2], rng, rough=0.2, detail=1)
    elif kind == "mural":
        # Composition number four, by an artist who was never paid.
        m.box((0.05, 0, 2.85), (0.09, 3.36, 2.5), CREAM, "cloth", 0.015)
        paints = (MUSTARD, BOTTLE, RUST, "66797a", CREAM)
        for column in range(4):
            for row in range(3):
                y, z = -1.2 + column * 0.8, 2.05 + row * 0.8
                under, over = paints[(column * 2 + row * 3) % 5], paints[(column * 2 + row * 3 + 2) % 5]
                m.box((0.1, y, z), (0.03, 0.76, 0.76), under, "shell", 0)
                shape = (column + row * 2) % 4
                if shape == 0:
                    m.tube((0.1, y, z), (0.15, y, z), 0.3, over, "shell", 20)
                    m.tube((0.14, y, z), (0.17, y, z), 0.13, under, "shell", 14)
                elif shape == 3:
                    m.at(0, y - 0.37, z - 0.37)
                    prism(m, [(0, 0), (0.74, 0), (0, 0.74)], 0.1, 0.15, over, "shell")
                    m.at()
                else:
                    turn = math.pi * (shape - 1)
                    half = [(math.cos(turn + math.pi * s / 10) * 0.36, z + math.sin(turn + math.pi * s / 10) * 0.36) for s in range(11)]
                    prism(m, half, 0.1, 0.15, over, "shell", y)
                    m.tube((0.1, y, z), (0.17, y, z), 0.12, over if shape == 1 else under, "shell", 12)
    elif kind == "clocks":
        m.box((0.04, 0, 2.95), (0.08, 3.4, 2.0), DARK_TEAK, "wood", 0.01)
        for step in range(17):
            m.box((0.1, -1.6 + step * 0.2, 2.95), (0.06, 0.13, 1.96), (TEAK, PALE_TEAK, TEAK)[step % 3], "wood", 0)
        for index, y in enumerate((-1.2, -0.4, 0.4, 1.2)):
            m.tube((0.12, y, 3.15), (0.19, y, 3.15), 0.34, BRASS, "metal", 24)
            m.tube((0.18, y, 3.15), (0.2, y, 3.15), 0.29, "fff4d8", "lamp", 24)
            for turn, reach in ((index * 77 + 20, 0.2), (index * 131 + 60, 0.26)):
                m.at(0.21, y, 3.15, 0, 0, turn)
                m.box((0, 0, reach / 2), (0.012, 0.035, reach), DARK, "paint", 0)
                m.at()
            m.box((0.15, y, 2.62), (0.04, 0.5, 0.13), BRASS, "metal", 0)
    elif kind == "globes":
        for step in range(9):
            m.at(0.06, -1.6 + step * 0.4, 2.2, 0, 0, 24 if step % 2 else -24)
            m.box((0, 0, 0), (0.05, 0.1, 1.9), PALE_TEAK if step % 2 else TEAK, "wood", 0)
        m.at()
        m.box((0.08, 0, 1.24), (0.12, 3.6, 0.1), DARK_TEAK, "wood", 0)
        m.box((0.08, 0, 3.12), (0.12, 3.6, 0.1), DARK_TEAK, "wood", 0)
        for y in (-1.5, -0.75, 0.0, 0.75, 1.5):
            m.tube((0.05, y, 3.42), (0.36, y, 3.42), 0.028, BRASS, "metal", 7)
            m.tube((0.05, y, 3.42), (0.09, y, 3.42), 0.1, BRASS, "metal", 12)
            globe(m, (0.36, y, 3.68), 0.42, False)
            m.tube((0.36, y, 3.4), (0.36, y, 3.52), 0.1, BRASS, "metal", 10, 0.13)
    elif kind == "flaps":
        # The board that rattles.
        m.box((0.16, 0, 2.95), (0.34, 3.7, 2.86), IRON, "paint", 0.04)
        m.box((0.34, 0, 4.17), (0.03, 3.5, 0.34), MUSTARD, "paint", 0)
        m.at(0.36, -1.45, 4.17)
        prism(m, [(-0.16, -0.03), (0.02, -0.03), (0.12, -0.13), (0.16, -0.13), (0.1, 0.0), (0.16, 0.13), (0.12, 0.13), (0.02, 0.03), (-0.16, 0.03)], 0, 0.012, DARK)
        m.at()
        m.box((0.362, 0.1, 4.17), (0.012, 1.5, 0.13), DARK, "paint", 0)
        for row in range(7):
            z = 3.76 - row * 0.345
            m.box((0.335, 0, z), (0.02, 3.5, 0.29), "14171a", "paint", 0)
            y = -1.68
            for width, color in ((0.5, YELLOW), (1.3, "f4ecd6"), (0.46, "f4ecd6"), (0.4, YELLOW if row % 3 else "ff7a4a")):
                cells = max(int(width / 0.12), 2)
                used = cells - (row * 3 + int(width * 10)) % 3
                for cell in range(cells):
                    front(m, 0.348, y + 0.05 + cell * 0.12, z, 0.1, 0.23, "2b3036")
                    if cell < used:
                        tall = (0.15, 0.11, 0.15, 0.13)[(cell * 7 + row * 5) % 4]
                        front(m, 0.354, y + 0.05 + cell * 0.12, z, 0.06, tall, color, "lamp")
                y += width + 0.13
            m.tube((0.34, 1.66, z), (0.37, 1.66, z), 0.05, "57e08a" if row % 2 else "ff8a3a", "lamp", 8)
        m.box((0.2, 0, 1.44), (0.44, 3.8, 0.12), BRASS, "metal", 0.02)
    elif kind == "banquette":
        m.box((0.36, 0, 0.2), (0.62, 3.5, 0.3), DARK_TEAK, "wood", 0.02)
        for step in range(4):
            y = -1.29 + step * 0.86
            cushion(m, (0.42, y, 0.45), (0.6, 0.83, 0.2), BOTTLE)
            m.at(0.2, y, 0.92, 0, -10)
            cushion(m, (0, 0, 0), (0.18, 0.83, 0.74), MUSTARD)
            m.at()
            m.tube((0.28, y, 0.98), (0.3, y, 0.98), 0.035, BRASS, "metal", 8)
        m.box((0.16, 0, 1.42), (0.26, 3.6, 0.1), TEAK, "wood", 0.02)
        for step in range(3):
            m.box((0.09, 0, 1.75 + step * 0.42), (0.08, 3.4, 0.3), (TEAK, PALE_TEAK, TEAK)[step], "wood", 0.01)
        for y in (-1.2, 0.0, 1.2):
            globe(m, (0.32, y, 2.0), 0.36, False)
            m.tube((0.05, y, 1.78), (0.32, y, 1.8), 0.03, BRASS, "metal", 7)
        blob(m, (0.2, 1.62, 1.68), (0.34, 0.3, 0.44), "4b7a3a", rng, rough=0.25, detail=1)
    elif kind == "phones":
        m.box((0.04, 0, 2.0), (0.08, 3.5, 2.0), TEAK, "wood", 0.01)
        for index, y in enumerate((-1.3, -0.43, 0.43, 1.3)):
            color = (MUSTARD, RUST, MUSTARD, RUST)[index]
            m.at(0.36, y, 2.1, 0, 90)
            lathe(m, [(0.36, 0.15), (0.43, 0.15), (0.42, -0.04), (0.33, -0.2), (0.2, -0.32), (0.0, -0.36)], color, "shell", 14)
            lathe(m, [(0.36, 0.14), (0.34, 0.1), (0.33, -0.02), (0.24, -0.18), (0.0, -0.26)], CREAM, "shell", 14)
            m.at()
            m.box((0.14, y, 1.98), (0.12, 0.24, 0.32), DARK, "paint", 0.02)
            m.tube((0.2, y, 1.96), (0.22, y, 1.96), 0.08, STEEL, "metal", 12)
            m.at(0.24, y, 2.18, 0, 0, 0)
            m.box((0, 0, 0), (0.07, 0.3, 0.07), DARK, "shell", 0.02)
            m.at()
            m.box((0.26, y, 1.5), (0.4, 0.66, 0.05), PALE_TEAK, "wood", 0.01)
            m.box((0.28, y + 0.12, 1.55), (0.22, 0.24, 0.05), CREAM, "paint", 0.01)
        m.box((0.1, 0, 3.2), (0.1, 3.5, 0.26), GLOBE, "lamp", 0.02)
        m.box((0.155, 0, 3.2), (0.01, 1.2, 0.1), DARK, "paint", 0)
    elif kind == "scopes":
        # Approach control lost its room to a tea kitchen.
        m.box((0.45, 0, 0.42), (0.8, 3.4, 0.84), TEAK, "wood", 0.02)
        m.box((0.5, 0, 0.87), (0.96, 3.6, 0.07), PALE_TEAK, "wood", 0.02)
        m.at(0.3, 0, 1.35, 0, -14)
        m.box((0, 0, 0), (0.4, 3.4, 0.92), "7d8a80", "paint", 0.04)
        for y in (-1.15, 0.0, 1.15):
            m.tube((0.18, y, 0.0), (0.23, y, 0.0), 0.36, IRON, "metal", 24)
            m.tube((0.22, y, 0.0), (0.24, y, 0.0), 0.31, "1fae6a", "screen", 24)
            m.box((0.245, y + 0.08, 0.1), (0.008, 0.02, 0.24), "a8ffcf", "lamp", 0)
            m.tube((0.24, y - 0.12, -0.08), (0.25, y - 0.12, -0.08), 0.03, "d8ffe8", "lamp", 6)
        for y in (-0.57, 0.57):
            for row in range(4):
                m.box((0.21, y, -0.27 + row * 0.17), (0.03, 0.3, 0.09), (CREAM, RUST, MUSTARD, CREAM)[row], "paint", 0)
        m.at()
        m.box((0.1, 0, 2.6), (0.1, 3.2, 1.1), "2b4a4a", "paint", 0.02)
        for step in range(5):
            a = 0.2 + step * 0.55
            m.box((0.155, -1.2 + step * 0.6, 2.4 + 0.3 * math.sin(a * 2)), (0.01, 0.62, 0.03), "7fd8b8", "lamp", 0)
        for y in (-0.8, 0.8):
            m.tube((1.25, y, 0.05), (1.25, y, 0.44), 0.04, STEEL, "metal", 8)
            m.tube((1.25, y, 0.0), (1.25, y, 0.05), 0.24, STEEL, "metal", 12)
            cushion(m, (1.25, y, 0.5), (0.46, 0.46, 0.14), RUST)
            cushion(m, (1.46, y, 0.82), (0.12, 0.44, 0.42), RUST)
    else:
        for y in (-1.0, 1.0):
            m.box((0.05, y, 2.9), (0.06, 0.5, 2.7), DEEP, "cloth", 0)
            m.box((0.07, y, 2.9), (0.05, 0.12, 2.5), GLOBE if y < 0 else BRASS, "lamp" if y < 0 else "metal", 0)
        m.box((0.07, 0, 2.9), (0.05, 0.8, 0.8), BRASS, "metal", 0)
        m.tube((0.09, 0, 2.9), (0.12, 0, 2.9), 0.28, BOTTLE, "shell", 20)
    return m


def pillar():
    """A mushroom of concrete with a brass collar and a round seat."""
    m = Model("pillar")
    ribs = []
    for z, radius in ((0.0, 0.3), (1.6, 0.25), (2.2, 0.28), (2.6, 0.38), (2.9, 0.56), (3.08, 0.8), (3.12, 0.8)):
        ribs.append((radius, z))
    lathe(m, ribs + [(0, 3.12)], CONCRETE[2], "cloth", 16)
    for step in range(8):
        a = math.tau * step / 8
        m.at(math.cos(a) * 0.27, math.sin(a) * 0.27, 1.2, step * 45)
        m.box((0, 0, 0), (0.05, 0.07, 2.2), LEDGE, "cloth", 0.01)
    m.at()
    m.tube((0, 0, 3.12), (0, 0, 3.13), 0.72, MUSTARD, "cloth", 20)
    m.tube((0, 0, 2.05), (0, 0, 2.18), 0.33, BRASS, "metal", 18)
    lathe(m, [(0.44, 0.0), (0.44, 0.34), (0.34, 0.34)], TEAK, "wood", 16)
    lathe(m, [(0.32, 0.34), (0.47, 0.34), (0.49, 0.4), (0.46, 0.46), (0.3, 0.46)], BOTTLE, "strap", 16)
    return m


def lamp():
    """A planet of frosted glass."""
    m = Model("lamp")
    m.tube((0, 0, 0.3), (0, 0, 1.6), 0.014, BRASS, "metal", 6)
    m.ball((0, 0, 0), (0.62, 0.62, 0.58), GLOBE, "lamp", 16)
    lathe(m, [(0.13, 0.26), (0.12, 0.34), (0.05, 0.4), (0, 0.4)], BRASS, "metal", 12)
    lathe(m, [(0.32, -0.05), (0.44, -0.03), (0.44, -0.01), (0.32, 0.01)], BRASS, "metal", 24)
    return m


def fin_front():
    """Two tiles of terminal front: a leaning fin of concrete, tall smoked panes, teak."""
    m = Model("fin_front")
    m.box((0, 0, 1.5), (0.02, 1.96, 2.7), "9fb0a6", "glass", 0)
    for y in (-0.33, 0.33):
        m.box((0, y, 1.5), (0.07, 0.05, 2.8), BRASS, "metal", 0)
    m.box((0.02, 0, 0.62), (0.1, 1.9, 0.09), TEAK, "wood", 0.01)
    m.box((0, 0, 0.12), (0.3, 2.0, 0.24), CONCRETE[0], "cloth", 0.02)
    fin = [(-0.3, 0.0), (0.16, 0.0), (0.1, 1.6), (0.5, 3.1), (-0.5, 3.1), (-0.12, 1.6)]
    m.at(0, 1.0, 0, 90)
    m.sweep([(-a, b) for a, b in fin], line((-0.09, 0, 0), (0.09, 0, 0)), LEDGE, "cloth")
    m.at()
    m.box((0.02, 0, 2.94), (0.96, 2.0, 0.2), CONCRETE[2], "cloth", 0.03)
    m.box((0.1, 0, 2.82), (0.3, 1.76, 0.05), GLOBE, "lamp", 0)
    return m


def bench():
    m = Model("bench")
    m.box((0, 0, 0.24), (0.5, 1.8, 0.06), TEAK, "wood", 0.015)
    for y in (-0.6, 0.0, 0.6):
        cushion(m, (0.02, y, 0.33), (0.5, 0.57, 0.14), MUSTARD)
        m.at(-0.22, y, 0.58, 0, -12)
        cushion(m, (0, 0, 0), (0.12, 0.57, 0.4), MUSTARD)
        m.at()
    for y in (-0.78, 0.78):
        m.tube((0.18, y, 0), (0.12, y, 0.24), 0.025, BRASS, "metal", 7)
        m.tube((-0.2, y, 0), (-0.14, y, 0.24), 0.025, BRASS, "metal", 7)
    return m


def leaf(m, turn, lean, long, wide, low, color):
    m.at(0, 0, low, turn, lean)
    m.slab([(0.0, 0.0), (long * 0.35, wide), (long * 0.8, wide * 0.7), (long, 0), (long * 0.8, -wide * 0.7), (long * 0.35, -wide)], -0.012, 0.012, color, "shell")
    m.at()


def planter():
    """A rubber plant in a teak box. It has seen three prime ministers."""
    m = Model("planter")
    m.box((0, 0, 0.32), (0.74, 0.74, 0.5), TEAK, "wood", 0.02)
    for x in (-0.3, 0.3):
        for y in (-0.3, 0.3):
            m.tube((x, y, 0), (x, y, 0.1), 0.03, BRASS, "metal", 7)
    m.box((0, 0, 0.58), (0.66, 0.66, 0.02), PEAT, "cloth", 0)
    m.tube((0, 0, 0.5), (0.02, 0, 1.5), 0.035, "6b5a35", "wood", 7)
    for step in range(11):
        leaf(m, step * 137.5, -62 + step * 4.4 if step < 9 else -20, 0.62 - step * 0.018, 0.14, 0.66 + step * 0.095, ("2f6b3f", "3f8148", "357544")[step % 3])
    return m


def globe_lamp():
    m = Model("globe_lamp")
    m.tube((0, 0, 0), (0, 0, 0.05), 0.26, BRASS, "metal", 18, 0.22)
    m.tube((0, 0, 0.05), (0, 0, 1.5), 0.022, BRASS, "metal", 7)
    globe(m, (0, 0, 1.72), 0.46, False)
    m.tube((0, 0, 1.46), (0, 0, 1.53), 0.08, BRASS, "metal", 10, 0.13)
    m.tube((0, 0, 0.9), (0, 0, 0.93), 0.24, PALE_TEAK, "wood", 16)
    m.tube((0.1, 0.05, 0.93), (0.1, 0.05, 1.02), 0.045, RUST, "shell", 8)
    return m


def rug():
    m = Model("rug")
    m.slab([(-2.3, -1.3), (-1.9, -1.65), (1.9, -1.65), (2.3, -1.3), (2.3, 1.3), (1.9, 1.65), (-1.9, 1.65), (-2.3, 1.3)], 0, 0.03, BOTTLE, "cloth")
    rings = ((-1.05, 0.2, 1.12, MUSTARD), (-1.05, 0.2, 0.86, CREAM), (-0.95, 0.12, 0.62, RUST), (-0.88, 0.06, 0.3, MUSTARD),
             (1.0, -0.35, 0.92, "3f7d86"), (1.0, -0.35, 0.68, CREAM), (1.08, -0.3, 0.44, MUSTARD), (1.12, -0.26, 0.18, BOTTLE), (0.35, 1.0, 0.46, RUST), (0.35, 1.0, 0.24, CREAM))
    for index, (x, y, radius, color) in enumerate(rings):
        z = 0.032 + index * 0.0025
        m.face([(x + math.cos(math.tau * s / 26) * radius, y + math.sin(math.tau * s / 26) * radius, z) for s in range(26)], color, "cloth")
    return m


def sofa():
    m = Model("sofa")
    m.box((0, 0, 0.26), (2.1, 0.86, 0.08), TEAK, "wood", 0.02)
    for x in (-0.68, 0.0, 0.68):
        cushion(m, (x, -0.05, 0.41), (0.66, 0.78, 0.2), MUSTARD)
        m.at(x, 0.32, 0.68, 0, 0, -14)
        cushion(m, (0, 0, 0), (0.66, 0.18, 0.5), MUSTARD)
        m.at()
        m.tube((x, 0.2, 0.7), (x, 0.235, 0.7), 0.03, DARK_TEAK, "paint", 7)
    for x in (-1.06, 1.06):
        m.box((x, 0.0, 0.5), (0.07, 0.84, 0.07), PALE_TEAK, "wood", 0.02)
        for y in (-0.34, 0.34):
            m.tube((x, y * 1.05, 0), (x, y, 0.5), 0.03, PALE_TEAK, "wood", 7)
    m.at(-0.75, 0.12, 0.62, 20, 0, -20)
    cushion(m, (0, 0, 0), (0.38, 0.14, 0.36), BOTTLE)
    m.at()
    return m


def armchair():
    """An egg on a brass foot."""
    m = Model("armchair")
    m.tube((0, 0, 0), (0, 0, 0.04), 0.34, BRASS, "metal", 18, 0.3)
    m.tube((0, 0, 0.04), (0, 0, 0.34), 0.04, BRASS, "metal", 8)

    def shell(u, v):
        a = math.radians(-20 + u * 220)
        high = 0.36 + v * (0.34 + 0.42 * math.sin(math.pi * u) ** 1.5)
        reach = 0.3 + 0.22 * math.sin(math.pi * min(v * 0.75 + 0.1, 1))
        return (math.cos(a) * reach, math.sin(a) * reach, high)

    cloth(m, shell, 14, 5, BOTTLE, "cloth", 0.05)
    lathe(m, [(0.0, 0.3), (0.3, 0.34), (0.34, 0.4)], BOTTLE, "cloth", 16)
    m.tube((0, -0.03, 0.38), (0, -0.03, 0.52), 0.33, MUSTARD, "cloth", 18, bevel=0.05)
    return m


def kidney_table():
    m = Model("kidney_table")
    outline = [(math.cos(math.tau * s / 22) * (0.62 + 0.14 * math.cos(2 * math.tau * s / 22 + 0.6)), math.sin(math.tau * s / 22) * (0.42 + 0.1 * math.sin(math.tau * s / 22))) for s in range(22)]
    m.slab(outline, 0.4, 0.45, PALE_TEAK, "wood", 0.012)
    m.slab([(x * 0.93, y * 0.93) for x, y in outline], 0.45, 0.455, TEAK, "wood")
    for step in range(3):
        a = step * 2.09 + 0.4
        m.tube((math.cos(a) * 0.5, math.sin(a) * 0.36, 0), (math.cos(a) * 0.32, math.sin(a) * 0.22, 0.4), 0.025, BRASS, "metal", 6)
    m.tube((0.24, 0.05, 0.455), (0.24, 0.05, 0.49), 0.12, RUST, "shell", 14, 0.15)
    for x, y in ((-0.18, 0.14), (-0.1, -0.16)):
        m.tube((x, y, 0.455), (x, y, 0.54), 0.05, CREAM, "shell", 9)
    m.at(-0.36, 0.02, 0.46, 25)
    m.box((0, 0, 0), (0.2, 0.28, 0.02), "3f7d86", "paint", 0)
    m.at()
    return m


def tea_bar():
    """The most important machine of the airport."""
    m = Model("tea_bar")
    steps = 10
    path = [((math.sin(math.radians(-48 + 96 * s / steps)) * 1.75, 1.3 - math.cos(math.radians(-48 + 96 * s / steps)) * 1.75, 0), -48 + 96 * s / steps) for s in range(steps + 1)]
    m.sweep([(-0.24, 0.0), (0.24, 0.0), (0.24, 1.0), (-0.24, 1.0)], path, TEAK, "wood")
    m.sweep([(-0.36, 1.0), (0.32, 1.0), (0.32, 1.07), (-0.36, 1.07)], path, PALE_TEAK, "wood")
    m.sweep([(-0.265, 0.12), (-0.245, 0.12), (-0.245, 0.9), (-0.265, 0.9)], path, MUSTARD, "shell")
    m.sweep([(-0.3, 0.2), (-0.26, 0.2), (-0.26, 0.24), (-0.3, 0.24)], path, BRASS, "metal")
    # The urn.
    lathe(m, [(0.16, 1.07), (0.19, 1.12), (0.19, 1.5), (0.12, 1.6), (0.04, 1.66), (0, 1.7)], BRASS, "metal", 16, (0.0, -0.42, 0))
    m.tube((0, -0.6, 1.2), (0, -0.72, 1.2), 0.025, IRON, "metal", 6)
    for step in range(4):
        a = math.radians(14 + step * 9)
        m.tube((math.sin(a) * 1.75, 1.3 - math.cos(a) * 1.75, 1.07), (math.sin(a) * 1.75, 1.3 - math.cos(a) * 1.75, 1.16), 0.055, CREAM if step % 2 else RUST, "shell", 9)
    lathe(m, [(0.02, 1.07), (0.02, 1.2), (0.2, 1.22), (0.2, 1.235), (0, 1.235)], BRASS, "metal", 14, (-0.72, -0.28, 0))
    for step in range(5):
        a = step * 1.26
        m.ball((-0.72 + math.cos(a) * 0.1, -0.28 + math.sin(a) * 0.1, 1.27), (0.1, 0.1, 0.08), "d99a52", "cloth", 7)
    for turn in (-34, -12, 12, 34):
        a = math.radians(turn)
        x, y = math.sin(a) * 2.45, 1.3 - math.cos(a) * 2.45
        m.tube((x, y, 0), (x, y, 0.04), 0.2, BRASS, "metal", 14)
        m.tube((x, y, 0.04), (x, y, 0.64), 0.03, BRASS, "metal", 7)
        m.tube((x, y, 0.64), (x, y, 0.76), 0.22, BOTTLE, "strap", 16, bevel=0.03)
    for x in (-1.0, 1.0):
        m.tube((x, 0.4, 0), (x, 0.4, 2.0), 0.03, BRASS, "metal", 7)
        globe(m, (x, 0.4, 2.2), 0.42, False)
    return m


def world_globe():
    """Two metres of world. Fogmoor is the brass pin."""
    m = Model("world_globe")
    m.tube((0, 0, 0), (0, 0, 0.1), 0.86, DARK_TEAK, "wood", 24, 0.8)
    for step in range(4):
        a = math.radians(45 + step * 90)
        m.tube((math.cos(a) * 0.68, math.sin(a) * 0.68, 0.1), (math.cos(a) * 1.0, math.sin(a) * 1.0, 1.0), 0.05, TEAK, "wood", 8)
    lathe(m, [(0.95, 0.96), (1.1, 0.96), (1.1, 1.04), (0.95, 1.04)], PALE_TEAK, "wood", 32)
    m.ball((0, 0, 1.12), (1.8, 1.8, 1.8), "3f8fa0", "shell", 20)
    rng = random.Random(7)
    lands = ((20, 30, 7), (60, 10, 6), (100, 45, 9), (150, 35, 8), (165, -15, 5), (215, 40, 7), (235, -5, 7), (290, 50, 8), (320, 20, 6), (345, 60, 6), (265, 70, 5))
    for turn, up, count in lands:
        for part in range(count):
            a, b = math.radians(turn + rng.uniform(-17, 17)), math.radians(up + rng.uniform(-13, 13))
            way = (math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))
            size = rng.uniform(0.12, 0.2)
            m.tube((way[0] * 0.88, way[1] * 0.88, 1.12 + way[2] * 0.88), (way[0] * 0.915, way[1] * 0.915, 1.12 + way[2] * 0.915), size, ("d8c37a", "7f9a52", "c98f4a")[part % 3], "shell", 7)
    for step in range(16):
        a, b = math.radians(step * 22.5 + 11), math.radians((step + 1) * 22.5 + 11)
        m.tube((0, math.cos(a) * 1.02, 1.12 + math.sin(a) * 1.02), (0, math.cos(b) * 1.02, 1.12 + math.sin(b) * 1.02), 0.03, BRASS, "metal", 6)
    m.ball((0.42, -0.6, 1.7), (0.09, 0.09, 0.09), "ff7a4a", "lamp", 8)
    return m


def flap_tower():
    """A board on a foot, for those who sit with their back to the wall."""
    m = Model("flap_tower")
    m.box((0, 0, 0.07), (1.5, 0.9, 0.14), LEDGE, "cloth", 0.03)
    m.box((0, 0, 0.8), (0.3, 0.24, 1.4), TEAK, "wood", 0.02)
    m.box((0, 0, 1.95), (2.3, 0.42, 1.3), IRON, "paint", 0.05)
    m.box((0, -0.215, 2.46), (2.1, 0.02, 0.2), MUSTARD, "paint", 0)
    m.box((0, 0, 2.62), (2.36, 0.48, 0.06), BRASS, "metal", 0.01)
    for row in range(4):
        z = 2.22 - row * 0.235
        for cell in range(17):
            x = -0.99 + cell * 0.124
            m.box((x, -0.215, z), (0.105, 0.02, 0.19), "262b30", "paint", 0)
            if (cell * 5 + row * 3) % 7:
                m.box((x, -0.23, z), (0.055, 0.01, 0.12), YELLOW if cell < 4 or cell > 13 else "f4ecd6", "lamp", 0)
    return m


def pouf():
    m = Model("pouf")
    for x, y, color, size in ((-0.24, 0.05, RUST, 0.34), (0.36, -0.12, MUSTARD, 0.3)):
        lathe(m, [(size * 0.86, 0), (size, 0.1), (size, 0.3), (size * 0.84, 0.4), (0.0, 0.42)], color, "strap", 16, (x, y, 0))
        lathe(m, [(size * 1.01, 0.18), (size * 1.01, 0.22)], BRASS, "metal", 16, (x, y, 0))
        m.ball((x, y, 0.42), (0.07, 0.07, 0.03), BRASS, "metal", 8)
    return m


def old_cases():
    """Leather, labels, a hat box."""
    m = Model("old_cases")
    for (x, y, z), (a, b, c), color in (((0, 0, 0.17), (0.92, 0.6, 0.3), "7a4a2b"), ((0.05, 0.02, 0.45), (0.76, 0.52, 0.24), BOTTLE), ((-0.05, 0, 0.66), (0.6, 0.42, 0.18), "a8653a")):
        m.box((x, y, z), (a, b, c), color, "strap", 0.04, 2)
        for side in (-0.28, 0.28):
            m.box((x + side * a, y, z), (0.05, b + 0.012, c + 0.012), "3a2418", "strap", 0)
        m.box((x, y - b / 2 - 0.02, z), (0.18, 0.04, 0.04), BRASS, "metal", 0.01)
        m.box((x + a * 0.3, y - b / 2 - 0.004, z + 0.02), (0.14, 0.012, 0.1), (MUSTARD, RUST, CREAM)[int(z * 3) % 3], "paint", 0)
    m.tube((0.72, -0.1, 0), (0.72, -0.1, 0.3), 0.24, RUST, "strap", 18)
    m.tube((0.72, -0.1, 0.26), (0.72, -0.1, 0.34), 0.255, CREAM, "strap", 18)
    return m


def tea_trolley():
    m = Model("tea_trolley")
    for z in (0.28, 0.74):
        m.box((0, 0, z), (1.0, 0.56, 0.05), PALE_TEAK, "wood", 0.015)
        for y in (-0.28, 0.28):
            m.tube((-0.5, y, z + 0.09), (0.5, y, z + 0.09), 0.015, BRASS, "metal", 6)
    for x in (-0.48, 0.48):
        for y in (-0.26, 0.26):
            m.tube((x, y, 0.1), (x, y, 0.84), 0.02, BRASS, "metal", 6)
            m.tube((x, y - 0.02, 0.07), (x, y + 0.02, 0.07), 0.07, DARK, "rubber", 10)
    lathe(m, [(0.1, 0.77), (0.15, 0.86), (0.1, 0.97), (0.03, 1.0), (0, 1.03)], CREAM, "shell", 14, (-0.26, 0.04, 0))
    m.tube((-0.14, 0.04, 0.86), (-0.02, 0.04, 0.95), 0.022, CREAM, "shell", 6)
    for step in range(4):
        m.tube((0.08 + (step % 2) * 0.17, -0.12 + (step // 2) * 0.2, 0.77), (0.08 + (step % 2) * 0.17, -0.12 + (step // 2) * 0.2, 0.84), 0.05, (RUST, MUSTARD)[step % 2], "shell", 9)
    m.box((0.36, 0.0, 0.83), (0.16, 0.4, 0.12), "d99a52", "cloth", 0.03)
    m.box((0, 0, 0.36), (0.6, 0.36, 0.12), BOTTLE, "cloth", 0.03)
    return m


# What still lies on the land for sale


def boulders():
    m = Model("boulders")
    rng = random.Random(5)
    for x, y, a, b, c in ((-0.2, 0.1, 0.9, 0.7, 0.62), (0.45, -0.15, 0.6, 0.55, 0.42), (0.1, 0.52, 0.5, 0.42, 0.32), (-0.55, -0.4, 0.36, 0.34, 0.24)):
        blob(m, (x, y, c * 0.4), (a, b, c), rng.choice(GRANITE), rng, rough=0.12, blocky=0.7)
        blob(m, (x - 0.04, y + 0.05, c * 0.78), (a * 0.62, b * 0.6, 0.1), MOSS, rng, rough=0.2, detail=1)
    return m


def peat_stack():
    """Bricks of peat, stacked to dry the way it has always been done."""
    m = Model("peat_stack")
    rng = random.Random(3)
    for level in range(5):
        count = 5 - level
        for step in range(count):
            for row in range(2):
                m.at((step - (count - 1) / 2) * 0.27, -0.2 + row * 0.42, 0.09 + level * 0.155, rng.uniform(-9, 9), rng.uniform(-4, 4))
                m.box((0, 0, 0), (0.24, 0.38, 0.145), rng.choice((PEAT, "57412e", "3d2c1f")), "cloth", 0.02)
    m.at(0.78, -0.2, 0.62, 0, 0, 12)
    m.tube((0, 0, -0.6), (0, 0, 0.45), 0.025, PALE_TEAK, "wood", 7)
    m.box((0, 0, -0.42), (0.18, 0.03, 0.4), STEEL, "metal", 0.01)
    m.at()
    return m


def formwork():
    """Boards that gave the walls their grain."""
    m = Model("formwork")
    rng = random.Random(9)
    for level in range(4):
        for step in range(4):
            m.at(rng.uniform(-0.08, 0.08), -0.36 + step * 0.24, 0.12 + level * 0.09, rng.uniform(-2, 2))
            m.box((0, 0, 0), (1.9 - level * 0.12, 0.21, 0.06), rng.choice((PALE_TEAK, "b98f5e", "a07c50", "c9c3b2")), "wood", 0.006)
    m.at()
    for x in (-0.6, 0.6):
        m.box((x, 0, 0.04), (0.12, 1.0, 0.08), TEAK, "wood", 0.01)
    lathe(m, [(0.2, 0.0), (0.24, 0.3), (0.22, 0.3), (0, 0.27)], STEEL, "metal", 12, (0.3, -0.75, 0))
    return m


def heather():
    m = Model("heather")
    rng = random.Random(2)
    for step in range(9):
        a, reach = step * 2.4, 0.12 + 0.065 * step
        size = rng.uniform(0.34, 0.56)
        color = (HEATHER, "a3629c", "75406f", "9c5a3a", HEATHER)[step % 5]
        blob(m, (math.cos(a) * reach, math.sin(a) * reach, size * 0.24), (size, size, size * 0.72), color, rng, rough=0.22, detail=1)
    return m


def gorse():
    m = Model("gorse")
    rng = random.Random(4)
    for step in range(7):
        a, reach = step * 2.4, 0.1 + 0.07 * step
        size = rng.uniform(0.4, 0.66)
        blob(m, (math.cos(a) * reach, math.sin(a) * reach, size * 0.36), (size, size, size * 0.95), ("5d6b34", "6f7440", "8a6a34")[step % 3], rng, rough=0.24, detail=1)
        if step % 2 == 0:
            blob(m, (math.cos(a) * reach, math.sin(a) * reach, size * 0.7), (size * 0.6, size * 0.6, size * 0.3), "e2b52e", rng, rough=0.3, detail=1)
    return m


def reeds():
    m = Model("reeds")
    rng = random.Random(8)
    for step in range(26):
        x, y, high = rng.uniform(-0.5, 0.5), rng.uniform(-0.3, 0.3), rng.uniform(0.5, 1.1)
        lean = rng.uniform(-0.18, 0.28)
        m.tube((x, y, 0), (x + lean, y + lean * 0.3, high), 0.02, rng.choice(("a8955a", "8a8148", "c2a86a")), "cloth", 3, 0.006)
        if step % 5 == 0:
            m.tube((x + lean, y + lean * 0.3, high - 0.06), (x + lean * 1.15, y + lean * 0.35, high + 0.14), 0.035, "5c3a22", "cloth", 6)
    return m


# The moor


def sheep(name, grazing, fleece):
    m = Model(name)
    rng = random.Random(name)
    blob(m, (0, 0, 0.5), (0.95, 0.6, 0.58), fleece, rng, rough=0.1)
    for step in range(7):
        a = step * 0.9
        blob(m, (-0.3 + (step % 4) * 0.2, math.sin(a * 2.1) * 0.16, 0.7), (0.32, 0.3, 0.22), fleece, rng, rough=0.16, detail=1)
    head = (0.58, 0.0, 0.26) if grazing else (0.6, 0.05, 0.78)
    m.tube((0.36, 0, 0.6), (head[0] - 0.04, head[1], head[2] + 0.04), 0.15, fleece, "cloth", 8, 0.11)
    m.at(head[0], head[1], head[2], 0, 55 if grazing else 20)
    m.ball((0.06, 0, 0), (0.34, 0.2, 0.2), "2b2724", "cloth", 9)
    for y in (-0.14, 0.14):
        m.ball((-0.06, y, 0.05), (0.07, 0.17, 0.05), "2b2724", "cloth", 6)
    m.at()
    for x in (-0.28, 0.26):
        for y in (-0.15, 0.15):
            m.tube((x, y, 0), (x, y, 0.34), 0.04, "2b2724", "cloth", 6)
    return m


def standing_stones():
    """Older than the timetable."""
    m = Model("standing_stones")
    rng = random.Random(11)
    count = 11
    for step in range(count):
        a = math.tau * step / count
        high = rng.uniform(2.0, 3.2) * (0.5 if step == 7 else 1.0)
        x, y = math.cos(a) * 3.6, math.sin(a) * 3.6
        m.at(x, y, 0, math.degrees(a) + rng.uniform(-10, 10), rng.uniform(-6, 6), 34 if step == 4 else rng.uniform(-5, 5))
        blob(m, (0, 0, high * 0.45), (0.62, 1.0, high * 1.1), rng.choice(GRANITE), rng, rough=0.07, blocky=0.55)
        blob(m, (0.05, 0.1, high * 0.93), (0.45, 0.7, 0.24), MOSS, rng, rough=0.2, detail=1)
        m.at()
        blob(m, (x, y, 0.02), (1.3, 1.5, 0.3), "7d6a3e", rng, rough=0.2, detail=1)
    for start in (0, 8):
        a, b = math.tau * start / count, math.tau * (start + 1) / count
        m.at(math.cos((a + b) / 2) * 3.5, math.sin((a + b) / 2) * 3.5, 3.05, math.degrees((a + b) / 2), 3)
        blob(m, (0, 0, 0), (0.8, 2.9, 0.55), GRANITE[0], rng, rough=0.07, blocky=0.6)
    m.at()
    blob(m, (0.2, -0.3, 0.2), (1.9, 1.1, 0.55), GRANITE[1], rng, rough=0.08, blocky=0.6)
    return m


def dry_wall():
    """Four tiles of wall without a drop of mortar."""
    m = Model("dry_wall")
    rng = random.Random(6)
    for row in range(3):
        x = -2.0
        while x < 1.95:
            wide = min(rng.uniform(0.34, 0.62), 2.02 - x)
            m.at(x + wide / 2, rng.uniform(-0.03, 0.03), 0.14 + row * 0.25, rng.uniform(-5, 5))
            m.box((0, 0, 0), (wide - 0.02, 0.5 - row * 0.07, 0.25), rng.choice(GRANITE), "cloth", 0.05)
            x += wide
    for step in range(12):
        m.at(-1.84 + step * 0.335, 0, 0.86, rng.uniform(-6, 6), rng.uniform(6, 20))
        m.box((0, 0, 0), (0.15, 0.4, 0.32), rng.choice(GRANITE), "cloth", 0.04)
    m.at()
    for x in (-1.2, 0.7):
        blob(m, (x, -0.2, 0.68), (0.5, 0.2, 0.12), MOSS, rng, rough=0.2, detail=1)
    return m


def call_box():
    """A red box with a light in it. The line has been dead since the storm."""
    m = Model("call_box")
    red = "c8281f"
    m.box((0, 0, 0.08), (1.06, 1.06, 0.16), CONCRETE[1], "cloth", 0.02)
    m.box((0, 0, 1.2), (0.78, 0.78, 2.0), "ffdf9c", "lamp", 0)
    for x in (-0.42, 0.42):
        for y in (-0.42, 0.42):
            m.box((x, y, 1.24), (0.13, 0.13, 2.2), red, "paint", 0.02)
    for turn in range(4):
        m.at(0, 0, 0, turn * 90)
        m.box((0.42, 0, 0.34), (0.08, 0.76, 0.4), red, "paint", 0)
        m.box((0.42, 0, 2.2), (0.1, 0.8, 0.26), red, "paint", 0)
        m.box((0.475, 0, 2.2), (0.012, 0.56, 0.14), CREAM, "lamp", 0)
        for y in (-0.13, 0.13):
            m.box((0.42, y, 1.3), (0.05, 0.035, 1.6), red, "paint", 0)
        for z in (0.86, 1.18, 1.5, 1.82):
            m.box((0.42, 0, z), (0.05, 0.76, 0.035), red, "paint", 0)
        m.at()
    m.box((0, 0, 2.4), (1.06, 1.06, 0.12), red, "paint", 0.03)
    lathe(m, [(0.62, 2.46), (0.5, 2.6), (0.26, 2.7), (0, 2.73)], red, "paint", 16)
    m.ball((0, 0, 2.76), (0.12, 0.12, 0.12), BRASS, "metal", 8)
    return m


def cottage():
    """Thatch, whitewash, somebody who counts the planes by ear."""
    m = Model("cottage")
    rng = random.Random(12)
    m.box((0, 0, 1.0), (3.0, 5.2, 2.0), "e9e2d0", "cloth", 0.05)
    m.box((0.02, 0, 0.18), (3.12, 5.3, 0.36), GRANITE[0], "cloth", 0.05)
    for y in (-2.62, 2.62):
        prism_points = [(-1.5, 2.0), (1.5, 2.0), (0, 3.28)]
        m.at(0, y, 0, 90)
        m.sweep([(-a, b) for a, b in prism_points], line((-0.05, 0, 0), (0.05, 0, 0)), "e9e2d0", "cloth")
        m.at()

    def roof(u, v):
        y = (u - 0.5) * 5.7
        x = (v - 0.5) * 2 * 1.85
        return (x, y, 3.62 - 1.75 * abs(v - 0.5) * 2 * (0.9 + 0.1 * abs(v - 0.5) * 2) + 0.04 * math.sin(u * 40) - 0.12 * abs(u - 0.5) ** 2 * 4)

    cloth(m, roof, 16, 8, "b08d4e", "cloth", 0.24, ("b08d4e", "a58245", "ba9857", "9d7b40"))
    m.sweep([(-0.24, 3.52), (0.24, 3.52), (0.0, 3.82)], line((0, -2.9, 0), (0, 2.9, 0)), "8a6a34", "cloth")
    for y in (-2.45, 1.4):
        m.box((0, y, 3.7), (0.7, 0.62, 1.3), GRANITE[2], "cloth", 0.05)
        m.tube((0, y, 4.35), (0, y, 4.65), 0.15, "a4553a", "cloth", 10, 0.12)
    m.box((1.52, 0.1, 0.92), (0.08, 0.8, 1.6), BOTTLE, "wood", 0.02)
    for y in (-1.5, 1.6):
        m.box((1.52, y, 1.25), (0.06, 0.8, 0.8), GLASS, "window", 0.01)
        for a, b in ((0.05, 0.86), (0.86, 0.05)):
            m.box((1.56, y, 1.25), (0.03, a, b), CREAM, "paint", 0)
        m.box((1.6, y, 0.8), (0.16, 1.0, 0.08), GRANITE[1], "cloth", 0.01)
        for step in range(4):
            blob(m, (1.64, y - 0.36 + step * 0.24, 0.92), (0.22, 0.24, 0.2), (HEATHER, RUST)[step % 2], rng, rough=0.2, detail=1)
    return m


def bent_tree():
    """The wind comes from the left, always."""
    m = Model("tree_bent")
    rng = random.Random(13)
    x, z = 0.0, 0.0
    for step in range(5):
        nx, nz = x + 0.12 + step * 0.075, z + 0.5 - step * 0.04
        m.tube((x, 0, z), (nx, 0.03 * step, nz), 0.24 - step * 0.032, "5b4a3a", "wood", 7, 0.21 - step * 0.032)
        x, z = nx, nz
    for a, b, c in ((0.6, 0.3, 0.5), (0.9, -0.35, 0.3), (0.2, 0.2, 0.45)):
        m.tube((x - 0.25, 0, z - 0.25), (x + a, b, z + c * 0.6), 0.05, "5b4a3a", "wood", 5, 0.02)
    for step in range(13):
        share = step / 12
        size = 1.7 - share * 0.9
        at = (x - 0.6 + share * 2.5, rng.uniform(-0.6, 0.6), z + 0.3 + 0.34 * math.sin(share * 2.6))
        blob(m, at, (size * 1.2, size, size * 0.5), ("6f7440", "7d6a3e", "5d6b34", "8f6a3a")[step % 4], rng, rough=0.2, detail=1)
    return m


def radar():
    """The tower that sees what nobody else does. The dish is a model of its own."""
    m = Model("radar")
    lathe(m, [(2.3, 0), (2.3, 0.3), (1.9, 0.34)], CONCRETE[1], "cloth", 20)
    lathe(m, [(1.55, 0.3), (1.0, 3.0), (0.86, 5.6), (0.95, 6.7), (1.5, 7.5), (2.2, 7.95), (2.3, 8.0), (2.3, 8.16), (0, 8.16)], CONCRETE[2], "cloth", 20)
    for step in range(10):
        a = math.tau * step / 10
        for (r1, z1), (r2, z2) in zip(((1.6, 0.3), (1.05, 3.0), (0.91, 5.6), (1.0, 6.7), (1.55, 7.5)), ((1.05, 3.0), (0.91, 5.6), (1.0, 6.7), (1.55, 7.5), (2.24, 7.96))):
            m.tube((math.cos(a) * r1, math.sin(a) * r1, z1), (math.cos(a) * r2, math.sin(a) * r2, z2), 0.07, LEDGE, "cloth", 5)
    # The gallery and the room of glass.
    for step in range(20):
        a = math.tau * step / 20
        m.tube((math.cos(a) * 2.2, math.sin(a) * 2.2, 8.16), (math.cos(a) * 2.2, math.sin(a) * 2.2, 8.6), 0.022, BRASS, "metal", 5)
    lathe(m, [(2.18, 8.58), (2.24, 8.58), (2.24, 8.63), (2.18, 8.63)], BRASS, "metal", 24)
    lathe(m, [(1.5, 8.16), (1.55, 8.4)], MUSTARD, "shell", 12)
    lathe(m, [(1.55, 8.4), (1.82, 9.4)], "ffd98a", "window", 12)
    for step in range(12):
        a = math.tau * step / 12
        m.tube((math.cos(a) * 1.57, math.sin(a) * 1.57, 8.38), (math.cos(a) * 1.85, math.sin(a) * 1.85, 9.42), 0.045, IRON, "metal", 5)
    lathe(m, [(1.6, 9.4), (2.1, 9.42), (2.14, 9.5), (2.0, 9.62), (0.5, 9.8), (0.46, 10.3), (0, 10.3)], BOTTLE, "metal", 20)
    m.tube((1.5, 0.6, 9.6), (1.5, 0.6, 11.0), 0.03, STEEL, "metal", 5)
    m.ball((1.5, 0.6, 11.05), (0.16, 0.16, 0.16), "ff3b2f", "lamp", 8)
    m.box((1.35, 0, 0.95), (0.3, 0.9, 1.5), BOTTLE, "paint", 0.03)
    m.box((1.5, 0, 2.0), (0.7, 1.4, 0.12), LEDGE, "cloth", 0.03)
    for turn in (50, 130, 230, 310):
        for z in (2.4, 4.2):
            a = math.radians(turn)
            reach = 1.13 if z < 3 else 0.95
            m.at(math.cos(a) * reach, math.sin(a) * reach, z, turn)
            m.box((0, 0, 0), (0.1, 0.22, 0.7), GLASS, "window", 0.01)
    m.at()
    return m


def radar_dish():
    """A big ear of orange lattice. It turns around the upright axis."""
    m = Model("radar_dish")
    m.tube((0, 0, 0), (0, 0, 0.5), 0.3, STEEL, "metal", 14, 0.22)
    m.box((0, 0, 0.62), (0.9, 0.6, 0.34), "dfe2dc", "paint", 0.05)

    def spot(u, v):
        y, z = (u - 0.5) * 5.0, 0.55 + v * 2.0
        return (0.75 - 0.13 * y * y * 0.9 - 0.18 * (v - 0.4) ** 2 * 4, y * (1 - 0.1 * abs(v - 0.5)), z)

    for row in range(6):
        for step in range(12):
            m.tube(spot(step / 12, row / 5), spot((step + 1) / 12, row / 5), 0.045 if row in (0, 5) else 0.026, "e8622a", "paint", 5)
    for step in range(13):
        for row in range(5):
            m.tube(spot(step / 12, row / 5), spot(step / 12, (row + 1) / 5), 0.045 if step in (0, 12) else 0.026, WHITE if step % 4 == 0 else "e8622a", "paint", 5)
    for y in (-1.5, 0.0, 1.5):
        m.tube((0.0, y * 0.2, 0.7), spot(0.5 + y / 5.0, 0.3), 0.045, STEEL, "metal", 6)
        m.tube((0.0, y * 0.2, 0.75), spot(0.5 + y / 5.0, 0.8), 0.035, STEEL, "metal", 6)
    m.tube((0.3, 0, 0.6), (2.3, 0, 1.0), 0.05, STEEL, "metal", 7)
    m.box((2.35, 0, 1.12), (0.2, 0.5, 0.3), WHITE, "paint", 0.03)
    m.ball((0.0, 0, 0.9), (0.16, 0.16, 0.16), "ff3b2f", "lamp", 8)
    return m


def radar_mast():
    """What the airport had before it could afford the big radar: a mast and a small bar that knows little."""
    m = Model("radar_mast")
    m.box((0, 0, 0.12), (1.7, 1.7, 0.24), CONCRETE[1], "cloth", 0.03)
    feet = [(math.cos(math.radians(a)) * 0.62, math.sin(math.radians(a)) * 0.62) for a in (45, 135, 225, 315)]
    levels = 6
    for level in range(levels):
        low, high = level / levels, (level + 1) / levels
        for (x0, y0), (x1, y1) in zip(feet, feet[1:] + feet[:1]):
            a, b = 1 - low * 0.72, 1 - high * 0.72
            z0, z1 = 0.24 + low * 4.6, 0.24 + high * 4.6
            m.tube((x0 * a, y0 * a, z0), (x0 * b, y0 * b, z1), 0.05, IRON, "metal", 5)
            m.tube((x0 * a, y0 * a, z0), (x1 * b, y1 * b, z1), 0.026, IRON, "metal", 4)
            m.tube((x0 * b, y0 * b, z1), (x1 * b, y1 * b, z1), 0.03, IRON, "metal", 4)
    m.box((0, 0, 4.92), (0.86, 0.86, 0.1), WHITE, "paint", 0.02)
    m.tube((0, 0, 4.96), (0, 0, 5.3), 0.13, STEEL, "metal", 10, 0.09)
    m.at(0, 0, 5.42, 25)
    m.box((0, 0, 0), (0.2, 1.7, 0.24), "e8622a", "paint", 0.05, 2)
    m.box((0.11, 0, 0), (0.02, 1.6, 0.14), WHITE, "paint", 0)
    m.at()
    m.ball((0, 0, 5.62), (0.15, 0.15, 0.15), "ff3b2f", "lamp", 8)
    m.box((0.95, -0.35, 0.5), (0.62, 0.8, 0.95), BOTTLE, "paint", 0.03)
    m.box((0.95, -0.35, 1.0), (0.74, 0.92, 0.08), BRASS, "metal", 0.02)
    m.box((0.95, -0.77, 0.56), (0.4, 0.03, 0.6), CREAM, "paint", 0.01)
    return m


def moor_bus():
    """Takes those who gave up waiting back to town."""
    m = Model("moor_bus")
    m.box((0, 0, 0.72), (3.6, 1.3, 0.8), BOTTLE, "paint", 0.16, 3)
    m.box((0, 0, 1.02), (3.66, 1.33, 0.1), BRASS, "metal", 0.02)
    m.box((-0.05, 0, 1.4), (3.3, 1.2, 0.72), CREAM, "paint", 0.16, 3)
    for step in range(6):
        for y in (-0.6, 0.6):
            m.box((-1.4 + step * 0.52, y, 1.4), (0.42, 0.04, 0.42), GLASS, "window", 0.01)
    m.box((1.6, 0, 1.4), (0.04, 0.96, 0.42), GLASS, "window", 0.01)
    m.box((-0.1, 0, 1.8), (2.6, 0.9, 0.1), BRASS, "metal", 0.02)
    for x, color in ((-0.9, "7a4a2b"), (-0.2, RUST), (0.5, "a8653a")):
        m.box((x, 0.05, 1.95), (0.56, 0.6, 0.22), color, "strap", 0.03)
    for x in (-1.15, 1.1):
        for y in (-0.6, 0.6):
            m.tube((x, y - 0.09, 0.32), (x, y + 0.09, 0.32), 0.32, DARK, "rubber", 16, bevel=0.03)
            m.tube((x, y * 1.16 - 0.01, 0.32), (x, y * 1.16 + 0.01, 0.32), 0.17, CREAM, "paint", 12)
    for y in (-0.42, 0.42):
        m.tube((1.78, y, 0.68), (1.85, y, 0.68), 0.12, "fff2cc", "lamp", 12)
    m.box((1.82, 0, 0.42), (0.1, 1.2, 0.12), STEEL, "metal", 0.02)
    return m


def models():
    for kind in ("plain", "vault", "window", "mural", "clocks", "globes", "flaps", "banquette", "phones", "scopes"):
        yield wall(kind)
    for build in (pillar, lamp, fin_front, bench, planter, globe_lamp, rug, sofa, armchair, kidney_table, tea_bar, world_globe, flap_tower, pouf, old_cases, tea_trolley,
                  boulders, peat_stack, formwork, heather, gorse, reeds, standing_stones, dry_wall, call_box, cottage, bent_tree, radar, radar_dish, radar_mast, moor_bus):
        yield build()
    yield sheep("sheep", True, "ece6d6")
    yield sheep("sheep_looking", False, "e2dac6")


if __name__ == "__main__":
    export("fogmoor", list(models()))
