"""The pointer on signs that watch the way ahead: it points along the belt while that moves, and to the
side once it is full. The view turns it, see VANE in machine.gdshaderinc."""

from belting import SHELL
from kit import DARK, GRAPHITE, STEEL, WHITE

TOP = 1.13
"""High enough for a trolley to pass below it."""


def turning_arrow(m, x, y, size, rise, color, mat="vane"):
    """An arrow that starts behind its hinge, so that it turns like a weathercock."""
    s = size / 2
    points = ((-0.55, -0.16), (0.28, -0.16), (0.28, -0.5), (1.0, 0), (0.28, 0.5), (0.28, 0.16), (-0.55, 0.16))
    m.slab([(x + a * s, y + b * s) for a, b in points], rise, rise + 0.035, color, mat, 0.008, uv=(x, -y))


def vane(m, x, y, foot):
    """A post on the housing at (x, y) from height `foot` on."""
    m.box((x, y, foot + 0.03), (0.17, 0.17, 0.06), GRAPHITE, "paint", 0.015)
    m.tube((x, y, foot), (x, y, TOP), 0.028, STEEL, "metal", 10)
    m.tube((x, y, TOP - 0.05), (x, y, TOP), 0.075, SHELL, "paint", 16, bevel=0.01)
    turning_arrow(m, x, y, 0.92, TOP, DARK, "vane_back")
    turning_arrow(m, x, y, 0.74, TOP + 0.02, WHITE)
    m.tube((x, y, TOP), (x, y, TOP + 0.085), 0.045, DARK, "paint", 12, bevel=0.01)
    # The eye that looks along the way ahead.
    m.at(x + 0.1, y, foot + 0.2)
    m.tube((-0.1, 0, 0), (0.07, 0, 0), 0.055, SHELL, "paint", 12, bevel=0.012)
    m.tube((0.05, 0, 0), (0.078, 0, 0), 0.036, DARK, "glass", 12)
    m.at()


def watching(model, x, y, foot):
    """The same machine with a pointer."""
    model.name += "_watching"
    vane(model, x, y, foot)
    return model
