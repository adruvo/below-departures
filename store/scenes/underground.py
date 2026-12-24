"""The airport cut open: planes in the evening light, and below the ground a machine of suitcases.

blender -b --factory-startup --python store/scenes/underground.py -- OUT.png WIDTHxHEIGHT VIEW [SAMPLES]

VIEW is one of the names in VIEWS: how many decks there are and where one looks from.
"""

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import stage  # noqa: E402

import airport  # noqa: E402
import machines  # noqa: E402
from kit import linear  # noqa: E402

DECK = 2.35
"""From one floor to the next."""
ROWS = [0.0, 1.05, 2.1, 3.15, 4.2]
"""Belts behind each other on a floor, counted from the cut."""
PLANES = {"orange": "ff6a2c", "blue": "2fa8ff", "pink": "ff4f9a", "yellow": "ffc21f"}

# decks, half the width, camera, target, lens, planes as (x, y, turn, color)
VIEWS = {
    "wide": (3, 19, (0.0, -34.0, 5.4), (0.0, 0, -1.3), 50, [(-7.6, 5.4, 28, "orange"), (7.8, 5.4, 152, "blue")]),
    "hero": (4, 27, (0.0, -30.0, 1.0), (0.0, 0, -2.6), 44, [(-16.5, 4.6, 62, "blue"), (0.4, 5.4, 88, "orange"), (16.5, 4.6, 118, "pink")]),
    "tall": (6, 11, (0.4, -30.0, 0.6), (0.0, 0, -4.6), 50, [(0.2, 4.4, 62, "orange")]),
    "square": (3, 8, (0.5, -17.0, 1.2), (0.0, 0, -1.7), 50, [(0.1, 4.4, 62, "orange")]),
}


def plane(x, y, turn, color):
    def tinted(mesh):
        paint = mesh.color_attributes["Color"].data
        for corner in paint:
            if min(corner.color[:3]) > 0.999:
                corner.color = (*linear(PLANES[color]), 1)

    stage._mesh_of(("jet", color), airport.jet, tinted)
    stage.put(("jet", color), airport.jet, (x, y, 0.0), turn, 1.12)


def belt(y, z, half, flight, forward):
    """One belt across the whole floor with bags close behind each other."""
    turn = 0 if forward else 180
    kind = random.choice(("belt", "fast_belt"))
    for x in range(-half, half + 1):
        stage.put((kind, "straight"), lambda: machines.straight(kind, machines.SPEEDS[kind]), (x, y, z), turn)
    x = -half + random.random()
    while x < half:
        name = random.choice(stage.KINDS)
        flights = flight if isinstance(flight, list) else [flight]
        stage.bag((x, y, z + stage.BELT), random.choice(flights), name, turn + random.uniform(-5, 5), scale=1.06)
        x += {"cabin": 0.72, "trolley": 0.92, "duffel": 0.98, "box": 0.86}.get(name, 1.2) + random.choice((0, 0, 0.05, 0.5))


def floor(number, half):
    z = -DECK * (number + 1)
    stage.block((0, 2.6, z - 0.09), (half * 2 + 4, 6.4, 0.18), "59616f", 0.7, 0.02)
    # The cut edge is yellow, like the edge of a platform.
    stage.block((0, -0.62, z - 0.09), (half * 2 + 4, 0.05, 0.19), "ffc21f", 0.5, 0, 0.25)
    for index, y in enumerate(ROWS):
        # One belt carries one flight, the one behind it another.
        flight = (number * 3 + index * 2 + 1) % len(stage.FLIGHTS)
        belt(y, z, half, flight if index != 1 else [flight, flight + 1, flight + 4], (number + index) % 2 == 0)
    for x in range(-half, half + 1, 6):
        stage.block((x + 3, 5.2, z + DECK / 2 - 0.1), (0.34, 0.34, DECK), "7c8493", 0.7, 0.03)
        stage.light("AREA", (x, 1.4, z + DECK - 0.32), 95, "ffe2b0", (4.6, 1.2), (x, 1.6, z))


def ground(decks, half):
    depth = DECK * decks
    stage.block((0, 6.0, -depth / 2), (half * 2 + 4, 0.2, depth + 1), "2e7f86", 0.75)
    stage.block((0, 15.0, -0.16), (120, 31.3, 0.32), "8c95a3", 0.85, 0.02)
    stage.block((0, -0.62, -0.15), (120, 0.06, 0.33), "ffc21f", 0.5, 0, 0.25)
    stage.block((0, 2, -depth - 1.7), (120, 8, 3.0), "231d22", 0.95)
    for side in (-1, 1):
        stage.block((side * (half + 32), 2, -depth / 2 - 0.4), (60, 6.2, depth), "33292d", 0.95)
    for x in range(-60, 60, 5):
        stage.block((x, 2.0, 0.005), (2.4, 0.09, 0.012), "f4f0e6", 0.8)


def fall(decks, half):
    """Where bags drop in from above and go down between the floors."""
    for number in range(decks - 1):
        x = (-0.55 if number % 2 else 0.42) * half
        stage.put("spiral", machines.spiral, (x, -0.1 + 1.0, -DECK * (number + 1)), 0, (1, 1, DECK / 2.6))


def build(view):
    decks, half, at, towards, lens, planes = VIEWS[view]
    stage.reset(11)
    stage.sky("ff9d5c", "3b5a9c", 0.55)
    stage.light("SUN", (0, 0, 20), 2.4, "ffc58a", 3.0, (9, 14, 4))
    ground(decks, half)
    for number in range(decks):
        floor(number, half)
    fall(decks, half)
    for place in planes:
        plane(*place)
    stage.light("AREA", (0, -9, -DECK * decks / 2), 900, "fff0dc", (half * 2, 4), (0, 3, -DECK * decks / 2))
    stage.camera(at, towards, lens)


def main():
    out, size, view, *more = sys.argv[sys.argv.index("--") + 1:]
    build(view)
    stage.render(out, tuple(int(part) for part in size.split("x")), int(more[0]) if more else 96)


if __name__ == "__main__":
    main()
