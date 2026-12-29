"""Those who come back on the last evening, one figure for everybody the player remembers. They are seen
from above and from far away, so each has one big thing and one colour of its own. Front is +x. Run by
Blender without a window, writes assets/models/friends.glb."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from craft import lathe
from kit import DARK, LIMBS, WHITE, Model, export
from machines import person

BRASS = "e8b13c"
BAND = "c8332e"


def skirt(m, color, low=0.2, top=0.42):
    """Down to the shoes, over the legs."""
    m.tube((0, 0, 0.03), (0, 0, top), low, color, "cloth", 14, 0.1)


def on_head(m):
    m.limb = LIMBS["head"]


def bandsman(name, skin, hair):
    m = Model(name)
    person(m, 0, 0, 0, BAND, "2b2f3a", skin, hair)
    for row in range(3):
        m.box((0.082, 0, 0.36 + row * 0.07), (0.01, 0.17, 0.014), BRASS, "metal", 0)
    on_head(m)
    m.tube((0, 0, 0.77), (0, 0, 0.86), 0.115, BAND, "cloth", 14)
    m.tube((0.05, 0, 0.775), (0.11, 0, 0.765), 0.09, DARK, "paint", 12)
    m.tube((0.09, 0, 0.84), (0.09, 0, 0.95), 0.02, WHITE, "cloth", 7)
    m.limb = 0
    return m


def tuba_player():
    m = bandsman("tuba_player", "e0b088", "4a2f22")
    m.tube((0.16, 0.02, 0.3), (0.16, 0.02, 0.66), 0.085, BRASS, "metal", 12)
    m.tube((0.2, -0.1, 0.36), (0.2, -0.1, 0.58), 0.035, BRASS, "metal", 8)
    m.tube((0.15, 0.06, 0.62), (0.12, 0.14, 0.84), 0.075, BRASS, "metal", 12, 0.11)
    m.tube((0.12, 0.14, 0.84), (0.1, 0.18, 1.0), 0.11, BRASS, "metal", 16, 0.24)
    m.ball((0.1, 0.18, 1.0), (0.4, 0.4, 0.03), "8a5f16", "paint", 14)
    return m


def trumpet_player():
    m = bandsman("trumpet_player", "8d5a3b", "1c1716")
    m.tube((0.1, 0, 0.67), (0.42, 0, 0.7), 0.018, BRASS, "metal", 8)
    m.tube((0.42, 0, 0.7), (0.54, 0, 0.71), 0.022, BRASS, "metal", 12, 0.1)
    m.box((0.27, 0, 0.66), (0.12, 0.03, 0.09), BRASS, "metal", 0.01)
    return m


def drummer():
    m = bandsman("drummer", "f0c8a0", "c98b3a")
    m.tube((0.12, 0, 0.42), (0.36, 0, 0.42), 0.24, "f4efe2", "cloth", 18)
    for x in (0.12, 0.36):
        m.tube((x - 0.015, 0, 0.42), (x + 0.015, 0, 0.42), 0.255, BAND, "paint", 18)
    return m


def dog_driver():
    """Jonas Rask: a red parka, a fur hat and a beard with snow in it."""
    m = Model("dog_driver")
    person(m, 0, 0, 0, "d8512f", "31456b", "f0c8a0", "d9d2c4", cloth="cloth")
    m.box((0, 0, 0.36), (0.2, 0.29, 0.14), "d8512f", "cloth", 0.05, 2)
    m.tube((0, 0, 0.57), (0, 0, 0.62), 0.12, "efe4cf", "cloth", 12)
    on_head(m)
    m.ball((0.05, 0, 0.64), (0.14, 0.17, 0.14), "e8e2d6", "cloth", 9)
    m.tube((0, 0, 0.76), (0, 0, 0.86), 0.125, "8a6a48", "cloth", 12)
    for side in (-0.115, 0.115):
        m.ball((0, side, 0.71), (0.1, 0.05, 0.14), "8a6a48", "cloth", 8)
    m.limb = 0
    return m


def giraffe_girl():
    """The giraffe is as tall as she is. It looks where she looks."""
    m = Model("giraffe_girl")
    person(m, 0, 0, 0, "f27fb0", "f27fb0", "e0b088", "5a3320")
    skirt(m, "f27fb0", 0.19)
    on_head(m)
    for side in (-1, 1):
        m.ball((-0.02, side * 0.15, 0.72), (0.1, 0.11, 0.15), "5a3320", "cloth", 8)
        m.ball((-0.01, side * 0.115, 0.76), (0.05, 0.05, 0.05), "ffd23e", "cloth", 6)
    m.limb = 0
    coat, spot = "ffc62e", "a65a1e"
    m.ball((0.2, 0.17, 0.4), (0.3, 0.19, 0.2), coat, "cloth", 10)
    m.tube((0.28, 0.17, 0.44), (0.36, 0.17, 1.08), 0.062, coat, "cloth", 9, 0.045)
    m.ball((0.42, 0.17, 1.12), (0.22, 0.12, 0.13), coat, "cloth", 9)
    for side in (-0.035, 0.035):
        m.tube((0.36, 0.17 + side, 1.16), (0.35, 0.17 + side, 1.25), 0.012, spot, "cloth", 5)
        m.ball((0.35, 0.17 + side, 1.26), (0.035, 0.035, 0.035), spot, "cloth", 6)
        for leg in (0.12, 0.28):
            m.tube((leg, 0.17 + side * 1.6, 0.34), (leg, 0.17 + side * 1.6, 0.14), 0.024, coat, "cloth", 6)
    for x, y, z in ((0.14, 0.255, 0.42), (0.24, 0.255, 0.38), (0.2, 0.15, 0.495), (0.12, 0.17, 0.48), (0.31, 0.225, 0.6), (0.33, 0.115, 0.7),
                    (0.34, 0.22, 0.84), (0.35, 0.12, 0.95), (0.38, 0.17, 0.78)):
        m.ball((x, y, z), (0.065, 0.04, 0.065), spot, "cloth", 7)
    return m


def consuelo():
    """Consuelo Prado: a hat as wide as a sunset, and it was a nine."""
    m = Model("consuelo")
    person(m, 0, 0, 0, "f08a24", "f08a24", "c98f63", "2b1c14", style="long")
    skirt(m, "e4572e", 0.24)
    m.tube((0, 0, 0.03), (0, 0, 0.09), 0.25, "ffd23e", "cloth", 14)
    on_head(m)
    m.tube((0, 0, 0.785), (0, 0, 0.8), 0.26, "f6e3b4", "cloth", 20)
    m.tube((0, 0, 0.8), (0, 0, 0.88), 0.12, "f6e3b4", "cloth", 14, 0.1)
    m.tube((0, 0, 0.8), (0, 0, 0.825), 0.124, "e4572e", "cloth", 14)
    m.limb = 0
    return m


def musician(name):
    m = Model(name)
    person(m, 0, 0, 0, "23252e", "23252e", "f0c8a0", "8c2f1d", style="bun")
    skirt(m, "23252e", 0.21)
    m.box((0.082, 0, 0.5), (0.012, 0.08, 0.12), WHITE, "cloth", 0)
    return m


def first_violinist():
    """The first violinist, with the violin from the shelf under the chin."""
    m = musician("first_violinist")
    wood = "b5561d"
    m.ball((0.14, 0.13, 0.6), (0.17, 0.15, 0.06), wood, "shell", 12)
    m.ball((0.24, 0.19, 0.61), (0.14, 0.12, 0.055), wood, "shell", 12)
    m.tube((0.28, 0.21, 0.62), (0.44, 0.31, 0.64), 0.016, DARK, "paint", 7)
    m.tube((0.12, -0.2, 0.62), (0.3, 0.32, 0.7), 0.009, "f4efe2", "paint", 5)
    return m


def triangle_player():
    m = musician("triangle_player")
    corners = ((0.26, -0.13, 0.5), (0.26, 0.13, 0.5), (0.26, 0.0, 0.74))
    for start, end in zip(corners, corners[1:] + corners[:1]):
        m.tube(start, end, 0.014, "e6e9ee", "metal", 7)
    return m


def farmer():
    """Brown tweed, a flat cap, and a crook that is taller than the rain."""
    m = Model("farmer")
    person(m, 0, 0, 0, "7d6a3f", "4d5b3c", "e5b493", "b9b2a8")
    m.box((0, 0, 0.36), (0.19, 0.28, 0.12), "7d6a3f", "cloth", 0.05, 2)
    m.tube((0, 0, 0.56), (0, 0, 0.615), 0.105, "b8452f", "cloth", 12)
    on_head(m)
    m.ball((0.02, 0, 0.79), (0.28, 0.25, 0.08), "5b4d2c", "cloth", 12)
    m.limb = 0
    m.tube((0.14, -0.2, 0.02), (0.14, -0.2, 1.05), 0.017, "8a5a2e", "cloth", 7)
    m.tube((0.14, -0.2, 1.05), (0.24, -0.2, 1.12), 0.017, "8a5a2e", "cloth", 7)
    m.tube((0.24, -0.2, 1.12), (0.29, -0.2, 1.03), 0.017, "8a5a2e", "cloth", 7)
    return m


def sheep():
    """Walks like the dog. Wool all around, a black face."""
    m = Model("sheep")
    for x, y, z, size in ((0, 0, 0.29, 0.3), (-0.12, 0, 0.3, 0.27), (0.12, 0, 0.31, 0.26), (0, 0.09, 0.31, 0.24), (0, -0.09, 0.31, 0.24), (-0.05, 0, 0.38, 0.24)):
        m.ball((x, y, z), (size, size, size * 0.9), "f1ebdd", "cloth", 9)
    for x, y, leg in ((0.1, -0.07, "leg_a"), (-0.13, 0.07, "leg_a"), (0.1, 0.07, "leg_b"), (-0.13, -0.07, "leg_b")):
        m.limb = LIMBS[leg]
        m.tube((x, y, 0.2), (x, y, 0.0), 0.024, "2a2622", "cloth", 6)
    on_head(m)
    m.ball((0.27, 0, 0.4), (0.18, 0.12, 0.14), "2a2622", "cloth", 9)
    m.ball((0.21, 0, 0.46), (0.13, 0.14, 0.09), "f1ebdd", "cloth", 8)
    for side in (-1, 1):
        m.ball((0.23, side * 0.09, 0.42), (0.05, 0.09, 0.03), "2a2622", "cloth", 6)
    m.limb = 0
    return m


def salma():
    """Salma Idris: a long robe the colour of the dunes, and a golden shawl."""
    m = Model("salma")
    person(m, 0, 0, 0, "a34a24", "a34a24", "9c6a44", "cfcac0")
    skirt(m, "a34a24", 0.23)
    m.tube((0, 0, 0.42), (0, 0, 0.6), 0.2, "f0b429", "cloth", 14, 0.11)
    on_head(m)
    m.ball((-0.02, 0, 0.72), (0.26, 0.26, 0.25), "f0b429", "cloth", 12)
    m.ball((0.05, 0, 0.7), (0.17, 0.17, 0.18), "9c6a44", "cloth", 10)
    m.limb = 0
    m.tube((0.24, 0, 0.44), (0.24, 0, 0.455), 0.1, BRASS, "metal", 14)
    m.tube((0.24, 0, 0.455), (0.24, 0, 0.56), 0.04, "d9702b", "paint", 9, 0.05)
    return m


def stargazer():
    """The night watch from the observatory, with a telescope that is for once pointed at the floor."""
    m = Model("stargazer")
    person(m, 0, 0, 0, "3a4fa0", "26304f", "f0c8a0", "e0c070")
    m.box((0, 0, 0.38), (0.2, 0.29, 0.16), "3a4fa0", "cloth", 0.05, 2)
    m.tube((-0.02, 0, 0.56), (-0.02, 0, 0.64), 0.14, "f1ebdd", "cloth", 12, 0.12)
    on_head(m)
    m.ball((0, 0, 0.77), (0.24, 0.24, 0.17), "7fd0e8", "cloth", 11)
    m.ball((0, 0, 0.87), (0.08, 0.08, 0.08), WHITE, "cloth", 8)
    m.limb = 0
    m.tube((0.14, 0.05, 0.68), (0.42, 0.05, 0.42), 0.04, WHITE, "shell", 10, 0.065)
    m.tube((0.42, 0.05, 0.42), (0.45, 0.05, 0.395), 0.075, BRASS, "metal", 10)
    for x, y in ((0.18, -0.12), (0.18, 0.22), (0.44, 0.05)):
        m.tube((0.28, 0.05, 0.54), (x, y, 0.0), 0.012, "5b4d3a", "paint", 5)
    return m


def vivienne():
    """Vivienne Achterberg: navy from neck to floor, silver hair, four rings of gold."""
    m = Model("vivienne")
    person(m, 0, 0, 0, "223887", "223887", "f0c8a0", "e2e3e5", style="bun")
    m.tube((0, 0, 0.12), (0, 0, 0.42), 0.17, "223887", "cloth", 14, 0.1)
    for side in (-1, 1):
        m.box((0, side * 0.125, 0.585), (0.13, 0.07, 0.02), BRASS, "metal", 0.005)
        m.box((0.084, side * 0.035, 0.44), (0.01, 0.02, 0.2), BRASS, "metal", 0)
    m.tube((0, 0, 0.57), (0, 0, 0.62), 0.09, WHITE, "cloth", 12)
    return m


if __name__ == "__main__":
    export("friends", [build() for build in (
        tuba_player, trumpet_player, drummer, dog_driver, giraffe_girl, consuelo, first_violinist, triangle_player, farmer, sheep,
        salma, stargazer, vivienne)])
