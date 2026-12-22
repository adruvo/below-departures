"""The express cart: a small pale racer under a rail, its two stations and the bows that hold the rail.

It carries 10 bags in 2 rows of 5: x = -0.8 + 0.4 * column, y = +0.3 or -0.3, underside at
z = -0.9 below the rail, turned by 90 degrees and drawn at 0.65 of their size.
"""

import math

from belting import BRASS, GLOW, GRAPHITE, RAY, SHELL, STONE, WIDTH, ZINC, leg, rail
from kit import BELT, DARK, STEEL, WHITE, Model, line
from shapes import bow, chevron, loft, smooth

RAIL_HEIGHT = 3.4
BODY, BELLY = "e6e2d8", "4a4a4b"

HULL = [(-0.62, -0.5), (-0.665, -0.6), (-0.66, -0.76), (-0.56, -0.93), (-0.4, -1.0), (0.4, -1.0), (0.56, -0.93), (0.66, -0.76), (0.665, -0.6), (0.62, -0.5)]
"""The outside of the basket, (across, up) from the rail."""


def cart_car():
    m = Model("cart_car")
    inside = [(0.585, -0.5), (0.6, -0.62), (0.57, -0.84), (0.5, -0.9), (-0.5, -0.9), (-0.57, -0.84), (-0.6, -0.62), (-0.585, -0.5)]
    basket = [*HULL, *inside]
    rings = [[(x, y, z) for y, z in basket] for x in (-1.02, 1.02)]
    belly = {3, 4, 5}

    def paint(_, side):
        if side in belly:
            return BELLY
        if side < len(HULL) - 1:
            return BODY
        return "3a4048" if side < len(basket) - 1 else BRASS

    loft(m, rings, paint, caps=False)
    m.box((0, 0, -0.895), (1.96, 0.96, 0.012), "22262d", "rubber", 0)
    for side in (-1, 1):
        # Rim, a dark flash along the side that grows with the speed, and a line of light under it.
        m.box((0, side * 0.602, -0.49), (2.06, 0.05, 0.035), BRASS, "paint", 0.012)
        for x, long in ((0.66, 0.56), (0.05, 0.42), (-0.42, 0.28), (-0.76, 0.16)):
            m.face([(x - long / 2 - 0.06, side * 0.666, -0.7), (x + long / 2 - 0.06, side * 0.666, -0.7), (x + long / 2, side * 0.67, -0.6), (x - long / 2, side * 0.67, -0.6)][:: -side], GRAPHITE)
        m.box((0, side * 0.612, -0.872), (1.9, 0.02, 0.025), RAY, "lamp", 0)
    _nose(m)
    _tail(m)
    _hanger(m)
    return m


def _body(x, wide, low, high, drop=0.0):
    """One slice of nose or tail: like the basket, but with a round back."""
    count = 20
    ring = []
    for step in range(count):
        angle = math.tau * step / count
        c, s = math.cos(angle), math.sin(angle)
        ring.append((x + drop * s, math.copysign(abs(c) ** 0.72, c) * wide, (low + high) / 2 + math.copysign(abs(s) ** 0.8, s) * (high - low) / 2))
    return ring


def _nose(m):
    slices = [_body(1.0, 0.665, -1.0, -0.42), _body(1.14, 0.66, -1.0, -0.38), _body(1.32, 0.62, -0.98, -0.42), _body(1.52, 0.52, -0.95, -0.52), _body(1.68, 0.36, -0.91, -0.62), _body(1.77, 0.16, -0.85, -0.7)]

    def paint(ring, side):
        if side in (4, 5) and ring < 4:
            return GRAPHITE
        return BELLY if 12 <= side <= 17 else BODY

    loft(m, slices, paint)
    # The windscreen, wrapped around the front like a visor.
    screen = [_body(1.07, 0.5, -0.62, -0.26), _body(1.2, 0.5, -0.62, -0.25), _body(1.36, 0.44, -0.62, -0.33), _body(1.5, 0.3, -0.62, -0.46)]
    loft(m, screen, lambda ring, side: ("14303f", "glass") if ring else (GRAPHITE, "paint"))
    for side in (-1, 1):
        # Round eyes that look ahead.
        m.at(1.6, side * 0.29, -0.655, side * 20, -22)
        m.tube((-0.14, 0, 0), (0.09, 0, 0), 0.135, GRAPHITE, "paint", 18, bevel=0.015)
        m.tube((0.085, 0, 0), (0.105, 0, 0), 0.1, "fff0b8", "lamp", 18)
        m.at()
    m.box((1.75, 0, -0.84), (0.06, 0.3, 0.05), GRAPHITE, "paint", 0.012)


def _tail(m):
    slices = [_body(-1.0, 0.665, -1.0, -0.42), _body(-1.16, 0.64, -0.98, -0.4), _body(-1.34, 0.54, -0.93, -0.44), _body(-1.46, 0.42, -0.88, -0.52)]
    loft(m, slices, lambda ring, side: GRAPHITE if side in (4, 5) else BELLY if 12 <= side <= 17 else BODY)
    m.tube((-1.42, 0, -0.7), (-1.56, 0, -0.7), 0.17, GRAPHITE, "paint", 18, 0.2)
    m.tube((-1.52, 0, -0.7), (-1.567, 0, -0.7), 0.15, "ffc98a", "lamp", 18)
    for side in (-1, 1):
        # Fins, leaning back and out.
        root = [(-1.02, side * 0.5, -0.45), (-1.02, side * 0.55, -0.45), (-1.4, side * 0.47, -0.47), (-1.4, side * 0.42, -0.47)]
        tip = [(-1.42, side * 0.62, -0.08), (-1.42, side * 0.65, -0.08), (-1.66, side * 0.63, -0.08), (-1.66, side * 0.6, -0.08)]
        loft(m, [root, tip], BODY)
        m.box((-1.54, side * 0.625, -0.07), (0.26, 0.055, 0.035), BRASS, "paint", 0.01)
        m.box((-1.45, side * 0.3, -0.62), (0.05, 0.16, 0.06), "ff2a1a", "lamp", 0.01)


def _hanger(m):
    """Two trucks that hold on to the rail from both sides, and struts that lean into the wind."""
    spine = [(-1.12, 0.03, -0.2, -0.16), (-0.8, 0.1, -0.27, -0.13), (0.5, 0.12, -0.28, -0.12), (0.95, 0.09, -0.26, -0.13), (1.25, 0.03, -0.21, -0.17)]
    loft(m, [[(x, w, low + 0.03), (x, w, high - 0.02), (x, w * 0.6, high), (x, -w * 0.6, high), (x, -w, high - 0.02), (x, -w, low + 0.03), (x, -w * 0.5, low), (x, w * 0.5, low)] for x, w, low, high in spine], ZINC)
    for x in (-0.62, 0.72):
        for side in (-1, 1):
            m.box((x, side * 0.12, -0.03), (0.42, 0.06, 0.2), WHITE, "paint", 0.025, 2)
            for step in (-0.12, 0.12):
                m.tube((x + step, side * 0.15, 0.0), (x + step, side * 0.165, 0.0), 0.05, GRAPHITE, "paint", 10)
    for x, y in ((0.98, 0.0), (-0.62, 0.0)):
        top, low = x - 0.0, x + (0.12 if x > 0 else -0.4)
        rings = [[(at - 0.1, y - 0.03, z), (at + 0.1, y - 0.03, z), (at + 0.1, y + 0.03, z), (at - 0.1, y + 0.03, z)] for at, z in ((top, -0.2), ((top + low) / 2, -0.5), (low, -0.9 if x < 0 else -0.45))]
        loft(m, rings, WHITE)


def cart_rail():
    m = Model("cart_rail")
    path = line((0, 0, RAIL_HEIGHT), (1, 0, RAIL_HEIGHT))
    m.sweep([(-0.035, -0.07), (0.035, -0.07), (0.035, 0.05), (-0.035, 0.05)], path, STEEL, "metal")
    m.sweep([(-0.075, 0.045), (0.075, 0.045), (0.075, 0.075), (0.05, 0.095), (-0.05, 0.095), (-0.075, 0.075)], path, SHELL)
    m.sweep([(-0.075, -0.09), (0.075, -0.09), (0.075, -0.06), (-0.075, -0.06)], path, GRAPHITE)
    m.box((0.5, 0, RAIL_HEIGHT + 0.1), (0.34, 0.05, 0.014), RAY, "lamp", 0)
    return m


LYRE = smooth([(0.455, 0.0), (0.455, 1.0), (0.46, 1.95), (0.6, 2.32), (0.83, 2.68), (0.9, 3.08), (0.78, 3.48), (0.48, 3.75), (0.0, 3.85)], 3)
"""Stands inside one tile, opens above the machines and lets the cart fly through."""


def cart_post():
    m = Model("cart_post")
    whole = [(-y, z) for y, z in LYRE] + LYRE[::-1][1:]
    bow(m, whole, 0, 0.2, 0.09, SHELL, edge=0.025)
    bow(m, whole, 0, 0.09, 0.02, STONE, shift=0.046)
    ring = [point for point in whole if point[1] > 2.2]
    bow(m, ring, 0, 0.05, 0.016, RAY, "lamp", shift=-0.05)
    for side in (-1, 1):
        m.box((0, side * 0.455, 0.04), (0.34, 0.09, 0.08), GRAPHITE, "paint", 0.02)
    m.box((0, 0, 3.66), (0.14, 0.1, 0.34), SHELL, "paint", 0.02)
    m.box((0, 0, 3.53), (0.34, 0.17, 0.06), GRAPHITE, "paint", 0.015)
    return m


def _squares(m, x0, x1, y0, y1, z, size):
    """A chequered field."""
    columns, rows = round((x1 - x0) / size), round((y1 - y0) / size)
    wide, deep = (x1 - x0) / columns, (y1 - y0) / rows
    for i in range(columns):
        for j in range(rows):
            x, y = x0 + i * wide, y0 + j * deep
            m.face([(x, y, z), (x + wide, y, z), (x + wide, y + deep, z), (x, y + deep, z)], WHITE if (i + j) % 2 else DARK)


def _station(name, stage, ways, up):
    """`stage` is the middle of the platform, `ways` the ends of the belt and its lane."""
    m = Model(name)
    start, end, lane = ways
    m.strip(line((start, 0, 0), (end, 0, 0)), WIDTH, BELT, lane)
    for side in (-1, 1):
        rail(m, line((start, 0, 0), (end, 0, 0)), side, 3)
    m.box(((start + end) / 2, 0, 0.33), (end - start - 0.02, 0.6, 0.12), DARK, "paint", 0.01)
    leg(m, (start + end) / 2 + (-0.1 if stage > 0 else 0.1))
    # The platform: a grey block with a pale shoulder, rollers on top.
    m.box((stage, 0, 0.2), (0.98, 0.84, 0.36), STONE, "paint", 0.05, 3)
    m.box((stage, 0, 0.02), (0.98, 0.94, 0.04), GRAPHITE, "paint", 0.01)
    m.box((stage, 0, 0.42), (0.94, 0.8, 0.12), SHELL, "paint", 0.03, 2)
    m.box((stage, 0, BELT - 0.012), (0.84, 0.66, 0.02), "2a2e36", "rubber", 0.006)
    for step in range(3):
        chevron(m, (stage - 0.24 + step * 0.24, 0, BELT), 0.3, GLOW)
    for side in (-1, 1):
        # Masts with chevrons of light: up where the cart is loaded, down where it is emptied.
        m.box((stage, side * 0.455, 1.12), (0.16, 0.07, 2.2), SHELL, "paint", 0.02)
        m.box((stage, side * 0.455, 2.2), (0.2, 0.085, 0.1), GRAPHITE, "paint", 0.02)
        for step in range(5):
            m.at(stage, side * 0.492, 0.85 + step * 0.27, 0, 0, -90 * side)
            chevron(m, (0, 0, 0), 0.13, GLOW, turn=90 if up == (side < 0) else -90)
            m.at()
    return m


def _gantry(m, x, tilt):
    """Two poles and a board over the belt, tilted for whoever looks down. Leaves `m` on the board."""
    for side in (-1, 1):
        m.box((x, side * 0.455, 0.78), (0.07, 0.06, 1.56), GRAPHITE, "paint", 0.012)
    m.at(x, 0, 1.5, 0, tilt)
    m.box((0, 0, 0), (0.42, 1.06, 0.07), GRAPHITE, "paint", 0.025, 2)


def cart_start():
    m = _station("cart_start", 1.0, (-0.5, 0.5, 0), True)
    m.box((1.46, 0, 0.62), (0.07, 0.86, 0.32), DARK, "rubber", 0.02)
    # The lights that start a race.
    _gantry(m, -0.32, -40)
    for step, color in enumerate(("ff5a45", "ffc266", "8fe8b8")):
        y = 0.32 - step * 0.32
        m.tube((0, y, 0.03), (0, y, 0.05), 0.15, SHELL, "paint", 18)
        m.tube((0, y, 0.045), (0, y, 0.065), 0.125, color, "lamp", 18)
    m.at()
    return m


def cart_end():
    m = _station("cart_end", 0.0, (0.5, 1.5, 3), False)
    m.box((-0.46, 0, 0.62), (0.07, 0.86, 0.32), DARK, "rubber", 0.02)
    # The finish: a chequered board over the belt.
    _gantry(m, 1.32, 40)
    _squares(m, -0.2, 0.2, -0.5, 0.5, 0.037, 0.1)
    m.at()
    return m


def models():
    for build in (cart_start, cart_end, cart_post, cart_rail, cart_car):
        yield build()
