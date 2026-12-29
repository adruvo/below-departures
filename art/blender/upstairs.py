"""What a player puts up in front of the desks: a tea stall, a rope queue, a signpost and a corner for goodbyes.
The queue comes from -x and the desk is at +x. Bigger than real where somebody has to tell them apart from above.
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from craft import cloth, cushion, lathe  # noqa: E402
from forms import hose  # noqa: E402
from kit import GRAPHITE, STEEL, WHITE, YELLOW, Model, export  # noqa: E402

RED, DEEP_RED, CREAM, BRASS, WOOD, DARK_WOOD = "b8432f", "7f2a22", "f0e4cb", "cf9f3c", "9a6236", "5f3b22"
GREEN, LEAF, TEA, PINK = "3f6d5c", "5f8f4c", "8a4a22", "d98aa0"


def tea_stall():
    """A cart with an urn and cups. The guests stand at -x."""
    m = Model("tea_stall")
    m.box((0, 0, 0.38), (0.62, 1.7, 0.44), GREEN, "shell", 0.04, 2)
    for step in range(7):
        m.box((-0.315, -0.72 + step * 0.24, 0.38), (0.012, 0.03, 0.36), CREAM, "wood", 0)
    m.box((-0.03, 0, 0.62), (0.8, 1.84, 0.05), WOOD, "wood", 0.015)
    # Two big wheels at one end, a leg at the other: it was pushed here.
    for x in (-0.34, 0.34):
        m.tube((x - 0.02, 0.5, 0.2), (x + 0.02, 0.5, 0.2), 0.2, DARK_WOOD, "wood", 16)
        m.tube((x - 0.03, 0.5, 0.2), (x + 0.03, 0.5, 0.2), 0.05, BRASS, "metal", 10)
        m.box((x * 0.8, -0.7, 0.1), (0.06, 0.06, 0.2), DARK_WOOD, "wood", 0.008)
    # The urn, and a pot that is always on.
    m.at(0.08, 0.5, 0.645)
    lathe(m, [(0, 0.62), (0.03, 0.6), (0.035, 0.54), (0.15, 0.48), (0.19, 0.4), (0.19, 0.1), (0.14, 0.05), (0.17, 0.0)], BRASS, "metal", 20)
    m.at()
    m.tube((-0.1, 0.5, 0.76), (-0.18, 0.5, 0.76), 0.02, STEEL, "metal", 7)
    m.at(0.0, -0.02, 0.645)
    lathe(m, [(0, 0.25), (0.03, 0.24), (0.03, 0.21), (0.1, 0.18), (0.14, 0.1), (0.11, 0.02), (0.0, 0.0)], CREAM, "paint", 18)
    m.at()
    hose(m, [(-0.1, -0.02, 0.74), (-0.19, -0.02, 0.78), (-0.22, -0.02, 0.86)], [0.03, 0.022, 0.016], CREAM, "paint", 8)
    for step in range(6):
        x, y = -0.24 + (step % 2) * 0.14, -0.72 + (step // 2) * 0.17
        m.tube((x, y, 0.645), (x, y, 0.655), 0.062, WHITE, "paint", 12)
        m.tube((x, y, 0.655), (x, y, 0.72), 0.03, WHITE, "paint", 10, 0.043)
        m.tube((x, y, 0.712), (x, y, 0.722), 0.036, TEA, "paint", 10)
    # Four posts and a striped roof with a hanging edge.
    for x in (-0.38, 0.34):
        for y in (-0.86, 0.86):
            m.tube((x, y, 0.6), (x, y, 1.5), 0.02, DARK_WOOD, "wood", 7)
    cloth(m, lambda u, v: (-0.56 + v * 1.08, -1.0 + u * 2.0, 1.5 + 0.22 * math.sin(math.pi * v)), 10, 6, RED, "cloth", 0.02, [RED, CREAM])
    for step in range(10):
        y = -0.9 + step * 0.2
        m.box((-0.56, y, 1.44), (0.016, 0.19, 0.14), RED if step % 2 == 0 else CREAM, "cloth", 0)
    for y in (-0.4, 0.4):
        m.tube((-0.1, y, 1.52), (-0.1, y, 1.42), 0.05, YELLOW, "lamp", 9, 0.08)
    # A cup on the roof is the sign.
    m.tube((0, 0, 1.76), (0, 0, 1.79), 0.27, CREAM, "paint", 18)
    m.tube((0, 0, 1.79), (0, 0, 2.05), 0.13, CREAM, "paint", 16, 0.21)
    m.tube((0, 0, 2.03), (0, 0, 2.055), 0.185, TEA, "paint", 16)
    turn = [(0.0, 0.18 + 0.12 * math.sin(math.pi * s / 6), 1.92 + 0.09 * math.cos(math.pi * s / 6)) for s in range(7)]
    hose(m, turn, [0.022] * 7, CREAM, "paint", 7)
    return m


def rope_queue():
    """Two bends of rope on brass posts: whoever wants to the desk goes through them one after the other."""
    m = Model("rope_queue")
    rows = ((-0.8, -1.3, 0.75), (0.0, -0.75, 1.3), (0.8, -1.3, 0.75))
    for y, start, end in rows:
        posts = [start + (end - start) * step / 2 for step in range(3)]
        for x in posts:
            m.at(x, y, 0)
            lathe(m, [(0, 0.66), (0.035, 0.64), (0.045, 0.6), (0.02, 0.57), (0.024, 0.05), (0.12, 0.035), (0.14, 0.0)], BRASS, "metal", 14)
            m.at()
        for left, right in zip(posts, posts[1:]):
            points = [(left + (right - left) * s / 6, y, 0.55 - 0.14 * math.sin(math.pi * s / 6)) for s in range(7)]
            hose(m, points, [0.036] * 7, RED, "cloth", 8)
    # The way through, on the floor.
    m.box((0, 0, 0.006), (2.9, 2.1, 0.012), DEEP_RED, "cloth", 0.004)
    for x, y, long in ((-0.1, -0.4, 1.7), (0.1, 0.4, 1.7)):
        m.box((x, y, 0.014), (long, 0.05, 0.006), CREAM, "cloth", 0)
    # A board that says stop, with a hand's height of light.
    m.tube((1.32, -0.8, 0), (1.32, -0.8, 0.95), 0.022, BRASS, "metal", 8)
    m.box((1.32, -0.8, 1.05), (0.05, 0.46, 0.3), GRAPHITE, "paint", 0.015)
    for step in range(2):
        m.box((1.29, -0.9 + step * 0.2, 1.05), (0.012, 0.09, 0.2), YELLOW, "screen", 0)
    return m


def signpost():
    """Arms that point to other halls, on a post in a round bed."""
    m = Model("signpost")
    m.at(0, 0, 0)
    lathe(m, [(0, 0.2), (0.3, 0.2), (0.36, 0.17), (0.38, 0.0)], CREAM, "paint", 22)
    m.at()
    for step in range(9):
        a = step * math.tau / 9
        m.ball((math.cos(a) * 0.23, math.sin(a) * 0.23, 0.24), (0.16, 0.16, 0.14), LEAF if step % 3 else PINK, "cloth", 7)
    m.tube((0, 0, 0.18), (0, 0, 2.1), 0.045, GREEN, "metal", 12)
    m.ball((0, 0, 2.16), (0.16, 0.16, 0.16), BRASS, "metal", 12)
    for z, turn, color, long in ((1.86, 90, YELLOW, 0.95), (1.56, -90, CREAM, 0.85), (1.26, 68, RED, 0.75)):
        m.at(0, 0, z, turn, 0)
        m.box((long / 2 + 0.02, 0, 0), (long, 0.06, 0.22), color, "paint", 0.012)
        # The tip, out of slices that get lower.
        for step in range(5):
            m.box((long + 0.04 + step * 0.035, 0, 0), (0.037, 0.06, 0.24 - step * 0.045), color, "paint", 0)
        for side in (-1, 1):
            m.box((long / 2, side * 0.033, 0), (long * 0.62, 0.008, 0.05), GRAPHITE, "paint", 0)
        m.at()
    return m


def goodbye():
    """A round rug, a bench for two, a lamp, and a table with handkerchiefs. Nobody is hurried here."""
    m = Model("goodbye")
    m.tube((0, 0, 0), (0, 0, 0.012), 1.2, "8c3f4a", "cloth", 36)
    m.tube((0, 0, 0.012), (0, 0, 0.018), 1.05, CREAM, "cloth", 36)
    m.tube((0, 0, 0.018), (0, 0, 0.023), 0.98, "8c3f4a", "cloth", 36)
    # The bench at +y looks to -y.
    m.box((0, 0.55, 0.26), (1.3, 0.46, 0.07), WOOD, "wood", 0.02)
    for x in (-0.33, 0.33):
        cushion(m, (x, 0.54, 0.34), (0.58, 0.42, 0.12), PINK if x < 0 else "7fa3b8")
        cushion(m, (x, 0.75, 0.58), (0.56, 0.12, 0.4), PINK if x < 0 else "7fa3b8")
    m.box((0, 0.81, 0.56), (1.34, 0.05, 0.5), WOOD, "wood", 0.02)
    for x in (-0.62, 0.62):
        m.box((x, 0.58, 0.14), (0.06, 0.42, 0.24), DARK_WOOD, "wood", 0.01)
        m.box((x, 0.56, 0.5), (0.07, 0.5, 0.05), DARK_WOOD, "wood", 0.015)
    # The table.
    m.tube((-0.72, -0.25, 0.02), (-0.72, -0.25, 0.4), 0.03, BRASS, "metal", 8)
    m.tube((-0.72, -0.25, 0.4), (-0.72, -0.25, 0.44), 0.26, WOOD, "wood", 20)
    m.box((-0.72, -0.25, 0.49), (0.22, 0.13, 0.1), "7fa3b8", "paint", 0.015)
    m.ball((-0.72, -0.25, 0.57), (0.11, 0.06, 0.12), WHITE, "cloth", 7)
    # The lamp.
    m.tube((0.86, 0.35, 0.0), (0.86, 0.35, 0.04), 0.17, GRAPHITE, "metal", 16)
    m.tube((0.86, 0.35, 0.04), (0.86, 0.35, 1.36), 0.02, BRASS, "metal", 8)
    m.tube((0.86, 0.35, 1.3), (0.86, 0.35, 1.58), 0.26, "ffdf9e", "lamp", 18, 0.15)
    # A heart on a stick says what the corner is for.
    m.tube((0.1, 0.9, 0.0), (0.1, 0.9, 1.4), 0.02, BRASS, "metal", 7)
    for side in (-1, 1):
        m.ball((0.1 + side * 0.105, 0.88, 1.62), (0.25, 0.1, 0.25), RED, "paint", 14)
    for step in range(7):
        wide = 0.42 * (1 - step / 7)
        m.box((0.1, 0.88, 1.58 - step * 0.032), (wide, 0.09, 0.034), RED, "paint", 0.01)
    return m


if __name__ == "__main__":
    export("upstairs", [tea_stall(), rope_queue(), signpost(), goodbye()])
