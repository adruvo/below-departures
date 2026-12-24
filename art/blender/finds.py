"""Small things to find, two for each airport. They are silent, in nobody's way, and nobody gets points for them."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from aurora import husky_at  # noqa: E402
from craft import lathe  # noqa: E402
from dune import falcon  # noqa: E402
from forms import hoop  # noqa: E402
from kit import DARK, LIMBS, STEEL, WHITE, Model, export  # noqa: E402
from machines import person  # noqa: E402

GOLD = "d6a84a"
BRASS = "b98d45"
NAVY = "1f2f57"
OAK = "a87443"
CELLO = "7a3b22"


def bird(name, coat, wing, beak, tall=1.0):
    """Walks like the dog of the hall: its legs are the front ones and swing with the way."""
    m = Model(name)
    for side, leg in ((-0.045, "leg_a"), (0.045, "leg_b")):
        m.limb = LIMBS[leg]
        m.tube((0, side, 0.02), (0, side, 0.15), 0.014, beak, "cloth", 5)
        m.box((0.025, side, 0.01), (0.08, 0.055, 0.02), beak, "cloth", 0.004)
    m.limb = 0
    m.ball((-0.01, 0, 0.24), (0.34, 0.2, 0.2), coat, "cloth", 9)
    for side in (-1, 1):
        m.ball((-0.04, side * 0.075, 0.26), (0.27, 0.08, 0.15), wing, "cloth", 7)
    m.tube((-0.14, 0, 0.27), (-0.23, 0, 0.32), 0.05, wing, "cloth", 6, 0.01)
    m.limb = LIMBS["head"]
    top = 0.32 + 0.24 * tall
    m.tube((0.11, 0, 0.26), (0.16, 0, top), 0.042, coat, "cloth", 7, 0.032)
    m.ball((0.175, 0, top + 0.02), (0.12, 0.095, 0.095), coat, "cloth", 8)
    m.tube((0.22, 0, top + 0.01), (0.3, 0, top - 0.005), 0.026, beak, "cloth", 6, 0.012)
    for side in (-1, 1):
        m.ball((0.2, side * 0.042, top + 0.035), (0.018, 0.012, 0.018), DARK, "shell", 5)
    m.limb = 0
    return m


def flamingo_ring():
    """Worn around the waist, because there was no room in the bag."""
    m = Model("flamingo_ring")
    count = 16
    for step in range(count):
        a, b = (math.tau * at / count for at in (step, step + 1))
        m.tube((math.cos(a) * 0.23, math.sin(a) * 0.26, 0.38), (math.cos(b) * 0.23, math.sin(b) * 0.26, 0.38), 0.075, "ff7fb0", "shell", 8)
    neck = ((0.29, 0.4), (0.36, 0.55), (0.32, 0.7), (0.36, 0.8))
    for (x, z), (over_x, over_z) in zip(neck, neck[1:]):
        m.tube((x, 0, z), (over_x, 0, over_z), 0.045, "ff7fb0", "shell", 8)
    m.ball((0.38, 0, 0.81), (0.14, 0.11, 0.11), "ff7fb0", "shell", 8)
    m.tube((0.43, 0, 0.8), (0.5, 0, 0.74), 0.03, DARK, "shell", 6, 0.01)
    for side in (-1, 1):
        m.ball((0.4, side * 0.05, 0.83), (0.022, 0.014, 0.022), DARK, "shell", 5)
        m.ball((-0.08, side * 0.3, 0.45), (0.24, 0.05, 0.14), "ffb3d0", "shell", 7)
    return m


def cello_case():
    """Taller than the child that will play it one day. Two wheels at its foot."""
    m = Model("cello_case")
    for z, wide, deep, high in ((0.24, 0.32, 0.17, 0.36), (0.5, 0.26, 0.16, 0.26), (0.72, 0.13, 0.12, 0.3), (0.9, 0.11, 0.1, 0.12)):
        m.ball((0, 0, z), (deep, wide, high), CELLO, "shell", 12)
    m.box((0.075, 0, 0.62), (0.02, 0.04, 0.12), BRASS, "metal", 0.006)
    m.box((0.085, 0.05, 0.3), (0.01, 0.09, 0.06), "e9dfc4", "paint", 0)
    for side in (-1, 1):
        m.ball((-0.05, side * 0.08, 0.035), (0.07, 0.035, 0.07), DARK, "rubber", 7)
    return m


def cat():
    """The cat of the harbour, asleep. Scanners are warm."""
    m = Model("cat")
    fur, light = "d98a3d", "f3dcb8"
    m.ball((0, 0, 0.09), (0.44, 0.32, 0.2), fur, "cloth", 11)
    for x in (-0.1, 0.0, 0.1):
        m.ball((x, 0, 0.1), (0.05, 0.3, 0.19), "b96d29", "cloth", 9)
    m.ball((0.17, 0.08, 0.1), (0.19, 0.18, 0.16), fur, "cloth", 9)
    m.ball((0.25, 0.09, 0.08), (0.08, 0.09, 0.06), light, "cloth", 7)
    for side in (-1, 1):
        m.tube((0.16, 0.08 + side * 0.055, 0.16), (0.155, 0.08 + side * 0.065, 0.225), 0.032, fur, "cloth", 4, 0.004)
        m.box((0.245, 0.08 + side * 0.035, 0.112), (0.008, 0.035, 0.006), DARK, "cloth", 0)
    for step in range(9):
        a, b = (math.radians(170 + 17 * at) for at in (step, step + 1))
        m.tube((math.cos(a) * 0.23, math.sin(a) * 0.19, 0.05), (math.cos(b) * 0.23, math.sin(b) * 0.19, 0.05), 0.034, light if step == 8 else fur, "cloth", 6)
    return m


def husky_crate():
    """An open crate that flies as a guest. Its owner is the dog."""
    m = Model("husky_crate")
    m.box((0, 0, 0.05), (1.0, 0.72, 0.1), OAK, "wood", 0.015)
    for z in (0.18, 0.33):
        for side in (-1, 1):
            m.box((0, side * 0.35, z), (1.0, 0.035, 0.1), OAK, "wood", 0.008)
        m.box((-0.485, 0, z), (0.035, 0.7, 0.1), OAK, "wood", 0.008)
    for x, y in ((-0.48, -0.34), (-0.48, 0.34), (0.48, -0.34), (0.48, 0.34)):
        m.box((x, y, 0.3), (0.06, 0.06, 0.5), "7d5430", "wood", 0.008)
    m.ball((0, 0, 0.13), (0.86, 0.6, 0.12), "7f98c4", "cloth", 10)
    m.box((0.505, 0, 0.12), (0.012, 0.3, 0.09), WHITE, "paint", 0)
    husky_body(m)
    return m


def husky_body(m):
    m.ball((-0.12, 0, 0.27), (0.54, 0.29, 0.27), "6e7885", "cloth", 9)
    m.ball((0.06, 0, 0.24), (0.3, 0.25, 0.24), WHITE, "cloth", 8)
    for side in (-1, 1):
        m.box((0.2, side * 0.09, 0.17), (0.28, 0.07, 0.06), WHITE, "cloth", 0.02)
    m.ball((-0.38, 0.08, 0.32), (0.18, 0.13, 0.2), "6e7885", "cloth", 7)


def husky_head():
    """Turns around its neck, which is the middle of this model."""
    m = Model("husky_head")
    m.ball((0.06, 0, 0.12), (0.25, 0.23, 0.22), "6e7885", "cloth", 10)
    m.ball((0.12, 0, 0.09), (0.19, 0.19, 0.15), WHITE, "cloth", 8)
    m.box((0.21, 0, 0.075), (0.13, 0.1, 0.08), WHITE, "cloth", 0.025)
    m.ball((0.28, 0, 0.1), (0.04, 0.05, 0.035), DARK, "shell", 6)
    for side in (-1, 1):
        m.tube((0.02, side * 0.075, 0.2), (0.01, side * 0.09, 0.33), 0.045, "6e7885", "cloth", 5, 0.004)
        m.ball((0.165, side * 0.055, 0.14), (0.025, 0.028, 0.028), "8fd3ff", "shell", 6)
    m.tube((-0.02, 0, -0.02), (-0.02, 0, 0.04), 0.1, "d8343c", "cloth", 10)
    return m


def falcon_sits():
    m = Model("falcon_sits")
    falcon(m, 0, 0, 0, 0, False)
    return m


def falcon_flies():
    m = Model("falcon_flies")
    m.ball((0, 0, 0), (0.42, 0.15, 0.14), "8b7458", "cloth", 8)
    m.ball((0.2, 0, 0.02), (0.14, 0.12, 0.12), "6e5a44", "cloth", 7)
    m.tube((0.26, 0, 0.01), (0.31, 0, -0.01), 0.022, "3a352e", "shell", 5, 0.004)
    m.box((-0.26, 0, 0), (0.2, 0.13, 0.015), "5e4c39", "cloth", 0)
    for side in (-1, 1):
        m.box((0.04, side * 0.2, 0.02), (0.2, 0.3, 0.018), "6e5a44", "cloth", 0)
        m.box((-0.02, side * 0.44, 0.035), (0.13, 0.26, 0.014), "8b7458", "cloth", 0)
        m.box((-0.06, side * 0.6, 0.045), (0.07, 0.12, 0.012), "3a352e", "cloth", 0)
    return m


def researcher():
    m = Model("researcher")
    person(m, 0, 0, 0, "e8663a", "2c3340", "d9a066", "e8663a", style="long")
    m.limb = LIMBS["head"]
    hoop(m, (0.03, 0, 0.7), 0.105, 0.03, "f3e6cf", "cloth", "x", 14, 6)
    return m


def research_sledge():
    """Pulled on two ropes. What is in the boxes is a secret of the ice."""
    m = Model("research_sledge")
    for side in (-1, 1):
        m.box((0, side * 0.22, 0.03), (1.0, 0.04, 0.04), OAK, "wood", 0.008)
        m.tube((0.48, side * 0.22, 0.03), (0.6, side * 0.22, 0.16), 0.022, OAK, "wood", 6)
        m.tube((0.6, side * 0.22, 0.16), (1.02, side * 0.06, 0.4), 0.012, DARK, "cloth", 5)
        for x in (-0.36, 0.3):
            m.box((x, side * 0.22, 0.09), (0.05, 0.05, 0.1), STEEL, "metal", 0.006)
    m.box((0, 0, 0.15), (0.9, 0.5, 0.04), OAK, "wood", 0.01)
    m.box((-0.2, 0, 0.32), (0.42, 0.4, 0.3), "2f8fa8", "shell", 0.03)
    m.box((0.22, 0, 0.27), (0.34, 0.36, 0.2), "f2b705", "shell", 0.03)
    m.tube((0.22, 0.08, 0.37), (0.22, 0.08, 0.72), 0.014, STEEL, "metal", 6)
    m.ball((0.22, 0.08, 0.74), (0.07, 0.07, 0.07), "8affc4", "lamp", 8)
    return m


def traveller():
    """The golden traveller of Meridian. The hand is free for whatever case it is today."""
    m = Model("traveller")
    for low, high, wide, color in ((0, 0.14, 1.3, NAVY), (0.14, 0.2, 1.22, GOLD), (0.2, 0.62, 1.05, "e8e2d4"), (0.62, 0.7, 1.14, GOLD)):
        m.box((0, 0, (low + high) / 2), (wide, wide, high - low), color, "shell", 0.02)
    lathe(m, [(0.2, 0.7), (0.17, 0.95), (0.23, 1.25), (0.2, 1.5), (0.07, 1.62)], GOLD, "shell", 12)
    m.ball((0, 0, 1.76), (0.26, 0.24, 0.28), GOLD, "shell", 10)
    m.tube((0, 0, 1.84), (0, 0, 1.86), 0.24, BRASS, "shell", 14)
    m.tube((0, 0, 1.85), (0, 0, 1.97), 0.14, BRASS, "shell", 12, 0.12)
    m.tube((0, 0.2, 1.46), (0.03, 0.34, 1.12), 0.06, GOLD, "shell", 8)
    m.tube((0, -0.2, 1.46), (0.36, -0.26, 1.74), 0.06, GOLD, "shell", 8)
    m.ball((0.38, -0.265, 1.76), (0.1, 0.1, 0.1), GOLD, "shell", 7)
    return m


def cases_of_the_day():
    """What the traveller holds. The grip is the middle of the model."""
    colors = ("d8343c", "2f7de1", "f2b705", "2fa36b", "ff7fb0")
    for index, color in enumerate(colors):
        m = Model(f"day_case_{index}")
        if index == 0:
            m.box((0, 0, -0.24), (0.46, 0.17, 0.34), color, "shell", 0.03, 2)
        elif index == 1:
            m.tube((0, -0.1, -0.24), (0, 0.1, -0.24), 0.21, color, "shell", 18)
        elif index == 2:
            m.box((0, 0, -0.27), (0.3, 0.2, 0.42), color, "shell", 0.05, 2)
        elif index == 3:
            m.box((0, 0, -0.2), (0.36, 0.14, 0.24), color, "shell", 0.02, 2)
            m.tube((-0.18, 0, -0.2), (-0.38, 0, -0.2), 0.05, color, "shell", 8, 0.1)
        else:
            m.ball((0, 0, -0.22), (0.46, 0.24, 0.32), color, "cloth", 12)
        for side in (-0.07, 0.07):
            m.tube((side, 0, -0.08), (side * 0.7, 0, 0), 0.012, STEEL, "metal", 5)
        m.tube((-0.05, 0, 0), (0.05, 0, 0), 0.016, DARK, "rubber", 6)
        yield m


def planets():
    """Arms of the orrery, one for each planet. Their hoops stay on the model in meridian_hall."""
    for index, (reach, size, color) in enumerate(((0.72, 0.16, "b98a68"), (0.98, 0.22, "2f55c8"), (1.24, 0.18, "c0392f"), (1.52, 0.36, "d9c08a"))):
        m = Model(f"planet_{index}")
        z = 1.3 + index * 0.1
        m.tube((0, 0, z), (reach, 0, z), 0.022, BRASS, "shell", 5)
        m.tube((reach, 0, z), (reach, 0, z + 0.26), 0.018, BRASS, "shell", 5)
        m.ball((reach, 0, z + 0.26 + size / 2), (size, size, size), color, "shell", 10)
        if index == 3:
            hoop(m, (reach, 0, 2.04), 0.3, 0.03, GOLD, "shell", "z", 18, 4, squash=0.4)
        yield m


def models():
    yield bird("goose", "f4efe4", "d8d2c4", "f08a2c", 1.25)
    yield bird("duckling", "f7d95a", "eac23a", "f08a2c", 0.35)
    for build in (flamingo_ring, cello_case, cat, husky_crate, husky_head, falcon_sits, falcon_flies, researcher, research_sledge, traveller):
        yield build()
    yield from cases_of_the_day()
    yield from planets()


if __name__ == "__main__":
    export("finds", list(models()))
