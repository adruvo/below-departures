"""The hold bar: a pole across the belt that stands up when it lets bags go. The view turns it, see BOOM
in machine.gdshaderinc."""

from belting import BRASS, GRAPHITE, SHELL, WIDTH, ZINC, rail
from kit import BELT, DARK, STEEL, WHITE, Model, line

AHEAD = 0.16
"""The pole lies this far behind the middle, where the front of a bag stands."""
HINGE = 0.86
POST = 0.47
REACH = 0.94


def pole(m, start, end, size, color, mat="boom"):
    """A piece of the pole between two distances from the hinge."""
    middle = POST - (start + end) / 2
    m.box((AHEAD, middle, HINGE), (size, end - start, size), color, mat, 0.012, uv=(HINGE, -POST))


def hold_bar():
    m = Model("hold_bar")
    path = line((-0.5, 0, 0), (0.5, 0, 0))
    m.strip(line((-0.5, 0, 0), (0, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((0, 0, 0), (0.5, 0, 0)), WIDTH, BELT, 3)
    for side in (-1, 1):
        rail(m, path, side)
        for x in (-0.32, 0.32):
            m.box((x, side * 0.37, 0.12), (0.05, 0.05, 0.24), STEEL, "metal", 0.006)
    # The housing with the drive on the left, a fork on the right that catches the pole.
    m.box((AHEAD, POST, 0.42), (0.3, 0.16, 0.7), SHELL, "paint", 0.028, 2)
    m.box((AHEAD, POST + 0.083, 0.5), (0.18, 0.012, 0.3), GRAPHITE, "paint", 0)
    for step in range(4):
        m.box((AHEAD, POST + 0.092, 0.4 + step * 0.065), (0.13, 0.012, 0.022), ZINC, "metal", 0)
    m.box((AHEAD, POST, 0.05), (0.38, 0.2, 0.1), GRAPHITE, "paint", 0.015)
    for x in (-0.085, 0.085):
        m.box((AHEAD + x, POST, HINGE), (0.03, 0.12, 0.2), GRAPHITE, "paint", 0.012)
    m.tube((AHEAD - 0.12, POST, HINGE), (AHEAD + 0.12, POST, HINGE), 0.04, BRASS, "metal", 14, bevel=0.008)
    m.box((AHEAD, -0.45, 0.42), (0.09, 0.07, 0.7), GRAPHITE, "paint", 0.015)
    for x in (-0.06, 0.06):
        m.box((AHEAD + x, -0.45, 0.82), (0.024, 0.07, 0.14), GRAPHITE, "paint", 0.008)
    # A counterweight behind the hinge, then the pole in white with dark rings.
    pole(m, -0.2, -0.07, 0.13, DARK, "boom_back")
    pole(m, -0.09, 0.05, 0.06, STEEL, "boom_back")
    for index in range(6):
        start = 0.05 + index * (REACH - 0.05) / 6
        is_light = index % 2 == 0
        end = start + (REACH - 0.05) / 6
        pole(m, start, end, 0.085, WHITE if is_light else DARK, "boom" if is_light else "boom_back")
    return m


def models():
    yield hold_bar()
