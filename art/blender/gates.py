"""Big Eye, the scanner every bag remembers, and the hatch where bags of arriving planes come in."""

import math

from belting import GLOW, GRAPHITE, RAY, SHELL, STONE, WIDTH, ZINC, rail
from kit import BELT, DARK, STEEL, WHITE, Model, line
from shapes import arrow, bow, loft, oval

IRIS, SCREEN, ALARM = "6fdfe8", "57ffb0", "ff5a3c"


def big_scanner():
    """Three tiles, two wide. Suspicious bags leave to the left in the middle."""
    m = Model("big_scanner")
    m.strip(line((-0.5, 0, 0), (1.0, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((1.0, 0, 0), (2.5, 0, 0)), WIDTH, BELT, 3)
    m.strip(line((1.0, 0, 0), (1.0, 0.5, 0)), WIDTH, BELT + 0.002, 1)
    for start, end in ((-0.5, 0.66), (1.34, 2.5)):
        rail(m, line((start, 0, 0), (end, 0, 0)), 1)
    rail(m, line((-0.5, 0, 0), (2.5, 0, 0)), -1)
    m.box((1.0, -0.5, 0.21), (2.94, 1.74, 0.38), GRAPHITE, "paint", 0.05, 2)
    m.box((1.0, -0.5, 0.02), (2.98, 1.9, 0.04), DARK, "rubber", 0.01)
    _ring(m, 0.26, 0.56, 1.0)
    _ring(m, 1.92, 0.34, 0.8)
    _housing(m)
    _eye(m, (1.1, -0.92, 1.12), 0.5)
    # The door for bags that Big Eye does not like.
    for x in (0.66, 1.34):
        m.box((x, 0.44, 0.62), (0.09, 0.09, 0.4), WHITE, "paint", 0.02)
        m.tube((x, 0.44, 0.82), (x, 0.44, 0.93), 0.05, ALARM, "lamp", 12, 0.04)
    m.box((1.0, 0.475, 0.33), (0.6, 0.03, 0.05), DARK, "hazard", 0)
    return m


def _ring(m, x, wide, share):
    """Stands around belt and housing. `share` is its height against the big one."""
    curve = oval((-0.43, 0.98 * share + 0.06), (0.85, 1.1 * share), 2.5, 44)
    bow(m, curve, x, wide, 0.15, SHELL, closed=True, edge=0.05)
    bow(m, curve, x, wide * 0.56, 0.02, RAY, "lamp", closed=True, shift=-0.08)
    bow(m, curve, x, wide * 0.2, 0.02, RAY, "lamp", closed=True, shift=0.075)
    for side in (-1, 1):
        bow(m, curve, x + side * (wide / 2 + 0.001), 0.02, 0.055, RAY, "lamp", closed=True)


def _housing(m):
    m.box((1.05, -0.96, 0.6), (2.6, 0.8, 0.5), SHELL, "paint", 0.1, 3)
    m.box((1.05, -0.96, 0.47), (2.64, 0.84, 0.1), STONE, "paint", 0.03)
    m.at(2.02, -0.98, 0.0)
    m.box((0.22, -0.02, 0.9), (0.3, 0.5, 0.16), GRAPHITE, "paint", 0.03)
    m.at(2.24, -1.0, 1.02, 0, 0, 0)
    m.box((0, 0, 0), (0.05, 0.56, 0.36), GRAPHITE, "paint", 0.02)
    m.box((0.03, 0, 0), (0.008, 0.48, 0.28), SCREEN, "screen", 0)
    m.at()
    for step in range(4):
        m.box((0.75 + step * 0.22, -1.365, 0.62), (0.12, 0.012, 0.18), DARK, "paint", 0)
    for y in (-0.72, -1.2):
        m.box((-0.2, y, 0.86), (0.28, 0.12, 0.03), GRAPHITE, "paint", 0.008)


def _eye(m, centre, size):
    """Looks up to whoever watches, and a little at the belt."""
    m.tube((centre[0], centre[1], 0.8), (centre[0], centre[1], 0.98), 0.44, GRAPHITE, "paint", 28, 0.4)
    m.at(*centre, 0, 0, -16)
    count = 28
    bands = ((22, DARK), (36, (IRIS, "lamp")), (45, "4c5356"))
    angles = [0.5, 11, 22, 29, 36, 40, 45, 52, 60, 70, 80, 92]

    def slice_at(degrees, radius):
        a = math.radians(degrees)
        return [(math.cos(math.tau * s / count) * math.sin(a) * radius, math.sin(math.tau * s / count) * math.sin(a) * radius, math.cos(a) * radius) for s in range(count)]

    def paint(ring, _):
        middle = (angles[ring] + angles[ring + 1]) / 2
        for limit, color in bands:
            if middle < limit:
                return color
        return WHITE

    loft(m, [slice_at(a, size) for a in angles], lambda r, s: paint(r, s) if isinstance(paint(r, s), tuple) else (paint(r, s), "shell"))
    # The lids: a dark shell that leaves the front open.
    lid = [slice_at(a, size * 1.06) for a in (72, 84, 97, 110, 125, 140, 155, 170, 179)]
    loft(m, [slice_at(72, size * 0.99), *lid], GRAPHITE, caps=False)
    m.ball((-0.15, 0.12, size * 0.91), (0.15, 0.15, 0.06), "ffffff", "lamp", 10)
    m.at()


def hatch():
    """Like `source`, but it looks like the open cargo door of a plane: a round steel frame, and the sign with
    two arrows that cross."""
    m = Model("hatch")
    m.strip(line((-0.5, 0, 0.6), (0.5, 0, 0)), WIDTH, BELT, 3)
    for side in (-1, 1):
        rail(m, line((-0.5, 0, 0.6), (0.5, 0, 0)), side)
    m.box((-0.05, 0, 0.3), (0.86, 0.66, 0.3), DARK, "paint", 0.015)
    m.box((-0.46, 0, 1.12), (0.06, 1.18, 1.98), "08090b", "rubber", 0)
    frame = oval((0, 1.16), (0.7, 1.12), 5, 28)
    bow(m, frame, -0.33, 0.34, 0.2, ZINC, closed=True, edge=0.05)
    bow(m, frame, -0.158, 0.02, 0.06, SHELL, closed=True)
    bow(m, oval((0, 1.16), (0.585, 1.0), 5, 28), -0.2, 0.05, 0.02, GLOW, "lamp", closed=True)
    for step in range(7):
        m.box((-0.36, -0.42 + step * 0.14, 1.9), (0.018, 0.12, 0.42), DARK, "rubber", 0.003)
    # The door, swung out on two struts. On it, for everybody above: arrows that cross.
    m.at(-0.36, 0, 2.62, 0, 24)
    m.box((0.42, 0, 0.0), (0.86, 1.3, 0.09), SHELL, "paint", 0.04, 2)
    m.box((0.42, 0, 0.04), (0.74, 1.16, 0.03), GRAPHITE, "paint", 0.012)
    m.box((0.84, 0, 0.0), (0.05, 1.0, 0.03), GLOW, "lamp", 0)
    for turn in (-50, 50):
        arrow(m, (0.42, 0, 0.056 + (0.006 if turn > 0 else 0)), 0.94, WHITE, "paint", turn, 0.012, 0.52)
    m.at()
    for side in (-0.58, 0.58):
        m.tube((-0.2, side, 1.75), (0.24, side, 2.3), 0.022, STEEL, "metal", 8)
        m.tube((-0.2, side * 1.28, 1.9), (-0.08, side * 1.28, 1.9), 0.075, "ffb020", "lamp", 12, 0.05)
    for side in (-1, 1):
        m.box((-0.12, side * 0.62, 0.14), (0.36, 0.16, 0.28), STONE, "paint", 0.03)
    return m


def models():
    eye = big_scanner()
    yield eye.mirrored(f"{eye.name}_mirrored")
    yield eye
    yield hatch()
