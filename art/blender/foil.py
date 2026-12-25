"""The foil wrapper: a hoop over the belt with a roll of foil that swings around the bag. Three fields."""

import math

from belting import BRASS, GRAPHITE, SHELL, STONE, WIDTH, ZINC, rail
from kit import BELT, DARK, STEEL, WHITE, Model, line

MIDDLE = 1.0
FILM = "d7e6ec"
AMBER = "ffb020"


def roll(m, at, tall, mat="metal", uv=None):
    """Foil on a core of cardboard, standing."""
    x, y, z = at
    keep = {} if uv is None else {"uv": uv}
    m.box((x, y, z + tall / 2), (0.15, 0.15, tall), FILM, mat, 0.05, 3, **keep)
    m.box((x, y, z + tall / 2), (0.05, 0.05, tall + 0.06), BRASS, mat, 0.01, **keep)


def foil_wrapper():
    m = Model("foil_wrapper")
    path = line((-0.5, 0, 0), (2.5, 0, 0))
    m.strip(line((-0.5, 0, 0), (MIDDLE, 0, 0)), WIDTH, BELT, 0)
    m.strip(line((MIDDLE, 0, 0), (2.5, 0, 0)), WIDTH, BELT, 3)
    for side in (-1, 1):
        rail(m, path, side, None)
    m.box((MIDDLE, 0, 0.22), (2.9, 0.72, 0.42), GRAPHITE, "paint", 0.03, 2)
    # The hoop: two rings with rollers between them, on a foot at each side.
    for x in (MIDDLE - 0.13, MIDDLE + 0.13):
        ring = [(x, math.cos(a) * 0.62, 0.72 + math.sin(a) * 0.62) for a in (math.radians(-20 + step * 11) for step in range(21))]
        for start, end in zip(ring, ring[1:]):
            m.tube(start, end, 0.045, SHELL, "paint", 8)
    for step in range(7):
        a = math.radians(-10 + step * 200 / 6)
        y, z = math.cos(a) * 0.62, 0.72 + math.sin(a) * 0.62
        m.tube((MIDDLE - 0.13, y, z), (MIDDLE + 0.13, y, z), 0.032, STEEL, "metal", 8)
    for side in (-1, 1):
        m.box((MIDDLE, side * 0.58, 0.26), (0.5, 0.17, 0.5), SHELL, "paint", 0.03, 2)
        m.box((MIDDLE, side * 0.58, 0.04), (0.6, 0.22, 0.08), GRAPHITE, "paint", 0.015)
    m.box((MIDDLE, 0, 1.36), (0.36, 0.3, 0.13), GRAPHITE, "paint", 0.03, 2)
    m.tube((MIDDLE, 0, 1.42), (MIDDLE, 0, 1.52), 0.07, AMBER, "lamp", 14, 0.055)
    # The arm with the roll lies beside the belt and swings over it when a bag stops.
    pivot = (MIDDLE - 0.42, 0.46)
    m.tube((pivot[0], -pivot[1], 0.44), (pivot[0], -pivot[1], 0.98), 0.05, STEEL, "metal", 12, bevel=0.01)
    m.box((pivot[0] + 0.3, -pivot[1], 0.99), (0.7, 0.075, 0.06), WHITE, "arm", 0.014, uv=pivot)
    roll(m, (pivot[0] + 0.58, -pivot[1], 0.5), 0.44, "arm", pivot)
    # Spare rolls in a rack at the far side, and a film that is stretched over the way out.
    m.box((2.0, 0.56, 0.3), (0.78, 0.24, 0.05), ZINC, "metal", 0.008)
    for x in (1.68, 2.32):
        m.box((x, 0.56, 0.16), (0.05, 0.24, 0.32), GRAPHITE, "paint", 0.01)
    for x in (1.8, 2.0, 2.2):
        roll(m, (x, 0.56, 0.33), 0.36)
    for z in (0.62, 0.7, 0.78):
        m.box((1.55, 0.46, z), (0.36, 0.012, 0.05), FILM, "glass", 0)
    # The panel shows a bag in its foil.
    m.box((0.12, 0.52, 0.78), (0.44, 0.05, 0.3), GRAPHITE, "paint", 0.02)
    m.tube((0.12, 0.52, 0.4), (0.12, 0.52, 0.66), 0.025, STEEL, "metal", 8)
    m.box((0.12, 0.49, 0.78), (0.36, 0.012, 0.22), DARK, "paint", 0)
    m.box((0.12, 0.482, 0.77), (0.2, 0.01, 0.11), FILM, "lamp", 0.004)
    m.box((0.12, 0.482, 0.845), (0.07, 0.01, 0.025), FILM, "lamp", 0)
    m.box((0.0, -0.4, 0.5), (0.3, 0.06, 0.05), STONE, "paint", 0.008)
    return m


def models():
    yield foil_wrapper()
