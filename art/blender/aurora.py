"""Aurora North: a polar outpost that became an airport. Insulated modules in signal orange and ice
white, riveted aluminium, birch plywood, frost on round windows, and a frozen fjord behind.

Walls are modules of four tiles, five high, with the room at +x, like those in airport.py.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bmesh  # noqa: E402
from forms import around, calm, disc, facets, hoop, pane, rock, rod, triangles, turned  # noqa: E402
from kit import DARK, GRAPHITE, WHITE, YELLOW, Model, export, line  # noqa: E402

ORANGE, ICE, ALU = "f2601c", "e6eff4", "b9c2c9"
SNOW, FROST, DEEP_ICE = "f4f9fd", "cfeaf6", "6fb9dc"
BIRCH, BIRCH_DARK = "dcb987", "a9794a"
NAVY, NIGHT = "1c3550", "0c1f38"
HIDE, HIDE_PALE = "8b6b4e", "d8c7ac"
GLASS = "0d1a26"
AURORA_GREEN, AURORA_TEAL, AURORA_VIOLET = "4dffa0", "3fd6e8", "a46bff"
AMBER = "ffb14a"


def rivets(m, x, z, start, end, step, color="8f999f"):
    y = start
    while y <= end + 1e-6:
        m.tube((x, y, z), (x + 0.018, y, z), 0.022, color, "metal", 4)
        y += step


def shell(kind, pads=(0, 1)):
    """One module of the station from inside: orange ribs, padded lining, aluminium to the hip."""
    m = Model(f"wall_{kind}")
    rng = random.Random(kind)
    m.box((-0.1, 0, 2.5), (0.2, 4.0, 5.0), "c4d0d6", "cloth", 0)
    m.box((0.02, 0, 0.66), (0.06, 3.5, 1.0), ALU, "metal", 0.01)
    for z in (0.26, 1.08):
        rivets(m, 0.045, z, -1.5, 1.5, 0.6)
    for y in (-0.58, 0.58):
        m.box((0.052, y, 0.66), (0.012, 0.03, 0.98), "8f999f", "metal", 0)
    m.box((0.05, 0, 0.09), (0.12, 4.0, 0.18), GRAPHITE, "rubber", 0.02)
    m.box((0.07, 0, 1.24), (0.16, 3.5, 0.12), BIRCH, "wood", 0.02)
    for row in pads:
        for step in range(3):
            shade = ICE if (row + step) % 2 else "d3e0e7"
            m.box((0.05, -1.15 + step * 1.15, 2.06 + row * 1.5), (0.14, 1.11, 1.46), shade, "cloth", 0.07)
    # The ribs that hold the module together, bolted to the next one.
    for y in (-1.86, 1.86):
        m.box((0.11, y, 1.85), (0.24, 0.3, 3.7), ALU, "metal", 0.05)
        m.box((0.11, y, 4.35), (0.26, 0.32, 1.3), ORANGE, "paint", 0.05)
        m.box((0.235, y, 1.9), (0.012, 0.1, 3.0), WHITE, "paint", 0)
        for z in (0.6, 3.6):
            m.tube((0.22, y * 0.965 - math.copysign(0.03, y), z), (0.26, y * 0.965 - math.copysign(0.03, y), z), 0.035, "8f999f", "metal", 6)
        m.at(0.1, math.copysign(1.5, y), 4.4, 0, 0, math.copysign(45, -y))
        m.box((0, 0, 0), (0.18, 0.2, 0.86), ORANGE, "paint", 0)
        m.at()
    m.box((0.12, 0, 4.7), (0.28, 4.0, 0.36), ORANGE, "paint", 0.05)
    m.box((0.265, 0, 4.7), (0.012, 4.0, 0.08), WHITE, "paint", 0)
    # Snow has blown over the edge, and it drips where the warm air comes out.
    y = -2.0
    while y < 1.9:
        wide = min(rng.uniform(0.5, 1.1), 2.0 - y)
        m.box((0.1, y + wide / 2, 4.93), (rng.uniform(0.34, 0.5), wide + 0.03, rng.uniform(0.14, 0.24)), SNOW, "cloth", 0.06)
        y += wide
    for step in range(8):
        y = -1.6 + step * 0.46 + rng.uniform(-0.12, 0.12)
        m.tube((0.3, y, 4.88), (0.3, y, 4.88 - rng.uniform(0.2, 0.62)), 0.035, FROST, "shell", 4, 0.004)
    return m


def aurora_view(m, y, z, radius, rng):
    """The night outside, seen through a round window."""
    disc(m, (0.1, y, z), radius, 0.03, NIGHT, "shell", 20)
    for step in range(11):
        at = (step - 5) / 5.6 * radius
        reach = math.sqrt(max(radius**2 - at**2, 0.0)) * 0.96
        foot = -0.42 * radius + 0.28 * radius * math.sin(step * 0.9)
        foot = max(foot, -reach)
        high = min(foot + radius * rng.uniform(0.5, 0.8), reach)
        wide = radius * 0.17
        pane(m, (0.134, y + at, z + (foot + high) / 2), (wide, high - foot), AURORA_GREEN if step % 3 else AURORA_TEAL, "lamp")
        if reach - high > 0.06:
            pane(m, (0.134, y + at, z + (high + min(high + radius * 0.4, reach)) / 2), (wide, min(radius * 0.4, reach - high)), "7a52d8", "lamp")
    # Hills and snow below.
    points = [(math.cos(math.radians(a)) * radius * 0.98, math.sin(math.radians(a)) * radius * 0.98) for a in range(208, 333, 12)]
    m.face([(0.138, y + a, z + b) for a, b in points], "b9d6ea", "paint")


def porthole(m, y, z, radius, rng):
    hoop(m, (0.12, y, z), radius + 0.12, 0.13, ORANGE, "paint", "x", 18 if radius > 0.7 else 14, 5 if radius > 0.7 else 4)
    hoop(m, (0.19, y, z), radius + 0.0, 0.05, ALU, "metal", "x", 18 if radius > 0.7 else 14, 3)
    aurora_view(m, y, z, radius, rng)
    for angle, a, b in around((y, z), radius + 0.13, 6, 30, 390):
        m.tube((0.22, a, b), (0.28, a, b), 0.04, "8f999f", "metal", 6)
    # Frost grows in from the rim, thickest at the foot.
    count = 9 if radius > 0.7 else 6
    for step in range(count):
        angle = math.radians(202 + step * 136 / (count - 1))
        size = rng.uniform(0.1, 0.2) * radius
        a, b = y + math.cos(angle) * (radius - size * 0.4), z + math.sin(angle) * (radius - size * 0.4)
        m.at(0.0, a, b, 0, 0, rng.uniform(0, 90))
        m.box((0.15, 0, 0), (0.02, size * 1.7, size), SNOW if step % 2 else FROST, "shell", 0)
        m.at()


def parka(m, y, z, color, trim):
    """An expedition suit on its hook, hood up."""
    m.box((0.24, y, z), (0.2, 0.44, 0.72), color, "cloth", 0.09)
    m.box((0.24, y, z - 0.66), (0.17, 0.4, 0.7), GRAPHITE if color == ORANGE else color, "cloth", 0.06)
    for side in (-1, 1):
        m.at(0.24, y + side * 0.27, z - 0.05, 0, 0, side * 9)
        m.box((0, 0, 0), (0.17, 0.16, 0.74), color, "cloth", 0.06)
        m.at()
        m.box((0.24, y + side * 0.32, z - 0.45), (0.16, 0.16, 0.16), DARK, "cloth", 0)
        m.box((0.24, y + side * 0.1, z - 1.12), (0.26, 0.17, 0.24), DARK, "rubber", 0)
    m.ball((0.26, y, z + 0.46), (0.32, 0.36, 0.34), color, "cloth", 7)
    m.ball((0.33, y, z + 0.46), (0.24, 0.27, 0.25), trim, "cloth", 6)
    m.box((0.345, y, z), (0.012, 0.44, 0.09), "f6f8c8", "paint", 0)


def valve(m, x, y, z, color, radius=0.13):
    m.tube((x - 0.1, y, z), (x + 0.02, y, z), 0.025, "8f999f", "metal", 6)
    hoop(m, (x + 0.02, y, z), radius, 0.024, color, "paint", "x", 12, 5)
    for turn in (0, 90):
        m.at(x + 0.02, y, z, 0, 0, turn)
        m.box((0, 0, 0), (0.02, 0.03, radius * 2), color, "paint", 0)
        m.at()


def gauge(m, x, y, z, radius, color, angle):
    m.tube((x - 0.06, y, z), (x, y, z), radius * 1.18, "8f999f", "metal", 16)
    disc(m, (x, y, z), radius, 0.012, color, "lamp", 16)
    m.at(x + 0.018, y, z, 0, 0, angle)
    m.box((0, 0, radius * 0.4), (0.006, radius * 0.16, radius * 0.95), "8c1f12", "paint", 0)
    m.at()


def wall(kind):
    rng = random.Random(kind + "2")
    m = shell(kind, {"bunk": (), "map": (), "greens": (), "hides": (), "gear": (), "radio": (1,), "heating": (0,), "hatch": (1,)}.get(kind, (0, 1)))
    if kind == "porthole":
        porthole(m, 0, 3.0, 0.98, rng)
        for y in (-1.45, 1.45):
            m.box((0.17, y, 2.0), (0.12, 0.2, 0.34), GRAPHITE, "paint", 0.03)
            m.box((0.235, y, 2.0), (0.02, 0.12, 0.24), AMBER, "lamp", 0)
    elif kind == "twins":
        for y in (-0.8, 0.8):
            porthole(m, y, 3.12, 0.56, rng)
        m.box((0.24, 0, 2.08), (0.34, 2.9, 0.08), BIRCH, "wood", 0.02)
        for y, high, color in ((-1.2, 0.3, "d8343c"), (-0.95, 0.24, "2f7da8"), (-0.72, 0.34, ICE), (0.55, 0.26, ORANGE), (0.82, 0.32, "3f8f6a"), (1.1, 0.22, YELLOW)):
            m.tube((0.24, y, 2.12), (0.24, y, 2.12 + high), 0.085, color, "shell", 6)
        m.ball((0.24, 0, 2.27), (0.3, 0.3, 0.3), FROST, "shell", 6)
    elif kind == "gear":
        for step in range(5):
            m.box((0.04, -1.4 + step * 0.7, 2.86), (0.08, 0.68, 3.08), BIRCH if step % 2 else "cfa873", "wood", 0)
        m.box((0.13, 0, 3.94), (0.14, 3.3, 0.16), BIRCH_DARK, "wood", 0)
        for index, (color, trim) in enumerate(((ORANGE, HIDE_PALE), ("2a6ea6", HIDE_PALE), (YELLOW, HIDE_PALE), ("d8343c", WHITE))):
            parka(m, -1.2 + index * 0.8, 3.12, color, trim)
        m.box((0.2, 0, 4.12), (0.3, 3.2, 0.06), BIRCH, "wood", 0)
        for step in range(4):
            m.ball((0.22, -1.2 + step * 0.8, 4.24), (0.32, 0.32, 0.28), (ORANGE, ICE)[step % 2], "shell", 4)
    elif kind == "heating":
        # Hot water from the well: thick pipes, silver wrapping, everything has a wheel.
        for z, radius, color in ((4.05, 0.19, ALU), (3.55, 0.19, ALU), (3.14, 0.1, "d8343c")):
            m.tube((0.3, -2.0, z), (0.3, 2.0, z), radius, color, "metal", 10)
            for y in (-1.4, 0.0, 1.4):
                m.tube((0.3, y - 0.05, z), (0.3, y + 0.05, z), radius * 1.2, ORANGE if radius > 0.15 else GRAPHITE, "paint", 8)
        for y in (-1.05, 0.0, 1.05):
            rod(m, [(0.3, y, 3.14), (0.3, y, 1.75), (0.12, y, 1.75)], 0.07, "d8343c", "metal", 6)
            valve(m, 0.44, y, 2.45, YELLOW, 0.17)
        for y, angle in ((-0.52, 50), (0.52, -35)):
            gauge(m, 0.28, y, 2.3, 0.24, "ffd98a", angle)
    elif kind == "radio":
        m.box((0.3, 0, 1.36), (0.6, 3.3, 0.1), BIRCH, "wood", 0.02)
        for y in (-1.5, 1.5):
            m.box((0.3, y, 0.68), (0.5, 0.1, 1.3), BIRCH_DARK, "wood", 0.02)
        for y, wide, high, color in ((-1.15, 0.8, 0.9, "3c4d55"), (-0.28, 0.8, 1.15, "4b5d66"), (0.6, 0.8, 0.8, "3c4d55"), (1.3, 0.5, 1.0, ORANGE)):
            m.box((0.24, y, 1.41 + high / 2), (0.4, wide, high), color, "paint", 0)
            m.box((0.447, y, 1.41 + high * 0.68), (0.012, wide * 0.74, high * 0.36), "4dffa0" if wide > 0.6 else AMBER, "screen", 0)
            for step in range(4):
                m.tube((0.44, y - wide * 0.3 + step * wide * 0.2, 1.41 + high * 0.25), (0.48, y - wide * 0.3 + step * wide * 0.2, 1.41 + high * 0.25), 0.04, (WHITE, YELLOW, "d8343c", WHITE)[step], "paint", 5)
        # The horizon as the radio sees it.
        disc(m, (0.13, 0, 3.4), 0.74, 0.03, NAVY, "paint", 28)
        for radius in (0.25, 0.48, 0.7):
            hoop(m, (0.165, 0, 3.4), radius, 0.016, AURORA_GREEN, "lamp", "x", 18, 3)
        m.at(0.17, 0, 3.4, 0, 0, -38)
        m.box((0, 0, 0.36), (0.012, 0.04, 0.7), AURORA_GREEN, "lamp", 0)
        m.at()
        for y, z in ((0.3, 3.7), (-0.4, 3.2), (0.15, 2.95)):
            m.tube((0.165, y, z), (0.19, y, z), 0.05, AMBER, "lamp", 7)
        m.tube((0.42, 0.2, 1.42), (0.42, 0.2, 1.82), 0.025, GRAPHITE, "metal", 6)
        m.ball((0.42, 0.2, 1.88), (0.12, 0.12, 0.16), "8f999f", "metal", 7)
    elif kind == "hides":
        for step in range(5):
            m.box((0.03, -1.4 + step * 0.7, 2.86), (0.08, 0.68, 3.08), BIRCH if step % 2 else "cfa873", "wood", 0.012)
        # A reindeer hide, stretched on the plywood.
        shape = [(0, 1.1), (0.24, 0.98), (0.3, 0.72), (0.86, 0.86), (0.98, 0.6), (0.62, 0.4), (0.58, -0.35), (0.92, -0.66), (0.8, -0.92), (0.4, -0.72), (0.14, -0.86), (0, -1.14)]
        outline = shape + [(-y, z) for y, z in reversed(shape[1:-1])]
        for scale, depth, color in ((1.08, 0.1, HIDE_PALE), (0.92, 0.125, HIDE), (0.5, 0.14, "6e523a")):
            m.sweep([(y * scale, 2.72 + z * scale) for y, z in outline], line((0.05, 0, 0), (depth, 0, 0)), color, "cloth")
        for side in (-1, 1):
            rod(m, [(0.12, side * 0.08, 3.86), (0.26, side * 0.44, 4.02), (0.24, side * 0.7, 4.42)], 0.045, HIDE_PALE, "cloth", 6)
            m.tube((0.24, side * 0.5, 4.1), (0.36, side * 0.44, 4.44), 0.04, HIDE_PALE, "cloth", 6, 0.015)
            m.at(0.14, side * 1.32, 2.6, 0, 0, side * 14)
            for ring in range(10):
                a, b = math.tau * ring / 10, math.tau * (ring + 1) / 10
                m.tube((0, math.cos(a) * 0.2, math.sin(a) * 0.52), (0, math.cos(b) * 0.2, math.sin(b) * 0.52), 0.032, BIRCH_DARK, "wood", 4)
            for step in range(5):
                m.box((0, 0, -0.32 + step * 0.16), (0.012, 0.34, 0.03), HIDE_PALE, "cloth", 0)
            m.at()
    elif kind == "hatch":
        # The way out into the cold: a lock like on a ship.
        m.box((0.1, 0, 1.75), (0.2, 2.3, 3.3), GRAPHITE, "paint", 0.16, 2)
        m.box((0.14, 0, 1.75), (0.22, 2.0, 3.0), YELLOW, "hazard", 0.14, 2)
        m.box((0.2, 0, 1.75), (0.2, 1.66, 2.66), ORANGE, "paint", 0.18, 2)
        for z in (0.9, 1.75, 2.6):
            m.box((0.32, -0.86, z), (0.1, 0.3, 0.2), "8f999f", "metal", 0.02)
        hoop(m, (0.4, 0, 1.45), 0.36, 0.045, ALU, "metal", "x", 20, 6)
        for turn in range(3):
            m.at(0.4, 0, 1.45, 0, 0, turn * 60)
            m.box((0, 0, 0), (0.04, 0.05, 0.72), ALU, "metal", 0)
            m.at()
        m.tube((0.28, 0, 1.45), (0.44, 0, 1.45), 0.08, ALU, "metal", 10)
        disc(m, (0.29, 0, 2.42), 0.3, 0.04, ALU, "metal", 20)
        disc(m, (0.33, 0, 2.42), 0.23, 0.01, "8fe9ff", "lamp", 20)
        m.box((0.14, 0, 3.76), (0.16, 1.5, 0.42), GRAPHITE, "paint", 0.04)
        m.box((0.225, 0, 3.76), (0.012, 1.3, 0.26), AURORA_GREEN, "lamp", 0)
        for y in (-1.38, 1.38):
            m.tube((0.2, y, 2.95), (0.2, y, 3.2), 0.12, "ff3b22", "lamp", 10, 0.09)
            m.tube((0.2, y, 2.86), (0.2, y, 2.96), 0.15, GRAPHITE, "paint", 10)
    elif kind == "greens":
        # Lettuce for the whole crew under violet and green light.
        m.box((0.04, 0, 2.86), (0.08, 3.5, 3.1), NAVY, "paint", 0.02)
        for row in range(3):
            z = 1.62 + row * 0.98
            m.box((0.27, 0, z), (0.44, 3.3, 0.16), WHITE, "paint", 0.04)
            m.box((0.27, 0, z + 0.84), (0.36, 3.2, 0.05), GRAPHITE, "paint", 0)
            m.box((0.27, 0, z + 0.805), (0.26, 3.1, 0.03), ("ff7ae0", "8dff9a", "ff7ae0")[row], "lamp", 0)
            for step in range(8):
                y = -1.42 + step * 0.405
                shade = ("3f9a4f", "63b84e", "2f7f4a", "8ccf58")[(step * 3 + row) % 4]
                size = rng.uniform(0.3, 0.42)
                m.ball((0.3, y, z + 0.16), (0.36, 0.36, size), shade, "cloth", 5)
                m.at(0.34, y, z + 0.3, step * 70, 28)
                m.box((0, 0, 0.08), (0.04, 0.16, 0.24), shade, "cloth", 0)
                m.at()
                if row == 1 and step % 2:
                    m.ball((0.46, y + 0.1, z + 0.2), (0.12, 0.12, 0.12), "e5342c", "shell", 4)
        for y in (-1.66, 1.66):
            m.box((0.27, y, 2.8), (0.42, 0.06, 2.6), ALU, "metal", 0.01)
    elif kind == "bunk":
        # Two berths in plywood with a hide and a reading lamp each.
        m.box((0.02, 0, 2.86), (0.06, 3.5, 3.1), BIRCH_DARK, "wood", 0)
        for z, quilt in ((1.42, "d8343c"), (2.86, "2a6ea6")):
            m.box((0.34, 0, z), (0.66, 3.4, 0.14), BIRCH, "wood", 0.03)
            m.box((0.36, 0.1, z + 0.17), (0.56, 2.9, 0.2), ICE, "cloth", 0.07)
            m.box((0.38, 0.55, z + 0.24), (0.6, 2.0, 0.17), quilt, "cloth", 0.07)
            m.box((0.39, -0.3, z + 0.27), (0.61, 0.34, 0.17), HIDE_PALE, "cloth", 0.07)
            m.box((0.32, -1.2, z + 0.32), (0.4, 0.56, 0.18), WHITE, "cloth", 0.08)
            m.box((0.66, 0.4, z + 0.12), (0.05, 2.4, 0.26), BIRCH, "wood", 0.02)
            m.tube((0.12, -1.3, z + 0.98), (0.2, -1.3, z + 0.98), 0.11, AMBER, "lamp", 12)
        for y in (-1.68, 1.68):
            m.box((0.34, y, 2.75), (0.66, 0.1, 2.9), BIRCH, "wood", 0.03)
        for step in range(5):
            m.box((0.72, 1.36, 1.5 + step * 0.3), (0.05, 0.42, 0.06), BIRCH_DARK, "wood", 0.01)
    elif kind == "map":
        # The world from above: the pole is in the middle, and all lines lead here.
        m.box((0.03, 0, 2.86), (0.08, 3.5, 3.08), NAVY, "paint", 0.02)
        for radius in (0.42, 0.82, 1.22):
            hoop(m, (0.08, 0, 2.86), radius, 0.02, "7fb8d8", "paint", "x", 22, 3)
        for turn in range(6):
            m.at(0.075, 0, 2.86, 0, 0, turn * 30)
            m.box((0, 0, 0), (0.012, 0.018, 2.56), "4a7f9f", "paint", 0)
            m.at()
        lands = (((0.62, 0.8), (1.05, 0.5), 30), ((-0.75, 0.62), (1.1, 0.42), -35), ((0.95, -0.3), (0.5, 0.75), 10), ((-0.35, -0.95), (1.0, 0.36), 12), ((-1.08, -0.2), (0.34, 0.6), 0), ((0.3, -0.42), (0.4, 0.26), 40))
        for (y, z), (wide, high), turn in lands:
            m.at(0.09, y, 2.86 + z, 0, 0, turn)
            m.sweep([(math.cos(math.tau * s / 9) * wide / 2 * rng.uniform(0.75, 1.1), math.sin(math.tau * s / 9) * high / 2 * rng.uniform(0.75, 1.1)) for s in range(9)], line((-0.02, 0, 0), (0.012, 0, 0)), ICE, "paint")
            m.at()
        for y, z in ((0.7, 0.9), (-0.9, 0.7), (1.0, -0.4), (-0.4, -1.0)):
            m.at(0.115, y / 2, 2.86 + z / 2, 0, 0, -math.degrees(math.atan2(y, z)))
            m.box((0, 0, 0), (0.012, 0.03, math.hypot(y, z)), ORANGE, "lamp", 0)
            m.at()
            m.tube((0.1, y, 2.86 + z), (0.16, y, 2.86 + z), 0.07, ORANGE, "lamp", 9)
        m.tube((0.1, 0, 2.86), (0.2, 0, 2.86), 0.13, AURORA_GREEN, "lamp", 12)
        for y in (-1.66, 1.66):
            m.box((0.09, y, 2.86), (0.1, 0.12, 3.08), BIRCH, "wood", 0.02)
    return m


def pillar():
    """A leg of the station: a hydraulic stilt that lifts it out of the snow."""
    m = Model("pillar")
    m.box((0, 0, 0.1), (0.88, 0.88, 0.2), GRAPHITE, "paint", 0.05)
    m.box((0, 0, 0.21), (0.7, 0.7, 0.06), YELLOW, "hazard", 0.01)
    m.tube((0, 0, 0.2), (0, 0, 1.5), 0.3, ORANGE, "paint", 14, bevel=0.03)
    m.tube((0, 0, 0.85), (0, 0, 1.0), 0.312, WHITE, "paint", 14)
    m.tube((0, 0, 1.5), (0, 0, 1.62), 0.35, GRAPHITE, "paint", 14)
    m.tube((0, 0, 1.6), (0, 0, 2.7), 0.2, ALU, "metal", 14)
    for turn in range(4):
        a = math.radians(turn * 90 + 45)
        m.tube((math.cos(a) * 0.36, math.sin(a) * 0.36, 1.2), (math.cos(a) * 0.3, math.sin(a) * 0.3, 2.75), 0.045, "8f999f", "metal", 6)
    m.tube((0, 0, 2.7), (0, 0, 3.0), 0.24, ORANGE, "paint", 14, 0.42)
    m.box((0, 0, 3.06), (0.9, 0.9, 0.12), ORANGE, "paint", 0.03)
    m.box((0, 0, 3.125), (0.74, 0.74, 0.012), WHITE, "paint", 0)
    m.tube((0, 0, 3.125), (0, 0, 3.14), 0.26, ORANGE, "paint", 18)
    m.tube((0.29, 0, 0.62), (0.34, 0, 0.62), 0.1, "ffd98a", "lamp", 10)
    return m


def lamp():
    """The lamp of an expedition: an orange shade in a cage of wire."""
    m = Model("lamp")
    m.tube((0, 0, 0.3), (0, 0, 1.6), 0.014, DARK, "rubber", 5)
    turned(m, (0, 0, 0), [(0.0, 0.34), (0.12, 0.33), (0.2, 0.24), (0.4, 0.08), (0.5, -0.04)], ORANGE, "paint", 18)
    m.tube((0, 0, 0.27), (0, 0, 0.36), 0.13, ALU, "metal", 12)
    hoop(m, (0, 0, -0.03), 0.49, 0.03, WHITE, "paint", "z", 18, 5)
    m.tube((0, 0, -0.06), (0, 0, 0.0), 0.4, "ffd9a0", "lamp", 18)
    return m


# What stands around


def husky_at(m, x, y, z, coat, turn=0, lying=False):
    m.at(x, y, z, turn)
    base = 0.16 if lying else 0.36
    m.ball((0, 0, base), (0.56, 0.26, 0.27), coat, "cloth", 7)
    m.ball((0.12, 0, base - 0.05), (0.34, 0.23, 0.24), WHITE, "cloth", 6)
    m.ball((0.32, 0, base + 0.17), (0.24, 0.21, 0.21), coat, "cloth", 7)
    m.box((0.44, 0, base + 0.12), (0.14, 0.1, 0.09), WHITE, "cloth", 0)
    m.box((0.515, 0, base + 0.14), (0.03, 0.05, 0.04), DARK, "rubber", 0)
    for side in (-1, 1):
        m.tube((0.29, side * 0.07, base + 0.24), (0.28, side * 0.08, base + 0.36), 0.045, coat, "cloth", 4, 0.004)
        if not lying:
            for leg in (-0.17, 0.17):
                m.box((leg, side * 0.08, 0.13), (0.07, 0.065, 0.28), WHITE, "cloth", 0)
        else:
            m.box((0.24, side * 0.09, 0.05), (0.24, 0.07, 0.07), WHITE, "cloth", 0.02)
    m.ball((-0.28, 0, base + 0.17), (0.17, 0.11, 0.22), coat, "cloth", 6)
    m.box((0.18, 0, base + 0.02), (0.05, 0.25, 0.26), "d8343c", "strap", 0)
    m.at()


def huskies():
    """Two of the team, off duty on a hide."""
    m = Model("huskies")
    m.tube((0, 0, 0), (0, 0, 0.04), 0.66, HIDE_PALE, "cloth", 11)
    m.tube((0, 0, 0.03), (0, 0, 0.055), 0.5, HIDE, "cloth", 9)
    husky_at(m, -0.05, 0.24, 0.05, "56616d", 15, True)
    husky_at(m, 0.02, -0.26, 0.05, "3a424c", 200)
    return m


def sled_at(m, x, y, z, turn=0):
    m.at(x, y, z, turn)
    for side in (-0.24, 0.24):
        m.box((0, side, 0.04), (1.7, 0.05, 0.05), BIRCH, "wood", 0.01)
        rod(m, [(0.85, side, 0.04), (1.08, side * 0.9, 0.16), (1.12, side * 0.6, 0.36)], 0.028, BIRCH, "wood", 6)
        for post in (-0.7, -0.2, 0.3, 0.75):
            m.box((post, side, 0.17), (0.04, 0.04, 0.24), BIRCH_DARK, "wood", 0)
        m.tube((-0.75, side, 0.28), (-0.95, side * 0.9, 0.98), 0.024, BIRCH, "wood", 6)
        m.tube((0.8, side, 0.3), (-0.8, side, 0.56), 0.02, BIRCH, "wood", 6)
    m.tube((-0.95, -0.22, 0.98), (-0.95, 0.22, 0.98), 0.026, BIRCH, "wood", 6)
    m.box((0, 0, 0.3), (1.6, 0.48, 0.04), BIRCH, "wood", 0.01)
    m.box((0.3, 0, 0.46), (0.7, 0.44, 0.28), "2a6ea6", "cloth", 0.09)
    m.box((-0.3, 0, 0.5), (0.5, 0.46, 0.36), ORANGE, "cloth", 0.1)
    m.box((0.02, 0, 0.66), (1.0, 0.36, 0.08), HIDE_PALE, "cloth", 0.03)
    for x in (-0.3, 0.3):
        m.box((x, 0, 0.5), (0.05, 0.5, 0.42), DARK, "strap", 0.03)
    m.at()


def dog_sled():
    m = Model("dog_sled")
    sled_at(m, 0, 0, 0)
    return m


def husky_team():
    """Six dogs, one sled, ready to go."""
    m = Model("husky_team")
    sled_at(m, -2.2, 0, 0)
    for pair, x in enumerate((-0.4, 0.55, 1.5)):
        for side in (-1, 1):
            husky_at(m, x, side * 0.26, 0, ("56616d", "3a424c", "8a6a4c", "6a747e", "444c56", "9aa3ab")[pair * 2 + (side > 0)], side * 5)
            m.tube((x, side * 0.2, 0.36), (x - 0.4, 0, 0.32), 0.012, "d8343c", "strap", 4)
    m.tube((-1.2, 0, 0.3), (1.4, 0, 0.32), 0.016, "d8343c", "strap", 5)
    return m


def snowmobile():
    m = Model("snowmobile")
    m.box((-0.3, 0, 0.22), (1.0, 0.34, 0.22), DARK, "rubber", 0.08, 2)
    m.box((0.1, 0, 0.42), (1.3, 0.4, 0.2), GRAPHITE, "paint", 0.05)
    m.box((0.42, 0, 0.56), (0.62, 0.5, 0.3), ORANGE, "paint", 0.11, 2)
    m.box((-0.32, 0, 0.6), (0.72, 0.3, 0.18), DARK, "strap", 0.06, 2)
    m.at(0.34, 0, 0.82, 0, -30)
    m.box((0, 0, 0), (0.03, 0.4, 0.28), "a9d6e8", "shell", 0.01)
    m.at()
    m.tube((0.14, -0.3, 0.84), (0.14, 0.3, 0.84), 0.022, DARK, "rubber", 6)
    m.box((0.735, 0, 0.58), (0.02, 0.26, 0.09), "fff2cc", "lamp", 0)
    for side in (-1, 1):
        m.box((0.62, side * 0.36, 0.06), (0.86, 0.13, 0.03), ORANGE, "paint", 0.01)
        m.at(1.09, side * 0.36, 0.11, 0, -40)
        m.box((0, 0, 0), (0.17, 0.13, 0.03), ORANGE, "paint", 0)
        m.at()
        m.tube((0.56, side * 0.36, 0.08), (0.5, side * 0.2, 0.42), 0.03, "8f999f", "metal", 6)
    m.box((-0.74, 0, 0.62), (0.26, 0.4, 0.24), "2a6ea6", "cloth", 0.06)
    return m


def cases():
    """Aluminium boxes that came by ship, strapped in orange."""
    m = Model("cases")
    for (x, y, z), (wide, deep, high), color in (((-0.24, -0.16, 0.2), (0.76, 0.52, 0.4), ALU), ((0.36, 0.24, 0.17), (0.5, 0.62, 0.34), ORANGE), ((-0.2, -0.14, 0.55), (0.6, 0.46, 0.3), ALU), ((-0.28, 0.38, 0.14), (0.5, 0.36, 0.28), NAVY)):
        m.box((x, y, z), (wide, deep, high), color, "metal" if color == ALU else "paint", 0.03)
        m.box((x, y, z + high * 0.22), (wide + 0.02, deep + 0.02, 0.03), "8f999f", "metal", 0)
        for side in (-0.25, 0.25):
            m.box((x + side * wide, y, z), (0.05, deep + 0.03, high + 0.02), "d8343c" if color == ORANGE else ORANGE, "strap", 0.01)
    return m


def drums():
    m = Model("drums")
    for x, y, color in ((-0.28, -0.24, ORANGE), (0.3, -0.18, ORANGE), (0.02, 0.3, "2a6ea6")):
        m.tube((x, y, 0), (x, y, 0.8), 0.27, color, "paint", 14, bevel=0.02)
        for z in (0.26, 0.54):
            m.tube((x, y, z - 0.02), (x, y, z + 0.02), 0.284, color, "paint", 14)
        m.tube((x, y, 0.36), (x, y, 0.46), 0.274, WHITE, "paint", 14)
        m.tube((x + 0.1, y, 0.8), (x + 0.1, y, 0.84), 0.045, ALU, "metal", 7)
    m.ball((0.3, -0.18, 0.8), (0.44, 0.44, 0.13), SNOW, "cloth", 8)
    return m


def ice_cores():
    """Ice from deep down, a hundred thousand years in a rack."""
    m = Model("ice_cores")
    for x in (-0.5, 0.5):
        for y in (-0.26, 0.26):
            m.box((x, y, 0.5), (0.07, 0.07, 1.0), ALU, "metal", 0.01)
    for row in range(3):
        z = 0.2 + row * 0.32
        m.box((0, 0, z - 0.1), (1.06, 0.6, 0.04), ORANGE, "paint", 0.01)
        for step in range(3):
            y = -0.19 + step * 0.19
            m.tube((-0.52, y, z), (0.52, y, z), 0.085, (DEEP_ICE, FROST, "9cd3ec")[(row + step) % 3], "shell", 10)
            m.tube((-0.1 + step * 0.12, y, z), (0.02 + step * 0.12, y, z), 0.088, "5d93b4", "shell", 10)
    return m


def tent():
    """A tunnel for two, pegged down, half buried by the last storm."""
    m = Model("tent")
    ribs = ((-0.95, 0.42, 0.34), (-0.5, 0.6, 0.62), (0.1, 0.66, 0.74), (0.6, 0.56, 0.6))
    steps = 8
    for index, ((x0, w0, h0), (x1, w1, h1)) in enumerate(zip(ribs, ribs[1:])):
        for step in range(steps):
            a, b = math.pi * step / steps, math.pi * (step + 1) / steps
            corners = [(x0, math.cos(a) * w0, math.sin(a) * h0), (x1, math.cos(a) * w1, math.sin(a) * h1), (x1, math.cos(b) * w1, math.sin(b) * h1), (x0, math.cos(b) * w0, math.sin(b) * h0)]
            m.face(corners, (ORANGE, "d94a12", ORANGE)[index] if 1 < step < 6 else "c9420f", "cloth")
    for x, wide, high in ribs:
        for step in range(steps):
            a, b = math.pi * step / steps, math.pi * (step + 1) / steps
            m.tube((x, math.cos(a) * wide * 1.02, math.sin(a) * high * 1.02), (x, math.cos(b) * wide * 1.02, math.sin(b) * high * 1.02), 0.018, YELLOW, "paint", 4)
    for x, wide, high, out in ((-0.95, 0.42, 0.34, -1), (0.6, 0.56, 0.6, 1)):
        points = [(x, math.cos(math.pi * s / steps) * wide, math.sin(math.pi * s / steps) * high) for s in range(steps + 1)]
        m.face(points if out > 0 else points[::-1], "a8380c", "cloth")
    points = [(0.61, math.cos(math.pi * s / 8) * 0.32, math.sin(math.pi * s / 8) * 0.44) for s in range(9)]
    m.face(points, AMBER, "lamp")
    for x, y, long in ((-0.5, 0.62, 1.1), (0.3, -0.7, 1.3), (-1.0, 0.0, 0.7)):
        m.ball((x, y, 0), (long, 0.42, 0.3), SNOW, "cloth", 8)
    return m


def stove():
    m = Model("stove")
    m.box((0, 0, 0.03), (0.86, 0.86, 0.06), ALU, "metal", 0.01)
    for x in (-0.22, 0.22):
        for y in (-0.18, 0.18):
            m.box((x, y, 0.12), (0.06, 0.06, 0.16), DARK, "metal", 0)
    m.box((0, 0, 0.46), (0.62, 0.52, 0.54), "2a2d33", "paint", 0.05, 2)
    m.box((0.02, 0, 0.75), (0.7, 0.58, 0.06), DARK, "metal", 0.015)
    m.box((0.315, 0, 0.46), (0.02, 0.34, 0.26), "ff8a3a", "lamp", 0)
    for step in range(4):
        m.box((0.33, -0.12 + step * 0.08, 0.46), (0.02, 0.02, 0.28), DARK, "metal", 0)
    rod(m, [(-0.16, 0, 0.76), (-0.16, 0, 1.75), (-0.42, 0, 1.95)], 0.075, "2a2d33", "metal", 9)
    turned(m, (0.14, 0.06, 0.78), [(0.13, 0.0), (0.15, 0.08), (0.08, 0.2), (0.0, 0.22)], "d8343c", "shell", 10)
    return m


def planter():
    """A box of the greenhouse that was allowed into the warm."""
    m = Model("planter")
    m.box((0, 0, 0.2), (0.6, 0.6, 0.36), WHITE, "paint", 0.06, 2)
    m.box((0, 0, 0.12), (0.62, 0.62, 0.08), ORANGE, "paint", 0.02)
    m.box((0, 0, 0.385), (0.5, 0.5, 0.02), "4a382a", "cloth", 0)
    rng = random.Random(8)
    for step in range(11):
        turn, lean = step * 137.5, 14 + step * 4.4
        m.at(0, 0, 0.38, turn, lean)
        high = rng.uniform(0.45, 0.85)
        m.box((0, 0, high / 2), (0.03, 0.17, high), ("3f9a4f", "63b84e", "2f7f4a")[step % 3], "cloth", 0.01)
        m.at()
    m.tube((0.0, 0.0, 0.4), (0, 0, 1.3), 0.018, ALU, "metal", 5)
    m.tube((0, 0, 1.28), (0, 0, 1.33), 0.3, WHITE, "paint", 14, 0.12)
    m.tube((0, 0, 1.262), (0, 0, 1.28), 0.26, "c8ff9a", "lamp", 14)
    return m


def hide_bench():
    m = Model("hide_bench")
    for y in (-0.7, 0.7):
        for side in (-1, 1):
            m.at(0, y, 0.15, 0, side * 28)
            m.box((0, 0, 0), (0.07, 0.09, 0.44), BIRCH_DARK, "wood", 0.012)
            m.at()
    m.box((0, 0, 0.3), (0.46, 1.8, 0.07), BIRCH, "wood", 0.02)
    m.box((0, 0.1, 0.36), (0.5, 1.15, 0.08), HIDE_PALE, "cloth", 0.035)
    m.box((0, 0.1, 0.395), (0.36, 0.8, 0.03), HIDE, "cloth", 0.012)
    m.box((-0.24, 0, 0.6), (0.05, 1.8, 0.24), BIRCH, "wood", 0.02)
    for y in (-0.7, 0.7):
        m.box((-0.24, y, 0.42), (0.05, 0.08, 0.4), BIRCH_DARK, "wood", 0.01)
    return m


def module_front():
    """Two tiles of terminal front: a round window in a white hull, on stilts."""
    m = Model("module_front")
    m.sweep([(-1.0, 0.42), (-1.0, 2.46), (-0.86, 2.62), (0.86, 2.62), (1.0, 2.46), (1.0, 0.42), (0.86, 0.3), (-0.86, 0.3)], line((-0.14, 0, 0), (0.14, 0, 0)), ICE, "paint")
    m.box((0, 0, 2.7), (0.44, 2.0, 0.2), ORANGE, "paint", 0.05)
    m.box((0.0, 0, 2.84), (0.5, 2.0, 0.14), SNOW, "cloth", 0.05)
    m.box((0, 0, 0.36), (0.36, 2.0, 0.14), ORANGE, "paint", 0.03)
    for side in (-1, 1):
        hoop(m, (side * 0.15, 0, 1.52), 0.7, 0.09, ORANGE, "paint", "x", 20, 5)
        m.tube((side * 0.13, 0, 1.52), (side * 0.16, 0, 1.52), 0.66, "79b4d2", "window", 20)
        m.box((side * 0.17, 0, 1.52), (0.03, 0.05, 1.3), ALU, "metal", 0)
        m.box((side * 0.17, 0, 1.52), (0.03, 1.3, 0.05), ALU, "metal", 0)
    m.box((0, 0.98, 1.5), (0.4, 0.12, 2.5), ALU, "metal", 0.02)
    for y in (-0.6, 0.6):
        m.tube((0, y, 0), (0, y, 0.32), 0.07, GRAPHITE, "paint", 7)
    return m


# Outside


def well():
    """A pump house over hot water, a kilometre down. The view adds the steam over the pipe."""
    m = Model("well")
    m.box((0, 0, 0.12), (4.2, 3.4, 0.24), "8b959c", "cloth", 0.04)
    m.box((-1.0, 0.5, 1.15), (1.9, 2.0, 1.9), ORANGE, "paint", 0.1, 2)
    m.box((-1.0, 0.5, 2.18), (2.1, 2.2, 0.16), ALU, "metal", 0.04)
    m.box((-1.0, 0.5, 2.3), (1.9, 2.0, 0.18), SNOW, "cloth", 0.08)
    m.box((-0.04, 0.5, 1.0), (0.05, 0.8, 1.5), WHITE, "paint", 0.03)
    disc(m, (-0.02, 0.5, 1.36), 0.22, 0.03, "ffd98a", "window", 14)
    for x in (-1.5, -0.6):
        pane(m, (x, -0.512, 1.4), (0.6, 0.5), GLASS, "window", "right")
    # The head of the well: flanges, crossing pipes and wheels on all sides.
    m.tube((1.1, 0, 0.2), (1.1, 0, 2.5), 0.24, ALU, "metal", 14)
    for z in (0.55, 1.1, 1.65, 2.2):
        m.tube((1.1, 0, z), (1.1, 0, z + 0.1), 0.4, "d8343c", "paint", 14)
    m.tube((1.1, 0, 2.5), (1.1, 0, 3.3), 0.3, ALU, "metal", 14, 0.42)
    m.tube((1.1, 0, 3.28), (1.1, 0, 3.32), 0.36, "ffd98a", "lamp", 14)
    for y, z in ((-1, 0.88), (1, 1.42)):
        rod(m, [(1.1, 0, z), (1.1, y * 1.25, z), (1.1, y * 1.25, 0.25)], 0.14, ALU, "metal", 9)
        m.tube((1.1, y * 0.62, z - 0.02), (1.1, y * 0.74, z - 0.02), 0.24, ORANGE, "paint", 12)
    rod(m, [(1.1, 0, 1.42), (-0.1, -0.9, 1.42), (-0.1, -0.9, 0.3)], 0.12, "d8343c", "metal", 8)
    for x, y, z, color in ((1.52, 0, 1.42, YELLOW), (1.52, 0, 0.88, YELLOW), (1.3, -1.25, 0.6, "2a6ea6")):
        valve(m, x, y, z, color, 0.26)
    # Gauges as large as plates, to be read from the snow plough.
    m.box((1.3, -1.45, 1.3), (0.14, 1.5, 0.8), GRAPHITE, "paint", 0.04)
    for y, angle, color in ((-1.0, 40, "7dffb0"), (-1.48, -20, "ffd98a"), (-1.94, 70, "ff9a5a")):
        gauge(m, 1.44, y, 1.32, 0.19, color, angle)
    for x, y in ((-1.9, -1.4), (1.9, 1.5), (1.9, -1.55), (-1.9, 1.55)):
        m.ball((x, y, 0.22), (0.9, 0.7, 0.4), SNOW, "cloth", 8)
    return m


def batteries():
    """What the wind of the night gave, kept for the noon rush: cells in rows, and a mill that turns for them."""
    m = Model("batteries")
    m.box((0, 0, 0.1), (5.2, 3.6, 0.2), "8b959c", "cloth", 0.04)
    for row, y in enumerate((0.95, -0.55)):
        for step in range(4):
            x = -1.95 + step * 1.0
            m.box((x, y, 0.95), (0.84, 0.9, 1.5), WHITE if (row + step) % 2 else ORANGE, "paint", 0.06, 2)
            m.box((x, y, 1.76), (0.86, 0.92, 0.14), SNOW, "cloth", 0.06)
            for level in range(4):
                lit = level < 3 or step % 2 == 0
                m.box((x, y - 0.46, 0.5 + level * 0.26), (0.5, 0.03, 0.12), "7dffb0" if lit else GRAPHITE, "lamp" if lit else "paint", 0.01)
            m.tube((x, y + 0.2, 1.7), (x, y + 0.2, 2.05), 0.07, "c9793a", "metal", 7)
        rod(m, [(-1.95, y + 0.2, 2.05), (1.6, y + 0.2, 2.05), (2.05, y + 0.2, 1.6), (2.05, y + 0.2, 0.2)], 0.06, "c9793a", "metal", 6)
    # The mill.
    m.tube((2.1, 1.2, 0.2), (2.1, 1.2, 6.4), 0.17, WHITE, "paint", 10, 0.1)
    m.box((2.1, 1.05, 6.45), (0.34, 0.8, 0.34), ORANGE, "paint", 0.08, 2)
    m.ball((2.1, 0.6, 6.45), (0.3, 0.3, 0.3), WHITE, "paint", 9)
    for turn in (20, 140, 260):
        a = math.radians(turn)
        tip = (2.1 + math.cos(a) * 2.3, 0.56, 6.45 + math.sin(a) * 2.3)
        m.tube((2.1, 0.56, 6.45), tip, 0.13, WHITE, "paint", 6, 0.03)
        near = (2.1 + math.cos(a) * 1.7, 0.56, 6.45 + math.sin(a) * 1.7)
        m.tube(near, (2.1 + math.cos(a) * 2.0, 0.56, 6.45 + math.sin(a) * 2.0), 0.075, "d8343c", "paint", 6)
    gauge(m, 1.3, -1.5, 1.0, 0.24, "ffd98a", 30)
    m.tube((1.3, -1.5, 0.2), (1.3, -1.5, 0.8), 0.05, GRAPHITE, "paint", 6)
    for x, y in ((-2.4, -1.6), (2.5, -1.3), (-2.5, 1.7)):
        m.ball((x, y, 0.2), (1.0, 0.7, 0.4), SNOW, "cloth", 8)
    return m


def generator():
    """Power for the outpost: a diesel in a box, lamps say whether it runs."""
    m = Model("generator")
    m.box((0, 0, 0.12), (2.2, 1.1, 0.16), GRAPHITE, "paint", 0.03)
    for y in (-0.4, 0.4):
        m.box((0, y, 0.05), (2.5, 0.12, 0.1), "8f999f", "metal", 0.02)
    m.box((0.1, 0, 0.76), (1.9, 1.0, 1.12), ORANGE, "paint", 0.09, 2)
    for side in (-1, 1):
        for step in range(7):
            m.box((-0.42 + step * 0.14, side * 0.505, 0.82), (0.06, 0.03, 0.7), DARK, "rubber", 0)
        m.box((0.78, side * 0.505, 0.82), (0.34, 0.03, 0.8), WHITE, "paint", 0.02)
    m.box((1.06, 0, 0.9), (0.04, 0.76, 0.5), GRAPHITE, "paint", 0.02)
    for y, color in ((-0.24, AURORA_GREEN), (-0.08, AURORA_GREEN), (0.08, AMBER), (0.24, "ff3b22")):
        m.tube((1.08, y, 1.02), (1.11, y, 1.02), 0.05, color, "lamp", 8)
    m.box((1.085, 0, 0.8), (0.012, 0.5, 0.14), AURORA_GREEN, "screen", 0)
    m.tube((-0.88, 0, 0.8), (-0.98, 0, 0.8), 0.42, DARK, "rubber", 18)
    for turn in range(5):
        m.at(-0.99, 0, 0.8, 0, 0, turn * 72)
        m.box((0, 0, 0.19), (0.02, 0.13, 0.36), ALU, "metal", 0)
        m.at()
    hoop(m, (-0.99, 0, 0.8), 0.42, 0.03, WHITE, "paint", "x", 16, 4)
    rod(m, [(-0.4, 0.2, 1.3), (-0.4, 0.2, 1.9), (-0.6, 0.2, 2.05)], 0.08, "8f999f", "metal", 9)
    m.box((0.45, 0, 1.36), (0.9, 0.8, 0.1), SNOW, "cloth", 0.045)
    m.box((0.1, 0, 0.3), (1.92, 1.02, 0.14), YELLOW, "hazard", 0.02)
    return m


def pod(m, x, wide, high, long, color, lift=1.5, windows=3):
    """A module of the station on its stilts, eight sided so that the wind finds no hold."""
    w, h = wide / 2, high
    outline = [(-w, lift + h * 0.3), (-w * 0.62, lift), (w * 0.62, lift), (w, lift + h * 0.3), (w, lift + h * 0.68), (w * 0.62, lift + h), (-w * 0.62, lift + h), (-w, lift + h * 0.68)]
    m.sweep(outline, line((x - long / 2, 0, 0), (x + long / 2, 0, 0)), color, "paint")
    for end in (-1, 1):
        at = x + end * (long / 2 - 0.12)
        m.sweep([(y * 1.03, lift + h / 2 + (z - lift - h / 2) * 1.04) for y, z in outline], line((at - 0.12, 0, 0), (at + 0.12, 0, 0)), GRAPHITE if color == ORANGE else ORANGE, "paint")
    m.box((x, 0, lift + h + 0.08), (long * 0.86, wide * 0.52, 0.2), SNOW, "cloth", 0.08)
    for side in (-1, 1):
        for step in range(windows):
            at = x + (step - (windows - 1) / 2) * (long * 0.7 / windows)
            m.tube((at, side * (w - 0.05), lift + h * 0.49), (at, side * (w + 0.04), lift + h * 0.49), 0.24, GRAPHITE, "paint", 12)
            m.tube((at, side * w, lift + h * 0.49), (at, side * (w + 0.06), lift + h * 0.49), 0.18, "79b4d2", "window", 12)
        for end in (-1, 1):
            foot = x + end * long * 0.32
            m.tube((foot, side * w * 0.6, lift + 0.1), (foot, side * w * 0.95, 0.12), 0.09, ALU, "metal", 8)
            m.tube((foot, side * w * 0.72, lift * 0.75), (foot, side * w * 0.86, lift * 0.34), 0.13, ORANGE, "paint", 8)
            m.box((foot, side * w * 0.97, 0.07), (1.0, 0.36, 0.1), GRAPHITE, "paint", 0.03)


def station():
    """The outpost itself: three modules in a row, the red one in the middle is the mess."""
    m = Model("station")
    pod(m, -4.1, 2.5, 1.7, 3.3, ICE)
    pod(m, 0, 3.4, 2.9, 3.9, ORANGE, 1.4, 4)
    pod(m, 4.1, 2.5, 1.7, 3.3, ICE)
    for x in (-2.2, 2.2):
        m.tube((x - 0.4, 0, 2.35), (x + 0.4, 0, 2.35), 0.6, DARK, "rubber", 12)
    # The glazed front of the mess, warm light for everybody who comes in from the ice.
    for row in range(2):
        for step in range(5):
            pane(m, (-1.36 + step * 0.68, -1.72, 2.62 + row * 0.62 - 0.06), (0.58, 0.54), GLASS, "window", "right")
    rod(m, [(-5.0, 0, 3.2), (-5.0, 0, 5.0)], 0.05, WHITE, "paint", 6)
    for z in (3.9, 4.4, 4.9):
        m.box((-5.0, 0, z), (0.04, 0.9, 0.04), WHITE, "paint", 0)
    turned(m, (4.4, 0, 3.4), [(0.3, 0.0), (0.72, 0.3), (0.9, 0.75), (0.72, 1.2), (0.36, 1.42), (0.0, 1.5)], WHITE, "shell", 12)
    m.tube((4.4, 0, 3.2), (4.4, 0, 3.5), 0.4, GRAPHITE, "paint", 12)
    # Stairs down to the snow.
    for step in range(7):
        m.box((0.0, -1.95 - step * 0.2, 1.32 - step * 0.2), (1.0, 0.24, 0.05), ALU, "metal", 0)
    for x in (-0.5, 0.5):
        m.tube((x, -1.85, 2.0), (x, -3.2, 0.7), 0.03, YELLOW, "paint", 5)
        m.tube((x, -1.85, 1.35), (x, -3.2, 0.05), 0.04, ALU, "metal", 5)
    m.tube((0, 0, 4.4), (0, 0, 5.6), 0.05, ALU, "metal", 6)
    m.ball((0, 0, 5.66), (0.2, 0.2, 0.2), "ff3b22", "lamp", 8)
    return m


def greenhouse():
    """A dome of triangles, warm and green inside while the world outside is white."""
    m = Model("greenhouse")
    rng = random.Random(5)
    ball = bmesh.new()
    bmesh.ops.create_icosphere(ball, subdivisions=2, radius=3.0)
    greens = ("2f9e58", "43c46c", "247a48", "6fe08a", "35b265", "a6f0a0")
    for face in ball.faces:
        middle = face.calc_center_median()
        if middle.z < 0.05:
            continue
        points = [vert.co.copy() for vert in face.verts]
        for point in points:
            point.z = max(point.z, 0.0) + 0.5
        color = greens[rng.randrange(3 if middle.z < 1.2 else 6)]
        m.face(points, color, "lamp")
    seen = [edge for edge in ball.edges if (edge.verts[0].co.z + edge.verts[1].co.z) > -0.05]
    for edge in seen:
        a, b = (vert.co * 1.012 for vert in edge.verts)
        m.tube((a.x, a.y, max(a.z, 0.0) + 0.5), (b.x, b.y, max(b.z, 0.0) + 0.5), 0.05, WHITE, "paint", 4)
    ball.free()
    m.tube((0, 0, 0), (0, 0, 0.56), 3.12, ORANGE, "paint", 30, 3.06)
    m.tube((0, 0, 0.5), (0, 0, 0.62), 3.12, WHITE, "paint", 30)
    # Leaves press against the glass.
    for step in range(26):
        turn = step * 137.5
        high = rng.uniform(0.5, 1.5)
        reach = math.sqrt(max(3.05**2 - high**2, 0))
        m.at(math.cos(math.radians(turn)) * reach, math.sin(math.radians(turn)) * reach, high + 0.5, turn, math.degrees(math.asin(high / 3.05)) * -1)
        m.box((0.03, 0, 0), (0.02, rng.uniform(0.3, 0.6), rng.uniform(0.25, 0.5)), ("17502f", "1f6b3d")[step % 2], "cloth", 0)
    m.at()
    # The lock.
    m.box((3.3, 0, 0.95), (1.4, 1.5, 1.9), ICE, "paint", 0.12, 2)
    m.box((3.3, 0, 1.94), (1.3, 1.4, 0.16), SNOW, "cloth", 0.06)
    m.box((4.01, 0, 0.86), (0.05, 0.86, 1.5), ORANGE, "paint", 0.04)
    disc(m, (4.03, 0, 1.2), 0.2, 0.02, "7dffb0", "lamp", 12)
    for x, y, size in ((-2.6, -2.2, 1.6), (0.2, -3.4, 1.3), (-1.2, 3.2, 1.9), (2.4, 2.6, 1.2)):
        m.ball((x, y, 0), (size, size * 0.8, size * 0.55), SNOW, "cloth", 9)
    return m


def radio_mast():
    m = Model("radio_mast")
    high = 13.0
    corners = [(math.cos(math.radians(a)) * 0.42, math.sin(math.radians(a)) * 0.42) for a in (90, 210, 330)]
    levels = 13
    for level in range(levels):
        low, up = high * level / levels, high * (level + 1) / levels
        color = ORANGE if (level // 2) % 2 == 0 else WHITE
        near, far = 1.0 - 0.6 * level / levels, 1.0 - 0.6 * (level + 1) / levels
        for index, (x, y) in enumerate(corners):
            nx, ny = corners[(index + 1) % 3]
            m.tube((x * near, y * near, low), (x * far, y * far, up), 0.045, color, "paint", 5)
            m.tube((x * near, y * near, low), (nx * far, ny * far, up), 0.022, color, "paint", 4)
            m.tube((x * near, y * near, low), (nx * near, ny * near, low), 0.022, color, "paint", 4)
    for z in (4.4, 8.6, 13.1):
        for side in ((-0.4, 0.4) if z < 13 else (0,)):
            m.ball((side, 0, z), (0.24, 0.24, 0.24), "ff2a1a", "lamp", 7)
    for x, y in corners:
        for z in (6.0, 10.5):
            m.tube((x * 0.6, y * 0.6, z), (x * 8, y * 8, 0.05), 0.016, "55606a", "rubber", 4)
        m.box((x * 8, y * 8, 0.15), (0.5, 0.5, 0.3), "8b959c", "cloth", 0.03)
    for z, turn in ((7.2, 0), (9.4, 120)):
        m.at(0, 0, z, turn)
        turned(m, (0.62, 0, 0), [(0.0, -0.02), (0.01, 0.0)], WHITE, "paint", 6)
        m.tube((0.34, 0, 0), (0.66, 0, 0), 0.12, WHITE, "shell", 14, 0.6)
        m.tube((0.66, 0, 0), (0.95, 0, 0), 0.03, GRAPHITE, "paint", 5)
        m.at()
    for step in range(5):
        m.box((0, 0, 11.0 + step * 0.4), (0.03, 1.8 - step * 0.26, 0.03), ALU, "metal", 0)
    m.box((1.2, 0.9, 0.6), (1.3, 1.1, 1.2), ORANGE, "paint", 0.06)
    m.box((1.2, 0.9, 1.25), (1.3, 1.1, 0.14), SNOW, "cloth", 0.06)
    return m


def icebreaker():
    """She came for one night in October. Bow to +x."""
    m = Model("icebreaker")
    rng = random.Random(12)
    half = [(-6.4, 1.25), (-5.4, 1.75), (-1.0, 1.95), (3.0, 1.85), (5.2, 1.15), (6.6, 0.0)]
    around_hull = [(-6.4, -1.25)] + [(x, y) for x, y in half] + [(x, -y) for x, y in reversed(half[1:-1])]

    def deck(scale_x, scale_y):
        return [(x * scale_x, y * scale_y) for x, y in around_hull]

    levels = ((0.0, 0.88, 0.82, "7e1f18"), (0.55, 0.94, 0.93, "d8321f"), (1.7, 1.0, 1.0, "d8321f"), (2.0, 1.01, 1.02, WHITE))
    for (z0, ax, ay, _), (z1, bx, by, color) in zip(levels, levels[1:]):
        low, high = deck(ax, ay), deck(bx, by)
        facets(m, [((*low[i], z0), (*low[(i + 1) % len(low)], z0), (*high[(i + 1) % len(low)], z1), (*high[i], z1))[::-1] for i in range(len(low))], levels[0][3] if z0 == 0 else color, "paint")
    m.slab(deck(0.985, 0.97), 1.7, 1.9, "2f7a5a", "paint")
    # Black stripe and the marks of the ice on the bow.
    m.slab([(x * 1.004, y * 1.012) for x, y in deck(0.985, 0.985)], 1.28, 1.42, WHITE, "paint")
    # White house with rows of windows, the bridge on top looks over everything.
    for (x, z), (long, wide, high) in (((-1.9, 2.55), (4.6, 2.9, 1.3)), ((-1.6, 3.75), (3.8, 2.6, 1.1)), ((-1.1, 4.75), (2.6, 3.5, 0.95))):
        m.box((x, 0, z), (long, wide, high), WHITE, "paint", 0.08)
        m.box((x, 0, z + high / 2 + 0.02), (long + 0.2, wide + 0.2, 0.07), ORANGE, "paint", 0.02)
        count = int(long / 0.5)
        for step in range(count):
            at = x - long / 2 + (step + 0.5) * long / count
            for side, facing in ((-1, "right"), (1, "left")):
                pane(m, (at, side * (wide / 2 + 0.006), z + 0.08), (long / count * 0.62, 0.36), GLASS, "window", facing)
        for step in range(5):
            pane(m, (x + long / 2 + 0.006, (step - 2) * wide / 5.4, z + 0.08), (wide / 7, 0.4), GLASS, "window", "front")
    m.box((-3.3, 0, 4.9), (1.1, 1.3, 1.5), ORANGE, "paint", 0.1, 2)
    m.box((-3.3, 0, 5.3), (1.14, 1.34, 0.26), WHITE, "paint", 0.03)
    m.box((-3.3, 0, 5.68), (0.8, 1.0, 0.12), DARK, "rubber", 0.02)
    # Mast with radar.
    m.tube((-0.9, 0, 5.2), (-0.9, 0, 7.8), 0.09, WHITE, "paint", 7, 0.05)
    for z, wide in ((6.2, 1.5), (6.9, 1.0)):
        m.box((-0.9, 0, z), (0.1, wide, 0.08), WHITE, "paint", 0)
    m.ball((-0.9, 0.75, 6.42), (0.4, 0.4, 0.44), WHITE, "shell", 8)
    m.ball((-0.9, 0, 7.86), (0.17, 0.17, 0.17), "ff2a1a", "lamp", 7)
    # Landing place for the helicopter at the stern.
    m.tube((-5.1, 0, 1.9), (-5.1, 0, 2.1), 1.25, "4a5560", "paint", 20)
    hoop(m, (-5.1, 0, 2.1), 0.95, 0.05, YELLOW, "paint", "z", 20, 4, squash=0.4)
    for y in (-0.3, 0.3):
        m.box((-5.1, y, 2.115), (0.8, 0.12, 0.02), WHITE, "paint", 0)
    m.box((-5.1, 0, 2.115), (0.12, 0.6, 0.02), WHITE, "paint", 0)
    # Crane, hatches and light on the foredeck.
    for x in (2.0, 3.3):
        m.box((x, 0, 2.05), (1.0, 1.5, 0.3), ORANGE, "paint", 0.05)
    m.tube((1.1, 0.8, 1.9), (1.1, 0.8, 3.4), 0.16, YELLOW, "paint", 8)
    m.tube((1.1, 0.8, 3.3), (4.0, 0.3, 4.5), 0.09, YELLOW, "paint", 6)
    m.tube((4.0, 0.3, 4.5), (4.0, 0.3, 2.6), 0.018, DARK, "rubber", 4)
    m.tube((5.5, 0, 2.0), (5.5, 0, 3.1), 0.05, WHITE, "paint", 5)
    m.ball((5.5, 0, 3.15), (0.2, 0.2, 0.2), "fff2cc", "lamp", 7)
    # The ice has her: broken plates stand up all around.
    for step in range(30):
        angle = math.tau * step / 30 + rng.uniform(-0.06, 0.06)
        reach = rng.uniform(1.02, 1.2)
        x, y = math.cos(angle) * 6.9 * reach, math.sin(angle) * 2.35 * reach
        m.at(x, y, rng.uniform(-0.05, 0.15), rng.uniform(0, 180), rng.uniform(-38, 38), rng.uniform(-20, 20))
        size = rng.uniform(0.7, 1.5)
        m.box((0, 0, 0), (size, size * rng.uniform(0.6, 1.0), rng.uniform(0.18, 0.36)), rng.choice((SNOW, FROST, "9fd2ea", SNOW)), "shell", 0.04)
    m.at()
    return m


def iceberg(name, seed, blocks):
    """Blue where it broke, white where snow lies."""
    m = Model(name)
    rng = random.Random(seed)
    for (x, y), (wide, deep, high), lean in blocks:
        rock(m, (x, y, -0.2), (wide, deep, high), rng.choice(("a8d8ee", "8cc9e6", "bfe4f3")), "shell", rng, 8, 3, lean, 0.42)
        rock(m, (x + lean * 0.72, y, high * 0.62), (wide * 0.72, deep * 0.72, high * 0.42), SNOW, "cloth", rng, 8, 2, lean * 0.3, 0.45)
    for step in range(9):
        a = math.tau * step / 9
        wide, deep, _ = blocks[0][1]
        m.at(math.cos(a) * wide * 0.66, math.sin(a) * deep * 0.66, 0.02, rng.uniform(0, 90))
        m.box((0, 0, 0), (rng.uniform(0.5, 1.3), rng.uniform(0.4, 0.9), 0.18), SNOW, "cloth", 0.05)
    m.at()
    return m


def fells():
    """The far side of the fjord, 73 tiles of rock with snow wherever it can lie."""
    m = Model("fells")
    rng = random.Random(21)
    columns, rows = 60, 9
    peaks = [(rng.uniform(-38, 38), rng.uniform(4.5, 9.5), rng.uniform(4.5, 8.5)) for _ in range(13)]
    grid = []
    for row in range(rows + 1):
        share = row / rows
        ring = []
        for column in range(columns + 1):
            x = -36.5 + 73 * column / columns
            ridge = max(high * max(0.0, 1 - abs(x - at) / wide) for at, high, wide in peaks) + 2.2
            ridge *= min(1.0, 0.25 + (1 - abs(x) / 36.5) * 5)
            slope = math.sin(math.pi * min(share * 1.15, 1.0)) ** 0.8
            z = ridge * slope * (0.82 + 0.3 * rng.random()) if 0 < row < rows else -0.3
            ring.append((x + rng.uniform(-0.4, 0.4) * (0 < column < columns), -4.5 + share * 9 + rng.uniform(-0.3, 0.3) * (0 < row < rows), z))
        grid.append(ring)
    paints = {}
    for row in range(rows):
        for column in range(columns):
            a, b, c, d = grid[row][column], grid[row][column + 1], grid[row + 1][column + 1], grid[row + 1][column]
            for tri in ((a, b, c), (a, c, d)):
                ux, uy, uz = (tri[1][i] - tri[0][i] for i in range(3))
                vx, vy, vz = (tri[2][i] - tri[0][i] for i in range(3))
                nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
                level = nz / math.sqrt(nx * nx + ny * ny + nz * nz)
                height = sum(point[2] for point in tri) / 3
                color = "46566a" if level < 0.44 else "5f7388" if level < 0.54 else SNOW if height > 1.0 else "dfeaf2"
                paints.setdefault(color, []).append(tri)
    for color, faces in paints.items():
        facets(m, faces, color, "cloth")
    return m


def dish():
    m = Model("dish")
    m.tube((0, 0, 0), (0, 0, 0.3), 0.9, "8b959c", "cloth", 14, 0.8)
    for side in (-1, 1):
        m.tube((side * 0.5, 0, 0.3), (0, 0, 1.9), 0.09, ORANGE, "paint", 7)
        m.tube((0, side * 0.5, 0.3), (0, 0, 1.9), 0.09, ORANGE, "paint", 7)
    m.at(0, 0, 2.1, 0, 48)
    turned(m, (0, 0, 0), [(0.0, 0.0), (0.7, 0.1), (1.3, 0.36), (1.75, 0.74)], WHITE, "paint", 20)
    turned(m, (0, 0, 0), [(1.78, 0.74), (1.3, 0.3), (0.7, 0.03), (0.0, -0.08)], ALU, "metal", 20)
    hoop(m, (0, 0, 0.74), 1.76, 0.05, ORANGE, "paint", "z", 20, 5)
    for turn in range(3):
        a = math.radians(turn * 120)
        m.tube((math.cos(a) * 1.6, math.sin(a) * 1.6, 0.66), (0, 0, 1.5), 0.025, GRAPHITE, "paint", 4)
    m.ball((0, 0, 1.52), (0.24, 0.24, 0.3), GRAPHITE, "paint", 8)
    m.at()
    return m


def snowcat():
    """On tracks as wide as a bed, with a blade in front."""
    m = Model("snowcat")
    for y in (-0.78, 0.78):
        outline = [(-1.3, 0.22), (-1.1, 0.04), (1.0, 0.04), (1.3, 0.3), (1.15, 0.6), (-1.15, 0.6)]
        m.at(0, y, 0, 90)
        m.sweep([(-a, b) for a, b in outline], line((-0.36, 0, 0), (0.36, 0, 0)), DARK, "rubber")
        for step in range(11):
            m.box((0, -1.05 + step * 0.21, 0.62), (0.74, 0.06, 0.05), ALU, "metal", 0)
        m.at()
        for step in range(4):
            m.tube((-0.85 + step * 0.56, y - 0.38, 0.3), (-0.85 + step * 0.56, y + 0.38, 0.3), 0.19, ORANGE, "paint", 10)
    m.box((-0.1, 0, 0.78), (2.1, 1.0, 0.4), ORANGE, "paint", 0.07)
    m.box((0.36, 0, 1.36), (1.05, 1.24, 0.86), ORANGE, "paint", 0.12, 2)
    m.box((0.42, 0, 1.48), (1.08, 1.26, 0.44), GLASS, "window", 0.06)
    m.box((0.32, 0, 1.84), (0.9, 1.1, 0.1), WHITE, "paint", 0.04)
    m.box((-0.78, 0, 1.12), (0.8, 1.2, 0.4), "2a6ea6", "cloth", 0.1)
    for y in (-0.4, 0.4):
        m.box((0.7, y, 1.93), (0.1, 0.18, 0.1), "fff2cc", "lamp", 0.02)
    m.tube((-0.05, 0, 1.88), (-0.05, 0, 2.03), 0.09, "ffb020", "lamp", 9)
    for step, (tilt, z) in enumerate(((22, 0.26), (0, 0.5), (-16, 0.74))):
        m.at(1.62 - 0.06 * (step == 1), 0, z, 0, tilt)
        m.box((0, 0, 0), (0.07, 2.3, 0.28), YELLOW, "paint", 0.01)
        m.at()
    for y in (-0.5, 0.5):
        m.tube((0.9, y, 0.5), (1.6, y, 0.45), 0.05, GRAPHITE, "paint", 6)
    m.ball((-0.78, 0.1, 1.33), (0.9, 0.9, 0.16), SNOW, "cloth", 8)
    return m


def pole():
    """Everybody wants a picture here."""
    m = Model("pole")
    m.tube((0, 0, 0), (0, 0, 0.12), 1.5, SNOW, "cloth", 18, 1.35)
    for step in range(6):
        m.tube((0, 0, 0.1 + step * 0.26), (0, 0, 0.36 + step * 0.26), 0.13, "d8343c" if step % 2 else WHITE, "shell", 12)
    m.ball((0, 0, 1.86), (0.52, 0.52, 0.52), ALU, "metal", 16)
    for index, (color, mark) in enumerate((("d8343c", WHITE), ("2a6ea6", YELLOW), ("3f8f6a", WHITE), (ORANGE, NAVY), (YELLOW, "2a6ea6"), (WHITE, "d8343c"), ("8b5cf6", WHITE))):
        a = math.radians(20 + index * 53)
        x, y = math.cos(a) * 1.75, math.sin(a) * 1.75
        m.tube((x, y, 0), (x, y, 2.2), 0.03, WHITE, "paint", 5)
        for part in range(3):
            m.at(x + 0.14 + part * 0.24, y + math.sin(part * 1.9) * 0.05, 1.98, math.cos(part * 1.9) * 16)
            m.box((0, 0, 0), (0.25, 0.02, 0.4), mark if part == 1 else color, "cloth", 0)
        m.at()
    return m


def drift():
    """What the wind left behind something: a low tongue with a sharp crest."""
    m = Model("drift")
    rng = random.Random(4)
    columns, rows = 14, 7
    grid = []
    for column in range(columns + 1):
        x = column / columns
        wide = 1.15 * math.sin(math.pi * min(x * 1.3 + 0.08, 1.0) ** 0.8) + 0.04
        grid.append([(-1.6 + 3.2 * x, 0.8 * wide * (row / rows * 2 - 1) + 0.5 * math.sin(x * 4.0), -0.04 + wide * 0.24 * max(0.0, 1 - abs(row / rows * 2 - 1.25) / 0.95) ** 1.2 * rng.uniform(0.92, 1.05)) for row in range(rows + 1)])
    for near, far in zip(grid, grid[1:]):
        for row in range(rows):
            m.face([near[row], far[row], far[row + 1], near[row + 1]], SNOW, "cloth")
    bmesh.ops.remove_doubles(m.mesh, verts=m.mesh.verts, dist=0.0005)
    return m


def route_marker():
    """Bamboo with a flag every few steps: the way home in a storm."""
    m = Model("route_marker")
    m.ball((0, 0, 0), (0.7, 0.6, 0.26), SNOW, "cloth", 8)
    m.tube((0, 0, 0), (0, 0, 1.7), 0.035, BIRCH, "wood", 5)
    for z in (0.5, 0.9, 1.3):
        m.tube((0, 0, z), (0, 0, z + 0.05), 0.045, BIRCH_DARK, "wood", 5)
    m.box((0.2, 0, 1.5), (0.4, 0.025, 0.3), ORANGE, "cloth", 0)
    m.box((0.44, 0.02, 1.47), (0.16, 0.025, 0.24), ORANGE, "cloth", 0)
    m.ball((0, 0, 1.74), (0.12, 0.12, 0.12), AMBER, "lamp", 6)
    return m


WALLS = ("plain", "porthole", "twins", "gear", "heating", "radio", "hides", "hatch", "greens", "bunk", "map")


def models():
    for kind in WALLS:
        yield calm(wall(kind), 0.22, 2.7, 3.9)
    for build in (pillar, lamp, huskies, dog_sled, snowmobile, cases, drums, ice_cores, stove, planter):
        yield calm(build(), 0.26)
    for build in (
        husky_team, tent, hide_bench, module_front, well, batteries, generator, station, greenhouse, radio_mast, icebreaker, fells, dish,
        snowcat, pole, drift, route_marker,
    ):
        yield build()
    yield iceberg("iceberg_tall", 3, (((0, 0), (4.2, 3.4, 5.4), 0.5), ((2.4, 0.8), (2.6, 2.2, 2.6), 0.3), ((-2.0, -0.7), (2.2, 2.0, 1.9), -0.2)))
    yield iceberg("iceberg_flat", 9, (((0, 0), (5.4, 3.6, 2.0), -0.2), ((-2.6, 0.6), (2.4, 2.4, 3.2), -0.4), ((2.8, -0.9), (1.8, 1.6, 1.2), 0.1)))


if __name__ == "__main__":
    export("aurora", triangles(list(models())))
