"""The six finds of Meridian. They follow the rules of `keepsakes.py`, which exports them with the others: the
front is -y, nothing is wider than 0.44 or deeper than 0.3."""

import math
import random

from craft import lathe
from forms import hoop, hose
from keepsakes import BRASS, INK, PAPER, PENCIL, RED, notebook_page
from kit import DARK, WHITE, Model
from mathutils import Vector
from paper import Sheet

NAVY = "223887"


def clock_no_hands():
    """A clock without hands. It is on time."""
    m = Model("clock_no_hands")
    m.box((0, 0.02, 0.02), (0.26, 0.14, 0.04), "5a3a26", "wood", 0.008)
    m.box((0, 0.02, 0.048), (0.2, 0.11, 0.016), "6b4630", "wood", 0.005)
    m.at(0, 0.02, 0.2, 0, 0, 0)
    m.tube((0, 0.045, 0), (0, -0.045, 0), 0.142, "5a3a26", "wood", 44)
    m.tube((0, -0.045, 0), (0, -0.056, 0), 0.136, BRASS, "metal", 44)
    m.tube((0, -0.056, 0), (0, -0.059, 0), 0.122, "f6f0df", "shell", 44)
    for hour in range(12):
        a = math.tau * hour / 12
        long = 0.022 if hour % 3 == 0 else 0.013
        for step in range(3):
            r = 0.104 - long * step / 3
            m.ball((math.sin(a) * r, -0.06, math.cos(a) * r), (0.0095, 0.003, 0.0095), INK, "shell", 8)
    m.tube((0, -0.059, 0), (0, -0.066, 0), 0.009, BRASS, "metal", 16)
    m.at()
    for side in (-1, 1):
        m.ball((side * 0.05, 0.02, 0.348), (0.05, 0.05, 0.036), BRASS, "metal", 14)
    # The hands lie in front of it. Nobody has missed them.
    m.tube((-0.09, -0.085, 0.006), (-0.01, -0.105, 0.006), 0.0048, DARK, "metal", 7)
    m.tube((0.03, -0.1, 0.006), (0.085, -0.075, 0.006), 0.006, DARK, "metal", 7)
    return m


def crown_travel_size():
    """A crown, travel size. Folds."""
    m = Model("crown_travel_size")
    # Its box is a soap dish with a cushion.
    m.box((0, 0.03, 0.03), (0.3, 0.2, 0.06), "7c2742", "cloth", 0.012)
    m.ball((0, 0.03, 0.066), (0.25, 0.16, 0.04), "a83a58", "cloth", 20)
    m.at(0, 0.03, 0.088, 14, 6, 0)
    for step in range(12):
        a, b = math.tau * step / 12, math.tau * (step + 1) / 12
        p, q = (math.cos(a) * 0.086, math.sin(a) * 0.086), (math.cos(b) * 0.086, math.sin(b) * 0.086)
        m.tube((*p, 0.012), (*q, 0.012), 0.009, BRASS, "metal", 8)
        m.tube((*p, 0.036), (*q, 0.036), 0.005, BRASS, "metal", 8)
        # A hinge at every point: it lies flat in a pocket.
        m.tube((*p, 0.004), (*p, 0.046), 0.0075, "b98a2c", "metal", 9)
        if step % 2 == 0:
            m.tube((*p, 0.04), (p[0] * 1.1, p[1] * 1.1, 0.108), 0.006, BRASS, "metal", 8)
            m.ball((p[0] * 1.11, p[1] * 1.11, 0.115), (0.022, 0.022, 0.022), (RED, "3f86e0", "3f9f6a")[step // 2 % 3], "glass", 12)
    m.at()
    # The tag of the cabin crew.
    m.at(0.1, -0.125, 0.0, -8, 0, -18)
    tag = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.1, 0, v * 0.12)), (0.1, 0.12))
    tag.body(PAPER, 1, 1, thick=0.003)
    tag.patch([(0.0, 0.76), (1.0, 0.76), (1.0, 1.0), (0.0, 1.0)], NAVY, lift=0.002)
    tag.writing(random.Random(4), (0.12, 0.52), 0.88, 0.012, 0.003, INK)
    tag.writing(random.Random(5), (0.12, 0.26), 0.66, 0.012, 0.003, INK)
    m.at()
    return m


def samba_shoes():
    """Two samba shoes that dance at night. Not with each other."""
    m = Model("samba_shoes")
    for side, turn, lift in ((-1, 34, 0.0), (1, -30, 0.0)):
        color = ("e0457b", "f0b93a")[side > 0]
        m.at(side * 0.1, 0.02, lift, turn)
        sole = [(0, 0.085, 0.09), (0, 0.045, 0.082), (0, -0.01, 0.036), (0, -0.06, 0.012), (0, -0.1, 0.012)]
        hose(m, sole, [0.03, 0.028, 0.026, 0.034, 0.026], color, "shell", 14, 0.42)
        # A heel as long as the night.
        m.tube((0, 0.088, 0.0), (0, 0.086, 0.084), 0.009, BRASS, "metal", 12)
        hoop(m, (0, -0.066, 0.02), 0.036, 0.009, color, "cloth", "y", 18, 8, 0, 180)
        hose(m, [(-0.028, 0.085, 0.1), (-0.036, 0.05, 0.142), (0.0, 0.022, 0.156), (0.036, 0.05, 0.142), (0.028, 0.085, 0.1)], [0.005] * 5, color, "cloth", 7)
        hose(m, [(-0.027, 0.1, 0.09), (0, 0.116, 0.13), (0.027, 0.1, 0.09)], [0.012, 0.015, 0.012], color, "shell", 9)
        # Feathers, for the turn.
        for step in range(5):
            a = math.radians(-60 + step * 30)
            tip = (math.sin(a) * 0.07, 0.125, 0.15 + math.cos(a) * 0.07)
            hose(m, [(0, 0.118, 0.14), ((tip[0]) * 0.6, 0.128, 0.14 + (tip[2] - 0.14) * 0.62), tip], [0.005, 0.014, 0.004], ("3fa7b8", "f3ecd8")[step % 2], "cloth", 7, 0.4)
        for bead in range(5):
            m.ball((-0.026 + bead * 0.013, -0.066 - 0.012 * (2 - abs(bead - 2)) * 0.4, 0.062), (0.011, 0.011, 0.011), WHITE, "glass", 8)
        m.at()
    return m


def case_in_case():
    """A suitcase inside a suitcase inside. The smallest one has a boarding pass."""
    m = Model("case_in_case")
    colors = ("8a5a34", "2f6f7d", RED)
    lines = ("b9834f", "a9d3dc", "f0c8a0")
    place = ((0.0, 0.08, 1.0), (-0.01, -0.005, 0.62), (0.0, -0.062, 0.36))
    for (x, y, size), color, inside in zip(place, colors, lines):
        wide, high, deep = 0.38 * size, 0.25 * size, 0.1 * size
        m.box((x, y, high / 2), (wide, deep, high), color, "shell", 0.014 * size)
        m.box((x, y - deep / 2 - 0.001, high / 2), (wide * 0.9, 0.004, high * 0.86), inside, "cloth", 0.003)
        for side in (-1, 1):
            m.box((x + side * wide * 0.33, y - 0.001, high / 2), (0.028 * size, deep * 1.03, high * 1.015), DARK, "cloth", 0.002)
        hoop(m, (x, y, high), 0.045 * size, 0.0075 * size, DARK, "shell", "y", 18, 8, 0, 180)
        # Its lid lies open to the side.
        m.at(x + wide / 2, y - deep / 2, 0, -62)
        m.box((wide * 0.21, 0, high / 2), (wide * 0.42, 0.012 * size, high * 0.96), color, "shell", 0.005 * size)
        m.at()
    m.at(-0.01, -0.125, 0.0, 4, 0, -12)
    card = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.12, 0, v * 0.056)), (0.12, 0.056))
    card.body(PAPER, 1, 1, thick=0.002)
    card.patch([(0.0, 0.7), (1.0, 0.7), (1.0, 1.0), (0.0, 1.0)], NAVY, lift=0.002)
    card.writing(random.Random(8), (0.08, 0.36), 0.62, 0.01, 0.0026, INK)
    for bar in range(7):
        card.stroke([(0.72 + bar * 0.03, 0.12), (0.72 + bar * 0.03, 0.6)], 0.0016 + 0.0009 * (bar % 3), INK, lift=0.002)
    m.at()
    return m


def first_ticket():
    """The first ticket ever sold here. One way."""
    m = Model("first_ticket")
    # In a frame of brass, on two feet.
    m.at(0, 0.0, 0.02, 0, 0, -12)
    for z in (0.0, 0.24):
        m.box((0, 0, z), (0.4, 0.022, 0.018), BRASS, "metal", 0.004)
    for side in (-1, 1):
        m.box((side * 0.195, 0, 0.12), (0.018, 0.022, 0.25), BRASS, "metal", 0.004)
    m.box((0, 0.008, 0.12), (0.38, 0.006, 0.23), NAVY, "cloth", 0)
    ticket = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.31, -0.002, 0.045 + v * 0.15)), (0.31, 0.15))
    ticket.body("ead9ae", 1, 1, thick=0.003)
    ticket.stroke([(0.02, 0.05), (0.98, 0.05), (0.98, 0.95), (0.02, 0.95), (0.02, 0.05)], 0.003, "8c6a35", lift=0.002)
    ticket.number("1", (0.79, 0.52), 0.05, 0.009, RED, lift=0.003)
    ticket.writing(random.Random(3), (0.08, 0.76), 0.66, 0.017, 0.004, INK)
    # One arrow. There is no other.
    ticket.stroke([(0.1, 0.42), (0.6, 0.42)], 0.005, NAVY, lift=0.003)
    for side in (-1, 1):
        ticket.stroke([(0.545, 0.42 + side * 0.09), (0.6, 0.42)], 0.005, NAVY, lift=0.003)
    ticket.writing(random.Random(2), (0.08, 0.16), 0.5, 0.012, 0.003, PENCIL)
    # The hole of the man at the door.
    ticket.dot((0.71, 0.2), 0.008, NAVY, 16, lift=0.004)
    m.at()
    for side in (-1, 1):
        m.tube((side * 0.15, -0.03, 0.006), (side * 0.15, 0.09, 0.006), 0.007, BRASS, "metal", 8)
        m.tube((side * 0.15, 0.085, 0.006), (side * 0.15, 0.03, 0.13), 0.005, BRASS, "metal", 8)
    return m


def page_eight():
    """Page eight. There is nothing on it."""
    return notebook_page("page_eight", "8", 0.1, False)[0]


MIDDLE_FINDS = (clock_no_hands, crown_travel_size, samba_shoes, case_in_case, first_ticket, page_eight)
