"""The low ceiling: what hangs over a hall that was never meant to be one.

`duct_a`, `duct_b` and `duct_c` are 2 by 2 tiles around their origin and join along x: air duct,
red pipe and cable tray go on in the next one, in one bundle over the edge between two tiles, so that
two thirds of the floor below stay open. All of it hangs between 1.75 and 2.3, only the wires go up. `duct_edge` is 2 tiles long, along x.
"""

import math

from kit import DARK, GRAPHITE, STEEL, WHITE, YELLOW, Model
from shapes import arrow, bow, oval

AIR, BAND = "b9c4cb", "7f8c95"
WATER, COPPER, WARM = "d8402f", "c9783f", "ffc46b"
CABLES = ("2f8fe0", "f2b705", "2fa36b")
CEILING = 5.0
DUCT, PIPE, TRAY = 0.25, 0.04, -0.2


def _wires(m, a, b):
    """Two ropes from these places meet over the middle, one goes on up: fewer lines in the air."""
    knot = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 2.95)
    for x, y in (a, b):
        m.tube((x, y, 2.28), knot, 0.008, GRAPHITE, "metal", 4)
    m.tube(knot, (*knot[:2], CEILING), 0.008, GRAPHITE, "metal", 4)


def _duct(m, x0, x1):
    m.box(((x0 + x1) / 2, DUCT, 2.06), (x1 - x0, 0.26, 0.24), AIR, "paint", 0.03)
    for x in (x0 + 0.03, x1 - 0.03):
        m.box((x, DUCT, 2.06), (0.05, 0.31, 0.29), BAND, "paint", 0.01)


def _pipe(m, x0, x1, y=PIPE, z=2.14, radius=0.042, color=WATER):
    m.tube((x0, y, z), (x1, y, z), radius, color, "paint", 10)


def _tray(m, x0, x1):
    for side in (-0.095, 0.095):
        m.box(((x0 + x1) / 2, TRAY + side, 1.93), (x1 - x0, 0.018, 0.09), YELLOW, "paint", 0)
    steps = round((x1 - x0) / 0.25)
    for step in range(steps):
        m.box((x0 + (step + 0.5) * (x1 - x0) / steps, TRAY, 1.9), (0.035, 0.19, 0.018), YELLOW, "paint", 0)
    for index, color in enumerate(CABLES):
        m.tube((x0, TRAY - 0.05 + index * 0.05, 1.935), (x1, TRAY - 0.05 + index * 0.05, 1.935), 0.02, color, "cloth", 6)


def _trapeze(m, x):
    """A steel channel that carries all three."""
    m.box((x, 0.03, 1.86), (0.05, 0.92, 0.04), GRAPHITE, "paint", 0.006)
    for y in (-0.4, 0.46):
        m.tube((x, y, 1.85), (x, y, 2.3), 0.014, STEEL, "metal", 6)
    m.box((x, PIPE, 1.98), (0.03, 0.03, 0.24), STEEL, "metal", 0)
    _wires(m, (x, -0.4), (x, 0.46))


def duct_a():
    m = Model("duct_a")
    _duct(m, -1, 0)
    _duct(m, 0, 1)
    _pipe(m, -1, 1)
    _tray(m, -1, 1)
    _trapeze(m, 0.0)
    for x in (-0.6, 0.6):
        m.box((x, PIPE, 2.14), (0.05, 0.14, 0.14), WHITE, "paint", 0.02)
    # A sprinkler.
    m.tube((0.35, PIPE, 1.98), (0.35, PIPE, 2.12), 0.02, COPPER, "metal", 8)
    m.tube((0.35, PIPE, 1.96), (0.35, PIPE, 1.98), 0.06, COPPER, "metal", 12)
    return m


def duct_b():
    """The duct breathes out here, and somebody can turn the water off."""
    m = Model("duct_b")
    _duct(m, -1, 1)
    _pipe(m, -1, 1)
    _tray(m, -1, 1)
    _trapeze(m, -0.55)
    m.tube((0.42, 0.3, 2.04), (0.42, 0.56, 2.04), 0.09, AIR, "paint", 14)
    m.tube((0.42, 0.52, 2.04), (0.42, 0.58, 2.04), 0.11, BAND, "paint", 14)
    m.tube((0.42, 0.56, 2.04), (0.42, 0.59, 2.04), 0.08, DARK, "paint", 14)
    m.box((0.42, DUCT, 2.2), (0.42, 0.2, 0.03), GRAPHITE, "paint", 0.008)
    for step in range(4):
        m.box((0.28 + step * 0.095, DUCT, 2.22), (0.03, 0.16, 0.014), BAND, "paint", 0)
    m.tube((-0.1, PIPE - 0.1, 2.14), (-0.1, PIPE + 0.1, 2.14), 0.085, WHITE, "paint", 12)
    m.tube((-0.1, PIPE, 2.16), (-0.1, PIPE, 2.27), 0.014, STEEL, "metal", 6)
    for step in range(10):
        a, b = math.tau * step / 10, math.tau * (step + 1) / 10
        m.tube((-0.1 + math.cos(a) * 0.12, PIPE + math.sin(a) * 0.12, 2.27), (-0.1 + math.cos(b) * 0.12, PIPE + math.sin(b) * 0.12, 2.27), 0.016, YELLOW, "paint", 5)
    m.box((-0.1, PIPE, 2.27), (0.22, 0.024, 0.014), YELLOW, "paint", 0)
    return m


def duct_c():
    """A fan in the duct, a lamp under the tray, a copper pipe that crosses to the other side."""
    m = Model("duct_c")
    _duct(m, -1, -0.32)
    _duct(m, 0.32, 1)
    _pipe(m, -1, 1)
    _tray(m, -1, 1)
    _trapeze(m, 0.62)
    m.tube((-0.32, DUCT, 2.04), (0.32, DUCT, 2.04), 0.2, "2f8f86", "paint", 20, bevel=0.02)
    for x in (-0.24, 0.24):
        m.tube((x - 0.025, DUCT, 2.04), (x + 0.025, DUCT, 2.04), 0.213, WHITE, "paint", 20)
    m.box((0, DUCT, 2.24), (0.2, 0.14, 0.06), YELLOW, "paint", 0.012)
    m.tube((-0.55, -1, 2.24), (-0.55, 1, 2.24), 0.032, COPPER, "metal", 8)
    for y in (-0.6, 0.6):
        m.box((-0.55, y, 2.24), (0.09, 0.05, 0.09), COPPER, "metal", 0.012)
    m.box((0.1, TRAY, 1.83), (0.9, 0.12, 0.05), WHITE, "paint", 0.012)
    m.box((0.1, TRAY, 1.8), (0.84, 0.08, 0.016), WARM, "lamp", 0)
    return m


def duct_edge():
    """A striped bar where the ceiling comes down, and a plate for whoever wants to build high."""
    m = Model("duct_edge")
    m.box((0, 0, 1.84), (1.96, 0.1, 0.16), YELLOW, "hazard", 0.02)
    for x in (-0.97, 0.97):
        m.box((x, 0, 1.84), (0.06, 0.13, 0.2), GRAPHITE, "paint", 0.015)
    for x in (-0.7, 0.7):
        m.tube((x, 0, 1.92), (x, 0, 2.3), 0.012, STEEL, "metal", 6)
        m.tube((x, 0, 1.915), (x, 0, 1.97), 0.05, "ffb020", "lamp", 10, 0.035)
    _wires(m, (-0.7, 0), (0.7, 0))
    for side in (1, -1):
        # Readable from both sides: a ceiling that comes down on a bag.
        m.at(0, side * 0.215, 2.08, 0 if side > 0 else 180, 0, -48)
        m.box((0, 0, 0), (0.86, 0.6, 0.024), YELLOW, "paint", 0.012)
        m.box((0, 0, 0.013), (0.76, 0.5, 0.006), DARK, "paint", 0)
        m.box((0, -0.19, 0.018), (0.68, 0.07, 0.008), YELLOW, "paint", 0)
        for x in (-0.24, 0.24):
            arrow(m, (x, -0.03, 0.014), 0.26, YELLOW, "paint", 90, 0.008)
        m.box((0, 0.1, 0.018), (0.26, 0.19, 0.008), WHITE, "paint", 0)
        m.box((0, -0.02, 0.018), (0.12, 0.05, 0.008), WHITE, "paint", 0)
        m.at()
    return m


def models():
    for build in (duct_a, duct_b, duct_c, duct_edge):
        yield build()
