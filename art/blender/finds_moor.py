"""The six finds of Fogmoor. They follow the rules of `keepsakes.py`, which exports them with the others: the front is
-y, nothing is wider than 0.44 or deeper than 0.3."""

import math
import random

from craft import lathe
from forms import hoop, hose
from kit import DARK, WHITE, Model
from keepsakes import BRASS, GOLD, INK, PAPER, PENCIL, RED, arrowed, notebook_page
from mathutils import Vector
from paper import Sheet

WOOL = ("6b4a7a", "e3dccb")


def shy_lantern():
    """A lantern that lights when nobody looks. Its door is open, and it is out."""
    m = Model("shy_lantern")
    iron = "3b4148"
    lathe(m, [(0.0, 0.0), (0.112, 0.0), (0.116, 0.012), (0.1, 0.03), (0.0, 0.032)], iron, "shell", 28)
    for step in range(4):
        a = math.tau * (step + 0.5) / 4
        m.tube((math.cos(a) * 0.092, math.sin(a) * 0.092, 0.03), (math.cos(a) * 0.092, math.sin(a) * 0.092, 0.24), 0.006, iron, "shell", 8)
    lathe(m, [(0.0, 0.24), (0.112, 0.24), (0.116, 0.25), (0.07, 0.3), (0.04, 0.32), (0.04, 0.338), (0.0, 0.342)], iron, "shell", 28)
    hoop(m, (0, 0, 0.375), 0.045, 0.006, BRASS, "metal", "y", 24, 7)
    # The candle, and the smoke of a flame that was there a moment ago.
    m.tube((0, 0.01, 0.03), (0, 0.01, 0.13), 0.032, "f3ead2", "cloth", 18)
    m.tube((0, 0.01, 0.13), (0.002, 0.01, 0.146), 0.0032, INK, "cloth", 6)
    hose(m, [(0.002, 0.01, 0.15), (0.014, 0.01, 0.172), (-0.008, 0.01, 0.196), (0.01, 0.01, 0.222)], [0.003, 0.0055, 0.0065, 0.002], "c9d0d6", "cloth", 7)
    # Glass at the back only; the door hangs open to the side.
    for step in range(5):
        a, b = math.radians(40 + step * 20), math.radians(60 + step * 20)
        m.face([Vector((math.cos(b) * 0.088, math.sin(b) * 0.088, 0.034)), Vector((math.cos(a) * 0.088, math.sin(a) * 0.088, 0.034)), Vector((math.cos(a) * 0.088, math.sin(a) * 0.088, 0.238)), Vector((math.cos(b) * 0.088, math.sin(b) * 0.088, 0.238))], "b9cfd3", "glass")
    m.at(0.07, -0.066, 0.135, 28)
    for x in (0.004, 0.116):
        m.box((x, 0, 0), (0.008, 0.008, 0.2), iron, "shell", 0)
    for z in (-0.096, 0.096):
        m.box((0.06, 0, z), (0.12, 0.008, 0.008), iron, "shell", 0)
    m.box((0.06, 0, 0), (0.104, 0.002, 0.184), "b9cfd3", "glass", 0)
    m.ball((0.112, -0.008, 0), (0.014, 0.014, 0.014), BRASS, "metal", 10)
    m.at()
    return m


def form_one():
    """Form 1, in triplicate. All three are the second copy."""
    m = Model("form_one")
    rng = random.Random(1)
    m.box((0, 0.0, 0.012), (0.3, 0.2, 0.024), "2c3a57", "wood", 0.005)
    for index, (color, turn, x) in enumerate((("e9a9ae", 9, 0.062), ("f0d98a", 1, 0.012), (PAPER, -7, -0.04))):
        m.at(x, 0.045 - index * 0.032, 0.022, turn, 0, 14)
        sheet = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.23, 0, v * 0.33)), (0.23, 0.33))
        sheet.body(color, 1, 1, thick=0.003)
        sheet.stroke([(0.1, 0.92), (0.52, 0.92)], 0.012, "2c3a57", lift=0.0026)
        sheet.number("2", (0.79, 0.875), 0.034, 0.006, "9c2f22", lift=0.0026)
        sheet.ring((0.84, 0.925), 0.028, 0.0034, "9c2f22", 18, lift=0.0026)
    for row in range(6):
        v = 0.79 - row * 0.09
        sheet.stroke([(0.1, v), (0.9, v)], 0.0022, "8a8f99", lift=0.0026)
        if row % 2 == 0:
            sheet.writing(rng, (0.13, v + 0.016), 0.52 + 0.1 * row / 2, 0.016, 0.0036, INK)
    # Signed, and stamped where the signature was.
    sheet.ring((0.66, 0.16), 0.036, 0.005, "9c2f22", 22, lift=0.0028)
    sheet.stroke([(0.54, 0.13), (0.78, 0.19)], 0.007, "9c2f22", lift=0.003)
    m.at()
    for x in (-0.09, 0.09):
        m.tube((x, 0.09, 0.02), (x, 0.09, 0.05), 0.01, BRASS, "metal", 12)
    return m


def long_pullover():
    """A pullover for a very long person. Or a very short giraffe."""
    m = Model("long_pullover")
    # It is folded five times and still looks over the edge.
    for fold in range(4):
        color = WOOL[fold % 2]
        m.box((0.012 * (-1) ** fold, 0.03, 0.026 + fold * 0.046), (0.3 - fold * 0.008, 0.2, 0.046), color, "cloth", 0.02, 3)
        for step in range(7):
            m.box((0.012 * (-1) ** fold - 0.12 + step * 0.04, -0.071, 0.026 + fold * 0.046), (0.012, 0.006, 0.03), WOOL[(fold + 1) % 2], "cloth", 0.002)
    # The neck of it stands up, and up.
    rings = 9
    for step in range(rings):
        z = 0.2 + step * 0.021
        lean = 0.012 * math.sin(step * 0.7)
        hoop(m, (lean, 0.03, z), 0.058 - 0.0012 * step, 0.0145, WOOL[step % 2], "cloth", "z", 24, 8)
    hoop(m, (0.012 * math.sin(rings * 0.7), 0.03, 0.2 + rings * 0.021), 0.052, 0.018, WOOL[0], "cloth", "z", 24, 8)
    # Two sleeves that were never used.
    for side in (-1, 1):
        hose(m, [(side * 0.13, 0.0, 0.17), (side * 0.18, -0.05, 0.14), (side * 0.182, -0.085, 0.07), (side * 0.15, -0.1, 0.022)], [0.026, 0.028, 0.026, 0.024], WOOL[0], "cloth", 12)
        hoop(m, (side * 0.148, -0.101, 0.02), 0.02, 0.008, WOOL[1], "cloth", "z", 14, 6)
    # The needles are still in it: nobody was sure that it was long enough.
    for tilt in (-0.05, 0.05):
        m.tube((tilt, 0.1, 0.36), (-tilt * 1.6, 0.0, 0.43), 0.0045, "c58c52", "wood", 7)
        m.ball((-tilt * 1.6, 0.0, 0.432), (0.018, 0.018, 0.018), RED, "shell", 9)
    return m


def jar_of_fog():
    """A jar of fog. Do not open indoors."""
    m = Model("jar_of_fog")
    wide = 0.115
    glass = [(wide, 0.02), (wide, 0.23), (0.108, 0.262), (0.086, 0.28), (0.086, 0.288)]
    lathe(m, glass[::-1], "c3d3d6", "glass", 28)
    lathe(m, [(0.0, 0.0), (0.102, 0.0), (wide + 0.002, 0.012), (wide + 0.002, 0.022), (wide - 0.004, 0.024)], "93a9ad", "glass", 28)
    rng = random.Random(40)
    for step in range(26):
        a, r = step * 2.4, 0.02 + 0.055 * ((step * 7) % 10) / 10
        size = 0.05 + 0.028 * rng.random()
        z = 0.055 + 0.165 * step / 26
        m.ball((math.cos(a) * r, 0.012 + math.sin(a) * r * 0.8, z), (size * 1.25, size, size * 0.8), ("eef1f0", "dde3e3", "cfd7d8")[step % 3], "cloth", 9)
    # Somewhere in it, a light.
    m.ball((0.03, -0.075, 0.12), (0.02, 0.016, 0.02), "ffd98a", "lamp", 10)
    # The lid does not quite close.
    m.at(0.004, 0, 0.288, 0, 5)
    lathe(m, [(0.0, 0.0), (0.096, 0.0), (0.098, 0.034), (0.09, 0.04), (0.0, 0.043)], BRASS, "metal", 28)
    m.at()
    for a, far in ((-60, 0.125), (-38, 0.15), (-15, 0.138)):
        x, y = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.ball((x * far, y * far * 0.7, 0.29 + 0.014 * ((a + 60) % 3)), (0.05, 0.036, 0.028), "eef1f0", "cloth", 9)
    label = Sheet(m, lambda u, v: Vector((math.sin((u - 0.5) * 1.15) * (wide + 0.003), -math.cos((u - 0.5) * 1.15) * (wide + 0.003), 0.045 + v * 0.05)), (0.13, 0.05))
    label.body(PAPER, 10, 1, thick=0.002)
    label.stroke([(0.1, 0.12), (0.9, 0.12), (0.9, 0.88), (0.1, 0.88), (0.1, 0.12)], 0.0028, RED, lift=0.002)
    label.writing(rng, (0.2, 0.4), 0.8, 0.018, 0.004, INK)
    return m


def key_to_the_moor():
    """There is no gate. There is a key."""
    m = Model("key_to_the_moor")
    # A stone from the moor with moss on it, and the key leans there.
    m.ball((0.03, 0.05, 0.095), (0.24, 0.15, 0.2), "7d827c", "cloth", 16)
    m.ball((-0.06, 0.06, 0.056), (0.15, 0.13, 0.12), "6d726d", "cloth", 14)
    for x, y, z, size in ((0.04, 0.035, 0.178, 0.09), (0.09, 0.03, 0.15, 0.06), (-0.08, 0.02, 0.1, 0.055)):
        m.ball((x, y, z), (size, size * 0.8, size * 0.32), "6f8a45", "cloth", 10)
    m.at(-0.02, -0.045, 0.02, 0, -13, 9)
    hoop(m, (0, 0, 0.315), 0.052, 0.0115, "8a6a3c", "metal", "y", 26, 8)
    hoop(m, (0, 0, 0.315), 0.022, 0.008, "8a6a3c", "metal", "y", 18, 7)
    for a in (90, 210, 330):
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.tube((x * 0.026, 0, 0.315 + z * 0.026), (x * 0.046, 0, 0.315 + z * 0.046), 0.007, "8a6a3c", "metal", 8)
    m.tube((0, 0, 0.0), (0, 0, 0.262), 0.0125, "8a6a3c", "metal", 14)
    for z in (0.255, 0.235):
        hoop(m, (0, 0, z), 0.0135, 0.006, GOLD, "metal", "z", 16, 6)
    m.box((0.036, 0, 0.04), (0.056, 0.014, 0.022), "8a6a3c", "metal", 0.002)
    m.box((0.03, 0, 0.084), (0.044, 0.014, 0.02), "8a6a3c", "metal", 0.002)
    m.box((0.054, 0, 0.056), (0.016, 0.014, 0.014), "8a6a3c", "metal", 0.001)
    m.at()
    # A tag with a sheep: whoever finds it brings it back to Fergus Fen.
    hose(m, [(-0.11, -0.05, 0.335), (-0.15, -0.07, 0.27), (-0.15, -0.085, 0.2)], [0.0028] * 3, RED, "cloth", 5)
    m.at(-0.15, -0.09, 0.15, -8)
    tag = Sheet(m, lambda u, v: Vector(((u - 0.5) * 0.09, 0, (v - 0.5) * 0.11)), (0.09, 0.11))
    tag.body("f0e0b4", 1, 1, thick=0.003)
    tag.ring((0.5, 0.88), 0.006, 0.003, DARK, 12)
    tag.dot((0.48, 0.46), 0.022, WHITE, 14, squash=0.75, lift=0.0026)
    tag.dot((0.74, 0.54), 0.009, INK, 10, lift=0.003)
    for u in (0.36, 0.58):
        tag.stroke([(u, 0.34), (u, 0.2)], 0.004, INK, lift=0.0026)
    m.at()
    return m


def page_five():
    """Let it go round. It thinks better."""
    m, sheet = notebook_page("page_five", "5", 0.1)
    # A loop of trays with one bag on it, and how often it came by.
    middle, wide, high = (0.5, 0.48), 0.3, 0.17
    for grow in (1.0, 0.74):
        sheet.stroke([(middle[0] + math.cos(math.tau * s / 28) * wide * grow, middle[1] + math.sin(math.tau * s / 28) * high * grow) for s in range(29)], 0.0052, PENCIL)
    for step in range(14):
        a = math.tau * step / 14
        x, y = math.cos(a), math.sin(a)
        sheet.stroke([(middle[0] + x * wide * 0.74, middle[1] + y * high * 0.74), (middle[0] + x * wide, middle[1] + y * high)], 0.0032, PENCIL)
    sheet.patch([(0.7, 0.5), (0.81, 0.5), (0.81, 0.555), (0.7, 0.555)], "8f6a44", lift=0.0026)
    sheet.stroke([(0.73, 0.556), (0.73, 0.575), (0.78, 0.575), (0.78, 0.556)], 0.0045, "8f6a44", lift=0.0026)
    arrowed(sheet, [(0.5, 0.71), (0.36, 0.7), (0.24, 0.63), (0.17, 0.53)], 0.006, "9c2f22", 4)
    for group in range(2):
        for tick in range(4):
            u = 0.375 + group * 0.14 + tick * 0.022
            sheet.stroke([(u, 0.44), (u, 0.52)], 0.0042, PENCIL)
        sheet.stroke([(0.365 + group * 0.14, 0.455), (0.453 + group * 0.14, 0.505)], 0.0042, PENCIL)
    return m


MOOR_FINDS = (shy_lantern, form_one, long_pullover, jar_of_fog, key_to_the_moor, page_five)
