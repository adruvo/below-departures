"""Those who sign at Aurora North. They follow the rules of `signers.py`, which exports them with the others."""

import math

from craft import lathe
from forms import hoop, hose
from kit import DARK, WHITE
from signers import BRASS, BROWN, FAIR, INK, ROSY, TAN, arm, bust, cap_of, collar, face, laugh, moustache, on_face, panel, scarf
from signers_sea import glasses, lapels

FUR = ("efe9dc", "ddd3c0")
ICE = "a9d3dc"


def fur_rim(m, front=52, drop=122, size=0.034):
    """The edge of a hood, seen around a face."""
    for step in range(17):
        yaw = -104 + step * 13
        pitch = front - (abs(yaw) / 104) ** 1.4 * drop
        m.ball(on_face(yaw, pitch, 0.024), (size, size * 1.15, size * 1.1), FUR[step % 2], "cloth", 9)


def head_lamp(m, strap, pitch=36):
    """A lamp on the forehead, and it is on."""
    rim = [on_face(yaw, pitch - abs(yaw) * 0.16, 0.022) for yaw in range(-100, 101, 20)]
    hose(m, rim, [0.008] * len(rim), strap, "cloth", 7)
    at = on_face(0, pitch, 0.03)
    m.at(at.x, at.y, at.z, 0, 0, -22)
    m.tube((-0.012, 0, 0), (0.014, 0, 0), 0.026, DARK, "shell", 18)
    m.tube((0.014, 0, 0), (0.019, 0, 0), 0.021, "ffe6a3", "lamp", 18)
    m.at()


def sunniva_dahl():
    """Polar Post. Neither snow nor dark."""
    red, navy = "b03a30", "24344f"
    m = bust("sunniva_dahl", red, ROSY, None, 1.02)
    face(m, ROSY, "c79a4a", 0.7, -0.2, "open", 3, 0.95)
    cap_of(m, "d9b25f", 30, -40, 0.108)
    # A knitted cap with a band of snow, and a lamp over it.
    cap_of(m, navy, 34, 6, 0.119)
    for step in range(16):
        m.ball(on_face(-150 + step * 20, 40 - 6 * (step % 2), 0.02), (0.012, 0.016, 0.016), WHITE, "cloth", 7)
    m.ball((-0.01, 0, 0.832), (0.056, 0.056, 0.052), WHITE, "cloth", 14)
    head_lamp(m, "3b4148", 30)
    # Two plaits, longer than the way to the letter box.
    for side in (-1, 1):
        for step in range(8):
            z = 0.655 - step * 0.029
            m.ball((0.052 + min(step, 4) * 0.014, side * (0.092 - 0.003 * step), z), (0.033, 0.035, 0.038), ("d9b25f", "c79a4a")[step % 2], "cloth", 10)
        m.ball((0.108, side * 0.071, 0.424), (0.03, 0.03, 0.016), navy, "cloth", 9)
    scarf(m, navy)
    m.box((0.115, 0, 0.49), (0.012, 0.014, 0.16), BRASS, "metal", 0.002)
    # A parcel with ice on its corner.
    m.box((0.16, 0.1, 0.4), (0.1, 0.15, 0.11), "c79a62", "wood", 0.004)
    m.box((0.16, 0.1, 0.4), (0.104, 0.012, 0.114), "f0e6cf", "cloth", 0)
    for y, z, size in ((0.17, 0.452, 0.045), (0.145, 0.458, 0.036), (0.176, 0.42, 0.034)):
        m.ball((0.185, y, z), (size, size, size * 0.6), "e6f2f5", "cloth", 9)
    arm(m, 1, red, ROSY, (0.17, 0.13, 0.342), (0.05, 0.2, 0.37), navy)
    arm(m, -1, red, ROSY)
    return m


def elias_lund():
    """Midnight Sun Air. Sells the dark, and it is very good this year."""
    night, plum = "252a45", "5d3f6d"
    m = bust("elias_lund", night, FAIR, WHITE, 0.96)
    face(m, FAIR, "5b4632", 0.35, 0.0, "narrow", 4, 1.15)
    cap_of(m, "5b4632", 36, -34, 0.11)
    # Combed to one side, in the dark.
    for step in range(5):
        m.ball(on_face(-34 + step * 17, 43 + step * 3, 0.006), (0.06, 0.05, 0.034), "6b533b", "cloth", 11)
    moustache(m, "5b4632", 0.8, 0.2, 0.7, 0.5)
    collar(m, WHITE, 0.02)
    m.box((0.103, 0, 0.525), (0.012, 0.026, 0.1), plum, "cloth", 0.004)
    lapels(m, "343b60", 0.066)
    # A mask for sleeping, pushed up. He may need it at any moment.
    rim = [on_face(yaw, 32 - abs(yaw) * 0.1, 0.018) for yaw in range(-100, 101, 20)]
    hose(m, rim, [0.007] * len(rim), DARK, "cloth", 7)
    for side in (-1, 1):
        m.ball(on_face(side * 17, 32, 0.02), (0.02, 0.054, 0.04), plum, "cloth", 14)
        lash = [on_face(side * 17 + step * 5, 30 - 3 * (1 - abs(step) / 2), 0.031) for step in range(-2, 3)]
        hose(m, lash, [0.0026] * 5, "f0d98a", "cloth", 5)
    # What he sells: a card, quite black, with one star.
    card = panel(m, (0.155, 0.11, 0.46), (0.12, 0.155), -8, -8, 4)
    card.body(WHITE, 1, 1, thick=0.003)
    card.patch([(0.06, 0.18), (0.94, 0.18), (0.94, 0.95), (0.06, 0.95)], "11152a", lift=0.003)
    card.dot((0.68, 0.76), 0.006, "f0d98a", 9, lift=0.005)
    card.stroke([(0.25, 0.09), (0.75, 0.09)], 0.005, INK, lift=0.003)
    arm(m, 1, night, FAIR, (0.155, 0.15, 0.392), (0.05, 0.2, 0.37))
    arm(m, -1, night, FAIR)
    return m


def runa_berg():
    """Icebreaker Air. If it does not open, she pushes."""
    sea, orange = "1f4a5c", "e07a2f"
    m = bust("runa_berg", sea, TAN, None, 1.14)
    face(m, TAN, "9da3a8", 0.15, 0.5, "narrow", 1, 1.2)
    cap_of(m, "b9bfc4", 24, -40, 0.112)
    for side in (-1, 1):
        m.ball((-0.01, side * 0.1, 0.665), (0.06, 0.04, 0.1), "b9bfc4", "cloth", 12)
    # A captain's cap, white as far as the ice let it be.
    m.at(0.004, 0, 0.752, 0, 0, -6)
    lathe(m, [(0.0, 0.0), (0.106, 0.0), (0.108, 0.034), (0.13, 0.058), (0.126, 0.072), (0.06, 0.082), (0.0, 0.083)], "e9ecec", "cloth", 34)
    lathe(m, [(0.106, 0.002), (0.111, 0.004), (0.111, 0.032), (0.106, 0.034)], "1b2636", "cloth", 34)
    m.ball((0.1, 0, 0.004), (0.1, 0.16, 0.014), "1b2636", "shell", 16)
    # On it a small anchor.
    m.box((0.114, 0, 0.036), (0.006, 0.007, 0.036), BRASS, "metal", 0.001)
    hoop(m, (0.114, 0, 0.034), 0.016, 0.0032, BRASS, "metal", "x", 14, 6, 180, 360)
    m.at()
    # The collar stands up. So does everything else.
    for side in (-1, 1):
        hose(m, [(-0.05, side * 0.07, 0.63), (0.02, side * 0.098, 0.64), (0.082, side * 0.052, 0.6)], [0.018, 0.022, 0.016], orange, "cloth", 10)
        for row in range(3):
            m.ball((0.121 - row * 0.002, side * 0.05, 0.52 - row * 0.06), (0.01, 0.022, 0.022), BRASS, "metal", 10)
        for stripe in range(3):
            m.box((0.0, side * 0.158, 0.565 - stripe * 0.004), (0.022, 0.05 - stripe * 0.008, 0.008), BRASS, "metal", 0.002)
    # An ice pick, for the last metre.
    m.tube((0.15, 0.15, 0.31), (0.15, 0.13, 0.6), 0.0125, "b98550", "wood", 12)
    hose(m, [(0.15, 0.03, 0.572), (0.15, 0.09, 0.606), (0.15, 0.13, 0.612), (0.15, 0.185, 0.6)], [0.003, 0.012, 0.016, 0.013], "9aa5ad", "metal", 9)
    arm(m, 1, sea, TAN, (0.15, 0.142, 0.42), (0.05, 0.21, 0.38), DARK)
    arm(m, -1, sea, TAN, None, None, DARK)
    return m


def cruise_guests():
    """The Aurora Cruise. Two guests, one blanket, one camera."""
    coral, mint = "d9705a", "5f9f8f"
    m = bust("cruise_guests", coral, ROSY, None, 0.86)
    face(m, ROSY, "b9b2a6", 0.8, -0.3, "wide", 5, 0.9)
    laugh(m, ROSY)
    cap_of(m, "ece7dc", 32, -36, 0.112)
    for step in range(9):
        m.ball(on_face(-80 + step * 20, 44, 0.008), (0.056, 0.056, 0.05), ("ece7dc", "dcd5c6")[step % 2], "cloth", 10)
    glasses(m, "e8b33a", None, 0.03)
    # Everything against the cold that the ship's shop had.
    scarf(m, mint)
    for side in (-1, 1):
        m.tube((0.0, side * 0.104, 0.7), (0.0, side * 0.128, 0.7), 0.036, mint, "cloth", 18)
    hoop(m, (0.0, 0, 0.7), 0.118, 0.0065, DARK, "shell", "x", 26, 7, 0, 180)
    # The blanket of the ship, with its stripes, over both shoulders.
    for index, color in enumerate(("e9e2d0", "2f5f6b", "e9e2d0", "2f5f6b")):
        z = 0.52 - index * 0.036
        hose(m, [(-0.02, -0.17 - index * 0.004, z + 0.012), (0.08, -0.13, z), (0.122, -0.06, z - 0.012)], [0.024, 0.026, 0.02], color, "cloth", 9)
    # The camera. The lens is longer than the holiday.
    x, y, z = 0.17, 0.045, 0.465
    m.box((x - 0.012, y, z), (0.045, 0.11, 0.075), "30343a", "shell", 0.006)
    m.box((x - 0.012, y, z + 0.044), (0.036, 0.04, 0.02), "30343a", "shell", 0.004)
    lathe_at = [(x + step * 0.028, 0.033 - step * 0.002) for step in range(3)]
    for depth, radius in lathe_at:
        m.tube((depth, y, z), (depth + 0.03, y, z), radius, "3d434b", "shell", 22)
    m.tube((x + 0.086, y, z), (x + 0.089, y, z), 0.024, ICE, "glass", 20)
    m.ball((x + 0.012, y + 0.04, z + 0.028), (0.006, 0.01, 0.01), "e2483c", "lamp", 8)
    for side in (-1, 1):
        hose(m, [(x - 0.01, y + side * 0.052, z + 0.03), (0.115, side * 0.07, 0.55), (0.04, side * 0.075, 0.606)], [0.004] * 3, "8a2b3a", "cloth", 6)
    arm(m, 1, coral, ROSY, (x - 0.004, y + 0.066, z - 0.02), (0.05, 0.195, 0.38), mint)
    arm(m, -1, coral, ROSY, (x - 0.004, y - 0.066, z - 0.02), (0.05, -0.19, 0.37), mint)
    return m


def friends_of_the_dark():
    """The Friends of the Dark. Red light only, please."""
    parka, moss = "3a4256", "59663f"
    m = bust("friends_of_the_dark", parka, BROWN, None, 1.0)
    face(m, BROWN, INK, 0.4, -0.2, "open", 4, 1.0)
    cap_of(m, "211c1a", 30, -40, 0.107)
    cap_of(m, moss, 46, -76, 0.125, low=0.8)
    fur_rim(m)
    # The rim of the eyepiece stays on a face for a night.
    at = on_face(23, 3, 0.004)
    m.at(at.x, at.y, at.z, 18)
    hoop(m, (0, 0, 0), 0.03, 0.0026, "5f3a28", "cloth", "x", 20, 6)
    m.at()
    scarf(m, "8a3b35")
    # A telescope in the arm, like a child.
    m.tube((0.12, -0.16, 0.33), (0.165, 0.1, 0.52), 0.036, "e6e3da", "shell", 22)
    m.tube((0.165, 0.1, 0.52), (0.172, 0.142, 0.551), 0.042, "3b4148", "shell", 22)
    m.tube((0.172, 0.142, 0.551), (0.173, 0.147, 0.555), 0.034, "7fb0c4", "glass", 20)
    m.tube((0.12, -0.16, 0.33), (0.115, -0.19, 0.308), 0.018, "3b4148", "shell", 16)
    m.tube((0.14, -0.05, 0.445), (0.156, 0.04, 0.51), 0.011, "3b4148", "shell", 12)
    # A torch with red light: white light costs an hour of waiting.
    m.tube((0.12, 0.02, 0.36), (0.16, 0.02, 0.36), 0.014, DARK, "shell", 12)
    m.tube((0.16, 0.02, 0.36), (0.166, 0.02, 0.36), 0.017, "e2483c", "lamp", 14)
    arm(m, 1, parka, BROWN, (0.165, 0.075, 0.462), (0.05, 0.2, 0.38), moss)
    arm(m, -1, parka, BROWN, (0.135, -0.09, 0.35), (0.05, -0.2, 0.37), moss)
    return m


def sigrid_aas():
    """The electrician. She turned off the sauna."""
    overall, wool = "e0a52e", "4a5a6b"
    m = bust("sigrid_aas", wool, FAIR, None, 1.0)
    face(m, FAIR, "8c4a20", 0.45, 0.25, "narrow", 3, 1.0)
    cap_of(m, "a3541f", 30, -36, 0.11)
    # A knot of hair, and the pencil she is looking for.
    m.ball((-0.055, 0, 0.8), (0.09, 0.09, 0.08), "a3541f", "cloth", 14)
    m.tube((-0.07, -0.085, 0.79), (-0.045, 0.09, 0.82), 0.0055, "e8b33a", "wood", 7)
    head_lamp(m, "b03a30", 34)
    # The bib and its straps.
    bib = panel(m, (0.118, 0.0, 0.425), (0.16, 0.17), 0, -4)
    bib.body(overall, 4, 2, thick=0.006)
    bib.patch([(0.24, 0.3), (0.76, 0.3), (0.76, 0.72), (0.24, 0.72)], "c98f22", lift=0.006)
    bib.stroke([(0.24, 0.72), (0.76, 0.72)], 0.004, "8f6415", lift=0.008)
    for side in (-1, 1):
        hose(m, [(0.112, side * 0.062, 0.5), (0.09, side * 0.075, 0.55), (0.02, side * 0.085, 0.592)], [0.013] * 3, overall, "cloth", 8, 0.5)
        m.ball((0.124, side * 0.062, 0.495), (0.008, 0.02, 0.02), BRASS, "metal", 10)
    # In the pocket: a tester and a fuse she does not trust.
    m.tube((0.13, 0.025, 0.42), (0.13, 0.025, 0.49), 0.007, "b03a30", "shell", 9)
    m.tube((0.13, -0.02, 0.42), (0.13, -0.02, 0.475), 0.011, WHITE, "shell", 12)
    m.tube((0.13, -0.02, 0.475), (0.13, -0.02, 0.487), 0.0115, BRASS, "metal", 12)
    # A coil of cable on the shoulder.
    for turn in range(3):
        hoop(m, (0.01 + turn * 0.018, -0.155, 0.5), 0.072 - turn * 0.004, 0.0085, ("2b2f35", "30353c", "2b2f35")[turn], "shell", "y", 26, 7)
    # The plug of the sauna. Tell nobody.
    x, y, z = 0.165, 0.14, 0.47
    m.box((x, y, z), (0.045, 0.045, 0.055), "efeadd", "shell", 0.008)
    for side in (-1, 1):
        m.tube((x, y + side * 0.011, z + 0.027), (x, y + side * 0.011, z + 0.062), 0.0045, BRASS, "metal", 9)
    hose(m, [(x, y, z - 0.027), (x + 0.012, y + 0.01, z - 0.08), (x - 0.02, y + 0.03, z - 0.14)], [0.0075] * 3, "efeadd", "shell", 8)
    arm(m, 1, wool, FAIR, (x - 0.012, y + 0.012, z - 0.03), (0.05, 0.2, 0.38))
    arm(m, -1, wool, FAIR)
    return m


NORTH_PEOPLE = (sunniva_dahl, elias_lund, runa_berg, cruise_guests, friends_of_the_dark, sigrid_aas)
