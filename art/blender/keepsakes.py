"""The shelf of the lost-and-found office, the twelve finds of the first two airports that stand on it (the
next twelve are in `finds_sea.py`), and the things of the small stories on the floor. Run by Blender without a window, writes
assets/models/keepsakes.glb.

The front of everything is -y, which Godot sees as +z. A find stands on its own ground and fits into a
place of the shelf: 0.44 wide, 0.3 deep and 0.44 high. Only what stands on top (see PLACES) may be taller.
"""

import math
import random
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import bags  # noqa: E402
from craft import front, lathe  # noqa: E402
from forms import hoop, hose, triangles  # noqa: E402
from kit import DARK, GRAPHITE, STEEL, WHITE, Model, export, line  # noqa: E402
from paper import Sheet, leaning  # noqa: E402
from shapes import loft, oval, smooth  # noqa: E402

PINE, WALNUT, BRASS, GOLD = "b5814c", "6b4226", "c49a4a", "e0b454"
PAPER, OLD_PAPER, INK, PENCIL = "f0e8d2", "e2cf9f", "2c3a5e", "4a4038"
RED, GREEN, SNOW, ICE = "c8402f", "3c7a52", "f4f8fb", "a9d3e6"

COLUMNS, ROWS = 4, 3
PLACE_WIDE, PLACE_HIGH = 0.52, 0.52
FIRST_BOARD = 0.2
PLACES = [
    ((column - (COLUMNS - 1) / 2) * PLACE_WIDE, -0.02, FIRST_BOARD + (ROWS - 1 - row) * PLACE_HIGH)
    for row in range(ROWS)
    for column in range(COLUMNS)
]
"""Where things stand on `shelf`, as x, y, z of this file: the top row first, from left to right. The top
row has no board above it. In Godot (x, height, z) with the shelf at 0 and its front to +z:
x is -0.78, -0.26, 0.26, 0.78, z is 0.02, the heights are 1.24, 0.72 and 0.2.

Tall ones belong on top. This looks best, row by row: flamingo_tired, single_ski, second_trophy, cow_bell;
sandwich, left_shoe, santa_letter, page_one; jar_of_snow, slope_map, forty_mittens, page_two."""


def easel(m, wide, y=-0.06):
    """The brass wire on which the office stands its papers."""
    for side in (-1, 1):
        x = side * wide
        hose(m, [(x, y - 0.03, 0.05), (x, y - 0.034, 0.02), (x, y, 0.008), (x, y + 0.09, 0.008), (x, y + 0.14, 0.012), (x, y + 0.075, 0.15)], [0.006] * 6, BRASS, "metal", 6)
    m.tube((-wide, y + 0.075, 0.15), (wide, y + 0.075, 0.15), 0.006, BRASS, "metal", 6)


def sized(m, share):
    """The whole model smaller, so that it fits its place."""
    for vert in m.mesh.verts:
        vert.co *= share
    return m


def bread(m, z, thick, size):
    """A slice cut from corner to corner: crust on two sides, crumb where the knife went."""
    m.slab([(-0.185 * size, -0.07), (0.185 * size, -0.07), (0.17 * size, -0.05), (0.02, 0.115 * size), (-0.02, 0.115 * size), (-0.17 * size, -0.05)], z, z + thick, "b87436", "cloth", 0.006, 2)
    m.slab([(-0.158 * size, -0.0725), (0.158 * size, -0.0725), (0.0, 0.088 * size)], z - 0.0012, z + thick + 0.0012, "f3dfb0", "cloth")


def half_sandwich(m, rng):
    bread(m, 0.0, 0.034, 1.0)
    leaf = [(-0.166 + step * 0.0166, -0.086 + (0.01 if step % 2 else -0.006)) for step in range(21)]
    m.slab([*leaf, (0.0, 0.095)], 0.036, 0.047, "79ad3f", "cloth", 0.003)
    m.slab([(-0.165, -0.078), (0.165, -0.078), (0.0, 0.088)], 0.048, 0.059, "f0b63a", "cloth", 0.002)
    m.slab([(-0.05, -0.078), (0.045, -0.078), (0.0, -0.094)], 0.05, 0.0575, "f0b63a", "cloth", 0.002)
    for x in (-0.084, 0.0, 0.084):
        m.tube((x, -0.044, 0.06), (x, -0.044, 0.074), 0.043, "cf3d2b", "shell", 12)
    m.slab([(-0.17, -0.079), (0.17, -0.079), (0.0, 0.09)], 0.075, 0.086, "e79a93", "cloth", 0.004)
    m.slab([*[(a, b - 0.002) for a, b in leaf[::-1]][::-1], (0.0, 0.095)], 0.087, 0.096, "8fbf4d", "cloth", 0.003)
    bread(m, 0.097, 0.034, 1.0)


def sandwich():
    """One of twelve. The flag says which school it belongs to: a small bus."""
    m = Model("sandwich")
    rng = random.Random(12)
    # Checked paper with corners that stand up.
    count = 10

    def spot(u, v):
        a, b = abs(u - 0.5) * 2, abs(v - 0.5) * 2
        return Vector(((u - 0.5) * 0.44, (v - 0.5) * 0.3, 0.006 + 0.05 * max(a + b - 1.35, 0.0) ** 1.4))

    paper = Sheet(m, spot, (0.44, 0.3))
    paper.body(WHITE, count, count, thick=0.003)
    for a in range(count):
        for b in range(count):
            if (a + b) % 2 == 0:
                u, v = a / count, b / count
                paper.patch([(u, v), (u + 1 / count, v), (u + 1 / count, v + 1 / count), (u, v + 1 / count)], "d4594a", lift=0.0032)
    m.at(-0.012, -0.005, 0.012, 4)
    half_sandwich(m, rng)
    m.at(0.055, 0.035, 0.146, -24, 0, 5)
    half_sandwich(m, rng)
    m.at(0.05, 0.03, 0.27, -10)
    m.tube((0, 0, 0), (0, 0, 0.15), 0.004, "d9b26a", "wood", 5)
    m.ball((0, 0, 0.02), (0.04, 0.04, 0.034), "6f8f2f", "shell", 9)
    m.at(0.052, 0.024, 0.36, -10)
    flag = Sheet(m, lambda u, v: Vector((u * 0.12, -0.012 * math.sin(u * 5.0), v * 0.066)), (0.12, 0.066))
    flag.body("f2c230", 6, 1, thick=0.002)
    flag.number("12", (0.2, 0.2), 0.04, 0.008, INK)
    m.at()
    return m


SHOE = ((-0.222, 0.022, 0.05, 0.13), (-0.212, 0.048, 0.036, 0.185), (-0.17, 0.064, 0.03, 0.212), (-0.11, 0.066, 0.03, 0.208), (-0.05, 0.063, 0.03, 0.19),
        (0.01, 0.066, 0.03, 0.158), (0.07, 0.074, 0.03, 0.13), (0.13, 0.078, 0.03, 0.115), (0.175, 0.07, 0.03, 0.1), (0.205, 0.05, 0.03, 0.082), (0.222, 0.018, 0.036, 0.06))
"""Sections of a shoe from the heel to the toe: x, half its width, from and to a height."""


def left_shoe():
    """Size 47, well kept. The right one has never been reported."""
    m = Model("left_shoe")
    leather, dark, lace = "96552a", "5f3216", "f0e2bd"
    m.at(0, 0.02, 0, 14)
    # Its toe bends to the side that a left one bends to.
    bent = lambda x: 0.02 * max(x, 0.0) ** 2 / 0.05  # noqa: E731
    path = smooth(SHOE, 2)
    rings = [[(x, y + bent(x), z) for y, z in oval((0, (low + high) / 2), (half, (high - low) / 2), 2.5, 16)] for x, half, low, high in path]
    loft(m, rings, lambda index, side: (dark if index >= 15 or index <= 3 else leather, "shell"))
    outline = [(x, half + 0.011 + bent(x)) for x, half, *_ in path] + [(x, -half - 0.011 + bent(x)) for x, half, *_ in reversed(path)]
    m.slab(outline, 0.022, 0.04, "d8b27a", "cloth", 0.004)
    m.slab(outline, 0.012, 0.026, DARK, "rubber")
    m.slab([(x, y) for x, y in outline if x < -0.07], 0.0, 0.014, DARK, "rubber")
    m.slab([(x, y) for x, y in outline if x > 0.0], 0.004, 0.014, DARK, "rubber")
    # Where the foot goes in.
    rim = [(-0.112 + math.cos(math.tau * s / 14) * 0.094, math.sin(math.tau * s / 14) * 0.05, 0.204 - math.cos(math.tau * s / 14) * 0.012) for s in range(14)]
    hose(m, rim, [0.011] * 14, dark, "cloth", 6, closed=True, steps=1)
    m.slab([(x * 0.99, y * 0.99) for x, y, _ in rim], 0.18, 0.2145, "1d120b", "cloth")
    # Tongue, laces and a bow that somebody tied with care.
    hose(m, [(0.05, 0, 0.142), (-0.0, 0, 0.176), (-0.035, 0, 0.22), (-0.045, 0, 0.255)], [0.03, 0.036, 0.036, 0.022], leather, "cloth", 8, flat=0.34)
    for step in range(4):
        x, z = 0.048 - step * 0.026, 0.152 + step * 0.0145
        hose(m, [(x - 0.004, -0.045, z - 0.012), (x, 0, z + 0.008), (x - 0.004, 0.045, z - 0.012)], [0.0065] * 3, lace, "cloth", 5, steps=2)
    for side in (-1, 1):
        hose(m, [(-0.034, 0, 0.216), (-0.02, side * 0.045, 0.235), (0.0, side * 0.075, 0.206), (-0.005, side * 0.04, 0.2), (-0.032, 0, 0.212)], [0.0065] * 5, lace, "cloth", 5)
        hose(m, [(-0.032, 0, 0.213), (0.012, side * 0.03, 0.2), (0.032, side * 0.068, 0.165), (0.035, side * 0.083, 0.12)], [0.006] * 4, lace, "cloth", 5)
    m.ball((-0.032, 0, 0.216), (0.024, 0.024, 0.02), lace, "cloth", 6)
    # The label of the office.
    m.at(0.035, -0.122, 0.015, 4)
    tag = Sheet(m, leaning(0.13, 0.1, 24), (0.13, 0.1))
    tag.body(OLD_PAPER, 1, 1, thick=0.005)
    tag.number("47", (0.17, 0.2), 0.06, 0.011, "7a2a1c")
    m.at()
    return m


def second_trophy():
    """Engraved in advance."""
    m = Model("second_trophy")
    silver, shade = "cfd6de", "8d97a3"
    m.box((0, 0, 0.028), (0.25, 0.21, 0.056), WALNUT, "wood", 0.01, 2)
    m.box((0, 0, 0.085), (0.19, 0.16, 0.062), WALNUT, "wood", 0.008, 2)
    m.box((0, -0.083, 0.086), (0.14, 0.006, 0.044), GOLD, "shell", 0.002)
    m.at(0, 0, 0.114)
    lathe(m, [(0.062, 0.0), (0.066, 0.012), (0.036, 0.024), (0.02, 0.05), (0.03, 0.066), (0.02, 0.08), (0.03, 0.094)], shade, "shell", 20)
    lathe(m, [(0.03, 0.094), (0.075, 0.115), (0.106, 0.16), (0.116, 0.22), (0.114, 0.275), (0.122, 0.3), (0.13, 0.306), (0.128, 0.316), (0.116, 0.312), (0.104, 0.275), (0.0, 0.262)], silver, "shell", 24)
    hoop(m, (0, 0, 0.285), 0.117, 0.006, shade, "shell", "z", 24, 6)
    for side in (-1, 1):
        hose(m, [(side * 0.108, 0, 0.27), (side * 0.165, 0, 0.292), (side * 0.196, 0, 0.245), (side * 0.165, 0, 0.18), (side * 0.092, 0, 0.143)], [0.01, 0.012, 0.013, 0.012, 0.009], silver, "shell", 8)
        m.ball((side * 0.19, 0, 0.278), (0.026, 0.024, 0.024), silver, "shell", 7)
    # The number stands out of the cup.
    m.at()
    face = lambda u, v: Vector(((u - 0.5) * 0.16, -math.sqrt(max(0.1165**2 - ((u - 0.5) * 0.16) ** 2, 0.0)) - 0.001, 0.27 + v * 0.13))  # noqa: E731
    badge = Sheet(m, face, (0.16, 0.13))
    badge.dot((0.5, 0.5), 0.062, "3d6ea5", 24, lift=0.002)
    badge.ring((0.5, 0.5), 0.062, 0.008, WHITE, 24, lift=0.004)
    badge.number("2", (0.36, 0.22), 0.072, 0.016, WHITE, lift=0.0045)
    plate = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.14, -0.0862, 0.064 + v * 0.044)), (0.14, 0.044))
    for row in (0.64, 0.3):
        plate.stroke([(0.12 + step * 0.07, row + (0.1 if step % 2 else -0.1)) for step in range(12)], 0.004, "7a5a22")
    return m


def flamingo_tired():
    """It has given all it had: half of the air is out, and the neck went first."""
    m = Model("flamingo_tired")
    pink, light, deep = "f07fae", "f9b7d0", "c95585"
    count = 18
    ring, sizes = [], []
    for step in range(count):
        a = math.tau * step / count
        # Full at the back, flat in front, with creases.
        air = 0.5 - 0.5 * math.cos(a - math.radians(40))
        thick = 0.036 + 0.026 * air + (0.009 if step % 2 else -0.006) * (1.2 - air)
        ring.append((math.cos(a) * 0.145 - 0.03, math.sin(a) * 0.105 + 0.035, thick * 0.74 + 0.002))
        sizes.append(thick)
    hose(m, ring, sizes, pink, "shell", 10, 0.74, closed=True, steps=2)
    hose(m, [(0.1, 0.03, 0.045), (0.135, 0.0, 0.1), (0.15, -0.05, 0.122), (0.135, -0.1, 0.09), (0.09, -0.135, 0.042), (0.03, -0.142, 0.037), (-0.01, -0.14, 0.04)], [0.044, 0.034, 0.02, 0.023, 0.031, 0.034, 0.033], pink, "shell", 10, steps=4)
    # The head lies on the floor and looks at nobody.
    m.at(-0.02, -0.14, 0.04, 176, 6)
    m.ball((0.0, 0, 0.0), (0.11, 0.082, 0.078), pink, "shell", 14)
    hose(m, [(0.045, 0, -0.004), (0.08, 0, -0.008), (0.105, 0, -0.022), (0.118, 0, -0.034)], [0.03, 0.024, 0.017, 0.004], DARK, "shell", 8)
    hose(m, [(0.03, 0, -0.002), (0.052, 0, -0.005)], [0.036, 0.029], WHITE, "shell", 10, steps=1)
    for side in (-1, 1):
        m.ball((0.016, side * 0.034, 0.012), (0.032, 0.016, 0.03), WHITE, "shell", 8)
        m.ball((0.016, side * 0.0365, 0.018), (0.036, 0.016, 0.024), deep, "shell", 8)
        m.ball((0.02, side * 0.0405, 0.005), (0.013, 0.007, 0.01), DARK, "shell", 6)
    m.at()
    for side, low in ((1, 0.068), (-1, 0.06)):
        m.at(-0.055, 0.035 + side * 0.125, low, side * 6, 14, side * -30)
        m.at(-0.045, 0.035 + side * (0.112 if side > 0 else 0.13), low, 180 if side > 0 else 0, 0, 62 if side > 0 else 70)
        flip = -1 if side > 0 else 1
        wing = smooth([(0.07, 0.0), (0.05, 0.036), (0.0, 0.046), (-0.05, 0.04), (-0.1, 0.044), (-0.082, 0.02), (-0.1, 0.004), (-0.072, -0.012), (-0.075, -0.034), (-0.02, -0.034), (0.045, -0.024)], 2, True)
        m.slab([(x * flip, y) for x, y in wing], 0.0, 0.016, light, "shell", 0.005)
    m.at(-0.185, 0.045, 0.09, 0, -40)
    m.ball((0, 0, 0.02), (0.05, 0.05, 0.07), light, "shell", 8)
    # The valve is open, the plaster was for something else.
    m.at(0.055, 0.115, 0.075, 20, 24, -20)
    m.tube((0, 0, 0), (0, 0, 0.028), 0.012, WHITE, "shell", 8)
    m.tube((0, 0, 0.028), (0.03, 0, 0.03), 0.01, WHITE, "shell", 8)
    m.at()

    def skin(u, v):
        a, b = math.radians(152 + (u - 0.5) * 46), math.radians(100 + (0.5 - v) * 70)
        air = 0.5 - 0.5 * math.cos(a - math.radians(40))
        thick = 0.043 + 0.026 * air
        out = math.cos(b) * thick
        return Vector((math.cos(a) * (0.145 + out) - 0.03, math.sin(a) * (0.105 + out) + 0.035, thick * 0.74 * (1.0 + math.sin(b)) + 0.002))

    plaster = Sheet(m, skin, (0.12, 0.08))
    for number, (start, end) in enumerate((((0.1, 0.15), (0.9, 0.85)), ((0.1, 0.85), (0.9, 0.15)))):
        plaster.stroke([(start[0] + (end[0] - start[0]) * s / 6, start[1] + (end[1] - start[1]) * s / 6) for s in range(7)], 0.024, "f0dcae", lift=0.002 + number * 0.0015)
    return sized(m, 0.95)


def santa_letter():
    """Address unknown. A child wrote it, the post office was sorry."""
    m = Model("santa_letter")
    rng = random.Random(24)
    easel(m, 0.1)
    wide, high = 0.38, 0.25
    sheet = Sheet(m, leaning(wide, high, 15, (0, -0.062, 0.02), roll=-2.0), (wide, high))
    sheet.body("f6efdc", 1, 1, "eadfc4", thick=0.014)
    # The rim of air mail, in the colours of Christmas.
    for step in range(19):
        for v, up in ((0.0, 0.06), (0.94, 0.06)):
            u = step / 19
            sheet.patch([(u, v), (u + 0.026, v), (u + 0.034, v + up), (u + 0.008, v + up)], RED if step % 2 else GREEN)
    # To: a tree, a sleigh track and a big star. No street.
    for row, (color, size) in enumerate(((RED, 0.05), (GREEN, 0.036), (RED, 0.032))):
        sheet.writing(rng, (0.1, 0.5 - row * 0.17), 0.6 - row * 0.06, size, 0.008, color, 0.06)
    # The stamp: a fir under snow.
    u0, u1, v0, v1 = 0.74, 0.94, 0.52, 0.88
    teeth = [(u0 + (u1 - u0) * s / 8, v0 - (0.012 if s % 2 else 0.0)) for s in range(9)] + [(u1 + (0.008 if s % 2 else 0.0), v0 + (v1 - v0) * s / 8) for s in range(1, 9)]
    teeth += [(u1 - (u1 - u0) * s / 8, v1 + (0.012 if s % 2 else 0.0)) for s in range(1, 9)] + [(u0 - (0.008 if s % 2 else 0.0), v1 - (v1 - v0) * s / 8) for s in range(1, 8)]
    sheet.patch(teeth, WHITE, lift=0.0015)
    sheet.patch([(u0 + 0.014, v0 + 0.024), (u1 - 0.014, v0 + 0.024), (u1 - 0.014, v1 - 0.024), (u0 + 0.014, v1 - 0.024)], "2f5f8a", lift=0.0026)
    for step in range(3):
        base, half = 0.585 + step * 0.075, 0.066 - step * 0.016
        sheet.patch([(0.84 - half, base), (0.84 + half, base), (0.84, base + 0.12)], "4c9a68", lift=0.0036 + step * 0.0006)
    sheet.dot((0.84, 0.845), 0.0085, GOLD, 8, lift=0.0058)
    # Postmark, and the answer of the post office: back.
    for radius in (0.05, 0.036):
        sheet.ring((0.68, 0.74), radius, 0.004, "3b3f4c", 20, lift=0.0062)
    for row in range(3):
        sheet.stroke([(0.44 + s * 0.02, 0.68 + row * 0.055 + 0.012 * math.sin(s * 1.6)) for s in range(8)], 0.004, "3b3f4c", lift=0.0062)
    back = [(0.92, 0.17), (0.62, 0.17)]
    sheet.stroke([(0.92, 0.4), (0.95, 0.36), (0.955, 0.28), (0.935, 0.2), (0.9, 0.18), (0.68, 0.18)], 0.016, "b3261e", soft=3, lift=0.003)
    sheet.patch([(back[1][0], 0.18), (0.71, 0.07), (0.71, 0.29)], "b3261e", lift=0.0032)
    # Glitter glue, still sticky.
    sheet.patch([(0.15 + math.sin(math.pi * step / 5) * (0.02 if step % 2 else 0.048), 0.81 + math.cos(math.pi * step / 5) * (0.03 if step % 2 else 0.073)) for step in range(10)], GOLD, lift=0.003)
    return m


def torn(rng, depth=0.03):
    """The edge of a page that somebody pulled out of a notebook."""
    marks = [rng.uniform(0.0, depth) for _ in range(40)]
    return lambda v: marks[int(v * 24)]


def notebook_page(name, number, curl, is_written=True):
    """A page of the notebook of K. Brandt on its easel, with a number and three lines. Returns the sheet for the drawing."""
    m = Model(name)
    rng = random.Random(name)
    easel(m, 0.085)
    wide, high = 0.3, 0.4
    sheet = Sheet(m, leaning(wide, high, 14, (0, -0.062, 0.02), curl), (wide, high))
    sheet.body(OLD_PAPER, 2, 24, "cdb985", rim=torn(rng))
    for row in range(11):
        sheet.stroke([(0.05, 0.06 + row * 0.08), (0.985, 0.06 + row * 0.08)], 0.0016, "b9b08f", lift=0.001)
    sheet.stroke([(0.13, 0.01), (0.13, 0.99)], 0.0018, "c98a78", lift=0.0012)
    sheet.number(number, (0.852 - 0.056, 0.894 - 0.066), 0.053, 0.009, "9c2f22")
    sheet.ring((0.852, 0.894), 0.04, 0.004, "9c2f22", 18)
    if not is_written:
        return m, sheet
    for row, end in enumerate((0.62, 0.68)):
        sheet.writing(rng, (0.17, 0.905 - row * 0.08), end, 0.019, 0.0042, INK)
    for row, end in enumerate((0.92, 0.7)):
        sheet.writing(rng, (0.17, 0.145 - row * 0.08), end, 0.019, 0.0042, INK)
    return m, sheet


def arrowed(sheet, points, width, color, soft=0):
    """A drawn line that ends in an arrow."""
    sheet.stroke(points, width, color, soft=soft)
    wide, high = sheet.size
    tip = Vector((points[-1][0] * wide, points[-1][1] * high))
    way = (tip - Vector((points[-2][0] * wide, points[-2][1] * high))).normalized()
    for side in (-1, 1):
        end = tip - way * 0.026 + Vector((-way.y, way.x)) * side * 0.018
        sheet.stroke([(end.x / wide, end.y / high), (tip.x / wide, tip.y / high)], width, color)


def page_one():
    """Start with the last gate: the belt with its gates, and the last one has a ring around it."""
    m, sheet = notebook_page("page_one", "1", 0.16)
    for v in (0.37, 0.44):
        sheet.stroke([(0.17, v), (0.93, v)], 0.005, PENCIL)
    for step in range(7):
        sheet.stroke([(0.22 + step * 0.1, 0.375), (0.22 + step * 0.1, 0.435)], 0.0035, PENCIL)
    for step in range(4):
        # A gate is a way up to a plane.
        u, color = 0.235 + step * 0.2, PENCIL if step < 3 else "9c2f22"
        for side in (-0.022, 0.022):
            sheet.stroke([(u + side, 0.44), (u + side, 0.5)], 0.004, color)
        sheet.stroke([(u, 0.525), (u, 0.63)], 0.012, color)
        sheet.stroke([(u - 0.07, 0.565), (u, 0.595), (u + 0.07, 0.565)], 0.009, color)
        sheet.stroke([(u - 0.03, 0.53), (u, 0.54), (u + 0.03, 0.53)], 0.006, color)
    sheet.ring((0.835, 0.575), 0.042, 0.006, "9c2f22", 20)
    arrowed(sheet, [(0.25, 0.7), (0.42, 0.755), (0.64, 0.75), (0.77, 0.69)], 0.007, "9c2f22", 4)
    for u in (0.23, 0.43):
        sheet.patch([(u, 0.38), (u + 0.09, 0.38), (u + 0.09, 0.43), (u, 0.43)], "8f6a44", lift=0.0026)
    # Tea was had.
    sheet.ring((0.3, 0.24), 0.05, 0.005, "b98f56", 20, 20, 330)
    return m


def page_two():
    """Ask the animals first: a dog in front of a scanner, and somebody has signed."""
    m, sheet = notebook_page("page_two", "2", 0.1)
    # The scanner is an arch with rays.
    sheet.stroke([(0.62, 0.34), (0.62, 0.58), (0.68, 0.66), (0.8, 0.68), (0.89, 0.62), (0.91, 0.54), (0.91, 0.34)], 0.007, PENCIL, soft=3)
    sheet.stroke([(0.69, 0.34), (0.69, 0.55), (0.84, 0.55), (0.84, 0.34)], 0.005, PENCIL)
    for step in range(3):
        sheet.stroke([(0.72 + step * 0.045, 0.52), (0.72 + step * 0.045, 0.38)], 0.0035, "9c2f22")
    sheet.stroke([(0.17, 0.335), (0.93, 0.335)], 0.006, PENCIL)
    # The dog sits in front of it and has an opinion.
    sheet.patch([(0.26, 0.34), (0.45, 0.34), (0.45, 0.44), (0.4, 0.55), (0.33, 0.52), (0.26, 0.42)], "7a5c41", lift=0.0014)
    sheet.dot((0.42, 0.59), 0.03, "7a5c41", 12, lift=0.0016)
    sheet.patch([(0.45, 0.545), (0.54, 0.555), (0.54, 0.59), (0.46, 0.61)], "7a5c41", lift=0.0018)
    sheet.dot((0.535, 0.583), 0.0075, DARK, 8, lift=0.003)
    sheet.dot((0.45, 0.61), 0.005, DARK, 8, lift=0.003)
    sheet.patch([(0.33, 0.65), (0.38, 0.655), (0.375, 0.56), (0.33, 0.54)], "4f3a28", lift=0.003)
    sheet.stroke([(0.27, 0.37), (0.2, 0.38), (0.175, 0.44)], 0.012, "7a5c41", soft=3)
    # Its signature.
    for u, v, size in ((0.77, 0.235, 0.019), (0.7, 0.275, 0.009), (0.745, 0.3, 0.009), (0.8, 0.3, 0.009), (0.845, 0.275, 0.009)):
        sheet.dot((u, v), size, "5b4632", 10, 0.9 if size > 0.01 else 1.25)
    return m


def jar_of_snow():
    """Water, by now. What is left of a snowman swims in it. The front of the glass is left out, so that
    one sees into it; what stands for the glass is its back, its rims and the light on it."""
    m = Model("jar_of_snow")
    wide = 0.125
    glass = [(wide, 0.02), (wide, 0.24), (0.118, 0.272), (0.095, 0.292), (0.095, 0.3)]
    # Turned from the head to the foot, its sides look inwards.
    lathe(m, glass[::-1], "cfe4ec", "glass", 28)
    lathe(m, [(0.0, 0.0), (0.112, 0.0), (wide + 0.002, 0.012), (wide + 0.002, 0.022), (wide - 0.004, 0.024)], "9fc3d1", "glass", 28)
    lathe(m, [(wide - 0.005, 0.02), (wide - 0.005, 0.125), (0.0, 0.127)], "6fb0cf", "glass", 28)
    hoop(m, (0, 0, 0.127), wide - 0.004, 0.0035, "d6eef6", "glass", "z", 28, 5)
    # Snow that is still trying.
    for x, y, z, size in ((-0.03, 0.02, 0.135, 0.13), (0.045, 0.03, 0.13, 0.1), (0.0, -0.035, 0.127, 0.1), (-0.035, 0.025, 0.17, 0.085)):
        m.ball((x, y, z), (size, size * 0.9, size * 0.62), SNOW, "cloth", 12)
    m.tube((0.035, -0.06, 0.138), (0.098, -0.075, 0.156), 0.014, "e07a2c", "cloth", 8, 0.002)
    for x, y, z in ((-0.065, -0.07, 0.137), (-0.02, -0.092, 0.135)):
        m.ball((x, y, z), (0.024, 0.024, 0.02), "23252b", "cloth", 7)
    hose(m, [(-0.045, 0.02, 0.16), (-0.07, 0.03, 0.215), (-0.068, 0.03, 0.262)], [0.005, 0.0045, 0.003], "5a3c25", "wood", 5)
    m.tube((-0.069, 0.03, 0.22), (-0.04, 0.02, 0.252), 0.0035, "5a3c25", "wood", 5, 0.002)
    # Light on the glass, a lid with a cloth and a string.
    for x, low, high, thick in ((-0.1, 0.045, 0.235, 0.012), (-0.084, 0.06, 0.2, 0.005)):
        y = -math.sqrt(wide * wide - x * x) - 0.001
        m.slab([(x - thick / 2, y + 0.002), (x + thick / 2, y - 0.004), (x + thick / 2, y + 0.002)], low, high, "ffffff", "cloth")
    lathe(m, [(0.106, 0.292), (0.108, 0.326), (0.1, 0.334), (0.0, 0.338)], BRASS, "metal", 28)
    folds = []
    for step in range(28):
        a = math.tau * step / 28
        folds.append((a, 0.142 + (0.012 if step % 2 else -0.006)))
    loft(m, [[(math.cos(a) * r, math.sin(a) * r, z) for a in (f[0] for f in folds)] for r, z in ((0.02, 0.343), (0.105, 0.34), (0.112, 0.325), (0.1105, 0.306))],
         lambda index, side: ("4f86ab" if (side // 2 + index) % 2 else "e9eef0", "cloth"), caps=True)
    loft(m, [[(math.cos(a) * 0.1105, math.sin(a) * 0.1105, 0.306) for a, _ in folds], [(math.cos(a) * r, math.sin(a) * r, 0.268 + (0.006 if i % 2 else 0)) for i, (a, r) in enumerate(folds)]],
         lambda index, side: ("4f86ab" if (side // 2) % 2 else "e9eef0", "cloth"), caps=False)
    hoop(m, (0, 0, 0.306), 0.112, 0.005, "c9a566", "cloth", "z", 24, 5)
    # A label with a flake.
    label = Sheet(m, lambda u, v: Vector((math.sin((u - 0.42) * 0.95) * (wide + 0.002), -math.cos((u - 0.42) * 0.95) * (wide + 0.002), 0.035 + v * 0.078)), (0.118, 0.078))
    label.body(PAPER, 8, 1, thick=0.001)
    for step in range(3):
        a = math.pi * step / 3 + math.pi / 2
        label.stroke([(0.5 - math.cos(a) * 0.25, 0.5 - math.sin(a) * 0.38), (0.5, 0.5), (0.5 + math.cos(a) * 0.25, 0.5 + math.sin(a) * 0.38)], 0.006, "2f6d99")
    return m


def single_ski():
    """Of somebody small. It stands in a foot of the office, because it has no friend to lean on."""
    m = Model("single_ski")
    red, cream = "c8402f", "f1e7cf"
    m.box((0, 0.01, 0.025), (0.22, 0.17, 0.05), PINE, "wood", 0.01, 2)
    m.at(0, 0.005, 0.035, 0, 7, 5)
    # From the tail to the tip: height, half width, bend to the front.
    line_up = smooth([(0.0, 0.046, 0.0), (0.12, 0.045, 0.004), (0.3, 0.041, 0.008), (0.48, 0.045, 0.004), (0.58, 0.05, -0.004), (0.65, 0.043, -0.03), (0.69, 0.026, -0.062), (0.702, 0.006, -0.076)], 3)
    rings = []
    for z, half, y in line_up:
        rings.append([(-half, y + 0.008, z), (-half, y - 0.007, z), (-half * 0.8, y - 0.012, z), (half * 0.8, y - 0.012, z), (half, y - 0.007, z), (half, y + 0.008, z)])

    def paint(index, side):
        if side in (0, 4, 5):
            return ("3a3d44", "shell")
        z = line_up[index][0]
        return (cream if 0.1 < z < 0.14 or 0.5 < z < 0.54 or z > 0.655 else red, "shell")

    loft(m, rings, paint)
    face = lambda u, v: Vector(((u - 0.5) * 0.08, -0.0125 + 0.004 * math.sin(v * math.pi), v * 0.6))  # noqa: E731
    top = Sheet(m, face, (0.08, 0.6))
    for step in range(6):
        a, b = math.pi * step / 3, math.pi * (step + 1) / 3
        for turn in (a, b):
            top.stroke([(0.5, 0.735), (0.5 + math.cos(turn) * 0.32, 0.735 + math.sin(turn) * 0.043)], 0.006, cream, lift=0.004)
    top.stroke([(0.5, 0.24), (0.5, 0.36)], 0.012, GOLD, lift=0.004)
    # The binding, still shut.
    m.box((0, -0.02, 0.33), (0.066, 0.018, 0.15), GRAPHITE, "shell", 0.006, 2)
    m.box((0, -0.045, 0.268), (0.07, 0.045, 0.028), "3b4048", "shell", 0.009, 2)
    m.box((0, -0.06, 0.255), (0.03, 0.03, 0.05), GOLD, "shell", 0.007, 2)
    hose(m, [(-0.034, -0.026, 0.385), (-0.034, -0.062, 0.398), (0.0, -0.075, 0.402), (0.034, -0.062, 0.398), (0.034, -0.026, 0.385)], [0.007] * 5, STEEL, "metal", 6)
    m.box((0, -0.035, 0.41), (0.05, 0.035, 0.02), "3b4048", "shell", 0.006)
    hose(m, [(0.03, -0.02, 0.27), (0.06, -0.04, 0.22), (0.055, -0.05, 0.13), (0.075, -0.045, 0.09)], [0.006, 0.006, 0.006, 0.004], DARK, "strap", 5)
    m.at()
    return m


def cow_bell():
    """In case of cow."""
    m = Model("cow_bell")
    leather = "5d3520"
    # A bell as a smith makes them: wide mouth, flat sides.
    lathe(m, [(0.0, 0.1), (0.1, 0.06), (0.126, 0.014), (0.137, 0.012), (0.137, 0.022), (0.13, 0.03), (0.112, 0.07), (0.1, 0.12), (0.092, 0.165), (0.078, 0.196), (0.05, 0.212), (0.0, 0.215)], "c8963c", "shell", 28, squeeze=0.8)
    for z, r in ((0.058, 0.118), (0.172, 0.0905)):
        loft(m, [[(math.cos(math.tau * s / 28) * (r + a), math.sin(math.tau * s / 28) * (r + a) * 0.8, z + b) for s in range(28)] for a, b in ((0.0, -0.006), (0.005, 0.0), (0.0, 0.006))], "9c6d22", "shell", caps=False)
    m.ball((0.02, -0.02, 0.02), (0.045, 0.045, 0.045), "4d4a45", "metal", 9)
    # A cross on it.
    body = Sheet(m, lambda u, v: Vector((math.sin((u - 0.5) * 0.9) * 0.107, -math.cos((u - 0.5) * 0.9) * 0.107 * 0.8 - 0.0015 + v * 0.012 - 0.006, 0.08 + v * 0.08)), (0.096, 0.08))
    body.stroke([(0.5, 0.05), (0.5, 0.95)], 0.024, "8a5c18", lift=0.0015)
    body.stroke([(0.06, 0.5), (0.94, 0.5)], 0.024, "8a5c18", lift=0.0018)
    # The strap, broad as a hand and stitched with flowers.
    arch = smooth([(0.084, 0.135), (0.106, 0.195), (0.137, 0.265), (0.126, 0.33), (0.078, 0.385), (0.0, 0.405), (-0.078, 0.385), (-0.126, 0.33), (-0.137, 0.265), (-0.106, 0.195), (-0.084, 0.135)], 2)
    count = len(arch)
    half = 0.043
    rings = []
    for index, (x, z) in enumerate(arch):
        a, b = arch[max(index - 1, 0)], arch[min(index + 1, count - 1)]
        way = Vector((b[0] - a[0], b[1] - a[1])).normalized()
        nx, nz = way.y, -way.x
        ring = []
        for y, out in ((-half, 0.0), (-half * 0.9, 0.007), (half * 0.9, 0.007), (half, 0.0), (half * 0.9, -0.007), (-half * 0.9, -0.007)):
            ring.append((x + nx * out, y, z + nz * out))
        rings.append(ring)
    loft(m, rings, leather, "strap")
    for y in (-half * 1.04, half * 1.04):
        hose(m, [(x, y, z) for x, z in arch[::2]], [0.006] * len(arch[::2]), RED, "cloth", 5, steps=1)
    for index in range(3, count - 3, 2):
        x, z = arch[index]
        away = Vector((x, 0, z - 0.265)).normalized()
        color = (RED, SNOW, GOLD)[index // 2 % 3]
        m.ball(tuple(Vector((x, 0, z)) + away * 0.007), (0.028, 0.034, 0.028), color, "cloth", 7)
    for side in (-1, 1):
        for y in (-0.022, 0.022):
            m.ball((side * 0.103, y, 0.168), (0.02, 0.02, 0.02), BRASS, "metal", 7)
    m.box((0, -half - 0.004, 0.405), (0.055, 0.016, 0.05), BRASS, "metal", 0.005, 2)
    m.box((0, -half - 0.014, 0.405), (0.03, 0.006, 0.026), leather, "strap", 0.002)
    # The note, on a thread.
    hose(m, [(0.118, -0.04, 0.2), (0.15, -0.1, 0.17), (0.15, -0.133, 0.115)], [0.003] * 3, "e8dcc0", "cloth", 4)
    m.at(0.142, -0.14, 0.006, 10)
    note = Sheet(m, leaning(0.13, 0.118, 8), (0.13, 0.118))
    note.body(PAPER, 1, 1, thick=0.003)
    note.patch([(0.3, 0.72), (0.7, 0.72), (0.66, 0.3), (0.58, 0.2), (0.42, 0.2), (0.34, 0.3)], WHITE, lift=0.0016)
    note.stroke([(0.3, 0.72), (0.7, 0.72), (0.66, 0.3), (0.58, 0.2), (0.42, 0.2), (0.34, 0.3), (0.3, 0.72)], 0.005, PENCIL)
    note.patch([(0.52, 0.72), (0.7, 0.72), (0.66, 0.46), (0.55, 0.5)], PENCIL, lift=0.0024)
    note.patch([(0.36, 0.34), (0.64, 0.34), (0.58, 0.2), (0.42, 0.2)], "e79a93", lift=0.0024)
    for side in (-1, 1):
        note.stroke([(0.5 + side * 0.2, 0.7), (0.5 + side * 0.33, 0.64)], 0.012, PENCIL)
        note.stroke([(0.5 + side * 0.12, 0.73), (0.5 + side * 0.2, 0.88)], 0.007, PENCIL)
        note.dot((0.5 + side * 0.09, 0.56), 0.006, DARK if side < 0 else WHITE, 8, lift=0.0034)
        note.dot((0.5 + side * 0.05, 0.27), 0.004, PENCIL, 6, lift=0.0034)
    m.at()
    return m


def slope_map():
    """Explains a great deal: it was printed the right way and is read the wrong one."""
    m = Model("slope_map")
    rng = random.Random(4)
    wide, high, folds = 0.42, 0.33, 4
    easel(m, 0.12)
    plain = leaning(wide, high, 13, (0, -0.062, 0.02), folds=folds, depth=0.034)
    # Whatever is drawn below is drawn upright and turned by this.
    sheet = Sheet(m, plain, (wide, high), [step / folds for step in range(1, folds)])
    sheet.body(PAPER, folds, 1, "d8d0bb", thick=0.004)
    over = lambda *points: [(1.0 - u, 1.0 - v) for u, v in points]  # noqa: E731
    sheet.patch(over((0.03, 0.04), (0.97, 0.04), (0.97, 0.96), (0.03, 0.96)), "8fc3dc")
    sheet.patch(over((0.03, 0.04), (0.97, 0.04), (0.97, 0.5), (0.84, 0.66), (0.72, 0.52), (0.6, 0.42), (0.3, 0.5), (0.12, 0.62), (0.03, 0.5)), "c5dbe6", lift=0.0018)
    peak = [(0.08, 0.04), (0.92, 0.04), (0.7, 0.5), (0.62, 0.6), (0.5, 0.9), (0.41, 0.72), (0.33, 0.62), (0.2, 0.3)]
    sheet.patch(over(*peak), SNOW, lift=0.0026)
    sheet.patch(over((0.5, 0.9), (0.62, 0.6), (0.7, 0.5), (0.92, 0.04), (0.74, 0.04), (0.6, 0.4), (0.54, 0.58)), "b4c6d6", lift=0.0032)
    for color, run in ((RED, [(0.49, 0.84), (0.43, 0.66), (0.5, 0.5), (0.4, 0.36), (0.36, 0.2), (0.28, 0.08)]), ("2c62ad", [(0.5, 0.82), (0.53, 0.66), (0.47, 0.5), (0.55, 0.36), (0.5, 0.22), (0.56, 0.08)]),
                       ("23252b", [(0.51, 0.84), (0.6, 0.6), (0.64, 0.42), (0.74, 0.26), (0.78, 0.08)])):
        sheet.stroke(over(*smooth(run, 4)), 0.0095, color, lift=0.0042)
    # The lift with its cabins, the village, the woods.
    sheet.stroke(over((0.2, 0.08), (0.47, 0.8)), 0.0035, PENCIL, lift=0.0042)
    for share in (0.2, 0.45, 0.7):
        u, v = 0.2 + 0.27 * share, 0.08 + 0.72 * share
        sheet.patch(over((u - 0.018, v - 0.05), (u + 0.018, v - 0.05), (u + 0.018, v - 0.008), (u - 0.018, v - 0.008)), GOLD, lift=0.005)
    for u, v in ((0.12, 0.1), (0.17, 0.18), (0.85, 0.12), (0.8, 0.2), (0.88, 0.24), (0.66, 0.14), (0.42, 0.1)):
        for step in range(2):
            sheet.patch(over((u - 0.026, v + step * 0.04), (u + 0.026, v + step * 0.04), (u, v + 0.075 + step * 0.04)), "3f7f62", lift=0.005 + step * 0.0006)
    # Its name and its compass, for whoever stands on the head.
    sheet.patch(over((0.05, 0.8), (0.34, 0.8), (0.34, 0.94), (0.05, 0.94)), "b3392d", lift=0.0036)
    sheet.writing(rng, (0.69, 0.115), 0.92, 0.026, 0.0055, WHITE, lift=0.005)
    sheet.dot(over((0.86, 0.82))[0], 0.03, WHITE, 16, lift=0.0036)
    sheet.patch(over((0.83, 0.82), (0.89, 0.82), (0.86, 0.93)), RED, lift=0.0046)
    sheet.patch(over((0.89, 0.82), (0.83, 0.82), (0.86, 0.71)), PENCIL, lift=0.0046)
    return m


def mitten(m, color, trim, pattern=True):
    """A left one, its cuff at 0 and its fingers along x, its back up. The thumb is always at -y."""
    hose(m, [(0.0, 0, 0), (0.03, 0, 0.002), (0.07, 0, 0.004), (0.105, 0, 0.002), (0.128, 0, 0), (0.136, 0, 0)], [0.027, 0.031, 0.037, 0.035, 0.022, 0.0], color, "cloth", 8, 0.52, steps=1)
    hose(m, [(0.045, -0.022, 0), (0.062, -0.048, 0), (0.086, -0.056, 0), (0.095, -0.056, 0)], [0.013, 0.0145, 0.012, 0.0], color, "cloth", 6, 0.8, steps=1)
    hose(m, [(-0.02, 0, 0), (-0.016, 0, 0), (0.008, 0, 0), (0.012, 0, 0)], [0.026, 0.032, 0.032, 0.027], trim, "cloth", 8, 0.62, steps=1)
    if pattern:
        for x in (0.045, 0.072, 0.099):
            m.tube((x, 0.002, 0.012), (x, 0.002, 0.0235 if x < 0.09 else 0.0215), 0.0075, trim, "cloth", 6)


def forty_mittens():
    """All of the same make and all left. The dogs were not surprised."""
    m = Model("forty_mittens")
    rng = random.Random(40)
    red, cream, straw = "b8392f", "f3ead6", "c69a5c"
    # The basket: woven rings on staves.
    sides = 24
    levels = 5
    for level in range(levels):
        z = 0.012 + level * 0.029
        reach = 1.0 + 0.16 * level / levels
        loop = [(math.cos(math.tau * s / sides) * 0.165 * reach * (1.02 if (s + level) % 2 else 0.985), math.sin(math.tau * s / sides) * 0.115 * reach * (1.02 if (s + level) % 2 else 0.985), z) for s in range(sides)]
        hose(m, loop, [0.0162] * sides, straw if level % 2 else "b0834a", "wood", 5, closed=True, steps=1)
    rim = [(math.cos(math.tau * s / sides) * 0.195, math.sin(math.tau * s / sides) * 0.137, 0.158) for s in range(sides)]
    hose(m, rim, [0.0125] * sides, "8f6433", "wood", 6, closed=True, steps=1)
    m.slab([(math.cos(math.tau * s / 16) * 0.16, math.sin(math.tau * s / 16) * 0.112) for s in range(16)], 0.0, 0.1, "7d5430", "wood")
    for side in (-1, 1):
        hose(m, [(side * 0.19, -0.035, 0.16), (side * 0.222, -0.03, 0.185), (side * 0.228, 0, 0.192), (side * 0.222, 0.03, 0.185), (side * 0.19, 0.035, 0.16)], [0.009] * 5, "8f6433", "wood", 5)
    # The heap. x, y, z, then how each one is turned.
    heap = [(-0.1, 0.05, 0.16, 20, -14), (0.09, 0.05, 0.16, 160, -12), (0.0, 0.07, 0.165, 90, -10), (-0.13, -0.01, 0.165, -30, -10), (0.13, 0.0, 0.165, 200, -14),
            (-0.045, -0.02, 0.2, 60, -20), (0.06, 0.01, 0.205, 120, -16), (0.0, 0.03, 0.225, 10, -12), (0.05, 0.045, 0.24, 190, -18), (0.02, -0.02, 0.25, 75, -34), (-0.02, 0.04, 0.262, 140, -30)]
    for index, (x, y, z, turn, tilt) in enumerate(heap):
        m.at(x, y, z, turn, tilt, rng.uniform(-16, 16))
        mitten(m, red, cream, index > 2)
    # Five hang over the rim, all with the thumb on the same side.
    for x, turn, drop in ((-0.135, -112, 62), (-0.062, -96, 72), (0.012, -90, 74), (0.086, -84, 70), (0.15, -66, 60)):
        y = -math.sqrt(max(1.0 - (x / 0.2) ** 2, 0.05)) * 0.137
        m.at(x, y - 0.012, 0.182, turn, drop)
        mitten(m, red, cream)
    m.at()
    return sized(m, 0.88)


def shelf():
    """Four times three places, see PLACES. What nobody has found yet leaves its place empty."""
    m = Model("shelf")
    wide = COLUMNS * PLACE_WIDE
    deep, thick = 0.42, 0.036
    top = PLACES[0][2]
    head = top + 0.6
    for x in (-wide / 2 - 0.025, wide / 2 + 0.025):
        m.box((x, 0.0, (top + 0.05) / 2 + 0.03), (0.05, deep, top + 0.05), WALNUT, "wood", 0.008)
        m.box((x, deep / 2 - 0.03, (head + top) / 2), (0.05, 0.06, head - top + 0.02), WALNUT, "wood", 0.008)
        for y in (-deep / 2 + 0.05, deep / 2 - 0.05):
            m.ball((x, y, 0.03), (0.075, 0.075, 0.06), BRASS, "metal", 10)
        # Brass on the corners that people walk into.
        for z in (0.1, top + 0.04):
            m.box((x, -deep / 2 + 0.018, z), (0.058, 0.05, 0.07), BRASS, "metal", 0.005)
    for row in range(ROWS):
        z = FIRST_BOARD + row * PLACE_HIGH
        m.box((0, 0, z - thick / 2), (wide, deep - 0.01, thick), PINE, "wood", 0.006)
        m.box((0, -deep / 2 + 0.003, z - thick / 2), (wide, 0.012, thick + 0.004), WALNUT, "wood", 0.003)
        # A card for every place, in a brass holder.
        for column in range(COLUMNS):
            x = (column - (COLUMNS - 1) / 2) * PLACE_WIDE
            m.box((x, -deep / 2 - 0.006, z - thick / 2 - 0.004), (0.17, 0.008, 0.044), BRASS, "metal", 0.002)
            m.box((x, -deep / 2 - 0.0115, z - thick / 2 - 0.004), (0.146, 0.003, 0.028), PAPER, "cloth", 0)
    m.box((0, -0.02, 0.1), (wide, deep - 0.07, 0.13), WALNUT, "wood", 0.008)
    # The back is painted, so that things stand out from it.
    boards = COLUMNS * 3
    for step in range(boards):
        x = -wide / 2 + (step + 0.5) * wide / boards
        m.box((x, deep / 2 - 0.02, (FIRST_BOARD + head) / 2), (wide / boards + 0.001, 0.02, head - FIRST_BOARD), "41585a" if step % 2 else "465f61", "wood", 0.005)
    m.box((0, deep / 2 - 0.035, head + 0.015), (wide + 0.16, 0.12, 0.05), WALNUT, "wood", 0.012, 2)
    m.box((0, deep / 2 - 0.035, head + 0.05), (wide + 0.1, 0.09, 0.022), PINE, "wood", 0.006)
    for row in range(ROWS - 1):
        for column in range(1, COLUMNS):
            x = -wide / 2 + column * PLACE_WIDE
            z = FIRST_BOARD + row * PLACE_HIGH
            m.box((x, 0.01, z + (PLACE_HIGH - thick) / 2), (0.022, deep - 0.05, PLACE_HIGH - thick), PINE, "wood", 0.004)
    # A low rail keeps the top row from walking away; a suitcase on the crown says whose shelf this is.
    for x in [-wide / 2 + step * PLACE_WIDE for step in range(COLUMNS + 1)]:
        m.tube((x, -deep / 2 + 0.025, top), (x, -deep / 2 + 0.025, top + 0.045), 0.007, BRASS, "metal", 6)
    m.tube((-wide / 2, -deep / 2 + 0.025, top + 0.045), (wide / 2, -deep / 2 + 0.025, top + 0.045), 0.007, BRASS, "metal", 6)
    crest = head + 0.115
    m.box((0, deep / 2 - 0.05, crest), (0.25, 0.05, 0.15), BRASS, "metal", 0.02, 2)
    for x in (-0.07, 0.07):
        m.box((x, deep / 2 - 0.052, crest), (0.022, 0.058, 0.155), WALNUT, "strap", 0.004)
    hose(m, [(-0.05, deep / 2 - 0.05, crest + 0.07), (-0.045, deep / 2 - 0.05, crest + 0.105), (0.045, deep / 2 - 0.05, crest + 0.105), (0.05, deep / 2 - 0.05, crest + 0.07)], [0.01] * 4, WALNUT, "strap", 6)
    # The lamp that hangs over it.
    for x in (-0.62, 0.62):
        hose(m, [(x, deep / 2 - 0.03, head + 0.06), (x, deep / 2 - 0.1, head + 0.15), (x, -0.04, head + 0.16), (x, -0.1, head + 0.11)], [0.009] * 4, BRASS, "metal", 6)
        m.tube((x, -0.1, head + 0.05), (x, -0.1, head + 0.12), 0.075, "2f5a4c", "shell", 14, 0.03)
        m.tube((x, -0.1, head + 0.045), (x, -0.1, head + 0.052), 0.062, "ffe0a0", "lamp", 12)
    return m


def ribbon():
    """A bow for the lid of any bag. Its knot is at 0, its foot on the lid. Ivory with a dark rim: no
    flight has that, and it is seen on every coat."""
    m = Model("ribbon")
    satin, shade, rim = "f6efdf", "ddd1b8", "3a2f3c"
    half = 0.052

    def band(points, wide):
        """A flat ribbon along points (y, z, x), as wide as told at each of them."""
        path = smooth([(*point, size) for point, size in zip(points, wide)], 4)
        rings = []
        for index, (y, z, x, size) in enumerate(path):
            a, b = path[max(index - 1, 0)], path[min(index + 1, len(path) - 1)]
            way = Vector((b[0] - a[0], b[1] - a[1])).normalized()
            ny, nz = -way.y * 0.005, way.x * 0.005
            edges = (-size, -size * 0.8, size * 0.8, size)
            rings.append([(x + e, y + ny, z + nz) for e in edges] + [(x + e, y - ny, z - nz) for e in edges[::-1]])
        loft(m, rings, lambda index, side: (satin if side == 1 else shade if side == 5 else rim, "strap"))

    for side in (-1, 1):
        band([(side * 0.012, 0.06, 0), (side * 0.09, 0.135, 0), (side * 0.19, 0.17, 0), (side * 0.255, 0.115, 0), (side * 0.2, 0.05, 0), (side * 0.1, 0.045, 0), (side * 0.012, 0.055, 0)],
             [half * 0.45, half * 0.95, half * 1.25, half * 1.3, half * 1.2, half * 0.9, half * 0.45])
        band([(side * 0.01, 0.06, 0.0), (side * 0.07, 0.05, 0.05), (side * 0.13, 0.014, 0.1), (side * 0.2, 0.012, 0.15)], [half * 0.45, half * 0.75, half * 0.9, half * 0.95])
    m.ball((0, 0, 0.066), (0.085, 0.07, 0.075), satin, "strap", 10)
    for x in (-0.036, 0.036):
        m.tube((x - 0.004, 0, 0.066), (x + 0.004, 0, 0.066), 0.024, rim, "strap", 10)
    m.box((0, 0, 0.014), (0.07, 0.07, 0.028), shade, "strap", 0.01)
    return m


def quill_trolley():
    """The case of Mr Quill: older than the belts it rides on. Leather, two straps, wheels that somebody added
    later. It stands on the same ground as the trolley of everybody else."""
    m = Model("quill_trolley")
    leather, dark, edge = "80502c", "4a2a17", "b98954"
    m.box((0, 0, 0.225), (0.7, 0.54, 0.33), leather, "strap", 0.05, 3)
    # The seam where it opens, and thread along all rims.
    m.box((0, 0, 0.275), (0.708, 0.548, 0.016), BRASS, "metal", 0.004)
    for x in (-0.29, 0.29):
        for y in (-0.21, 0.21):
            for z in (0.105, 0.345):
                m.box((x * 1.045, y * 1.06, z), (0.105, 0.105, 0.105), dark, "strap", 0.03, 2)
    for x in (-0.2, 0.2):
        m.box((x, 0, 0.225), (0.056, 0.556, 0.346), dark, "strap", 0.012)
        for y in (-0.281, 0.281):
            m.box((x, y, 0.3), (0.082, 0.014, 0.06), BRASS, "metal", 0.005)
            m.box((x, y * 1.02, 0.3), (0.046, 0.012, 0.028), dark, "strap", 0.003)
    for x in (-0.07, 0.07):
        m.box((x, -0.277, 0.272), (0.05, 0.016, 0.05), BRASS, "metal", 0.006)
    hose(m, [(-0.09, -0.27, 0.235), (-0.085, -0.31, 0.225), (0.085, -0.31, 0.225), (0.09, -0.27, 0.235)], [0.016, 0.015, 0.015, 0.016], dark, "strap", 7)
    # Two big wheels and the drawbar of a garden cart.
    for y in (-0.235, 0.235):
        m.tube((0.275, y - 0.026, 0.075), (0.275, y + 0.026, 0.075), 0.075, DARK, "rubber", 16)
        m.tube((0.275, y - 0.031, 0.075), (0.275, y + 0.031, 0.075), 0.046, BRASS, "metal", 12)
    m.box((-0.27, 0, 0.032), (0.06, 0.36, 0.064), dark, "strap", 0.012)
    for y in (-0.1, 0.1):
        m.tube((-0.33, y, 0.33), (-0.385, y, 0.33), 0.011, BRASS, "metal", 6)
    m.tube((-0.385, -0.115, 0.33), (-0.385, 0.115, 0.33), 0.017, WALNUT, "wood", 8)
    # Where it has been. The biggest one is a paper label with a quill.
    lid = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.7, (v - 0.5) * 0.54, 0.3905)), (0.7, 0.54))
    lid.patch([(0.36, 0.33), (0.64, 0.33), (0.64, 0.68), (0.36, 0.68)], PAPER)
    lid.stroke([(0.38, 0.365), (0.62, 0.365), (0.62, 0.645), (0.38, 0.645), (0.38, 0.365)], 0.005, "8a2f24")
    lid.patch([(0.43, 0.42), (0.455, 0.5), (0.52, 0.6), (0.575, 0.62), (0.565, 0.55), (0.52, 0.475), (0.455, 0.42)], INK, lift=0.0022)
    lid.stroke([(0.405, 0.385), (0.45, 0.46), (0.55, 0.6)], 0.004, PAPER, lift=0.003)
    for u, v, color, mark in ((0.09, 0.72, "3f7f86", SNOW), (0.91, 0.27, "b8562f", GOLD)):
        lid.dot((u + 0.02 * (1 if u < 0.5 else -1), v), 0.042, color, 14)
        lid.ring((u + 0.02 * (1 if u < 0.5 else -1), v), 0.032, 0.005, mark, 14)
    lid.patch([(0.8, 0.72), (0.93, 0.68), (0.95, 0.8), (0.82, 0.84)], "d8c391")
    return m


VIOLIN = [(-0.36, 0.06), (-0.355, 0.12), (-0.31, 0.155), (-0.22, 0.158), (-0.13, 0.135), (-0.03, 0.128), (0.05, 0.118), (0.13, 0.082), (0.24, 0.066), (0.33, 0.062), (0.36, 0.035)]


def violin_case():
    """Small, light, and it has its own opinion about the timetable."""
    m = Model("violin_case")
    shell, rim, velvet = "2f3b46", "c9a45a", "7d2b35"
    curve = smooth(VIOLIN, 2)
    m.slab(bags.outline(curve), 0.02, 0.2, shell, "strap", 0.03, 2)
    m.slab(bags.outline([(x * 1.012, y * 1.035) for x, y in curve]), 0.108, 0.124, rim, "metal")
    m.slab(bags.outline([(x * 0.74 - 0.03, y * 0.62) for x, y in curve]), 0.196, 0.208, "3a4854", "strap", 0.005)
    for x, y in ((-0.25, 0.163), (0.02, 0.128), (0.25, 0.07)):
        for side in (-1, 1):
            m.box((x, side * y, 0.118), (0.045, 0.02, 0.052), rim, "metal", 0.005)
    hose(m, [(-0.17, -0.142, 0.11), (-0.16, -0.185, 0.11), (-0.05, -0.18, 0.11), (-0.04, -0.128, 0.11)], [0.011] * 4, DARK, "rubber", 7)
    for x in (-0.29, 0.29):
        for side in (-1, 1):
            m.ball((x, side * (0.1 if x < 0 else 0.03), 0.022), (0.035, 0.035, 0.03), DARK, "rubber", 7)
    # A violin in gold leaf, so that nobody lays skis on top.
    lid = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.72, (v - 0.5) * 0.3, 0.2085)), (0.72, 0.3))
    body = [(0.17, 0.5), (0.18, 0.62), (0.23, 0.69), (0.29, 0.66), (0.33, 0.59), (0.37, 0.61), (0.42, 0.65), (0.465, 0.61), (0.475, 0.5)]
    body = smooth(body, 3)
    lid.patch([*body, *[(u, 1.0 - v) for u, v in body[-2:0:-1]]], rim)
    lid.stroke([(0.44, 0.5), (0.72, 0.5)], 0.018, rim)
    lid.dot((0.735, 0.5), 0.017, rim)
    lid.stroke([(0.24, 0.5), (0.7, 0.5)], 0.006, velvet, lift=0.0026)
    for side in (-1, 1):
        lid.stroke([(0.3, 0.5 + side * 0.07), (0.355, 0.5 + side * 0.055)], 0.007, velvet, lift=0.0026)
    return m


def crate_eleven():
    """The goose crate of the eleventh passenger, who has counted. The number is on the roof, on both sides and behind."""
    m = bags.pet_crate("crate_eleven", None, "5f6d5b", "f0e6cb", False)
    roof = Sheet(m, lambda u, v: Vector((-0.09 + (u - 0.5) * 0.5, (v - 0.5) * 0.46, 0.5165)), (0.5, 0.46))
    roof.patch([(0.1, 0.09), (0.9, 0.09), (0.9, 0.91), (0.1, 0.91)], "f4ecd8")
    roof.stroke([(0.13, 0.125), (0.87, 0.125), (0.87, 0.875), (0.13, 0.875), (0.13, 0.125)], 0.012, "20242b")
    roof.number("11", (0.21, 0.24), 0.24, 0.05, "20242b", lift=0.003)
    for turn in (0, 180):
        m.at(0, 0, 0, turn)
        # A board across the bars.
        m.box((-0.09 if turn == 0 else 0.09, -0.278, 0.3), (0.3, 0.014, 0.2), "f4ecd8", "paint", 0.004)
        side = Sheet(m, lambda u, v, s=turn: Vector(((-0.09 if s == 0 else 0.09) + (u - 0.5) * 0.3, -0.2855, 0.2 + v * 0.2)), (0.3, 0.2))
        side.number("11", (0.25, 0.14), 0.145, 0.032, "20242b")
    m.at()
    return m


TAPE = 0.42
"""Height of the middle of the tape."""


def tape_post():
    """Stands at the corners of what is closed. `tape_span` goes from the middle of one to the middle of the next."""
    m = Model("tape_post")
    lathe(m, [(0.0, 0.0), (0.15, 0.0), (0.152, 0.022), (0.12, 0.04), (0.045, 0.058), (0.034, 0.07)][1:], GRAPHITE, "rubber", 18)
    heights = [0.06, 0.15, 0.25, 0.35, 0.49, 0.53]
    for index, (low, high) in enumerate(zip(heights, heights[1:])):
        m.tube((0, 0, low), (0, 0, high), 0.03 if index < 4 else 0.034, WHITE if index % 2 else RED, "shell", 12)
    m.tube((0, 0, TAPE - 0.05), (0, 0, TAPE + 0.05), 0.037, GRAPHITE, "rubber", 12)
    m.ball((0, 0, 0.545), (0.085, 0.085, 0.075), RED, "shell", 12)
    return m


def tape_span():
    """One field of tape along x, from -0.5 to 0.5. It meets the next span at the same height."""
    m = Model("tape_span")
    stripes, half, steps = 5, 0.037, 20
    # Hangs a little and turns a little, as tape does.
    sag = lambda u: 0.03 * (1.0 - (2.0 * u - 1.0) ** 2)  # noqa: E731
    lean = lambda u: 0.18 * math.sin(math.tau * u)  # noqa: E731

    def spot(u, v):
        a = lean(u)
        return Vector((u - 0.5, math.sin(a) * (v - 0.5) * 2 * half, TAPE - sag(u) + math.cos(a) * (v - 0.5) * 2 * half))

    slant = 0.07
    for index in range(-1, stripes * 2 + 1):
        color = RED if index % 2 else WHITE
        for step in range(3):
            low, high = (index + step / 3) / (stripes * 2), (index + (step + 1) / 3) / (stripes * 2)
            foot, head = [min(max(u, 0.0), 1.0) for u in (low, high)], [min(max(u + slant, 0.0), 1.0) for u in (low, high)]
            corners = [spot(foot[0], 0), spot(foot[1], 0), spot(head[1], 1), spot(head[0], 1)]
            if (corners[1] - corners[0]).length + (corners[2] - corners[3]).length < 1e-4:
                continue
            if (corners[1] - corners[0]).length < 1e-5:
                corners.pop(1)
            elif (corners[2] - corners[3]).length < 1e-5:
                corners.pop(2)
            m.face(corners, color, "shell")
            m.face([point + Vector((0, 0.002, 0)) for point in corners[::-1]], color, "shell")
    return m


def glass_field():
    """A window in the floor. Belts run over it, so its frame goes to the rim of the field and its corners carry
    lamps: that much is seen beside a belt."""
    m = Model("glass_field")
    rim, high = 0.105, 0.02
    m.box((0, 0, 0.004), (0.98 - rim, 0.98 - rim, 0.008), "28505f", "glass", 0)
    inner = 0.5 - rim
    # Depth: a darker middle, a lighter border, and the light that runs across.
    m.face([(-inner * 0.8, -inner * 0.8, 0.0088), (inner * 0.8, -inner * 0.8, 0.0088), (inner * 0.8, inner * 0.8, 0.0088), (-inner * 0.8, inner * 0.8, 0.0088)], "16313d", "glass")
    for at, wide, color in ((-0.18, 0.11, "4d8193"), (0.02, 0.05, "3f7183"), (0.12, 0.025, "5a91a3")):
        points = []
        for x, y in ((at - wide / 2, -inner), (at + wide / 2, -inner), (at + wide / 2 + 0.3, inner), (at - wide / 2 + 0.3, inner)):
            points.append((min(max(x, -inner), inner), y, 0.0096))
        m.face(points, color, "glass")
    for side in (-1, 1):
        # Brass between two dark lines, or it would be lost on a pale floor.
        m.box((0, side * (0.5 - rim / 2 - 0.009), high / 2), (0.964, rim - 0.018, high), "d6a548", "shell", 0.006)
        m.box((side * (0.5 - rim / 2 - 0.009), 0, high / 2), (rim - 0.018, 1.0 - 2 * rim, high), "d6a548", "shell", 0.006)
        m.box((0, side * 0.491, 0.007), (1.0, 0.018, 0.014), "2b2118", "rubber", 0)
        m.box((side * 0.491, 0, 0.007), (0.018, 0.964, 0.014), "2b2118", "rubber", 0)
        m.box((0, side * (inner - 0.006), 0.007), (2 * inner, 0.012, 0.014), "5b4420", "rubber", 0)
        m.box((side * (inner - 0.006), 0, 0.007), (0.012, 2 * inner, 0.014), "5b4420", "rubber", 0)
        for other in (-1, 1):
            m.slab([(side * (0.5 - a), other * (0.5 - b)) for a, b in ((0.02, 0.02), (0.22, 0.02), (0.22, 0.09), (0.09, 0.22), (0.02, 0.22))], 0.004, 0.0245, BRASS, "metal", 0.003)
            m.tube((side * 0.436, other * 0.436, 0.02), (side * 0.436, other * 0.436, 0.03), 0.032, "ffe6b0", "lamp", 12)
    return m


FINDS = (sandwich, left_shoe, second_trophy, flamingo_tired, santa_letter, page_one, jar_of_snow, single_ski, cow_bell, slope_map, forty_mittens, page_two)
STORIES = (shelf, ribbon, quill_trolley, violin_case, crate_eleven, tape_post, tape_span, glass_field)


if __name__ == "__main__":
    from finds_dune import DUNE_FINDS
    from finds_moor import MOOR_FINDS
    from finds_middle import MIDDLE_FINDS
    from finds_north import NORTH_FINDS
    from finds_sea import SEA_FINDS

    export("keepsakes", triangles([build() for build in (*FINDS, *SEA_FINDS, *MOOR_FINDS, *DUNE_FINDS, *NORTH_FINDS, *MIDDLE_FINDS, *STORIES)]))
