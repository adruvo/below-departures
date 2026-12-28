"""The six finds of Aurora North. They follow the rules of `keepsakes.py`, which exports them with the others: the
front is -y, nothing is wider than 0.44 or deeper than 0.3."""

import math
import random

from craft import lathe
from forms import hoop, hose
from keepsakes import BRASS, INK, PAPER, PENCIL, RED, arrowed, notebook_page
from kit import DARK, WHITE, Model
from mathutils import Vector
from paper import Sheet

SNOW = ("f3f5f4", "e2e9ea")


def bear_lamp():
    """A lamp for polar bears. So that they can see who is there."""
    m = Model("bear_lamp")
    iron = "42505a"
    lathe(m, [(0.0, 0.0), (0.12, 0.0), (0.124, 0.014), (0.1, 0.03), (0.0, 0.032)], iron, "shell", 30)
    # The bear holds it itself.
    m.ball((0.0, 0.03, 0.115), (0.15, 0.13, 0.18), SNOW[0], "cloth", 18)
    m.ball((0.0, 0.0, 0.235), (0.115, 0.11, 0.105), SNOW[0], "cloth", 18)
    m.ball((0.0, -0.052, 0.22), (0.058, 0.06, 0.046), SNOW[1], "cloth", 14)
    m.ball((0.0, -0.083, 0.23), (0.022, 0.014, 0.016), INK, "shell", 10)
    for side in (-1, 1):
        m.ball((side * 0.043, 0.012, 0.282), (0.036, 0.026, 0.036), SNOW[1], "cloth", 11)
        m.ball((side * 0.024, -0.047, 0.25), (0.011, 0.009, 0.013), INK, "shell", 9)
        m.ball((side * 0.05, -0.045, 0.045), (0.056, 0.085, 0.045), SNOW[1], "cloth", 12)
    hose(m, [(-0.06, 0.0, 0.17), (-0.1, -0.02, 0.2), (-0.115, -0.03, 0.27)], [0.025, 0.024, 0.021], SNOW[0], "cloth", 11)
    hose(m, [(0.06, 0.0, 0.16), (0.085, -0.04, 0.12), (0.06, -0.066, 0.1)], [0.025, 0.023, 0.02], SNOW[0], "cloth", 11)
    # The lamp has a very long pole: nobody wanted to stand near.
    m.tube((-0.118, -0.03, 0.03), (-0.118, -0.03, 0.375), 0.007, "9a6b3f", "wood", 10)
    lathe(m, [(0.0, 0.0), (0.05, 0.0), (0.052, 0.008), (0.026, 0.045), (0.0, 0.05)], RED, "shell", 24, at=(-0.118, -0.03, 0.385))
    m.ball((-0.118, -0.03, 0.375), (0.05, 0.05, 0.05), "ffe09a", "lamp", 14)
    return m


def dog_sock():
    """A single dog sock. Three are missing. The dog says it was four."""
    m = Model("dog_sock")
    red, cream = "b5413a", "efe6d2"
    # It stands by itself. It has stood in the snow.
    points = [(-0.02, 0.02, 0.3), (-0.02, 0.02, 0.22), (-0.016, 0.018, 0.14), (0.0, 0.0, 0.075), (0.012, -0.045, 0.046), (0.014, -0.085, 0.044)]
    hose(m, points, [0.062, 0.058, 0.056, 0.06, 0.056, 0.04], red, "cloth", 18)
    for z in (0.268, 0.235, 0.17):
        hoop(m, (-0.02, 0.02, z), 0.0595, 0.007, cream, "cloth", "z", 26, 7)
    for step in range(20):
        a = math.tau * step / 20
        m.box((-0.02 + math.cos(a) * 0.061, 0.02 + math.sin(a) * 0.061, 0.31), (0.013, 0.013, 0.04), (red, "9c342e")[step % 2], "cloth", 0.004)
    m.ball((-0.02, 0.02, 0.322), (0.1, 0.1, 0.01), "5c1f1c", "cloth", 18)
    # The print of a paw, for those who put it on the wrong way.
    m.ball((0.012, -0.112, 0.056), (0.034, 0.014, 0.026), cream, "cloth", 11)
    for x, z in ((-0.016, 0.076), (0.002, 0.087), (0.022, 0.087), (0.04, 0.076)):
        m.ball((x, -0.106, z), (0.013, 0.012, 0.014), cream, "cloth", 8)
    # A darn, and the hole beside it.
    m.box((0.036, 0.0, 0.12), (0.01, 0.034, 0.034), "e0a52e", "cloth", 0.003)
    # A peg holds a note: one of four.
    m.box((-0.085, -0.02, 0.3), (0.012, 0.026, 0.07), "c79a62", "wood", 0.003)
    m.at(-0.105, -0.04, 0.24, -12, 0, 4)
    note = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.09, 0, (v - 0.5) * 0.08)), (0.09, 0.08))
    note.body(PAPER, 1, 1, thick=0.002)
    note.number("1", (0.16, 0.3), 0.034, 0.005, INK, lift=0.002)
    note.stroke([(0.44, 0.24), (0.56, 0.76)], 0.004, INK, lift=0.002)
    note.number("4", (0.62, 0.3), 0.034, 0.005, INK, lift=0.002)
    m.at()
    return m


def ice_cube():
    """An ice cube from the last ice age. Keep moving."""
    m = Model("ice_cube")
    # A box for one cube, with its lid open.
    m.box((0, 0.02, 0.045), (0.28, 0.2, 0.09), "6b4a33", "wood", 0.006)
    m.box((0, 0.02, 0.092), (0.25, 0.17, 0.008), "2f5f6b", "cloth", 0.002)
    m.at(0, 0.125, 0.095, 0, 0, -16)
    m.box((0, 0.012, 0.1), (0.28, 0.024, 0.2), "6b4a33", "wood", 0.005)
    m.box((0, -0.002, 0.1), (0.25, 0.006, 0.17), "2f5f6b", "cloth", 0.002)
    plate = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.16, -0.0065, 0.07 + v * 0.06)), (0.16, 0.06))
    plate.body("d8c48a", 1, 1, thick=0.002)
    plate.writing(random.Random(12), (0.14, 0.56), 0.86, 0.014, 0.0032, INK)
    plate.writing(random.Random(13), (0.14, 0.24), 0.6, 0.012, 0.003, INK)
    m.at()
    for x in (-0.09, 0.09):
        m.tube((x, -0.082, 0.07), (x, -0.09, 0.07), 0.012, BRASS, "metal", 12)
    # The cube. Somebody very small has walked over it.
    m.at(0.0, 0.0, 0.158, 27, 8, 6)
    m.box((0, 0, 0), (0.106, 0.106, 0.106), "bfe3ea", "glass", 0.014)
    m.box((0.008, 0.006, -0.006), (0.06, 0.06, 0.06), "e8f6f8", "glass", 0.02)
    for x, y, z, size in ((0.02, -0.02, 0.02, 0.012), (-0.022, 0.01, 0.028, 0.009), (0.0, 0.02, -0.03, 0.01), (-0.028, -0.02, -0.012, 0.007)):
        m.ball((x, y, z), (size, size, size), WHITE, "shell", 8)
    for step in range(5):
        side = 1 if step % 2 else -1
        m.ball((-0.036 + step * 0.018, side * 0.008, 0.0545), (0.009, 0.006, 0.003), "7fa9b3", "cloth", 7)
    m.at()
    m.ball((0.05, -0.03, 0.098), (0.06, 0.045, 0.006), "a9d3dc", "glass", 14)
    return m


def silence_tape():
    """A recording of silence, side B. Side A was better."""
    m = Model("silence_tape")
    # It leans on a small stand of brass.
    for side in (-1, 1):
        rod = [(side * 0.09, 0.09, 0.008), (side * 0.09, -0.07, 0.008), (side * 0.09, -0.082, 0.03)]
        hose(m, rod, [0.005] * 3, BRASS, "metal", 7)
        m.tube((side * 0.09, 0.09, 0.008), (side * 0.09, 0.03, 0.17), 0.005, BRASS, "metal", 8)
    m.at(0, -0.05, 0.018, 0, 0, -14)
    m.box((0, 0.014, 0.135), (0.4, 0.028, 0.26), "3a434c", "shell", 0.01)
    label = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.36, -0.0008, 0.105 + v * 0.145)), (0.36, 0.145))
    label.body(PAPER, 1, 1, thick=0.002)
    label.patch([(0.0, 0.0), (1.0, 0.0), (1.0, 0.2), (0.0, 0.2)], "2f6f7d", lift=0.002)
    label.stroke([(0.05, 0.62), (0.05, 0.94)], 0.006, RED, lift=0.003)
    label.stroke([(0.05, 0.94), (0.1, 0.92), (0.105, 0.83), (0.05, 0.79), (0.112, 0.75), (0.112, 0.65), (0.05, 0.62)], 0.006, RED, lift=0.003)
    # The title is a long line of nothing at all.
    label.stroke([(0.2, 0.78), (0.94, 0.78)], 0.0036, PENCIL, lift=0.003)
    label.writing(random.Random(6), (0.7, 0.86), 0.93, 0.012, 0.003, PENCIL)
    # The window with its two reels.
    m.box((0, -0.004, 0.162), (0.2, 0.008, 0.062), "20262c", "shell", 0.004)
    for side, wound in ((-1, 0.027), (1, 0.019)):
        m.tube((side * 0.062, -0.006, 0.162), (side * 0.062, -0.0105, 0.162), wound, "5b3a28", "shell", 22)
        m.tube((side * 0.062, -0.0105, 0.162), (side * 0.062, -0.0125, 0.162), 0.0125, WHITE, "shell", 16)
        for step in range(6):
            a = math.tau * step / 6
            m.box((side * 0.062 + math.cos(a) * 0.008, -0.013, 0.162 + math.sin(a) * 0.008), (0.004, 0.002, 0.004), DARK, "shell", 0)
    m.box((0, -0.004, 0.04), (0.26, 0.01, 0.05), "323a42", "shell", 0.005)
    for x in (-0.17, 0.17):
        for z in (0.03, 0.245):
            m.tube((x, 0.0, z), (x, -0.003, z), 0.007, "b9c0c6", "metal", 9)
    # The tape has come out. One hears that too.
    hose(m, [(-0.05, -0.006, 0.02), (-0.03, -0.03, 0.0), (0.03, -0.045, 0.006), (0.055, -0.02, -0.004), (0.09, -0.012, 0.018)], [0.0045] * 5, "5b3a28", "shell", 6, 0.35)
    m.at()
    return m


def unsent_postcard():
    """A postcard from the south, unsent. It is warm. I do not like it."""
    m = Model("unsent_postcard")
    # It stands in a snowball, to keep it cool.
    m.ball((0.0, 0.03, 0.04), (0.3, 0.17, 0.12), SNOW[0], "cloth", 18)
    m.ball((-0.1, 0.0, 0.028), (0.13, 0.11, 0.075), SNOW[1], "cloth", 14)
    m.ball((0.11, -0.01, 0.025), (0.12, 0.1, 0.066), SNOW[1], "cloth", 14)
    m.at(0.0, 0.0, 0.058, -5, -4, -8)
    card = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.36, 0, v * 0.25)), (0.36, 0.25))
    card.body(WHITE, 1, 1, thick=0.004)
    card.patch([(0.03, 0.4), (0.97, 0.4), (0.97, 0.96), (0.03, 0.96)], "8fd0de", lift=0.0026)
    card.patch([(0.03, 0.27), (0.97, 0.27), (0.97, 0.46), (0.03, 0.46)], "2f8f9f", lift=0.003)
    card.patch([(0.03, 0.04), (0.97, 0.04), (0.97, 0.2), (0.6, 0.28), (0.03, 0.31)], "f0d59a", lift=0.0034)
    card.dot((0.24, 0.76), 0.026, "ffc23d", 22, lift=0.0034)
    # A palm.
    card.stroke([(0.76, 0.18), (0.735, 0.4), (0.75, 0.66)], 0.009, "8a5a34", soft=3, lift=0.004)
    for u, v in ((0.58, 0.6), (0.6, 0.78), (0.74, 0.88), (0.89, 0.79), (0.93, 0.6)):
        card.stroke([(0.75, 0.68), ((0.75 + u) / 2, (0.68 + v) / 2 + 0.06), (u, v)], 0.011, "3f8a4f", soft=3, lift=0.0044)
    # Under it somebody in a fur coat.
    card.dot((0.4, 0.23), 0.027, "6b4a33", 16, squash=1.25, lift=0.004)
    card.dot((0.4, 0.4), 0.016, "e2b08e", 14, lift=0.0046)
    card.stroke([(0.34, 0.44), (0.46, 0.44)], 0.014, "6b4a33", lift=0.005)
    # The place for the stamp is empty.
    dash = [(0.82, 0.06), (0.94, 0.06), (0.94, 0.17), (0.82, 0.17), (0.82, 0.06)]
    for a, b in zip(dash, dash[1:]):
        for part in range(3):
            s, e = part / 3 + 0.05, part / 3 + 0.22
            card.stroke([(a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s), (a[0] + (b[0] - a[0]) * e, a[1] + (b[1] - a[1]) * e)], 0.0024, PENCIL, lift=0.005)
    m.at()
    return m


def page_seven():
    """In the dark one hears which belt is tired."""
    m, sheet = notebook_page("page_seven", "7", 0.1)
    # Three belts asleep, one with its eye open.
    for row in range(4):
        v = 0.7 - row * 0.145
        ink = "9c2f22" if row == 2 else PENCIL
        sheet.stroke([(0.2, v), (0.66, v)], 0.0052, ink)
        sheet.stroke([(0.2, v - 0.05), (0.66, v - 0.05)], 0.0052, ink)
        for u in (0.2, 0.66):
            sheet.ring((u, v - 0.025), 0.0062, 0.0036, ink, 14)
        if row == 2:
            # The tired one sags in the middle.
            sheet.stroke([(0.24, v - 0.052), (0.43, v - 0.088), (0.62, v - 0.052)], 0.004, ink, soft=3)
        else:
            u = 0.73
            for size in (0.03, 0.042):
                sheet.stroke([(u, v + 0.004), (u + size, v + 0.004), (u, v - size), (u + size, v - size)], 0.0034, PENCIL)
                u += size + 0.018
    # An ear, and a line from it.
    sheet.ring((0.86, 0.36), 0.02, 0.0042, "9c2f22", 18, start=-60, end=220)
    sheet.ring((0.86, 0.36), 0.0095, 0.0034, "9c2f22", 14, start=-20, end=200)
    arrowed(sheet, [(0.8, 0.345), (0.75, 0.36), (0.7, 0.385)], 0.0045, "9c2f22", 3)
    return m


NORTH_FINDS = (bear_lamp, dog_sock, ice_cube, silence_tape, unsent_postcard, page_seven)
