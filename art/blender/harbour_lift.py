"""The harbour lift: wrought iron and brass between two floors, with a counterweight.

The cabin takes 4 bags in a row, turned by 90 degrees and drawn at 0.65 of their size:
x = -0.13 + 0.42 * slot, y = 0, underside at BELT. It rides like the cabin of `lift` (material "car"),
the counterweight rides the other way.
"""

import math

from belting import STOREY, WIDTH
from kit import BELT, DARK, STEEL, Model
from shapes import arrow, bow, oval, riding

IRON, GREEN, BRASS = "2a2e33", "2f6b5e", "dba63c"
CABIN, LANTERN = "8f3226", "ffcf80"
ENDS = (-0.44, 1.44)
SIDES = (-0.46, 0.46)
HEAD = 1.5
"""What stands above the upper floor."""


def goods_lift(name, way):
    """`way` is 1 when bags go up from here and -1 when they go down."""
    m = Model(name)
    low, high = min(0.0, way * STOREY), max(0.0, way * STOREY)
    top = high + HEAD
    for x in (*ENDS, 0.5):
        for y in SIDES:
            slim = 0.045 if x == 0.5 else 0.075
            m.box((x, y, (low + top) / 2), (slim, slim, top - low), GREEN, "paint", 0.01)
            if x == 0.5:
                continue
            for height in (low + 0.06, high - 0.1, top - 0.04):
                m.box((x, y, height), (0.12, 0.12, 0.1), BRASS, "shell", 0.02)
            m.ball((x, y, top + 0.07), (0.11, 0.11, 0.14), BRASS, "shell", 10)
    for height in (low + 0.06, low + 1.5, high - 0.1, top - 0.05):
        for y in SIDES:
            m.box((0.5, y, height), (1.88, 0.05, 0.06), GREEN, "paint", 0.008)
    for x in ENDS:
        for height in (high - 0.1, top - 0.05):
            m.box((x, 0, height), (0.05, 0.9, 0.06), GREEN, "paint", 0.008)
        for ground in (low, high):
            # An arch over each opening.
            bow(m, oval((0, ground + 1.02), (0.42, 0.42), 2, 10, 0, 180), x, 0.05, 0.035, BRASS, "shell")
    for floor, head in ((low + 1.5, high - 0.1), (high, top - 0.05)):
        _grille(m, floor, head)
    _wheels(m, top)
    # Doorsteps: in on this floor, out on the other.
    for x, height in ((-0.47, 0.0), (1.46, way * STOREY)):
        m.box((x, 0, height + BELT - 0.03), (0.08, WIDTH, 0.05), BRASS, "shell", 0.012)
        m.box((x, 0, height + 0.25), (0.05, 0.62, 0.42), GREEN, "paint", 0.012)
        m.box((x + (-0.028 if x < 0 else 0.028), 0, height + 0.25), (0.012, 0.44, 0.26), BRASS, "shell", 0)
    _sign(m, way, 1.52)
    _cabin(m, way * STOREY)
    return m


def _grille(m, low, high):
    """Crossed bars with a ring where they meet, in both fields of both sides."""
    for y in SIDES:
        for left, right in ((ENDS[0], 0.5), (0.5, ENDS[1])):
            m.tube((left, y, low), (right, y, high), 0.013, IRON, "metal", 5)
            m.tube((left, y, high), (right, y, low), 0.013, IRON, "metal", 5)
            m.at((left + right) / 2, y, 0, 90)
            bow(m, oval((0, (low + high) / 2), (0.15, 0.15), 2, 14), 0, 0.03, 0.026, BRASS, "shell", closed=True)
            m.at()


def _wheels(m, top):
    """The big wheel over the shaft, its engine, and the ropes."""
    m.box((0.5, 0.24, top + 0.06), (1.7, 0.1, 0.14), GREEN, "paint", 0.02)
    m.box((0.5, -0.24, top + 0.06), (1.7, 0.1, 0.14), GREEN, "paint", 0.02)
    centre = (0.5, 0.0, top + 0.42)
    for side in (-0.2, 0.2):
        m.face([(0.16, side, top + 0.12), (0.84, side, top + 0.12), (0.58, side, top + 0.5), (0.42, side, top + 0.5)][:: 1 if side < 0 else -1], GREEN)
        m.face([(0.16, side * 0.86, top + 0.12), (0.84, side * 0.86, top + 0.12), (0.58, side * 0.86, top + 0.5), (0.42, side * 0.86, top + 0.5)][:: -1 if side < 0 else 1], GREEN)
    m.at(centre[0], 0, 0, 90)
    rim = oval((0, centre[2]), (0.46, 0.46), 2, 28)
    bow(m, rim, 0, 0.13, 0.05, BRASS, "shell", closed=True, edge=0.012)
    bow(m, rim, 0, 0.05, 0.012, IRON, "metal", closed=True, shift=0.027)
    for step in range(6):
        angle = math.tau * step / 6
        m.tube((0, math.cos(angle) * 0.07, centre[2] + math.sin(angle) * 0.07), (0, math.cos(angle) * 0.44, centre[2] + math.sin(angle) * 0.44), 0.026, BRASS, "shell", 6)
    m.tube((-0.27, 0, centre[2]), (0.27, 0, centre[2]), 0.05, IRON, "metal", 12)
    m.tube((-0.1, 0, centre[2]), (0.1, 0, centre[2]), 0.1, BRASS, "shell", 14)
    m.at()
    m.box((1.12, 0.0, top + 0.24), (0.42, 0.4, 0.24), CABIN, "paint", 0.04, 2)
    m.tube((1.12, -0.23, top + 0.24), (1.12, 0.23, top + 0.24), 0.09, BRASS, "shell", 14)
    m.ball((-0.12, 0.0, top + 0.27), (0.2, 0.2, 0.24), LANTERN, "lamp", 12)
    m.tube((-0.12, 0.0, top + 0.1), (-0.12, 0.0, top + 0.18), 0.12, BRASS, "shell", 12, 0.08)
    m.tube((-0.12, 0.0, top + 0.36), (-0.12, 0.0, top + 0.46), 0.11, BRASS, "shell", 12, 0.02)


def _sign(m, way, height):
    """A brass plate over the way in that says up or down."""
    m.at(-0.5, 0, height + 0.12, 0, -50)
    m.box((0, 0, 0), (0.46, 0.62, 0.04), BRASS, "shell", 0.015)
    m.box((0, 0, 0.022), (0.38, 0.54, 0.008), CABIN, "paint", 0)
    arrow(m, (0, 0, 0.027), 0.36, LANTERN, turn=0 if way > 0 else 180)
    m.at()
    for y in (-0.36, 0.36):
        m.ball((-0.5, y, height - 0.06), (0.1, 0.1, 0.13), LANTERN, "lamp", 10)


def _cabin(m, far):
    with riding(m, far):
        m.box((0.5, 0, BELT - 0.05), (1.8, 0.74, 0.07), DARK, "paint", 0.012)
        m.box((0.5, 0, BELT - 0.012), (1.7, 0.64, 0.012), "6b4a2c", "paint", 0)
        for y in (-0.365, 0.365):
            m.box((0.5, y, BELT + 0.02), (1.8, 0.03, 0.08), CABIN, "paint", 0.008)
            m.box((0.5, y, BELT + 0.3), (1.8, 0.03, 0.035), BRASS, "paint", 0.008)
            for step in range(7):
                m.box((-0.37 + step * 0.29, y, BELT + 0.17), (0.022, 0.018, 0.26), BRASS, "paint", 0)
        for x in (-0.38, 1.38):
            bow(m, oval((0, BELT + 0.28), (0.365, 0.62), 2.6, 12, 0, 180), x, 0.05, 0.035, BRASS)
        m.box((0.5, 0, BELT + 0.9), (1.8, 0.05, 0.05), BRASS, "paint", 0.01)
    with riding(m, -far):
        # Starts where the cabin will end.
        z = far + 0.62
        m.box((0.5, -0.415, z), (0.8, 0.055, 0.7), IRON, "paint", 0.015)
        for step in (-0.2, 0.0, 0.2):
            m.box((0.5, -0.415, z + step), (0.84, 0.065, 0.05), BRASS, "paint", 0.01)
    for x in (0.2, 0.8):
        low, high = min(0.0, far), max(0.0, far)
        m.tube((x, -0.415, low + 0.1), (x, -0.415, high + HEAD), 0.01, STEEL, "metal", 5)


def models():
    yield goods_lift("goods_lift_up", 1)
    yield goods_lift("goods_lift_down", -1)
