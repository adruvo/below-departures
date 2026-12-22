"""The hall along the south edge of Meridian Intercontinental, where the world checks in: doors to the
street, taxis, ropes for the queues, palms with a bench around them, papers, coffee. Upstairs the
same things stand in the great hall.

The building itself is meridian.py. Backs are at +y, so at turn 0 everything looks to the camera.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from craft import cushion, lathe  # noqa: E402
from forms import hoop, rod, triangles, turned  # noqa: E402
from kit import DARK, STEEL, Model, export  # noqa: E402
from meridian import BRASS, CREAM, GOLD, LEAF, LEAF_DARK, LIGHT, MARBLE, NAVY, ULTRA, VELVET  # noqa: E402

INK, WALNUT, PANE = "14161d", "6b4128", "a9cde6"


def street_door():
    """A door that turns between two panes, low enough to look over it into the hall."""
    m = Model("street_door")
    m.tube((0, 0, 0), (0, 0, 0.06), 1.1, NAVY, "shell", 24)
    for turn in range(4):
        m.at(0, 0, 0, turn * 90 + 32)
        m.box((0.48, 0, 0.92), (0.9, 0.04, 1.7), PANE, "window", 0)
        m.box((0.93, 0, 0.92), (0.05, 0.07, 1.74), GOLD, "shell", 0)
    m.at()
    m.tube((0, 0, 0.06), (0, 0, 1.86), 0.05, GOLD, "shell", 8)
    for side in (-1, 1):
        m.box((side * 1.12, 0, 0.98), (0.16, 0.5, 1.96), CREAM, "shell", 0.02)
        m.box((side * 1.75, 0, 0.95), (1.1, 0.05, 1.7), PANE, "window", 0)
        m.box((side * 2.34, 0, 0.98), (0.12, 0.24, 1.96), CREAM, "shell", 0.02)
        m.box((side * 1.75, 0, 0.08), (1.1, 0.14, 0.16), NAVY, "shell", 0)
        m.box((side * 1.75, 0, 1.0), (1.1, 0.08, 0.04), GOLD, "shell", 0)
    m.tube((0, 0, 1.86), (0, 0, 1.98), 1.12, CREAM, "shell", 24)
    m.tube((0, 0, 1.98), (0, 0, 2.05), 1.0, GOLD, "shell", 24)
    m.box((0, 0, 1.96), (4.8, 0.3, 0.1), GOLD, "shell", 0.015)
    # On the roof a sun of rays, seen from above.
    for step in range(12):
        m.at(0, 0, 2.055, step * 30)
        m.face([(0.3, -0.07, 0), (0.88, 0, 0), (0.3, 0.07, 0)], NAVY, "shell")
    m.at()
    m.tube((0, 0, 2.05), (0, 0, 2.12), 0.2, LIGHT, "lamp", 12)
    return m


def taxi():
    """Ultramarine with a cream roof and a lamp that says yes."""
    m = Model("taxi")
    m.box((0, 0, 0.42), (2.5, 1.02, 0.36), ULTRA, "paint", 0.1, 2)
    m.box((-0.12, 0, 0.72), (1.36, 0.88, 0.34), INK, "shell", 0.1, 2)
    m.box((-0.14, 0, 0.93), (1.14, 0.84, 0.09), CREAM, "paint", 0.04, 2)
    for y in (-0.44, 0.44):
        for x in (-0.72, -0.12, 0.5):
            m.box((x, y, 0.74), (0.06, 0.03, 0.3), CREAM, "paint", 0)
    for x in (-0.78, 0.8):
        for y in (-0.48, 0.48):
            m.tube((x, y - 0.07, 0.22), (x, y + 0.07, 0.22), 0.22, DARK, "rubber", 14)
            m.tube((x, y - 0.075, 0.22), (x, y + 0.075, 0.22), 0.11, GOLD, "shell", 10)
    m.box((0, 0, 0.46), (2.52, 1.035, 0.07), GOLD, "shell", 0)
    for y in (-0.36, 0.36):
        m.tube((1.22, y, 0.47), (1.27, y, 0.47), 0.09, "fff0cf", "lamp", 9)
        m.box((-1.25, y, 0.48), (0.03, 0.18, 0.08), "ff5a3c", "lamp", 0)
    m.box((1.25, 0, 0.42), (0.03, 0.42, 0.14), GOLD, "shell", 0)
    m.box((-0.1, 0, 1.03), (0.16, 0.44, 0.12), LIGHT, "lamp", 0.02)
    m.box((-0.95, 0.0, 0.64), (0.5, 0.8, 0.1), ULTRA, "paint", 0.04, 2)
    m.box((-0.95, 0.0, 0.76), (0.44, 0.6, 0.16), "8a5a33", "cloth", 0.04)
    return m


def queue_ropes():
    """A row of posts and velvet from the street to the desk."""
    m = Model("queue_ropes")
    posts = [(0.0, -2.4 + step * 1.2) for step in range(5)]
    for x, y in posts:
        m.tube((x, y, 0), (x, y, 0.05), 0.17, GOLD, "shell", 10, 0.13)
        m.tube((x, y, 0.05), (x, y, 0.84), 0.034, GOLD, "shell", 6)
        m.ball((x, y, 0.9), (0.13, 0.13, 0.13), GOLD, "shell", 7)
    for (x0, y0), (x1, y1) in zip(posts, posts[1:]):
        for step in range(5):
            a, b = step / 5, (step + 1) / 5
            low, high = (0.78 - 0.26 * math.sin(math.pi * share) for share in (a, b))
            m.tube((x0, y0 + (y1 - y0) * a, low), (x1, y0 + (y1 - y0) * b, high), 0.045, VELVET, "cloth", 5)
    return m


def palm(m, x, y, z, high, seed):
    rng = random.Random(seed)
    points = [(x, y, z), (x + 0.05, y, z + high * 0.5), (x - 0.03, y, z + high)]
    for (start, end, thick) in ((points[0], points[1], 0.11), (points[1], points[2], 0.09)):
        m.tube(start, end, thick, "8a6a48", "wood", 7, thick * 0.8)
    top_x, top_y, top_z = points[2]
    for step in range(13):
        turn = math.radians(step * 137.5)
        c, s = math.cos(turn), math.sin(turn)
        rise, reach = 0.5 - step * 0.045, rng.uniform(1.1, 1.35)
        line_of = [(0.05, 0.0), (0.4 * reach, rise), (0.8 * reach, rise * 0.7 - 0.05), (1.15 * reach, rise * 0.1 - 0.35)]
        for (r0, z0), (r1, z1), w0, w1 in zip(line_of, line_of[1:], (0.05, 0.2, 0.17), (0.2, 0.17, 0.01)):
            for side in (-1, 1):
                corners = [(r0, 0, z0), (r1, 0, z1), (r1, side * w1, z1 - 0.09), (r0, side * w0, z0 - 0.09)]
                place = [(top_x + c * r - s * w, top_y + s * r + c * w, top_z + up) for r, w, up in corners]
                m.face(place if side > 0 else place[::-1], (LEAF, LEAF_DARK)[step % 2], "cloth")


def palm_bench():
    """A palm in a drum of marble with a velvet bench all around."""
    m = Model("palm_bench")
    m.tube((0, 0, 0), (0, 0, 0.12), 1.25, NAVY, "shell", 24)
    m.tube((0, 0, 0.12), (0, 0, 0.34), 1.16, GOLD, "shell", 24)
    turned(m, (0, 0, 0), [(1.22, 0.34), (1.26, 0.42), (1.2, 0.5), (0.74, 0.5)], "3a55a3", "cloth", 24)
    turned(m, (0, 0, 0), [(0.74, 0.42), (0.72, 1.0), (0.66, 1.06), (0.58, 1.06), (0.58, 0.96), (0.0, 0.96)], MARBLE, "shell", 24)
    hoop(m, (0, 0, 0.98), 0.735, 0.03, GOLD, "shell", "z", 24, 5)
    m.tube((0, 0, 0.96), (0, 0, 0.98), 0.57, "4a382a", "cloth", 16)
    for step in range(7):
        a = math.tau * step / 7
        m.ball((math.cos(a) * 0.42, math.sin(a) * 0.42, 1.04), (0.28, 0.28, 0.22), (LEAF, "d9607c", LEAF_DARK)[step % 3], "cloth", 6)
    palm(m, 0, 0, 0.96, 1.5, 4)
    return m


def newsstand():
    """Papers from every city that has an airport."""
    m = Model("newsstand")
    m.box((0, 0.1, 0.06), (2.8, 1.5, 0.12), NAVY, "shell", 0.02)
    m.box((0, 0.72, 1.2), (2.7, 0.12, 2.2), NAVY, "shell", 0.02)
    for x in (-1.32, 1.32):
        m.box((x, 0.2, 1.2), (0.1, 1.1, 2.2), NAVY, "shell", 0.02)
        m.box((x, -0.36, 1.2), (0.14, 0.1, 2.24), GOLD, "shell", 0.02)
    m.box((0, -0.3, 0.5), (2.5, 0.5, 0.78), WALNUT, "wood", 0.02)
    m.box((0, -0.3, 0.92), (2.6, 0.62, 0.06), MARBLE, "shell", 0.015)
    papers = (CREAM, "e9c9a0", "f3f1ea", "a9c6e2", "e7a89a", "bcd8b8")
    for step in range(7):
        x = -1.08 + step * 0.36
        m.box((x, -0.32, 0.99), (0.28, 0.4, 0.05 + 0.03 * (step % 3)), papers[step % 6], "paint", 0.008)
        m.box((x, -0.42, 1.03 + 0.015 * (step % 3)), (0.22, 0.06, 0.02), INK, "paint", 0)
        for row in range(3):
            m.at(x, 0.62, 1.2 + row * 0.38, 0, 0, -10)
            m.box((0, 0, 0), (0.27, 0.03, 0.32), (VELVET, ULTRA, CREAM, "14936a", GOLD)[(step * 2 + row) % 5], "paint", 0)
            m.box((0, -0.02, -0.04), (0.17, 0.01, 0.14), (CREAM, "f3c9a8", ULTRA)[(step + row) % 3], "paint", 0)
        m.at()
    # A vaulted roof in cream and gold.
    turned_roof = [(math.cos(math.radians(a)) * 0.86 - 0.05, 2.32 + math.sin(math.radians(a)) * 0.42) for a in range(0, 181, 20)]
    for (y0, z0), (y1, z1) in zip(turned_roof, turned_roof[1:]):
        m.face([(-1.45, y0 + 0.15, z0), (-1.45, y1 + 0.15, z1), (1.45, y1 + 0.15, z1), (1.45, y0 + 0.15, z0)][::-1], CREAM, "shell")
        for x in (-1.45, 0.0, 1.45):
            m.tube((x, y0 + 0.15, z0), (x, y1 + 0.15, z1), 0.045, GOLD, "shell", 5)
    m.box((0, -0.74, 2.34), (2.96, 0.08, 0.2), GOLD, "shell", 0.015)
    m.box((0, -0.3, 2.24), (2.2, 0.1, 0.05), LIGHT, "lamp", 0)
    return m


def coffee_bar():
    """A ring of marble with a machine like an altar. The queue for it is part of the journey."""
    m = Model("coffee_bar")
    m.tube((0, 0, 0), (0, 0, 0.1), 1.5, NAVY, "shell", 28)
    turned(m, (0, 0, 0), [(1.3, 0.1), (1.3, 0.92), (1.42, 0.94), (1.42, 1.02), (0.92, 1.02), (0.92, 0.1)], MARBLE, "shell", 28, start=-60, end=240)
    for step in range(13):
        a = math.radians(-54 + step * 24)
        m.at(math.cos(a) * 1.31, math.sin(a) * 1.31, 0.52, math.degrees(a))
        m.box((0, 0, 0), (0.02, 0.3, 0.66), ULTRA, "shell", 0)
    m.at()
    hoop(m, (0, 0, 0.98), 1.43, 0.028, GOLD, "shell", "z", 28, 5, -60, 240)
    m.tube((0, 0, 0.1), (0, 0, 1.1), 0.36, WALNUT, "wood", 16)
    m.tube((0, 0, 1.1), (0, 0, 1.15), 0.46, MARBLE, "shell", 16)
    lathe(m, [(0.26, 0.0), (0.28, 0.4), (0.3, 0.44), (0.2, 0.62), (0.05, 0.74), (0.05, 0.84), (0.0, 0.9)], GOLD, "shell", 14, (0, 0, 1.15))
    for turn in range(3):
        a = math.radians(turn * 120 + 30)
        rod(m, [(math.cos(a) * 0.26, math.sin(a) * 0.26, 1.4), (math.cos(a) * 0.42, math.sin(a) * 0.42, 1.38), (math.cos(a) * 0.42, math.sin(a) * 0.42, 1.24)], 0.025, STEEL, "metal", 5)
    for step in range(6):
        a = math.radians(-40 + step * 43)
        lathe(m, [(0.1, 0.0), (0.05, 0.01), (0.07, 0.1), (0.0, 0.03)], (CREAM, ULTRA)[step % 2], "shell", 8, (math.cos(a) * 1.16, math.sin(a) * 1.16, 1.02))
    for step in range(5):
        a = math.radians(-36 + step * 50)
        x, y = math.cos(a) * 1.85, math.sin(a) * 1.85
        m.tube((x, y, 0), (x, y, 0.04), 0.2, GOLD, "shell", 10)
        m.tube((x, y, 0.04), (x, y, 0.62), 0.035, GOLD, "shell", 6)
        cushion(m, (x, y, 0.68), (0.36, 0.36, 0.12), VELVET)
    return m


def bag_stack():
    """Somebody travels with everything."""
    m = Model("bag_stack")
    for (x, y, z), size, color in (((0, 0, 0.2), (1.0, 0.56, 0.4), "7a4a2b"), ((0.05, 0.02, 0.52), (0.8, 0.5, 0.24), "2f4a94"), ((-0.05, 0, 0.74), (0.56, 0.42, 0.2), CREAM), ((0.78, 0.05, 0.28), (0.34, 0.5, 0.56), "7d2a38")):
        m.box((x, y, z), size, color, "cloth", 0.045, 2)
        for side in (-0.28, 0.28):
            m.box((x + side * size[0], y, z), (0.05, size[1] + 0.014, size[2] + 0.014), GOLD, "strap", 0)
    lathe(m, [(0.24, 0.0), (0.24, 0.03), (0.15, 0.04), (0.14, 0.18), (0.0, 0.2)], "e2c88f", "cloth", 12, (-0.02, 0, 0.84))
    return m


def clock_post():
    """Four faces on a fluted column: whoever looks up knows how late it is."""
    m = Model("clock_post")
    m.tube((0, 0, 0), (0, 0, 0.14), 0.42, NAVY, "shell", 14)
    lathe(m, [(0.3, 0.14), (0.14, 0.34), (0.1, 0.5), (0.08, 2.1), (0.16, 2.24)], GOLD, "shell", 12)
    m.box((0, 0, 2.62), (0.74, 0.74, 0.74), NAVY, "shell", 0.06)
    for turn in range(4):
        m.at(0, 0, 2.62, turn * 90)
        m.tube((0.37, 0, 0), (0.395, 0, 0), 0.31, "fff3d6", "lamp", 18)
        hoop(m, (0.39, 0, 0), 0.32, 0.025, GOLD, "shell", "x", 18, 4)
        m.box((0.4, 0.05, 0.05), (0.012, 0.035, 0.24), INK, "paint", 0)
        m.box((0.4, -0.06, 0.0), (0.012, 0.18, 0.035), INK, "paint", 0)
    m.at()
    lathe(m, [(0.42, 0.0), (0.3, 0.12), (0.1, 0.2), (0.05, 0.42), (0.0, 0.44)], GOLD, "shell", 12, (0, 0, 2.99))
    return m


def street_lamp():
    m = Model("street_lamp")
    m.tube((0, 0, 0), (0, 0, 0.3), 0.16, NAVY, "shell", 10, 0.1)
    m.tube((0, 0, 0.3), (0, 0, 2.5), 0.045, NAVY, "shell", 7)
    for side in (-1, 1):
        rod(m, [(0, 0, 2.3), (side * 0.34, 0, 2.5)], 0.03, GOLD, "shell", 5)
        m.ball((side * 0.38, 0, 2.66), (0.34, 0.34, 0.34), LIGHT, "lamp", 10)
        m.tube((side * 0.38, 0, 2.46), (side * 0.38, 0, 2.52), 0.12, GOLD, "shell", 8)
    m.ball((0, 0, 2.55), (0.14, 0.14, 0.18), GOLD, "shell", 7)
    return m


def models():
    for build in (
        street_door, taxi, queue_ropes, palm_bench, newsstand, coffee_bar, bag_stack, clock_post, street_lamp,
    ):
        yield build()


if __name__ == "__main__":
    export("meridian_south", triangles(list(models())))
