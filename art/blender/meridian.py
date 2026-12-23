"""Meridian Intercontinental: the grandest airport in the world. White marble, inlaid brass, ultramarine
and gold, a flap board as large as a wall, and a city behind the water.

Walls are modules of four tiles, five high, with the room at +x, like those in airport.py. The hall
has four piers, and every kind of wall exists in the color of each: wall_clock_a to wall_clock_d.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from forms import around, calm, disc, hoop, pane, rod, triangles, turned  # noqa: E402
from kit import DARK, GRAPHITE, STEEL, Model, export, line  # noqa: E402

MARBLE, MARBLE_SHADE, CREAM = "efeadd", "d5cfc2", "f7f3e8"
ULTRA, NAVY = "2142b5", "141d42"
GOLD, BRASS, GOLD_DARK = "f0b93a", "c9973a", "9c6d1e"
GLASS, SKY = "1c3357", "8fc6ee"
LIGHT = "ffd994"
VELVET = "a3243b"
LEAF, LEAF_DARK = "3f8a4c", "2a6b3e"
WATER, POOL = "9fdcf2", "2b7fa3"
GLOW = "e09a2e"

PIERS = {"a": ("2447c4", "14297a"), "b": ("cf5f35", "85331a"), "c": ("14936a", "0b5a41"), "d": ("eda21f", "9a610b")}
"""Color of a pier, and the same in the shade."""
MARKS = {"a": "7ea6ff", "b": "ff9a68", "c": "62e0a4", "d": "ffd25e"}
"""Light of the marks on top of the walls."""


def local(m, base, x=0.0, y=0.0, z=0.0, turn=0.0, tilt=0.0, roll=0.0):
    """Like Model.at, inside of something that stands at `base`."""
    m.at(x, y, z, turn, tilt, roll)
    m.place = base @ m.place


def gilded(m, center, size, color=GOLD):
    m.box(center, size, color, "shell", 0)


def crest(m, sign, x, y, z, size, flat=False):
    """The mark of a pier in gold: a peak, a sun, a stair or a diamond. Its form tells the pier to
    who does not see its color. It stands on the frieze, or lies on top of the wall."""
    shapes = {
        "a": [(-0.5, -0.5), (0.5, -0.5), (0.0, 0.5)],
        "b": [(math.cos(math.tau * s / 12) * 0.5, math.sin(math.tau * s / 12) * 0.5) for s in range(12)],
        "c": [(-0.5, -0.5), (0.5, -0.5), (0.5, -0.17), (0.25, -0.17), (0.25, 0.17), (0.0, 0.17), (0.0, 0.5), (-0.5, 0.5)],
        "d": [(-0.5, 0.0), (0.0, -0.5), (0.5, 0.0), (0.0, 0.5)],
    }
    points = [(x - b * size, y + a * size, z) if flat else (x, y + a * size, z + b * size) for a, b in shapes[sign]]
    # On top of the wall it glows, so the pier has its mark at night too.
    m.face(points, MARKS[sign] if flat else GOLD, "lamp" if flat else "shell")


def frame(name, accent, sign=""):
    """The order of the great hall: a dark plinth, pale stone to the hip, fluted pilasters with
    gilded heads, a frieze in the color of the pier and a cornice in steps."""
    color, shade = accent
    m = Model(name)
    m.box((-0.1, 0, 2.5), (0.2, 4.0, 5.0), MARBLE, "cloth", 0)
    m.box((0.05, 0, 0.17), (0.14, 4.0, 0.34), NAVY, "shell", 0)
    m.box((0.02, 0, 0.78), (0.08, 3.4, 0.8), color, "shell", 0)
    for y in (-1.02, -0.34, 0.34, 1.02):
        gilded(m, (0.063, y, 0.78), (0.012, 0.03, 0.8))
    gilded(m, (0.06, 0, 0.36), (0.16, 4.0, 0.05))
    m.box((0.06, 0, 1.23), (0.16, 3.4, 0.1), CREAM, "shell", 0.02)
    for y in (-1.8, 1.8):
        m.box((0.1, y, 2.3), (0.2, 0.4, 3.9), CREAM, "cloth", 0)
        for step in range(3):
            m.box((0.22, y - 0.12 + step * 0.12, 2.35), (0.06, 0.065, 3.3), CREAM, "cloth", 0)
        gilded(m, (0.15, y, 0.56), (0.24, 0.46, 0.12))
        # The head opens in three steps like a flower.
        for step in range(3):
            gilded(m, (0.13 + step * 0.03, y, 4.02 + step * 0.13), (0.26 + step * 0.07, 0.34 + step * 0.07, 0.1))
        m.box((0.31, y, 4.02), (0.02, 0.12, 0.2), LIGHT, "lamp", 0)
    m.box((0.06, 0, 4.36), (0.12, 3.2, 0.36), color, "shell", 0)
    if sign:
        for step in range(8):
            crest(m, sign, 0.126, -1.4 + step * 0.4, 4.36, 0.28)
        m.box((0.13, 0, 4.57), (0.04, 3.2, 0.05), color, "lamp", 0)
    for step, (deep, z, high, paint, mat) in enumerate(((0.24, 4.62, 0.12, CREAM, "cloth"), (0.34, 4.73, 0.1, GOLD, "shell"), (0.46, 4.84, 0.14, CREAM, "cloth"), (0.5, 4.95, 0.1, color, "shell"))):
        m.box((deep / 2, 0, z), (deep, 4.0, high), paint, mat, 0.015 if step == 3 else 0)
    if sign:
        for step in range(4):
            crest(m, sign, 0.25, -1.5 + step, 5.004, 0.34, True)
    return m


def field(m, color, bottom=1.34, top=4.08, wide=3.12):
    """A panel of stone with a thin gilded border."""
    middle, high = (bottom + top) / 2, top - bottom
    m.box((0.02, 0, middle), (0.06, wide, high), color, "shell", 0)
    for y in (-wide / 2, wide / 2):
        gilded(m, (0.05, y, middle), (0.05, 0.04, high))
    for z in (bottom, top):
        gilded(m, (0.05, 0, z), (0.05, wide, 0.04))


def rays(m, y, z, inner, reach, color, count, start, end, x=0.056, wide=0.6):
    """Flat wedges that spread from a point, the sign of the house."""
    span = (end - start) / count
    for step in range(count):
        middle = math.radians(start + (step + 0.5) * span)
        half = math.radians(span * wide / 2)
        points = []
        for angle, radius in ((middle - half, inner), (middle - half, reach), (middle + half, reach), (middle + half, inner)):
            a, b = math.cos(angle) * radius, math.sin(angle) * radius
            points.append((x, y + a, z + b))
        m.face(points, color, "shell")


def bar(m, x, start, end, wide, thick, color, mat):
    """A straight stroke on a wall between two (y, z) places."""
    (y0, z0), (y1, z1) = start, end
    m.at(x, (y0 + y1) / 2, (z0 + z1) / 2, 0, 0, math.degrees(math.atan2(z1 - z0, y1 - y0)))
    m.box((0, 0, 0), (thick, math.hypot(y1 - y0, z1 - z0), wide), color, mat, 0)
    m.at()


def letter(m, which, x, y, z, high, color=CREAM, mat="lamp"):
    """The letter of the pier, drawn with bars and bows."""
    half, w, t = high / 2, high * 0.34, high * 0.17
    if which == "a":
        bar(m, x, (y - w, z - half), (y, z + half), t, 0.06, color, mat)
        bar(m, x, (y + w, z - half), (y, z + half), t, 0.06, color, mat)
        bar(m, x, (y - w * 0.6, z - half * 0.3), (y + w * 0.6, z - half * 0.3), t * 0.8, 0.06, color, mat)
        return
    if which == "c":
        for step in range(9):
            a, b = (math.radians(50 + 260 * (step + i) / 9) for i in (0, 1.1))
            bar(m, x, (y + math.cos(a) * half * 0.86, z + math.sin(a) * half * 0.92), (y + math.cos(b) * half * 0.86, z + math.sin(b) * half * 0.92), t, 0.06, color, mat)
        return
    bar(m, x, (y - w * 0.8, z - half), (y - w * 0.8, z + half), t, 0.06, color, mat)
    bows = ((0.0, 1.0, half * 0.92),) if which == "d" else ((half * 0.46, 0.8, half * 0.46), (-half * 0.46, 1.0, half * 0.46))
    for lift, reach, radius in bows:
        for step in range(7):
            a, b = (math.radians(-90 + 180 * (step + i) / 7) for i in (-0.05, 1.05))
            bar(m, x, (y - w * 0.8 + math.cos(a) * w * 1.7 * reach, z + lift + math.sin(a) * radius), (y - w * 0.8 + math.cos(b) * w * 1.7 * reach, z + lift + math.sin(b) * radius), t, 0.06, color, mat)


def dial(m, y, z, radius, hour, minute, color=LIGHT, marks=12):
    disc(m, (0.04, y, z), radius * 1.16, 0.08, GOLD, "shell", 24)
    disc(m, (0.12, y, z), radius, 0.02, color, "lamp", 24)
    for angle, a, b in around((y, z), radius * 0.82, marks):
        m.at(0.145, a, b, 0, 0, angle - 90)
        m.box((0, 0, 0), (0.012, radius * 0.07, radius * 0.2), NAVY, "paint", 0)
    for turn, long, wide in ((hour * 30 + minute / 2, 0.5, 0.11), (minute * 6, 0.78, 0.07)):
        m.at(0.16, y, z, 0, 0, -turn)
        m.box((0, 0, radius * long / 2), (0.016, radius * wide, radius * long), NAVY, "paint", 0)
    m.at()
    disc(m, (0.15, y, z), radius * 0.09, 0.04, GOLD, "shell", 8)


def winged(m, base, size=1.0, color=GOLD, mat="shell", feathers=7):
    """A figure that flies: arms are wings, the robe streams behind. Stands on its toes at `base`,
    looks to +x, two and a half high at size 1."""
    from mathutils import Matrix

    base = base @ Matrix.Scale(size, 4)
    local(m, base, 0, 0, 0, 0, 8)
    turned(m, (0, 0, 0), [(0.05, 0.0), (0.13, 0.25), (0.2, 0.75), (0.15, 1.15), (0.24, 1.55), (0.1, 1.78), (0.06, 1.88)], color, mat, 9)
    m.ball((0.03, 0, 2.02), (0.24, 0.21, 0.29), color, mat, 8)
    m.box((-0.06, 0, 2.06), (0.2, 0.26, 0.12), color, mat, 0)
    for side in (-1, 1):
        for step in range(feathers):
            share = step / (feathers - 1)
            local(m, base, -0.12 - 0.05 * share, side * 0.16, 1.62 - share * 0.3, 0, 0, side * -(28 + share * 78))
            long = 1.55 - share * 0.75
            m.box((-0.02 * step, 0, long / 2), (0.05, 0.19, long), color, mat, 0)
        local(m, base, 0.05, side * 0.2, 1.55, 0, 0, side * -52)
        m.tube((0, 0, 0), (0, 0, 0.75), 0.06, color, mat, 5, 0.04)
    for step in range(3):
        local(m, base, -0.16 - step * 0.12, (step - 1) * 0.12, 0.5, 0, -28 - step * 9)
        m.box((0, 0, 0), (0.05, 0.2, 1.0), color, mat, 0)
    m.at()


def wall(kind, pier):
    from mathutils import Matrix

    accent = PIERS[pier]
    color, shade = accent
    rng = random.Random(kind + pier)
    m = frame(f"wall_{kind}_{pier}", accent, pier)
    if kind == "letter":
        # Sun rays in the color of the pier, its letter in the middle of the light.
        field(m, shade)
        rays(m, 0, 1.36, 0.5, 1.54, color, 9, 0, 180, 0.054, 0.9)
        rays(m, 0, 1.36, 0.5, 2.6, GOLD, 8, 20, 160, 0.058, 0.2)
        disc(m, (0.05, 0, 2.86), 1.04, 0.05, GOLD, "shell", 28)
    elif kind == "clock":
        # What time it is where the bags go.
        field(m, CREAM)
        for y in (-1.06, 1.06):
            m.box((0.05, y, 2.72), (0.03, 0.8, 2.5), color, "shell", 0)
        dial(m, 0, 2.86, 0.82, rng.randrange(12), rng.randrange(60))
        for y in (-1.06, 1.06):
            dial(m, y, 3.42, 0.32, rng.randrange(12), rng.randrange(60), LIGHT, 4)
            dial(m, y, 2.42, 0.32, rng.randrange(12), rng.randrange(60), LIGHT, 4)
        m.box((0.08, 0, 1.66), (0.08, 1.5, 0.3), NAVY, "shell", 0)
        for step in range(6):
            m.box((0.125, -0.55 + step * 0.22, 1.66), (0.01, 0.14, 0.14), GOLD, "lamp", 0)
    elif kind == "flap":
        # The board of all departures. Every flap is a flap.
        m.box((0.12, 0, 2.72), (0.22, 3.3, 2.62), GOLD, "shell", 0.05)
        m.box((0.2, 0, 2.72), (0.12, 3.12, 2.44), "14161d", "paint", 0)
        m.box((0.268, 0, 3.76), (0.012, 2.9, 0.26), color, "lamp", 0)
        for row in range(6):
            z = 3.4 - row * 0.29
            widths = (4, 9, 3, 2)
            y = 1.46
            for block, count in enumerate(widths):
                for step in range(count):
                    if block == 1 and step > 4 + rng.randrange(5):
                        y -= 0.145
                        continue
                    ink = (GOLD, "f3efe2", "f3efe2", ("57ffb0", GOLD, "ff6a4a")[rng.randrange(3)])[block]
                    pane(m, (0.264, y, z), (0.125, 0.22), "2a2d38", "paint")
                    pane(m, (0.268, y, z), (rng.uniform(0.05, 0.08), 0.13), ink, "lamp")
                    y -= 0.145
                y -= 0.1
            m.box((0.27, 0, z), (0.008, 3.04, 0.012), "14161d", "paint", 0)
    elif kind == "figure":
        # A niche lined with the color of the pier, and in it somebody takes off.
        shape = [(-1.1, 1.36), (1.1, 1.36), (1.1, 2.9)] + [(math.cos(math.pi * s / 12) * 1.1, 2.9 + math.sin(math.pi * s / 12) * 1.1) for s in range(1, 12)] + [(-1.1, 2.9)]
        m.sweep([(y * 1.1, 1.36 + (z - 1.36) * 1.03) for y, z in shape], line((0.0, 0, 0), (0.07, 0, 0)), GOLD, "shell")
        m.sweep(shape, line((0.0, 0, 0), (0.085, 0, 0)), color, "shell")
        rays(m, 0, 2.5, 0.3, 1.42, shade, 9, 0, 180, 0.09, 0.5)
        m.box((0.2, 0, 1.46), (0.4, 1.1, 0.2), CREAM, "shell", 0.03)
        m.box((0.2, 0, 1.6), (0.3, 0.7, 0.1), GOLD, "shell", 0)
        winged(m, Matrix.Translation((0.24, 0, 1.62)), 1.0, GOLD)
        for y in (-1.34, 1.34):
            m.tube((0.12, y, 1.9), (0.12, y, 3.3), 0.06, LIGHT, "lamp", 7)
            for z in (1.86, 3.34):
                m.tube((0.12, y, z - 0.06), (0.12, y, z + 0.06), 0.1, GOLD, "shell", 7)
    elif kind == "window":
        # A vault of glass over the full width, light behind it.
        m.box((0.02, 0, 2.7), (0.06, 3.1, 2.72), CREAM, "cloth", 0)
        for step in range(5):
            y = -1.16 + step * 0.58
            high = (1.7, 2.2, 2.42, 2.2, 1.7)[step]
            m.box((0.05, y, 1.4 + high / 2), (0.05, 0.5, high), GOLD, "shell", 0)
            panes = 4
            for part in range(panes):
                tone = ("bfe3ff", "9cc8f5", color, "ffe7b0")[(part * 3 + step) % 4]
                pane(m, (0.08, y, 1.4 + high * (part + 0.5) / panes), (0.42, high / panes - 0.05), tone, "lamp")
            m.at(0.05, y, 1.4 + high, 0, 0, 45)
            m.box((0, 0, 0), (0.05, 0.35, 0.35), GOLD, "shell", 0)
            m.at()
        m.box((0.14, 0, 1.4), (0.26, 3.0, 0.1), CREAM, "shell", 0.02)
    elif kind == "lift":
        # Lifts to the lounges: brass doors, a fan above, an arrow that says where it is.
        for side in (-0.82, 0.82):
            m.box((0.06, side, 1.5), (0.14, 1.36, 2.6), NAVY, "shell", 0)
            for leaf in (-0.28, 0.28):
                m.box((0.12, side + leaf, 1.4), (0.08, 0.53, 2.32), GOLD, "metal", 0.01)
                for step in range(3):
                    m.at(0.165, side + leaf, 0.75 + step * 0.62, 0, 0, 45)
                    m.box((0, 0, 0), (0.012, 0.26, 0.26), color, "shell", 0)
                    m.at()
            rays(m, side, 2.94, 0.18, 0.66, GOLD, 7, 0, 180, 0.09, 0.66)
            disc(m, (0.05, side, 2.94), 0.16, 0.06, LIGHT, "lamp", 12)
            bar(m, 0.13, (side, 2.94), (side + math.cos(side * 3 + 1) * 0.5, 2.94 + abs(math.sin(side * 3 + 1)) * 0.5), 0.05, 0.03, "ff5a3a", "lamp")
        m.box((0.06, 0, 3.86), (0.08, 3.0, 0.2), NAVY, "shell", 0)
        for step in range(9):
            m.box((0.11, -1.2 + step * 0.3, 3.86), (0.02, 0.12, 0.08), LIGHT, "lamp", 0)
    elif kind == "fountain":
        # Water runs over a wall of mosaic into a shell.
        field(m, shade)
        for row in range(6):
            for step in range(8):
                if (row + step) % 2:
                    pane(m, (0.056, -1.32 + step * 0.377, 1.56 + row * 0.44), (0.34, 0.4), color, "shell")
        for step in range(5):
            y = -0.72 + step * 0.36
            m.box((0.1, y, 2.42), (0.03, 0.15, 2.0 - abs(step - 2) * 0.24), "b9cdd4", "lamp", 0)
        m.ball((0.12, 0, 3.62), (0.34, 1.2, 0.5), GOLD, "shell", 9)
        rays(m, 0, 3.62, 0.3, 0.86, GOLD, 9, 0, 180, 0.075, 0.5)
        for z, wide, deep in ((1.26, 2.6, 0.8), (0.6, 3.0, 1.0)):
            for low, high, share, paint in ((z - 0.34, z - 0.06, 0.72, CREAM), (z - 0.06, z + 0.06, 1.0, GOLD)):
                shape = [(math.sin(math.pi * s / 10) * deep * share, -math.cos(math.pi * s / 10) * wide / 2 * share) for s in range(11)]
                m.slab(shape, low, high, paint, "shell")
            m.slab([(math.sin(math.pi * s / 10) * deep * 0.9, -math.cos(math.pi * s / 10) * wide / 2 * 0.9) for s in range(11)], z + 0.06, z + 0.075, "5d7a86", "shell")
    elif kind == "globe":
        # The world with its first meridian in light.
        field(m, NAVY)
        for angle, a, b in around((0, 2.72), 1.24, 20, 5, 365):
            disc(m, (0.05, a * 1.08, b), 0.035, 0.02, LIGHT, "lamp", 5)
        m.ball((0.1, 0, 2.72), (0.9, 2.0, 2.0), color, "shell", 20)
        for squash in (0.36, 0.74):
            points = [(math.cos(math.tau * s / 18) * squash * 1.0, math.sin(math.tau * s / 18) * 1.0) for s in range(19)]
            for (a, b), (c, d) in zip(points, points[1:]):
                x0, x1 = (0.1 + 0.45 * math.sqrt(max(0.0, 1 - p * p - q * q)) for p, q in ((a, b), (c, d)))
                m.tube((x0, a, 2.72 + b), (x1, c, 2.72 + d), 0.018, GOLD, "shell", 3)
        for step in range(12):
            a, b = (math.pi * (s / 12 - 0.5) for s in (step, step + 1))
            m.tube((0.1 + math.cos(a) * 0.46, 0, 2.72 + math.sin(a) * 1.01), (0.1 + math.cos(b) * 0.46, 0, 2.72 + math.sin(b) * 1.01), 0.04, LIGHT, "lamp", 4)
        for y, z, wide, high in ((-0.5, 3.1, 0.5, 0.4), (-0.4, 2.35, 0.34, 0.5), (0.42, 3.15, 0.66, 0.36), (0.36, 2.5, 0.4, 0.5), (0.7, 2.3, 0.24, 0.2)):
            depth = 0.1 + 0.45 * math.sqrt(max(0.0, 1 - y * y - (z - 2.72) ** 2))
            m.ball((depth - 0.05, y, z), (0.16, wide, high), GOLD, "shell", 7)
        hoop(m, (0.12, 0, 2.72), 1.12, 0.05, GOLD, "shell", "x", 24, 4)
    calm(m, 0.2, 2.9, 4.0)
    if kind == "letter":
        # The sign of the pier keeps its color.
        disc(m, (0.1, 0, 2.86), 0.94, 0.04, color, "shell", 28)
        letter(m, pier, 0.17, 0, 2.86, 1.18)
    return m


def wall_plain():
    """Quiet marble for the places behind the gates."""
    m = frame("wall_plain", (MARBLE_SHADE, "b9b2a4"))
    field(m, CREAM)
    rays(m, 0, 1.38, 0.3, 1.5, MARBLE_SHADE, 9, 0, 180, 0.054, 0.5)
    rays(m, 0, 1.38, 1.6, 2.6, GOLD, 5, 40, 140, 0.056, 0.12)
    disc(m, (0.05, 0, 1.38), 0.26, 0.04, GOLD, "shell", 16)
    return calm(m, 0.2, 2.9, 4.0)


def pillar():
    """A fluted column with a gilded head and a ring of light under it."""
    m = Model("pillar")
    m.box((0, 0, 0.09), (0.96, 0.96, 0.18), NAVY, "shell", 0.02)
    turned(m, (0, 0, 0), [(0.44, 0.18), (0.44, 0.3), (0.36, 0.36)], GOLD, "shell", 16)
    turned(m, (0, 0, 0), [(0.33, 0.36), (0.29, 2.5)], CREAM, "cloth", 48, 12, 0.16)
    m.tube((0, 0, 2.44), (0, 0, 2.52), 0.36, LIGHT, "lamp", 16)
    turned(m, (0, 0, 0), [(0.3, 2.52), (0.36, 2.66), (0.36, 2.68), (0.44, 2.84), (0.44, 2.86), (0.54, 3.02)], GOLD, "shell", 16, 8, 0.12)
    m.box((0, 0, 3.08), (1.0, 1.0, 0.12), CREAM, "shell", 0.02)
    m.box((0, 0, 3.145), (0.86, 0.86, 0.01), ULTRA, "shell", 0)
    for turn in range(4):
        m.at(0, 0, 3.155, turn * 90)
        m.face([(0.0, -0.09, 0), (0.42, 0, 0), (0.0, 0.09, 0)], GOLD, "shell")
        m.at(0, 0, 3.153, turn * 90 + 45)
        m.face([(0.0, -0.06, 0), (0.3, 0, 0), (0.0, 0.06, 0)], CREAM, "shell")
    m.at()
    return m


def lamp():
    """Three rings of frosted glass in gold, each smaller than the one above."""
    m = Model("lamp")
    m.tube((0, 0, 0.3), (0, 0, 1.6), 0.018, BRASS, "metal", 6)
    turned(m, (0, 0, 0), [(0.0, 0.44), (0.09, 0.4), (0.12, 0.26), (0.34, 0.2), (0.36, 0.15), (0.6, 0.1)], GOLD, "shell", 20)
    for radius, low, high in ((0.58, 0.0, 0.1), (0.42, -0.12, 0.0), (0.24, -0.24, -0.12)):
        m.tube((0, 0, low), (0, 0, high), radius, LIGHT, "lamp", 20, radius * 1.02)
        hoop(m, (0, 0, low), radius, 0.02, GOLD, "shell", "z", 20, 4)
    m.ball((0, 0, -0.28), (0.09, 0.09, 0.12), GOLD, "shell", 6)
    return m


# What stands around


def luggage_trolley():
    """The birdcage of a grand hotel."""
    m = Model("luggage_trolley")
    m.box((0, 0, 0.2), (1.1, 0.62, 0.07), VELVET, "cloth", 0.02)
    m.box((0, 0, 0.16), (1.16, 0.68, 0.05), GOLD, "shell", 0.015)
    for x in (-0.42, 0.42):
        for y in (-0.24, 0.24):
            m.tube((x, y - 0.03, 0.07), (x, y + 0.03, 0.07), 0.07, DARK, "rubber", 8)
    for x in (-0.54, 0.54):
        for y in (-0.3, 0.3):
            m.tube((x, y, 0.2), (x, y, 1.0), 0.022, GOLD, "shell", 5)
            for step in range(4):
                a, b = (math.radians(90 * i / 4) for i in (step, step + 1))
                m.tube((x * math.cos(a), y * math.cos(a), 1.0 + math.sin(a) * 0.42), (x * math.cos(b), y * math.cos(b), 1.0 + math.sin(b) * 0.42), 0.022, GOLD, "shell", 5)
    m.ball((0, 0, 1.46), (0.13, 0.13, 0.15), GOLD, "shell", 7)
    m.tube((-0.54, 0, 1.02), (0.54, 0, 1.02), 0.018, GOLD, "shell", 5)
    for center, size, color in (((-0.24, 0, 0.36), (0.5, 0.42, 0.24), "7a4a2b"), ((0.28, 0.02, 0.4), (0.4, 0.46, 0.32), ULTRA), ((-0.2, 0.02, 0.57), (0.42, 0.36, 0.17), CREAM), ((0.26, 0, 0.62), (0.3, 0.32, 0.12), "14936a")):
        m.box(center, size, color, "cloth", 0.04)
        m.box(center, (size[0] + 0.012, 0.04, size[2] + 0.012), GOLD_DARK, "strap", 0)
    return m


def globe():
    m = Model("globe")
    m.tube((0, 0, 0), (0, 0, 0.1), 0.42, NAVY, "shell", 14, 0.36)
    turned(m, (0, 0, 0), [(0.2, 0.1), (0.07, 0.2), (0.09, 0.34), (0.05, 0.44)], GOLD, "shell", 10)
    m.ball((0, 0, 0.9), (0.84, 0.84, 0.84), ULTRA, "shell", 14)
    for x, y, z, size in ((0.3, 0.14, 1.12, 0.36), (0.36, -0.14, 0.78, 0.34), (-0.1, 0.38, 0.94, 0.4), (-0.36, -0.08, 1.04, 0.34), (0.0, -0.38, 1.0, 0.36), (-0.1, 0.05, 1.29, 0.3)):
        m.ball((x, y, z), (size, size, size * 0.7), GOLD, "shell", 7)
    m.at(0, 0, 0.9, 30, 0, 23)
    hoop(m, (0, 0, 0), 0.49, 0.026, GOLD, "shell", "x", 20, 5)
    m.at()
    hoop(m, (0, 0, 0.9), 0.55, 0.03, GOLD, "shell", "z", 20, 5, squash=0.7)
    return m


def ropes():
    """Brass posts and velvet: here begins the first class."""
    m = Model("ropes")
    posts = ((-0.75, -0.3), (0.0, 0.3), (0.75, -0.3))
    for x, y in posts:
        m.tube((x, y, 0), (x, y, 0.05), 0.17, GOLD, "shell", 12, 0.13)
        m.tube((x, y, 0.05), (x, y, 0.82), 0.032, GOLD, "shell", 7)
        m.ball((x, y, 0.88), (0.13, 0.13, 0.13), GOLD, "shell", 8)
    for (x0, y0), (x1, y1) in zip(posts, posts[1:]):
        for step in range(6):
            a, b = step / 6, (step + 1) / 6
            sag = [0.76 - 0.24 * math.sin(math.pi * share) for share in (a, b)]
            m.tube((x0 + (x1 - x0) * a, y0 + (y1 - y0) * a, sag[0]), (x0 + (x1 - x0) * b, y0 + (y1 - y0) * b, sag[1]), 0.04, VELVET, "cloth", 6)
    return m


def piano():
    """It was too heavy to be carried up again."""
    m = Model("piano")
    outline = [(-0.62, -0.62), (0.3, -0.62), (0.72, -0.42), (0.78, -0.1), (0.42, 0.1), (0.3, 0.42), (0.02, 0.62), (-0.62, 0.62)]
    m.slab([(y, -x) for x, y in outline], 0.42, 0.68, "14161d", "shell")
    m.slab([(y * 0.92, -x * 0.92) for x, y in outline], 0.68, 0.69, GOLD, "shell")
    m.at(-0.02, -0.56, 0.68, 0, 0, 38)
    m.slab([(y, -x + 0.56 - 0.0) for x, y in outline], 0.0, 0.035, "14161d", "shell")
    m.at()
    m.tube((0.45, 0.24, 0.68), (0.45, 0.3, 1.35), 0.014, GOLD, "shell", 4)
    m.box((0, 0.7, 0.5), (1.2, 0.2, 0.08), "14161d", "shell", 0)
    m.box((0, 0.71, 0.55), (1.1, 0.16, 0.02), CREAM, "shell", 0)
    for step in range(12):
        m.box((-0.48 + step * 0.088, 0.67, 0.565), (0.035, 0.09, 0.02), DARK, "paint", 0)
    for x, y in ((-0.5, 0.5), (0.5, 0.5), (0, -0.5)):
        m.tube((x, y, 0), (x, y, 0.42), 0.035, "14161d", "shell", 7, 0.06)
        m.ball((x, y, 0.04), (0.09, 0.09, 0.08), GOLD, "shell", 6)
    m.box((0, 1.05, 0.38), (0.6, 0.3, 0.08), VELVET, "cloth", 0.02)
    for x in (-0.24, 0.24):
        m.box((x, 1.05, 0.17), (0.05, 0.24, 0.34), "14161d", "shell", 0)
    return m


def planter():
    """A palm in ultramarine and gold."""
    m = Model("planter")
    turned(m, (0, 0, 0), [(0.2, 0.0), (0.24, 0.08), (0.34, 0.5), (0.38, 0.56), (0.3, 0.56), (0.0, 0.5)], ULTRA, "shell", 14)
    for z, radius in ((0.07, 0.25), (0.52, 0.375)):
        m.tube((0, 0, z), (0, 0, z + 0.05), radius, GOLD, "shell", 14)
    for step in range(10):
        turn = step * 137.5
        x, y = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        rise = 0.75 - step * 0.045
        points = [(0.05, 0.5), (0.22, 0.5 + rise), (0.5 + step * 0.012, 0.62 + rise), (0.8, 0.36 + rise * 0.8)]
        for (r0, z0), (r1, z1), wide in zip(points, points[1:], (0.05, 0.17, 0.12)):
            color = LEAF if step % 2 else LEAF_DARK
            side = (-y * wide, x * wide)
            for flip in (1, -1):
                corners = [(x * r0 - side[0] * 0.8, y * r0 - side[1] * 0.8, z0), (x * r1 - side[0], y * r1 - side[1], z1), (x * r1 + side[0], y * r1 + side[1], z1), (x * r0 + side[0] * 0.8, y * r0 + side[1] * 0.8, z0)]
                m.face([(a, b, c + flip * 0.006) for a, b, c in corners][::flip], color, "cloth")
    return m


def velvet_bench():
    m = Model("velvet_bench")
    m.box((0.02, 0, 0.27), (0.46, 1.76, 0.16), ULTRA, "cloth", 0.06, 2)
    for step in range(5):
        m.box((-0.2, -0.7 + step * 0.35, 0.56), (0.13, 0.33, 0.48 + 0.12 * (step in (1, 3)) + 0.2 * (step == 2)), ULTRA, "cloth", 0.05)
    m.box((0, 0, 0.16), (0.5, 1.8, 0.06), GOLD, "shell", 0.01)
    for y in (-0.92, 0.92):
        m.tube((-0.2, y, 0.42), (0.26, y, 0.42), 0.09, GOLD, "shell", 10)
        m.box((0.02, y, 0.2), (0.4, 0.06, 0.4), GOLD, "shell", 0.01)
    return m


def crated_statue():
    """One more figure for the hall, still half in its crate."""
    from mathutils import Matrix

    m = Model("crated_statue")
    m.box((0, 0, 0.06), (0.96, 1.2, 0.12), "b98a55", "wood", 0)
    for x in (-0.44, 0.44):
        for y in (-0.56, 0.56):
            m.box((x, y, 0.75), (0.08, 0.08, 1.4), "a87a48", "wood", 0)
    for z in (0.4, 0.95, 1.4):
        m.box((-0.46, 0, z), (0.04, 1.2, 0.14), "c99a62", "wood", 0)
        for y in (-0.58, 0.58):
            m.box((0, y, z), (0.96, 0.04, 0.14), "c99a62", "wood", 0)
    for step in range(5):
        m.ball((-0.24 + step * 0.13, 0.3 * math.sin(step * 2.0), 0.16), (0.34, 0.36, 0.2), "e8d59a", "cloth", 6)
    winged(m, Matrix.Translation((0, 0, 0.16)), 0.72, GOLD, "shell", 5)
    return m


def marble_slabs():
    m = Model("marble_slabs")
    m.box((0, 0, 0.06), (0.9, 1.3, 0.08), "a87a48", "wood", 0)
    for y in (-0.5, 0.5):
        for side in (-1, 1):
            m.at(side * 0.17, y, 0.5, 0, side * -16)
            m.box((0, 0, 0), (0.07, 0.08, 0.96), "a87a48", "wood", 0)
            m.at()
    for side in (-1, 1):
        for step in range(3):
            m.at(side * (0.25 + step * 0.055), 0.03 * step, 0.5, 0, side * -16)
            m.box((0, 0, 0), (0.045, 1.2 - step * 0.05, 0.84), (CREAM, "cfd6e2", MARBLE_SHADE)[step], "shell", 0.006)
            m.at()
    m.box((0, 0, 0.98), (0.12, 1.3, 0.06), "a87a48", "wood", 0)
    return m


def carpet_rolls():
    m = Model("carpet_rolls")
    for x, z, color in ((-0.23, 0.2, VELVET), (0.2, 0.2, ULTRA), (-0.01, 0.54, "14936a")):
        m.tube((x, -0.8, z), (x, 0.8, z), 0.2, color, "cloth", 12)
        for y in (-0.8, 0.8):
            m.tube((x, y - 0.006, z), (x, y + 0.006, z), 0.15, "e0c28a", "cloth", 12)
            m.tube((x, y - 0.012, z), (x, y + 0.012, z), 0.08, color, "cloth", 8)
        for y in (-0.45, 0.45):
            m.tube((x, y - 0.03, z), (x, y + 0.03, z), 0.206, GOLD, "strap", 12)
    return m


def column_drums():
    """Pieces of a column that nobody has put up yet."""
    m = Model("column_drums")
    m.at(0.3, -0.1, 0.0)
    turned(m, (0, 0, 0), [(0.0, 0.0), (0.36, 0.0), (0.36, 0.5), (0.0, 0.5)], CREAM, "cloth", 36, 12, 0.14)
    m.at(-0.42, 0.62, 0.34, 25, 0, 90)
    turned(m, (0, 0, 0), [(0.0, 0.0), (0.34, 0.0), (0.34, 1.05), (0.0, 1.05)], CREAM, "cloth", 36, 12, 0.14)
    m.at(0.3, -0.1, 0.5, 20)
    turned(m, (0, 0, 0), [(0.0, 0.0), (0.26, 0.0), (0.28, 0.14), (0.4, 0.2), (0.44, 0.34), (0.0, 0.34)], GOLD, "shell", 14)
    m.at()
    return m


def chandelier():
    """The next lamp for the hall, on its stand until somebody finds a ladder."""
    m = Model("chandelier")
    m.box((0, 0, 0.05), (0.9, 0.9, 0.1), "a87a48", "wood", 0)
    m.tube((0, 0, 0.1), (0, 0, 1.36), 0.03, BRASS, "metal", 6)
    for radius, z in ((0.5, 0.62), (0.36, 0.86), (0.2, 1.08)):
        m.tube((0, 0, z - 0.07), (0, 0, z + 0.07), radius, CREAM, "shell", 16)
        for lift in (-0.08, 0.08):
            hoop(m, (0, 0, z + lift), radius * 1.02, 0.024, GOLD, "shell", "z", 16, 4)
        for step in range(8):
            a = math.tau * step / 8
            m.box((math.cos(a) * radius, math.sin(a) * radius, z - 0.16), (0.03, 0.03, 0.16), "dff1ff", "shell", 0)
    m.ball((0, 0, 1.38), (0.14, 0.14, 0.16), GOLD, "shell", 7)
    return m


def vault_front():
    """Two tiles of terminal front: a tall pane between gilded fins, a stepped crown."""
    m = Model("vault_front")
    m.box((0, 0, 1.4), (0.03, 1.8, 2.6), "7fb4dc", "window", 0)
    for y in (-0.6, -0.2, 0.2, 0.6):
        m.box((0, y, 1.4), (0.08, 0.035, 2.6), GOLD, "shell", 0)
    for z in (0.9, 1.7):
        m.box((0, 0, z), (0.08, 1.8, 0.035), GOLD, "shell", 0)
    m.box((0, 1.0, 1.5), (0.34, 0.3, 3.0), CREAM, "cloth", 0)
    for side in (-1, 1):
        m.box((side * 0.19, 1.0, 1.55), (0.05, 0.1, 2.9), GOLD, "shell", 0)
    m.box((0, 0, 0.12), (0.26, 2.0, 0.24), NAVY, "shell", 0)
    for step, (deep, z, wide) in enumerate(((0.3, 2.74, 2.0), (0.42, 2.86, 2.0), (0.54, 2.98, 2.0))):
        m.box((0, 0, z), (deep, wide, 0.12), (CREAM, GOLD, CREAM)[step], ("cloth", "shell", "cloth")[step], 0)
    for side, turn in ((1, 0), (-1, 180)):
        m.at(side * 0.2, 0, 2.3, turn)
        rays(m, 0, 0.0, 0.1, 0.42, GOLD, 7, 0, 180, -0.1, 0.6)
    m.at()
    return m


# Outside


def fluted_box(m, x, y, bottom, top, wide, deep, color, ribs, trim=None):
    """A block of a tower, with fins on the two sides that the camera sees."""
    m.box((x, y, (bottom + top) / 2), (wide, deep, top - bottom), color, "cloth", 0)
    for step in range(ribs + 1):
        share = step / ribs - 0.5
        m.box((x + share * wide, y - deep / 2, (bottom + top) / 2 + 0.12), (0.1, 0.12, top - bottom + 0.24), trim or color, "cloth" if trim is None else "shell", 0)
    for step in range(max(ribs - 1, 1) + 1):
        share = step / max(ribs - 1, 1) - 0.5
        m.box((x + wide / 2, y + share * deep, (bottom + top) / 2 + 0.12), (0.12, 0.1, top - bottom + 0.24), trim or color, "cloth" if trim is None else "shell", 0)


def windows(m, rng, x, y, bottom, top, wide, deep, ribs):
    """Panes between the fins. More than half of the city is awake at night."""
    floors = int((top - bottom) / 0.62)
    for level in range(floors):
        z = bottom + (level + 0.55) * (top - bottom) / floors
        for step in range(ribs):
            tone, mat = (("4a78ad", "window") if rng.random() < 0.6 else ("35587f", "shell"))
            pane(m, (x + ((step + 0.5) / ribs - 0.5) * wide, y - deep / 2 - 0.012, z), (wide / ribs - 0.22, 0.4), tone, mat, "right")
        side = max(ribs - 1, 1)
        for step in range(side):
            tone, mat = (("4a78ad", "window") if rng.random() < 0.6 else ("35587f", "shell"))
            pane(m, (x + wide / 2 + 0.012, y + ((step + 0.5) / side - 0.5) * deep, z), (deep / side - 0.22, 0.4), tone, mat, "front")


def tower_block(m, rng, x, y, wide, deep, high, color, crown):
    """An office tower that gets thinner in three steps, and its crown."""
    steps = ((0.0, 0.5, 1.0), (0.5, 0.8, 0.78), (0.8, 1.0, 0.56))
    for low, up, size in steps:
        ribs = max(int(wide * size / 0.62), 2)
        fluted_box(m, x, y, high * low, high * up, wide * size, deep * size, color, ribs)
        windows(m, rng, x, y, high * low + 0.1, high * up - 0.1, wide * size, deep * size, ribs)
        m.box((x, y, high * up), (wide * size + 0.14, deep * size + 0.14, 0.1), GOLD, "shell", 0)
    w = min(wide, deep) * 0.5
    if crown == "sun":
        # Bows of light one over the other, and a needle.
        for step in range(4):
            r = w * (0.72 - step * 0.16)
            turned(m, (x, y, high + step * w * 0.52), [(r, 0.0), (r * 0.96, w * 0.3), (r * 0.72, w * 0.56), (r * 0.3, w * 0.66)], "dfe6ee", "shell", 10)
            m.tube((x, y, high + step * w * 0.52), (x, y, high + step * w * 0.52 + 0.1), r * 1.06, LIGHT, "lamp", 10)
        m.tube((x, y, high + w * 1.6), (x, y, high + w * 4.4), 0.12, GOLD, "shell", 6, 0.01)
    elif crown == "gold":
        m.tube((x, y, high), (x, y, high + w * 2.0), w * 0.76, GOLD, "shell", 4, 0.02)
        m.ball((x, y, high + w * 2.05), (0.24, 0.24, 0.24), LIGHT, "lamp", 6)
    elif crown == "ball":
        m.tube((x, y, high), (x, y, high + 0.8), w * 0.4, color, "cloth", 8)
        m.ball((x, y, high + 0.8 + w * 0.5), (w * 1.3,) * 3, SKY, "window", 10)
        hoop(m, (x, y, high + 0.8 + w * 0.5), w * 0.9, 0.08, GOLD, "shell", "z", 14, 4)
    elif crown == "mast":
        for step in range(3):
            m.box((x, y, high + 0.3 + step * 0.5), (w * (1.0 - step * 0.26), w * (1.0 - step * 0.26), 0.5), color, "cloth", 0)
        m.tube((x, y, high + 1.6), (x, y, high + 4.6), 0.07, STEEL, "metal", 5, 0.02)
        m.ball((x, y, high + 4.6), (0.2, 0.2, 0.2), "ff3b22", "lamp", 6)
    else:
        rng2 = random.Random(x)
        for step in range(3):
            m.ball((x + rng2.uniform(-0.4, 0.4) * w, y + rng2.uniform(-0.4, 0.4) * w, high + 0.16), (w * 0.8, w * 0.8, w * 0.6), LEAF, "cloth", 6)


def skyline(name, seed, plan, wide=36.5):
    """A piece of the city, with its quay in the water."""
    m = Model(name)
    rng = random.Random(seed)
    m.box((0, 0.5, 0.3), (wide, 7.6, 1.0), MARBLE_SHADE, "cloth", 0)
    m.box((0, -3.3, 0.82), (wide, 0.12, 0.1), GOLD, "shell", 0)
    for step in range(18):
        x = -wide / 2 + (step + 0.5) * wide / 18
        m.tube((x, -3.0, 0.8), (x, -3.0, 1.5), 0.03, NAVY, "paint", 4)
        m.ball((x, -3.0, 1.56), (0.2, 0.2, 0.2), LIGHT, "lamp", 5)
        if step % 2:
            m.ball((x, -2.3, 1.2), (0.9, 0.8, 1.0), LEAF if step % 4 == 1 else LEAF_DARK, "cloth", 6)
    for x, y, w, d, high, color, crown in plan:
        m.at(0, 0, 0.8)
        tower_block(m, rng, x, y, w, d, high, color, crown)
        m.at()
    return m


CITY = {
    "skyline_a": (3, ((-15.6, 0.6, 4.0, 3.6, 8.5, "e6dcc6", "gold"), (-11.0, 1.4, 3.6, 3.4, 13.0, "cbd6e6", "mast"), (-7.2, -0.2, 3.2, 3.0, 6.2, "d9a98a", "green"), (-2.6, 1.2, 4.6, 4.2, 16.5, "f0ead9", "sun"), (2.4, 0.0, 3.4, 3.2, 7.4, "b9c7dc", "ball"), (6.4, 1.5, 3.8, 3.4, 11.0, "e3cfae", "gold"), (10.8, 0.4, 3.4, 3.2, 5.6, "dcd4c4", "green"), (15.4, 1.2, 4.4, 3.8, 9.6, "c3cfe2", "mast"))),
    "skyline_b": (5, ((-15.8, 1.0, 3.8, 3.6, 11.4, "ddd2bd", "ball"), (-11.4, 0.2, 3.6, 3.2, 6.8, "c9d5e8", "green"), (-6.8, 1.4, 4.4, 4.0, 14.4, "e9dfca", "mast"), (-2.2, 0.0, 3.2, 3.0, 8.6, "d6a488", "gold"), (2.2, 1.4, 4.0, 3.6, 10.2, "f0ead9", "green"), (7.2, 1.0, 4.6, 4.2, 18.0, "d3deee", "sun"), (12.0, 0.0, 3.4, 3.2, 6.6, "e6dcc6", "ball"), (16.0, 1.4, 3.4, 3.4, 12.2, "cdbfa6", "gold"))),
}


def viaduct():
    """Track on tall round arches, 36 tiles and a half of it, with its feet in the water."""
    m = Model("viaduct")
    wide, count = 36.5, 7
    span = wide / count
    for step in range(count):
        middle = -wide / 2 + (step + 0.5) * span
        opening = [(math.cos(math.pi * s / 10) * (span / 2 - 0.42), 1.5 + math.sin(math.pi * s / 10) * (span / 2 - 0.42)) for s in range(11)]
        outline = [(span / 2, -0.2), (span / 2, 4.3), (-span / 2, 4.3), (-span / 2, -0.2), (-span / 2 + 0.42, -0.2)] + opening[::-1] + [(span / 2 - 0.42, -0.2)]
        m.at(middle, 0, 0, 90)
        m.sweep([(-a, b) for a, b in outline], line((-0.75, 0, 0), (0.75, 0, 0)), MARBLE, "cloth")
        m.at()
        m.box((middle - span / 2, -0.8, 2.2), (0.4, 0.14, 4.4), CREAM, "cloth", 0)
        disc_at = middle - span / 2
        m.tube((disc_at, -0.86, 3.4), (disc_at, -0.92, 3.4), 0.26, GOLD, "shell", 10)
        m.box((disc_at, -0.9, 2.0), (0.12, 0.06, 1.7), GLOW, "lamp", 0)
    m.box((0, 0, 4.42), (wide, 1.9, 0.24), CREAM, "cloth", 0)
    for y in (-0.92, 0.92):
        m.box((0, y, 4.7), (wide, 0.06, 0.36), GOLD, "shell", 0)
    m.box((0, -0.97, 4.5), (wide, 0.05, 0.1), GLOW, "lamp", 0)
    for y in (-0.3, 0.3):
        m.box((0, y, 4.58), (wide, 0.06, 0.07), STEEL, "metal", 0)
    for step in range(8):
        x = -wide / 2 + (step + 0.5) * wide / 8
        m.tube((x, 0.92, 4.5), (x, 0.92, 5.7), 0.035, NAVY, "paint", 4)
        m.ball((x, 0.92, 5.78), (0.26, 0.26, 0.26), LIGHT, "lamp", 6)
    return m


def train():
    """Three cars like a drop of quicksilver. Stands on the track of the viaduct."""
    m = Model("train")
    for index, x in enumerate((-4.4, 0.0, 4.4)):
        nose = index - 1
        shape = [(-2.1, 0.62), (2.1, 0.62)]
        if nose > 0:
            shape = [(-2.1, 0.62), (1.0, 0.62), (1.8, 0.48), (2.3, 0.2), (2.4, 0.0)]
        elif nose < 0:
            shape = [(-2.4, 0.0), (-2.3, 0.2), (-1.8, 0.48), (-1.0, 0.62), (2.1, 0.62)]
        around_car = shape + [(a, -b) for a, b in reversed(shape) if b > 0]
        for bottom, top, grow, color, mat in ((4.72, 5.0, 0.96, NAVY, "paint"), (5.0, 5.3, 1.0, "e8edf3", "shell"), (5.3, 5.62, 1.0, SKY, "window"), (5.62, 5.86, 0.98, "e8edf3", "shell"), (5.86, 5.96, 0.84, "e8edf3", "shell")):
            m.slab([(x + a * grow, b * grow) for a, b in around_car], bottom, top, color, mat)
        for y in (-0.64, 0.64):
            m.box((x, y, 5.14), (3.4, 0.03, 0.09), GOLD, "shell", 0)
        for step in range(5):
            for y in (-0.63, 0.63):
                m.box((x - 1.5 + step * 0.75, y, 5.46), (0.12, 0.03, 0.34), "e8edf3", "shell", 0)
    m.tube((6.78, 0, 5.12), (6.84, 0, 5.12), 0.13, "fff2cc", "lamp", 8)
    return m


def bridge():
    """Hangs from two gates of marble, 17 tiles from bank to bank along y."""
    m = Model("bridge")
    half = 8.6
    m.box((0, 0, 1.2), (2.2, half * 2 + 1.2, 0.24), CREAM, "cloth", 0)
    m.box((0, 0, 1.33), (1.7, half * 2 + 1.2, 0.04), "6a6f7c", "cloth", 0)
    for end in (-1, 1):
        m.box((0, end * (half + 0.9), 0.6), (2.8, 1.6, 1.3), MARBLE, "cloth", 0.04)
        gate = end * 4.6
        for x in (-1.25, 1.25):
            for low, high, size in ((-0.4, 3.0, 0.6), (3.0, 5.4, 0.46), (5.4, 6.6, 0.32)):
                m.box((x, gate, (low + high) / 2), (size, size + 0.14, high - low), CREAM, "cloth", 0)
                m.box((x, gate, high), (size + 0.12, size + 0.24, 0.1), GOLD, "shell", 0)
            m.tube((x, gate, 6.6), (x, gate, 7.3), 0.16, GOLD, "shell", 4, 0.01)
            m.ball((x, gate, 7.3), (0.2, 0.2, 0.2), LIGHT, "lamp", 6)
        m.box((0, gate, 4.6), (2.1, 0.3, 0.5), CREAM, "cloth", 0)
        m.box((0, gate - 0.16, 4.6), (1.6, 0.03, 0.22), ULTRA, "shell", 0)
        for x in (-1.25, 1.25):
            m.box((x, gate - 0.4, 2.2), (0.14, 0.05, 1.5), GLOW, "lamp", 0)
            m.box((x, gate - 0.32, 4.3), (0.12, 0.05, 1.7), GLOW, "lamp", 0)
    for x in (-1.25, 1.25):
        def rope(y):
            inner = abs(y) <= 4.6
            return 1.9 + 4.4 * (y / 4.6) ** 2 if inner else 6.3 - 4.9 * (abs(y) - 4.6) / 4.2
        steps = [-8.8, -7.4, -6.0, -4.6] + [-4.6 + 9.2 * s / 12 for s in range(1, 12)] + [4.6, 6.0, 7.4, 8.8]
        for a, b in zip(steps, steps[1:]):
            m.tube((x, a, rope(a)), (x, b, rope(b)), 0.05, GOLD, "shell", 5)
        for y in steps[1:-1]:
            m.tube((x * 0.88, y, 1.3), (x, y, rope(y)), 0.018, GOLD, "shell", 3)
            m.ball((x, y, rope(y) + 0.06), (0.14, 0.14, 0.14), LIGHT, "lamp", 5)
        m.box((x * 0.84, 0, 1.55), (0.05, half * 2 + 1, 0.06), GOLD, "shell", 0)
    for y in (-7.0, -2.6, 2.6, 7.0):
        for x in (-0.95, 0.95):
            m.ball((x, y, 1.72), (0.17, 0.17, 0.17), LIGHT, "lamp", 5)
    for y, x, color in ((-3.2, 0.4, VELVET), (1.2, -0.4, ULTRA), (4.2, 0.4, CREAM)):
        m.box((x, y, 1.55), (0.5, 1.1, 0.28), color, "car", 0.06)
        m.box((x, y - 0.05, 1.76), (0.42, 0.56, 0.2), GLASS, "window", 0.04)
    return m


def quay():
    """Steps of marble down to the water, with a balustrade and lamps. 36 tiles and a half long."""
    m = Model("quay")
    wide = 36.5
    m.box((0, 0, 0.05), (wide, 1.5, 0.16), CREAM, "shell", 0)
    m.box((0, 0.98, -0.02), (wide, 0.5, 0.12), MARBLE_SHADE, "shell", 0)
    m.box((0, -0.62, 0.135), (wide, 0.08, 0.012), GOLD, "shell", 0)
    m.box((0, 0.62, 0.62), (wide, 0.16, 0.1), CREAM, "shell", 0)
    count = 48
    for step in range(count):
        x = -wide / 2 + (step + 0.5) * wide / count
        m.tube((x, 0.62, 0.13), (x, 0.62, 0.58), 0.08, CREAM, "shell", 5, 0.05)
    for step in range(9):
        x = -wide / 2 + (step + 0.5) * wide / 9
        m.box((x, 0.62, 0.45), (0.34, 0.34, 0.66), CREAM, "shell", 0)
        m.tube((x, 0.62, 0.78), (x, 0.62, 1.9), 0.045, NAVY, "paint", 5)
        m.box((x, 0.62, 1.72), (0.6, 0.05, 0.05), GOLD, "shell", 0)
        for side in (-0.3, 0, 0.3):
            m.ball((x + side, 0.62, 1.86 + 0.18 * (side == 0)), (0.22, 0.22, 0.24), LIGHT, "lamp", 6)
    return m


def fountain():
    """Three bowls, sixteen jets."""
    from mathutils import Matrix

    m = Model("fountain")
    m.tube((0, 0, -0.1), (0, 0, 0.42), 3.0, CREAM, "shell", 28, 2.9)
    m.tube((0, 0, 0.42), (0, 0, 0.5), 3.0, GOLD, "shell", 28)
    m.tube((0, 0, 0.5), (0, 0, 0.52), 2.72, POOL, "lamp", 28)
    for low, high, wide in ((0.5, 1.5, 1.5), (1.5, 2.5, 0.9)):
        turned(m, (0, 0, 0), [(wide * 0.3, low), (wide * 0.2, low + 0.4), (wide * 0.6, high - 0.22), (wide, high)], CREAM, "shell", 20)
        m.tube((0, 0, high - 0.04), (0, 0, high + 0.04), wide * 1.02, GOLD, "shell", 20)
        m.tube((0, 0, high + 0.04), (0, 0, high + 0.05), wide * 0.92, POOL, "lamp", 20)
        for step in range(10):
            a = math.tau * step / 10
            x, y = math.cos(a) * wide * 1.04, math.sin(a) * wide * 1.04
            m.tube((x, y, high), (x * 1.12, y * 1.12, low + 0.04), 0.045, WATER, "lamp", 4, 0.07)
    for step in range(16):
        a = math.tau * step / 16
        x, y = math.cos(a), math.sin(a)
        path = [(2.55, 0.5), (2.35, 1.5), (2.0, 2.0), (1.65, 1.9), (1.4, 1.52)]
        for (r0, z0), (r1, z1) in zip(path, path[1:]):
            m.tube((x * r0, y * r0, z0), (x * r1, y * r1, z1), 0.04, WATER, "lamp", 4)
    winged(m, Matrix.Translation((0, 0, 2.5)) @ Matrix.Rotation(math.radians(-90), 4, "Z"), 0.9, GOLD)
    return m


def monument():
    """The fastest airliner that ever flew, on a wave of marble."""
    m = Model("monument")
    m.tube((0, 0, 0), (0, 0, 0.3), 2.6, NAVY, "shell", 28)
    m.tube((0, 0, 0.3), (0, 0, 0.36), 2.4, CREAM, "shell", 28)
    hoop(m, (0, 0, 0.38), 1.9, 0.06, LIGHT, "lamp", "z", 28, 4, squash=0.4)
    for step in range(12):
        m.at(0, 0, 0.37, step * 30)
        m.face([(0.6, -0.09, 0), (1.75, 0, 0), (0.6, 0.09, 0)], GOLD, "shell")
    m.at()
    outline = []
    for step in range(9):
        share = step / 8
        outline.append((-2.0 + 2.4 * share**1.8, 0.3 + 6.0 * share))
    back = [(x + 1.7 - 1.45 * (z - 0.3) / 6.0, z) for x, z in reversed(outline)]
    m.at(0, 0, 0, 90)
    m.sweep([(-x, z) for x, z in outline + back], line((-0.22, 0, 0), (0.22, 0, 0)), CREAM, "shell")
    m.at()
    # Steep climb.
    m.at(0.9, 0, 6.9, 0, -27)
    stations = ((4.7, 0.02, -0.1), (3.6, 0.17, 0.0), (2.4, 0.31, 0.05), (0.0, 0.37, 0.06), (-2.4, 0.33, 0.06), (-3.7, 0.12, 0.12), (-4.2, 0.01, 0.16))
    for (x0, r0, z0), (x1, r1, z1) in zip(stations, stations[1:]):
        for step in range(10):
            a, b = math.tau * step / 10, math.tau * (step + 1) / 10
            points = [(x0, math.cos(a) * r0, z0 + math.sin(a) * r0), (x1, math.cos(a) * r1, z1 + math.sin(a) * r1), (x1, math.cos(b) * r1, z1 + math.sin(b) * r1), (x0, math.cos(b) * r0, z0 + math.sin(b) * r0)]
            m.face(points, "f4f6fa", "shell")
    for side in (-1, 1):
        wing = [(2.0, 0.28), (0.4, 0.75), (-1.6, 2.3), (-2.4, 2.35), (-2.7, 0.25)]
        for flip, lift in ((1, 0.0), (-1, -0.07)):
            points = [(x, side * y, -0.08 + lift) for x, y in wing]
            m.face(points[:: flip * side], "f4f6fa", "shell")
        for (xa, ya), (xb, yb) in zip(wing, wing[1:]):
            m.tube((xa, side * ya, -0.115), (xb, side * yb, -0.115), 0.04, GOLD, "shell", 4)
        for y in (0.85, 1.2):
            m.box((-2.0, side * y, -0.3), (1.5, 0.28, 0.3), ULTRA, "shell", 0)
            m.box((-2.8, side * y, -0.3), (0.12, 0.2, 0.2), "ffab4a", "lamp", 0)
    for flip in (1, -1):
        m.face([(-1.8, flip * 0.04, 0.3), (-3.3, flip * 0.04, 1.6), (-3.8, flip * 0.04, 1.6), (-3.7, flip * 0.04, 0.2)][::-flip], ULTRA, "shell")
    for side in (-1, 1):
        m.box((0.4, side * 0.36, 0.14), (4.6, 0.03, 0.07), GLASS, "window", 0)
    m.at()
    # The trail of it in gold.
    for step in range(3):
        rod(m, [(-1.5 - step * 0.35, (step - 1) * 0.3, 0.3), (-1.1 - step * 0.2, (step - 1) * 0.3, 3.0), (-0.6 - step * 0.1, (step - 1) * 0.3, 5.0)], 0.05, GOLD, "shell", 5)
    return m


def saucer_tower():
    """Control tower of a future that never came: a disc of light on three legs."""
    m = Model("saucer_tower")
    m.tube((0, 0, 0), (0, 0, 0.5), 2.0, MARBLE_SHADE, "cloth", 24, 1.8)
    turned(m, (0, 0, 0), [(0.75, 0.5), (0.5, 3.0), (0.42, 6.0), (0.6, 8.2)], CREAM, "cloth", 36, 12, 0.12)
    for turn in range(3):
        a = math.radians(turn * 120 + 30)
        x, y = math.cos(a), math.sin(a)
        rod(m, [(x * 1.7, y * 1.7, 0.3), (x * 0.95, y * 0.95, 3.4), (x * 0.75, y * 0.75, 6.0), (x * 1.5, y * 1.5, 8.6)], 0.13, GOLD, "shell", 6)
    turned(m, (0, 0, 8.2), [(0.6, 0.0), (2.0, 0.5), (2.5, 0.86), (2.56, 1.0), (2.3, 1.06)], CREAM, "shell", 28)
    turned(m, (0, 0, 8.2), [(2.2, 1.04), (2.34, 1.72)], "6fa7d8", "window", 28)
    for step in range(14):
        a = math.tau * step / 14
        m.tube((math.cos(a) * 2.24, math.sin(a) * 2.24, 9.24), (math.cos(a) * 2.38, math.sin(a) * 2.38, 9.94), 0.04, GOLD, "shell", 4)
    turned(m, (0, 0, 8.2), [(2.6, 1.7), (2.64, 1.82), (1.9, 2.2), (0.8, 2.5), (0.0, 2.6)], CREAM, "shell", 28)
    hoop(m, (0, 0, 9.98), 2.62, 0.07, GOLD, "shell", "z", 28, 5)
    for step in range(20):
        a = math.tau * step / 20
        m.ball((math.cos(a) * 2.42, math.sin(a) * 2.42, 8.98), (0.16, 0.16, 0.12), LIGHT, "lamp", 5)
    m.tube((0, 0, 10.7), (0, 0, 11.3), 0.5, ULTRA, "shell", 14, 0.3)
    m.tube((0, 0, 11.3), (0, 0, 14.6), 0.09, GOLD, "shell", 6, 0.02)
    for z, size in ((12.0, 0.5), (12.8, 0.34), (13.5, 0.22)):
        m.ball((0, 0, z), (size, size, size * 0.5), GOLD, "shell", 8)
    m.ball((0, 0, 14.65), (0.2, 0.2, 0.2), "ff3b22", "lamp", 6)
    return m


def colossus():
    """She carries the sun over the roofs, fourteen tiles above the ground."""
    from mathutils import Matrix

    m = Model("colossus")
    for size, low, high in ((3.6, 0.0, 0.5), (3.0, 0.5, 1.0), (2.4, 1.0, 3.6)):
        m.box((0, 0, (low + high) / 2), (size, size, high - low), CREAM if size != 3.0 else MARBLE_SHADE, "cloth", 0.05)
    for turn in range(4):
        m.at(0, 0, 0, turn * 90)
        m.box((1.21, 0, 2.3), (0.04, 1.6, 1.8), ULTRA, "shell", 0)
        rays(m, 0, 1.6, 0.25, 1.1, GOLD, 9, 0, 180, 1.236, 0.5)
        m.box((1.52, 0, 1.03), (0.12, 2.2, 0.06), LIGHT, "lamp", 0)
    m.at()
    m.box((0, 0, 3.68), (2.6, 2.6, 0.18), GOLD, "shell", 0)
    turned(m, (0, 0, 0), [(0.95, 3.76), (0.72, 3.9), (0.66, 7.0), (0.9, 7.3), (1.05, 7.5)], CREAM, "cloth", 36, 12, 0.13)
    m.tube((0, 0, 7.5), (0, 0, 7.66), 1.1, GOLD, "shell", 16)
    m.ball((0, 0, 8.4), (1.7, 1.7, 1.7), ULTRA, "shell", 16)
    for facing in ("x", "y", "z"):
        hoop(m, (0, 0, 8.4), 0.87, 0.05, GOLD, "shell", facing, 20, 4)
    winged(m, Matrix.Translation((0, 0, 9.2)), 2.0, GOLD, "shell", 9)
    m.at(0.55, 0, 14.2)
    m.ball((0, 0, 0), (0.7, 0.7, 0.7), LIGHT, "lamp", 10)
    for step in range(12):
        m.at(0.55, 0, 14.2, 0, 0, step * 30)
        m.box((0, 0, 0.62), (0.05, 0.07, 0.4 if step % 2 else 0.24), GOLD, "shell", 0)
    m.at()
    return m


def meridian_line():
    """Brass in the ground from the wall to the water. Every tile is a minute. It begins on the
    inner side of the wall below, five tiles down."""
    m = Model("meridian_line")
    # Down there: a fin over the joint between two modules of the wall.
    m.box((0.0, -0.62, -2.5), (0.2, 0.22, 5.0), GOLD, "shell", 0.02)
    m.box((0.0, -0.735, -2.5), (0.07, 0.03, 4.9), LIGHT, "lamp", 0)
    m.box((0.0, -0.3, 0.13), (0.22, 0.7, 0.05), GOLD, "shell", 0)
    for x, wide in ((0.0, 0.16), (-0.26, 0.05), (0.26, 0.05)):
        m.box((x, 10.4, 0.012), (wide, 20.6, 0.016), GOLD, "shell", 0)
    for step in range(20):
        long = 0.9 if step % 5 == 0 else 0.5
        m.box((0, 0.6 + step, 0.012), (long, 0.06, 0.016), GOLD, "shell", 0)
    m.tube((0, 20.9, 0.0), (0, 20.9, 0.02), 1.0, NAVY, "shell", 24)
    hoop(m, (0, 20.9, 0.02), 0.92, 0.05, GOLD, "shell", "z", 24, 4, squash=0.4)
    for step in range(8):
        m.at(0, 20.9, 0.026, step * 45)
        long = 0.84 if step % 2 == 0 else 0.5
        m.face([(0, -0.13, 0), (long, 0, 0), (0, 0.13, 0)], GOLD, "shell")
    m.at()
    return m


def cypress():
    m = Model("tree_cypress")
    m.box((0, 0, 0.26), (0.72, 0.72, 0.5), CREAM, "shell", 0.03)
    m.box((0, 0, 0.44), (0.76, 0.76, 0.07), GOLD, "shell", 0)
    turned(m, (0, 0, 0.5), [(0.12, 0.0), (0.38, 0.3), (0.42, 0.8), (0.3, 1.7), (0.12, 2.5), (0.0, 2.8)], LEAF_DARK, "cloth", 9)
    return m


def topiary():
    m = Model("tree_topiary")
    m.box((0, 0, 0.26), (0.72, 0.72, 0.5), CREAM, "shell", 0.03)
    m.box((0, 0, 0.44), (0.76, 0.76, 0.07), GOLD, "shell", 0)
    m.tube((0, 0, 0.5), (0, 0, 1.9), 0.05, "6b4a2a", "wood", 6)
    for z, size in ((0.86, 0.9), (1.55, 0.7), (2.08, 0.46)):
        m.ball((0, 0, z), (size, size, size * 0.86), LEAF, "cloth", 9)
    return m


# The landmark of the end


RADIUS, DRUM = 5.9, 3.7


def base_ring(m, finished):
    """The island: steps of marble all around, seven tiles from the middle to the edge."""
    for index, (radius, low, high) in enumerate(((7.0, -0.2, 0.3), (6.7, 0.3, 0.55), (6.4, 0.55, 0.8))):
        m.tube((0, 0, low), (0, 0, high), radius, (MARBLE_SHADE, MARBLE, CREAM)[index] if finished else ("a9a59c", "b8b3a8", "c4beb2")[index], "cloth", 40)


def scaffold(m, radius, high, levels, count, start=0.0, end=360.0):
    """Poles, planks and nets around a building that is not ready."""
    places = [math.radians(start + (end - start) * step / count) for step in range(count + (end - start < 360))]
    for angle in places:
        for reach in (radius, radius + 0.55):
            m.tube((math.cos(angle) * reach, math.sin(angle) * reach, 0), (math.cos(angle) * reach, math.sin(angle) * reach, high), 0.035, STEEL, "metal", 4)
    whole = end - start >= 360
    for first, second in zip(places, places[1:] + (places[:1] if whole else [])):
        for level in range(1, levels + 1):
            z = high * level / levels - 0.25
            corners = [(math.cos(a) * r, math.sin(a) * r) for a, r in ((first, radius), (first, radius + 0.6), (second, radius + 0.6), (second, radius))]
            m.slab(corners, z, z + 0.06, "c99a62", "wood")
            m.tube((*corners[1], z + 0.45), (*corners[2], z + 0.45), 0.024, "e8b021", "paint", 4)
        m.tube((*corners[1], 0.1), (*corners[2], high - 0.2), 0.022, STEEL, "metal", 3)


def site_crane(m, x, y, high):
    m.box((x, y, 0.95), (1.1, 1.1, 0.4), "a9a59c", "cloth", 0)
    for a, b in ((-0.22, -0.22), (0.22, -0.22), (0.22, 0.22), (-0.22, 0.22)):
        m.tube((x + a, y + b, 1.0), (x + a, y + b, high), 0.045, GOLD, "paint", 4)
    for step in range(int(high)):
        z = 1.0 + step
        m.tube((x - 0.22, y - 0.22, z), (x + 0.22, y - 0.22, z + 0.9), 0.024, GOLD, "paint", 3)
        m.tube((x + 0.22, y - 0.22, z), (x + 0.22, y + 0.22, z + 0.9), 0.024, GOLD, "paint", 3)
    m.box((x, y, high + 0.3), (0.7, 0.7, 0.7), CREAM, "paint", 0.05)
    m.box((x + 0.2, y - 0.36, high + 0.35), (0.3, 0.02, 0.36), GLASS, "window", 0)
    m.tube((x, y, high + 0.6), (x, y, high + 1.9), 0.06, GOLD, "paint", 5)
    m.box((x + 2.4, y, high + 0.7), (5.6, 0.2, 0.16), GOLD, "paint", 0)
    m.box((x - 1.5, y, high + 0.7), (2.4, 0.24, 0.16), GOLD, "paint", 0)
    m.box((x - 2.4, y, high + 0.4), (0.6, 0.5, 0.6), GRAPHITE, "paint", 0)
    for end in (5.0, -2.4):
        m.tube((x, y, high + 1.9), (x + end, y, high + 0.76), 0.02, DARK, "rubber", 3)
    m.tube((x + 4.2, y, high + 0.7), (x + 4.2, y, high - 1.6), 0.018, DARK, "rubber", 3)
    m.box((x + 4.2, y, high - 1.75), (0.9, 0.14, 0.14), GOLD_DARK, "paint", 0)
    m.ball((x + 5.1, y, high + 0.86), (0.15, 0.15, 0.15), "ff3b22", "lamp", 5)


def dome_foundation():
    m = Model("dome_1")
    base_ring(m, False)
    rng = random.Random(2)
    # The lowest course of the drum stands, bars of iron wait for the rest.
    for step in range(16):
        a, b = math.tau * step / 16, math.tau * (step + 1) / 16
        high = rng.choice((0.5, 0.9, 1.3))
        m.slab([(math.cos(t) * r, math.sin(t) * r) for t, r in ((a, RADIUS - 0.5), (a, RADIUS), (b, RADIUS), (b, RADIUS - 0.5))], 0.8, 0.8 + high, "b8b3a8", "cloth")
        for part in (0.25, 0.75):
            t = a + (b - a) * part
            m.tube((math.cos(t) * (RADIUS - 0.25), math.sin(t) * (RADIUS - 0.25), 0.8), (math.cos(t) * (RADIUS - 0.25), math.sin(t) * (RADIUS - 0.25), 1.3 + high), 0.022, "9a4a2a", "metal", 3)
    m.tube((0, 0, 0.8), (0, 0, 0.84), RADIUS - 0.6, "8a7560", "cloth", 24)
    m.tube((0, 0, 0.84), (0, 0, 0.9), 1.3, "a9a59c", "cloth", 16)
    scaffold(m, RADIUS + 0.12, 3.6, 2, 20)
    site_crane(m, 1.6, 2.2, 7.5)
    for x, y, turn, color in ((-2.6, -1.6, 20, CREAM), (-2.4, 1.8, -30, "c99a62"), (2.6, -2.6, 70, CREAM), (0.4, -3.4, 0, GOLD)):
        m.at(x, y, 0.84, turn)
        for step in range(3):
            m.box((0, 0, 0.12 + step * 0.22), (1.3 - step * 0.1, 0.8, 0.18), color, "cloth", 0)
        m.at()
    m.box((-0.6, -2.0, 1.2), (1.3, 0.6, 0.5), GOLD, "paint", 0.05)
    m.box((-0.2, -2.0, 1.6), (0.5, 0.55, 0.5), GOLD, "paint", 0.05)
    m.tube((-0.9, -2.0, 1.4), (-1.9, -2.0, 1.1), 0.08, GOLD, "paint", 5)
    return m


def drum(m, finished):
    """The round hall under the dome: sixteen columns before a wall of windows."""
    stone = CREAM if finished else MARBLE_SHADE
    m.tube((0, 0, 0.8), (0, 0, DRUM), RADIUS - 0.75, NAVY if finished else "a9a59c", "shell" if finished else "cloth", 32)
    for step in range(16):
        a = math.tau * step / 16
        x, y = math.cos(a), math.sin(a)
        m.tube((x * (RADIUS - 0.35), y * (RADIUS - 0.35), 0.8), (x * (RADIUS - 0.35), y * (RADIUS - 0.35), DRUM - 0.2), 0.24, stone, "cloth", 9, 0.2)
        if finished:
            for z in (0.9, DRUM - 0.32):
                m.tube((x * (RADIUS - 0.35), y * (RADIUS - 0.35), z), (x * (RADIUS - 0.35), y * (RADIUS - 0.35), z + 0.14), 0.31, GOLD, "shell", 9)
            b = a + math.tau / 32
            m.at(math.cos(b) * (RADIUS - 0.72), math.sin(b) * (RADIUS - 0.72), 0, math.degrees(b))
            pane(m, (0.02, 0, 2.0), (1.1, 1.9), SKY, "window")
            m.box((0.03, 0, 2.0), (0.03, 0.05, 1.9), GOLD, "shell", 0)
            rays(m, 0, 2.95, 0.05, 0.5, GOLD, 5, 0, 180, 0.03, 0.6)
            m.at()
    for low, high, radius, color, mat in ((DRUM - 0.2, DRUM + 0.05, RADIUS, stone, "cloth"), (DRUM + 0.05, DRUM + 0.2, RADIUS + 0.14, GOLD if finished else stone, "shell" if finished else "cloth"), (DRUM + 0.2, DRUM + 0.5, RADIUS - 0.1, ULTRA if finished else stone, "shell" if finished else "cloth"), (DRUM + 0.5, DRUM + 0.62, RADIUS, stone, "cloth")):
        m.tube((0, 0, low), (0, 0, high), radius, color, mat, 40)


def curve(share):
    """The outline of the dome: (distance from the middle, height) from its foot to the lantern."""
    angle = math.radians(82 * share)
    return (RADIUS - 0.4) * math.cos(angle), DRUM + 0.6 + 6.2 * math.sin(angle)


def ribs(m, count, color, mat, thick=0.13, levels=9, upto=1.0):
    for step in range(count):
        a = math.tau * step / count
        for level in range(levels):
            (r0, z0), (r1, z1) = curve(level / levels * upto), curve((level + 1) / levels * upto)
            m.tube((math.cos(a) * r0, math.sin(a) * r0, z0), (math.cos(a) * r1, math.sin(a) * r1, z1), thick, color, mat, 4)


def dome_ribs():
    m = Model("dome_2")
    base_ring(m, True)
    drum(m, False)
    ribs(m, 16, "c0563a", "paint")
    for share in (0.28, 0.55, 0.8, 1.0):
        radius, z = curve(share)
        hoop(m, (0, 0, z), radius, 0.09, "c0563a", "paint", "z", 32, 4)
    # A first field of glass and gold shows what it will be.
    glaze(m, 24, 29, 0, 5)
    scaffold(m, RADIUS + 0.2, 5.4, 3, 9, 150, 330)
    site_crane(m, 0.0, 0.0, 12.4)
    return m


def glaze(m, first, last, low, high, levels=8, count=32):
    """Panes between the ribs, from field `first` to `last` of 32."""
    for level in range(low, high):
        (r0, z0), (r1, z1) = curve(level / levels), curve((level + 1) / levels)
        for step in range(first, last):
            a, b = math.tau * step / count, math.tau * (step + 1) / count
            color = ("5fa3e6", "86c2f3", "4a8bd6")[(step + level * 2) % 3]
            m.face([(math.cos(a) * r0, math.sin(a) * r0, z0), (math.cos(b) * r0, math.sin(b) * r0, z0), (math.cos(b) * r1, math.sin(b) * r1, z1), (math.cos(a) * r1, math.sin(a) * r1, z1)], color, "window")


def dome_finished():
    """Glass and gold, a lantern that is seen from all four piers."""
    from mathutils import Matrix

    m = Model("dome_3")
    base_ring(m, True)
    drum(m, True)
    glaze(m, 0, 32, 0, 8)
    ribs(m, 16, GOLD, "shell", 0.15)
    for share in (0.25, 0.5, 0.75):
        radius, z = curve(share)
        hoop(m, (0, 0, z), radius, 0.07, GOLD, "shell", "z", 32, 4)
    for step in range(16):
        # Suns between the feet of the ribs.
        a = math.tau * (step + 0.5) / 16
        m.at(math.cos(a) * (RADIUS + 0.02), math.sin(a) * (RADIUS + 0.02), DRUM + 0.62, math.degrees(a))
        rays(m, 0, 0.0, 0.12, 0.8, GOLD, 5, 0, 180, 0.0, 0.7)
        m.box((-0.05, 0, 0.1), (0.08, 0.5, 0.2), LIGHT, "lamp", 0)
    m.at()
    radius, z = curve(1.0)
    m.tube((0, 0, z - 0.1), (0, 0, z + 0.25), radius + 0.35, GOLD, "shell", 20)
    m.tube((0, 0, z + 0.25), (0, 0, z + 1.75), 0.62, LIGHT, "lamp", 16)
    for step in range(8):
        a = math.tau * step / 8
        m.tube((math.cos(a) * 0.82, math.sin(a) * 0.82, z + 0.25), (math.cos(a) * 0.82, math.sin(a) * 0.82, z + 1.75), 0.08, CREAM, "shell", 6)
    turned(m, (0, 0, z + 1.75), [(1.05, 0.0), (1.05, 0.12), (0.8, 0.4), (0.4, 0.72), (0.12, 0.95)], GOLD, "shell", 16)
    m.ball((0, 0, z + 2.85), (0.5, 0.5, 0.5), ULTRA, "shell", 10)
    winged(m, Matrix.Translation((0, 0, z + 3.05)) @ Matrix.Rotation(math.radians(-70), 4, "Z"), 0.95, GOLD, "shell", 7)
    # Gates on all four sides, stairs down to the bridges.
    for turn in range(4):
        m.at(0, 0, 0, turn * 90 - 90)
        for y in (-1.0, 1.0):
            m.tube((RADIUS + 0.45, y, 0.8), (RADIUS + 0.45, y, 2.9), 0.2, CREAM, "cloth", 10)
            m.tube((RADIUS + 0.45, y, 2.86), (RADIUS + 0.45, y, 3.02), 0.28, GOLD, "shell", 10)
        m.box((RADIUS + 0.1, 0, 3.14), (1.4, 2.9, 0.24), CREAM, "cloth", 0)
        m.box((RADIUS + 0.12, 0, 3.3), (1.5, 3.0, 0.1), GOLD, "shell", 0)
        m.box((RADIUS - 0.35, 0, 1.8), (0.3, 1.5, 2.0), LIGHT, "lamp", 0)
        rays(m, 0, 3.35, 0.2, 1.1, GOLD, 9, 0, 180, RADIUS + 0.7, 0.6)
    m.at()
    return m


def banner():
    """Hangs between two posts on the day the world comes."""
    m = Model("banner")
    for x in (-3.1, 3.1):
        m.box((x, 0, 0.12), (0.7, 0.7, 0.24), NAVY, "shell", 0.03)
        m.tube((x, 0, 0.2), (x, 0, 4.4), 0.08, GOLD, "shell", 8)
        m.ball((x, 0, 4.5), (0.34, 0.34, 0.34), GOLD, "shell", 9)
    steps = 14
    for step in range(steps):
        x0, x1 = (-3.0 + 6.0 * i / steps for i in (step, step + 1))
        y0, y1 = (0.12 * math.sin(i * 1.3) for i in (step, step + 1))
        sag0, sag1 = (4.1 - 0.35 * math.sin(math.pi * i / steps) for i in (step, step + 1))
        for low, high, color in ((0.0, 0.16, GOLD), (0.16, 1.24, ULTRA), (1.24, 1.4, GOLD)):
            corners = [(x0, y0, sag0 - high), (x1, y1, sag1 - high), (x1, y1, sag1 - low), (x0, y0, sag0 - low)]
            m.face(corners, color, "cloth")
            m.face([(x, y + 0.012, z) for x, y, z in corners][::-1], color, "cloth")
        if step % 2:
            for flip, y in ((1, 0.0), (-1, 0.012)):
                m.face([(x0, y0 + y, sag0 - 1.4), (x0, y0 + y, sag0 - 1.4), (x1, y1 + y, sag1 - 1.4), ((x0 + x1) / 2, (y0 + y1) / 2 + y, (sag0 + sag1) / 2 - 1.75)][1:][::-flip], GOLD, "cloth")
    # A plane over the meridian instead of words: it needs no language.
    m.at(0, -0.17, 3.07, -90)
    disc(m, (0, 0, 0), 0.46, 0.03, GOLD, "shell", 20)
    for start, end, wide in (((-0.3, 0), (0.34, 0), 0.13), ((0.02, 0), (-0.14, 0.3), 0.12), ((0.02, 0), (-0.14, -0.3), 0.12), ((-0.24, 0), (-0.34, 0.13), 0.07), ((-0.24, 0), (-0.34, -0.13), 0.07)):
        bar_from, bar_to = start, end
        (y0, z0), (y1, z1) = bar_from, bar_to
        base = m.place.copy()
        local(m, base, 0.045, (y0 + y1) / 2, (z0 + z1) / 2, 0, 0, math.degrees(math.atan2(z1 - z0, y1 - y0)))
        m.box((0, 0, 0), (0.02, math.hypot(y1 - y0, z1 - z0), wide), CREAM, "shell", 0)
        m.place = base
    m.at()
    for side in (-1, 1):
        for step in range(3):
            x = side * (0.95 + step * 0.65)
            m.at(x, -0.16, 3.14, -90)
            m.face([(0, 0.0, 0.26 - step * 0.05), (0, -0.08, 0.0), (0, 0.0, -0.26 + step * 0.05), (0, 0.08, 0.0)], GOLD, "shell")
    m.at()
    return m


def confetti_cannon():
    m = Model("confetti_cannon")
    for y in (-0.26, 0.26):
        hoop(m, (0, y, 0.3), 0.27, 0.045, GOLD, "shell", "y", 16, 5)
        for turn in range(4):
            m.at(0, y, 0.3, 0, turn * 45)
            m.box((0, 0, 0), (0.04, 0.035, 0.52), GOLD, "shell", 0)
        m.at()
    m.tube((0, -0.3, 0.3), (0, 0.3, 0.3), 0.05, NAVY, "shell", 8)
    m.box((-0.36, 0, 0.18), (0.8, 0.14, 0.12), NAVY, "shell", 0.02)
    m.at(0, 0, 0.42, 0, 40)
    turned(m, (0, 0, 0), [(0.0, -0.34), (0.17, -0.28), (0.2, -0.1), (0.18, 0.3), (0.2, 0.8), (0.28, 0.98), (0.24, 0.98), (0.16, 0.7)], ULTRA, "shell", 14)
    for z, radius in ((-0.12, 0.215), (0.3, 0.2), (0.62, 0.21), (0.95, 0.285)):
        hoop(m, (0, 0, z), radius, 0.025, GOLD, "shell", "z", 14, 4)
    rng = random.Random(6)
    for step in range(26):
        a, reach, z = rng.uniform(0, math.tau), rng.uniform(0.02, 0.24), rng.uniform(0.86, 1.02)
        base = m.place.copy()
        local(m, base, math.cos(a) * reach, math.sin(a) * reach, z, rng.uniform(0, 180), rng.uniform(-40, 40))
        m.box((0, 0, 0), (0.09, 0.06, 0.008), rng.choice((VELVET, GOLD, "14936a", CREAM, "ff7fb8", SKY)), "paint", 0)
        m.place = base
    m.at()
    return m


KINDS = ("letter", "clock", "flap", "figure", "window", "lift", "fountain", "globe")


def models():
    # It takes colors and letters from here.
    import meridian_site
    import meridian_wing

    yield wall_plain()
    for kind in KINDS:
        for pier in PIERS:
            yield wall(kind, pier)
    for build in (
        pillar, lamp, luggage_trolley, globe, ropes, piano, planter, crated_statue, marble_slabs, carpet_rolls,
        column_drums, chandelier,
    ):
        yield calm(build(), 0.24)
    for build in (
        velvet_bench, vault_front, viaduct, train, bridge, quay, fountain, monument,
        saucer_tower, colossus, meridian_line, cypress, topiary, dome_foundation, dome_ribs, dome_finished, banner,
        confetti_cannon,
    ):
        yield build()
    for name, (seed, plan) in CITY.items():
        yield skyline(name, seed, plan)
    yield from meridian_wing.models()
    yield from meridian_site.models()


if __name__ == "__main__":
    export("meridian", triangles(list(models())))
