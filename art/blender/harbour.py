"""Old Harbour City: brick vaults, cast iron and brass, cranes over the water.

Walls are modules of four tiles, five high, with the room at +x, like those in airport.py.
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from kit import DARK, GRAPHITE, WHITE, YELLOW, Model, export, line  # noqa: E402
from lighthouse import lighthouse  # noqa: E402
from shapes import cloth, flat, lathe, star  # noqa: E402

GLASS = "0d1a26"
PALE_WOOD = "c9935a"
LIME = "f1e9da"
COPPER, IRON = "c06b3e", "23262b"
BRICK, BRASS, OLD_GREEN = "8a5140", "c69a3f", "2f5d54"


def wall(kind):
    m = Model(f"wall_{kind}")
    m.box((-0.1, 0, 2.5), (0.2, 4.0, 5.0), BRICK, "brick", 0)
    m.box((0.06, 0, 0.22), (0.12, 4.0, 0.44), "6d6a66", "cloth", 0.03)
    for y in (-1.85, 1.85):
        m.box((0.08, y, 2.5), (0.2, 0.34, 4.6), BRICK, "brick", 0)
        m.box((0.12, y, 4.55), (0.3, 0.44, 0.24), "8a8378", "cloth", 0.03)
    m.box((0.08, 0, 4.82), (0.22, 4.0, 0.2), "8a8378", "cloth", 0.03)
    # Damp has crept up from the harbour.
    m.box((0.004, 0, 0.62), (0.008, 3.6, 0.4), "5f5a3f", "cloth", 0)
    if kind in ("arch", "porthole", "anchor"):
        steps = 12
        for step in range(steps):
            angle = math.pi * (step + 0.5) / steps
            m.at(0.07, math.cos(angle) * 1.42, 2.55 + math.sin(angle) * 1.42, 0, 0, math.degrees(angle) - 90)
            m.box((0, 0, 0), (0.14, 0.34, 0.3), "a4674f" if step % 2 else BRICK, "cloth", 0.02)
        m.at()
        for y in (-1.42, 1.42):
            m.box((0.07, y, 1.5), (0.14, 0.3, 2.1), BRICK, "brick", 0)
    if kind == "arch":
        shape = [(-1.27, 0.44), (1.27, 0.44), (1.27, 2.55)] + [(math.cos(math.pi * s / 10) * 1.27, 2.55 + math.sin(math.pi * s / 10) * 1.27) for s in range(1, 10)] + [(-1.27, 2.55)]
        m.sweep(shape, line((0.0, 0, 0), (0.012, 0, 0)), "2a1d1a", "cloth")
        for step in range(7):
            m.tube((0.06, -1.08 + step * 0.36, 0.44), (0.06, -1.08 + step * 0.36, 3.2), 0.03, IRON, "metal", 7)
        m.box((0.07, 0, 2.2), (0.05, 2.5, 0.08), IRON, "metal", 0.01)
    elif kind == "porthole":
        m.tube((0.02, 0, 2.5), (0.12, 0, 2.5), 0.78, BRASS, "metal", 28)
        m.tube((0.1, 0, 2.5), (0.14, 0, 2.5), 0.62, "8fd3d0", "lamp", 28)
        for step in range(8):
            angle = math.tau * step / 8
            m.tube((0.12, math.cos(angle) * 0.7, 2.5 + math.sin(angle) * 0.7), (0.16, math.cos(angle) * 0.7, 2.5 + math.sin(angle) * 0.7), 0.045, IRON, "metal", 6)
        m.box((0.15, 0, 2.5), (0.03, 1.26, 0.05), BRASS, "metal", 0)
    elif kind == "anchor":
        m.tube((0.14, 0, 1.75), (0.14, 0, 3.4), 0.075, IRON, "metal", 10)
        m.tube((0.14, -0.42, 3.05), (0.14, 0.42, 3.05), 0.055, IRON, "metal", 10)
        for step in range(8):
            a, b = (math.radians(200 + (i * 140 / 8)) for i in (step, step + 1))
            m.tube((0.14, math.cos(a) * 0.72, 2.45 + math.sin(a) * 0.72), (0.14, math.cos(b) * 0.72, 2.45 + math.sin(b) * 0.72), 0.07, IRON, "metal", 9)
        for step in range(10):
            a, b = math.tau * step / 10, math.tau * (step + 1) / 10
            m.tube((0.14, math.cos(a) * 0.15, 3.55 + math.sin(a) * 0.15), (0.14, math.cos(b) * 0.15, 3.55 + math.sin(b) * 0.15), 0.035, IRON, "metal", 7)
    elif kind == "pipes":
        for z, radius, color in ((3.9, 0.17, OLD_GREEN), (3.42, 0.1, BRASS), (3.16, 0.07, COPPER)):
            m.tube((0.26, -2.0, z), (0.26, 2.0, z), radius, color, "metal", 14)
            for y in (-1.2, 0.9):
                m.tube((0.26, y - 0.06, z), (0.26, y + 0.06, z), radius * 1.3, IRON, "metal", 12)
        for y in (-0.7, 0.2):
            m.tube((0.12, y, 2.1), (0.22, y, 2.1), 0.26, BRASS, "metal", 20)
            m.tube((0.21, y, 2.1), (0.23, y, 2.1), 0.21, "f6efdc", "paint", 20)
            m.at(0.235, y, 2.1, 0, 0, 40)
            m.box((0, 0, 0.07), (0.006, 0.02, 0.16), "d8343c", "paint", 0)
            m.at()
            m.tube((0.17, y, 2.36), (0.2, y, 3.1), 0.03, COPPER, "metal", 7)
    elif kind == "boiler":
        m.tube((0.42, 0.2, 0.5), (0.42, 0.2, 3.1), 0.62, OLD_GREEN, "metal", 22, bevel=0.12)
        for z in (0.9, 1.8, 2.7):
            m.tube((0.42, 0.2, z), (0.42, 0.2, z + 0.08), 0.64, BRASS, "metal", 22)
        m.tube((0.42, 0.2, 3.1), (0.42, 0.2, 4.9), 0.16, IRON, "metal", 12)
        m.tube((1.0, 0.2, 1.3), (1.08, 0.2, 1.3), 0.24, IRON, "metal", 16)
        m.tube((1.07, 0.2, 1.3), (1.09, 0.2, 1.3), 0.14, "ff8a3a", "lamp", 14)
    return m


def pillar():
    """A cast iron column with a fluted shaft."""
    m = Model("pillar")
    m.box((0, 0, 0.16), (0.84, 0.84, 0.32), "6d6a66", "cloth", 0.03)
    m.tube((0, 0, 0.32), (0, 0, 0.6), 0.34, OLD_GREEN, "metal", 16, 0.22)
    m.tube((0, 0, 0.6), (0, 0, 2.65), 0.2, OLD_GREEN, "metal", 10, 0.17)
    for z in (0.95, 2.3):
        m.tube((0, 0, z), (0, 0, z + 0.09), 0.25, BRASS, "metal", 16)
    m.tube((0, 0, 2.65), (0, 0, 2.95), 0.18, OLD_GREEN, "metal", 16, 0.4)
    m.box((0, 0, 3.03), (0.8, 0.8, 0.14), OLD_GREEN, "metal", 0.02)
    m.box((0, 0, 3.105), (0.76, 0.76, 0.012), BRASS, "metal", 0)
    return m


def lamp():
    """A ship's lamp in its cage."""
    m = Model("lamp")
    m.tube((0, 0, 0.2), (0, 0, 1.6), 0.02, IRON, "metal", 6)
    m.tube((0, 0, 0.06), (0, 0, 0.2), 0.36, BRASS, "metal", 20, 0.1)
    m.ball((0, 0, -0.08), (0.36, 0.36, 0.42), "ffd08a", "lamp", 14)
    for step in range(3):
        angle = math.radians(step * 60)
        x, y = math.cos(angle) * 0.22, math.sin(angle) * 0.22
        for side in (-1, 1):
            m.tube((x * side, y * side, 0.06), (x * side, y * side, -0.2), 0.014, IRON, "metal", 5)
            m.tube((x * side, y * side, -0.2), (0, 0, -0.34), 0.014, IRON, "metal", 5)
    return m


def rope():
    m = Model("rope")
    for step, (radius, count) in enumerate(((0.42, 18), (0.36, 16), (0.4, 18))):
        for turn in range(count):
            a, b = math.tau * turn / count, math.tau * (turn + 1) / count
            z = 0.08 + step * 0.13
            m.tube((math.cos(a) * radius, math.sin(a) * radius, z), (math.cos(b) * radius, math.sin(b) * radius, z), 0.075, "c9ab74" if turn % 2 else "b8965c", "cloth", 7)
    return m


def lobster_pots():
    m = Model("lobster_pots")
    for x, y, z in ((-0.3, 0, 0), (0.32, 0.05, 0), (0.0, 0.0, 0.42)):
        m.box((x, y, z + 0.03), (0.56, 0.8, 0.05), PALE_WOOD, "wood", 0)
        for step in range(5):
            for part in range(6):
                a, b = math.pi * part / 6, math.pi * (part + 1) / 6
                at = y - 0.36 + step * 0.18
                m.tube((x + math.cos(a) * 0.26, at, z + 0.05 + math.sin(a) * 0.32), (x + math.cos(b) * 0.26, at, z + 0.05 + math.sin(b) * 0.32), 0.016, "a9834e", "wood", 4)
        for part in range(1, 6):
            a = math.pi * part / 6
            m.box((x + math.cos(a) * 0.26, y, z + 0.05 + math.sin(a) * 0.32), (0.02, 0.76, 0.02), "8a6038", "wood", 0)
    m.ball((0.62, -0.4, 0.14), (0.28, 0.28, 0.28), "f0742b", "shell", 10)
    return m


def buoys():
    m = Model("buoys")
    for x, y, size, color in ((-0.25, 0.1, 0.62, "e5484d"), (0.35, -0.12, 0.5, YELLOW), (0.1, 0.42, 0.42, WHITE)):
        m.ball((x, y, size / 2), (size, size, size), color, "shell", 14)
        m.tube((x, y, size / 2 - 0.05), (x, y, size / 2 + 0.05), size / 2 + 0.006, WHITE if color != WHITE else "2f7de1", "shell", 16)
        m.tube((x, y, size), (x, y, size + 0.1), 0.05, IRON, "metal", 8)
    return m


def crane():
    m = Model("dock_crane")
    for x in (-1.3, 1.3):
        for y in (-1.3, 1.3):
            m.tube((x, y, 0), (x * 0.6, y * 0.6, 4.4), 0.12, OLD_GREEN, "paint", 6)
        m.box((x * 0.8, 0, 2.2), (0.12, 2.3, 0.12), OLD_GREEN, "paint", 0.01)
    m.box((0, 0, 4.5), (2.2, 2.2, 0.24), OLD_GREEN, "paint", 0.03)
    m.box((-0.5, 0, 5.4), (1.9, 1.5, 1.5), "b8402f", "paint", 0.06)
    m.box((0.48, 0, 5.6), (0.06, 1.2, 0.7), GLASS, "window", 0.02)
    m.tube((-1.4, 0, 5.4), (-2.0, 0, 5.4), 0.6, GRAPHITE, "paint", 14)
    for y in (-0.45, 0.45):
        m.tube((0.4, y, 5.2), (5.6, y * 0.3, 9.8), 0.08, "b8402f", "paint", 6)
        m.tube((0.0, y, 6.2), (0.2, y, 8.2), 0.06, "b8402f", "paint", 6)
        m.tube((0.2, y, 8.2), (5.6, y * 0.3, 9.8), 0.025, DARK, "rubber", 5)
    for step in range(8):
        share = (step + 0.5) / 8
        m.box((0.4 + 5.2 * share, 0, 5.2 + 4.6 * share), (0.07, 0.9 - 0.62 * share, 0.07), "b8402f", "paint", 0)
    m.tube((5.6, 0, 9.8), (5.6, 0, 4.2), 0.025, DARK, "rubber", 5)
    m.box((5.6, 0, 3.9), (1.1, 0.9, 0.7), PALE_WOOD, "wood", 0.02)
    return m


def warehouse():
    """Three gables in a row, the loading doors above each other."""
    m = Model("warehouse")
    for index, (color, trim) in enumerate(((BRICK, "e6d9bf"), ("7d4a3a", "e6d9bf"), ("b06a45", "f1e9da"))):
        y = (index - 1) * 2.7
        high = (4.2, 4.9, 4.4)[index]
        m.box((0, y, high / 2), (3.6, 2.6, high), color, "brick", 0)
        m.sweep([(y - 1.3, high), (y - 0.9, high + 0.5), (y - 0.9, high + 0.9), (y - 0.4, high + 0.9), (y - 0.4, high + 1.5), (y + 0.4, high + 1.5),
                 (y + 0.4, high + 0.9), (y + 0.9, high + 0.9), (y + 0.9, high + 0.5), (y + 1.3, high)], line((1.55, 0, 0), (1.85, 0, 0)), trim, "cloth")
        m.sweep([(y - 1.3, high), (y, high + 1.3), (y + 1.3, high)], line((-1.8, 0, 0), (1.55, 0, 0)), "4a4f57", "cloth")
        for level in range(3):
            z = 0.75 + level * 1.35
            m.box((1.82, y, z), (0.05, 0.62, 0.95), OLD_GREEN, "wood", 0.02)
            for side in (-0.78, 0.78):
                m.box((1.82, y + side, z), (0.05, 0.4, 0.62), GLASS, "window", 0.02)
                m.box((1.84, y + side, z - 0.36), (0.09, 0.5, 0.07), trim, "cloth", 0)
        m.box((2.2, y, high + 1.1), (0.9, 0.1, 0.1), IRON, "metal", 0)
    return m


def ship():
    m = Model("ship")
    hull = [(-4.2, 0), (-3.9, 0.85), (-1.5, 1.15), (1.8, 1.05), (3.6, 0.5), (4.6, 0)]
    around = hull + [(x, -y) for x, y in reversed(hull[1:-1])]
    m.slab([(x * 0.93, y * 0.8) for x, y in around], -0.4, 0.3, "7a2d2a", "paint")
    m.slab(around, 0.3, 1.0, "1f3f5a", "paint", 0.05)
    m.slab([(x * 1.01, y * 1.03) for x, y in around], 0.95, 1.06, "f1e9da", "paint")
    m.slab([(x * 0.94, y * 0.9) for x, y in around], 1.06, 1.08, PALE_WOOD, "wood")
    m.box((-2.3, 0, 1.6), (1.9, 1.3, 1.0), "f1e9da", "paint", 0.05)
    m.box((-1.9, 0, 2.3), (1.1, 1.1, 0.6), "f1e9da", "paint", 0.05)
    m.box((-1.33, 0, 2.35), (0.04, 0.9, 0.3), GLASS, "window", 0)
    m.tube((-2.8, 0, 2.1), (-2.8, 0, 3.4), 0.28, "e5743a", "paint", 14, 0.25)
    m.tube((-2.8, 0, 3.1), (-2.8, 0, 3.42), 0.285, DARK, "paint", 14)
    m.tube((1.2, 0, 1.0), (1.2, 0, 5.2), 0.07, PALE_WOOD, "wood", 8)
    m.tube((1.2, 0, 1.6), (3.4, 0, 3.8), 0.05, PALE_WOOD, "wood", 8)
    for x, z in ((4.4, 1.1), (-2.6, 2.6)):
        m.tube((1.2, 0, 5.1), (x, 0, z), 0.018, DARK, "rubber", 4)
    m.box((0.6, 0, 1.3), (1.3, 1.0, 0.5), "c98b3a", "wood", 0.02)
    return m


def bollard():
    m = Model("bollard")
    m.tube((0, 0, 0), (0, 0, 0.34), 0.16, IRON, "metal", 12, 0.12)
    m.ball((0, 0, 0.4), (0.42, 0.42, 0.24), IRON, "metal", 12)
    return m


def iron_front():
    """Two tiles of terminal front: a cast iron arch filled with small panes."""
    m = Model("iron_front")
    m.box((0, 0, 1.3), (0.02, 1.94, 2.6), "9cc4bf", "glass", 0)
    for y in (-1.0, -0.5, 0, 0.5, 1.0):
        m.box((0, y, 1.35), (0.14 if abs(y) == 1.0 else 0.06, 0.1 if abs(y) == 1.0 else 0.04, 2.7), OLD_GREEN, "metal", 0.01)
    for z in (0.75, 1.3, 1.85):
        m.box((0, 0, z), (0.05, 2.0, 0.04), OLD_GREEN, "metal", 0)
    for step in range(10):
        a, b = math.pi * step / 10, math.pi * (step + 1) / 10
        m.tube((0, math.cos(a) * 0.95, 1.85 + math.sin(a) * 0.8), (0, math.cos(b) * 0.95, 1.85 + math.sin(b) * 0.8), 0.045, BRASS, "metal", 6)
    m.box((0, 0, 0.18), (0.2, 2.0, 0.36), BRICK, "brick", 0)
    m.box((0, 0, 2.74), (0.24, 2.0, 0.14), OLD_GREEN, "metal", 0.02)
    return m


def leather_bench():
    m = Model("leather_bench")
    m.box((0.02, 0, 0.24), (0.42, 1.7, 0.14), "7a3b2a", "strap", 0.05, 2)
    m.box((-0.2, 0, 0.5), (0.12, 1.7, 0.46), "7a3b2a", "strap", 0.05, 2)
    for y in (-0.8, 0.8):
        m.box((-0.02, y, 0.2), (0.5, 0.07, 0.4), OLD_GREEN, "metal", 0.02)
    return m


def rug():
    """Came with a ship that never paid its fee."""
    m = Model("rug")
    m.box((0, 0, 0.012), (4.4, 3.2, 0.024), "34343c", "cloth", 0)
    m.box((0, 0, 0.028), (4.05, 2.85, 0.01), "5f4a45", "cloth", 0)
    m.box((0, 0, 0.036), (3.5, 2.3, 0.008), "34343c", "cloth", 0)
    m.box((0, 0, 0.042), (3.34, 2.14, 0.008), "6a5048", "cloth", 0)
    for step in range(20):
        for side in (-1, 1):
            m.at(-1.9 + step * 0.2, side * 1.29, 0.0345, 45)
            flat(m, 0, 0, 0, 0.1, 0.1, "ab9468")
    for step in range(12):
        for side in (-1, 1):
            m.at(side * 1.89, -1.1 + step * 0.2, 0.0345, 45)
            flat(m, 0, 0, 0, 0.1, 0.1, "ab9468")
    m.at()
    for reach, color, z in ((1.0, "34343c", 0.049), (0.78, "ab9468", 0.055), (0.56, "5f4a45", 0.061), (0.3, "cfc3a8", 0.067)):
        m.slab([(-1.35 * reach, 0), (0, -0.92 * reach), (1.35 * reach, 0), (0, 0.92 * reach)], z - 0.004, z, color, "cloth")
    for x in (-1.3, 1.3):
        for y in (-0.8, 0.8):
            m.slab([(x + a * 0.8, y + b * 0.8) for a, b in star(0.3, 6, 0.5)], 0.046, 0.052, "ab9468", "cloth")
    for step in range(22):
        for side in (-1, 1):
            m.box((side * 2.27, -1.52 + step * 0.145, 0.01), (0.16, 0.05, 0.014), "cfc3a8", "cloth", 0)
    return m


def dinghy():
    """A rowing boat on trestles. It has been nearly finished for years."""
    m = Model("dinghy")
    ribs = 12

    def half(share):
        return 0.68 * math.sin(math.pi * min(0.22 + share * 0.78, 1.0)) ** 0.7

    def outer(u, v):
        x = -1.7 + u * 3.4
        angle = (v - 0.5) * math.pi
        wide, sheer = max(half(u), 0.02), 0.1 * (u * 2 - 0.9) ** 2
        return (x + 0.1 * u, math.sin(angle) * wide, 0.56 + sheer + 0.52 * (1 - math.cos(angle) ** 0.8) if abs(v - 0.5) < 0.499 else 1.08 + sheer)

    cloth(m, outer, ribs, 10, "56758c", "wood", 0.045)
    for step in range(ribs):
        for v in (0.0, 1.0):
            a, b = outer(step / ribs, v), outer((step + 1) / ribs, v)
            m.tube(a, b, 0.045, "f1e9da", "paint", 6)
    m.box((-1.68, 0, 0.93), (0.06, 0.88, 0.5), "f1e9da", "paint", 0.02)
    for x in (-0.8, 0.1, 0.9):
        m.box((x, 0, 0.92), (0.24, 1.1 if x < 0.5 else 0.7, 0.05), PALE_WOOD, "wood", 0.01)
    for side in (-1, 1):
        m.tube((-1.2, side * 0.3, 1.02), (1.1, side * 0.16, 1.05), 0.03, PALE_WOOD, "wood", 7)
        m.box((-1.35, side * 0.32, 1.02), (0.5, 0.15, 0.025), "b8402f", "paint", 0.01)
    for x in (-0.95, 0.85):
        m.box((x, 0, 0.52), (0.12, 1.3, 0.1), "8a6038", "wood", 0.01)
        for y in (-0.52, 0.52):
            for tilt in (-14, 14):
                m.at(x + tilt * 0.008, y, 0.24, 0, -tilt)
                m.box((0, 0, 0), (0.07, 0.08, 0.52), "8a6038", "wood", 0.008)
        m.at()
    m.tube((0.4, -0.85, 0), (0.4, -0.85, 0.24), 0.13, "f1e9da", "metal", 12)
    m.tube((0.4, -0.85, 0.235), (0.4, -0.85, 0.25), 0.115, "2f6fb3", "shell", 12)
    return m


def net_rack():
    """Nets that dry, with their floats."""
    m = Model("net_rack")
    for x in (-1.3, 0, 1.3):
        for tilt in (-16, 16):
            m.at(x, tilt * 0.016, 0.8, 0, 0, tilt)
            m.box((0, 0, 0), (0.09, 0.08, 1.72), "8a6038", "wood", 0.01)
    m.at()
    m.tube((-1.5, 0, 1.6), (1.5, 0, 1.6), 0.05, PALE_WOOD, "wood", 8)
    for side in (-1, 1):
        for step in range(15):
            x = -1.35 + step * 0.193
            low = 0.3 + 0.12 * math.sin(step * 1.3)
            m.tube((x, side * 0.05, 1.63), (x + 0.05 * math.sin(step), side * (0.5 - low * 0.2), low), 0.014, "4f8f86", "cloth", 4)
        for step in range(5):
            z = 1.4 - step * 0.24
            m.tube((-1.35, side * (0.05 + (1.63 - z) * 0.31), z), (1.35, side * (0.05 + (1.63 - z) * 0.31), z), 0.014, "4f8f86", "cloth", 4)
        for step in range(6):
            m.ball((-1.2 + step * 0.48, side * 0.5, 0.32 + 0.12 * math.sin(step * 3.3)), (0.17, 0.17, 0.17), "f0742b" if step % 2 else YELLOW, "shell", 8)
    return m


def barrel_table():
    """Two stools, a barrel, a bottle ship."""
    m = Model("barrel_table")
    lathe(m, [(0.34, 0), (0.42, 0.22), (0.44, 0.45), (0.42, 0.68), (0.34, 0.9), (0, 0.9)], "8a6038", "wood", 16)
    for z, radius in ((0.12, 0.392), (0.3, 0.438), (0.58, 0.438), (0.76, 0.395)):
        lathe(m, [(radius, z), (radius, z + 0.05)], IRON, "metal", 16)
    m.tube((0, 0, 0.9), (0, 0, 0.95), 0.6, PALE_WOOD, "wood", 20, bevel=0.015)
    m.tube((-0.2, 0.12, 1.02), (0.12, 0.12, 1.02), 0.08, "9fd8d2", "glass", 12)
    m.tube((0.12, 0.12, 1.02), (0.26, 0.12, 1.02), 0.03, "9fd8d2", "glass", 8)
    m.box((-0.05, 0.12, 1.02), (0.14, 0.03, 0.07), "b8402f", "paint", 0)
    for x, y in ((0.3, -0.2), (-0.25, -0.28)):
        m.tube((x, y, 0.95), (x, y, 1.08), 0.05, BRASS, "metal", 9)
    for x, y, color in ((-0.95, 0.1, "b8402f"), (0.85, 0.35, OLD_GREEN), (0.3, -0.95, "c98b3a")):
        lathe(m, [(0.17, 0), (0.22, 0.2), (0.17, 0.44), (0, 0.44)], "8a6038", "wood", 12, (x, y, 0))
        m.tube((x, y, 0.44), (x, y, 0.52), 0.21, color, "strap", 14, bevel=0.025)
    return m


def ship_stove():
    """Warm feet for everybody who comes in from the rain."""
    m = Model("ship_stove")
    m.tube((0, 0, 0), (0, 0, 0.06), 0.72, "8a5140", "cloth", 20)
    lathe(m, [(0.3, 0.06), (0.42, 0.2), (0.46, 0.5), (0.42, 0.85), (0.3, 1.0), (0.32, 1.04), (0.32, 1.1), (0.14, 1.12)], IRON, "metal", 18)
    m.tube((0, 0, 1.1), (0, 0, 3.0), 0.12, IRON, "metal", 12)
    for z in (1.5, 2.3):
        m.tube((0, 0, z), (0, 0, z + 0.07), 0.145, BRASS, "metal", 12)
    m.box((0, -0.44, 0.5), (0.42, 0.08, 0.36), BRASS, "metal", 0.02)
    m.box((0, -0.485, 0.5), (0.32, 0.02, 0.26), "ff8a3a", "lamp", 0)
    for step in range(4):
        m.box((-0.12 + step * 0.08, -0.5, 0.5), (0.018, 0.02, 0.27), IRON, "metal", 0)
    lathe(m, [(0.13, 1.12), (0.16, 1.2), (0.1, 1.3), (0, 1.32)], "2f6fb3", "shell", 12, (0.18, -0.16, 0))
    for step in range(5):
        m.tube((0.6 + (step % 3) * 0.13 - (step // 3) * -0.06, -0.3, 0.08 + (step // 3) * 0.13), (0.6 + (step % 3) * 0.13 - (step // 3) * -0.06, 0.3, 0.08 + (step // 3) * 0.13), 0.065, "a9834e", "wood", 8)
    return m


def ship_helm():
    m = Model("ship_helm")
    m.box((0, 0, 0.06), (0.9, 0.7, 0.12), "8a6038", "wood", 0.02)
    m.box((0, 0.12, 0.6), (0.34, 0.3, 1.0), "8a6038", "wood", 0.03)
    m.tube((0, -0.25, 1.05), (0, 0.2, 1.05), 0.09, BRASS, "metal", 12)
    count = 16
    for step in range(count):
        a, b = math.tau * step / count, math.tau * (step + 1) / count
        m.tube((math.cos(a) * 0.55, -0.2, 1.05 + math.sin(a) * 0.55), (math.cos(b) * 0.55, -0.2, 1.05 + math.sin(b) * 0.55), 0.045, "a9834e", "wood", 7)
    for step in range(8):
        a = math.tau * step / 8
        m.tube((0, -0.2, 1.05), (math.cos(a) * 0.78, -0.2, 1.05 + math.sin(a) * 0.78), 0.03, PALE_WOOD, "wood", 6, 0.036)
    lathe(m, [(0.2, 1.1), (0.24, 1.3), (0.16, 1.44), (0, 1.48)], BRASS, "metal", 14, (0, 0.16, 0))
    return m


def models():
    for kind in ("plain", "arch", "porthole", "anchor", "pipes", "boiler"):
        yield wall(kind)
    for build in (pillar, lamp, rope, lobster_pots, buoys, crane, warehouse, ship, bollard, iron_front, leather_bench, rug, dinghy, net_rack, barrel_table, ship_stove, ship_helm):
        yield build()
    yield lighthouse("lighthouse_red", "6d6a66", ("b8402f", LIME))


if __name__ == "__main__":
    export("harbour", list(models()))
