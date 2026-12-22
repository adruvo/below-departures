"""What the people below bring along in every airport: spare machines under covers, a workshop,
the plan table, trolleys with forgotten bags. DecorView puts these into groups on free ground.
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from kit import DARK, GRAPHITE, STEEL, WHITE, YELLOW, Model, export  # noqa: E402
from shapes import cloth, cushion, lathe  # noqa: E402

PINE, CANVAS, ROPE = "c08a52", "b9935a", "e8dcc0"
RED, GREEN, BLUE = "d8493f", "3f7f62", "2f6fb3"


def skid(m, length, width):
    for y in (-width / 2 + 0.1, width / 2 - 0.1):
        m.box((0, y, 0.06), (length, 0.14, 0.12), PINE, "wood", 0.01)
    for step in range(max(int(length / 0.5), 2)):
        x = -length / 2 + 0.15 + step * (length - 0.3) / (max(int(length / 0.5), 2) - 1)
        m.box((x, 0, 0.14), (0.2, width, 0.05), PINE, "wood", 0.008)


def draped(name, length, width, high, color, bumps):
    """A machine nobody needs yet, under a tarpaulin with ropes."""
    m = Model(name)
    skid(m, length + 0.2, width + 0.15)
    rng = random.Random(name)
    wobble = [rng.uniform(-0.05, 0.05) for _ in range(400)]

    def spot(u, v):
        x, y = (u - 0.5) * 2, (v - 0.5) * 2
        # The cloth lies on the machine and hangs down outside of it.
        over = max(abs(x) - 0.76, abs(y) - 0.66, 0) / 0.3
        top = high * (0.72 + sum(tall * math.exp(-((x - at) ** 2) / wide) for at, tall, wide in bumps))
        fold = 0.05 * math.sin(u * 47 + v * 31) * min(over, 1)
        z = top * (1 - min(over, 1) ** 1.6) + 0.14
        spread = 1.0 + fold
        return (x * length / 2 * spread, y * width / 2 * spread, max(z + wobble[int(u * 19) * 20 + int(v * 19)], 0.14))

    cloth(m, spot, 18, 12, color, "cloth", 0.02)
    for share in (-0.42, 0.0, 0.42):
        path = [spot(0.5 + share * 0.72, v / 14) for v in range(15)]
        for a, b in zip(path, path[1:]):
            m.tube((a[0], a[1], a[2] + 0.02), (b[0], b[1], b[2] + 0.02), 0.022, ROPE, "cloth", 5)
    m.box((length * 0.3, -width / 2 - 0.02, high * 0.42), (0.34, 0.02, 0.24), YELLOW, "paint", 0)
    m.box((length * 0.3, -width / 2 - 0.035, high * 0.44), (0.24, 0.01, 0.04), DARK, "paint", 0)
    return m


def workbench():
    m = Model("workbench")
    m.box((0, 0, 0.84), (2.6, 0.8, 0.1), PINE, "wood", 0.02)
    for x in (-1.15, 1.15):
        m.box((x, 0, 0.4), (0.1, 0.7, 0.8), GRAPHITE, "paint", 0.015)
    m.box((0.6, 0.0, 0.52), (0.9, 0.66, 0.54), BLUE, "paint", 0.02)
    for step in range(3):
        m.box((0.6, -0.34, 0.36 + step * 0.17), (0.8, 0.03, 0.14), "4b8bd0", "paint", 0.01)
        m.box((0.6, -0.365, 0.38 + step * 0.17), (0.3, 0.02, 0.025), STEEL, "metal", 0)
    m.box((-0.45, 0.02, 0.2), (1.1, 0.6, 0.05), PINE, "wood", 0.01)
    for x, color in ((-0.75, RED), (-0.3, YELLOW)):
        m.box((x, 0, 0.34), (0.34, 0.4, 0.24), color, "paint", 0.03)
    # The board with the tools.
    m.box((0, 0.4, 1.42), (2.6, 0.05, 1.05), "4a6f5c", "paint", 0.015)
    for index, (x, high, color) in enumerate(((-1.05, 0.5, RED), (-0.8, 0.42, YELLOW), (-0.58, 0.36, STEEL), (-0.38, 0.3, STEEL), (-0.2, 0.25, STEEL), (0.75, 0.5, RED), (1.0, 0.4, BLUE))):
        m.box((x, 0.36, 1.6 - high / 2 + 0.12), (0.05, 0.03, high), STEEL, "metal", 0.008)
        m.box((x, 0.355, 1.6 - high + 0.2), (0.08, 0.05, high * 0.42), color, "rubber", 0.015)
    m.tube((0.28, 0.35, 1.52), (0.28, 0.38, 1.52), 0.24, STEEL, "metal", 18)
    m.tube((0.28, 0.34, 1.52), (0.28, 0.38, 1.52), 0.07, RED, "paint", 10)
    # A vice, a lamp, work half done.
    m.box((-1.0, -0.25, 0.97), (0.26, 0.2, 0.16), BLUE, "paint", 0.03)
    m.box((-1.0, -0.42, 0.98), (0.24, 0.07, 0.17), STEEL, "metal", 0.01)
    m.tube((-0.4, 0.05, 0.89), (-0.4, 0.05, 1.16), 0.15, STEEL, "metal", 14, 0.12)
    m.tube((-0.4, 0.05, 1.16), (-0.4, 0.05, 1.24), 0.05, DARK, "metal", 10)
    m.box((0.35, -0.12, 0.9), (0.6, 0.4, 0.012), WHITE, "paint", 0)
    m.tube((1.1, 0.2, 0.89), (1.1, 0.1, 1.5), 0.02, DARK, "metal", 6)
    m.tube((1.1, 0.1, 1.5), (0.85, -0.1, 1.55), 0.02, DARK, "metal", 6)
    m.tube((0.85, -0.1, 1.42), (0.85, -0.1, 1.58), 0.14, YELLOW, "paint", 14, 0.05)
    m.tube((0.85, -0.1, 1.41), (0.85, -0.1, 1.425), 0.11, "ffe0a0", "lamp", 12)
    return m


def plan_table():
    """The hall on paper: what will stand here one day."""
    m = Model("plan_table")
    for x in (-0.85, 0.85):
        for side in (-1, 1):
            m.at(x, 0, 0.4, 0, 0, side * 24)
            m.box((0, 0, 0), (0.07, 0.07, 0.92), PINE, "wood", 0.01)
        m.at()
    m.box((0, 0, 0.8), (2.2, 1.35, 0.06), PINE, "wood", 0.015)
    m.box((-0.05, 0.0, 0.838), (1.86, 1.12, 0.012), "1f5fa8", "paint", 0)
    lines = [((-0.05, 0.42), (1.6, 0.025)), ((-0.05, -0.42), (1.6, 0.025)), ((-0.84, 0), (0.025, 0.86)), ((0.74, 0), (0.025, 0.86)),
             ((-0.4, 0.12), (0.9, 0.05)), ((0.05, -0.1), (0.05, 0.5)), ((0.32, -0.18), (0.56, 0.05)), ((-0.5, -0.2), (0.4, 0.22)), ((0.45, 0.2), (0.28, 0.26))]
    for (x, y), (a, b) in lines:
        m.box((x, y, 0.848), (a, b, 0.006), "e6f1ff", "paint", 0)
    for index, y in enumerate((0.5, 0.6)):
        m.tube((-0.9, y, 0.88), (0.1, y - 0.05, 0.88), 0.05, WHITE if index else "dfe9f5", "paint", 10)
    m.tube((0.92, -0.5, 0.83), (0.92, -0.5, 0.97), 0.06, RED, "shell", 12)
    m.box((0.93, 0.2, 0.86), (0.12, 0.3, 0.05), YELLOW, "paint", 0.01)
    # A model of a belt as a paperweight.
    m.box((0.3, 0.05, 0.9), (0.46, 0.13, 0.07), GRAPHITE, "paint", 0.015)
    for step in range(3):
        m.box((0.16 + step * 0.14, 0.05, 0.965), (0.09, 0.09, 0.06), (RED, YELLOW, GREEN)[step], "paint", 0.012)
    return m


def stool():
    m = Model("stool")
    m.tube((0, 0, 0.5), (0, 0, 0.57), 0.2, RED, "strap", 16, bevel=0.02)
    for turn in range(4):
        a = math.radians(45 + turn * 90)
        m.tube((math.cos(a) * 0.2, math.sin(a) * 0.2, 0), (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.5), 0.022, STEEL, "metal", 6)
    m.tube((0, 0, 0.2), (0, 0, 0.215), 0.19, STEEL, "metal", 16)
    return m


def roller_rack():
    """Spare rollers and motors on a low rack."""
    m = Model("roller_rack")
    for x in (-1.1, 0, 1.1):
        for y in (-0.35, 0.35):
            m.box((x, y, 0.75), (0.07, 0.07, 1.5), "e07b2c", "paint", 0.01)
    for z in (0.18, 0.78, 1.38):
        for y in (-0.35, 0.35):
            m.box((0, y, z), (2.3, 0.05, 0.09), "e07b2c", "paint", 0.008)
        m.box((0, 0, z + 0.03), (2.2, 0.7, 0.03), STEEL, "metal", 0)
    for step in range(9):
        m.tube((-1.0 + step * 0.125, -0.42, 0.29), (-1.0 + step * 0.125, 0.42, 0.29), 0.055, STEEL, "metal", 9)
        if step < 7:
            m.tube((-0.94 + step * 0.125, -0.42, 0.39), (-0.94 + step * 0.125, 0.42, 0.39), 0.055, STEEL, "metal", 9)
    for x, color in ((0.36, BLUE), (0.82, GREEN)):
        m.tube((x, -0.25, 0.38), (x, 0.2, 0.38), 0.15, color, "paint", 14)
        m.tube((x, -0.36, 0.38), (x, -0.25, 0.38), 0.035, STEEL, "metal", 8)
    for x, color in ((-0.8, RED), (-0.42, YELLOW), (0.05, BLUE), (0.55, RED), (0.9, GREEN)):
        m.box((x, -0.05, 0.94), (0.32, 0.5, 0.24), color, "paint", 0.03)
        m.box((x, -0.31, 0.95), (0.2, 0.01, 0.1), WHITE, "paint", 0)
    m.tube((-0.7, -0.4, 1.55), (-0.7, 0.4, 1.55), 0.14, DARK, "rubber", 14)
    m.tube((-0.35, -0.4, 1.55), (-0.35, 0.4, 1.55), 0.14, DARK, "rubber", 14)
    m.box((0.6, 0, 1.55), (0.7, 0.55, 0.28), CANVAS, "cloth", 0.03)
    return m


def bag_cart():
    """Bags that nobody asked for since spring."""
    m = Model("bag_cart")
    m.box((0, 0, 0.26), (1.5, 0.85, 0.07), "c69a3f", "metal", 0.02)
    for x in (-0.55, 0.55):
        for y in (-0.33, 0.33):
            m.tube((x, y - 0.035, 0.12), (x, y + 0.035, 0.12), 0.12, DARK, "rubber", 12)
    for y in (-0.38, 0.38):
        m.tube((-0.7, y, 0.28), (-0.7, y, 1.35), 0.025, "c69a3f", "metal", 8)
        m.tube((0.7, y, 0.28), (0.7, y, 1.35), 0.025, "c69a3f", "metal", 8)
        m.tube((-0.7, y, 1.35), (0.7, y, 1.35), 0.025, "c69a3f", "metal", 8)
    stack = (((-0.36, 0.02, 0.43), (0.6, 0.7, 0.26), "6e4a36"), ((0.34, 0.0, 0.42), (0.62, 0.66, 0.24), "5a5f63"), ((-0.3, 0.03, 0.67), (0.62, 0.56, 0.2), "66614f"),
             ((0.32, -0.04, 0.64), (0.5, 0.6, 0.2), "7a5a48"), ((0.02, 0.0, 0.86), (0.66, 0.5, 0.18), "a08a66"), ((0.0, 0.02, 1.02), (0.42, 0.34, 0.14), "4f4640"))
    for center, size, color in stack:
        m.box(center, size, color, "strap", 0.045, 2)
        m.box(center, (0.06, size[1] + 0.012, size[2] + 0.012), "3a2a20", "strap", 0.01)
    return m


def ladder():
    m = Model("ladder")
    for tilt, side in ((15, -1), (-15, 1)):
        for y in (-0.26, 0.26):
            m.at(side * 0.26, y * (1.0 if side > 0 else 0.9), 0.96, 0, tilt)
            m.box((0, 0, 0), (0.06, 0.05, 1.98), YELLOW, "paint", 0.01)
        for step in range(6):
            m.at(side * (0.48 - step * 0.079), 0, 0.25 + step * 0.29)
            m.box((0, 0, 0), (0.12 if side > 0 else 0.04, 0.5, 0.03), STEEL, "metal", 0)
    m.at()
    m.box((0, 0, 1.93), (0.22, 0.6, 0.05), RED, "paint", 0.01)
    m.tube((0.0, 0.1, 1.96), (0.0, 0.1, 2.14), 0.09, STEEL, "metal", 12, 0.11)
    return m


def snack_machine():
    m = Model("snack_machine")
    m.box((0, 0, 0.98), (1.05, 0.8, 1.9), RED, "paint", 0.05, 2)
    m.box((-0.12, -0.41, 1.16), (0.68, 0.03, 1.3), "ffedc4", "lamp", 0)
    for row in range(5):
        for step in range(5):
            color = (YELLOW, BLUE, GREEN, "f2f2ee", "e58a2c", "8b5cf6")[(row * 2 + step * 3) % 6]
            m.box((-0.38 + step * 0.13, -0.44, 0.66 + row * 0.25), (0.09, 0.03, 0.15), color, "paint", 0)
        m.box((-0.12, -0.44, 0.565 + row * 0.25), (0.68, 0.05, 0.02), STEEL, "metal", 0)
    m.box((0.37, -0.42, 1.35), (0.2, 0.03, 0.4), DARK, "paint", 0.01)
    m.box((0.37, -0.44, 1.45), (0.14, 0.01, 0.08), "57ffb0", "lamp", 0)
    m.box((-0.12, -0.42, 0.3), (0.6, 0.04, 0.2), DARK, "rubber", 0.01)
    m.box((0, -0.05, 1.96), (1.0, 0.6, 0.06), WHITE, "paint", 0.02)
    return m


def crew_table():
    """Cards, tea and a newspaper. Whoever loses carries the pram."""
    m = Model("crew_table")
    m.tube((0, 0, 0.72), (0, 0, 0.78), 0.62, "e9e2d0", "shell", 24, bevel=0.02)
    m.tube((0, 0, 0.71), (0, 0, 0.745), 0.64, STEEL, "metal", 24)
    m.tube((0, 0, 0), (0, 0, 0.72), 0.06, GRAPHITE, "metal", 10)
    m.tube((0, 0, 0), (0, 0, 0.05), 0.34, GRAPHITE, "metal", 18, 0.3)
    for index, turn in enumerate((20, 140, 260)):
        a = math.radians(turn)
        m.tube((math.cos(a) * 0.42, math.sin(a) * 0.42, 0.78), (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.89), 0.055, (RED, YELLOW, BLUE)[index], "shell", 10)
        for card in range(3):
            m.at(math.cos(a + 0.5) * 0.36 + card * 0.03, math.sin(a + 0.5) * 0.36, 0.785 + card * 0.003, turn + card * 14)
            m.box((0, 0, 0), (0.13, 0.09, 0.003), WHITE if card else RED, "paint", 0)
        m.at()
    m.box((0.05, 0.02, 0.785), (0.22, 0.3, 0.008), "f2ecd8", "paint", 0)
    for index, turn in enumerate((80, 200, 320)):
        a = math.radians(turn)
        m.at(math.cos(a) * 1.05, math.sin(a) * 1.05, 0, turn)
        color = (RED, "3b8f86", YELLOW)[index]
        m.box((0, 0, 0.46), (0.42, 0.42, 0.05), color, "paint", 0.02, 2)
        m.box((0.2, 0, 0.74), (0.04, 0.42, 0.3), color, "paint", 0.02, 2)
        for x in (-0.17, 0.18):
            for y in (-0.17, 0.17):
                m.tube((x, y, 0), (x, y, 0.45), 0.016, STEEL, "metal", 5)
        for y in (-0.17, 0.17):
            m.tube((0.2, y, 0.45), (0.2, y, 0.62), 0.016, STEEL, "metal", 5)
    m.at()
    return m


def notice_board():
    """Shifts, warnings and a drawing by somebody's child."""
    m = Model("notice_board")
    for y in (-0.95, 0.95):
        m.box((0, y, 0.9), (0.08, 0.08, 1.8), GRAPHITE, "paint", 0.01)
        m.box((0, y, 0.04), (0.6, 0.1, 0.07), GRAPHITE, "paint", 0.01)
    m.box((0, 0, 1.3), (0.06, 1.86, 1.05), "a8713f", "wood", 0.015)
    m.box((0.035, 0, 1.3), (0.02, 1.74, 0.93), "d9b27a", "cloth", 0)
    notes = ((-0.65, 1.5, 0.3, 0.38, WHITE), (-0.28, 1.55, 0.26, 0.26, YELLOW), (0.05, 1.48, 0.3, 0.4, "9fd0f0"), (0.45, 1.56, 0.34, 0.24, "f7a8a0"),
             (-0.55, 1.05, 0.44, 0.3, "bfe3b4"), (0.0, 1.04, 0.32, 0.28, WHITE), (0.42, 1.1, 0.24, 0.42, YELLOW), (0.7, 1.12, 0.2, 0.3, WHITE))
    for y, z, a, b, color in notes:
        m.box((0.05, y, z), (0.01, a, b), color, "paint", 0)
        m.box((0.058, y, z + b * 0.2), (0.006, a * 0.7, 0.03), GRAPHITE, "paint", 0)
        m.box((0.058, y, z - b * 0.05), (0.006, a * 0.5, 0.02), GRAPHITE, "paint", 0)
    return m


def crate_open():
    """A new motor, still in its straw."""
    m = Model("crate_open")
    skid(m, 1.3, 1.1)
    for y in (-0.5, 0.5):
        for step in range(3):
            m.box((0, y, 0.27 + step * 0.2), (1.2, 0.04, 0.17), PINE, "wood", 0.008)
    for x in (-0.6, 0.6):
        for step in range(3 if x < 0 else 2):
            m.box((x, 0, 0.27 + step * 0.2), (0.04, 1.0, 0.17), PINE, "wood", 0.008)
    m.box((0, 0, 0.32), (1.12, 0.94, 0.22), "e3c67a", "cloth", 0.05)
    m.tube((-0.36, 0, 0.62), (0.26, 0, 0.62), 0.26, BLUE, "paint", 18, bevel=0.04)
    for step in range(6):
        m.tube((-0.3 + step * 0.09, 0, 0.62), (-0.27 + step * 0.09, 0, 0.62), 0.29, BLUE, "paint", 18)
    m.tube((0.26, 0, 0.62), (0.5, 0, 0.62), 0.05, STEEL, "metal", 10)
    m.box((-0.05, 0, 0.93), (0.26, 0.24, 0.12), GRAPHITE, "paint", 0.02)
    m.at(0.95, 0.1, 0.52, 12, 58)
    m.box((0, 0, 0), (0.05, 1.0, 1.05), PINE, "wood", 0.01)
    m.at()
    return m


def models():
    yield draped("covered_machine", 2.7, 1.5, 1.5, "7f8f6a", ((-0.45, 0.42, 0.08), (0.4, 0.16, 0.06)))
    yield draped("covered_belt", 3.6, 1.1, 0.85, "c2a36b", ((0.0, 0.1, 0.3), (0.6, 0.35, 0.02)))
    for build in (workbench, plan_table, stool, roller_rack, bag_cart, ladder, snack_machine, crew_table, notice_board, crate_open):
        yield build()


if __name__ == "__main__":
    export("yard", list(models()))
