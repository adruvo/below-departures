"""Those who sign in the middle of the world. They follow the rules of `signers.py`, which exports them with the others."""

import math

from craft import lathe
from forms import hoop, hose
from kit import DARK, WHITE
from signers import BRASS, DEEP, FAIR, INK, ROSY, TAN, arm, beard, bow_tie, bust, cap_of, collar, face, glasses, moustache, on_face, panel, scarf
from signers_sea import lapels

NAVY = "223887"


def vivienne_achterberg():
    """Meridian Air. She does not wait. She is waited for."""
    m = bust("vivienne_achterberg", NAVY, FAIR, WHITE, 0.98)
    face(m, FAIR, "8f8a85", 0.1, 0.15, "narrow", 6, 0.95)
    # Hair like a runway: silver, combed back, not one out of place.
    cap_of(m, "d5d6d8", 40, -44, 0.113)
    for step in range(7):
        m.ball(on_face(-60 + step * 20, 52, 0.01), (0.06, 0.05, 0.05), ("e2e3e5", "cfd1d4")[step % 2], "cloth", 12)
    m.ball((-0.085, 0, 0.72), (0.1, 0.12, 0.13), "d5d6d8", "cloth", 16)
    collar(m, WHITE, 0.03)
    lapels(m, "1a2b6b", 0.07)
    for side in (-1, 1):
        m.ball((0.012, side * 0.108, 0.665), (0.012, 0.012, 0.018), BRASS, "metal", 10)
    # Four rings of gold on each shoulder. The pilots have three.
    for side in (-1, 1):
        for ring in range(4):
            m.box((0.0, side * (0.135 + ring * 0.012), 0.572 - ring * 0.006), (0.06, 0.006, 0.012), BRASS, "metal", 0.001)
    # The world on a pin, with a line through its middle.
    m.ball((0.118, 0.07, 0.52), (0.012, 0.036, 0.036), "3f86e0", "shell", 14)
    hoop(m, (0.124, 0.07, 0.52), 0.018, 0.002, BRASS, "metal", "x", 18, 5)
    m.box((0.126, 0.07, 0.52), (0.003, 0.003, 0.042), BRASS, "metal", 0)
    # A watch on a chain. She has never looked at it.
    lathe(m, [(0.0, 0.0), (0.032, 0.0), (0.034, 0.006), (0.032, 0.012), (0.0, 0.013)], BRASS, "metal", 26, at=(0.16, -0.1, 0.4))
    hose(m, [(0.16, -0.1, 0.412), (0.14, -0.08, 0.46), (0.118, -0.05, 0.5)], [0.0026] * 3, BRASS, "metal", 6)
    arm(m, 1, NAVY, FAIR)
    arm(m, -1, NAVY, FAIR, (0.155, -0.1, 0.385), (0.05, -0.2, 0.37), WHITE)
    return m


def kit_okonkwo():
    """Orbit Line. Six planes, no office, and an idea on the way down."""
    orange, sky = "e8743a", "3fa7b8"
    m = bust("kit_okonkwo", orange, DEEP, sky, 0.95)
    face(m, DEEP, INK, 0.9, -0.3, "wide", 7, 1.0)
    cap_of(m, "1c1716", 34, -40, 0.108)
    # Short twists that point where the ideas come from.
    for ring, (pitch, count) in enumerate(((46, 11), (64, 8), (82, 4))):
        for step in range(count):
            at = on_face(-160 + step * 320 / count + ring * 14, pitch, 0.012)
            tip = on_face(-160 + step * 320 / count + ring * 14, pitch, 0.05)
            m.tube(at, tip, 0.013, "1c1716", "cloth", 8)
            m.ball(tip, (0.022, 0.022, 0.022), (sky if (step + ring) % 5 == 0 else "2a2220"), "cloth", 8)
    # Headphones around the neck, one ear on the tower.
    hoop(m, (-0.01, 0, 0.61), 0.09, 0.011, WHITE, "shell", "z", 26, 8, 90, 270)
    for side in (-1, 1):
        m.tube((0.03, side * 0.083, 0.6), (0.05, side * 0.105, 0.6), 0.032, WHITE, "shell", 20)
        m.tube((0.05, side * 0.105, 0.6), (0.053, side * 0.109, 0.6), 0.021, sky, "lamp", 16)
    # An open jacket with more pockets than planes.
    for side in (-1, 1):
        hose(m, [(0.095, side * 0.05, 0.57), (0.12, side * 0.045, 0.46), (0.115, side * 0.05, 0.36)], [0.008] * 3, "b4552a", "cloth", 7)
        pocket = panel(m, (0.118, side * 0.095, 0.47), (0.055, 0.06), side * 22, -4)
        pocket.body("d2652f", 2, 1, thick=0.005)
        m.tube((0.122, side * 0.09, 0.485), (0.122, side * 0.086, 0.53), 0.005, (NAVY, "f0c23a")[side > 0], "shell", 8)
    # A paper plane. It is the seventh.
    m.at(0.17, 0.09, 0.5, 68, -16, 10)
    for side in (-1, 1):
        for row in range(30):
            wide = 0.075 * (1 - row / 30)
            m.box((-0.075 + row * 0.006, side * wide / 2, 0.012 + wide * 0.14), (0.0064, wide, 0.003), WHITE, "cloth", 0)
    m.box((-0.01, 0, -0.008), (0.16, 0.003, 0.034), "dfe6ea", "cloth", 0)
    m.at()
    arm(m, 1, orange, DEEP, (0.16, 0.115, 0.455), (0.05, 0.2, 0.37))
    arm(m, -1, orange, DEEP)
    return m


def auric_bell():
    """Golden Mean. Measures things that are fine."""
    tweed, gold = "7a6a45", "e0b23a"
    m = bust("auric_bell", tweed, ROSY, WHITE, 1.05)
    face(m, ROSY, "e6e0d4", 0.55, -0.1, "open", 5, 1.2)
    # A crown of white hair, and above it nothing: he has divided it evenly.
    for step in range(12):
        yaw = 70 + step * 20
        m.ball(on_face(yaw, 16 + 6 * (step % 2), 0.01), (0.06, 0.056, 0.066), ("f0ece2", "e2dccd")[step % 2], "cloth", 10)
    moustache(m, "f0ece2", 1.1, -0.2, 1.1, 0.9)
    beard(m, "f0ece2", 0.018, 0.02)
    glasses(m, gold, 0.031)
    collar(m, WHITE, 0.02)
    bow_tie(m, gold, 1.1)
    lapels(m, "675a3a", 0.072)
    # Callipers around an egg. Beautiful. By four per cent.
    x, y, z = 0.172, 0.06, 0.47
    m.ball((x, y, z), (0.062, 0.062, 0.082), "f3e6cf", "shell", 20)
    for side in (-1, 1):
        curve = [(x, y, z + 0.115), (x, y + side * 0.052, z + 0.085), (x, y + side * 0.06, z + 0.02), (x, y + side * 0.034, z - 0.004)]
        hose(m, curve, [0.0065, 0.006, 0.0055, 0.003], BRASS, "metal", 8)
    m.tube((x - 0.012, y, z + 0.115), (x + 0.012, y, z + 0.115), 0.012, BRASS, "metal", 16)
    # Two pencils, exactly as long as each other.
    for step in range(2):
        m.tube((0.122, -0.07 - step * 0.014, 0.47), (0.122, -0.07 - step * 0.014, 0.545), 0.0052, (gold, "b8392f")[step], "wood", 7)
    arm(m, 1, tweed, ROSY, (x - 0.006, y + 0.055, z + 0.075), (0.05, 0.2, 0.38))
    arm(m, -1, tweed, ROSY, (x - 0.004, y - 0.01, z - 0.052), (0.05, -0.19, 0.36))
    return m


def the_harpist():
    """She plays the harp and shares nothing: not a bench, not a box."""
    wine, hair = "7c2742", "2c211d"
    m = bust("the_harpist", wine, TAN, TAN, 0.9)
    face(m, TAN, hair, 0.2, 0.2, "narrow", 6, 0.9)
    cap_of(m, hair, 36, -44, 0.111)
    m.ball((-0.05, 0, 0.81), (0.12, 0.12, 0.09), hair, "cloth", 16)
    m.tube((-0.05, -0.08, 0.82), (-0.05, 0.08, 0.84), 0.005, BRASS, "metal", 8)
    for side in (-1, 1):
        hose(m, [(0.0, side * 0.104, 0.675), (0.002, side * 0.107, 0.64), (0.004, side * 0.106, 0.61)], [0.003, 0.004, 0.007], BRASS, "metal", 8)
    # The harp leans on her shoulder and leaves her face alone. It has a seat of its own as well.
    hose(m, [(0.17, 0.235, 0.3), (0.17, 0.24, 0.6), (0.17, 0.235, 0.79)], [0.016, 0.014, 0.018], BRASS, "metal", 12)
    m.ball((0.17, 0.235, 0.81), (0.05, 0.05, 0.044), BRASS, "metal", 14)
    hose(m, [(0.17, 0.23, 0.78), (0.165, 0.185, 0.72), (0.155, 0.12, 0.665), (0.14, 0.02, 0.585)], [0.016, 0.018, 0.016, 0.012], BRASS, "metal", 10)
    hose(m, [(0.14, 0.02, 0.585), (0.155, 0.12, 0.44), (0.17, 0.225, 0.3)], [0.012, 0.02, 0.026], "9a5b33", "wood", 10)
    for string in range(7):
        share = (string + 0.7) / 7.5
        high = (0.168 - 0.026 * share, 0.225 - 0.19 * share, 0.755 - 0.165 * share)
        low = (0.168 - 0.026 * share, 0.215 - 0.18 * share, 0.32 + 0.255 * share)
        m.tube(low, high, 0.0016, ("f3ecd8", "b8392f", "f3ecd8")[string % 3], "cloth", 5)
    arm(m, 1, wine, TAN, (0.19, 0.16, 0.55), (0.06, 0.225, 0.39))
    arm(m, -1, wine, TAN, (0.165, 0.06, 0.5), (0.05, -0.17, 0.38))
    return m


def the_shy_tenor():
    """He sings for thousands. He does not like to be looked at."""
    coat, silk = "2a2a30", "8d2f3a"
    m = bust("the_shy_tenor", coat, ROSY, WHITE, 1.22)
    face(m, ROSY, "3a2a20", 0.3, -0.5, "wide", 8, 1.15)
    beard(m, "3a2a20", 0.02, 0.0)
    cap_of(m, "3a2a20", 32, -40, 0.11)
    # A hat, low, and a collar, high. What is left of him is the voice.
    m.at(0.006, 0, 0.752, 0, 0, 9)
    lathe(m, [(0.0, 0.0), (0.2, -0.012), (0.204, -0.004), (0.12, 0.012), (0.116, 0.05), (0.1, 0.098), (0.06, 0.108), (0.0, 0.1)], "33333a", "cloth", 38)
    lathe(m, [(0.118, 0.012), (0.123, 0.014), (0.12, 0.04), (0.115, 0.042)], silk, "cloth", 38)
    m.at()
    for side in (-1, 1):
        hose(m, [(-0.07, side * 0.09, 0.62), (0.0, side * 0.128, 0.655), (0.085, side * 0.088, 0.62), (0.13, side * 0.035, 0.54)], [0.026, 0.034, 0.03, 0.016], coat, "cloth", 11)
    scarf(m, silk)
    # The notes, held up. He looks over them.
    sheet = panel(m, (0.185, 0.0, 0.475), (0.24, 0.15), 0, -12)
    sheet.body(WHITE, 2, 1, thick=0.003)
    for row in range(3):
        for line in range(4):
            v = 0.85 - row * 0.28 - line * 0.035
            sheet.stroke([(0.06, v), (0.94, v)], 0.0012, INK, lift=0.002)
        for note in range(7):
            u = 0.12 + note * 0.12
            v = 0.79 - row * 0.28 + 0.045 * math.sin(note * 1.7 + row)
            sheet.dot((u, v), 0.0052, INK, 10, lift=0.003)
            sheet.stroke([(u + 0.018, v), (u + 0.018, v + 0.1)], 0.0016, INK, lift=0.003)
    arm(m, 1, coat, ROSY, (0.178, 0.118, 0.45), (0.05, 0.23, 0.37), DARK)
    arm(m, -1, coat, ROSY, (0.178, -0.118, 0.45), (0.05, -0.23, 0.37), DARK)
    return m


MIDDLE_PEOPLE = (vivienne_achterberg, kit_okonkwo, auric_bell, the_harpist, the_shy_tenor)
