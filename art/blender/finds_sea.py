"""The twelve finds of Costa Mirage and Old Harbour. They follow the rules of `keepsakes.py`, which exports
them with the others: the front is -y, nothing is wider than 0.44 or deeper than 0.3."""

import math
import random

from craft import lathe
from forms import hoop, hose
from kit import DARK, STEEL, WHITE, Model
from keepsakes import BRASS, GOLD, INK, PAPER, PENCIL, RED, WALNUT, arrowed, notebook_page
from mathutils import Vector
from paper import Sheet, leaning
from shapes import loft

SAND, SEA, FOAM, STRAW = "e3c88f", "3f8fa8", "eef6f5", "dfb765"


def lying(m, profile, color, z, turn=0.0, mat="glass", sides=24):
    """A turned body that lies along x: pairs of (x, radius)."""
    a = math.radians(turn)
    rings = []
    for x, r in profile:
        ring = []
        for step in range(sides):
            b = math.tau * step / sides
            y, up = math.cos(b) * r, math.sin(b) * r
            ring.append((x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), z + up))
        rings.append(ring)
    loft(m, rings, color, mat)


def starfish(m, x, y, z, size, color):
    """It lies on its belly and has seen the bottle come."""
    for step in range(5):
        a = math.tau * step / 5 + 0.3
        far = (x + math.cos(a) * size, y + math.sin(a) * size, z - 0.004)
        m.tube((x, y, z + size * 0.16), far, size * 0.36, color, "cloth", 8, size * 0.1)
        m.ball((x + math.cos(a) * size * 0.45, y + math.sin(a) * size * 0.45, z + size * 0.38), (size * 0.16, size * 0.16, size * 0.12), FOAM, "cloth", 6)
    m.ball((x, y, z + size * 0.2), (size * 0.8, size * 0.8, size * 0.5), color, "cloth", 10)


def bottle_message():
    """Please send more bottles."""
    m = Model("bottle_message")
    # A heap of the beach, and the bottle that it came with.
    rings = []
    for share, z in ((1.0, 0.0), (0.97, 0.018), (0.74, 0.045), (0.4, 0.062), (0.02, 0.066)):
        rings.append([(math.cos(math.tau * s / 26) * 0.2 * share * (1 + 0.05 * math.sin(s * 1.9)), math.sin(math.tau * s / 26) * 0.12 * share, z) for s in range(26)])
    loft(m, rings, SAND, "cloth")
    m.at(0.0, 0.0, 0.0, 0, -13)
    body = [(-0.15, 0.0), (-0.152, 0.05), (-0.14, 0.068), (0.03, 0.068), (0.07, 0.058), (0.1, 0.03), (0.16, 0.026), (0.162, 0.034), (0.178, 0.034), (0.18, 0.0)]
    lying(m, body, "4f9b6d", 0.13)
    lying(m, [(0.165, 0.0), (0.168, 0.0215), (0.21, 0.024), (0.213, 0.0)], "b98a55", 0.13, mat="cloth", sides=14)
    # The letter looks through the glass, and light lies on it.
    note = Sheet(m, lambda u, v: Vector((-0.115 + u * 0.145, -math.cos((v - 0.42) * 1.5) * 0.0695, 0.13 + math.sin((v - 0.42) * 1.5) * 0.0695)), (0.145, 0.1))
    note.body(PAPER, 1, 7, thick=0.001)
    rng = random.Random("bottle")
    for row, end in enumerate((0.9, 0.82, 0.55)):
        note.writing(rng, (0.1, 0.72 - row * 0.24), end, 0.013, 0.0032, INK)
    m.tube((-0.128, -0.05, 0.185), (0.02, -0.05, 0.185), 0.0038, WHITE, "cloth", 6)
    m.tube((0.105, -0.018, 0.151), (0.15, -0.018, 0.151), 0.003, WHITE, "cloth", 6)
    m.at()
    starfish(m, -0.115, -0.095, 0.022, 0.045, "e0705a")
    for x, y in ((0.11, -0.095), (0.15, -0.07), (0.075, -0.112)):
        m.ball((x, y, 0.026), (0.03, 0.022, 0.018), "b9b3a6", "cloth", 8)
    return m


def sun_hat_horse():
    """A sun hat with two holes. Correctly placed."""
    m = Model("sun_hat_horse")
    # It hangs over a stand, as in the shop.
    lathe(m, [(0.0, 0.0), (0.085, 0.0), (0.09, 0.012), (0.03, 0.024), (0.014, 0.05), (0.013, 0.2), (0.0, 0.2)], WALNUT, "wood", 20)
    m.at(0, 0, 0.19, 0, 0, 17)
    rows = []
    for reach, z in ((0.205, -0.016), (0.21, -0.008), (0.16, 0.012), (0.104, 0.016), (0.1, 0.055), (0.09, 0.105), (0.066, 0.13), (0.0, 0.137)):
        rows.append([(math.cos(math.tau * s / 40) * max(reach, 0.001), math.sin(math.tau * s / 40) * max(reach, 0.001) * 0.76, z + (0.012 * math.cos(math.tau * s / 20) if reach > 0.15 else 0.0)) for s in range(40)])
    loft(m, rows, lambda index, side: (STRAW if (side + index) % 2 else "c99a45", "cloth"))
    lathe(m, [(0.1035, 0.018), (0.107, 0.022), (0.1035, 0.05), (0.1, 0.052)], RED, "cloth", 40, squeeze=0.76)
    for side in (-1, 1):
        # The holes, hemmed, and what they are for.
        m.at(side * 0.128, -0.01, 0.203, 0, side * 7, 17)
        hoop(m, (0, 0, 0.006), 0.034, 0.007, RED, "cloth", "z", 18, 6)
        m.tube((0, 0, -0.004), (0, 0, 0.0045), 0.031, "3a2b1c", "cloth", 18)
    # A daisy, half eaten.
    m.at(0.05, -0.082, 0.226, 0, 0, 17)
    for step in range(5):
        a = math.tau * step / 8 + 0.5
        m.ball((math.cos(a) * 0.025, -0.006, math.sin(a) * 0.025), (0.026, 0.01, 0.026), WHITE, "cloth", 8)
    m.ball((0, -0.01, 0), (0.022, 0.016, 0.022), GOLD, "cloth", 9)
    m.at()
    return m


def one_ring():
    """See: the other ring."""
    m = Model("one_ring")
    red, plush = "8e2436", "5f1524"
    m.box((0, 0.0, 0.04), (0.2, 0.17, 0.08), red, "cloth", 0.014, 2)
    m.box((0, -0.004, 0.083), (0.174, 0.144, 0.012), plush, "cloth", 0.005)
    # The lid stands open, lined with silk.
    m.at(0, 0.082, 0.08, 0, 0, -17)
    m.box((0, 0.02, 0.09), (0.2, 0.05, 0.17), red, "cloth", 0.014, 2)
    m.box((0, -0.006, 0.09), (0.166, 0.006, 0.136), "f1e3d3", "cloth", 0.002)
    lid = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.12, -0.0105, 0.045 + v * 0.09)), (0.12, 0.09))
    lid.stroke([(0.5, 0.12), (0.18, 0.5), (0.2, 0.8), (0.38, 0.86), (0.5, 0.68), (0.62, 0.86), (0.8, 0.8), (0.82, 0.5), (0.5, 0.12)], 0.006, GOLD, soft=2)
    m.at()
    # Two places, and one of them is empty.
    for side in (-1, 1):
        m.box((side * 0.045, -0.004, 0.09), (0.016, 0.076, 0.004), "2f0a12", "cloth", 0)
    m.at(-0.045, -0.004, 0.13, 8)
    hoop(m, (0, 0, 0), 0.041, 0.0085, GOLD, "shell", "x", 32, 10)
    m.at()
    m.tube((-0.045, -0.004, 0.174), (-0.045, -0.004, 0.184), 0.011, GOLD, "shell", 10, 0.014)
    m.ball((-0.045, -0.004, 0.192), (0.03, 0.03, 0.026), "bfe6f2", "glass", 6)
    card = Sheet(m, leaning(0.1, 0.062, 12, (0.075, -0.105, 0.0)), (0.1, 0.062))
    card.body(PAPER, 1, 1, thick=0.003)
    arrowed(card, [(0.2, 0.5), (0.8, 0.5)], 0.006, "9c2f22")
    return m


def late_guide():
    """A guide to being late. Overdue since 2009."""
    m = Model("late_guide")
    for index, (color, wide, thick, turn) in enumerate((("3b5f7a", 0.3, 0.045, 4), ("8f6b3a", 0.27, 0.036, -7))):
        m.at(0, 0.01, 0.023 + index * 0.043, turn)
        m.box((0, 0, 0), (wide, 0.2, thick), color, "strap", 0.006)
        m.box((0.006, -0.004, 0), (wide - 0.004, 0.196, thick - 0.014), PAPER, "cloth", 0)
    # The guide itself stands on them, its bookmark at page three.
    m.at(-0.01, 0.0, 0.088, 0, 0, -9)
    m.box((0, 0.02, 0.135), (0.2, 0.05, 0.27), "c9543a", "strap", 0.006)
    m.box((0.007, 0.02, 0.135), (0.192, 0.036, 0.258), PAPER, "cloth", 0)
    cover = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.19, -0.0062, 0.005 + v * 0.26)), (0.19, 0.26))
    cover.ring((0.5, 0.56), 0.062, 0.008, FOAM, 28)
    for step in range(12):
        a = math.tau * step / 12
        cover.stroke([(0.5 + math.cos(a) * 0.26, 0.56 + math.sin(a) * 0.19), (0.5 + math.cos(a) * 0.29, 0.56 + math.sin(a) * 0.212)], 0.004, FOAM)
    cover.stroke([(0.5, 0.56), (0.5, 0.72)], 0.008, FOAM)
    cover.stroke([(0.5, 0.56), (0.64, 0.5)], 0.008, FOAM)
    # The hour hand has given up and hangs.
    cover.stroke([(0.5, 0.56), (0.44, 0.42)], 0.005, GOLD)
    for v, end in ((0.9, 0.82), (0.17, 0.7)):
        cover.stroke([(0.2, v), (end, v)], 0.012, GOLD)
    cover.stroke([(0.2, 0.1), (0.55, 0.1)], 0.007, GOLD)
    m.box((0.055, 0.02, 0.29), (0.022, 0.003, 0.06), "2f6d99", "cloth", 0)
    m.at()
    slip = Sheet(m, leaning(0.12, 0.07, 14, (0.12, -0.112, 0.0), roll=-4), (0.12, 0.07))
    slip.body(PAPER, 1, 1, thick=0.003)
    slip.number("2009", (0.14, 0.24), 0.034, 0.0055, "9c2f22")
    return m


def bucket_sand():
    """A bucket, full of sand. He built it here and wants to fly it home."""
    m = Model("bucket_sand")
    lathe(m, [(0.0, 0.0), (0.088, 0.0), (0.092, 0.006), (0.122, 0.17), (0.13, 0.172), (0.131, 0.184), (0.121, 0.186), (0.118, 0.172), (0.0, 0.172)], "e2503c", "shell", 30)
    lathe(m, [(0.1035, 0.066), (0.1065, 0.069), (0.1155, 0.118), (0.1125, 0.121)], "f4c430", "shell", 30)
    # A castle, four towers and a flag, all inside.
    lathe(m, [(0.119, 0.17), (0.115, 0.186), (0.05, 0.2), (0.0, 0.203)], SAND, "cloth", 26)
    for x, y, tall in ((-0.052, -0.03, 0.075), (0.052, -0.03, 0.075), (-0.05, 0.045, 0.07), (0.05, 0.045, 0.07), (0.0, 0.01, 0.12)):
        wide = 0.03 if tall < 0.1 else 0.038
        m.tube((x, y, 0.185), (x, y, 0.19 + tall), wide, SAND, "cloth", 16, wide * 0.86)
        for step in range(5):
            a = math.tau * step / 5 + 0.3
            m.box((x + math.cos(a) * wide * 0.68, y + math.sin(a) * wide * 0.68, 0.195 + tall), (0.014, 0.014, 0.014), "d3b579", "cloth", 0.002)
    m.box((0, -0.036, 0.215), (0.026, 0.01, 0.034), "8d6f42", "cloth", 0)
    m.tube((0, 0.01, 0.305), (0, 0.01, 0.385), 0.003, WHITE, "cloth", 6)
    m.face([(0.002, 0.009, 0.382), (0.002, 0.009, 0.346), (0.062, 0.004, 0.364)], "2f8fa8", "cloth")
    m.face([(0.062, 0.005, 0.364), (0.002, 0.011, 0.346), (0.002, 0.011, 0.382)], "2f8fa8", "cloth")
    # The handle hangs, the spade leans.
    hose(m, [(-0.13, 0, 0.17), (-0.12, -0.075, 0.12), (0.0, -0.128, 0.09), (0.12, -0.075, 0.12), (0.13, 0, 0.17)], [0.0055] * 5, WHITE, "shell", 7)
    m.tube((0.172, -0.05, 0.095), (0.146, 0.03, 0.29), 0.0085, "f4c430", "shell", 10)
    m.box((0.144, 0.034, 0.3), (0.056, 0.016, 0.016), "f4c430", "shell", 0.006, 2)
    m.at(0.18, -0.075, 0.05, 0, -4, -18)
    m.box((0, 0, 0), (0.07, 0.01, 0.1), "f4c430", "shell", 0.004)
    m.at()
    return m


def page_three():
    """They all come at noon. Let them. You have until sunset."""
    m, sheet = notebook_page("page_three", "3", 0.13)
    # The sun goes over the page from noon to the sea.
    sheet.stroke([(0.17, 0.33), (0.93, 0.33)], 0.005, PENCIL)
    for row in range(2):
        sheet.stroke([(0.2 + row * 0.05 + step * 0.055, 0.29 - row * 0.03 + (0.01 if step % 2 else 0.0)) for step in range(11 - row * 2)], 0.003, "2f6d99", soft=2)
    sheet.stroke([(0.24, 0.62), (0.4, 0.715), (0.58, 0.69), (0.72, 0.58), (0.79, 0.43)], 0.0035, "9c2f22", soft=4)
    for u, v, size in ((0.33, 0.655, 0.03), (0.8, 0.345, 0.034)):
        sheet.dot((u, v), size, "e2a63a", 18, lift=0.0026)
        for step in range(8):
            a = math.tau * step / 8 if v > 0.5 else math.pi * step / 7
            sheet.stroke([(u + math.cos(a) * size * 1.35 / 0.3, v + math.sin(a) * size * 1.35 / 0.4), (u + math.cos(a) * size * 1.8 / 0.3, v + math.sin(a) * size * 1.8 / 0.4)], 0.004, "e2a63a")
    # A heap of cases on the left, and a thin even line of them on the right.
    for row, count in enumerate((4, 3, 2, 1)):
        for step in range(count):
            u, v = 0.18 + row * 0.033 + step * 0.066, 0.336 + row * 0.036
            sheet.patch([(u, v), (u + 0.056, v), (u + 0.056, v + 0.03), (u, v + 0.03)], ("8f6a44", "7a5c41")[(row + step) % 2], lift=0.0024)
    for step in range(3):
        u = 0.5 + step * 0.085
        sheet.patch([(u, 0.336), (u + 0.05, 0.336), (u + 0.05, 0.366), (u, 0.366)], "8f6a44", lift=0.0024)
    arrowed(sheet, [(0.41, 0.44), (0.52, 0.47), (0.66, 0.45)], 0.006, "9c2f22", 3)
    return m


def ship_bottle():
    """A ship in a bottle, with a leak. The bottle is fine."""
    m = Model("ship_bottle")
    # Its cradle stands in a puddle.
    puddle = [(math.cos(math.tau * s / 24) * 0.17 * (1 + 0.12 * math.sin(s * 1.3)) + 0.02, math.sin(math.tau * s / 24) * 0.105, 0.0) for s in range(24)]
    loft(m, [puddle, [(x * 0.96, y * 0.96, 0.005) for x, y, _ in puddle]], "7fb9cf", "glass")
    for x in (-0.09, 0.06):
        m.box((x, 0.01, 0.034), (0.02, 0.13, 0.06), WALNUT, "wood", 0.006)
    z = 0.145
    # The front of the glass is left out, as with the jar of snow.
    rings = []
    for x, r in ((-0.17, 0.02), (-0.168, 0.07), (-0.15, 0.088), (0.06, 0.088), (0.1, 0.07), (0.125, 0.034), (0.175, 0.03)):
        rings.append([(x, 0.01 - math.sin(math.radians(a)) * r * -1, z + math.cos(math.radians(a)) * r) for a in range(-14, 195, 11)])
    loft(m, rings, "b9dbe2", "glass", caps=False)
    loft(m, [ring[::-1] for ring in rings], "d6ebee", "glass", caps=False)
    lying(m, [(0.17, 0.0), (0.172, 0.036), (0.19, 0.036), (0.192, 0.0)], "d6ebee", z)
    lying(m, [(0.19, 0.0), (0.191, 0.026), (0.215, 0.028), (0.217, 0.0)], "b98a55", z, mat="cloth", sides=14)
    # Sea, and a ship that lies a little too deep in it.
    sea = [(-0.15, 0.07), (-0.15, -0.036), (0.07, -0.036), (0.085, 0.07)]
    m.slab(sea, z - 0.05, z - 0.026, SEA, "glass")
    for step in range(6):
        m.ball((-0.128 + step * 0.036, -0.035, z - 0.028), (0.034, 0.012, 0.012), FOAM, "cloth", 7)
    m.at(-0.04, 0.0, z - 0.02, 0, 7)
    hull = []
    for x, half, low in ((-0.075, 0.016, 0.004), (-0.05, 0.024, -0.008), (0.02, 0.024, -0.008), (0.06, 0.013, 0.0), (0.082, 0.002, 0.016)):
        hull.append([(x, -half * 0.5, low), (x, half * 0.5, low), (x, half, 0.028), (x, -half, 0.028)])
    loft(m, hull, "7a3f28", "wood")
    for x, tall in ((-0.045, 0.062), (0.0, 0.076), (0.04, 0.056)):
        m.tube((x, 0, 0.02), (x, 0, 0.03 + tall), 0.0025, "d9b98a", "wood", 6)
        for low, high, wide in ((0.034, 0.03 + tall * 0.55, 0.026), (0.036 + tall * 0.55, 0.028 + tall, 0.019)):
            m.face([(x - wide * 0.7, -0.012, low), (x + wide * 0.7, -0.012, low), (x + wide * 0.55, -0.004, high), (x - wide * 0.55, -0.004, high)], FOAM, "cloth")
    m.at()
    for x, high in ((0.1, 0.07), (0.103, 0.036)):
        m.ball((x, -0.05, high), (0.012, 0.012, 0.02), "7fb9cf", "glass", 8)
    m.tube((-0.14, -0.012, z + 0.083), (0.03, -0.012, z + 0.083), 0.0035, WHITE, "cloth", 6)
    return m


def tuning_fork():
    """It hums when Mrs Pike shouts."""
    m = Model("tuning_fork")
    m.box((0, 0, 0.045), (0.26, 0.14, 0.09), "a8703d", "wood", 0.008)
    m.box((0, -0.0705, 0.045), (0.2, 0.003, 0.05), "3a2415", "wood", 0)
    m.box((0, 0, 0.0925), (0.24, 0.12, 0.005), "c58c52", "wood", 0.002)
    m.tube((0, 0, 0.09), (0, 0, 0.17), 0.0125, STEEL, "shell", 14)
    m.ball((0, 0, 0.168), (0.034, 0.03, 0.03), STEEL, "shell", 12)
    hose(m, [(-0.045, 0, 0.41), (-0.045, 0, 0.24), (-0.038, 0, 0.2), (0, 0, 0.178), (0.038, 0, 0.2), (0.045, 0, 0.24), (0.045, 0, 0.41)], [0.0125] * 7, STEEL, "shell", 12)
    # It hums already: two short lines on each side.
    for side in (-1, 1):
        for step in range(2):
            x = side * (0.085 + step * 0.032)
            half = 0.05 - step * 0.015
            hose(m, [(x - side * 0.01, 0, 0.345 - half), (x, 0, 0.345), (x - side * 0.01, 0, 0.345 + half)], [0.003, 0.0045, 0.003], GOLD, "cloth", 6)
    plate = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.08, -0.0735, 0.03 + v * 0.03)), (0.08, 0.03))
    plate.body(BRASS, 1, 1, thick=0.002, mat="metal")
    plate.number("440", (0.2, 0.16), 0.02, 0.0032, DARK)
    return m


def diving_helmet():
    """Occupied until recently."""
    m = Model("diving_helmet")
    copper, dark = "c47a45", "8a4e28"
    lathe(m, [(0.0, 0.0), (0.16, 0.0), (0.165, 0.012), (0.15, 0.03), (0.115, 0.045), (0.107, 0.075), (0.112, 0.08), (0.112, 0.094), (0.1, 0.098)], dark, "shell", 32, squeeze=0.86)
    m.ball((0, 0, 0.2), (0.27, 0.25, 0.25), copper, "shell", 26)
    for step in range(12):
        a = math.tau * step / 12
        m.ball((math.cos(a) * 0.14, math.sin(a) * 0.12, 0.03), (0.017, 0.017, 0.014), GOLD, "metal", 7)
    # The window with its bars, and two eyes that are still there.
    m.at(0, -0.112, 0.2, 0, 0, 4)
    m.tube((0, 0.03, 0), (0, -0.016, 0), 0.077, dark, "shell", 28, 0.07)
    m.tube((0, -0.01, 0), (0, -0.018, 0), 0.057, "16343d", "glass", 28)
    for side in (-1, 1):
        m.ball((side * 0.02, -0.018, 0.008), (0.022, 0.01, 0.027), FOAM, "cloth", 10)
        m.ball((side * 0.018, -0.0235, 0.007), (0.009, 0.006, 0.012), DARK, "cloth", 8)
        m.tube((side * 0.047, -0.034, -0.05), (side * 0.047, -0.034, 0.05), 0.0045, GOLD, "metal", 8)
    for z in (-0.034, 0.034):
        m.tube((-0.064, -0.034, z), (0.064, -0.034, z), 0.0045, GOLD, "metal", 8)
    for step in range(8):
        a = math.tau * step / 8 + 0.39
        m.ball((math.cos(a) * 0.066, -0.018, math.sin(a) * 0.066), (0.014, 0.012, 0.014), GOLD, "metal", 7)
    m.at()
    for side in (-1, 1):
        m.tube((side * 0.11, -0.02, 0.21), (side * 0.146, -0.026, 0.213), 0.042, dark, "shell", 18, 0.037)
        m.tube((side * 0.144, -0.026, 0.213), (side * 0.149, -0.027, 0.2135), 0.028, "16343d", "glass", 18)
    m.tube((0, 0.02, 0.32), (0, 0.02, 0.345), 0.03, dark, "shell", 16)
    hose(m, [(0, 0.02, 0.34), (0.02, 0.03, 0.385), (0.09, 0.05, 0.38), (0.15, 0.07, 0.3), (0.175, 0.08, 0.16), (0.18, 0.06, 0.02)], [0.013] * 6, "3a3f46", "rubber", 9)
    # Whoever lived in it has moved out over the side.
    hose(m, [(-0.09, -0.12, 0.01), (-0.13, -0.135, 0.02), (-0.165, -0.12, 0.012), (-0.2, -0.13, 0.03)], [0.014, 0.012, 0.009, 0.003], "c0506a", "cloth", 8)
    return m


def this_side_up():
    """A box marked THIS SIDE UP on all sides. We tried."""
    m = Model("this_side_up")
    card, tape = "b98b5a", "d9c08c"
    m.at(0, 0, 0.118, 28, 0, 0)
    side = 0.236
    m.box((0, 0, 0), (side, side, side), card, "cloth", 0.008)
    for turn, tilt, roll in ((0, 0, 0), (90, 0, 0), (-90, 0, 0), (0, 0, -90)):
        m.at(0, 0, 0.118, 28)
        base = m.place.copy()
        m.at(0, 0, 0, turn, tilt, roll)
        m.place = base @ m.place
        sheet = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.2, -side / 2 - 0.0008, (v - 0.5) * 0.2)), (0.2, 0.2))
        for at in (0.31, 0.69):
            sheet.stroke([(at, 0.3), (at, 0.72)], 0.017, "8f2a1e")
            sheet.patch([(at - 0.13, 0.66), (at + 0.13, 0.66), (at, 0.88)], "8f2a1e", lift=0.0024)
        sheet.stroke([(0.14, 0.18), (0.86, 0.18)], 0.014, "8f2a1e")
    m.at(0, 0, 0.118, 28)
    for x in (-1, 1):
        m.box((x * side / 2 * 1.002, 0, 0.0), (0.002, 0.034, side * 1.0), tape, "cloth", 0)
    # One corner has had enough.
    m.box((side * 0.42, -side * 0.42, side * 0.42), (0.05, 0.05, 0.05), "9c7245", "cloth", 0.016)
    m.at()
    return m


def invisible_menu():
    """A menu in invisible ink. Mr Smith recommends page two."""
    m = Model("invisible_menu")
    for side in (-1, 1):
        m.at(side * 0.004, 0.02, 0.0, side * 21)
        wide, high = 0.155, 0.3
        leaf = Sheet(m, lambda u, v, s=side: Vector((s * wide / 2 + (u - 0.5) * wide, 0, 0.004 + v * high)), (wide, high))
        leaf.body("22384f", 1, 1, thick=0.007, mat="strap")
        page = Sheet(m, lambda u, v, s=side: Vector((s * wide / 2 + (u - 0.5) * wide * 0.9, -0.006, 0.014 + v * high * 0.93)), (wide * 0.9, high * 0.93))
        page.body(PAPER, 1, 1, thick=0.001)
        page.stroke([(0.1, 0.05), (0.9, 0.05), (0.9, 0.95), (0.1, 0.95), (0.1, 0.05)], 0.0028, GOLD)
        if side > 0:
            # Page two, where the lamp has shown something.
            page.dot((0.5, 0.46), 0.052, "f3dfa0", 22, lift=0.0016)
            page.stroke([(0.28, 0.45), (0.42, 0.53), (0.6, 0.5), (0.74, 0.42), (0.6, 0.39), (0.42, 0.39), (0.28, 0.45), (0.18, 0.5), (0.18, 0.4), (0.28, 0.45)], 0.0042, "8b6a3a", soft=2, lift=0.0026)
            page.dot((0.63, 0.462), 0.0035, "8b6a3a", 7, lift=0.003)
    m.at()
    hose(m, [(0.0, 0.012, 0.29), (0.006, -0.01, 0.2), (0.0, -0.014, 0.05), (0.012, -0.05, 0.004)], [0.004] * 4, RED, "cloth", 6)
    # The lamp that makes it readable, and a pair of dark glasses.
    m.tube((-0.17, -0.105, 0.017), (-0.07, -0.125, 0.017), 0.0165, "31353d", "shell", 14)
    m.tube((-0.07, -0.125, 0.017), (-0.045, -0.13, 0.017), 0.0165, STEEL, "shell", 14, 0.023)
    m.tube((-0.046, -0.13, 0.017), (-0.043, -0.1305, 0.017), 0.02, "ffe6a0", "lamp", 14)
    for side in (-1, 1):
        m.at(0.115 + side * 0.03, -0.115, 0.022, 0, 0, -12)
        m.tube((0, -0.003, 0), (0, 0.003, 0), 0.026, DARK, "shell", 18)
    m.at()
    m.tube((0.105, -0.117, 0.03), (0.125, -0.117, 0.03), 0.004, DARK, "shell", 6)
    return m


def page_four():
    """I left it broken on purpose. How else would you look at it?"""
    m, sheet = notebook_page("page_four", "4", 0.12)
    # Two floors and a way down between them, with a piece missing and a ring around the hole.
    for v, start, end in ((0.68, 0.17, 0.62), (0.4, 0.42, 0.93)):
        for side in (0.0, 0.05):
            sheet.stroke([(start, v + side), (end, v + side)], 0.005, PENCIL)
        for step in range(int((end - start) / 0.09)):
            sheet.stroke([(start + 0.05 + step * 0.09, v + 0.004), (start + 0.05 + step * 0.09, v + 0.046)], 0.0032, PENCIL)
    turns = [(0.66 + math.cos(step * 0.9) * 0.1, 0.68 - step * 0.017) for step in range(8)]
    sheet.stroke(turns, 0.006, PENCIL, soft=3)
    sheet.stroke([(0.6, 0.5), (0.66, 0.46)], 0.006, PENCIL)
    sheet.ring((0.69, 0.525), 0.042, 0.006, "9c2f22", 22)
    for u in (0.24, 0.4):
        sheet.patch([(u, 0.69), (u + 0.08, 0.69), (u + 0.08, 0.725), (u, 0.725)], "8f6a44", lift=0.0026)
    # A bag that did not make it, and its opinion.
    sheet.patch([(0.76, 0.462), (0.85, 0.49), (0.835, 0.525), (0.745, 0.497)], "8f6a44", lift=0.0026)
    arrowed(sheet, [(0.3, 0.27), (0.45, 0.3), (0.6, 0.4), (0.645, 0.47)], 0.006, "9c2f22", 4)
    return m


SEA_FINDS = (bottle_message, sun_hat_horse, one_ring, late_guide, bucket_sand, page_three, ship_bottle, tuning_fork, diving_helmet, this_side_up, invisible_menu, page_four)
