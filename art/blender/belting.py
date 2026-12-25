"""What all machines share: their paints, the skirts, legs and rubber of a belt, and the height of a
floor.

Machines are neutral, so that the bags are the only strong colour in the hall. No larger surface has
more than a trace of a hue; colour is left to small lamps, and stripes to what can really hurt.
"""

import math

from kit import BELT, DARK, STEEL, WHITE
from shapes import chevron

SHELL, STONE, GRAPHITE = "dedad0", "a7a298", "343436"
"""Housings, their darker parts, frames."""
ZINC, BRASS = "8f9294", "a08c62"
GLOW, RAY = "fff0dc", "dcf4f4"
"""Lamps: warm for places, cool for eyes that read."""

WIDTH = 0.62
RAIL = 0.37
STOREY = 2.6
"""Height of the upper floor above the lower one, as in sim::geometry."""

SKIRT = [(-0.045, -0.3), (0.03, -0.3), (0.03, 0.05), (0.018, 0.075), (-0.03, 0.075), (-0.045, 0.06)]
FLANGES = {
    1: (),
    2: ([(0.028, 0.0), (0.075, 0.0), (0.085, 0.012), (0.075, 0.024), (0.028, 0.024)],),
    3: (
        [(0.028, 0.018), (0.085, 0.018), (0.1, 0.034), (0.085, 0.05), (0.028, 0.05)],
        [(0.028, -0.27), (0.07, -0.27), (0.08, -0.255), (0.07, -0.24), (0.028, -0.24)],
    ),
}
"""Ledges along the edge of a belt: the faster it runs, the more of them."""
RUBBERS = {1: DARK, 2: "30343a", 3: "565b62"}
"""The shader counts the arrows by these, see `belt_surface`."""
SIDES = {1: GRAPHITE, 2: "7b8084", 3: "d8d4c8"}
"""The faster a belt runs, the paler are its sides: seen from far above, where no chevron is."""


def flip(profile):
    return [(-y, z) for y, z in reversed(profile)]


def shifted(path, height):
    return [((p[0], p[1], p[2] + height), heading) for p, heading in path]


def offset_path(path, across):
    moved = []
    for (x, y, z), heading in path:
        rad = math.radians(heading)
        moved.append(((x - math.sin(rad) * across, y + math.cos(rad) * across, z), heading))
    return moved


def rail(m, path, side, speed=0):
    """One side of a belt. `speed` 1 to 3 gives it as many chevrons, and the ledges of its kind."""
    edge = shifted(offset_path(path, RAIL * side), BELT)
    m.sweep(SKIRT if side > 0 else flip(SKIRT), edge, SIDES.get(speed, GRAPHITE))
    for ledge in FLANGES.get(speed, ()):
        m.sweep(ledge if side > 0 else flip(ledge), edge, ZINC, "metal")
    if speed:
        _marks(m, path, side, speed)


def _marks(m, path, side, count):
    """Pale chevrons in the middle of a side, lying on it even where the belt bends."""
    steps = [math.dist(a[0], b[0]) for a, b in zip(path, path[1:])]
    face = RAIL + 0.031
    for index in range(count):
        # The outer side of a bend is longer than its middle.
        way = sum(steps) / 2 + (index - (count - 1) / 2) * 0.13
        for (a, heading), (b, after), step in zip(path, path[1:], steps):
            if way <= step or b is path[-1][0]:
                break
            way -= step
        share = way / step
        turn = heading + (after - heading) * share
        x, y, z = (p + (q - p) * share for p, q in zip(a, b))
        rad = math.radians(turn)
        m.at(x - math.sin(rad) * face * side, y + math.cos(rad) * face * side, z + BELT - 0.105, turn, 0, -90 * side)
        chevron(m, (0, 0, 0), 0.17, GRAPHITE if count > 1 else WHITE, "paint", 0, 0.004)
    m.at()


def leg(m, x, y=0.0, along=True):
    """A pair of feet with a beam between them."""
    spread = 0.3
    ends = ((x, y - spread), (x, y + spread)) if along else ((x - spread, y), (x + spread, y))
    for px, py in ends:
        m.box((px, py, 0.12), (0.045, 0.045, 0.24), STEEL, "metal", 0.006)
        m.box((px, py, 0.012), (0.1, 0.1, 0.024), DARK, "rubber", 0.006)
    a, b = ends
    m.box(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.21), (abs(b[0] - a[0]) + 0.05, abs(b[1] - a[1]) + 0.05, 0.04), STEEL, "metal", 0.006)


def bed(m, path, lane, start=0.0, speed=1):
    m.strip(path, WIDTH, BELT, lane, start, RUBBERS[speed])
