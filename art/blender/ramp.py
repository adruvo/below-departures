"""What serves a plane on its stand: vehicles, the booth over the stairs from the hall, small gear.
Front is +x. Run by Blender without a window, writes assets/models/ramp.glb."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import DARK, GRAPHITE, STEEL, WHITE, YELLOW, Model, export
from machines import person

PANE = "2a3a4a"
IVORY = "e9e4d8"
GREEN = "2fa36b"
RED = "d9553f"
BLUE = "2f6f9f"
BEACON = "ffb020"


def wheels(m, xs, half, radius):
    for x in xs:
        for y in (-half, half):
            m.tube((x, y - 0.07, radius), (x, y + 0.07, radius), radius, DARK, "rubber", 16, bevel=0.025)
            m.tube((x, y - 0.075, radius), (x, y + 0.075, radius), radius * 0.5, STEEL, "metal", 10)


def cab(m, x, color, wide=0.86, z=0.3):
    m.box((x, 0, z + 0.2), (0.66, wide, 0.42), color, "paint", 0.07, 3)
    m.box((x - 0.04, 0, z + 0.58), (0.54, wide * 0.94, 0.42), color, "paint", 0.08, 3)
    m.box((x + 0.235, 0, z + 0.6), (0.03, wide * 0.8, 0.26), PANE, "glass", 0.02)
    for y in (-1, 1):
        m.box((x, y * wide * 0.472, z + 0.6), (0.34, 0.02, 0.24), PANE, "glass", 0.02)
        m.box((x + 0.335, y * wide * 0.36, z + 0.16), (0.02, 0.13, 0.09), "fff2cc", "lamp", 0.01)
    m.box((x + 0.33, 0, z + 0.02), (0.06, wide, 0.1), DARK, "rubber", 0.02)
    m.tube((x - 0.05, 0, z + 0.79), (x - 0.05, 0, z + 0.86), 0.05, BEACON, "lamp", 12, 0.04)


def fuel_truck():
    m = Model("fuel_truck")
    m.box((-0.1, 0, 0.3), (2.46, 0.62, 0.12), GRAPHITE, "paint", 0.02)
    wheels(m, (-1.0, -0.62, 0.86), 0.36, 0.2)
    cab(m, 0.98, IVORY)
    m.tube((-1.28, 0, 0.74), (0.5, 0, 0.74), 0.41, IVORY, "paint", 24, bevel=0.09)
    for x in (-0.95, -0.39, 0.17):
        m.tube((x - 0.02, 0, 0.74), (x + 0.02, 0, 0.74), 0.42, STEEL, "metal", 24)
    m.box((-0.4, 0, 0.74), (1.62, 0.835, 0.13), RED, "paint", 0.03)
    m.box((-0.4, 0, 1.14), (1.5, 0.2, 0.03), GRAPHITE, "metal", 0.005)
    m.box((-0.4, 0.4, 0.42), (0.5, 0.14, 0.22), GRAPHITE, "paint", 0.02)
    return m


def food_truck():
    """Its box stands on scissors, high enough for the door in the tail."""
    m = Model("food_truck")
    m.box((-0.1, 0, 0.3), (2.24, 0.6, 0.12), GRAPHITE, "paint", 0.02)
    wheels(m, (-0.8, 0.8), 0.36, 0.2)
    cab(m, 0.86, BLUE)
    for a, b in (((-0.95, 0.42), (0.15, 1.05)), ((0.15, 0.42), (-0.95, 1.05))):
        for y in (-0.28, 0.28):
            m.tube((a[0], y, a[1]), (b[0], y, b[1]), 0.035, STEEL, "metal", 8)
    m.box((-0.38, 0, 1.46), (1.6, 0.9, 0.8), "f2eee2", "paint", 0.05, 2)
    m.box((-0.38, 0, 1.3), (1.62, 0.91, 0.16), BLUE, "paint", 0.02)
    m.box((0.74, 0, 1.2), (0.66, 0.8, 0.04), STEEL, "metal", 0.01)
    for y in (-0.38, 0.38):
        m.tube((1.04, y, 1.2), (1.04, y, 1.46), 0.018, YELLOW, "paint", 6)
        m.tube((0.46, y, 1.46), (1.04, y, 1.46), 0.018, YELLOW, "paint", 6)
    # Knife and fork, so that nobody takes it for the mail.
    for y in (-1, 1):
        m.box((-0.5, y * 0.452, 1.6), (0.035, 0.012, 0.3), BLUE, "paint", 0)
        m.box((-0.3, y * 0.452, 1.53), (0.035, 0.012, 0.16), BLUE, "paint", 0)
        m.box((-0.3, y * 0.452, 1.68), (0.09, 0.012, 0.12), BLUE, "paint", 0.004)
    return m


def tractor():
    """Low, heavy and short. The bar reaches the nose wheel."""
    m = Model("tractor")
    m.box((0, 0, 0.3), (1.26, 0.88, 0.3), YELLOW, "paint", 0.08, 3)
    m.box((0.28, 0, 0.47), (0.62, 0.8, 0.08), GRAPHITE, "rubber", 0.02)
    m.box((-0.3, 0, 0.64), (0.5, 0.76, 0.38), YELLOW, "paint", 0.08, 3)
    m.box((-0.04, 0, 0.68), (0.03, 0.6, 0.2), PANE, "glass", 0.02)
    m.box((-0.56, 0, 0.68), (0.03, 0.6, 0.2), PANE, "glass", 0.02)
    for y in (-1, 1):
        m.box((-0.3, y * 0.385, 0.68), (0.3, 0.02, 0.2), PANE, "glass", 0.02)
    m.box((0, 0, 0.2), (1.3, 0.9, 0.1), DARK, "hazard", 0.02)
    wheels(m, (-0.38, 0.38), 0.4, 0.19)
    m.tube((-0.3, 0, 0.82), (-0.3, 0, 0.9), 0.05, BEACON, "lamp", 12, 0.04)
    return m


def tow_bar():
    m = Model("tow_bar")
    m.tube((0, 0, 0.26), (0.62, 0, 0.22), 0.035, RED, "paint", 8)
    m.tube((0.62, -0.1, 0.22), (0.62, 0.1, 0.22), 0.035, STEEL, "metal", 8)
    return m


def power_unit():
    m = Model("power_unit")
    m.box((0, 0, 0.36), (0.86, 0.52, 0.42), IVORY, "paint", 0.05, 2)
    m.box((0, 0, 0.36), (0.88, 0.53, 0.1), GREEN, "paint", 0.01)
    for step in range(5):
        m.box((-0.28 + step * 0.14, 0, 0.575), (0.06, 0.36, 0.015), GRAPHITE, "metal", 0)
    wheels(m, (-0.25, 0.25), 0.24, 0.11)
    m.tube((0.43, 0, 0.2), (0.66, 0, 0.14), 0.02, STEEL, "metal", 6)
    return m


def bus():
    m = Model("bus")
    wheels(m, (-1.15, 1.15), 0.42, 0.2)
    m.box((0, 0, 0.78), (3.48, 0.98, 1.1), IVORY, "paint", 0.12, 3)
    m.box((0, 0, 0.42), (3.5, 0.99, 0.22), GREEN, "paint", 0.04)
    for y in (-1, 1):
        for step in range(6):
            m.box((-1.35 + step * 0.54, y * 0.487, 0.95), (0.46, 0.02, 0.42), PANE, "window", 0.02)
    m.box((1.735, 0, 0.95), (0.02, 0.8, 0.5), PANE, "glass", 0.03)
    m.box((-1.735, 0, 1.0), (0.02, 0.7, 0.36), PANE, "glass", 0.03)
    m.box((0, 0, 1.36), (2.4, 0.6, 0.08), "cfcabd", "paint", 0.03)
    for y in (-0.34, 0.34):
        m.box((1.742, y, 0.5), (0.02, 0.14, 0.08), "fff2cc", "lamp", 0.01)
    return m


def marshaller():
    """Two lit wands up: come straight on."""
    m = Model("marshaller")
    person(m, 0, 0, 0, "2f4a70", "2c3340", "b67c50", "2b1c14", "f0742b")
    for y in (-0.16, 0.16):
        m.tube((0.02, y, 0.55), (0.06, y * 1.9, 0.82), 0.036, "2f4a70", "cloth", 8)
        m.tube((0.06, y * 1.9, 0.82), (0.05, y * 1.5, 1.14), 0.024, "ff8a3a", "lamp", 8)
    return m


def booth():
    """The way up from the hall: a small glass house, its door to the planes (-y here is north)."""
    m = Model("booth")
    m.box((0, 0, 0.03), (0.98, 0.86, 0.06), "8a8d90", "rubber", 0.01)
    for x in (-0.45, 0.45):
        for y in (-0.38, 0.38):
            m.box((x, y, 0.62), (0.06, 0.06, 1.16), WHITE, "paint", 0.012)
    for x in (-0.45, 0.45):
        m.box((x, 0, 0.66), (0.025, 0.7, 0.96), PANE, "window", 0)
    m.box((0, -0.38, 0.66), (0.84, 0.025, 0.96), PANE, "window", 0)
    m.box((0, 0, 1.24), (1.12, 1.0, 0.1), WHITE, "paint", 0.04, 2)
    m.box((0, 0.44, 1.12), (0.7, 0.04, 0.13), "57d0ff", "lamp", 0.01)
    return m


def garage():
    """Where vehicles come from and go to: two open doors to +x, out in the front (-y), in behind."""
    m = Model("garage")
    long, wide, high = 6.6, 4.3, 2.3
    m.box((0, 0, 0.02), (long, wide, 0.04), "6f7276", "rubber", 0)
    m.box((0, -wide / 2 + 0.08, high / 2), (long, 0.16, high), IVORY, "paint", 0.02)
    m.box((0, wide / 2 - 0.08, high / 2), (long, 0.16, high), IVORY, "paint", 0.02)
    m.box((-long / 2 + 0.08, 0, high / 2), (0.16, wide, high), IVORY, "paint", 0.02)
    m.box((long / 2 - 0.36, 0, high / 2), (0.05, wide - 0.3, high - 0.05), "14161a", "rubber", 0)
    for y in (-wide / 2 + 0.13, 0.02, wide / 2 - 0.13):
        m.box((long / 2 - 0.1, y, high / 2), (0.24, 0.26, high), WHITE, "paint", 0.03, 2)
        m.box((long / 2 + 0.025, y, 0.35), (0.03, 0.27, 0.6), YELLOW, "hazard", 0)
    m.box((long / 2 - 0.1, 0, high - 0.16), (0.26, wide, 0.44), WHITE, "paint", 0.03, 2)
    for y in (-1.06, 1.06):
        m.box((long / 2 + 0.04, y, high - 0.34), (0.05, 1.8, 0.12), GRAPHITE, "metal", 0.01)
        m.box((long / 2 + 0.05, y, high - 0.1), (0.04, 0.5, 0.12), "fff2cc", "lamp", 0.01)
    m.box((0, 0, high + 0.05), (long + 0.2, wide + 0.2, 0.12), "8a8d90", "rubber", 0.03)
    for x in (-2.0, 0.0, 2.0):
        m.box((x, 0.2, high + 0.2), (0.9, 2.6, 0.2), PANE, "window", 0.03)
        m.box((x, 0.2, high + 0.17), (1.0, 2.7, 0.16), WHITE, "paint", 0.03)
    m.box((-2.7, -1.6, high + 0.3), (0.6, 0.6, 0.5), STEEL, "metal", 0.05, 2)
    return m


def blocks():
    """In front of and behind a wheel, with the line that joins them."""
    m = Model("blocks")
    for x in (-0.24, 0.24):
        m.box((x, 0, 0.05), (0.1, 0.3, 0.1), YELLOW, "hazard", 0.02)
    m.tube((-0.24, 0.17, 0.03), (0.24, 0.17, 0.03), 0.012, DARK, "rubber", 6)
    return m


if __name__ == "__main__":
    export("ramp", [build() for build in (fuel_truck, food_truck, tractor, tow_bar, power_unit, bus,
                                          marshaller, booth, garage, blocks)])
