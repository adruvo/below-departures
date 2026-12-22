"""What makes Aurora North a place to stay in: the warm corner, the kennel and the depot of the
expedition.

The building itself is aurora.py. Stove, shop, bear and windows are aurora_front.py. Backs are at +y,
so at turn 0 everything looks to the camera.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from aurora import ALU, AMBER, AURORA_GREEN, AURORA_TEAL, BIRCH, BIRCH_DARK, FROST, HIDE, HIDE_PALE, ICE, NAVY, ORANGE, SNOW, husky_at  # noqa: E402
from craft import cushion, flat, lathe  # noqa: E402
from forms import calm, facets, hoop, rod, triangles, turned  # noqa: E402
from kit import DARK, GRAPHITE, WHITE, YELLOW, Model, export  # noqa: E402

RED, BLUE, WOOL = "d8343c", "2a6ea6", "efe6d6"
IRON = "2a2d33"


def fur(m, x, y, z, long, wide, color, seed, turn=0.0, spots=None):
    """A hide with a ragged edge that lies flat."""
    rng = random.Random(seed)
    m.at(x, y, z, turn)
    for scale, lift, paint in ((1.0, 0.012, color), (0.8, 0.02, spots or color)):
        points = []
        for step in range(22):
            a = math.tau * step / 22
            legs = 1.0 + 0.2 * abs(math.sin(a * 2.0)) ** 3
            reach = scale * legs * rng.uniform(0.92, 1.04) / 2
            points.append((math.cos(a) * long * reach, math.sin(a) * wide * reach))
        m.slab(points, 0.0, lift, paint, "cloth")
    m.at()


def fur_rug():
    """Four hides sewn together in front of a fire."""
    m = Model("fur_rug")
    fur(m, -0.95, 0.5, 0, 2.6, 1.9, HIDE_PALE, 1, 8, "e6dac4")
    fur(m, 1.0, 0.55, 0.006, 2.5, 1.9, HIDE, 2, -12, "a08464")
    fur(m, -0.8, -0.75, 0.012, 2.5, 1.8, "77808a", 3, -6, "97a0a9")
    fur(m, 1.05, -0.7, 0.018, 2.6, 1.8, "eee7da", 4, 10, "fbf7ee")
    return m


def fur_sofa():
    """Birch logs, thick cushions and everything warm that the crew could find."""
    m = Model("fur_sofa")
    for x in (-1.05, 1.05):
        m.tube((x, -0.42, 0.42), (x, 0.46, 0.42), 0.12, BIRCH, "wood", 10)
        for y in (-0.36, 0.4):
            m.tube((x, y, 0), (x, y, 0.5), 0.075, BIRCH_DARK, "wood", 8)
    m.box((0, 0, 0.26), (2.0, 0.8, 0.1), BIRCH, "wood", 0.02)
    for x in (-0.5, 0.5):
        cushion(m, (x, -0.04, 0.4), (0.98, 0.78, 0.22), "46637e")
        m.at(x, 0.36, 0.72, 0, 0, -14)
        cushion(m, (0, 0, 0), (0.96, 0.2, 0.6), "46637e")
    m.at()
    # Hides hang over the back and the seat, a blanket with stripes over one arm.
    for x, wide, color in ((-0.42, 0.9, HIDE_PALE), (0.62, 0.6, "8a939b")):
        m.at(x, 0.4, 0.98, 0, 0, -14)
        m.box((0, -0.02, 0.06), (wide, 0.32, 0.07), color, "cloth", 0.03, 2)
        m.box((0, -0.15, -0.26), (wide * 0.9, 0.06, 0.6), color, "cloth", 0.025, 2)
        m.at()
        m.box((x, -0.1, 0.53), (wide * 0.94, 0.66, 0.06), color, "cloth", 0.028, 2)
    for step, color in enumerate((RED, WOOL, RED, WOOL, NAVY)):
        m.box((1.05, -0.3 + step * 0.14, 0.555), (0.32, 0.14, 0.03), color, "cloth", 0)
        m.box((1.19, -0.3 + step * 0.14, 0.4), (0.03, 0.14, 0.32), color, "cloth", 0)
    return m


def basket(m, x, y, turn, coat, sleeps=True):
    m.at(x, y, 0, turn)
    lathe(m, [(0.0, 0.03), (0.44, 0.03), (0.5, 0.2), (0.44, 0.22), (0.4, 0.09), (0.0, 0.09)], BIRCH_DARK, "cloth", 9)
    hoop(m, (0, 0, 0.21), 0.47, 0.035, BIRCH, "cloth", "z", 9, 3)
    m.tube((0, 0, 0.08), (0, 0, 0.12), 0.4, RED if sleeps else BLUE, "cloth", 11)
    m.at()
    if coat:
        husky_at(m, x, y, 0.1, coat, turn + 20, sleeps)


def husky_baskets():
    """The team has a day off: three beds, two in use, one dog that waits for a plane."""
    m = Model("husky_baskets")
    basket(m, -0.95, 0.1, 10, "56616d")
    basket(m, 0.15, 0.3, 150, "3a424c")
    basket(m, 1.15, 0.0, 0, "")
    husky_at(m, 0.95, -0.72, 0, "8a6a4c", 200)
    for x, color in ((-0.5, ORANGE), (-0.12, BLUE)):
        lathe(m, [(0.17, 0.0), (0.13, 0.1), (0.1, 0.1), (0.0, 0.05)], color, "shell", 8, (x, -0.66, 0))
        m.tube((x, -0.66, 0.05), (x, -0.66, 0.075), 0.09, HIDE if color == ORANGE else FROST, "cloth", 9)
    return m


def crate_at(m, x, y, z, wide, deep, high, turn=0.0, mark=ORANGE):
    """A crate that crossed the ice: planks, battens, a band of colour and a stencilled arrow."""
    m.at(x, y, z, turn)
    m.box((0, 0, high / 2), (wide, deep, high), BIRCH, "wood", 0.015)
    for level in (0.06, high - 0.06):
        m.box((0, 0, level), (wide + 0.05, deep + 0.05, 0.09), BIRCH_DARK, "wood", 0.01)
    for side in (-1, 1):
        for end in (-1, 1):
            m.box((side * wide / 2, end * deep / 2, high / 2), (0.09, 0.09, high), BIRCH_DARK, "wood", 0)
    m.box((0, 0, high * 0.5), (wide + 0.012, deep + 0.012, high * 0.2), mark, "paint", 0)
    up = high * 0.72
    m.face([(-0.07, -deep / 2 - 0.012, up), (0.07, -deep / 2 - 0.012, up), (0.0, -deep / 2 - 0.012, up + 0.1)], DARK, "paint")
    m.at()


def expedition_crates():
    m = Model("expedition_crates")
    crate_at(m, -0.55, 0.15, 0, 1.2, 0.9, 0.8, 4)
    crate_at(m, 0.75, 0.2, 0, 1.0, 0.95, 0.66, -8, BLUE)
    crate_at(m, -0.3, 0.2, 0.8, 0.9, 0.7, 0.56, 12, RED)
    crate_at(m, 0.55, -0.68, 0, 0.7, 0.55, 0.42, 20)
    # Rope, an ice axe and a pair of snow shoes on top.
    for step in range(3):
        hoop(m, (0.85, 0.25, 0.7 + step * 0.05), 0.22 - step * 0.015, 0.03, WOOL, "cloth", "z", 16, 5)
    m.at(-0.3, 0.2, 1.39, 30)
    for side in (-0.13, 0.13):
        hoop(m, (0, side, 0.02), 0.13, 0.018, BIRCH_DARK, "wood", "z", 12, 4)
        m.box((-0.2, side, 0.02), (0.22, 0.04, 0.025), BIRCH_DARK, "wood", 0)
    m.at()
    return m


def supply_shelf():
    """Provisions for a winter: tins, sacks, skis and a lantern that burns all night."""
    m = Model("supply_shelf")
    for x in (-1.1, 0.0, 1.1):
        for y in (-0.28, 0.28):
            m.box((x, y, 0.95), (0.07, 0.07, 1.9), ALU, "metal", 0)
    for z in (0.14, 0.74, 1.34):
        m.box((0, 0, z), (2.3, 0.62, 0.06), BIRCH, "wood", 0.01)
    m.box((0, 0, 1.92), (2.36, 0.68, 0.08), ORANGE, "paint", 0.02)
    m.box((0, 0, 1.98), (2.3, 0.64, 0.06), SNOW, "cloth", 0.025)
    rng = random.Random(5)
    for z in (0.17, 0.77, 1.37):
        x = -1.0
        while x < 0.95:
            kind = rng.randrange(4)
            wide = (0.3, 0.44, 0.24, 0.5)[kind]
            if x + wide > 1.05 or x < 0.0 < x + wide:
                x += 0.1
                continue
            middle = x + wide / 2
            if kind == 0:
                for step in range(2):
                    m.tube((middle, -0.1, z + step * 0.17), (middle, -0.1, z + 0.16 + step * 0.17), 0.12, (RED, ALU)[step], "metal", 10)
            elif kind == 1:
                cushion(m, (middle, 0, z + 0.17), (0.42, 0.46, 0.34), WOOL)
                m.tube((middle, 0, z + 0.3), (middle, 0, z + 0.4), 0.05, BIRCH_DARK, "cloth", 6)
            elif kind == 2:
                m.box((middle, 0, z + 0.2), (0.22, 0.44, 0.38), (BLUE, ORANGE, NAVY)[rng.randrange(3)], "paint", 0.03)
            else:
                m.tube((middle - 0.2, 0, z + 0.15), (middle + 0.2, 0, z + 0.15), 0.14, (BLUE, RED)[rng.randrange(2)], "cloth", 10)
            x += wide + 0.05
    for side, color in ((1.24, RED), (1.32, YELLOW)):
        m.box((side, -0.1, 1.02), (0.04, 0.1, 2.0), color, "paint", 0.01)
        m.box((side, -0.14, 2.06), (0.04, 0.1, 0.16), color, "paint", 0.01)
    m.tube((-0.55, -0.1, 2.01), (-0.55, -0.1, 2.2), 0.1, AMBER, "lamp", 10)
    m.tube((-0.55, -0.1, 2.2), (-0.55, -0.1, 2.28), 0.12, IRON, "metal", 10, 0.03)
    return m


def map_table():
    """The ice sheet in relief, with the route of this year in flags."""
    m = Model("map_table")
    m.box((0, 0, 0.78), (2.7, 1.8, 0.1), BIRCH, "wood", 0.025)
    for x in (-1.15, 1.15):
        for y in (-0.7, 0.7):
            m.box((x, y, 0.38), (0.13, 0.13, 0.76), BIRCH_DARK, "wood", 0.02)
    m.box((0, 0, 0.3), (2.3, 0.1, 0.1), BIRCH_DARK, "wood", 0.01)
    m.box((0, 0.02, 0.84), (2.4, 1.5, 0.03), "3f86a8", "shell", 0.01)
    rng = random.Random(12)
    columns, rows = 14, 9
    grid = []
    for a in range(columns + 1):
        edge = []
        for b in range(rows + 1):
            u, v = a / columns * 2 - 1, b / rows * 2 - 1
            shore = 1.0 - (u * u * 0.95 + v * v * 1.05) + 0.24 * math.sin(a * 1.1) * math.cos(b * 0.9)
            high = max(shore, 0.0) ** 0.6 * 0.24 * (0.7 + 0.5 * rng.random())
            edge.append((u * 1.12, v * 0.68 + 0.02, 0.856 + (high if shore > 0 else -0.02)))
        grid.append(edge)
    faces = []
    for near, far in zip(grid, grid[1:]):
        for b in range(rows):
            faces.append((near[b], far[b], far[b + 1]))
            faces.append((near[b], far[b + 1], near[b + 1]))
    facets(m, faces, SNOW, "paint")
    route = [(-0.8, -0.3), (-0.45, -0.1), (-0.1, -0.22), (0.25, 0.05), (0.62, 0.22)]
    for step, (x, y) in enumerate(route):
        m.tube((x, y, 0.95), (x, y, 1.38), 0.012, DARK, "metal", 4)
        m.face([(x, y, 1.38), (x + 0.17, y, 1.32), (x, y, 1.25)], RED if step < 4 else AURORA_GREEN, "cloth")
        m.face([(x, y + 0.004, 1.25), (x + 0.17, y + 0.004, 1.32), (x, y + 0.004, 1.38)], RED if step < 4 else AURORA_GREEN, "cloth")
    m.tube((1.1, -0.6, 0.84), (1.1, -0.6, 0.98), 0.07, ORANGE, "shell", 10)
    for y in (0.6, 0.72):
        m.tube((-1.2, y, 0.89), (-0.35, y + 0.04, 0.89), 0.05, WOOL, "paint", 8)
    # The lamp leans over the ice.
    rod(m, [(1.2, 0.75, 0.82), (1.2, 0.75, 1.85), (0.5, 0.45, 2.0)], 0.03, IRON, "metal", 6)
    turned(m, (0.5, 0.45, 1.74), [(0.3, 0.0), (0.26, 0.1), (0.08, 0.26)], ORANGE, "paint", 14)
    m.tube((0.5, 0.45, 1.74), (0.5, 0.45, 1.77), 0.25, "ffd9a0", "lamp", 14)
    return m


def spare_heaters():
    """Two blowers on a pallet. When the big one fails, there is an hour to connect them."""
    m = Model("spare_heaters")
    for y in (-0.42, 0.0, 0.42):
        m.box((0, y, 0.06), (2.2, 0.14, 0.12), BIRCH_DARK, "wood", 0)
    for step in range(6):
        m.box((-0.95 + step * 0.38, 0, 0.14), (0.26, 1.1, 0.04), BIRCH, "wood", 0)
    for x, color in ((-0.56, ORANGE), (0.56, ORANGE)):
        m.tube((x, -0.52, 0.62), (x, 0.42, 0.62), 0.34, color, "paint", 12, bevel=0.04)
        m.tube((x, -0.55, 0.62), (x, -0.5, 0.62), 0.29, DARK, "metal", 16)
        m.tube((x, -0.565, 0.62), (x, -0.55, 0.62), 0.2, "ff8a3a", "lamp", 14)
        for turn in range(3):
            m.at(x, -0.57, 0.62, 0, turn * 60)
            m.box((0, 0, 0), (0.56, 0.015, 0.025), ALU, "metal", 0)
            m.at()
        m.box((x, 0, 0.24), (0.5, 0.7, 0.14), GRAPHITE, "paint", 0.02)
        m.box((x, 0.0, 0.99), (0.3, 0.4, 0.1), GRAPHITE, "paint", 0.02)
        m.box((x + 0.06, -0.12, 1.05), (0.1, 0.08, 0.02), AURORA_GREEN, "lamp", 0)
        for y in (-0.3, 0.24):
            hoop(m, (x, y, 0.62), 0.35, 0.02, WHITE, "paint", "y", 12, 3)
    # The hose lies in a coil on top.
    for step in range(3):
        hoop(m, (0.0, 0.1, 1.1 + step * 0.1), 0.34, 0.06, YELLOW, "cloth", "z", 13, 4)
    return m


def lab_bench():
    """Ice under the lens: science that must not get warm."""
    m = Model("lab_bench")
    m.box((0, 0, 0.82), (2.4, 0.8, 0.08), WHITE, "shell", 0.02)
    for x in (-0.8, 0.8):
        m.box((x, 0, 0.4), (0.7, 0.68, 0.76), ALU, "metal", 0.02)
        for z in (0.25, 0.55):
            m.box((x, -0.35, z), (0.6, 0.02, 0.24), WHITE, "paint", 0.01)
            m.box((x, -0.37, z + 0.06), (0.22, 0.02, 0.03), ORANGE, "paint", 0)
    for step, color in enumerate((FROST, "9cd3ec", FROST)):
        m.tube((-0.95, -0.2 + step * 0.17, 0.93), (-0.2, -0.2 + step * 0.17, 0.93), 0.07, color, "shell", 10)
    m.box((0.35, 0.05, 0.89), (0.3, 0.34, 0.06), DARK, "paint", 0.015)
    rod(m, [(0.35, 0.18, 0.9), (0.35, 0.2, 1.25), (0.35, 0.05, 1.32)], 0.035, WHITE, "paint", 7)
    m.tube((0.35, -0.02, 1.02), (0.35, 0.06, 1.42), 0.05, DARK, "metal", 9)
    m.box((0.92, 0.12, 1.15), (0.62, 0.06, 0.44), DARK, "paint", 0.02)
    m.box((0.92, 0.085, 1.16), (0.54, 0.01, 0.35), AURORA_TEAL, "screen", 0)
    m.box((0, 0.42, 1.7), (2.4, 0.06, 0.4), ICE, "paint", 0.02)
    m.box((0, 0.34, 1.52), (2.1, 0.1, 0.05), "dff6ff", "lamp", 0)
    for x in (-1.12, 1.12):
        m.box((x, 0.42, 1.2), (0.06, 0.06, 0.8), ALU, "metal", 0)
    return m


def mess_table():
    """Everybody eats together. Soup at noon, soup in the evening."""
    m = Model("mess_table")
    m.box((0, 0, 0.7), (2.8, 0.86, 0.1), BIRCH, "wood", 0.03)
    for x in (-1.05, 1.05):
        for side in (-1, 1):
            m.at(x, 0, 0.34, 0, 0, side * 22)
            m.box((0, 0, 0), (0.1, 0.1, 0.76), BIRCH_DARK, "wood", 0.01)
        m.at()
    for side in (-1, 1):
        m.box((0, side * 0.78, 0.4), (2.7, 0.32, 0.07), BIRCH, "wood", 0.02)
        m.box((side * 0.7, side * 0.78, 0.455), (1.0, 0.36, 0.05), (HIDE_PALE, "8a939b")[side > 0], "cloth", 0.022, 2)
        for x in (-1.1, 1.1):
            m.box((x, side * 0.78, 0.19), (0.09, 0.28, 0.38), BIRCH_DARK, "wood", 0.01)
    flat(m, 0, 0, 0.752, 2.0, 0.34, RED)
    flat(m, 0, 0, 0.754, 1.9, 0.12, WOOL)
    lathe(m, [(0.2, 0.0), (0.24, 0.12), (0.22, 0.26), (0.0, 0.28)], IRON, "metal", 14, (0, 0, 0.755))
    m.tube((0, 0, 1.03), (0, 0, 1.08), 0.04, RED, "shell", 8)
    for step, color in enumerate((ORANGE, WHITE, BLUE, WHITE, ORANGE, BLUE)):
        x, y = -1.0 + (step % 3) * 1.0 + 0.1 * (step > 2), 0.28 if step > 2 else -0.28
        m.tube((x, y, 0.75), (x, y, 0.88), 0.065, color, "shell", 9)
        lathe(m, [(0.1, 0.0), (0.16, 0.05), (0.13, 0.05), (0.0, 0.02)], WHITE, "shell", 12, (x + 0.24, y, 0.752))
    return m


def models():
    for build in (fur_rug, fur_sofa, husky_baskets, expedition_crates, supply_shelf, map_table, spare_heaters, lab_bench, mess_table):
        yield calm(build(), 0.34)


if __name__ == "__main__":
    export("aurora_hall", triangles(list(models())))
