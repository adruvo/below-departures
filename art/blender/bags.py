"""The bags. Each kind has its own outline, so that it can be told from far above. The length is
a little less than in content/bags.json, that is the gap between two bags.

`<kind>` is the close model, `<kind>_far` the one for views of the whole airport.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from kit import DARK, STEEL, WHITE, YELLOW, Model, export, write_paints  # noqa: E402

TINT = "ffffff"
"""White cloth and shells take the color of the flight."""
PAINTS = [TINT]


def wheels(model, x, side, radius=0.03):
    for y in (-side, side):
        model.tube((x, y - 0.018, radius), (x, y + 0.018, radius), radius, DARK, "rubber", 8)


def cabin():
    m = Model("cabin", PAINTS)
    m.box((0, 0, 0.115), (0.46, 0.34, 0.17), TINT, "shell", 0.045, 3)
    for y in (-0.1, -0.035, 0.035, 0.1):
        m.box((0, y, 0.2), (0.36, 0.022, 0.014), TINT, "shell", 0.006)
    m.box((0, 0, 0.113), (0.466, 0.346, 0.014), DARK, "rubber", 0.004)
    m.tube((0.235, -0.075, 0.13), (0.27, -0.075, 0.13), 0.011, STEEL, "metal", 6)
    m.tube((0.235, 0.075, 0.13), (0.27, 0.075, 0.13), 0.011, STEEL, "metal", 6)
    m.box((0.272, 0, 0.13), (0.022, 0.19, 0.03), DARK, "rubber", 0.008)
    wheels(m, -0.21, 0.12)
    m.plate((-0.02, 0, 0.2125), (0.21, 0.21))
    return m


def trolley():
    m = Model("trolley", PAINTS)
    m.box((0, 0, 0.15), (0.6, 0.42, 0.24), TINT, "shell", 0.055, 3)
    for x in (-0.2, -0.12, 0.12, 0.2):
        m.box((x, 0, 0.27), (0.03, 0.36, 0.014), TINT, "shell", 0.006)
        for y in (-0.21, 0.21):
            m.box((x, y, 0.15), (0.03, 0.014, 0.17), TINT, "shell", 0.006)
    m.box((0, 0, 0.15), (0.606, 0.426, 0.016), STEEL, "metal", 0.004)
    m.box((0, -0.215, 0.17), (0.17, 0.03, 0.03), DARK, "rubber", 0.01)
    m.box((0.305, 0, 0.16), (0.03, 0.17, 0.04), DARK, "rubber", 0.01)
    wheels(m, -0.27, 0.15, 0.036)
    wheels(m, 0.24, 0.15, 0.036)
    m.plate((0, 0, 0.279), (0.2, 0.2))
    return m


def duffel():
    m = Model("duffel", PAINTS)
    m.tube((-0.36, 0, 0.17), (0.36, 0, 0.17), 0.165, TINT, "cloth", 14, bevel=0.05)
    for x in (-0.19, 0.19):
        m.tube((x - 0.022, 0, 0.17), (x + 0.022, 0, 0.17), 0.172, DARK, "strap", 14)
    m.box((0, 0, 0.334), (0.6, 0.02, 0.012), STEEL, "metal", 0.003)
    grip = [((x, y, z), 0) for x, y, z in ((-0.19, 0.03, 0.33), (-0.1, 0.05, 0.4), (0.1, 0.05, 0.4), (0.19, 0.03, 0.33))]
    for start, end in zip(grip, grip[1:]):
        m.tube(start[0], end[0], 0.015, DARK, "strap", 6)
    m.box((0.36, 0, 0.17), (0.02, 0.12, 0.05), DARK, "strap", 0.008)
    m.plate((0, 0, 0.352), (0.19, 0.19))
    return m


def box():
    m = Model("box", PAINTS)
    m.box((0, 0, 0.18), (0.58, 0.46, 0.35), "b98a55", "cloth", 0.012)
    m.box((0, 0, 0.3565), (0.585, 0.07, 0.004), "e3d2a4", "paint", 0)
    for x in (-0.2915, 0.2915):
        m.box((x, 0, 0.3), (0.004, 0.07, 0.11), "e3d2a4", "paint", 0)
    m.box((0, 0, 0.18), (0.075, 0.468, 0.358), TINT, "strap", 0.006)
    m.box((-0.18, -0.2315, 0.15), (0.12, 0.004, 0.12), DARK, "paint", 0)
    m.plate((-0.15, 0, 0.3615), (0.2, 0.2))
    m.box((0.17, 0.13, 0.358), (0.15, 0.1, 0.006), "e5484d", "paint", 0)
    return m


def instrument():
    m = Model("instrument", PAINTS)
    shape = [
        (-0.52, 0.12), (-0.5, 0.2), (-0.4, 0.27), (-0.26, 0.27), (-0.16, 0.2), (-0.08, 0.175),
        (0.0, 0.2), (0.08, 0.21), (0.16, 0.17), (0.22, 0.085), (0.4, 0.07), (0.5, 0.075), (0.53, 0.05),
    ]
    m.slab(shape + [(x, -y) for x, y in reversed(shape)], 0.03, 0.21, TINT, "shell", 0.03, 2)
    rim = [(x * 1.012, y * 1.03) for x, y in shape]
    m.slab(rim + [(x, -y) for x, y in reversed(rim)], 0.108, 0.13, STEEL, "metal")
    m.box((-0.05, -0.2, 0.12), (0.2, 0.05, 0.035), DARK, "rubber", 0.012)
    for x in (-0.4, 0.05, 0.42):
        for y in (-1, 1):
            m.box((x, y * (0.27 if x < 0 else 0.2 if x < 0.2 else 0.075), 0.12), (0.05, 0.02, 0.05), STEEL, "metal", 0.005)
    m.box((0.32, 0, 0.212), (0.26, 0.02, 0.008), DARK, "strap", 0.002)
    m.plate((-0.3, 0, 0.2115), (0.25, 0.25))
    return m


def pram():
    m = Model("pram", PAINTS)
    # The hood is folded back over the seat, the wheels stand out on both sides.
    m.box((-0.02, 0, 0.21), (0.52, 0.32, 0.1), TINT, "cloth", 0.04, 2)
    for step, height in enumerate((0.3, 0.33, 0.32)):
        x = -0.2 + step * 0.075
        m.tube((x, -0.15, 0.22), (x, 0.15, 0.22), height - 0.18, TINT, "cloth", 12, bevel=0.012)
    m.tube((-0.38, -0.2, 0.09), (0.36, -0.2, 0.16), 0.014, STEEL, "metal", 6)
    m.tube((-0.38, 0.2, 0.09), (0.36, 0.2, 0.16), 0.014, STEEL, "metal", 6)
    m.tube((0.36, -0.2, 0.16), (0.36, 0.2, 0.16), 0.02, DARK, "rubber", 8)
    for x, radius in ((-0.3, 0.1), (0.2, 0.08)):
        m.tube((x, -0.24, radius), (x, 0.24, radius), 0.012, STEEL, "metal", 6)
        for y in (-0.235, 0.235):
            m.tube((x, y - 0.02, radius), (x, y + 0.02, radius), radius, DARK, "rubber", 14)
            m.tube((x, y - 0.024, radius), (x, y + 0.024, radius), radius * 0.6, WHITE, "paint", 12)
    m.plate((0.13, 0, 0.2625), (0.2, 0.2))
    return m


def skis():
    m = Model("skis", PAINTS)
    body = [(-0.8, 0.075), (-0.76, 0.095), (0.62, 0.095), (0.74, 0.07), (0.8, 0.035)]
    m.slab(body + [(x, -y) for x, y in reversed(body)], 0.02, 0.15, TINT, "cloth", 0.03, 2)
    for x in (-0.5, -0.02, 0.46):
        m.box((x, 0, 0.085), (0.05, 0.2, 0.142), DARK, "strap", 0.01)
    m.tube((-0.36, -0.05, 0.165), (0.32, -0.05, 0.165), 0.014, DARK, "strap", 6)
    # Tips that look out of the bag.
    for y in (-0.03, 0.03):
        m.box((0.83, y, 0.1), (0.16, 0.036, 0.014), YELLOW, "paint", 0.004)
    m.plate((-0.26, 0, 0.1535), (0.17, 0.17))
    m.plate((0.22, 0, 0.1535), (0.17, 0.17))
    return m


def pet_crate():
    m = Model("pet_crate", PAINTS)
    m.box((0, 0, 0.09), (0.72, 0.46, 0.14), TINT, "shell", 0.03, 2)
    m.box((-0.05, 0, 0.36), (0.58, 0.44, 0.05), TINT, "shell", 0.02, 2)
    for x in (-0.32, -0.2, -0.08, 0.04, 0.16, 0.26):
        for y in (-0.2, 0.2):
            m.box((x, y, 0.25), (0.022, 0.022, 0.2), WHITE, "paint", 0.004)
    for y in (-0.13, -0.045, 0.045, 0.13):
        m.box((-0.33, y, 0.25), (0.022, 0.022, 0.2), WHITE, "paint", 0.004)
    m.box((-0.05, 0, 0.395), (0.26, 0.04, 0.03), DARK, "rubber", 0.01)
    # The goose: body inside, neck out in front, never impressed.
    m.ball((0.02, 0, 0.24), (0.4, 0.26, 0.22), "fbfaf5", "cloth", 12)
    m.tube((0.2, 0, 0.26), (0.31, 0, 0.5), 0.05, "fbfaf5", "cloth", 8, 0.036)
    m.ball((0.335, 0, 0.53), (0.13, 0.095, 0.1), "fbfaf5", "cloth", 10)
    m.tube((0.385, 0, 0.525), (0.48, 0, 0.505), 0.032, "f28a1c", "paint", 8, 0.012)
    for y in (-0.043, 0.043):
        m.ball((0.36, y, 0.55), (0.02, 0.014, 0.02), DARK, "glass", 6)
    m.plate((-0.22, 0, 0.3865), (0.16, 0.16))
    return m


def far(name, size, extra=()):
    """A few boxes with the same outline from above."""
    m = Model(f"{name}_far", PAINTS)
    m.box((0, 0, size[2] / 2 + 0.01), size, TINT, "shell", 0.03)
    for center, part, color, mat in extra:
        m.box(center, part, color, mat, 0)
    return m


def far_models():
    dark = "15171b"
    return [
        far("cabin", (0.46, 0.34, 0.19), [((0.26, 0, 0.12), (0.05, 0.19, 0.04), dark, "rubber")]),
        far("trolley", (0.6, 0.42, 0.26), [((0, 0, 0.15), (0.61, 0.43, 0.02), STEEL, "metal")]),
        far("duffel", (0.72, 0.31, 0.32), [((x, 0, 0.17), (0.045, 0.32, 0.33), dark, "strap") for x in (-0.19, 0.19)]),
        far_box(),
        far_outline(),
        far("pram", (0.5, 0.3, 0.3), [((x, y, 0.09), (0.18, 0.04, 0.18), dark, "rubber") for x in (-0.3, 0.2) for y in (-0.23, 0.23)]),
        far("skis", (1.6, 0.19, 0.13), [((x, 0, 0.08), (0.05, 0.2, 0.142), dark, "strap") for x in (-0.5, 0.46)]),
        far("pet_crate", (0.7, 0.45, 0.36), [((0.33, 0, 0.45), (0.12, 0.09, 0.2), "fbfaf5", "cloth"), ((0.42, 0, 0.51), (0.1, 0.05, 0.04), "f28a1c", "paint")]),
    ]


def far_box():
    m = Model("box_far", PAINTS)
    m.box((0, 0, 0.18), (0.58, 0.46, 0.35), "b98a55", "cloth", 0.012)
    m.box((0, 0, 0.18), (0.12, 0.47, 0.36), TINT, "strap", 0)
    return m


def far_outline():
    m = Model("instrument_far", PAINTS)
    m.slab([(-0.52, 0.15), (-0.36, 0.27), (-0.08, 0.175), (0.08, 0.21), (0.22, 0.08), (0.53, 0.06),
            (0.53, -0.06), (0.22, -0.08), (0.08, -0.21), (-0.08, -0.175), (-0.36, -0.27), (-0.52, -0.15)],
           0.02, 0.21, TINT, "shell")
    return m


if __name__ == "__main__":
    export("bags", [cabin(), trolley(), duffel(), box(), instrument(), pram(), skis(), pet_crate(), *far_models()])
    write_paints(PAINTS)
