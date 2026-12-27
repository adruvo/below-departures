"""The telephone of the hall. It hangs on the wall beside the desks, front to +x, and is bigger than a real one:
somebody has to see from far above that it rings. The handset and the lamp are models of their own, they move.
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from craft import lathe  # noqa: E402
from forms import hoop, hose  # noqa: E402
from kit import DARK, STEEL, WHITE, Model, export  # noqa: E402

RED, DEEP_RED, CREAM, BRASS, WOOD = "c8392f", "8f2820", "f3ead6", "c79a4b", "7d5330"


def telephone():
    m = Model("telephone")
    # A board, a roof against the noise, and the box.
    m.box((0.02, 0, 0), (0.04, 0.82, 1.12), WOOD, "wood", 0.02)
    for side in (-1, 1):
        m.box((0.17, side * 0.4, 0.08), (0.3, 0.035, 0.94), "2f6f9f", "paint", 0.012)
    m.box((0.18, 0, 0.56), (0.34, 0.84, 0.04), "2f6f9f", "paint", 0.012)
    m.box((0.12, 0, -0.02), (0.17, 0.44, 0.62), RED, "paint", 0.05)
    m.box((0.205, 0, -0.19), (0.02, 0.34, 0.2), DEEP_RED, "paint", 0.01)
    # The dial.
    m.at(0.205, 0, 0.06, 0, 90)
    lathe(m, [(0.0, 0.03), (0.055, 0.03), (0.06, 0.02), (0.125, 0.02), (0.135, 0.0)], CREAM, "paint", 26)
    m.at()
    for step in range(10):
        a = math.radians(-40 + step * 28)
        m.tube((0.222, math.cos(a) * 0.092, 0.06 + math.sin(a) * 0.092), (0.229, math.cos(a) * 0.092, 0.06 + math.sin(a) * 0.092), 0.018, DARK, "rubber", 9)
    m.box((0.217, 0, -0.19), (0.008, 0.24, 0.11), WHITE, "paint", 0.004)
    for row in range(3):
        m.box((0.222, 0, -0.155 - row * 0.033), (0.003, 0.18 - row * 0.03, 0.009), DARK, "paint", 0)
    # The fork, two bells, and the socket of the lamp.
    for side in (-1, 1):
        m.tube((0.12, side * 0.13, 0.3), (0.19, side * 0.13, 0.345), 0.02, STEEL, "metal", 9)
        m.at(0.13, side * 0.12, 0.42)
        lathe(m, [(0.0, 0.075), (0.045, 0.066), (0.08, 0.03), (0.088, 0.0), (0.0, 0.0)], BRASS, "metal", 18)
        m.at()
    m.at(0.2, 0, 0.58)
    lathe(m, [(0.0, 0.03), (0.1, 0.03), (0.11, 0.0)], STEEL, "metal", 18)
    m.at()
    hose(m, [(0.1, -0.2, -0.24), (0.2, -0.27, -0.42), (0.21, -0.12, -0.52), (0.18, 0.1, -0.44), (0.2, 0.25, -0.3), (0.2, 0.24, 0.1)], [0.013] * 6, DARK, "rubber", 6)
    return m


def handset():
    """Lies on the fork, its middle is the origin."""
    m = Model("handset")
    hose(m, [(0, -0.2, 0.0), (0.0, -0.1, 0.045), (0.0, 0.1, 0.045), (0, 0.2, 0.0)], [0.034, 0.03, 0.03, 0.034], RED, "paint", 12)
    for side in (-1, 1):
        m.tube((0, side * 0.21, 0.02), (0.0, side * 0.215, -0.055), 0.058, RED, "paint", 16, 0.066)
        m.tube((0.0, side * 0.215, -0.055), (0.0, side * 0.2155, -0.064), 0.055, DARK, "rubber", 16)
    return m


def lamp():
    """Says from far away who is meant. The game lights it."""
    m = Model("lamp")
    lathe(m, [(0.0, 0.16), (0.05, 0.15), (0.085, 0.1), (0.09, 0.03), (0.09, 0.0), (0.0, 0.0)], "ffb52e", "paint", 18)
    hoop(m, (0, 0, 0.012), 0.092, 0.01, STEEL, "metal", "z", 20, 6)
    return m


if __name__ == "__main__":
    export("telephone", [telephone(), handset(), lamp()])
