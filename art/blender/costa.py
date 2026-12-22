"""Costa Mirage: lime wash, painted tiles, terracotta and a lot of sun.

Walls are modules of four tiles, five high, with the room at +x, like those in airport.py.
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from kit import DARK, WHITE, YELLOW, Model, export, line  # noqa: E402
from lighthouse import lighthouse  # noqa: E402
from shapes import cloth, cushion, lathe  # noqa: E402

GLASS = "0d1a26"
PALE_WOOD = "c9935a"
LIME, BLUE_TILE, TERRACOTTA = "f1e9da", "2b73b8", "c8683f"


def wall(kind):
    m = Model(f"wall_{kind}")
    m.box((-0.1, 0, 2.5), (0.2, 4.0, 5.0), LIME, "cloth", 0)
    m.box((0.02, 0, 0.5), (0.06, 4.0, 1.0), LIME, "cloth", 0)
    for row in range(3):
        for step in range(12):
            y = -2.0 + (step + 0.5) / 3
            odd = (row + step) % 2
            m.box((0.055, y, 0.2 + row * 0.33), (0.02, 0.315, 0.31), BLUE_TILE if odd else "f7f3ea", "shell", 0.008)
            m.at(0.068, y, 0.2 + row * 0.33, 0, 0, 45)
            m.box((0, 0, 0), (0.004, 0.13, 0.13), YELLOW if odd else BLUE_TILE, "shell", 0)
            m.at()
    m.box((0.07, 0, 1.2), (0.12, 4.0, 0.08), TERRACOTTA, "cloth", 0.02)
    m.box((0.07, 0, 4.72), (0.2, 4.0, 0.16), LIME, "cloth", 0.03)
    for step in range(8):
        m.tube((0.1, -1.75 + step * 0.5, 4.9), (0.34, -1.75 + step * 0.5, 4.84), 0.16, TERRACOTTA, "cloth", 10)
    if kind == "arch":
        shape = [(-0.8, 0.0), (0.8, 0.0), (0.8, 1.5)]
        shape += [(math.cos(math.pi * s / 10) * 0.8, 1.5 + math.sin(math.pi * s / 10) * 0.8) for s in range(1, 10)] + [(-0.8, 1.5)]
        for scale, depth, color in ((1.14, 0.09, TERRACOTTA), (1.0, 0.1, "2d6f8f")):
            part = [(y * scale, 1.5 + z * scale) for y, z in shape]
            m.sweep(part, line((0.0, 0, 0), (depth, 0, 0)), color, "cloth")
        m.box((0.24, 0, 1.52), (0.5, 1.9, 0.1), LIME, "cloth", 0.03)
        m.tube((0.26, 0, 1.57), (0.26, 0, 1.95), 0.14, TERRACOTTA, "cloth", 14, 0.25)
        for step in range(8):
            m.at(0.26, 0, 1.95, step * 45, 24)
            m.ball((0, 0, 0.32), (0.05, 0.12, 0.7), "4b9b57", "cloth", 7)
        m.at()
    elif kind == "sun":
        m.tube((0.0, 0, 3.0), (0.06, 0, 3.0), 0.92, BLUE_TILE, "shell", 28)
        for step in range(16):
            m.at(0.07, 0, 3.0, 0, 0, step * 22.5)
            m.box((0, 0, 0.64), (0.02, 0.14 if step % 2 else 0.09, 0.32), YELLOW, "shell", 0.005)
        m.at()
        m.tube((0.06, 0, 3.0), (0.1, 0, 3.0), 0.42, "f5a623", "shell", 24)
    elif kind == "shutter":
        m.box((0.03, 0, 3.0), (0.08, 1.5, 1.7), "2d6f8f", "paint", 0.02)
        for side in (-1, 1):
            m.box((0.1, side * 1.13, 3.0), (0.07, 0.72, 1.76), "2f8fb8", "wood", 0.02)
            for step in range(8):
                m.box((0.145, side * 1.13, 2.3 + step * 0.2), (0.03, 0.58, 0.09), "3fa4cc", "wood", 0.006)
        m.box((0.075, 0, 3.0), (0.02, 1.34, 1.54), "ffe2a8", "lamp", 0)
        m.box((0.09, 0, 3.0), (0.03, 0.06, 1.54), LIME, "paint", 0)
        m.box((0.2, 0, 2.05), (0.34, 1.6, 0.22), TERRACOTTA, "cloth", 0.03)
        for step in range(6):
            m.ball((0.24, -0.62 + step * 0.25, 2.24), (0.27, 0.27, 0.26), "e0479e" if step % 2 else "d53a86", "cloth", 7)
    elif kind == "boards":
        for index, (color, stripe) in enumerate((("ff7f50", WHITE), (WHITE, BLUE_TILE), ("ffd34d", "e5484d"), ("40b8b0", WHITE))):
            y = -1.35 + index * 0.9
            shape = [(math.sin(math.pi * s / 8) * 0.29, -1.45 + 2.9 * s / 8) for s in range(9)]
            around = shape + [(-w, z) for w, z in reversed(shape[1:-1])]
            m.sweep([(y + w, 2.75 + z) for w, z in around], line((0.14, 0, 0), (0.22, 0, 0)), color, "shell")
            m.box((0.225, y, 2.75), (0.012, 0.07, 2.5), stripe, "shell", 0)
        for z in (2.0, 3.5):
            m.box((0.1, 0, z), (0.14, 3.6, 0.1), "8a6038", "wood", 0.015)
    elif kind == "vents":
        m.box((0.25, 0, 4.1), (0.4, 4.0, 0.44), "f7f3ea", "paint", 0.06, 2)
        for y in (-1.2, 1.2):
            m.tube((0.44, y, 4.1), (0.52, y, 4.1), 0.2, BLUE_TILE, "paint", 18)
            m.tube((0.5, y, 4.1), (0.54, y, 4.1), 0.13, DARK, "rubber", 14)
        m.tube((0.14, -0.4, 1.9), (0.14, -0.4, 2.6), 0.1, "e5484d", "paint", 14, bevel=0.03)
    return m


def pillar():
    m = Model("pillar")
    m.box((0, 0, 0.14), (0.86, 0.86, 0.28), TERRACOTTA, "cloth", 0.03)
    m.tube((0, 0, 0.28), (0, 0, 2.7), 0.3, LIME, "cloth", 20, 0.26)
    for step in range(7):
        m.tube((0, 0, 0.42 + step * 0.1), (0, 0, 0.51 + step * 0.1), 0.315, BLUE_TILE if step % 2 else YELLOW, "shell", 20)
    m.tube((0, 0, 2.7), (0, 0, 2.95), 0.27, LIME, "cloth", 20, 0.42)
    m.box((0, 0, 3.02), (0.86, 0.86, 0.16), LIME, "cloth", 0.03)
    m.box((0, 0, 3.105), (0.8, 0.8, 0.012), TERRACOTTA, "cloth", 0)
    return m


def lamp():
    """A basket of rattan."""
    m = Model("lamp")
    m.tube((0, 0, 0.3), (0, 0, 1.6), 0.014, DARK, "rubber", 6)
    for step, (z, radius, tip) in enumerate(((-0.12, 0.48, 0.44), (-0.02, 0.44, 0.35), (0.08, 0.35, 0.23), (0.18, 0.23, 0.08))):
        m.tube((0, 0, z), (0, 0, z + 0.095), radius, "d9aa62" if step % 2 else "c08f4a", "wood", 20, tip)
    m.tube((0, 0, -0.13), (0, 0, -0.115), 0.38, "ffe2a8", "lamp", 20)
    return m


def deckchair():
    m = Model("deckchair")
    for y in (-0.3, 0.3):
        for tilt, x in ((52, -0.05), (-38, 0.1)):
            m.at(x, y, 0.36, 0, tilt)
            m.box((0, 0, 0), (0.05, 0.05, 1.15), PALE_WOOD, "wood", 0.008)
        m.at()
    for step in range(5):
        m.at(-0.34 + step * 0.17, 0, 0.62 - step * 0.115, 0, 34)
        m.box((0, 0, 0), (0.215, 0.56, 0.02), "f7f3ea" if step % 2 else "2f8fb8", "cloth", 0)
    m.at()
    return m


def parasol():
    m = Model("parasol")
    m.tube((0, 0, 0), (0, 0, 0.1), 0.28, LIME, "cloth", 14)
    m.tube((0, 0, 0.1), (0, 0, 2.1), 0.03, PALE_WOOD, "wood", 8)
    for step in range(8):
        a, b = math.radians(step * 45), math.radians((step + 1) * 45)
        roof = [(0, 0, 2.2), (math.cos(a) * 1.05, math.sin(a) * 1.05, 1.78), (math.cos(b) * 1.05, math.sin(b) * 1.05, 1.78)]
        under = [(x, y, z - 0.03) for x, y, z in roof]
        for points in (roof, under[::-1]):
            m.face(points, "f7f3ea" if step % 2 else "e5574d", "cloth")
    m.ball((0, 0, 2.22), (0.09, 0.09, 0.09), PALE_WOOD, "wood", 8)
    return m


def oranges():
    m = Model("oranges")
    for z in (0.17, 0.5):
        m.box((0, 0, z - 0.12), (0.9, 0.62, 0.03), PALE_WOOD, "wood", 0)
        for y in (-0.31, 0.31):
            m.box((0, y, z), (0.92, 0.03, 0.24), PALE_WOOD, "wood", 0.006)
        for x in (-0.45, 0.45):
            m.box((x, 0, z), (0.03, 0.62, 0.24), PALE_WOOD, "wood", 0.006)
    for column in range(5):
        for row in range(4):
            m.ball((-0.34 + column * 0.17, -0.22 + row * 0.15, 0.6 + 0.03 * ((column + row) % 2)), (0.17, 0.17, 0.17), "f28a1c", "shell", 7)
    return m


def amphora():
    m = Model("amphora")
    for (z, radius), (top, tip) in zip(((0.0, 0.13), (0.1, 0.2), (0.35, 0.32), (0.62, 0.26), (0.8, 0.11), (0.95, 0.1)),
                                       ((0.1, 0.2), (0.35, 0.32), (0.62, 0.26), (0.8, 0.11), (0.95, 0.1), (1.02, 0.17))):
        m.tube((0, 0, z), (0, 0, top), radius, TERRACOTTA, "cloth", 14, tip)
    for side in (-1, 1):
        m.tube((0, side * 0.22, 0.68), (0, side * 0.27, 0.86), 0.028, TERRACOTTA, "cloth", 7)
        m.tube((0, side * 0.27, 0.86), (0, side * 0.1, 0.92), 0.028, TERRACOTTA, "cloth", 7)
    m.tube((0, 0, 0.42), (0, 0, 0.5), 0.325, BLUE_TILE, "cloth", 14, 0.31)
    return m


def palm():
    m = Model("tree_palm")
    x, z = 0.0, 0.0
    for step in range(8):
        following = x + 0.02 * step
        m.tube((x, 0, z), (following, 0, z + 0.42), 0.13 - step * 0.007, "9a7650" if step % 2 else "86653f", "wood", 9, 0.105 - step * 0.007)
        x, z = following, z + 0.4
    for step in range(9):
        turn = step * 40
        for part, (reach, drop, size) in enumerate(((0.4, 0.12, 0.85), (1.0, -0.12, 0.75), (1.45, -0.55, 0.6))):
            m.at(x + math.cos(math.radians(turn)) * reach, math.sin(math.radians(turn)) * reach, z + drop, turn, (-8, 26, 52)[part])
            m.box((0, 0, 0), (size, 0.3 - part * 0.07, 0.03), "4f9a4a" if step % 2 else "3f8544", "cloth", 0.01)
    m.at()
    for step in range(3):
        m.ball((x + math.cos(step * 2.1) * 0.15, math.sin(step * 2.1) * 0.15, z - 0.08), (0.17, 0.17, 0.19), "6b4a2a", "cloth", 8)
    return m


def arcade():
    """Two tiles of terminal front: a white arch with a tiled roof."""
    m = Model("arcade")
    opening = [(math.cos(math.pi * s / 10) * 0.78, 1.55 + math.sin(math.pi * s / 10) * 0.78) for s in range(11)]
    outline = [(1.0, 0.0), (1.0, 2.8), (-1.0, 2.8), (-1.0, 0.0), (-0.78, 0.0)] + opening[::-1] + [(0.78, 0.0)]
    m.sweep(outline, line((-0.12, 0, 0), (0.12, 0, 0)), LIME, "cloth")
    m.box((0, 0, 1.2), (0.02, 1.6, 2.3), "9fd0de", "glass", 0)
    m.box((0.02, 0, 2.86), (0.62, 2.0, 0.1), LIME, "cloth", 0.02)
    for step in range(5):
        m.tube((-0.34, -0.8 + step * 0.4, 3.12), (0.44, -0.8 + step * 0.4, 2.92), 0.16, TERRACOTTA, "cloth", 9)
    m.box((0.13, 0, 0.14), (0.03, 2.0, 0.28), BLUE_TILE, "shell", 0)
    return m


def villa():
    m = Model("villa")
    for x, y, wide, deep, high in ((0, 0, 4.4, 5.0, 3.0), (-0.6, 1.0, 3.0, 2.6, 4.6)):
        m.box((x, y, high / 2), (wide, deep, high), LIME, "cloth", 0.03)
        m.sweep([(y - deep / 2 - 0.25, high), (y, high + 0.9), (y + deep / 2 + 0.25, high)], line((x - wide / 2 - 0.2, 0, 0), (x + wide / 2 + 0.25, 0, 0)), TERRACOTTA, "cloth")
    for y in (-1.7, -0.55, 0.6, 1.75):
        m.box((2.22, y, 1.9), (0.05, 0.6, 0.9), GLASS, "window", 0.02)
        for side in (-0.42, 0.42):
            m.box((2.25, y + side, 1.9), (0.05, 0.2, 0.95), "2f8fb8", "wood", 0)
        m.box((2.3, y, 1.38), (0.2, 0.7, 0.1), TERRACOTTA, "cloth", 0.02)
        m.ball((2.36, y, 1.5), (0.24, 0.66, 0.2), "e0479e", "cloth", 8)
    m.box((2.23, 0, 0.5), (0.05, 0.8, 1.0), "2f8fb8", "wood", 0.02)
    return m


def rug():
    """Woven in stripes, with tassels."""
    m = Model("rug")
    stripes = (BLUE_TILE, "f7f3ea", "f7f3ea", TERRACOTTA, "f7f3ea", YELLOW, "f7f3ea", TERRACOTTA, "f7f3ea", "f7f3ea", BLUE_TILE)
    for step, color in enumerate(stripes):
        m.box((0, -1.4 + step * 0.28, 0.018), (4.4, 0.28, 0.036), color, "cloth", 0)
    for side in (-1, 1):
        for step in range(16):
            m.box((side * 2.29, -1.42 + step * 0.19, 0.012), (0.2, 0.05, 0.02), "f7f3ea", "cloth", 0)
    return m


def fountain():
    """The middle of every square that has one."""
    m = Model("fountain")
    outside = [(math.cos(math.tau * s / 8 + math.pi / 8) * 1.45, math.sin(math.tau * s / 8 + math.pi / 8) * 1.45) for s in range(8)]
    m.slab([(x * 1.08, y * 1.08) for x, y in outside], 0, 0.12, TERRACOTTA, "cloth", 0.03)
    m.slab(outside, 0.12, 0.62, LIME, "cloth", 0.02)
    for index in range(8):
        a, b = outside[index], outside[(index + 1) % 8]
        for step in range(3):
            share = (step + 0.5) / 3
            x, y = a[0] + (b[0] - a[0]) * share, a[1] + (b[1] - a[1]) * share
            m.at(x * 1.004, y * 1.004, 0.37, 45 + index * 45)
            m.box((0, 0, 0), (0.03, 0.31, 0.34), BLUE_TILE if step % 2 else "f7f3ea", "shell", 0)
            m.box((0.018, 0, 0), (0.008, 0.13, 0.14), YELLOW, "shell", 0)
            m.at()
    m.slab([(x * 1.05, y * 1.05) for x, y in outside], 0.62, 0.72, TERRACOTTA, "cloth", 0.02)
    m.slab([(x * 0.86, y * 0.86) for x, y in outside], 0.72, 0.735, "4fc3d6", "glass")
    lathe(m, [(0.2, 0.7), (0.13, 0.9), (0.13, 1.2), (0.22, 1.3), (0.7, 1.46), (0.72, 1.52), (0.62, 1.53), (0.0, 1.5)], LIME, "cloth", 18)
    m.tube((0, 0, 1.5), (0, 0, 1.53), 0.6, "7fe0ec", "glass", 18)
    lathe(m, [(0.08, 1.5), (0.07, 1.8), (0.3, 1.92), (0.31, 1.96), (0, 1.97)], LIME, "cloth", 14)
    m.ball((0, 0, 2.05), (0.2, 0.2, 0.22), YELLOW, "shell", 10)
    for step in range(8):
        a = math.tau * step / 8
        for start, end in (((0.3, 1.94), (0.46, 1.78)), ((0.46, 1.78), (0.54, 1.53)), ((0.7, 1.5), (0.88, 1.26)), ((0.88, 1.26), (0.98, 0.73))):
            m.tube((math.cos(a) * start[0], math.sin(a) * start[0], start[1]), (math.cos(a) * end[0], math.sin(a) * end[0], end[1]), 0.022, "d8f4f8", "shell", 4)
    return m


def beach_bar():
    """Serves lemonade to people in vests."""
    m = Model("beach_bar")
    m.box((0, -0.45, 0.5), (2.7, 0.5, 1.0), "2f8fb8", "wood", 0.02)
    for step in range(9):
        m.box((-1.2 + step * 0.3, -0.72, 0.5), (0.26, 0.04, 0.94), "f7f3ea" if step % 2 else "3fa4cc", "wood", 0.01)
    m.box((0, -0.5, 1.03), (2.9, 0.75, 0.08), PALE_WOOD, "wood", 0.02)
    m.box((0, 0.62, 0.7), (2.5, 0.3, 1.4), PALE_WOOD, "wood", 0.02)
    for row in range(2):
        for step in range(8):
            m.tube((-1.05 + step * 0.3, 0.5, 1.4 if row else 0.8), (-1.05 + step * 0.3, 0.5, 1.68 if row else 1.08), 0.06, ("e5484d", "3f8544", YELLOW, "40b8b0")[(step + row) % 4], "shell", 6, 0.04)
    for x in (-1.3, 1.3):
        for y in (-0.7, 0.7):
            m.tube((x, y, 0), (x, y, 2.3), 0.055, PALE_WOOD, "wood", 8)
    for ring, (z, reach, tip) in enumerate(((2.2, 1.0, 0.66), (2.42, 0.72, 0.38), (2.64, 0.44, 0.06))):
        base = [(-1.85 * reach, -1.25 * reach), (1.85 * reach, -1.25 * reach), (1.85 * reach, 1.25 * reach), (-1.85 * reach, 1.25 * reach)]
        top = [(-1.85 * tip, -1.25 * tip), (1.85 * tip, -1.25 * tip), (1.85 * tip, 1.25 * tip), (-1.85 * tip, 1.25 * tip)]
        for side in range(4):
            a, b, c, d = base[side], base[(side + 1) % 4], top[(side + 1) % 4], top[side]
            sheet = lambda u, v, a=a, b=b, c=c, d=d, z=z: (  # noqa: E731
                (a[0] + (b[0] - a[0]) * u) * (1 - v) + (d[0] + (c[0] - d[0]) * u) * v,
                (a[1] + (b[1] - a[1]) * u) * (1 - v) + (d[1] + (c[1] - d[1]) * u) * v, z + v * 0.34 - 0.05 * (int(u * 12) % 2) * (1 - v))
            cloth(m, sheet, 12, 1, "d9aa62", "cloth", 0.05, ("d9aa62", "c99a52", "e2b973"))
    for index, x in enumerate((-0.8, 0.0, 0.8)):
        m.tube((x, -1.15, 0.62), (x, -1.15, 0.7), 0.2, ("e5574d", YELLOW, "40b8b0")[index], "strap", 14, bevel=0.02)
        m.tube((x, -1.15, 0), (x, -1.15, 0.62), 0.035, PALE_WOOD, "wood", 7)
        m.tube((x, -1.15, 0), (x, -1.15, 0.04), 0.17, PALE_WOOD, "wood", 12)
    for step in range(4):
        m.ball((-1.0 + step * 0.16, -0.5, 1.15), (0.15, 0.15, 0.15), "f28a1c", "shell", 8)
    m.tube((0.9, -0.5, 1.07), (0.9, -0.5, 1.32), 0.08, "ffe27a", "glass", 10)
    return m


def orange_tree():
    m = Model("orange_tree")
    lathe(m, [(0.3, 0), (0.42, 0.5), (0.48, 0.52), (0.48, 0.62), (0.4, 0.62), (0, 0.56)], TERRACOTTA, "cloth", 18)
    lathe(m, [(0.375, 0.2), (0.4, 0.34)], BLUE_TILE, "shell", 18)
    m.tube((0, 0, 0.5), (0, 0, 1.3), 0.06, "86653f", "wood", 8)
    for x, y, z, size, color in ((0, 0, 1.75, 1.15, "3f8544"), (0.3, 0.2, 1.6, 0.7, "4b9b57"), (-0.3, -0.15, 1.62, 0.75, "4b9b57"), (0.05, -0.25, 2.05, 0.7, "4b9b57")):
        m.ball((x, y, z), (size, size, size * 0.86), color, "cloth", 11)
    for step in range(12):
        a, b = step * 2.4, 0.5 * math.sin(step * 1.7)
        m.ball((math.cos(a) * 0.6 * math.cos(b), math.sin(a) * 0.6 * math.cos(b), 1.75 + math.sin(b) * 0.55), (0.15, 0.15, 0.15), "f28a1c", "shell", 7)
    return m


def wicker_sofa():
    m = Model("wicker_sofa")
    for step in range(3):
        m.box((0, 0.02, 0.1 + step * 0.1), (1.96, 0.86, 0.085), "c08f4a" if step % 2 else "d9aa62", "wood", 0.02)
    for step in range(4):
        m.box((0, 0.4, 0.42 + step * 0.1), (1.96, 0.12, 0.085), "c08f4a" if step % 2 else "d9aa62", "wood", 0.02)
        for x in (-0.95, 0.95):
            if step < 2:
                m.box((x, 0, 0.42 + step * 0.1), (0.12, 0.84, 0.085), "c08f4a" if step % 2 else "d9aa62", "wood", 0.02)
    for x in (-0.44, 0.44):
        cushion(m, (x, -0.04, 0.44), (0.85, 0.74, 0.18), "f7f3ea")
    for x, color in ((-0.62, BLUE_TILE), (-0.2, "f5a623"), (0.6, "e5574d")):
        m.at(x, 0.24, 0.68, 0, 0, -22)
        cushion(m, (0, 0, 0), (0.42, 0.16, 0.4), color)
    m.at()
    return m


def tile_table():
    m = Model("tile_table")
    m.tube((0, 0, 0.4), (0, 0, 0.47), 0.5, BLUE_TILE, "shell", 20, bevel=0.015)
    m.tube((0, 0, 0.47), (0, 0, 0.475), 0.42, "f7f3ea", "shell", 20)
    for step in range(8):
        m.at(0, 0, 0.478, step * 45)
        m.box((0.24, 0, 0), (0.24, 0.09, 0.006), YELLOW if step % 2 else BLUE_TILE, "shell", 0)
    m.at()
    for step in range(3):
        a = step * 2.09
        m.tube((math.cos(a) * 0.36, math.sin(a) * 0.36, 0), (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.4), 0.025, DARK, "metal", 6)
    for x, y, color in ((0.2, 0.15, "ffe27a"), (-0.18, 0.12, "ff9d6b")):
        m.tube((x, y, 0.48), (x, y, 0.66), 0.045, color, "glass", 9, 0.06)
    m.ball((0.02, -0.2, 0.53), (0.24, 0.18, 0.1), LIME, "cloth", 10)
    return m


def models():
    for kind in ("plain", "arch", "sun", "shutter", "boards", "vents"):
        yield wall(kind)
    for build in (pillar, lamp, deckchair, parasol, oranges, amphora, palm, arcade, villa, rug, fountain, beach_bar, orange_tree, wicker_sofa, tile_table):
        yield build()
    yield lighthouse("lighthouse_blue", LIME, (BLUE_TILE, LIME))


if __name__ == "__main__":
    export("costa", list(models()))
