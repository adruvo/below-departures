"""What fills the halls of Meridian Intercontinental: the model of the airport under glass, the piano
that waits for the opening night, the corner of the press, trolleys with parts of brass, an orrery, and
upstairs and in the south what a traveller expects from the grandest airport of the world.

The building itself is meridian.py. Backs are at +y, so at turn 0 everything looks to the camera.
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from craft import cloth, cushion, lathe  # noqa: E402
from forms import calm, hoop, rod, triangles, turned  # noqa: E402
from kit import DARK, GRAPHITE, STEEL, Model, export  # noqa: E402
from mathutils import Matrix  # noqa: E402
from meridian import (  # noqa: E402
    BRASS, CREAM, GOLD, GOLD_DARK, LIGHT, MARBLE, MARBLE_SHADE, NAVY, ULTRA, VELVET, winged,
)

INK = "14161d"
WALNUT = "6b4128"


def rug_round():
    """Ultramarine with a sun of twelve rays, woven for the opening."""
    m = Model("rug_round")
    for radius, z, color in ((2.3, 0.012, GOLD_DARK), (2.2, 0.016, NAVY), (1.62, 0.02, BRASS), (1.54, 0.024, "2f4a94")):
        m.tube((0, 0, 0), (0, 0, z), radius, color, "cloth", 36)
    for step in range(12):
        m.at(0, 0, 0, step * 30)
        m.face([(0.5, -0.11, 0.028), (1.42, 0, 0.028), (0.5, 0.11, 0.028)], CREAM, "cloth")
        m.at(0, 0, 0, step * 30 + 15)
        m.face([(1.76, -0.13, 0.02), (2.08, 0, 0.02), (1.76, 0.13, 0.02)], BRASS, "cloth")
    m.at()
    m.tube((0, 0, 0), (0, 0, 0.03), 0.42, BRASS, "cloth", 24)
    return m


def runner():
    """Eight tiles of carpet in the middle of the hall. The next piece goes on where it ends."""
    m = Model("runner")
    for wide, z, color in ((2.0, 0.012, GOLD_DARK), (1.86, 0.016, NAVY), (1.42, 0.02, BRASS), (1.34, 0.024, "2f4a94")):
        m.box((0, 0, z / 2), (8.0, wide, z), color, "cloth", 0)
    for step in range(4):
        x = -3.0 + step * 2.0
        m.face([(x - 0.7, 0, 0.027), (x, -0.42, 0.027), (x + 0.7, 0, 0.027), (x, 0.42, 0.027)], CREAM, "cloth")
        m.face([(x - 0.42, 0, 0.03), (x, -0.24, 0.03), (x + 0.42, 0, 0.03), (x, 0.24, 0.03)], NAVY, "cloth")
    return m


def legs(m, wide, deep, high, color=GOLD):
    for x in (-wide, wide):
        for y in (-deep, deep):
            m.tube((x, y, 0), (x, y, high), 0.03, color, "shell", 7, 0.055)


def airport_model():
    """The whole airport in small, four piers and a dome, in a case of brass and glass."""
    m = Model("airport_model")
    m.box((0, 0, 0.09), (3.4, 2.4, 0.18), NAVY, "shell", 0.03)
    m.box((0, 0, 0.44), (3.1, 2.1, 0.54), WALNUT, "wood", 0.02)
    for x in range(5):
        m.box((-1.2 + x * 0.6, -1.06, 0.44), (0.44, 0.02, 0.36), BRASS, "shell", 0)
        m.box((-1.2 + x * 0.6, -1.07, 0.44), (0.38, 0.02, 0.3), WALNUT, "wood", 0)
    m.box((0, 0, 0.74), (3.3, 2.3, 0.08), GOLD, "shell", 0.015)
    m.box((0, 0, 0.79), (3.1, 2.1, 0.03), "55775a", "cloth", 0)
    m.box((0, 0.62, 0.81), (3.1, 0.7, 0.02), "a9a79f", "paint", 0)
    m.box((0, -0.98, 0.81), (3.1, 0.14, 0.02), "4d86ad", "shell", 0)
    for pier in range(4):
        x = -1.14 + pier * 0.76
        m.box((x, -0.1, 0.88), (0.5, 1.1, 0.15), CREAM, "shell", 0.012)
        m.box((x, -0.1, 0.965), (0.36, 1.0, 0.03), ("5b7fd0", "c98a68", "6aa98f", "d3b065")[pier], "shell", 0)
        for step in range(2):
            m.at(x - 0.16 + step * 0.32, 0.62, 0.87, 90)
            m.tube((-0.15, 0, 0), (0.15, 0, 0), 0.026, "f7f7f7", "shell", 6, 0.015)
            m.box((0.01, 0, 0), (0.07, 0.28, 0.012), "f7f7f7", "shell", 0)
            m.box((-0.13, 0, 0.03), (0.04, 0.02, 0.06), ULTRA, "shell", 0)
            m.at()
    m.box((0, -0.72, 0.87), (2.9, 0.22, 0.14), CREAM, "shell", 0.012)
    lathe(m, [(0.3, 0.0), (0.3, 0.12), (0.27, 0.24), (0.16, 0.36), (0.0, 0.41)], GOLD, "shell", 16, (0, -0.62, 0.86))
    m.tube((0, -0.62, 1.26), (0, -0.62, 1.38), 0.03, LIGHT, "lamp", 6)
    m.tube((1.3, 0.2, 0.8), (1.3, 0.2, 1.22), 0.035, CREAM, "shell", 8)
    m.tube((1.3, 0.2, 1.22), (1.3, 0.2, 1.3), 0.07, LIGHT, "lamp", 9)
    # The case: only its brass edges, and light that lies in the corners of the glass.
    for x in (-1.58, 1.58):
        for y in (-1.08, 1.08):
            m.box((x, y, 1.22), (0.05, 0.05, 0.96), GOLD, "shell", 0)
    for y in (-1.08, 1.08):
        m.box((0, y, 1.7), (3.2, 0.05, 0.05), GOLD, "shell", 0)
    for x in (-1.58, 1.58):
        m.box((x, 0, 1.7), (0.05, 2.2, 0.05), GOLD, "shell", 0)
    for x, wide in ((-1.1, 0.16), (-0.82, 0.06), (0.9, 0.1)):
        m.face([(x, -1.085, 0.8), (x + wide, -1.085, 0.8), (x + wide + 0.42, -1.085, 1.67), (x + 0.42, -1.085, 1.67)], "e8f4fb", "shell")
    m.tube((-1.2, 1.0, 1.66), (1.2, 1.0, 1.66), 0.03, LIGHT, "lamp", 6)
    return m


def piano_covered():
    """The concert grand waits for the opening night under a cloth with a golden hem."""
    m = Model("piano_covered")
    for x, y in ((-0.7, -0.5), (0.7, -0.5), (0.2, 1.1)):
        m.tube((x, y, 0), (x, y, 0.75), 0.06, INK, "shell", 8, 0.1)
        m.ball((x, y, 0.06), (0.14, 0.14, 0.12), GOLD, "shell", 7)

    def half_width(v):
        """The bent side of a grand: wide at the keys, narrow at the tail."""
        return 0.86 if v < 0.3 else 0.86 - 0.42 * min((v - 0.3) / 0.5, 1.0) ** 1.4

    def spot(u, v):
        x, y = (u - 0.5) * 2.0, v
        over = max((abs(x) - 0.72) / 0.28, (0.07 - y) / 0.07, (y - 0.92) / 0.08, 0.0)
        wide = half_width(y) * (1.06 + 0.06 * min(over, 1.0) * math.sin(u * 40 + v * 34))
        low = 1.05 - 0.56 * min(over, 1.0) ** 1.5
        hump = 0.1 * math.exp(-((y - 0.12) ** 2) / 0.01)
        return (x * wide - (0.86 - half_width(y)) * 0.55, -0.95 + y * 2.3, low + hump * (1 - min(over, 1.0)))

    cloth(m, spot, 14, 14, "7d86a8", "cloth", 0.025)
    steps = [step / 14 for step in range(15)]
    rim = [spot(0.0, v) for v in steps] + [spot(u, 1.0) for u in steps] + [spot(1.0, 1.0 - v) for v in steps] + [spot(1.0 - u, 0.0) for u in steps]
    for a, b in zip(rim, rim[1:]):
        m.tube(a, b, 0.026, GOLD, "shell", 3)
    # A cord with tassels keeps it in place.
    path = [spot(v / 14, 0.45) for v in range(15)]
    for a, b in zip(path, path[1:]):
        m.tube((a[0], a[1], a[2] + 0.03), (b[0], b[1], b[2] + 0.03), 0.024, BRASS, "cloth", 3)
    # The stool, and a branch of candles that somebody put on top.
    cushion(m, (0, -1.45, 0.5), (0.8, 0.4, 0.14), VELVET)
    for x in (-0.32, 0.32):
        for y in (-1.58, -1.32):
            m.tube((x, y, 0), (x, y, 0.45), 0.03, INK, "shell", 6)
    lathe(m, [(0.16, 0.0), (0.05, 0.05), (0.04, 0.3), (0.0, 0.3)], GOLD, "shell", 10, (-0.35, 0.35, 1.07))
    for side in (-1, 0, 1):
        x = -0.35 + side * 0.2
        rod(m, [(-0.35, 0.35, 1.28), (x, 0.35, 1.34)], 0.02, GOLD, "shell", 5)
        m.tube((x, 0.35, 1.34), (x, 0.35, 1.52), 0.028, CREAM, "shell", 6)
        m.ball((x, 0.35, 1.56), (0.05, 0.05, 0.09), LIGHT, "lamp", 5)
    return m


def gear(m, x, y, z, radius, thick, color, teeth=12, facing="z"):
    base = m.place.copy()
    if facing == "y":
        m.place = base @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(90), 4, "X")
    else:
        m.place = base @ Matrix.Translation((x, y, z))
    points = []
    for step in range(teeth * 2):
        for offset in (-0.22, 0.22):
            a = math.tau * (step + offset * 2) / (teeth * 2)
            reach = radius if step % 2 else radius * 0.84
            points.append((math.cos(a) * reach, math.sin(a) * reach))
    m.slab(points, 0, thick, color, "shell")
    m.tube((0, 0, 0), (0, 0, thick * 1.5), radius * 0.3, DARK, "metal", 10)
    m.place = base


def parts_trolley():
    """Spare parts of a clockwork for bags: gears, rollers and a motor, polished before they are used."""
    m = Model("parts_trolley")
    for z in (0.24, 0.82):
        m.box((0, 0, z), (1.9, 0.86, 0.06), WALNUT, "wood", 0.015)
        m.box((0, 0, z - 0.04), (1.98, 0.94, 0.05), BRASS, "shell", 0.012)
    for x in (-0.92, 0.92):
        for y in (-0.4, 0.4):
            m.tube((x, y, 0.12), (x, y, 1.06), 0.03, GOLD, "shell", 5)
            m.tube((x, y - 0.03, 0.1), (x, y + 0.03, 0.1), 0.1, DARK, "rubber", 8)
    rod(m, [(0.92, -0.4, 1.06), (1.12, -0.4, 1.1), (1.12, 0.4, 1.1), (0.92, 0.4, 1.06)], 0.028, GOLD, "shell", 5)
    gear(m, -0.6, 0.1, 0.85, 0.32, 0.08, BRASS)
    gear(m, -0.5, 0.02, 0.97, 0.22, 0.08, STEEL, 8)
    gear(m, 0.0, 0.34, 1.12, 0.28, 0.07, GOLD_DARK, 11, "y")
    for step in range(3):
        m.tube((0.24, -0.26 + step * 0.17, 0.93), (0.8, -0.26 + step * 0.17, 0.93), 0.075, STEEL, "metal", 7)
        m.tube((0.2, -0.26 + step * 0.17, 0.93), (0.84, -0.26 + step * 0.17, 0.93), 0.03, DARK, "metal", 5)
    m.tube((-0.7, 0, 0.5), (-0.1, 0, 0.5), 0.22, NAVY, "shell", 12, bevel=0.03)
    m.tube((-0.1, 0, 0.5), (0.08, 0, 0.5), 0.06, STEEL, "metal", 8)
    for x in (-0.55, -0.25):
        hoop(m, (x, 0, 0.5), 0.225, 0.018, GOLD, "shell", "x", 12, 3)
    m.box((0.5, 0, 0.42), (0.6, 0.6, 0.3), MARBLE_SHADE, "cloth", 0.03)
    return m


def press_wall():
    """The wall for the photographs: the sign of the house again and again."""
    m = Model("press_wall")
    m.box((0, 0.1, 1.35), (4.2, 0.1, 2.5), NAVY, "cloth", 0.02)
    for z in (0.06, 2.62):
        m.box((0, 0.08, z), (4.4, 0.2, 0.12), GOLD, "shell", 0.02)
    for x in (-2.15, 2.15):
        m.box((x, 0.08, 1.35), (0.12, 0.2, 2.6), GOLD, "shell", 0.02)
        m.box((x, 0.5, 0.05), (0.12, 0.9, 0.1), GOLD_DARK, "shell", 0.01)
    for row in range(3):
        for column in range(6):
            x, z = -1.72 + column * 0.68, 0.62 + row * 0.72
            color = CREAM if (row + column) % 2 else BRASS
            if (row + column) % 2:
                points = [(x, 0.045, z - 0.2), (x + 0.2, 0.045, z), (x, 0.045, z + 0.2), (x - 0.2, 0.045, z)]
                m.face(points, color, "shell")
            else:
                for turn in range(6):
                    a = math.radians(turn * 36)
                    b = a + math.radians(20)
                    m.face([(x, 0.045, z - 0.1), (x + math.cos(a) * 0.24, 0.045, z - 0.1 + math.sin(a) * 0.24), (x + math.cos(b) * 0.24, 0.045, z - 0.1 + math.sin(b) * 0.24)], color, "shell")
    # Two lamps on arms.
    for x in (-1.2, 1.2):
        rod(m, [(x, 0.05, 2.66), (x, -0.25, 2.86), (x, -0.5, 2.8)], 0.022, GOLD, "shell", 5)
        m.box((x, -0.52, 2.76), (0.5, 0.16, 0.08), GOLD, "shell", 0.02)
        m.box((x, -0.52, 2.71), (0.44, 0.12, 0.02), LIGHT, "lamp", 0)
    return m


def lectern():
    """Five microphones for one sentence: the airport is open."""
    m = Model("lectern")
    m.box((0, 0, 0.06), (1.0, 0.7, 0.12), NAVY, "shell", 0.02)
    m.slab([(-0.3, -0.18), (0.3, -0.18), (0.24, 0.18), (-0.24, 0.18)], 0.12, 1.02, WALNUT, "wood", 0.02)
    m.box((0, -0.2, 0.6), (0.36, 0.02, 0.5), BRASS, "shell", 0)
    m.face([(0, -0.214, 0.42), (0.15, -0.214, 0.6), (0, -0.214, 0.78), (-0.15, -0.214, 0.6)], CREAM, "shell")
    m.at(0, 0, 1.08, 0, 0, -16)
    m.box((0, 0, 0), (0.86, 0.56, 0.06), WALNUT, "wood", 0.015)
    m.box((0, 0.02, 0.035), (0.4, 0.3, 0.012), CREAM, "paint", 0)
    m.at()
    for step, color in enumerate((VELVET, INK, GOLD, INK, "3f7f62")):
        x = -0.28 + step * 0.14
        rod(m, [(x, -0.24, 1.02), (x * 1.1, -0.28, 1.3)], 0.012, STEEL, "metal", 4)
        m.ball((x * 1.1, -0.27, 1.34), (0.09, 0.09, 0.12), color, "cloth", 7)
    return m


def camera_at(m, x, y, turn, high=1.4):
    m.at(x, y, 0, turn)
    for step in range(3):
        a = math.radians(step * 120 + 30)
        m.tube((math.cos(a) * 0.42, math.sin(a) * 0.42, 0), (0, 0, high - 0.14), 0.026, GRAPHITE, "metal", 5)
    m.box((0, 0, high), (0.26, 0.5, 0.3), INK, "paint", 0.04)
    m.tube((0, 0.25, high), (0, 0.5, high), 0.1, INK, "metal", 11, 0.13)
    m.tube((0, 0.5, high), (0, 0.51, high), 0.1, "5f86b8", "shell", 11)
    m.box((0, -0.1, high + 0.22), (0.1, 0.3, 0.12), INK, "paint", 0.03)
    m.box((0.14, -0.2, high + 0.05), (0.02, 0.12, 0.1), "9fdcf2", "screen", 0)
    m.at()


def press_cameras():
    """They came at dawn to have the best places. A box to stand on, cables taped to the marble."""
    m = Model("press_cameras")
    camera_at(m, -0.95, 0.2, -14)
    camera_at(m, 0.05, 0.35, 4, 1.62)
    camera_at(m, 1.05, 0.15, 18)
    m.box((0.05, -0.5, 0.14), (0.7, 0.44, 0.28), GRAPHITE, "paint", 0.03)
    m.box((0.05, -0.5, 0.29), (0.6, 0.34, 0.02), STEEL, "metal", 0)
    m.box((-0.8, -0.5, 0.16), (0.56, 0.36, 0.32), STEEL, "metal", 0.03)
    m.box((-0.8, -0.5, 0.2), (0.58, 0.05, 0.34), INK, "strap", 0)
    rod(m, [(1.05, 0.0, 0.02), (0.9, -0.6, 0.02), (0.2, -0.8, 0.02), (-0.7, -0.75, 0.02)], 0.02, INK, "rubber", 4)
    return m


def flood_lamp():
    m = Model("flood_lamp")
    for step in range(3):
        a = math.radians(step * 120 - 90)
        m.tube((math.cos(a) * 0.5, math.sin(a) * 0.5, 0.02), (0, 0, 0.7), 0.026, GRAPHITE, "metal", 5)
    m.tube((0, 0, 0.5), (0, 0, 2.1), 0.03, STEEL, "metal", 6)
    m.at(0, 0, 2.2, 0, 0, -24)
    m.box((0, 0, 0), (0.66, 0.22, 0.5), INK, "paint", 0.04)
    m.box((0, -0.12, 0), (0.56, 0.02, 0.4), "fff0cf", "lamp", 0)
    for side in (-1, 1):
        m.at(side * 0.42, -0.2, 2.24, side * -40, 0, -24)
        m.box((0, 0, 0), (0.3, 0.02, 0.46), INK, "paint", 0)
    m.at()
    return m


def orrery():
    """The sun and her planets in brass, turned by the same clock as the belts."""
    m = Model("orrery")
    for radius, low, high, color, mat in ((1.7, 0, 0.16, NAVY, "shell"), (1.62, 0.16, 0.22, GOLD, "shell"), (1.5, 0.22, 0.42, MARBLE, "shell"), (1.05, 0.42, 0.48, BRASS, "shell")):
        m.tube((0, 0, low), (0, 0, high), radius, color, mat, 26)
    lathe(m, [(0.5, 0.48), (0.3, 0.6), (0.16, 0.8), (0.2, 1.1), (0.1, 1.25), (0.1, 1.7)], GOLD, "shell", 14)
    m.ball((0, 0, 1.95), (0.66, 0.66, 0.66), LIGHT, "lamp", 14)
    for step in range(8):
        a = math.tau * step / 8
        m.tube((math.cos(a) * 0.33, math.sin(a) * 0.33, 1.95), (math.cos(a) * 0.52, math.sin(a) * 0.52, 1.95), 0.05, GOLD, "shell", 5, 0.004)
    planets = ((0.72, 20, 0.16, "b98a68"), (0.98, 140, 0.22, ULTRA), (1.24, 255, 0.18, VELVET), (1.52, 330, 0.36, "d9c08a"))
    for index, (reach, turn, size, color) in enumerate(planets):
        a, z = math.radians(turn), 1.3 + index * 0.1
        hoop(m, (0, 0, z), reach, 0.02, GOLD, "shell", "z", 24, 3)
        x, y = math.cos(a) * reach, math.sin(a) * reach
        m.tube((0, 0, z), (x, y, z), 0.022, BRASS, "shell", 5)
        m.tube((x, y, z), (x, y, z + 0.26), 0.018, BRASS, "shell", 5)
        m.ball((x, y, z + 0.26 + size / 2), (size, size, size), color, "shell", 10)
    hoop(m, (math.cos(math.radians(330)) * 1.52, math.sin(math.radians(330)) * 1.52, 2.04), 0.3, 0.03, GOLD, "shell", "z", 18, 4, squash=0.4)
    m.at(0, 0, 1.95, 24, 0, 22)
    hoop(m, (0, 0, 0), 1.05, 0.03, GOLD, "shell", "x", 24, 4)
    m.at()
    return m


def club_chair():
    """Deep, blue and brass. Who sits down misses a plane."""
    m = Model("club_chair")
    m.box((0, 0, 0.13), (0.96, 0.92, 0.08), BRASS, "shell", 0.015)
    cushion(m, (0, -0.06, 0.32), (0.66, 0.74, 0.26), "3a55a3")
    for step in range(9):
        a = math.radians(-14 + step * 26)
        m.at(math.cos(a) * 0.4, math.sin(a) * 0.4 - 0.02, 0.5 + 0.1 * math.sin(max(a, 0)), math.degrees(a))
        cushion(m, (0, 0, 0), (0.16, 0.2, 0.62 + 0.24 * max(math.sin(a), 0) ** 2), "2f468a")
    m.at()
    legs(m, 0.36, 0.34, 0.1)
    return m


def club_table():
    m = Model("club_table")
    m.tube((0, 0, 0), (0, 0, 0.05), 0.32, BRASS, "shell", 18)
    m.tube((0, 0, 0.05), (0, 0, 0.52), 0.05, GOLD, "shell", 8)
    m.tube((0, 0, 0.52), (0, 0, 0.58), 0.52, MARBLE, "shell", 22)
    hoop(m, (0, 0, 0.55), 0.525, 0.022, GOLD, "shell", "z", 22, 4)
    lathe(m, [(0.06, 0.0), (0.11, 0.12), (0.05, 0.24), (0.0, 0.2)], ULTRA, "shell", 9, (0.12, 0.1, 0.58))
    for step in range(5):
        a = math.tau * step / 5
        m.ball((0.12 + math.cos(a) * 0.09, 0.1 + math.sin(a) * 0.09, 0.9), (0.13, 0.13, 0.11), (CREAM, VELVET)[step % 2], "cloth", 5)
    for x, y in ((-0.22, -0.16), (0.2, -0.24)):
        lathe(m, [(0.1, 0.0), (0.05, 0.01), (0.07, 0.09), (0.0, 0.03)], CREAM, "shell", 9, (x, y, 0.58))
    return m


def restoration():
    """A figure for the pediment gets her last leaf of gold, on a scaffold with a lamp."""
    m = Model("restoration")
    for x in (-1.0, 1.0):
        for y in (-0.6, 0.75):
            m.tube((x, y, 0), (x, y, 2.5), 0.035, STEEL, "metal", 6)
        m.tube((x, -0.6, 0.5), (x, 0.75, 1.5), 0.025, STEEL, "metal", 5)
    for z in (1.5, 2.46):
        for y in (-0.6, 0.75):
            m.tube((-1.0, y, z), (1.0, y, z), 0.028, STEEL, "metal", 5)
    m.box((0, 0.62, 1.54), (2.1, 0.42, 0.05), "b98a55", "wood", 0.01)
    m.box((0, 0, 0.14), (1.3, 1.0, 0.28), MARBLE, "shell", 0.02)
    m.box((0, 0, 0.32), (1.1, 0.84, 0.08), GOLD, "shell", 0.01)
    winged(m, Matrix.Translation((0, 0, 0.36)) @ Matrix.Rotation(math.radians(-90), 4, "Z"), 1.05, GOLD, "shell", 6)
    for x, color in ((-0.7, VELVET), (-0.46, GOLD), (0.55, CREAM)):
        m.tube((x, 0.6, 1.57), (x, 0.6, 1.76), 0.09, color, "shell", 9)
    m.at(0.95, -0.5, 2.3, 30, 0, -30)
    m.tube((0, 0, 0), (0, 0, 0.16), 0.17, GOLD, "shell", 10, 0.05)
    m.tube((0, 0, -0.01), (0, 0, 0.0), 0.14, LIGHT, "lamp", 10)
    m.at()
    m.box((0.95, -0.75, 0.16), (0.5, 0.4, 0.32), WALNUT, "wood", 0.02)
    return m


def models():
    for build in (
        airport_model, piano_covered, parts_trolley, press_wall, lectern, press_cameras, flood_lamp, orrery, club_chair, club_table,
        restoration, rug_round,
    ):
        yield calm(build(), 0.32)
    yield runner()


if __name__ == "__main__":
    export("meridian_hall", triangles(list(models())))
