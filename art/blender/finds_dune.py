"""The six finds of Dune Gate. They follow the rules of `keepsakes.py`, which exports them with the others: the front is
-y, nothing is wider than 0.44 or deeper than 0.3."""

import math
import random

from craft import lathe
from forms import hoop, hose
from kit import DARK, WHITE, Model
from keepsakes import BRASS, GOLD, INK, PAPER, PENCIL, RED, WALNUT, arrowed, easel, notebook_page
from mathutils import Vector
from paper import Sheet

SAND = "e3b25c"


def sideways_hourglass():
    """An hourglass that runs sideways. Accurate twice a day."""
    m = Model("sideways_hourglass")
    # Two feet carry it lying down.
    m.box((0, 0.02, 0.014), (0.36, 0.17, 0.028), WALNUT, "wood", 0.006)
    for side in (-1, 1):
        m.box((side * 0.075, 0.02, 0.06), (0.024, 0.09, 0.07), WALNUT, "wood", 0.005)
    high = 0.17
    for side in (-1, 1):
        m.tube((side * 0.158, 0.02, high), (side * 0.182, 0.02, high), 0.105, WALNUT, "wood", 32)
        m.tube((side * 0.153, 0.02, high), (side * 0.158, 0.02, high), 0.096, BRASS, "metal", 32)
    for step in range(3):
        a = math.tau * step / 3 + math.pi / 2
        m.tube((-0.16, 0.02 + math.cos(a) * 0.09, high + math.sin(a) * 0.09), (0.16, 0.02 + math.cos(a) * 0.09, high + math.sin(a) * 0.09), 0.0068, BRASS, "metal", 9)
    # The sand lies on the bottom of both halves and has given up.
    for side in (-1, 1):
        for step in range(7):
            x = side * (0.045 + step * 0.0155)
            deep = 0.03 + 0.036 * math.sin(min(step, 5) / 5 * math.pi / 2)
            m.ball((x, 0.02, high - 0.05 - 0.005 * step + 0.012 * (side + 1)), (0.034, deep * 1.7, 0.034), SAND, "cloth", 12)
    m.tube((-0.05, 0.02, high - 0.004), (0.05, 0.02, high - 0.004), 0.0045, SAND, "cloth", 8)
    m.at(0, 0.02, high, 0, 90)
    lathe(m, [(0.078, -0.153), (0.084, -0.12), (0.074, -0.07), (0.038, -0.025), (0.013, 0.0), (0.038, 0.025), (0.074, 0.07), (0.084, 0.12), (0.078, 0.153)][::-1], "c7dfe2", "glass", 30)
    m.at()
    plate = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.12, -0.0665, 0.004 + v * 0.02)), (0.12, 0.02))
    plate.body(BRASS, 1, 1, thick=0.002)
    plate.stroke([(0.2, 0.5), (0.8, 0.5)], 0.003, WALNUT, lift=0.002)
    return m


def camel_pass():
    """A camel's boarding pass. Window seat. Both humps."""
    m = Model("camel_pass")
    rng = random.Random(6)
    easel(m, 0.1)
    turn, lean = math.radians(-3), math.radians(15)
    wide, high = 0.39, 0.2

    def place(u, v):
        x, z = (u - 0.5) * wide, (v - 0.5) * high
        return Vector((x * math.cos(turn) - z * math.sin(turn), -0.045 + (z + high / 2) * math.sin(lean), 0.135 + (x * math.sin(turn) + z * math.cos(turn)) * math.cos(lean)))

    card = Sheet(m, place, (wide, high))
    # The lower corner has been tasted.
    card.body(PAPER, 1, 1, thick=0.004)
    card.patch([(0.0, 0.8), (1.0, 0.8), (1.0, 1.0), (0.0, 1.0)], "c9822b", lift=0.003)
    card.writing(rng, (0.05, 0.87), 0.42, 0.018, 0.0045, WHITE)
    for step in range(11):
        card.stroke([(0.72, 0.03 + step * 0.07), (0.72, 0.06 + step * 0.07)], 0.003, "a99c80", lift=0.003)
    # Its photo: two humps, one opinion.
    card.patch([(0.05, 0.12), (0.4, 0.12), (0.4, 0.72), (0.05, 0.72)], "bfe0e6", lift=0.003)
    card.patch([(0.05, 0.12), (0.4, 0.12), (0.4, 0.27), (0.05, 0.24)], SAND, lift=0.0034)
    fur = "a8743f"
    card.dot((0.21, 0.38), 0.031, fur, 18, 0.68, lift=0.004)
    for u in (0.165, 0.25):
        card.dot((u, 0.49), 0.0155, fur, 14, 1.15, lift=0.0042)
    card.stroke([(0.28, 0.4), (0.315, 0.42), (0.33, 0.5), (0.335, 0.6)], 0.013, fur, soft=3, lift=0.0042)
    card.dot((0.35, 0.615), 0.0135, fur, 14, 0.72, lift=0.0046)
    card.dot((0.345, 0.63), 0.0028, INK, 8, lift=0.0056)
    for u in (0.15, 0.18, 0.245, 0.275):
        card.stroke([(u, 0.36), (u, 0.17)], 0.0065, fur, lift=0.0042)
    for row in range(3):
        card.writing(rng, (0.45, 0.66 - row * 0.16), 0.66 - 0.03 * row, 0.014, 0.0036, INK)
    card.number("2", (0.79, 0.42), 0.05, 0.0085, RED, lift=0.003)
    card.ring((0.815, 0.53), 0.046, 0.004, RED, 26, lift=0.003)
    for step in range(12):
        u = 0.77 + step * 0.0165
        card.stroke([(u, 0.08), (u, 0.22)], 0.002 + 0.0024 * ((step * 5) % 3), INK, lift=0.003)
    return m


def small_carpet():
    """A carpet, 40 by 40 centimetres. It flies. Not far."""
    m = Model("small_carpet")
    wide, deep = 0.36, 0.25
    red, blue, cream = "9b2c3f", "23507a", "efe0ba"

    def wave(u, v):
        x, y = (u - 0.5) * wide, (v - 0.5) * deep
        return Vector((x, y, 0.15 + 0.026 * math.sin(u * 6.6 + 0.6) + 0.02 * (v - 0.5)))

    rug = Sheet(m, wave, (wide, deep))
    rug.body(red, 22, 6, "7a2233", thick=0.01)

    def frame(a, b, color, lift):
        for (u0, v0), (u1, v1) in (((a, a), (1 - a, b)), ((a, 1 - b), (1 - a, 1 - a)), ((a, b), (b, 1 - b)), ((1 - b, b), (1 - a, 1 - b))):
            parts = 16 if u1 - u0 > 0.5 else 2
            for step in range(parts):
                left, right = u0 + (u1 - u0) * step / parts, u0 + (u1 - u0) * (step + 1) / parts
                rug.patch([(left, v0), (right, v0), (right, v1), (left, v1)], color, lift=lift)

    frame(0.05, 0.075, cream, 0.0055)
    frame(0.09, 0.15, blue, 0.0055)
    frame(0.165, 0.18, GOLD, 0.0055)
    for step in range(9):
        u = 0.14 + step * 0.09
        for v in (0.12, 0.88):
            rug.dot((u, v), 0.0065, GOLD, 8, lift=0.0075)
    for step in range(3):
        u = 0.3 + step * 0.2
        rug.patch([(u - 0.085, 0.5), (u, 0.28), (u + 0.085, 0.5), (u, 0.72)], (blue, cream, blue)[step], lift=0.006)
        rug.patch([(u - 0.045, 0.5), (u, 0.385), (u + 0.045, 0.5), (u, 0.615)], (GOLD, red, GOLD)[step], lift=0.0085)
    # A fringe at both ends, blown back by the speed it does not have.
    for end in (0, 1):
        for step in range(15):
            foot = wave(end, 0.03 + step * 0.067)
            side = 1 if end else -1
            hose(m, [foot, foot + Vector((side * 0.018, 0.002, -0.003)), foot + Vector((side * 0.033, 0.003, -0.012))], [0.0042, 0.0036, 0.002], cream, "cloth", 5)
    # What holds it up is a brass foot. It is on the invoice.
    lathe(m, [(0.0, 0.0), (0.075, 0.0), (0.078, 0.008), (0.03, 0.018), (0.0095, 0.03), (0.0095, 0.13), (0.0, 0.13)], BRASS, "metal", 26)
    m.at(0.0, -0.125, 0.052, 0, 0, -8)
    note = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.12, 0, (v - 0.5) * 0.06)), (0.12, 0.06))
    note.body(PAPER, 1, 1, thick=0.002)
    note.number("4", (0.22, 0.3), 0.024, 0.0045, RED, lift=0.002)
    note.number("0", (0.4, 0.3), 0.024, 0.0045, RED, lift=0.002)
    note.stroke([(0.66, 0.5), (0.86, 0.5)], 0.004, INK, lift=0.002)
    m.at()
    m.tube((0, -0.12, 0.022), (0, -0.03, 0.01), 0.004, BRASS, "metal", 7)
    return m


def wise_tooth():
    """A tooth in a velvet box. It was a wisdom tooth. It knew."""
    m = Model("wise_tooth")
    velvet, dark = "5a2350", "3d1838"
    m.box((0, 0.0, 0.045), (0.28, 0.2, 0.09), velvet, "cloth", 0.016, 3)
    m.box((0, 0.0, 0.09), (0.284, 0.204, 0.008), GOLD, "metal", 0.003)
    m.box((0, 0.0, 0.094), (0.25, 0.17, 0.012), "f0e4ea", "cloth", 0.005)
    # The lid stands open behind it.
    m.at(0, 0.112, 0.095, 0, 0, -14)
    m.box((0, 0.02, 0.1), (0.28, 0.045, 0.2), velvet, "cloth", 0.016, 3)
    m.box((0, -0.004, 0.1), (0.284, 0.006, 0.204), GOLD, "metal", 0.002)
    m.box((0, -0.008, 0.1), (0.25, 0.008, 0.17), "f0e4ea", "cloth", 0.004)
    m.at()
    # A cushion, and the tooth, which looks as if it had been asked for advice.
    m.ball((0, -0.01, 0.105), (0.19, 0.13, 0.05), dark, "cloth", 16)
    ivory = "fbf6e6"
    for x in (-0.028, 0.028):
        for y in (-0.022, 0.018):
            m.ball((x, y - 0.01, 0.205), (0.062, 0.056, 0.05), ivory, "shell", 14)
    m.ball((0, -0.012, 0.183), (0.108, 0.094, 0.075), ivory, "shell", 18)
    for side in (-1, 1):
        hose(m, [(side * 0.024, -0.012, 0.165), (side * 0.034, -0.012, 0.135), (side * 0.026, -0.012, 0.112)], [0.027, 0.02, 0.008], ivory, "shell", 12)
    # It has been polished for eighty years, and it wears a very small crown.
    m.at(0, -0.012, 0.226)
    hoop(m, (0, 0, 0), 0.034, 0.0058, GOLD, "metal", "z", 26, 7)
    for step in range(7):
        a = math.tau * step / 7 - math.pi / 2
        x, y = math.cos(a) * 0.034, math.sin(a) * 0.034
        hose(m, [(x, y, 0.0), (x * 1.12, y * 1.12, 0.028)], [0.0068, 0.001], GOLD, "metal", 6)
        m.ball((x * 1.13, y * 1.13, 0.029), (0.0085, 0.0085, 0.0085), RED if step % 2 else GOLD, "shell", 8)
    m.at()
    hoop(m, (0, -0.104, 0.07), 0.012, 0.0036, GOLD, "metal", "y", 18, 6)
    return m


def clapper_board():
    """A clapper board, take 94. They used take 1."""
    m = Model("clapper_board")
    m.at(0, 0.02, 0.0, 0, 0, -9)
    m.box((0, 0.0, 0.125), (0.34, 0.016, 0.23), "26282b", "wood", 0.005)
    board = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.33, -0.0085, 0.016 + v * 0.218)), (0.33, 0.218))
    chalk = "eef0ec"
    for v in (0.34, 0.67):
        board.stroke([(0.03, v), (0.97, v)], 0.0028, chalk, lift=0.002)
    board.stroke([(0.5, 0.67), (0.5, 0.97)], 0.0028, chalk, lift=0.002)
    rng = random.Random(94)
    board.writing(rng, (0.06, 0.8), 0.44, 0.022, 0.0045, chalk)
    board.writing(rng, (0.56, 0.8), 0.9, 0.022, 0.0045, chalk)
    board.writing(rng, (0.06, 0.48), 0.34, 0.02, 0.0045, chalk)
    board.number("9", (0.62, 0.41), 0.045, 0.0085, "f0b53a", lift=0.002)
    board.number("4", (0.79, 0.41), 0.045, 0.0085, "f0b53a", lift=0.002)
    # Ninety-three of them, in fives; the last ones without hope.
    for group in range(6):
        for tick in range(4):
            u = 0.07 + group * 0.145 + tick * 0.022
            board.stroke([(u, 0.09), (u + 0.004 * (tick % 2), 0.25)], 0.0034, chalk, lift=0.002)
        board.stroke([(0.055 + group * 0.145, 0.12), (0.15 + group * 0.145, 0.23)], 0.0034, chalk, lift=0.002)

    def stick(turn, high):
        m.at(-0.165, 0.02, high, 0, turn, 0)
        m.box((0.17, 0, 0.018), (0.34, 0.018, 0.036), chalk, "wood", 0.003)
        for step in range(5):
            x = 0.02 + step * 0.068
            face = Sheet(m, lambda u, v: Vector((u, -0.0095, v)), (1.0, 1.0))
            face.patch([(x, 0.001), (x + 0.032, 0.001), (x + 0.05, 0.035), (x + 0.018, 0.035)], "26282b", lift=0.0012)
        m.at()

    stick(0, 0.238)
    stick(-19, 0.277)
    m.tube((-0.152, 0.004, 0.277), (-0.152, 0.036, 0.277), 0.0125, BRASS, "metal", 14)
    for x in (-0.12, 0.12):
        m.box((x, 0.05, 0.008), (0.03, 0.13, 0.016), WALNUT, "wood", 0.004)
    # It has been in the desert.
    m.ball((0.12, -0.03, 0.004), (0.12, 0.07, 0.018), SAND, "cloth", 12)
    m.ball((-0.13, -0.025, 0.003), (0.08, 0.05, 0.012), SAND, "cloth", 10)
    return m


def page_six():
    """Never argue with a road. Fly over: a cart that drives across, and a bridge that does not care."""
    m, sheet = notebook_page("page_six", "6", 0.08)
    # The road from above, with its middle line, and an angry tractor on it.
    for u in (0.44, 0.68):
        sheet.stroke([(u, 0.32), (u, 0.7)], 0.005, PENCIL)
    for step in range(5):
        sheet.stroke([(0.56, 0.335 + step * 0.077), (0.56, 0.37 + step * 0.077)], 0.0045, PENCIL)
    sheet.patch([(0.585, 0.36), (0.655, 0.36), (0.655, 0.45), (0.585, 0.45)], "c9822b", lift=0.0026)
    sheet.dot((0.62, 0.42), 0.0085, DARK, 10, lift=0.004)
    for step in range(3):
        sheet.stroke([(0.595 + step * 0.024, 0.475), (0.588 + step * 0.032, 0.51)], 0.004, "9c2f22", lift=0.0026)
    # The way over it: up, across, down, and a bag that looks at the view.
    arrowed(sheet, [(0.2, 0.5), (0.34, 0.6), (0.56, 0.645), (0.78, 0.6), (0.9, 0.5)], 0.0075, "9c2f22", 4)
    for u, v in ((0.36, 0.6), (0.76, 0.6)):
        sheet.stroke([(u, v), (u, 0.42)], 0.0036, PENCIL)
    sheet.patch([(0.5, 0.665), (0.6, 0.665), (0.6, 0.725), (0.5, 0.725)], "8f6a44", lift=0.0026)
    sheet.stroke([(0.53, 0.725), (0.53, 0.745), (0.57, 0.745), (0.57, 0.725)], 0.0042, "8f6a44", lift=0.0026)
    # The way across it has been crossed out.
    sheet.stroke([(0.2, 0.4), (0.42, 0.4)], 0.0045, PENCIL)
    for a, b in (((0.27, 0.36), (0.36, 0.44)), ((0.27, 0.44), (0.36, 0.36))):
        sheet.stroke([a, b], 0.006, "9c2f22", lift=0.0026)
    return m


DUNE_FINDS = (sideways_hourglass, camel_pass, small_carpet, wise_tooth, clapper_board, page_six)
