"""What all machines share: the skirts, legs and rubber of a belt, and the height of a floor."""

import math

from kit import BELT, DARK, GRAPHITE, STEEL

WIDTH = 0.62
RAIL = 0.37
STOREY = 2.6
"""Height of the upper floor above the lower one, as in sim::geometry."""

SKIRT = [(-0.045, -0.3), (0.03, -0.3), (0.03, 0.05), (0.018, 0.075), (-0.03, 0.075), (-0.045, 0.06)]
STRIPE = [(0.029, -0.09), (0.036, -0.09), (0.036, -0.02), (0.029, -0.02)]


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


def rail(m, path, side, stripe):
    """One side of a belt: skirt, colored stripe."""
    edge = shifted(offset_path(path, RAIL * side), BELT)
    outer = SKIRT if side > 0 else flip(SKIRT)
    m.sweep(outer, edge, GRAPHITE)
    if stripe:
        m.sweep(STRIPE if side > 0 else flip(STRIPE), edge, stripe)


def leg(m, x, y=0.0, along=True):
    """A pair of feet with a beam between them."""
    spread = 0.3
    ends = ((x, y - spread), (x, y + spread)) if along else ((x - spread, y), (x + spread, y))
    for px, py in ends:
        m.box((px, py, 0.12), (0.045, 0.045, 0.24), STEEL, "metal", 0.006)
        m.box((px, py, 0.012), (0.1, 0.1, 0.024), DARK, "rubber", 0.006)
    a, b = ends
    m.box(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.21), (abs(b[0] - a[0]) + 0.05, abs(b[1] - a[1]) + 0.05, 0.04), STEEL, "metal", 0.006)


def bed(m, path, lane, start=0.0):
    m.strip(path, WIDTH, BELT, lane, start)
