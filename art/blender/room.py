"""The table of the Model Room. A field of a board is two centimetres here, so a mug is four fields tall."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from craft import lathe  # noqa: E402
from forms import hoop, rod  # noqa: E402
from kit import DARK, GRAPHITE, STEEL, WHITE, YELLOW, Model, export  # noqa: E402

OAK = "b98a57"
WALNUT = "6d4630"
WALNUT_DARK = "553524"
BRASS = "c79a4b"
TEAL = "1f6f6a"
RED = "c8452f"
CREAM = "f3ead6"


def mug():
    m = Model("mug")
    lathe(m, [(0.0, 0.0), (1.55, 0.0), (1.75, 0.18), (1.8, 0.6), (1.8, 4.0), (1.72, 4.16), (1.58, 4.1), (1.55, 3.6)], TEAL, "shell", 28)
    lathe(m, [(0.0, 3.52), (1.56, 3.52)], "3a2115", "glass", 28)
    lathe(m, [(1.81, 1.5), (1.83, 1.5), (1.83, 2.1), (1.81, 2.1)], CREAM, "shell", 28)
    points = [(0, 1.7, 3.3), (0, 2.5, 3.35), (0, 2.95, 2.7), (0, 2.9, 1.8), (0, 2.4, 1.1), (0, 1.7, 0.95)]
    rod(m, points, 0.23, TEAL, "shell", 10)
    return m


def pencil():
    m = Model("pencil")
    m.tube((-3.6, 0, 0.26), (3.1, 0, 0.26), 0.27, YELLOW, "paint", 6)
    m.tube((3.1, 0, 0.26), (3.95, 0, 0.26), 0.27, "e3bd8c", "wood", 6, 0.07)
    m.tube((3.95, 0, 0.26), (4.2, 0, 0.26), 0.07, DARK, "paint", 6, 0.005)
    m.tube((-4.05, 0, 0.26), (-3.6, 0, 0.26), 0.28, STEEL, "metal", 12)
    m.tube((-4.55, 0, 0.26), (-4.05, 0, 0.26), 0.26, "e58a86", "rubber", 12, None, 0.05)
    return m


def ruler():
    m = Model("ruler")
    m.box((0, 0, 0.07), (15.0, 1.5, 0.14), "d9ac5e", "wood", 0.03)
    for step in range(57):
        long = 0.62 if step % 10 == 0 else (0.44 if step % 5 == 0 else 0.28)
        m.box((-7.0 + step * 0.25, 0.72 - long / 2, 0.143), (0.035, long, 0.01), DARK, "paint", 0.0)
    return m


def tape():
    m = Model("tape")
    lathe(m, [(0.95, 0.0), (1.7, 0.0), (1.74, 0.04), (1.74, 0.96), (1.7, 1.0), (0.95, 1.0), (0.95, 0.0)], "d8c48e", "shell", 32)
    lathe(m, [(0.8, 0.02), (0.96, 0.02), (0.96, 0.98), (0.8, 0.98), (0.8, 0.02)], "b08a5a", "cloth", 32)
    return m


def screwdriver():
    m = Model("screwdriver")
    m.tube((-3.0, 0, 0.5), (-0.4, 0, 0.5), 0.5, RED, "shell", 8, None, 0.12)
    m.tube((-0.4, 0, 0.5), (0.0, 0, 0.5), 0.34, GRAPHITE, "rubber", 12, 0.2)
    m.tube((0.0, 0, 0.5), (3.4, 0, 0.5), 0.13, STEEL, "metal", 10)
    m.box((3.5, 0, 0.5), (0.4, 0.34, 0.07), STEEL, "metal", 0.01)
    return m


def spare_box():
    """An open box with rests: straps, wheels and a brass gear or two."""
    m = Model("spare_box")
    m.box((0, 0, 0.1), (6.0, 4.0, 0.2), OAK, "wood", 0.02)
    for x, y, sx, sy in ((0, 1.92, 6.0, 0.16), (0, -1.92, 6.0, 0.16), (2.92, 0, 0.16, 3.7), (-2.92, 0, 0.16, 3.7), (0.4, 0, 0.12, 3.7)):
        m.box((x, y, 0.75), (sx, sy, 1.3), OAK, "wood", 0.03)
    for x, y, r in ((-1.7, 0.7, 0.62), (-0.7, -0.6, 0.48), (-2.0, -0.9, 0.42)):
        lathe(m, [(0.12, 0.2), (r, 0.2), (r, 0.42), (0.12, 0.42)], BRASS, "metal", 12, (x, y, 0.0))
        for step in range(10):
            at = math.tau * step / 10
            m.box((x + math.cos(at) * r, y + math.sin(at) * r, 0.31), (0.16, 0.16, 0.2), BRASS, "metal", 0.01)
    for index, (x, y) in enumerate(((1.1, 1.0), (1.9, 0.2), (1.2, -0.8), (2.2, -1.1), (2.2, 1.2))):
        m.at(x, y, 0.2, 35 * index)
        m.box((0, 0, 0.2), (0.8, 0.5, 0.36), (RED, TEAL, YELLOW, "3d6fb5", "8f5a9b")[index], "shell", 0.06)
        m.at()
    return m


def desk_lamp():
    m = Model("desk_lamp")
    lathe(m, [(0.0, 0.0), (3.0, 0.0), (3.05, 0.3), (2.7, 0.55), (0.6, 0.7), (0.0, 0.7)], TEAL, "shell", 32)
    rod(m, [(0, 0, 0.6), (-1.2, 0, 7.5), (0.2, 0, 13.2)], 0.22, BRASS, "metal", 10)
    rod(m, [(0.2, 0, 13.2), (4.4, 0, 14.6)], 0.2, BRASS, "metal", 10)
    m.ball((-1.2, 0, 7.5), (0.9, 0.9, 0.9), GRAPHITE, "metal", 12)
    m.ball((0.2, 0, 13.2), (0.9, 0.9, 0.9), GRAPHITE, "metal", 12)
    lathe(m, [(0.5, 14.9), (0.9, 14.7), (1.3, 14.0), (3.1, 12.1), (3.0, 12.1), (1.15, 13.9), (0.5, 14.5)], TEAL, "shell", 32, (5.2, 0, 0))
    m.ball((5.2, 0, 12.7), (1.6, 1.6, 1.8), "fff1cf", "lamp", 14)
    return m


def cabinet():
    """Four drawers, two wide and two high. The drawers are models of their own and slide out."""
    m = Model("cabinet")
    wide, deep, tall = 26.0, 9.0, 9.35
    m.box((0, 0, tall + 0.3), (wide + 1.4, deep + 1.0, 0.6), WALNUT, "wood", 0.12)
    m.box((0, 0, 0.35), (wide + 0.8, deep + 0.6, 0.7), WALNUT_DARK, "wood", 0.1)
    m.box((0, deep / 2 - 0.2, tall / 2), (wide, 0.4, tall), WALNUT_DARK, "wood", 0.02)
    for x in (-wide / 2 + 0.3, 0.0, wide / 2 - 0.3):
        m.box((x, 0, tall / 2 + 0.2), (0.6, deep, tall - 0.4), WALNUT, "wood", 0.04)
    for z in (0.75, 5.0):
        m.box((0, 0, z), (wide, deep, 0.4), WALNUT, "wood", 0.03)
    return m


def drawer():
    """Its front looks south, the way it opens."""
    m = Model("drawer")
    wide, deep, tall = 12.0, 8.2, 3.75
    m.box((0, -deep / 2, tall / 2), (wide, 0.5, tall), OAK, "wood", 0.08)
    m.box((0, 0, 0.3), (wide - 0.6, deep, 0.2), "caa070", "wood", 0.0)
    for x in (-wide / 2 + 0.4, wide / 2 - 0.4):
        m.box((x, 0, 1.4), (0.25, deep, 2.4), "caa070", "wood", 0.0)
    m.box((0, deep / 2 - 0.15, 1.4), (wide - 0.6, 0.25, 2.4), "caa070", "wood", 0.0)
    front = -deep / 2 - 0.25
    rod(m, [(-1.5, front, 1.15), (-1.5, front - 0.55, 1.0), (1.5, front - 0.55, 1.0), (1.5, front, 1.15)], 0.16, BRASS, "metal", 8)
    m.box((0, front - 0.04, 2.55), (5.4, 0.1, 1.5), BRASS, "metal", 0.03)
    m.box((0, front - 0.1, 2.55), (5.0, 0.06, 1.15), CREAM, "cloth", 0.0)
    return m


def gate_block():
    """A wooden gate beside the field of a door. x is the way out."""
    m = Model("gate_block")
    for side in (-0.62, 0.62):
        m.box((0.2, side, 0.8), (0.34, 0.26, 1.6), OAK, "wood", 0.03)
    m.box((0.2, 0, 1.72), (0.4, 1.66, 0.34), OAK, "wood", 0.04)
    return m


def table_top():
    """Nine planks, wider than anybody looks."""
    m = Model("table_top")
    for index in range(9):
        shade = (WALNUT, "74492f", "644029", "6f4a35", "694230")[index * 3 % 5]
        for piece, x in enumerate((-45.0, 45.0)):
            shift = 11.0 * ((index * 7) % 5 - 2)
            start, end = (-90.0, shift) if piece == 0 else (shift, 90.0)
            m.box(((start + end) / 2, -44.0 + index * 11.0, -0.5), (end - start - 0.06, 10.94, 1.0), shade, "wood", 0.06)
    return m


def base_plate():
    """One field of the plywood under a board, stretched to its size."""
    m = Model("base_plate")
    m.box((0, 0, -0.21), (1.0, 1.0, 0.4), "c69a63", "wood", 0.0)
    return m


def paper_plane():
    m = Model("paper_plane")
    nose, tail = (1.5, 0.0, 0.42), -1.3
    for side in (-1, 1):
        m.face([nose, (tail, side * 1.05, 0.62), (tail, side * 0.14, 0.42)][::side], WHITE, "cloth")
        m.face([nose, (tail, side * 0.14, 0.42), (tail, 0, 0.02)][::side], CREAM, "cloth")
        m.face([nose, (tail, side * 1.05, 0.62), (tail, side * 0.14, 0.42)][::-side], WHITE, "cloth")
        m.face([nose, (tail, side * 0.14, 0.42), (tail, 0, 0.02)][::-side], CREAM, "cloth")
    return m


if __name__ == "__main__":
    export("room", [build() for build in (mug, pencil, ruler, tape, screwdriver, spare_box, desk_lamp, cabinet, drawer, gate_block, table_top, base_plate, paper_plane)])
