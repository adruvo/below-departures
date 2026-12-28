"""Those who sign at Dune Gate. They follow the rules of `signers.py`, which exports them with the others."""

import math

from craft import lathe
from forms import hoop, hose
from kit import DARK, WHITE
from shapes import loft
from signers import BRASS, BROWN, DEEP, GOLD, INK, TAN, arm, bust, cap_of, collar, face, laugh, moustache, on_face, panel
from signers_sea import flower, glasses, lapels


def shawl(m, color, edge, reach=0.119, low=0.62):
    """A cloth over the head that falls on both shoulders; the hair shows at the brow."""
    cap_of(m, color, 38, -62, reach, low=low)
    # The hem follows the rim of the cloth.
    rim = [on_face(a, -62 + 100 * (0.5 + 0.5 * math.cos(math.radians(a))) ** low, reach - 0.1) for a in range(-80, 81, 10)]
    hose(m, rim, [0.0065] * len(rim), edge, "cloth", 8)
    rows = []
    for z, deep, half, fold in ((0.655, 0.09, 0.114, 0.0), (0.61, 0.096, 0.122, 0.03), (0.565, 0.108, 0.15, 0.04), (0.515, 0.112, 0.168, 0.05)):
        ring = []
        for step in range(41):
            a = math.radians(42 + step * 276 / 40)
            grow = 1 + fold * math.sin(a * 9)
            ring.append((math.cos(a) * deep * grow, math.sin(a) * half * grow, z))
        rows.append(ring + [(x * 0.97, y * 0.97, z) for x, y, z in ring[::-1]])
    loft(m, rows[::-1], color, "cloth")


def salma_idris():
    """Caravan Air. Grandmother of nine, and of the airline. First there is tea."""
    robe, cloth = "8f4a2c", "c9822b"
    m = bust("salma_idris", robe, BROWN, None, 1.04)
    face(m, BROWN, "b9b2a8", 0.85, -0.5, "narrow", 1, 1.05)
    cap_of(m, "cfcac0", 33, -30, 0.107)
    shawl(m, cloth, GOLD)
    for side in (-1, 1):
        m.ball((0.03, side * 0.103, 0.642), (0.012, 0.016, 0.026), GOLD, "metal", 9)
    # One bead for every grandchild.
    for step in range(9):
        a = math.radians(-60 + step * 15)
        m.ball((0.076 + math.cos(a) * 0.02, math.sin(a) * 0.056, 0.552 - math.cos(a) * 0.036), (0.017, 0.017, 0.017), ("2f8f86", "c8402f", GOLD)[step % 3], "shell", 9)
    # A glass of tea on a small tray.
    x, y, z = 0.17, 0.03, 0.42
    lathe(m, [(0.0, 0.0), (0.07, 0.0), (0.078, 0.008), (0.074, 0.01), (0.0, 0.006)], BRASS, "metal", 28, at=(x, y, z))
    lathe(m, [(0.0, 0.008), (0.018, 0.008), (0.023, 0.024), (0.018, 0.045), (0.025, 0.066), (0.0, 0.064)], "b5562a", "shell", 18, at=(x, y, z))
    lathe(m, [(0.027, 0.08), (0.02, 0.046), (0.025, 0.024), (0.02, 0.008)], "d6e6e4", "glass", 18, at=(x, y, z))
    for step in range(2):
        m.box((x - 0.03 + step * 0.012, y + 0.04 - step * 0.02, z + 0.017), (0.014, 0.014, 0.014), WHITE, "cloth", 0.001)
    arm(m, 1, robe, BROWN, (0.15, 0.1, 0.405), (0.05, 0.205, 0.37))
    arm(m, -1, robe, BROWN, (0.15, -0.05, 0.405), (0.05, -0.2, 0.37))
    return m


def omar_nasser():
    """Lattice Wings. An architect who dislikes corners."""
    linen, teal = "e6ddc8", "0f8f9c"
    m = bust("omar_nasser", linen, TAN, teal, 0.98)
    face(m, TAN, "23201f", -0.05, 0.35, "open", 3, 1.05)
    cap_of(m, "23201f", 31, -30, 0.108)
    for step in range(9):
        a = -70 + step * 17
        m.ball(on_face(a, 44 + 8 * math.cos(math.radians(a)), 0.006), (0.045, 0.05, 0.04), ("23201f", "2c2826")[step % 2], "cloth", 10)
    # A beard as straight as a drawing.
    for step in range(11):
        yaw = -60 + step * 12
        m.ball(on_face(yaw, -45 + 13 * (abs(yaw) / 60) ** 1.8, -0.006), (0.032, 0.034, 0.034), "23201f", "cloth", 9)
    glasses(m, teal, None, 0.032)
    collar(m, "0c7883", 0.02)
    lapels(m, "d3c8ae", 0.064)
    # A pencil behind the ear.
    m.tube((0.07, 0.11, 0.735), (-0.075, 0.113, 0.712), 0.0055, "f0b53a", "shell", 8)
    m.tube((0.07, 0.11, 0.735), (0.084, 0.11, 0.737), 0.0052, "e8d3a8", "cloth", 8, 0.001)
    # The plan: a star made of arcs, and not one corner in it.
    plan = panel(m, (0.155, 0.02, 0.425), (0.21, 0.155), 0, -12)
    plan.body("2b5f8c", 1, 1, thick=0.003)
    plan.stroke([(0.04, 0.05), (0.96, 0.05), (0.96, 0.95), (0.04, 0.95), (0.04, 0.05)], 0.0022, "cfe2ef", lift=0.003)
    for ring in range(3):
        for petal in range(8):
            a = math.tau * petal / 8
            reach = 0.05 * (ring + 1)
            plan.stroke([(0.42 + math.cos(a + turn * 0.39) * reach * bulge, 0.5 + math.sin(a + turn * 0.39) * reach * bulge * 1.35) for turn, bulge in ((-1, 1.0), (-0.5, 1.35), (0, 1.5), (0.5, 1.35), (1, 1.0))], 0.0028, WHITE, lift=0.003)
    for row in range(3):
        plan.stroke([(0.74, 0.8 - row * 0.12), (0.9 - 0.05 * row, 0.8 - row * 0.12)], 0.003, "cfe2ef", lift=0.003)
    plan.ring((0.82, 0.24), 0.017, 0.003, "f0b53a", 20, lift=0.003)
    arm(m, 1, linen, TAN, (0.15, 0.132, 0.4), (0.05, 0.2, 0.37))
    arm(m, -1, linen, TAN, (0.15, -0.092, 0.4), (0.05, -0.2, 0.37))
    return m


def layla_karim():
    """Oasis Link. Sells silence by the hour, and is listening to it."""
    robe, leaf = "ddeadb", "2f9e5b"
    m = bust("layla_karim", robe, BROWN, None, 0.93)
    face(m, BROWN, INK, 0.45, -0.35, "closed", 3, 0.88)
    # Long dark hair in one plait over the shoulder.
    cap_of(m, "2a1f1c", 36, -52, 0.113)
    for step in range(9):
        share = step / 8
        m.ball((-0.01 + 0.112 * min(share * 1.7, 1.0), -0.096 + 0.012 * math.sin(step * 1.6), 0.63 - share * 0.21), (0.05 - share * 0.014, 0.05 - share * 0.014, 0.044), ("2a1f1c", "34272a")[step % 2], "cloth", 11)
    hoop(m, (0.102, -0.084, 0.41), 0.016, 0.006, leaf, "cloth", "z", 14, 6)
    for side in (-1, 1):
        hoop(m, (0.012, side * 0.112, 0.655), 0.013, 0.0028, GOLD, "metal", "x", 18, 6)
    # A palm leaf at the collar.
    hose(m, [(0.09, 0.05, 0.5), (0.104, 0.054, 0.54), (0.098, 0.064, 0.585)], [0.003] * 3, leaf, "cloth", 6)
    for step in range(5):
        for side in (-1, 1):
            foot = (0.1, 0.051 + step * 0.003, 0.512 + step * 0.015)
            hose(m, [foot, (0.108, foot[1] + side * 0.018, foot[2] + 0.012), (0.106, foot[1] + side * (0.034 - step * 0.004), foot[2] + 0.009)], [0.004, 0.006, 0.001], leaf, "cloth", 6, 0.5)
    # One finger is up: listen.
    hand = (0.145, 0.07, 0.56)
    arm(m, 1, robe, BROWN, hand, (0.055, 0.195, 0.43))
    m.tube((0.145, 0.066, 0.575), (0.142, 0.06, 0.64), 0.0105, BROWN, "cloth", 10)
    m.ball((0.142, 0.06, 0.64), (0.021, 0.021, 0.021), BROWN, "cloth", 9)
    # And a small bell without a clapper.
    m.at(0.14, -0.13, 0.4)
    lathe(m, [(0.036, 0.0), (0.034, 0.012), (0.026, 0.035), (0.018, 0.05), (0.0, 0.056)], GOLD, "metal", 22)
    lathe(m, [(0.0, 0.004), (0.032, 0.004)], DARK, "shell", 22)
    hoop(m, (0, 0, 0.064), 0.011, 0.0034, GOLD, "metal", "x", 16, 6)
    m.at()
    arm(m, -1, robe, BROWN, (0.14, -0.13, 0.475), (0.045, -0.19, 0.37))
    return m


def rashid_zafar():
    """Falcon Express. The Captain waits. The falcon is disappointed."""
    uniform, wine = "f1efe8", "7a2f2f"
    m = bust("rashid_zafar", uniform, TAN, None, 1.06)
    face(m, TAN, "2b2524", -0.35, 0.7, "narrow", 1, 1.15)
    cap_of(m, "2b2524", 14, -36, 0.105)
    moustache(m, "2b2524", 1.05, 0.45, 1.0, 0.45)
    # The cap of a pilot, and its badge.
    m.at(-0.002, 0, 0.75, 0, -4)
    lathe(m, [(0.0, 0.0), (0.112, 0.0), (0.113, 0.026), (0.146, 0.056), (0.143, 0.068), (0.09, 0.077), (0.0, 0.08)], uniform, "cloth", 36)
    lathe(m, [(0.114, -0.002), (0.1155, 0.012), (0.1155, 0.026), (0.112, 0.028)], wine, "cloth", 36)
    m.ball((0.098, 0, -0.006), (0.09, 0.165, 0.014), INK, "shell", 16)
    m.ball((0.121, 0, 0.034), (0.012, 0.028, 0.024), GOLD, "metal", 10)
    for side in (-1, 1):
        hose(m, [(0.12, side * 0.012, 0.034), (0.118, side * 0.034, 0.041), (0.11, side * 0.052, 0.05)], [0.005, 0.006, 0.001], GOLD, "metal", 7)
    m.at()
    collar(m, WHITE, 0.016)
    m.box((0.092, 0, 0.555), (0.02, 0.03, 0.036), wine, "cloth", 0.004)
    m.box((0.1, 0, 0.475), (0.012, 0.034, 0.13), wine, "cloth", 0.004)
    for side in (-1, 1):
        for stripe in range(4):
            m.box((-0.026 + stripe * 0.018, side * 0.135, 0.563), (0.009, 0.052, 0.012), GOLD, "metal", 0.002)
    # The falcon on the glove. He signs too.
    glove = (0.13, 0.15, 0.45)
    arm(m, 1, uniform, TAN, glove, (0.05, 0.215, 0.38), "7a4a2a")
    x, y, z = 0.13, 0.15, 0.49
    m.ball((x, y, z + 0.055), (0.066, 0.07, 0.115), "ede3cc", "cloth", 16)
    for row in range(4):
        for step in range(5 - row % 2):
            m.ball((x + 0.03, y - 0.022 + step * 0.011 + 0.0055 * (row % 2), z + 0.03 + row * 0.015), (0.005, 0.005, 0.009), "6b4a32", "cloth", 6)
    for side in (-1, 1):
        hose(m, [(x - 0.006, y + side * 0.03, z + 0.095), (x - 0.012, y + side * 0.04, z + 0.04), (x - 0.03, y + side * 0.02, z - 0.03)], [0.014, 0.021, 0.004], "6b4a32", "cloth", 10, 1.4)
        m.tube((x + 0.008, y + side * 0.014, z + 0.006), (x + 0.014, y + side * 0.014, z - 0.018), 0.006, "e0a93a", "shell", 8)
    m.ball((x + 0.004, y, z + 0.132), (0.052, 0.05, 0.05), "6b4a32", "cloth", 14)
    m.ball((x + 0.014, y, z + 0.122), (0.04, 0.042, 0.034), "ede3cc", "cloth", 12)
    for side in (-1, 1):
        m.ball((x + 0.025, y + side * 0.014, z + 0.137), (0.009, 0.011, 0.011), INK, "shell", 9)
        hose(m, [(x + 0.03, y + side * 0.006, z + 0.143), (x + 0.024, y + side * 0.022, z + 0.147)], [0.003, 0.003], "4a3222", "cloth", 6)
    hose(m, [(x + 0.03, y, z + 0.13), (x + 0.045, y, z + 0.126), (x + 0.047, y, z + 0.113)], [0.0085, 0.006, 0.0008], "3b3532", "shell", 8)
    arm(m, -1, uniform, TAN)
    return m


def yusuf_haddad():
    """Drives the carts. Full is a feeling."""
    shirt, vest = "3e6f8e", "f0862a"
    m = bust("yusuf_haddad", shirt, DEEP, None, 1.12)
    face(m, DEEP, INK, 0.9, -0.3, "open", 5, 1.15, flush=False)
    laugh(m, DEEP)
    cap_of(m, "1d1917", 24, -26, 0.106)
    # A straw hat that has been driven over once.
    m.at(-0.004, 0, 0.762, 0, -7)
    lathe(m, [(0.0, 0.0), (0.165, -0.008), (0.172, -0.002), (0.166, 0.006), (0.102, 0.01), (0.094, 0.06), (0.06, 0.074), (0.0, 0.066)], "e2c27a", "cloth", 34)
    lathe(m, [(0.105, 0.008), (0.1035, 0.026), (0.1, 0.028)], "9b2c3f", "cloth", 34)
    m.at()
    # A vest that can be seen across four roads.
    for side in (-1, 1):
        strip = panel(m, (0.107, side * 0.062, 0.45), (0.07, 0.25), side * 12, -3)
        strip.body(vest, 1, 1, thick=0.004)
        strip.patch([(0.0, 0.3), (1.0, 0.3), (1.0, 0.42), (0.0, 0.42)], "f3f0df", lift=0.005)
        strip.patch([(0.38, 0.42), (0.62, 0.42), (0.62, 1.0), (0.38, 1.0)], "f3f0df", lift=0.005)
    # The wheel of his tractor. It came off; he took it with him.
    m.at(0.17, 0.0, 0.43, 0, -18)
    hoop(m, (0, 0, 0), 0.088, 0.011, DARK, "shell", "x", 34, 9)
    for step in range(3):
        a = math.tau * step / 3 + math.pi / 2
        m.tube((0, 0, 0), (0, math.cos(a) * 0.082, math.sin(a) * 0.082), 0.007, "9aa0a6", "metal", 8)
    m.ball((0.004, 0, 0), (0.02, 0.036, 0.036), "c8402f", "shell", 14)
    m.at()
    arm(m, 1, shirt, DEEP, (0.165, 0.084, 0.45), (0.05, 0.215, 0.38))
    arm(m, -1, shirt, DEEP, (0.165, -0.084, 0.45), (0.05, -0.215, 0.38))
    return m


def the_bride():
    """The bride's family. The dress travels in a box, and she does not let go of it."""
    ivory, lace = "f3ecdc", "fbf8f0"
    m = bust("the_bride", ivory, BROWN, None, 0.92)
    face(m, BROWN, INK, 0.7, -0.4, "open", 4, 0.88)
    cap_of(m, "2a1f1c", 35, -44, 0.111)
    m.ball((-0.06, 0, 0.775), (0.09, 0.1, 0.08), "2a1f1c", "cloth", 14)
    # The veil falls behind her.
    rows = []
    for z, deep, half in ((0.8, 0.06, 0.07), (0.74, 0.12, 0.124), (0.64, 0.128, 0.142), (0.5, 0.136, 0.182), (0.34, 0.142, 0.196)):
        ring = []
        for step in range(33):
            a = math.radians(84 + step * 192 / 32)
            grow = 1 + 0.035 * math.sin(step * 1.5) * (0.85 - z) * 3
            ring.append((math.cos(a) * deep * grow - 0.004, math.sin(a) * half * grow, z))
        rows.append(ring + [(x * 0.975, y * 0.975, z) for x, y, z in ring[::-1]])
    loft(m, rows[::-1], lace, "cloth")
    # A band of gold on the brow, with small coins.
    band = [on_face(a, 32 - abs(a) * 0.12, 0.013) for a in range(-80, 81, 16)]
    hose(m, band, [0.0042] * len(band), GOLD, "metal", 7)
    for a in range(-40, 41, 16):
        m.ball(on_face(a, 25.5 - abs(a) * 0.12, 0.011), (0.004, 0.014, 0.015), GOLD, "metal", 9)
    for side in (-1, 1):
        flower(m, on_face(side * 62, 30, 0.02), 0.03, "e9a9ae")
    for step in range(11):
        a = math.radians(-65 + step * 13)
        m.ball((0.07 + math.cos(a) * 0.014, math.sin(a) * 0.056, 0.566 - math.cos(a) * 0.028), (0.013, 0.013, 0.013), GOLD, "metal", 8)
    # The box. Do not tilt.
    m.box((0.155, 0, 0.405), (0.1, 0.27, 0.075), "e9b7bd", "cloth", 0.006)
    m.box((0.155, 0, 0.448), (0.108, 0.278, 0.022), "dfa3ab", "cloth", 0.005)
    m.box((0.155, 0, 0.425), (0.111, 0.024, 0.074), lace, "cloth", 0.003)
    for side in (-1, 1):
        hose(m, [(0.155, 0, 0.463), (0.158, side * 0.03, 0.488), (0.157, side * 0.052, 0.468), (0.155, side * 0.008, 0.462)], [0.007, 0.012, 0.01, 0.005], lace, "cloth", 8, 0.6)
    arm(m, 1, ivory, BROWN, (0.165, 0.128, 0.388), (0.05, 0.19, 0.36))
    arm(m, -1, ivory, BROWN, (0.165, -0.128, 0.388), (0.05, -0.19, 0.36))
    return m


def idris_and_sons():
    """Idris and Sons, shoes. Four hundred left ones arrived. Never again."""
    apron, shirt = "6b4226", "d8c7a4"
    m = bust("idris_and_sons", shirt, TAN, None, 1.02)
    face(m, TAN, "77706a", -0.45, -0.4, "wide", 5, 1.2)
    cap_of(m, "8d857d", 12, -34, 0.106)
    # The top is bald and well polished.
    cap_of(m, TAN, 40, 30, 0.1075, "shell")
    moustache(m, "77706a", 1.0, 1.1, 1.25)
    glasses(m, BRASS, None, 0.024)
    bib = panel(m, (0.114, 0, 0.42), (0.16, 0.22), 0, -3)
    bib.body(apron, 1, 1, thick=0.005)
    bib.stroke([(0.06, 0.95), (0.94, 0.95)], 0.0035, "a9744a", lift=0.005)
    for side in (-1, 1):
        hose(m, [(0.112, side * 0.066, 0.525), (0.085, side * 0.074, 0.57), (0.0, side * 0.07, 0.605)], [0.0095] * 3, apron, "cloth", 7, 0.5)
    # Two shoes. Both are left ones.
    for y, height in ((0.085, 0.45), (-0.085, 0.45)):
        m.at(0.17, y, height, -58, 0, 0)
        m.box((0.004, 0, -0.024), (0.128, 0.046, 0.01), "3b2417", "shell", 0.004)
        m.box((-0.045, 0, -0.034), (0.034, 0.042, 0.014), "3b2417", "shell", 0.003)
        m.ball((0.032, 0.004, -0.004), (0.07, 0.048, 0.044), "a34a2a", "shell", 14)
        m.ball((-0.026, 0, 0.004), (0.082, 0.046, 0.058), "a34a2a", "shell", 14)
        lathe(m, [(0.021, 0.0), (0.0235, 0.026), (0.02, 0.03), (0.016, 0.006)], "8a3b20", "shell", 18, at=(-0.036, 0, 0.012))
        for step in range(3):
            m.tube((0.002 + step * 0.012, -0.016, 0.026 - step * 0.005), (0.002 + step * 0.012, 0.016, 0.026 - step * 0.005), 0.0026, "f3ead2", "cloth", 6)
        m.at()
    arm(m, 1, shirt, TAN, (0.13, 0.105, 0.405), (0.045, 0.2, 0.37))
    arm(m, -1, shirt, TAN, (0.13, -0.105, 0.405), (0.045, -0.2, 0.37))
    return m


DUNE_PEOPLE = (salma_idris, omar_nasser, layla_karim, rashid_zafar, yusuf_haddad, the_bride, idris_and_sons)
