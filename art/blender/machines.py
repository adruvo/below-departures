"""Everything the player builds, plus the openings that belong to the building.

A bag comes in at x = -0.5 and leaves at x = 0.5. Longer parts go on along x, wider ones to the
right (-y). The names are the ones `picture::models` hands to the view.
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bars  # noqa: E402
import bmesh  # noqa: E402
import ducts  # noqa: E402
import express  # noqa: E402
import gates  # noqa: E402
import harbour_lift  # noqa: E402
import tower  # noqa: E402
import vane  # noqa: E402
from belting import BRASS, GLOW, GRAPHITE, RAY, SHELL, STONE, STOREY, WIDTH, ZINC, bed, leg, offset_path, rail  # noqa: E402
from kit import BELT, DARK, LIMBS, STEEL, WHITE, Model, arc, export, line  # noqa: E402
from shapes import arrow, bow, chevron, oval  # noqa: E402

SPEEDS = {"belt": 1, "fast_belt": 2, "express_belt": 3}
"""As many chevrons on the side, see `rail`."""


def straight(kind, speed):
    m = Model(f"{kind}_straight")
    path = line((-0.5, 0, 0), (0.5, 0, 0))
    bed(m, path, 0, speed=speed)
    rail(m, path, 1, speed)
    rail(m, path, -1, speed)
    m.box((0, 0, 0.33), (0.98, 0.6, 0.12), DARK, "paint", 0.01)
    leg(m, 0.0)
    return m


def curve(kind, speed):
    """Comes in from the left, leaves in front."""
    m = Model(f"{kind}_left")
    corner = (0.5, 0.5)
    path = arc(corner, 0.5, 180, 270, 8)
    bed(m, path, 1, speed=speed)
    rail(m, path, -1, speed)
    inner = arc(corner, 0.5, 180, 270, 5)
    rail(m, inner, 1, speed)
    m.sweep([(-0.3, 0.27), (0.3, 0.27), (0.3, 0.4), (-0.3, 0.4)], arc(corner, 0.5, 180, 270, 5), DARK)
    m.at(0.146, 0.146, 0, 45)
    leg(m, 0.0, 0.0)
    m.at()
    return m


def merge(kind, speed, sides):
    """Bits: 1 back, 2 left, 4 right. A plate of rollers in the middle joins the belts."""
    m = Model(f"{kind}_merge{sides}")
    bed(m, line((0.2, 0, 0), (0.5, 0, 0)), 3, speed=speed)
    ways = ((1, 0, (-0.5, 0), (-0.2, 0)), (2, 1, (0, 0.5), (0, 0.2)), (4, 2, (0, -0.5), (0, -0.2)))
    for bit, lane, start, end in ways:
        path = line((*start, 0), (*end, 0))
        if sides & bit:
            bed(m, path, lane, speed=speed)
        else:
            x, y = start
            wall = line((-0.5, 0.37 if y > 0 else -0.37, 0), (0.5, 0.37 if y > 0 else -0.37, 0))
            if x:
                wall = line((-0.37, -0.5, 0), (-0.37, 0.5, 0))
            m.box(((wall[0][0][0] + wall[1][0][0]) / 2, (wall[0][0][1] + wall[1][0][1]) / 2, 0.385),
                  (0.075 if x else 1.0, 1.0 if x else 0.075, 0.375), GRAPHITE, "paint", 0.012)
    m.box((0, 0, 0.33), (0.96, 0.6, 0.12), DARK, "paint", 0.01)
    m.box((0, 0, 0.33), (0.6, 0.96, 0.12), DARK, "paint", 0.01)
    plate(m)
    corners(m)
    for index in range(speed):
        chevron(m, (-0.14 * (speed - 1) / 2 + index * 0.14, 0, BELT + 0.012), 0.17, WHITE, "paint", 0, 0.004)
    for x, y in ((-0.37, -0.37), (0.37, 0.37), (-0.37, 0.37), (0.37, -0.37)):
        m.box((x, y, 0.12), (0.05, 0.05, 0.24), STEEL, "metal", 0.006)
    return m


def plate(m, size=0.4):
    """Steel plate with rows of small rollers."""
    m.box((0, 0, BELT - 0.03), (size, size, 0.05), STEEL, "metal", 0.006)
    steps = (-0.135, -0.045, 0.045, 0.135)
    for x in steps:
        for y in steps:
            m.tube((x, y - 0.03, BELT - 0.006), (x, y + 0.03, BELT - 0.006), 0.018, DARK, "rubber", 6)


def corners(m, cap=ZINC):
    """Four corner posts keep the outline of a junction square."""
    for x in (-1, 1):
        for y in (-1, 1):
            m.box((x * 0.42, y * 0.42, 0.385), (0.16, 0.16, 0.375), GRAPHITE, "paint", 0.02)
            m.box((x * 0.42, y * 0.42, 0.578), (0.1, 0.1, 0.012), cap, "paint", 0.004)


def crossing():
    """The second belt runs from the left to the right."""
    m = Model("crossing")
    bed(m, line((-0.5, 0, 0), (-0.2, 0, 0)), 0)
    bed(m, line((0.2, 0, 0), (0.5, 0, 0)), 3)
    bed(m, line((0, 0.5, 0), (0, 0.2, 0)), 1)
    bed(m, line((0, -0.2, 0), (0, -0.5, 0)), 2)
    m.box((0, 0, 0.33), (0.96, 0.6, 0.12), DARK, "paint", 0.01)
    m.box((0, 0, 0.33), (0.6, 0.96, 0.12), DARK, "paint", 0.01)
    plate(m)
    corners(m, WHITE)
    for x, y in ((-0.37, -0.37), (0.37, 0.37), (-0.37, 0.37), (0.37, -0.37)):
        m.box((x, y, 0.12), (0.05, 0.05, 0.24), STEEL, "metal", 0.006)
    return m


def splitter():
    m = Model("splitter")
    bed(m, line((-0.5, 0, 0), (-0.2, 0, 0)), 0)
    bed(m, line((0.2, 0, 0), (0.5, 0, 0)), 3)
    bed(m, line((0, 0.2, 0), (0, 0.5, 0)), 1)
    bed(m, line((0, -0.2, 0), (0, -0.5, 0)), 2)
    m.box((0, 0, 0.33), (0.96, 0.6, 0.12), DARK, "paint", 0.01)
    m.box((0, 0, 0.33), (0.6, 0.96, 0.12), DARK, "paint", 0.01)
    # A turntable instead of the roller plate.
    m.tube((0, 0, BELT - 0.05), (0, 0, BELT - 0.002), 0.21, SHELL, "paint", 24, bevel=0.008)
    # Its sign: one way becomes three.
    m.tube((0, 0, BELT - 0.004), (0, 0, BELT + 0.004), 0.045, DARK, "paint", 14)
    for turn, x, y in ((0, 0.095, 0), (90, 0, 0.095), (-90, 0, -0.095)):
        arrow(m, (x, y, BELT - 0.004), 0.17, DARK, "paint", turn, 0.008)
    corners(m, STONE)
    for x, y in ((-0.37, -0.37), (0.37, 0.37), (-0.37, 0.37), (0.37, -0.37)):
        m.box((x, y, 0.12), (0.05, 0.05, 0.24), STEEL, "metal", 0.006)
    return m


def machine_base(m):
    """A belt tile with a heavy painted housing."""
    path = line((-0.5, 0, 0), (0.5, 0, 0))
    m.strip(line((-0.5, 0, 0), (0.0, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((0.0, 0, 0), (0.5, 0, 0)), WIDTH, BELT, 3)
    m.box((0, 0, 0.22), (0.96, 0.7, 0.4), GRAPHITE, "paint", 0.03, 2)
    m.box((0, 0, 0.02), (0.9, 0.76, 0.04), DARK, "rubber", 0.01)
    return path


def reader():
    m = Model("reader")
    path = machine_base(m)
    rail(m, path, 1, None)
    rail(m, path, -1, None)
    # The arch the bags pass under.
    for y in (-0.44, 0.44):
        m.box((0, y, 0.62), (0.26, 0.1, 0.9), SHELL, "paint", 0.03, 2)
        m.box((0, y * 0.875, 0.72), (0.08, 0.012, 0.3), "8fe9f2", "lamp", 0)
        m.box((0.135, y, 0.62), (0.012, 0.05, 0.6), GRAPHITE, "paint", 0)
    m.box((0, 0, 1.1), (0.32, 0.98, 0.14), SHELL, "paint", 0.03, 2)
    m.box((0, 0, 1.03), (0.1, 0.5, 0.012), "8fe9f2", "lamp", 0)
    m.box((0, 0, 1.2), (0.18, 0.44, 0.06), GRAPHITE, "paint", 0.015)
    # Its sign: the bars of a tag.
    for y, wide in ((-0.16, 0.045), (-0.1, 0.02), (-0.055, 0.02), (0.0, 0.045), (0.065, 0.02), (0.11, 0.035), (0.165, 0.02)):
        m.box((0, y, 1.234), (0.13, wide, 0.01), RAY, "lamp", 0)
    for y in (-0.36, 0.36):
        m.tube((0.05, y, 1.17), (0.05, y, 1.3), 0.012, STEEL, "metal", 6)
    return m


def diverter():
    """Pushes to the right. The arm is hinged at the upstream end on the left."""
    m = Model("diverter")
    path = machine_base(m)
    rail(m, path, 1)
    m.strip(line((0, -0.0, 0), (0, -0.5, 0)), WIDTH, BELT + 0.002, 1)
    m.box((-0.42, -0.37, 0.43), (0.16, 0.075, 0.29), GRAPHITE, "paint", 0.012)
    m.box((0.42, -0.37, 0.43), (0.16, 0.075, 0.29), GRAPHITE, "paint", 0.012)
    # Motor housing with the lamp, on the left where the arm is hinged.
    m.box((-0.3, 0.5, 0.42), (0.36, 0.2, 0.62), SHELL, "paint", 0.03, 2)
    m.box((-0.3, 0.5, 0.76), (0.24, 0.12, 0.07), DARK, "paint", 0.015)
    m.tube((-0.3, 0.5, 0.79), (-0.3, 0.5, 0.86), 0.05, "ffb020", "lamp", 12, 0.04)
    m.box((-0.3, 0.605, 0.4), (0.24, 0.012, 0.06), DARK, "hazard", 0)
    m.box((-0.3, 0.605, 0.55), (0.2, 0.012, 0.1), GRAPHITE, "paint", 0)
    pivot = (-0.36, -0.35)
    m.box((0.08, 0.33, BELT + 0.13), (0.88, 0.035, 0.14), SHELL, "arm", 0.012, uv=pivot)
    m.box((0.08, 0.309, BELT + 0.13), (0.84, 0.012, 0.09), DARK, "arm", 0, uv=pivot)
    # It swings: the one part here with stripes.
    for step in range(5):
        m.box((-0.24 + step * 0.16, 0.33, BELT + 0.203), (0.08, 0.032, 0.008), "b8953f" if step % 2 == 0 else DARK, "arm", 0, uv=pivot)
    m.tube((-0.36, 0.35, BELT), (-0.36, 0.35, BELT + 0.27), 0.055, STEEL, "metal", 12, bevel=0.01)
    return m


def lens(m, x, y, z, size):
    """The sign of those who look into bags: a magnifying glass, readable from above."""
    m.at(x, y, z, 45, 90)
    bow(m, oval((0, size * 0.14), (size * 0.27, size * 0.27), 2, 18), 0, 0.012, size * 0.1, DARK if z > 1 else WHITE, closed=True)
    m.box((0, 0, -size * 0.36), (0.012, size * 0.13, size * 0.42), DARK if z > 1 else WHITE, "paint", 0)
    m.at()


def scanner():
    """Three tiles. Suspicious bags leave to the right in the middle."""
    m = Model("scanner")
    m.strip(line((-0.5, 0, 0), (1.0, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((1.0, 0, 0), (2.5, 0, 0)), WIDTH, BELT, 3)
    m.strip(line((1.0, 0, 0), (1.0, -0.5, 0)), WIDTH, BELT + 0.002, 1)
    path = line((-0.5, 0, 0), (2.5, 0, 0))
    rail(m, path, 1, None)
    for start, end in ((-0.5, 0.66), (1.34, 2.5)):
        rail(m, line((start, 0, 0), (end, 0, 0)), -1, None)
    m.box((1.0, 0, 0.22), (2.9, 0.72, 0.42), GRAPHITE, "paint", 0.03, 2)
    # The tunnel: two shells with a yellow band, open to the right in the middle.
    for x, long in ((0.13, 1.06), (1.87, 1.06)):
        for y in (-0.44, 0.44):
            m.box((x, y, 0.8), (long, 0.1, 0.66), SHELL, "paint", 0.04, 2)
        m.box((x, 0, 1.16), (long, 0.98, 0.12), SHELL, "paint", 0.05, 3)
    m.box((1.0, 0.44, 0.8), (0.72, 0.1, 0.66), SHELL, "paint", 0.02)
    m.box((1.0, 0, 1.2), (0.84, 1.0, 0.2), GRAPHITE, "paint", 0.05, 3)
    m.box((1.0, 0, 1.32), (0.5, 0.6, 0.06), STONE, "paint", 0.02)
    m.tube((1.0, 0, 1.35), (1.0, 0, 1.47), 0.085, "ff5a3c", "lamp", 16, 0.07)
    m.box((1.0, -0.505, 1.12), (0.5, 0.014, 0.05), "ff5a3c", "lamp", 0)
    for x in (-0.38, 2.38):
        # Rubber curtains.
        for step in range(7):
            y = -0.33 + step * 0.11
            m.box((x, y, 0.83), (0.018, 0.1, 0.54), DARK, "rubber", 0.003)
        m.box((x, 0, 1.13), (0.1, 0.84, 0.05), DARK, "rubber", 0.01)
    for x in (0.15, 1.85):
        for y in (-0.495, 0.495):
            m.box((x, y, 0.86), (0.7, 0.012, 0.05), GRAPHITE, "paint", 0)
    lens(m, 0.14, 0, 1.24, 0.42)
    m.box((1.86, -0.52, 1.16), (0.42, 0.06, 0.26), DARK, "paint", 0.015)
    m.box((1.86, -0.553, 1.16), (0.36, 0.008, 0.2), "57ffb0", "screen", 0)
    for x in (1.5, 2.1):
        m.box((x, 0, 1.225), (0.3, 0.5, 0.02), STONE, "paint", 0.006)
    return m


def hair_on(m, color, style):
    """Hair with a line of its own: high over the forehead, low in the neck. Its rim goes into the head, so that
    no gap shows between the two, however near somebody looks."""
    if style == "helmet":
        m.ball((0, 0, 0.725), (0.232, 0.232, 0.2), color, "paint", 12)
        m.tube((0.012, 0, 0.722), (0.012, 0, 0.734), 0.128, color, "paint", 14)
        return
    count = 14
    low = -42 if style in ("long", "bob") else -30
    part = bmesh.new()
    rings = []
    for share, reach in ((0.0, 0.092), (0.0, 0.112), (0.3, 0.116), (0.65, 0.114), (0.9, 0.111)):
        ring = []
        for step in range(count):
            angle = math.tau * step / count
            edge = (30 + low) / 2 + (30 - low) / 2 * math.cos(angle)
            up = math.radians(edge + (90 - edge) * share)
            ring.append(part.verts.new((math.cos(angle) * math.cos(up) * reach - 0.004, math.sin(angle) * math.cos(up) * reach, 0.7 + math.sin(up) * reach * 1.04)))
        rings.append(ring)
    for under, over in zip(rings, rings[1:]):
        for step in range(count):
            following = (step + 1) % count
            part.faces.new((under[step], under[following], over[following], over[step]))
    part.faces.new(rings[-1])
    m._add(part, color, "cloth")
    if style == "bun":
        m.ball((-0.1, 0, 0.775), (0.1, 0.1, 0.1), color, "cloth", 8)
    elif style == "long":
        m.box((-0.082, 0, 0.6), (0.07, 0.17, 0.2), color, "cloth", 0.03, 2)
    elif style == "bob":
        for side in (-1, 1):
            m.box((-0.02, side * 0.098, 0.665), (0.11, 0.035, 0.12), color, "cloth", 0.015)
    elif style == "cap":
        m.box((0.115, 0, 0.752), (0.1, 0.14, 0.016), color, "cloth", 0.006)


def person(m, x, y, turn, jacket, trousers="2c3340", skin="d9a066", hair="4a2f22", vest=None, style="short", cloth="cloth"):
    """A small round figure, as tall as one and a half tiles would make a toy."""
    m.at(x, y, 0, turn)
    for side, leg in ((-0.055, "leg_a"), (0.055, "leg_b")):
        m.limb = LIMBS[leg]
        # Two pieces, so that a knee can bend.
        m.box((0, side, 0.24), (0.1, 0.085, 0.17), trousers, "cloth", 0.025)
        m.box((0, side, 0.1), (0.092, 0.08, 0.15), trousers, "cloth", 0.02)
        m.box((0.02, side, 0.025), (0.15, 0.09, 0.05), DARK, "rubber", 0.018)
    m.limb = 0
    m.box((0, 0, 0.44), (0.16, 0.25, 0.28), jacket, cloth, 0.06, 2)
    if vest:
        m.box((0, 0, 0.46), (0.172, 0.262, 0.2), vest, "cloth", 0.05, 2)
        m.box((0, 0, 0.44), (0.176, 0.266, 0.03), WHITE, "paint", 0.01)
    for side, arm in ((-0.155, "arm_a"), (0.155, "arm_b")):
        m.limb = LIMBS[arm]
        m.tube((0, side, 0.54), (0.06, side * 1.08, 0.34), 0.036, jacket, cloth, 7)
        m.ball((0.065, side * 1.08, 0.32), (0.07, 0.07, 0.07), skin, "cloth", 7)
    m.limb = LIMBS["head"]
    m.ball((0, 0, 0.7), (0.2, 0.2, 0.21), skin, "cloth", 11)
    hair_on(m, hair, style)
    m.limb = 0
    m.at()


def second_look():
    """Two by two: the belt on the left row, the table on the right one."""
    m = Model("second_look")
    m.strip(line((-0.5, 0, 0), (1.0, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((1.0, 0, 0), (1.5, 0, 0)), WIDTH, BELT, 3)
    path = line((-0.5, 0, 0), (1.5, 0, 0))
    rail(m, path, 1)
    m.box((0.5, 0, 0.22), (1.9, 0.68, 0.42), GRAPHITE, "paint", 0.03, 2)
    m.box((0.5, -0.52, 0.47), (1.3, 0.42, 0.05), STEEL, "metal", 0.012)
    for x in (-0.08, 1.08):
        m.box((x, -0.52, 0.23), (0.06, 0.36, 0.44), GRAPHITE, "paint", 0.012)
    # An open case with too many socks.
    m.box((0.32, -0.54, 0.53), (0.42, 0.28, 0.08), "5d5a55", "shell", 0.03, 2)
    for x, y, color in ((0.22, -0.5, "9a8c72"), (0.32, -0.58, WHITE), (0.42, -0.5, "77716a"), (0.36, -0.6, "b9b2a4")):
        m.ball((x, y, 0.575), (0.12, 0.09, 0.06), color, "cloth", 8)
    m.box((0.95, -0.5, 0.68), (0.05, 0.3, 0.24), DARK, "paint", 0.012)
    m.box((0.922, -0.5, 0.68), (0.008, 0.25, 0.19), "57ffb0", "screen", 0)
    m.box((0.95, -0.5, 0.53), (0.12, 0.12, 0.08), DARK, "paint", 0.012)
    m.tube((-0.1, -0.36, 0.49), (-0.1, -0.36, 1.02), 0.018, STEEL, "metal", 8)
    m.tube((-0.1, -0.36, 1.02), (0.25, -0.42, 1.1), 0.014, STEEL, "metal", 8)
    m.tube((0.27, -0.42, 1.12), (0.27, -0.42, 1.03), 0.05, SHELL, "paint", 14, 0.11)
    m.tube((0.27, -0.42, 1.035), (0.27, -0.42, 1.025), 0.1, "ffd9a0", "lamp", 14)
    m.box((0.5, -1.06, 0.012), (1.8, 0.76, 0.024), STONE, "rubber", 0)
    m.box((0.5, -1.06, 0.016), (1.7, 0.66, 0.024), "4a4a4a", "rubber", 0)
    lens(m, 1.05, -1.06, 0.03, 0.5)
    person(m, 0.3, -1.02, 90, "4b5058", vest="cfc7ae")
    return m


def rebooking_desk():
    """Two by two: the belt on the left row, on the right one a counter whose stamp swings over the belt."""
    m = Model("rebooking_desk")
    m.strip(line((-0.5, 0, 0), (1.0, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((1.0, 0, 0), (1.5, 0, 0)), WIDTH, BELT, 3)
    rail(m, line((-0.5, 0, 0), (1.5, 0, 0)), 1)
    m.box((0.5, 0, 0.22), (1.9, 0.68, 0.42), GRAPHITE, "paint", 0.03, 2)
    # The counter, with a drawer for every airline.
    m.box((0.5, -0.58, 0.32), (1.86, 0.36, 0.62), SHELL, "paint", 0.03, 2)
    m.box((0.5, -0.58, 0.655), (1.94, 0.44, 0.05), "8c8374", "wood", 0.014)
    for step in range(5):
        x = -0.24 + step * 0.37
        m.box((x, -0.765, 0.4), (0.3, 0.014, 0.17), STONE, "paint", 0.004)
        m.box((x, -0.776, 0.4), (0.1, 0.016, 0.025), BRASS, "metal", 0)
    # The printer, and the strip of new tags that hangs out of it.
    m.box((1.12, -0.6, 0.8), (0.36, 0.28, 0.24), GRAPHITE, "paint", 0.03, 2)
    m.box((1.12, -0.6, 0.93), (0.24, 0.05, 0.02), DARK, "rubber", 0)
    m.box((1.12, -0.448, 0.74), (0.15, 0.012, 0.2), WHITE, "paint", 0)
    for z, wide in ((0.8, 0.11), (0.775, 0.08), (0.75, 0.11), (0.7, 0.06)):
        m.box((1.12, -0.44, z), (wide, 0.006, 0.012), DARK, "paint", 0)
    m.tube((1.24, -0.6, 0.92), (1.24, -0.6, 0.97), 0.035, "ffb020", "lamp", 12)
    # The stamp lies beside the belt and swings over it when a bag gets its tag.
    pivot = (-0.02, 0.4)
    m.tube((-0.02, -0.4, 0.66), (-0.02, -0.4, 1.02), 0.05, STEEL, "metal", 12, bevel=0.01)
    m.box((0.3, -0.4, 0.98), (0.68, 0.06, 0.055), WHITE, "arm", 0.012, uv=pivot)
    m.box((0.3, -0.4, 1.01), (0.5, 0.03, 0.012), DARK, "arm", 0, uv=pivot)
    m.box((0.6, -0.4, 0.92), (0.2, 0.17, 0.1), GRAPHITE, "arm", 0.02, uv=pivot)
    m.box((0.6, -0.4, 0.855), (0.16, 0.13, 0.03), BRASS, "arm", 0.006, uv=pivot)
    m.box((0.5, -1.13, 0.016), (1.8, 0.66, 0.024), "4a4a4a", "rubber", 0)
    # The board on its post: the hands of a clock, and the arrow that goes round once more.
    m.tube((1.32, -1.26, 0), (1.32, -1.26, 1.3), 0.03, STEEL, "metal", 10)
    m.at(1.32, -1.26, 1.34, 90, -16)
    m.box((0, 0, 0), (0.62, 0.62, 0.05), GRAPHITE, "paint", 0.02)
    rounds = [(math.cos(a) * 0.2, math.sin(a) * 0.2) for a in (math.radians(60 - step * 18) for step in range(16))]
    for (ax, ay), (bx, by) in zip(rounds, rounds[1:]):
        m.tube((ax, ay, 0.034), (bx, by, 0.034), 0.024, WHITE, "paint", 6)
    arrow(m, (rounds[-1][0], rounds[-1][1], 0.03), 0.2, WHITE, "paint", 60 - 15 * 18 - 90, 0.012)
    m.box((0, 0.055, 0.034), (0.034, 0.13, 0.012), WHITE, "paint", 0)
    m.box((0.045, 0, 0.034), (0.11, 0.034, 0.012), WHITE, "paint", 0)
    m.at()
    person(m, 0.45, -1.06, 90, "38526b", vest="b9b2a4", style="long")
    return m


def store():
    """Five tiles of rack with three floors. A bag climbs the ramp, rolls forward on top, back in
    the middle and forward again on the belt, where a gate holds it (see STORE_LEGS in shape.rs).
    The upper floors are only rails and thin rollers, so that everything can be seen."""
    m = Model("store")
    frame = ZINC
    path = line((-0.5, 0, 0), (4.5, 0, 0))
    m.strip(line((-0.5, 0, 0), (4.0, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((4.0, 0, 0), (4.5, 0, 0)), WIDTH, BELT, 3)
    m.strip(line((-0.35, 0, 0), (0.5, 0, 1.3)), WIDTH * 0.8, BELT, 0)
    for side in (-1, 1):
        rail(m, path, side)
        for x in (0.62, 2.3, 4.0):
            m.box((x, side * 0.43, 1.0), (0.036, 0.034, 2.0), frame, "paint", 0.008)
        for floor, start in ((0.65, 0.8), (1.3, 0.5)):
            m.box(((start + 4.3) / 2, side * 0.36, BELT + floor - 0.03), (4.3 - start, 0.026, 0.045), frame, "paint", 0.006)
    for floor, start in ((0.65, 0.95), (1.3, 0.65)):
        for step in range(11):
            m.box((start + step * (4.2 - start) / 10, 0, BELT + floor - 0.02), (0.036, 0.7, 0.024), "6f7274", "paint", 0)
    m.box((2.0, 0, 0.33), (4.9, 0.6, 0.12), DARK, "paint", 0.01)
    for x in range(5):
        leg(m, x)
    # Gate with the lift for bags behind it, and its lamp.
    m.box((4.36, 0, 2.2), (0.2, 0.98, 0.14), GRAPHITE, "paint", 0.03, 2)
    m.box((4.465, 0, 2.2), (0.012, 0.34, 0.05), GLOW, "lamp", 0)
    m.box((4.36, 0, 2.275), (0.05, 0.3, 0.012), GLOW, "lamp", 0)
    for y in (-0.46, 0.46):
        m.box((4.36, y, 1.1), (0.14, 0.07, 2.2), GRAPHITE, "paint", 0.02)
    return m


LIFT = "9b9a95"
SLIDE = SHELL


def lift(name, way):
    """A cabin between two floors. `way` is 1 when bags go up from here and -1 when they go down."""
    m = Model(name)
    low, high = min(0.0, way * STOREY), max(0.0, way * STOREY)
    for x in (-0.44, 0.44):
        for y in (-0.44, 0.44):
            m.box((x, y, (low + high) / 2 + 0.75), (0.07, 0.07, high - low + 1.5), LIFT, "paint", 0.012)
    for height in (low + 0.06, low + 1.44, high - 0.14, high + 1.44):
        for side in (-0.44, 0.44):
            m.box((0, side, height), (0.88, 0.06, 0.07), LIFT, "paint", 0.012)
    for side in (-0.44, 0.44):
        m.box((side, 0, high + 1.44), (0.06, 0.88, 0.07), LIFT, "paint", 0.012)
    # The chain on both sides, the motor on top.
    for side in (-0.4, 0.4):
        m.tube((0, side, low + 0.1), (0, side, high + 1.4), 0.018, STEEL, "metal", 8)
    m.box((0, 0, high + 1.54), (0.5, 0.62, 0.18), GRAPHITE, "paint", 0.03, 2)
    m.tube((0, -0.36, high + 1.54), (0, 0.36, high + 1.54), 0.06, STEEL, "metal", 12)
    m.box((-0.26, 0, high + 1.54), (0.02, 0.3, 0.06), GLOW, "lamp", 0)
    # Doorsteps: in on this floor, out on the other.
    for x, height in ((-0.47, 0.0), (0.45, way * STOREY)):
        m.box((x, 0, height + BELT - 0.03), (0.1, WIDTH, 0.05), STEEL, "metal", 0.012)
        m.box((x, 0, height + 0.25), (0.06, 0.6, 0.42), GRAPHITE, "paint", 0.012)
    travel = (0.0, way * STOREY)
    for center, size, color in (
        ((0, 0, BELT - 0.045), (0.8, 0.72, 0.07), DARK),
        ((0, 0.35, BELT + 0.03), (0.8, 0.03, 0.1), LIFT),
        ((0, -0.35, BELT + 0.03), (0.8, 0.03, 0.1), LIFT),
    ):
        m.box(center, size, color, "car", 0.012, uv=travel)
    return m


def spiral():
    """A slide around a post, two rounds down. The origin is upstairs, where bags come in."""
    m = Model("spiral")
    turn = arc((0.5, -0.5), 0.5, 90, 90 - 720, 72)
    drop = STOREY / (len(turn) - 1)
    down = [((x, y, -step * drop), heading) for step, ((x, y, _), heading) in enumerate(turn)]
    path = line((-0.5, 0, 0), (0.5, 0, 0))[:1] + down + line((0.5, 0, -STOREY), (1.5, 0, -STOREY))[1:]
    bottom = [(-0.34, -0.05), (0.34, -0.05), (0.34, 0.0), (-0.34, 0.0)]
    m.sweep([(y, z + BELT) for y, z in bottom], path, STEEL, "metal")
    for side in (-1, 1):
        lip = [(-0.02, -0.06), (0.02, -0.06), (0.02, 0.16), (-0.02, 0.16)]
        m.sweep([(side * 0.36 + y, z + BELT) for y, z in lip], path, SLIDE)
    m.tube((0.5, -0.5, -STOREY), (0.5, -0.5, BELT + 0.42), 0.075, GRAPHITE, "paint", 16)
    m.ball((0.5, -0.5, BELT + 0.45), (0.1, 0.1, 0.1), BRASS)
    m.tube((0.5, -0.5, -STOREY), (0.5, -0.5, -STOREY + 0.06), 0.3, GRAPHITE, "paint", 20)
    # Arms that carry the slide.
    for index in range(4, 72, 9):
        (x, y, z), _ = down[index]
        out = (0.5 + (x - 0.5) * 1.6, -0.5 + (y + 0.5) * 1.6)
        m.tube((0.5, -0.5, z + BELT - 0.09), (out[0], out[1], z + BELT - 0.07), 0.022, STEEL, "metal", 6)
    # A collar where it goes through the upper floor.
    hole = arc((0.5, -0.5), 0.96, 0, 360, 40)
    m.sweep([(-0.03, 0.0), (0.03, 0.0), (0.03, 0.07), (-0.03, 0.07)], hole, STONE, caps=False)
    leg(m, -0.25)
    m.box((1.2, 0, -STOREY + 0.24), (0.07, 0.6, 0.44), GRAPHITE, "paint", 0.012)
    return m


TRACK = [(-0.05, 0.28), (0.05, 0.28), (0.05, 0.4), (-0.05, 0.4)]


def track_bed(m, path):
    for across in (-0.22, 0.22):
        m.sweep(TRACK, offset_path(path, across), STEEL, "metal")
    m.sweep([(-0.03, 0.27), (0.03, 0.27), (0.03, 0.36), (-0.03, 0.36)], path, SHELL)
    m.sweep([(-0.3, 0.2), (0.3, 0.2), (0.3, 0.28), (-0.3, 0.28)], path, DARK)


def track_straight():
    m = Model("sorter_track_straight")
    track_bed(m, line((-0.5, 0, 0), (0.5, 0, 0)))
    leg(m, 0.0)
    return m


def track_curve():
    m = Model("sorter_track_left")
    track_bed(m, arc((0.5, 0.5), 0.5, 180, 270, 7))
    m.at(0.146, 0.146, 0, 45)
    leg(m, 0.0)
    m.at()
    return m


def sorter_exit():
    """A slide on the right that takes bags off their trays."""
    m = Model("sorter_exit")
    track_bed(m, line((-0.5, 0, 0), (0.5, 0, 0)))
    leg(m, 0.0)
    m.strip(line((0, -0.3, 0.02), (0, -0.5, 0)), 0.62, BELT, 1)
    for x in (-0.42, 0.42):
        m.box((x, -0.42, 0.45), (0.09, 0.18, 0.36), GRAPHITE, "paint", 0.015)
    m.box((0, 0.42, 0.52), (0.5, 0.1, 0.36), SHELL, "paint", 0.025, 2)
    m.box((0, 0.42, 0.72), (0.3, 0.05, 0.04), GLOW, "lamp", 0.008)
    m.box((0, 0.475, 0.5), (0.3, 0.012, 0.16), GRAPHITE, "paint", 0)
    return m


def tray():
    m = Model("tray")
    m.box((0, 0, -0.075), (0.8, 0.6, 0.05), DARK, "paint", 0.02)
    m.box((0, 0, -0.045), (0.84, 0.66, 0.025), "3d434e", "paint", 0.01)
    for y in (-0.32, 0.32):
        m.box((0, y, -0.02), (0.84, 0.03, 0.05), SHELL, "paint", 0.01)
    for x in (-0.41, 0.41):
        m.box((x, 0, -0.02), (0.03, 0.64, 0.05), "3d434e", "paint", 0.01)
    m.box((0, 0, -0.03), (0.7, 0.5, 0.012), "1f2228", "rubber", 0.004)
    return m


def lost_found():
    """Two by two. Whatever comes in goes on the shelf, sometimes for years."""
    m = Model("lost_found")
    m.strip(line((-0.5, 0, 0), (0.1, 0, 0)), WIDTH, BELT, 0)
    m.box((0.5, -0.5, 0.05), (1.94, 1.94, 0.1), GRAPHITE, "paint", 0.02)
    m.box((-0.2, 0, 0.28), (0.56, 0.7, 0.36), GRAPHITE, "paint", 0.02)
    m.box((0.5, 0.44, 0.78), (1.94, 0.08, 1.4), STONE, "paint", 0.03, 2)
    m.box((1.44, -0.5, 0.78), (0.08, 1.94, 1.4), STONE, "paint", 0.03, 2)
    m.box((0.5, 0.38, 1.36), (1.8, 0.03, 0.2), WHITE, "paint", 0.01)
    for height in (0.42, 0.86):
        m.box((0.98, -0.5, height), (0.84, 1.8, 0.05), "8c8374", "wood", 0.01)
    things = (
        (0.8, 0.05, 0.42, (0.3, 0.42, 0.24), "5d5a55", "shell"), (0.85, -0.45, 0.42, (0.36, 0.3, 0.32), "8d846f", "cloth"),
        (0.8, -0.95, 0.42, (0.34, 0.4, 0.2), "47443f", "shell"), (0.95, -0.1, 0.86, (0.4, 0.3, 0.2), "b5ab97", "cloth"),
        (0.95, -0.62, 0.86, (0.3, 0.42, 0.26), "a08f74", "cloth"), (0.95, -1.1, 0.86, (0.34, 0.26, 0.3), "66635f", "shell"),
    )
    for x, y, z, size, color, mat in things:
        m.box((x, y, z + 0.025 + size[2] / 2), size, color, mat, 0.05, 2)
    # An umbrella and a trumpet nobody ever asked for.
    m.tube((0.42, 0.2, 0.1), (0.5, 0.32, 0.95), 0.045, "2b2a2a", "cloth", 8, 0.015)
    m.tube((0.2, 0.3, 1.0), (0.56, 0.3, 1.0), 0.014, BRASS, "metal", 8)
    m.tube((0.56, 0.3, 1.0), (0.68, 0.3, 1.0), 0.02, BRASS, "metal", 12, 0.085)
    m.box((0.1, -1.1, 0.4), (0.9, 0.5, 0.62), WHITE, "paint", 0.04, 2)
    m.box((0.1, -1.1, 0.73), (0.98, 0.58, 0.05), "8c8374", "wood", 0.015)
    m.tube((-0.15, -1.1, 0.755), (-0.15, -1.1, 0.82), 0.07, BRASS, "metal", 14, 0.03)
    m.plate((0.1, -1.355, 0.42), (0.4, 0.4), "back", WHITE, "symbol")
    # The question everybody asks here, big enough to read it from above.
    m.at(0.5, 0.36, 1.66, 90, -40)
    m.box((0, 0, 0), (0.62, 0.62, 0.05), GRAPHITE, "paint", 0.02)
    m.plate((0, 0, 0.027), (0.54, 0.54), "up", WHITE, "symbol")
    m.at()
    return m


def chute():
    """The belt climbs into the wall under a stand."""
    m = Model("chute")
    m.strip(line((-0.5, 0, 0), (0.5, 0, 0.35)), WIDTH, BELT, 0)
    for side in (-1, 1):
        rail(m, line((-0.5, 0, 0), (0.5, 0, 0.35)), side)
        m.box((0.36, side * 0.62, 1.2), (0.3, 0.24, 2.4), GRAPHITE, "paint", 0.03, 2)
        m.box((0.2, side * 0.62, 1.2), (0.012, 0.05, 1.9), SHELL, "paint", 0)
    m.box((0.36, 0, 2.35), (0.36, 1.5, 0.7), GRAPHITE, "paint", 0.04, 2)
    m.box((0.42, 0, 1.0), (0.12, 1.0, 2.0), "08090b", "rubber", 0)
    m.box((0.05, 0, 0.3), (0.86, 0.66, 0.3), DARK, "paint", 0.015)
    m.box((0.165, 0, 1.93), (0.02, 0.9, 0.05), "57ffb0", "lamp", 0)
    return m


def chute_door():
    """Rolls up when the chute opens. The origin is at its lower edge."""
    m = Model("chute_door")
    for step in range(9):
        m.box((0.26, 0, 0.075 + step * 0.15), (0.05, 0.98, 0.14), STEEL, "metal", 0.018)
    m.box((0.25, 0, 0.03), (0.07, 0.98, 0.06), DARK, "hazard", 0.01)
    return m


def source():
    """Bags slide down from the check-in hall above."""
    m = Model("source")
    m.strip(line((-0.5, 0, 0.6), (0.5, 0, 0)), WIDTH, BELT, 3)
    for side in (-1, 1):
        rail(m, line((-0.5, 0, 0.6), (0.5, 0, 0)), side)
        m.box((-0.36, side * 0.62, 1.2), (0.3, 0.24, 2.4), GRAPHITE, "paint", 0.03, 2)
        m.box((-0.2, side * 0.62, 1.2), (0.012, 0.05, 1.9), SHELL, "paint", 0)
    m.box((-0.36, 0, 2.3), (0.36, 1.5, 0.6), GRAPHITE, "paint", 0.04, 2)
    m.box((-0.42, 0, 1.0), (0.12, 1.0, 2.0), "08090b", "rubber", 0)
    m.box((-0.05, 0, 0.3), (0.86, 0.66, 0.3), DARK, "paint", 0.015)
    for step in range(7):
        m.box((-0.3, -0.42 + step * 0.14, 1.72), (0.018, 0.12, 0.42), DARK, "rubber", 0.003)
    return m


def cap():
    """End roller of a belt that leads nowhere."""
    m = Model("cap")
    m.tube((0.5, -0.33, BELT - 0.045), (0.5, 0.33, BELT - 0.045), 0.045, STEEL, "metal", 14)
    m.box((0.53, 0, BELT + 0.05), (0.03, 0.82, 0.06), DARK, "hazard", 0.008)
    return m


def models():
    for kind, stripe in SPEEDS.items():
        yield straight(kind, stripe)
        left = curve(kind, stripe)
        yield left.mirrored(f"{kind}_right")
        yield left
        for sides in (3, 5, 6, 7):
            yield merge(kind, stripe, sides)
    watching = (vane.watching(diverter(), 0.18, 0.45, 0.57), vane.watching(sorter_exit(), 0.0, 0.42, 0.72))
    for model in (crossing(), diverter(), scanner(), sorter_exit(), *watching):
        yield model.mirrored(f"{model.name}_mirrored")
        yield model
    curved = track_curve()
    yield curved.mirrored("sorter_track_right")
    yield curved
    yield lift("lift_up", 1)
    yield lift("lift_down", -1)
    for build in (splitter, reader, second_look, rebooking_desk, store, track_straight, tray, lost_found, spiral, chute, chute_door, source, cap):
        yield build()
    for topic in (tower, express, gates, harbour_lift, ducts, bars):
        yield from topic.models()


def right_curve_lane(model):
    """The mirrored curve comes in from the right, which is lane 2."""
    for face in model.mesh.faces:
        for loop in face.loops:
            info = loop[model.info].uv
            if info[0] == 1:
                loop[model.info].uv = (2, info[1])
    return model


if __name__ == "__main__":
    built = [right_curve_lane(m) if m.name.endswith("belt_right") else m for m in models()]
    export("machines", built)
