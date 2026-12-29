"""The box machine: bags slide off the belt into an open box beside it, a press comes over, and the box rides
on in their place. Three fields long, two wide."""

from belting import BRASS, GRAPHITE, SHELL, STONE, WIDTH, ZINC, rail
from kit import BELT, DARK, STEEL, WHITE, YELLOW, Model, line

MIDDLE = 1.0
BESIDE = -1.0
CARD, TAPE, AMBER = "a08f74", "c4b89c", "ffb020"


def bed(m):
    """The belt, and the table with the open box to the right of it."""
    m.strip(line((-0.5, 0, 0), (MIDDLE, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((MIDDLE, 0, 0), (2.5, 0, 0)), WIDTH, BELT, 3)
    rail(m, line((-0.5, 0, 0), (2.5, 0, 0)), 1, None)
    for start, end in ((-0.5, -0.28), (2.28, 2.5)):
        rail(m, line((start, 0, 0), (end, 0, 0)), -1, None)
    m.box((MIDDLE, -0.5, 0.21), (2.94, 1.74, 0.38), GRAPHITE, "paint", 0.05, 2)
    m.box((MIDDLE, -0.5, 0.02), (2.98, 1.9, 0.04), DARK, "rubber", 0.01)
    m.box((MIDDLE, BESIDE, 0.45), (2.5, 0.8, 0.06), ZINC, "metal", 0.01)
    # Rollers between belt and box: the way every bag takes.
    for step in range(9):
        x = -0.12 + step * 0.28
        m.tube((x - 0.1, -0.52, 0.49), (x + 0.1, -0.52, 0.49), 0.035, STEEL, "metal", 8)


def box(m):
    """Card, open on top, with its flaps turned out."""
    for y in (-1.41, -0.6):
        m.box((MIDDLE, y, 0.66 if y < -1 else 0.55), (2.44, 0.03, 0.4 if y < -1 else 0.14), CARD, "cloth", 0.004)
    for x in (-0.23, 2.23):
        m.box((x, BESIDE, 0.66), (0.03, 0.8, 0.4), CARD, "cloth", 0.004)
    m.at(MIDDLE, -1.5, 0.84, 0, 0, 34)
    m.box((0, 0, 0), (2.4, 0.2, 0.02), TAPE, "cloth", 0.004)
    m.at()


def press(m):
    """The arm with the lid. It lies behind the box and swings over it when the box is full."""
    pivot = (2.36, 1.3)
    m.tube((pivot[0], -pivot[1], 0.4), (pivot[0], -pivot[1], 1.5), 0.07, SHELL, "paint", 14, bevel=0.015)
    m.tube((pivot[0], -pivot[1], 1.5), (pivot[0], -pivot[1], 1.58), 0.11, GRAPHITE, "paint", 14)
    m.box((pivot[0] - 0.95, -pivot[1] - 0.06, 1.5), (1.9, 0.1, 0.09), YELLOW, "arm", 0.02, uv=pivot)
    m.box((pivot[0] - 1.3, -pivot[1] - 0.06, 1.4), (1.1, 0.24, 0.05), WHITE, "arm", 0.012, uv=pivot)
    m.box((pivot[0] - 1.86, -pivot[1] - 0.06, 1.44), (0.14, 0.2, 0.16), BRASS, "arm", 0.03, uv=pivot)


def box_machine():
    m = Model("box_machine")
    bed(m)
    box(m)
    press(m)
    # A gate over the way out, as wide as a box, with a lamp that says when one is ready.
    for y in (-0.5, 0.5):
        m.box((1.62, y, 0.8), (0.16, 0.1, 0.9), SHELL, "paint", 0.03, 2)
    m.box((1.62, 0, 1.28), (0.24, 1.12, 0.16), SHELL, "paint", 0.04, 2)
    m.box((1.62, 0, 1.372), (0.12, 0.8, 0.03), AMBER, "lamp", 0.006)
    m.tube((1.62, -0.44, 1.36), (1.62, -0.44, 1.48), 0.06, AMBER, "lamp", 14, 0.045)
    # Flat boxes that wait for their turn, and the rolls of tape above them.
    for step in range(6):
        m.box((-0.36, -1.0 + step * 0.012, 0.5 + step * 0.035), (0.2, 0.66, 0.028), CARD if step % 2 else TAPE, "cloth", 0.004)
    m.box((0.1, 0.52, 0.8), (0.52, 0.05, 0.34), GRAPHITE, "paint", 0.02)
    m.tube((0.1, 0.52, 0.4), (0.1, 0.52, 0.66), 0.025, STEEL, "metal", 8)
    # The panel counts to twelve.
    for step in range(12):
        x, z = -0.08 + step % 4 * 0.12, 0.9 - step // 4 * 0.1
        m.box((x, 0.49, z), (0.085, 0.012, 0.07), AMBER if step < 8 else STONE, "lamp" if step < 8 else "paint", 0)
    return m


def models():
    yield box_machine()
