"""The two houses that may stand on the site beside the runway of Meridian Intercontinental. Only one of
them is ever built. x runs from west to east, y to the north, the front looks to the south (-y).
"""

import math
import random

from fogmoor import sheep
from forms import hoop, insert, pane, rod, turned
from kit import DARK, GRAPHITE, Model
from meridian import BRASS, CREAM, GOLD, LIGHT, MARBLE_SHADE, NAVY, ULTRA
from works import figure

BRICK, BRICK_DARK = "b5573c", "7d3626"
WOOL = "f1ead9"


def great_radar():
    """Sees every plane before its crew has seen the ocean. A drum with columns, and a dish on top."""
    m = Model("great_radar")
    m.tube((0, 0, 0), (0, 0, 0.35), 3.3, MARBLE_SHADE, "cloth", 28, 3.1)
    m.tube((0, 0, 0.35), (0, 0, 0.6), 2.9, CREAM, "cloth", 28)
    turned(m, (0, 0, 0.6), [(2.3, 0.0), (2.3, 3.4)], NAVY, "window", 24)
    for step in range(12):
        a = math.tau * step / 12
        x, y = math.cos(a) * 2.5, math.sin(a) * 2.5
        m.tube((x, y, 0.6), (x, y, 4.0), 0.17, CREAM, "cloth", 9)
        m.box((x, y, 4.05), (0.46, 0.46, 0.14), GOLD, "shell", 0.02)
        m.ball((x * 0.97, y * 0.97, 1.0), (0.16, 0.16, 0.16), LIGHT, "lamp", 6)
    turned(m, (0, 0, 4.1), [(2.85, 0.0), (2.95, 0.2), (2.95, 0.5), (2.5, 0.62), (1.4, 1.1), (1.1, 1.3)], CREAM, "shell", 28)
    hoop(m, (0, 0, 4.4), 2.96, 0.06, GOLD, "shell", "z", 28, 5)
    turned(m, (0, 0, 5.4), [(1.05, 0.0), (0.8, 1.3), (1.0, 1.6), (1.0, 1.75), (0.0, 1.8)], ULTRA, "shell", 20)
    # The dish: a bowl of brass ribs with a white skin.
    m.at(0, -0.3, 8.7, -90, 52)
    turned(m, (0, 0, 0), [(0.0, 0.0), (1.2, 0.14), (2.3, 0.55), (3.1, 1.15)], CREAM, "shell", 28)
    turned(m, (0, 0, 0), [(3.14, 1.13), (2.3, 0.48), (1.2, 0.05), (0.0, -0.1)], BRASS, "metal", 28)
    hoop(m, (0, 0, 1.15), 3.12, 0.09, GOLD, "shell", "z", 28, 5)
    for step in range(12):
        a = math.tau * step / 12
        spots = [(math.cos(a) * r, math.sin(a) * r, z) for r, z in ((0.3, -0.12), (1.3, 0.0), (2.35, 0.45), (3.1, 1.06))]
        rod(m, spots, 0.05, GOLD, "shell", 4)
    for step in range(3):
        a = math.tau * step / 3
        m.tube((math.cos(a) * 2.7, math.sin(a) * 2.7, 0.9), (0, 0, 2.7), 0.05, GRAPHITE, "paint", 5)
    m.ball((0, 0, 2.75), (0.5, 0.5, 0.6), GOLD, "shell", 10)
    m.ball((0, 0, 3.1), (0.2, 0.2, 0.2), "ff3b22", "lamp", 6)
    m.at()
    m.tube((0, 0, 7.0), (0, -0.2, 8.6), 0.3, GRAPHITE, "metal", 10)
    m.box((0, -2.5, 1.35), (0.9, 0.3, 1.5), GOLD, "shell", 0.04)
    m.box((0, -2.64, 1.3), (0.7, 0.08, 1.3), DARK, "paint", 0.02)
    for step in range(3):
        m.box((0, -3.2 - step * 0.25, 0.28 - step * 0.09), (1.8, 0.3, 0.12), CREAM, "cloth", 0.02)
    figure(m, 1.5, -3.6, 0, 200, "14192c", "14192c", 0, "2b1c14")
    figure(m, 2.1, -3.8, 0, 160, "e8d9b8", "2f4a70", 2, "d8d4cc")
    return m


def bale(m, x, y, z, turn, size=1.0):
    one = Model("bale")
    one.box((0, 0, 0.34), (1.0, 0.66, 0.66), WOOL, "cloth", 0.16, 2)
    for side in (-0.26, 0.26):
        one.box((side, 0, 0.34), (0.07, 0.7, 0.7), ULTRA, "cloth", 0.05)
    insert(m, one, x, y, z, turn, size=size)


def wool_mill():
    """Everything here falls softly: the wool goes under every slide and into every tray."""
    m = Model("wool_mill")
    rng = random.Random("wool")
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
    # A cello of gold over the door says who it is for.
    sign = Model("sign")
    sign.tube((0, 0, 0.32), (0.08, 0, 0.32), 0.34, GOLD, "shell", 18)
    sign.tube((0, 0, 0.78), (0.08, 0, 0.78), 0.25, GOLD, "shell", 18)
    sign.box((0.06, 0, 1.18), (0.07, 0.1, 0.8), BRASS, "shell", 0.01)
    sign.ball((0.06, 0, 1.6), (0.12, 0.16, 0.16), GOLD, "shell", 7)
    insert(m, sign, 0, -deep / 2 - 0.12, 2.0, -90, size=0.75)
    for x, y, z, turn in ((-2.6, -2.6, 0, 8), (-1.5, -2.7, 0, -6), (-2.1, -2.6, 0.66, 3), (2.4, -2.7, 0, 90), (1.6, -3.4, 0, 20)):
        bale(m, x, y, z, turn)
    for index, (x, y, turn) in enumerate(((-3.6, -3.6, 40), (-0.9, -4.1, 190), (3.7, -3.3, 120), (0.6, -4.6, 10))):
        insert(m, sheep(f"flock_{index}", index % 2 == 0, WOOL), x, y, 0, turn, size=0.9 + rng.random() * 0.15)
    figure(m, 1.0, -2.9, 0, 200, "3f8a78", "2c3340", 1, "2b1c14")
    return m


def models():
    yield great_radar()
    yield wool_mill()
