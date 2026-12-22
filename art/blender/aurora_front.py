"""The large things of the departures hall of Aurora North: the stove of tiles, the shop, the bear and
the windows to the frozen sea.

Backs are at +y, so at turn 0 everything looks to the camera.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from aurora import ALU, AURORA_GREEN, AURORA_TEAL, BIRCH, BIRCH_DARK, FROST, HIDE_PALE, ICE, NAVY, ORANGE, SNOW  # noqa: E402
from forms import calm, hoop, rod, triangles, turned  # noqa: E402
from kit import DARK, WHITE, YELLOW, Model, export  # noqa: E402

RED, BLUE, WOOL = "d8343c", "2a6ea6", "efe6d6"
IRON = "2a2d33"


def great_stove():
    """The heart of the station: a stove of black iron in a wall of snow-white tiles, wood below."""
    m = Model("great_stove")
    m.box((0, 0, 0.08), (2.5, 1.2, 0.16), "6d757c", "brick", 0.02)
    m.box((0, 0.18, 0.72), (1.5, 0.76, 1.12), WHITE, "paint", 0.05, 2)
    for row in range(3):
        for column in range(4):
            if row < 2 and column in (1, 2):
                continue
            m.box((-0.54 + column * 0.36, -0.205, 0.4 + row * 0.35), (0.32, 0.03, 0.31), (FROST, WHITE)[(row + column) % 2], "shell", 0)
    m.box((0, -0.24, 0.62), (0.76, 0.1, 0.72), IRON, "metal", 0.03)
    m.box((0, -0.3, 0.64), (0.58, 0.02, 0.5), "ff8a3a", "lamp", 0)
    for step in range(4):
        m.box((-0.18 + step * 0.12, -0.315, 0.64), (0.025, 0.02, 0.5), DARK, "metal", 0)
    m.box((0, 0.16, 1.33), (1.7, 0.94, 0.1), IRON, "metal", 0.025)
    turned(m, (0.45, 0.05, 1.38), [(0.16, 0.0), (0.19, 0.1), (0.1, 0.24), (0.0, 0.27)], RED, "shell", 12)
    rod(m, [(0.62, 0.05, 1.5), (0.72, 0.05, 1.58), (0.78, 0.05, 1.6)], 0.025, RED, "shell", 6)
    turned(m, (0.02, 0.1, 1.38), [(0.12, 0.0), (0.13, 0.16), (0.0, 0.16)], ALU, "metal", 12)
    m.tube((-0.42, 0.2, 1.36), (-0.42, 0.2, 2.75), 0.13, IRON, "metal", 12)
    for z in (1.5, 2.1, 2.62):
        hoop(m, (-0.42, 0.2, z), 0.135, 0.02, ALU, "metal", "z", 12, 5)
    m.tube((-0.42, 0.2, 2.75), (-0.42, 0.2, 2.95), 0.22, IRON, "metal", 12, 0.05)
    # Logs on one side, a coal box and tools on the other.
    for row, count in enumerate((3, 2, 1)):
        for step in range(count):
            x = -1.12 + (step - (count - 1) / 2) * 0.2
            m.tube((x, -0.36, 0.26 + row * 0.17), (x, 0.4, 0.26 + row * 0.17), 0.095, BIRCH_DARK, "wood", 8)
            m.tube((x, -0.366, 0.26 + row * 0.17), (x, -0.35, 0.26 + row * 0.17), 0.075, BIRCH, "wood", 8)
    m.tube((1.05, 0.0, 0.16), (1.05, 0.0, 0.5), 0.17, ORANGE, "paint", 12, 0.22)
    rod(m, [(1.12, 0.05, 0.4), (1.02, 0.12, 1.1)], 0.018, ALU, "metal", 5)
    rod(m, [(1.0, -0.02, 0.4), (1.16, 0.12, 1.02)], 0.018, ALU, "metal", 5)
    return m


def shop():
    """Hats, postcards, wool and cocoa: the northernmost shop in the world."""
    m = Model("shop")
    m.box((0, 0.1, 0.05), (3.4, 1.9, 0.1), BIRCH_DARK, "wood", 0.02)
    m.box((0, 0.96, 1.3), (3.4, 0.14, 2.5), ICE, "paint", 0.03)
    for x in (-1.63, 1.63):
        m.box((x, 0.2, 1.3), (0.14, 1.6, 2.5), ICE, "paint", 0.03)
        m.box((x, -0.62, 1.3), (0.18, 0.14, 2.5), ORANGE, "paint", 0.03)
    # The counter with a warm front.
    m.box((-0.3, -0.62, 0.55), (2.4, 0.5, 0.9), BIRCH, "wood", 0.02)
    for step in range(6):
        m.box((-1.3 + step * 0.4, -0.88, 0.55), (0.3, 0.03, 0.7), (ORANGE, WHITE)[step % 2], "paint", 0.01)
    m.box((-0.3, -0.62, 1.03), (2.56, 0.62, 0.07), BIRCH_DARK, "wood", 0.02)
    # Shelves with wool, mugs and small bears.
    for z in (1.1, 1.6, 2.1):
        m.box((0, 0.76, z), (3.0, 0.32, 0.05), BIRCH, "wood", 0.01)
    colors = (RED, WOOL, BLUE, YELLOW, ORANGE, NAVY)
    for step in range(11):
        x = -1.35 + step * 0.27
        m.ball((x, 0.74, 1.25), (0.2, 0.2, 0.2), colors[step % 6], "cloth", 7)
        turned(m, (x, 0.74, 1.63), [(0.1, 0.0), (0.11, 0.08), (0.06, 0.17), (0.0, 0.19)], colors[(step * 5 + 2) % 6], "cloth", 8)
        m.ball((x, 0.74, 1.85), (0.07, 0.07, 0.07), WHITE, "cloth", 5)
        m.tube((x, 0.74, 2.13), (x, 0.74, 2.27), 0.07, colors[(step * 7 + 1) % 6], "shell", 8)
    # On the counter: a till, a jar, a rack of cards; beside it a stand with scarves.
    m.box((0.45, -0.6, 1.17), (0.36, 0.34, 0.22), DARK, "paint", 0.04)
    m.box((0.45, -0.72, 1.3), (0.28, 0.02, 0.12), AURORA_GREEN, "screen", 0)
    m.tube((-0.2, -0.65, 1.07), (-0.2, -0.65, 1.32), 0.11, FROST, "shell", 10)
    m.tube((-1.1, -0.62, 1.06), (-1.1, -0.62, 1.6), 0.03, ALU, "metal", 6)
    for turn in range(4):
        for row in range(2):
            m.at(-1.1, -0.62, 1.22 + row * 0.24, turn * 90)
            m.box((0.12, 0, 0), (0.02, 0.2, 0.18), (AURORA_TEAL, ORANGE, "a46bff", FROST)[(turn + row) % 4], "paint", 0)
    m.at()
    for step, color in enumerate((RED, NAVY, YELLOW)):
        m.box((1.2 + step * 0.13, -0.62, 1.5), (0.1, 0.05, 0.8), color, "cloth", 0.02)
    m.tube((1.05, -0.62, 1.92), (1.62, -0.62, 1.92), 0.025, ALU, "metal", 6)
    # An awning of stripes and a sign: a hat with a bobble.
    for step in range(10):
        x = -1.53 + step * 0.34
        color = (ORANGE, WHITE)[step % 2]
        m.face([(x - 0.17, -1.12, 2.28), (x + 0.17, -1.12, 2.28), (x + 0.17, -0.55, 2.62), (x - 0.17, -0.55, 2.62)], color, "cloth")
        m.box((x, -1.12, 2.2), (0.34, 0.03, 0.18), color, "cloth", 0)
    m.box((0, 0.2, 2.6), (3.5, 1.7, 0.1), WHITE, "paint", 0.03)
    m.box((0, 0.2, 2.68), (3.3, 1.5, 0.08), SNOW, "cloth", 0.03)
    turned(m, (0, -0.1, 2.7), [(0.42, 0.0), (0.44, 0.16), (0.4, 0.18), (0.34, 0.5), (0.12, 0.72), (0.0, 0.74)], RED, "cloth", 14)
    m.tube((0, -0.1, 2.7), (0, -0.1, 2.86), 0.46, WHITE, "cloth", 14)
    m.ball((0, -0.1, 3.5), (0.26, 0.26, 0.26), WHITE, "cloth", 9)
    for x in (-1.2, 0.0, 1.2):
        m.box((x, 0.3, 2.53), (0.7, 0.12, 0.05), "ffd9a0", "lamp", 0)
    return m


def carved_bear():
    """Cut out of one block of old ice wood. Children climb it, the crew touches its nose for luck."""
    m = Model("carved_bear")
    m.tube((0, 0, 0), (0, 0, 0.3), 1.15, NAVY, "paint", 20, bevel=0.03)
    m.tube((0, 0, 0.3), (0, 0, 0.36), 1.05, BIRCH, "wood", 20)
    white, shade = "f1f3f2", "d5dde2"
    for x, y in ((-0.5, 0.24), (-0.5, -0.24), (0.42, 0.24), (0.5, -0.24)):
        m.tube((x, y, 0.36), (x, y, 1.0), 0.17, shade, "cloth", 9, 0.2)
        m.box((x + 0.08, y, 0.42), (0.36, 0.26, 0.13), white, "cloth", 0.05, 2)
    m.ball((-0.12, 0, 1.2), (1.6, 0.86, 0.86), white, "cloth", 11)
    m.ball((-0.45, 0, 1.24), (0.95, 0.88, 0.86), white, "cloth", 10)
    m.at(0.62, 0, 1.4, 0, -28)
    m.ball((0.0, 0, 0), (0.8, 0.5, 0.52), white, "cloth", 9)
    m.at()
    m.ball((1.0, 0, 1.62), (0.52, 0.42, 0.4), white, "cloth", 9)
    m.ball((1.22, 0, 1.56), (0.36, 0.24, 0.22), shade, "cloth", 9)
    m.ball((1.39, 0, 1.6), (0.1, 0.12, 0.09), DARK, "shell", 7)
    for side in (-1, 1):
        m.ball((0.86, side * 0.17, 1.82), (0.12, 0.1, 0.14), white, "cloth", 7)
        m.ball((1.13, side * 0.13, 1.7), (0.05, 0.05, 0.05), DARK, "shell", 5)
    m.box((0.64, 0, 1.36), (0.14, 0.6, 0.52), ORANGE, "cloth", 0.06, 2)
    m.box((0.72, 0.3, 1.02), (0.12, 0.06, 0.5), ORANGE, "cloth", 0.02)
    return m


def sea_front():
    """Two tiles of the west side: glass from the floor to the roof, and the frozen sea behind."""
    m = Model("sea_front")
    m.box((0, 0, 0.12), (0.4, 2.0, 0.24), ORANGE, "paint", 0.03)
    m.box((-0.02, 0, 1.42), (0.03, 1.86, 2.36), "a8d6ea", "window", 0)
    for y in (-0.96, 0.96):
        m.tube((0, y, 0.2), (0, y, 2.7), 0.09, BIRCH, "wood", 8)
    for z in (0.7, 2.08):
        m.box((0, 0, z), (0.1, 1.9, 0.05), BIRCH, "wood", 0.01)
    m.box((0, 0, 1.4), (0.1, 0.05, 2.4), BIRCH, "wood", 0.01)
    # Frost grows in the corners.
    for side in (-1, 1):
        for face in (-1, 1):
            points = [(face * 0.02 - 0.02, side * 0.9, 0.26), (face * 0.02 - 0.02, side * 0.45, 0.26), (face * 0.02 - 0.02, side * 0.62, 0.5), (face * 0.02 - 0.02, side * 0.9, 0.95)]
            m.face(points if side * face < 0 else points[::-1], WHITE, "cloth")
    m.box((0, 0, 2.72), (0.5, 2.0, 0.18), ORANGE, "paint", 0.04)
    m.box((0, 0, 2.85), (0.56, 2.0, 0.12), SNOW, "cloth", 0.045)
    # A sill to sit on, with a hide.
    m.box((0.36, 0, 0.36), (0.44, 1.9, 0.07), BIRCH, "wood", 0.02)
    m.box((0.36, 0.1, 0.42), (0.46, 0.9, 0.06), HIDE_PALE, "cloth", 0.028, 2)
    return m


def models():
    yield calm(great_stove(), 0.34)
    for build in (shop, carved_bear, sea_front):
        yield build()


if __name__ == "__main__":
    export("aurora_front", triangles(list(models())))
