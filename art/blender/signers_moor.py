"""Those who sign at Fogmoor. They follow the rules of `signers.py`, which exports them with the others."""

import math

from craft import lathe
from forms import hoop, hose
from kit import DARK, WHITE
from mathutils import Vector
from shapes import loft
from signers import BRASS, DEEP, FAIR, INK, ROSY, TAN, arm, bow_tie, bust, cap_of, collar, face, moustache, on_face, panel, scarf
from signers_sea import glasses, lapels

WOOL = "ece5d6"


def fergus_fen():
    """Moor Air. Farmer, landlord and runway. The sheep has the window seat."""
    tweed, heather = "6d6040", "6b4a7a"
    m = bust("fergus_fen", tweed, ROSY, "d9d2b8", 1.1)
    face(m, ROSY, "c9c2b2", 0.5, 0.2, "narrow", 2, 1.25)
    cap_of(m, "d6d0c2", 12, -36, 0.106)
    moustache(m, "e2dccf", 1.05, 0.8, 1.15)
    # A flat cap that has seen weather.
    m.at(0.012, 0, 0.752, 0, 8)
    lathe(m, [(0.0, -0.002), (0.112, 0.0), (0.124, 0.012), (0.122, 0.03), (0.098, 0.05), (0.05, 0.06), (0.0, 0.062)], "57604a", "cloth", 34)
    m.ball((0.098, 0, 0.004), (0.085, 0.15, 0.014), "49513e", "cloth", 14)
    m.ball((0, 0, 0.062), (0.018, 0.018, 0.01), "49513e", "cloth", 9)
    m.at()
    lapels(m, "5b5034", 0.07)
    scarf(m, heather)
    # A lamb under the arm.
    for x, y, z, size in ((0.115, 0.1, 0.43, 0.12), (0.12, 0.16, 0.42, 0.115), (0.1, 0.04, 0.42, 0.1), (0.125, 0.12, 0.47, 0.09), (0.12, 0.17, 0.465, 0.085)):
        m.ball((x, y, z), (size, size, size * 0.9), WOOL, "cloth", 12)
    m.ball((0.165, 0.14, 0.505), (0.062, 0.052, 0.075), "3b3532", "cloth", 14)
    m.ball((0.15, 0.14, 0.54), (0.05, 0.05, 0.034), WOOL, "cloth", 10)
    for side in (-1, 1):
        m.ball((0.155, 0.14 + side * 0.04, 0.517), (0.016, 0.044, 0.02), "3b3532", "cloth", 9)
        m.ball((0.191, 0.14 + side * 0.014, 0.515), (0.008, 0.011, 0.011), WHITE, "shell", 9)
        m.ball((0.195, 0.14 + side * 0.014, 0.515), (0.004, 0.006, 0.007), INK, "shell", 8)
    arm(m, 1, tweed, ROSY, (0.16, 0.09, 0.385), (0.05, 0.2, 0.38))
    arm(m, -1, tweed, ROSY)
    return m


def joan_hardcastle():
    """Capital Union. Under-secretary for everything left over."""
    navy, silver = "2c3a57", "b9bcc2"
    m = bust("joan_hardcastle", navy, FAIR, WHITE, 0.94)
    face(m, FAIR, "8d9098", -0.25, 0.6, "open", 3, 0.9)
    glasses(m, "8a2b3a", None, 0.027)
    # Not one hair is out of place.
    cap_of(m, silver, 34, -34, 0.114)
    for side in (-1, 1):
        m.ball((0.02, side * 0.1, 0.69), (0.07, 0.045, 0.105), silver, "cloth", 14)
        m.ball((0.03, side * 0.104, 0.652), (0.012, 0.012, 0.012), WHITE, "shell", 9)
    m.ball((-0.05, 0, 0.79), (0.1, 0.12, 0.075), silver, "cloth", 14)
    collar(m, WHITE, 0.02)
    lapels(m, "223049", 0.062)
    for step in range(9):
        a = math.radians(-64 + step * 16)
        m.ball((0.072 + math.cos(a) * 0.012, math.sin(a) * 0.056, 0.571 - math.cos(a) * 0.022), (0.014, 0.014, 0.014), WHITE, "shell", 9)
    # The same form three times: white, yellow, pink.
    for index, color in enumerate(("e9a9ae", "f0d98a", "f4f1e6")):
        sheet = panel(m, (0.14 + index * 0.008, 0.085 + index * 0.012, 0.44 - index * 0.013), (0.115, 0.155), -6, -10, -5 + index * 4)
        sheet.body(color, 1, 1, thick=0.003)
    sheet.stroke([(0.14, 0.88), (0.62, 0.88)], 0.008, navy, lift=0.003)
    for row in range(5):
        sheet.stroke([(0.14, 0.74 - row * 0.1), (0.86 - 0.12 * (row % 2), 0.74 - row * 0.1)], 0.0036, "7b7f88", lift=0.003)
    sheet.ring((0.74, 0.2), 0.013, 0.0035, "9c2f22", 18, lift=0.003)
    arm(m, 1, navy, FAIR, (0.165, 0.13, 0.37), (0.05, 0.2, 0.37))
    # And the stamp.
    m.tube((0.13, -0.135, 0.5), (0.13, -0.135, 0.44), 0.012, "7a4a2a", "wood", 12)
    m.ball((0.13, -0.135, 0.51), (0.034, 0.034, 0.034), "7a4a2a", "wood", 12)
    m.box((0.13, -0.135, 0.43), (0.034, 0.06, 0.02), "4a2f1e", "wood", 0.003)
    arm(m, -1, navy, FAIR, (0.115, -0.14, 0.475), (0.04, -0.195, 0.37))
    return m


def ewan_reed():
    """Bracken Mail. Delivers in weather."""
    coat, fern = "8a5a2c", "49643a"
    m = bust("ewan_reed", coat, TAN, "c9d2b0", 0.98)
    face(m, TAN, "7a3f1c", 0.6, -0.1, "open", 2, 1.0)
    cap_of(m, "8c4a20", 26, -36, 0.109)
    # A short beard, red like bracken in October.
    for step in range(9):
        yaw = -64 + step * 16
        m.ball(on_face(yaw, -38 + 14 * (abs(yaw) / 64) ** 1.6, -0.002), (0.045, 0.05, 0.05), ("8c4a20", "7d411b")[step % 2], "cloth", 10)
    # The hood is up. It has not been down since spring.
    cap_of(m, fern, 50, -78, 0.126, low=0.75)
    rim = [on_face(a, 51 - (abs(a) / 100) ** 1.4 * 120, 0.024) for a in range(-100, 101, 20)]
    hose(m, rim, [0.012] * len(rim), "3a5230", "cloth", 9)
    for side in (-1, 1):
        hose(m, [(0.0, side * 0.116, 0.66), (0.02, side * 0.108, 0.6), (0.05, side * 0.078, 0.565)], [0.028, 0.034, 0.03], fern, "cloth", 10)
        hose(m, [(0.082, side * 0.034, 0.575), (0.1, side * 0.032, 0.54), (0.104, side * 0.034, 0.5)], [0.0035] * 3, WHITE, "cloth", 6)
    # The strap of the bag, and one box with string.
    hose(m, [(0.0, -0.09, 0.592), (0.075, -0.05, 0.54), (0.106, 0.02, 0.46), (0.106, 0.08, 0.38)], [0.012] * 4, "4b3020", "cloth", 8, 0.6)
    m.box((0.15, 0.09, 0.43), (0.09, 0.13, 0.1), "c79a62", "wood", 0.004)
    m.box((0.15, 0.09, 0.43), (0.094, 0.01, 0.104), "f0e6cf", "cloth", 0)
    m.box((0.15, 0.09, 0.43), (0.094, 0.134, 0.01), "f0e6cf", "cloth", 0)
    label = panel(m, (0.198, 0.118, 0.455), (0.045, 0.032))
    label.body(WHITE, 1, 1, thick=0.001)
    label.stroke([(0.15, 0.62), (0.85, 0.62)], 0.0032, INK, lift=0.002)
    label.stroke([(0.15, 0.35), (0.6, 0.35)], 0.0032, INK, lift=0.002)
    arm(m, 1, coat, TAN, (0.16, 0.12, 0.372), (0.05, 0.2, 0.37))
    arm(m, -1, coat, TAN)
    return m


def ghost_walk():
    """The Ghost Walk. A sheet, two holes and a guide's lantern."""
    linen, shade = "e8e9ec", "c3c7d1"
    m = bust("ghost_walk", linen, linen, None, 0.98)
    # One cloth from the crown to the shoulders, with folds.
    rows = []
    for z, deep, half, fold in ((0.8, 0.02, 0.02, 0.0), (0.792, 0.07, 0.07, 0.0), (0.765, 0.1, 0.1, 0.0), (0.71, 0.116, 0.116, 0.0), (0.65, 0.114, 0.118, 0.02), (0.59, 0.112, 0.128, 0.05), (0.52, 0.12, 0.16, 0.07), (0.44, 0.128, 0.178, 0.08), (0.34, 0.134, 0.186, 0.09)):
        rows.append([(math.cos(a) * deep * (1 + fold * math.sin(a * 7)), math.sin(a) * half * (1 + fold * math.sin(a * 7)), z) for a in (math.tau * s / 56 for s in range(56))])
    loft(m, rows[::-1], linen, "cloth")
    for side in (-1, 1):
        at = on_face(side * 19, 4, 0.012)
        m.ball(at, (0.018, 0.034, 0.05), INK, "cloth", 14)
        # Somebody looks out.
        m.ball(at + Vector((0.008, -side * 0.003, 0.002)), (0.008, 0.013, 0.014), WHITE, "shell", 9)
    m.ball(on_face(0, -26, 0.012), (0.012, 0.026, 0.03), INK, "cloth", 12)
    # A map around the neck: every place where nobody was seen.
    hose(m, [(0.09, 0.06, 0.6), (0.128, 0.035, 0.53), (0.142, 0.0, 0.48)], [0.004] * 3, "9b2c3f", "cloth", 6)
    hose(m, [(0.09, -0.06, 0.6), (0.128, -0.035, 0.53), (0.142, 0.0, 0.48)], [0.004] * 3, "9b2c3f", "cloth", 6)
    card = panel(m, (0.15, 0.0, 0.44), (0.09, 0.075), 0, -8)
    card.body("f0e0b4", 1, 1, thick=0.003)
    card.stroke([(0.15, 0.25), (0.35, 0.6), (0.6, 0.4), (0.85, 0.75)], 0.004, "9c2f22", soft=3, lift=0.003)
    card.dot((0.85, 0.75), 0.006, "9c2f22", 10, lift=0.003)
    # The lantern.
    x, y = 0.15, 0.165
    m.tube((x, y, 0.455), (x, y, 0.47), 0.034, DARK, "shell", 16)
    m.tube((x, y, 0.47), (x, y, 0.53), 0.027, "ffcf6a", "lamp", 14)
    for step in range(4):
        a = math.tau * step / 4 + 0.78
        m.tube((x + math.cos(a) * 0.03, y + math.sin(a) * 0.03, 0.47), (x + math.cos(a) * 0.03, y + math.sin(a) * 0.03, 0.532), 0.0036, DARK, "shell", 6)
    lathe(m, [(0.0, 0.0), (0.037, 0.0), (0.03, 0.012), (0.012, 0.026), (0.0, 0.028)], DARK, "shell", 18, at=(x, y, 0.53))
    hoop(m, (x, y, 0.572), 0.017, 0.0036, DARK, "shell", "x", 18, 6)
    arm(m, 1, shade, linen, (0.14, 0.166, 0.6), (0.05, 0.205, 0.44))
    return m


def moor_mutual():
    """Moor Mutual. Two of a kind would be a risk, so there is one, with two umbrellas."""
    grey, wine = "50555c", "7b2f45"
    m = bust("moor_mutual", grey, DEEP, WHITE, 1.02)
    face(m, DEEP, INK, 0.1, -0.1, "wide", 6, 1.0)
    cap_of(m, "26211f", 30, -34, 0.108)
    glasses(m, BRASS, None, 0.031)
    # A hard hat over it, to be safe.
    m.at(-0.002, 0, 0.752, 0, -3)
    lathe(m, [(0.0, 0.0), (0.142, 0.002), (0.143, 0.009), (0.117, 0.015), (0.112, 0.05), (0.092, 0.085), (0.05, 0.106), (0.0, 0.11)], "f0ede2", "shell", 36)
    m.box((0.0, 0, 0.1), (0.13, 0.022, 0.022), "ded9c8", "shell", 0.006)
    m.at()
    collar(m, WHITE, 0.018)
    bow_tie(m, wine, 0.95)
    lapels(m, "42474d", 0.066)
    # The form, and what fits on it.
    board = panel(m, (0.145, 0.06, 0.43), (0.13, 0.165), -4, -10, 3)
    board.body("7a5030", 1, 1, thick=0.006)
    board.patch([(0.07, 0.05), (0.93, 0.05), (0.93, 0.88), (0.07, 0.88)], "f4f1e6", lift=0.004)
    board.patch([(0.36, 0.86), (0.64, 0.86), (0.64, 0.97), (0.36, 0.97)], BRASS, lift=0.006)
    for row in range(4):
        v = 0.72 - row * 0.15
        board.stroke([(0.34, v), (0.84, v)], 0.004, "7b7f88", lift=0.006)
        board.stroke([(0.15, v), (0.2, v - 0.04), (0.27, v + 0.05)] if row < 3 else [(0.15, v + 0.04), (0.26, v - 0.05)], 0.0045, "3f7a4a" if row < 3 else "9c2f22", lift=0.006)
    arm(m, 1, grey, DEEP, (0.15, 0.135, 0.4), (0.05, 0.2, 0.38))
    # One umbrella, and one for it.
    for y, color in ((-0.15, wine), (-0.185, "2f5f6b")):
        m.tube((0.1, y, 0.33), (0.1, y, 0.56), 0.017, color, "cloth", 12, 0.022)
        m.tube((0.1, y, 0.56), (0.1, y, 0.6), 0.005, DARK, "shell", 8)
        hose(m, [(0.1, y, 0.595), (0.1, y, 0.625), (0.115, y, 0.637), (0.13, y, 0.625)], [0.0068] * 4, "7a4a2a", "wood", 8)
    arm(m, -1, grey, DEEP, (0.12, -0.16, 0.5), (0.04, -0.2, 0.38))
    return m


MOOR_PEOPLE = (fergus_fen, joan_hardcastle, ewan_reed, ghost_walk, moor_mutual)
