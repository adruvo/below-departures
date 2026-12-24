"""Whoever is not a passenger with a case: children, a dog; what people hold in their hands; and what a
departures hall needs around them. Front is +x. Run by Blender without a window, writes
assets/models/people.glb. What is held is modelled where the hands of `person` are when both arms point
ahead (people.gdshaderinc), so a figure and its thing take the same place."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import DARK, GRAPHITE, LIMBS, STEEL, WHITE, YELLOW, Model, export
from machines import person

PAPER = "e4dfd0"
INK = "8c897f"
WOOD = "a87443"
CREAM = "f3e6cc"
RED = "d9553f"
TINT = "ffffff"
"""White of the material shell takes the color of the airport."""
COAT = "b9824d"


def child(name, jacket, trousers, hair, skin, pack):
    """As tall as a grown-up here; the picture shows it smaller. A big rucksack instead of a case."""
    m = Model(name)
    person(m, 0, 0, 0, jacket, trousers, skin, hair)
    m.box((-0.14, 0, 0.46), (0.13, 0.22, 0.26), pack, "cloth", 0.05, 2)
    m.box((-0.21, 0, 0.42), (0.03, 0.15, 0.12), WHITE, "cloth", 0.012)
    m.limb = LIMBS["head"]
    m.ball((0.0, 0, 0.83), (0.09, 0.09, 0.07), pack, "cloth", 7)
    m.limb = 0
    return m


def dog():
    """Knee high, with a red collar. Its legs are only straight pieces, the shader swings them."""
    m = Model("dog")
    m.box((0, 0, 0.21), (0.32, 0.13, 0.13), COAT, "cloth", 0.05, 2)
    m.box((0.1, 0, 0.18), (0.1, 0.11, 0.1), CREAM, "cloth", 0.04)
    for x, y, leg in ((0.11, -0.045, "leg_a"), (-0.11, 0.045, "leg_a"), (0.11, 0.045, "leg_b"), (-0.11, -0.045, "leg_b")):
        m.limb = LIMBS[leg]
        m.box((x, y, 0.08), (0.05, 0.045, 0.16), COAT, "cloth", 0.012)
        m.box((x + 0.008, y, 0.015), (0.062, 0.05, 0.03), CREAM, "cloth", 0.008)
    m.limb = LIMBS["arm_a"]
    m.tube((-0.15, 0, 0.25), (-0.27, 0, 0.36), 0.026, COAT, "cloth", 6, 0.014)
    m.limb = LIMBS["head"]
    m.tube((0.14, 0, 0.25), (0.19, 0, 0.33), 0.05, "d9333f", "cloth", 8)
    m.ball((0.21, 0, 0.36), (0.17, 0.15, 0.15), COAT, "cloth", 9)
    m.box((0.3, 0, 0.335), (0.1, 0.07, 0.065), CREAM, "cloth", 0.02)
    m.ball((0.35, 0, 0.36), (0.03, 0.035, 0.03), DARK, "rubber", 6)
    for y in (-0.075, 0.075):
        m.box((0.18, y, 0.36), (0.05, 0.03, 0.12), "7a5230", "cloth", 0.012)
    m.limb = 0
    return m


def held(name):
    m = Model(name)
    m.limb = LIMBS["held"]
    return m


def newspaper():
    m = held("newspaper")
    for side in (-1, 1):
        m.at(0.27, side * 0.1, 0.5, side * 14, -14)
        m.box((0, 0, 0), (0.012, 0.21, 0.28), PAPER, "cloth", 0)
        m.box((0.007, 0, 0.1), (0.004, 0.17, 0.035), INK, "cloth", 0)
        for row in range(3):
            m.box((0.007, 0, 0.045 - row * 0.05), (0.004, 0.16, 0.014), "c4bfae", "cloth", 0)
    m.at()
    return m


def book():
    m = held("book")
    for side in (-1, 1):
        m.at(0.24, side * 0.055, 0.44, 0, 35, side * -14)
        m.box((0, 0, -0.008), (0.16, 0.115, 0.014), "8b5cf6", "cloth", 0)
        m.box((0, 0, 0.006), (0.145, 0.1, 0.018), PAPER, "cloth", 0)
    m.at()
    return m


def phone():
    m = held("phone")
    m.at(0.25, 0, 0.47, 0, -35)
    m.box((0, 0, 0), (0.014, 0.065, 0.12), DARK, "paint", 0.004)
    m.box((-0.008, 0, 0), (0.003, 0.054, 0.1), "9fd7e8", "screen", 0)
    m.at()
    return m


def knitting():
    """Half a scarf. It hangs down to the lap and is longer than anybody needs."""
    m = held("knitting")
    for step, color in enumerate((RED, CREAM, RED, CREAM, RED)):
        m.box((0.24 - step * 0.012, 0, 0.43 - step * 0.034), (0.03, 0.13, 0.036), color, "cloth", 0.008)
    for side in (-1, 1):
        m.tube((0.24, side * 0.015, 0.45), (0.27, side * 0.13, 0.52), 0.007, WOOD, "wood", 5)
    m.ball((0.12, -0.13, 0.37), (0.09, 0.09, 0.09), RED, "cloth", 8)
    return m


def coffee():
    """In the hand of side b."""
    m = held("coffee")
    m.tube((0.24, 0.155, 0.41), (0.24, 0.155, 0.5), 0.032, WHITE, "paint", 9, 0.04)
    m.tube((0.24, 0.155, 0.5), (0.24, 0.155, 0.512), 0.042, "6b4a30", "paint", 9)
    m.tube((0.24, 0.155, 0.435), (0.24, 0.155, 0.475), 0.039, RED, "paint", 9, 0.042)
    return m


def box():
    """What the crew carries around."""
    m = held("box")
    m.box((0.3, 0, 0.47), (0.27, 0.32, 0.22), "b98d5a", "cloth", 0.012)
    m.box((0.3, 0, 0.583), (0.272, 0.05, 0.006), "e8d9b0", "cloth", 0)
    m.box((0.436, 0.06, 0.49), (0.004, 0.1, 0.07), WHITE, "paint", 0)
    return m


def broom():
    m = held("broom")
    m.tube((0.16, 0.05, 0.72), (0.44, -0.03, 0.09), 0.014, WOOD, "wood", 6)
    m.at(0.46, -0.035, 0.05)
    m.box((0, 0, 0.03), (0.07, 0.34, 0.045), "2f6f9f", "paint", 0.01)
    m.box((0, 0, -0.018), (0.055, 0.32, 0.06), "d8b46a", "cloth", 0)
    m.at()
    return m


def spanner():
    m = held("spanner")
    m.tube((0.24, 0.14, 0.42), (0.4, 0.06, 0.34), 0.016, STEEL, "metal", 6)
    m.box((0.42, 0.05, 0.33), (0.07, 0.06, 0.03), STEEL, "metal", 0.008)
    return m


def suitcase():
    """Lies flat, for a child to sit on."""
    m = Model("suitcase")
    m.box((0, 0, 0.14), (0.3, 0.46, 0.22), TINT, "shell", 0.045, 2)
    for y in (-0.13, 0.13):
        m.box((0, y, 0.14), (0.308, 0.035, 0.228), "5b4634", "strap", 0.01)
    m.box((0.155, 0, 0.17), (0.02, 0.1, 0.03), DARK, "rubber", 0.006)
    return m


def cafe():
    """A round corner to stand at: counter, machine, cakes, a striped roof. The guests come from +x."""
    m = Model("cafe")
    m.box((0, 0, 0.3), (0.56, 2.1, 0.6), TINT, "shell", 0.05, 2)
    m.box((0.0, 0, 0.62), (0.7, 2.24, 0.05), WOOD, "wood", 0.015)
    m.box((0.29, 0, 0.06), (0.02, 2.06, 0.1), GRAPHITE, "paint", 0)
    for step in range(9):
        m.box((0.285, -0.92 + step * 0.23, 0.34), (0.012, 0.03, 0.42), CREAM, "wood", 0)
    # The machine, always warm.
    m.box((-0.06, -0.62, 0.8), (0.34, 0.5, 0.3), "c7453a", "paint", 0.05, 2)
    m.box((-0.06, -0.62, 0.97), (0.36, 0.52, 0.035), STEEL, "metal", 0.01)
    for y in (-0.74, -0.5):
        m.tube((0.12, y, 0.8), (0.18, y, 0.76), 0.022, STEEL, "metal", 7)
        m.tube((0.17, y, 0.66), (0.17, y, 0.71), 0.028, WHITE, "paint", 8)
    for y in (-0.8, -0.7, -0.6, -0.5):
        m.tube((-0.06, y, 0.99), (-0.06, y, 1.04), 0.034, WHITE, "paint", 8)
    # Cakes below glass.
    m.box((0.02, 0.45, 0.665), (0.4, 0.86, 0.03), WHITE, "paint", 0.006)
    m.box((0.02, 0.45, 0.8), (0.42, 0.88, 0.26), "9fc4d6", "glass", 0.01)
    for y, color in ((0.14, "b5583a"), (0.36, "e9c46a"), (0.58, "7a4a2e"), (0.78, "d9607c")):
        m.tube((0.02, y, 0.68), (0.02, y, 0.75), 0.085, color, "cloth", 10, 0.075)
        m.ball((0.02, y, 0.765), (0.05, 0.05, 0.04), CREAM, "cloth", 6)
    # Posts and roof.
    for x in (-0.36, 0.42):
        for y in (-1.06, 1.06):
            m.tube((x, y, 0), (x, y, 1.52), 0.022, STEEL, "metal", 7)
    for step in range(9):
        y = -1.0 + step * 0.25
        color = TINT if step % 2 == 0 else CREAM
        m.at(0.03, y, 1.6, 0, 12)
        m.box((0, 0, 0), (0.98, 0.25, 0.025), color, "shell", 0)
        m.box((0.49, 0, -0.07), (0.02, 0.25, 0.14), color, "shell", 0)
        m.at()
    m.tube((0.0, -0.15, 1.48), (0.0, -0.15, 1.4), 0.05, YELLOW, "lamp", 8, 0.09)
    m.tube((0.0, 0.5, 1.48), (0.0, 0.5, 1.4), 0.05, YELLOW, "lamp", 8, 0.09)
    # A cup as the sign, big enough to be seen from above.
    m.tube((-0.1, 0.0, 1.72), (-0.1, 0.0, 2.02), 0.15, WHITE, "paint", 14, 0.21)
    m.tube((-0.1, 0.0, 2.0), (-0.1, 0.0, 2.025), 0.185, "6b4a30", "paint", 14)
    for step in range(5):
        a, b = (math.pi * (step + s) / 5 for s in (0, 1))
        m.tube((-0.1, 0.18 + 0.1 * math.sin(a), 1.88 + 0.08 * math.cos(a)), (-0.1, 0.18 + 0.1 * math.sin(b), 1.88 + 0.08 * math.cos(b)), 0.022, WHITE, "paint", 6)
    person(m, -0.5, 0.1, 0, WHITE, "2c3340", "b67c50", "2b1c14", RED)
    return m


def cafe_table():
    """A small round one with two stools, at -y and +y."""
    m = Model("cafe_table")
    m.tube((0, 0, 0), (0, 0, 0.03), 0.17, GRAPHITE, "paint", 14)
    m.tube((0, 0, 0.03), (0, 0, 0.46), 0.022, STEEL, "metal", 7)
    m.tube((0, 0, 0.46), (0, 0, 0.495), 0.27, CREAM, "paint", 18)
    m.tube((0.07, -0.1, 0.495), (0.07, -0.1, 0.55), 0.03, WHITE, "paint", 8, 0.036)
    m.tube((-0.05, 0.09, 0.495), (-0.05, 0.09, 0.51), 0.075, WHITE, "paint", 12)
    m.ball((-0.05, 0.09, 0.525), (0.1, 0.06, 0.05), "c98b3a", "cloth", 7)
    for y in (-0.5, 0.5):
        m.tube((0, y, 0.0), (0, y, 0.25), 0.03, STEEL, "metal", 7)
        m.tube((0, y, 0.25), (0, y, 0.285), 0.14, TINT, "shell", 14)
    return m


def stairs_down():
    """Behind the desks people go down to the gates. The floor has no hole: steps that get darker lie on it,
    and whoever goes down sinks through (Figure.Pose.DOWN). They come from +x."""
    m = Model("stairs_down")
    for step, color in enumerate(("8a8f97", "6d727a", "52565d", "393c42", "24262a", "131417", "08090a")):
        m.box((0.36 - step * 0.115, 0, 0.012), (0.113, 0.86, 0.012), color, "rubber", 0)
        m.box((0.413 - step * 0.115, 0, 0.0165), (0.014, 0.86, 0.004), (YELLOW, "7a7466", "5d594f")[min(step, 2)], "paint", 0)
    for y in (-0.47, 0.47):
        m.box((0.01, y, 0.03), (0.86, 0.05, 0.06), TINT, "shell", 0.01)
        for x in (-0.4, 0.0, 0.42):
            m.tube((x, y, 0.05), (x, y, 0.5), 0.017, STEEL, "metal", 6)
        m.tube((-0.41, y, 0.5), (0.44, y, 0.5), 0.024, TINT, "shell", 7)
    m.box((-0.44, 0, 0.03), (0.05, 0.98, 0.06), TINT, "shell", 0.01)
    m.tube((-0.41, -0.48, 0.5), (-0.41, 0.48, 0.5), 0.024, TINT, "shell", 7)
    # A sign with a plane at the head of the stairs. No word.
    m.tube((-0.44, 0.47, 0.5), (-0.44, 0.47, 0.98), 0.017, STEEL, "metal", 6)
    m.box((-0.44, 0.47, 1.06), (0.04, 0.3, 0.26), DARK, "paint", 0.012)
    for size, z in (((0.012, 0.05, 0.19), 1.06), ((0.012, 0.21, 0.045), 1.06), ((0.012, 0.1, 0.03), 0.985)):
        m.box((-0.416, 0.47, z), size, YELLOW, "screen", 0)
    return m


def rope():
    """Three posts and the bands between them, beside a line. It runs along x."""
    m = Model("rope")
    for x in (-1.3, 0.0, 1.3):
        m.tube((x, 0, 0), (x, 0, 0.03), 0.12, GRAPHITE, "paint", 12)
        m.tube((x, 0, 0.03), (x, 0, 0.5), 0.022, STEEL, "metal", 7)
        m.ball((x, 0, 0.51), (0.07, 0.07, 0.05), STEEL, "metal", 7)
    for x in (-0.65, 0.65):
        m.box((x, 0, 0.45), (1.27, 0.012, 0.055), TINT, "shell", 0)
    return m


def trolleys():
    """Four of them, one in the other."""
    m = Model("trolleys")
    for step in range(4):
        x = -0.42 + step * 0.24
        m.box((x + 0.12, 0, 0.12), (0.5, 0.34, 0.025), STEEL, "metal", 0.006)
        for y in (-0.16, 0.16):
            m.tube((x - 0.12, y, 0.12), (x - 0.2, y, 0.6), 0.014, STEEL, "metal", 6)
            m.tube((x - 0.1, y, 0.05), (x - 0.1, y * 1.12, 0.05), 0.05, DARK, "rubber", 8)
        m.box((x - 0.2, 0, 0.61), (0.035, 0.4, 0.035), TINT, "shell", 0.01)
        m.box((x - 0.15, 0, 0.36), (0.012, 0.3, 0.14), TINT, "shell", 0.004)
    return m


def vending():
    """One with drinks and one with sweets. Both hum and shine."""
    m = Model("vending")
    for y, color, wares in ((-0.36, "c7453a", ("e5484d", "2f8fe0", "2fa36b", "f2b705")), (0.36, "2f6f9f", ("f0742b", "8b5cf6", "f2b705", "e07ab0"))):
        m.box((0, y, 0.6), (0.44, 0.68, 1.18), color, "paint", 0.03, 2)
        m.box((0.222, y - 0.06, 0.68), (0.012, 0.44, 0.78), "bfe3ee", "screen", 0)
        for row in range(4):
            for column in range(4):
                m.box((0.232, y - 0.22 + column * 0.105, 0.38 + row * 0.19), (0.02, 0.07, 0.11), wares[(row + column) % 4], "paint", 0)
        m.box((0.225, y + 0.25, 0.72), (0.014, 0.09, 0.3), DARK, "paint", 0)
        m.box((0.225, y - 0.06, 0.18), (0.014, 0.4, 0.12), DARK, "paint", 0)
        m.box((0.05, y, 1.21), (0.34, 0.6, 0.05), WHITE, "lamp", 0.01)
    return m


if __name__ == "__main__":
    children = (("child_0", "ffc21f", "31456b", "2b1c14", "e0b088", "e5484d"),
                ("child_1", "e07ab0", "3b4a63", "c98b3a", "f0c8a0", "2f8fe0"),
                ("child_2", "3aa6a0", "6b5b45", "151210", "8d5a3b", "ffc21f"))
    export("people", [child(*look) for look in children] + [build() for build in (
        dog, newspaper, book, phone, knitting, coffee, box, broom, spanner, suitcase, cafe, cafe_table, stairs_down,
        rope, trolleys, vending)])
