"""The two houses that may stand on the site beside the runway of Meridian Intercontinental. Only one of
them is ever built. x runs from west to east, y to the north, the front looks to the south (-y).
"""

from forms import hoop, insert, pane, rod
from kit import DARK, Model
from meridian import BRASS, CREAM, GOLD, LIGHT, MARBLE_SHADE, NAVY, ULTRA
from works import figure

BRICK, BRICK_DARK = "b5573c", "7d3626"
COPPER, STEEL, RED = "c47a4a", "8f9aa6", "d8343c"


def site_pier():
    """The pier of marble that carries whatever is built on the site. Its top is the ground."""
    m = Model("site_pier")
    wide, deep = 11.6, 8.8
    m.box((0, 0, -0.06), (wide, deep, 0.18), CREAM, "cloth", 0.02)
    for row in range(4):
        for column in range(5):
            tone = MARBLE_SHADE if (row + column) % 2 else CREAM
            m.box((-4.32 + column * 2.16, -3.09 + row * 2.06, 0.031), (2.1, 2.0, 0.01), tone, "cloth", 0)
    for side in (-1, 1):
        m.box((side * (wide / 2 + 0.03), 0, -0.02), (0.1, deep + 0.1, 0.12), GOLD, "shell", 0.01)
        m.box((0, side * (deep / 2 + 0.03), -0.02), (wide, 0.1, 0.12), GOLD, "shell", 0.01)
        for step in range(5):
            y = -deep / 2 + 0.3 + step * (deep - 0.6) / 4
            m.tube((side * (wide / 2 - 0.25), y, 0.03), (side * (wide / 2 - 0.25), y, 0.5), 0.15, NAVY, "shell", 10, 0.1)
            m.ball((side * (wide / 2 - 0.25), y, 0.58), (0.26, 0.26, 0.26), GOLD, "shell", 8)
        for y in (-deep / 2 + 0.3, deep / 2 - 0.3):
            m.tube((side * (wide / 2 - 0.9), y, 0.0), (side * (wide / 2 - 0.9), y, 1.9), 0.05, NAVY, "paint", 6)
            m.ball((side * (wide / 2 - 0.9), y, 2.0), (0.3, 0.3, 0.32), LIGHT, "lamp", 8)
    return m


def pipes(m, x, y, turn):
    """A stack of what hung in the hall: three pipes below, two above."""
    stack = Model("stack")
    for index, color in enumerate((COPPER, STEEL, COPPER, STEEL, COPPER)):
        row, place = divmod(index, 3)
        across, z = (place - 1 + row * 0.5) * 0.36, 0.2 + row * 0.31
        stack.tube((-1.1, across, z), (1.1, across, z), 0.17, color, "metal", 12)
        for end in (-1.1, 1.1):
            stack.tube((end - 0.05, across, z), (end + 0.05, across, z), 0.2, DARK, "metal", 12)
    insert(m, stack, x, y, 0, turn)


def boiler_house():
    """All the pipes that hung over the first pier have moved in here."""
    m = Model("boiler_house")
    wide, deep, high = 6.4, 3.4, 3.0
    m.box((0, 0, 0.12), (wide + 0.5, deep + 0.5, 0.24), MARBLE_SHADE, "cloth", 0.04)
    m.box((0, 0, 0.24 + high / 2), (wide, deep, high), BRICK, "cloth", 0.03)
    for z in (0.5, 1.9, 3.2):
        m.box((0, 0, z), (wide + 0.1, deep + 0.1, 0.12), CREAM, "cloth", 0.02)
    for index in range(5):
        x = -2.56 + index * 1.28
        for z in (1.22, 2.55):
            if index == 2 and z < 2:
                continue
            m.box((x, -deep / 2 - 0.02, z), (0.8, 0.08, 0.92), CREAM, "cloth", 0.02)
            pane(m, (x, -deep / 2 - 0.07, z), (0.64, 0.76), LIGHT, "window", "right")
            m.box((x, -deep / 2 - 0.09, z), (0.04, 0.03, 0.76), BRICK_DARK, "paint", 0)
            m.box((x, -deep / 2 - 0.09, z), (0.64, 0.03, 0.04), BRICK_DARK, "paint", 0)
    m.box((0, -deep / 2 - 0.03, 1.1), (1.2, 0.1, 1.6), GOLD, "shell", 0.03)
    m.box((0, -deep / 2 - 0.08, 1.05), (1.0, 0.08, 1.46), NAVY, "paint", 0.02)
    # A saw of three roofs with glass to the north.
    for index in range(4):
        x = -2.4 + index * 1.6
        for y0, y1 in ((-deep / 2 - 0.1, deep / 2 + 0.1),):
            left, right, low, top = x - 0.8, x + 0.8, high + 0.3, high + 1.15
            m.face([(left, y0, top), (right, y0, low), (right, y1, low), (left, y1, top)], ULTRA, "shell")
            m.face([(left, y0, low), (left, y0, top), (left, y1, top), (left, y1, low)], "8fc6ee", "window")
            m.face([(left, y1, low), (left, y1, top), (left, y0, top), (left, y0, low)], "8fc6ee", "window")
            m.face([(left, y0, low), (right, y0, low), (left, y0, top)], CREAM, "cloth")
            m.face([(left, y1, top), (right, y1, low), (left, y1, low)], CREAM, "cloth")
    m.tube((2.6, 0.9, 0.2), (2.6, 0.9, 6.6), 0.46, BRICK, "cloth", 14, 0.32)
    for z in (5.7, 6.1):
        m.tube((2.6, 0.9, z), (2.6, 0.9, z + 0.14), 0.46, CREAM, "cloth", 14)
    m.tube((2.6, 0.9, 6.5), (2.6, 0.9, 6.75), 0.44, GOLD, "shell", 14)
    # Two boilers in the yard, and the pipes that lead into the house.
    for y in (-0.55, 1.05):
        m.tube((-5.6, y, 0.95), (-3.7, y, 0.95), 0.66, COPPER, "metal", 20)
        for x in (-5.6, -4.65, -3.72):
            m.tube((x - 0.06, y, 0.95), (x + 0.06, y, 0.95), 0.71, BRASS, "shell", 20)
        m.box((-5.2, y, 0.2), (0.3, 1.1, 0.4), BRICK_DARK, "cloth", 0.02)
        m.box((-4.1, y, 0.2), (0.3, 1.1, 0.4), BRICK_DARK, "cloth", 0.02)
        rod(m, [(-4.65, y, 1.6), (-4.65, y, 2.35), (-3.2, y, 2.35)], 0.14, STEEL, "metal", 10)
        m.tube((-5.72, y, 0.95), (-5.66, y, 0.95), 0.3, GOLD, "shell", 16)
        hoop(m, (-5.8, y, 0.95), 0.2, 0.03, RED, "paint", "x", 16, 5)
    # A dial of gold over the door.
    m.tube((0, -deep / 2 - 0.12, 2.55), (0, -deep / 2 - 0.2, 2.55), 0.46, GOLD, "shell", 24)
    m.tube((0, -deep / 2 - 0.19, 2.55), (0, -deep / 2 - 0.23, 2.55), 0.38, CREAM, "paint", 24)
    m.box((0.1, -deep / 2 - 0.25, 2.64), (0.3, 0.03, 0.05), RED, "paint", 0)
    pipes(m, -1.9, -3.0, 6)
    pipes(m, 2.7, -3.2, -14)
    figure(m, 1.0, -2.9, 0, 200, "3f8a78", "2c3340", 1, "2b1c14")
    return m


def models():
    yield site_pier()
    yield boiler_house()
