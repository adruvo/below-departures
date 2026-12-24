"""The machine below an airport as steps: every floor lies lower and nearer than the one above, so
that all belts can be seen at once. Planes stand on the ground above them in the evening light.

blender -b --factory-startup --python store/scenes/terraces.py -- OUT.png WIDTHxHEIGHT VIEW [SAMPLES]

VIEW is one of the names in VIEWS.
"""

import random
import sys
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import stage  # noqa: E402

import airport  # noqa: E402
import machines  # noqa: E402
from kit import linear  # noqa: E402

STEP = 1.75
"""How much lower the next floor lies."""
DEPTH = 3.5
"""And how much nearer."""
ROWS = [0.55, 1.6, 2.65]
"""Belts on a floor, counted from its edge."""
ORANGE, BLUE, PINK, YELLOW = "ff6a2c", "2fa8ff", "ff4f9a", "ffc21f"

JETS = [(-7.6, 7.4, -62, ORANGE), (0.6, 8.2, -90, BLUE), (8.8, 7.4, -118, PINK)]


LOADS = [[0], [2, 1, 4], [3], [1], [5, 0, 7], [4], [6], [8, 3, 1], [2], [7], [0, 9, 5], [1], [3], [4, 6, 2], [0], [5], [7, 1, 8], [6]]
"""Flights on each belt, from the front of the highest floor down: one alone, some mixed."""


@dataclass
class View:
    floors: int
    half: int
    """Half the width of the floors."""
    eye: tuple
    towards: tuple
    lens: float = 50.0
    planes: list = field(default_factory=lambda: JETS)
    falling: tuple = ()
    """A suitcase that falls through the picture: where, how it is turned, how large."""
    blur: tuple = ()


TWO = [(-7.5, 7.5, -48, ORANGE), (7.7, 7.5, -132, BLUE)]
VIEWS = {
    # The ground takes the upper part: that is where the name stands, between two planes.
    "small": View(2, 13, (0.0, -15.6, 14.2), (0.0, 3.55, 0.5), 52, TWO),
    "header": View(3, 13, (0.0, -17.6, 16.4), (0.0, 2.7, 0.2), 50, TWO),
    "main": View(4, 15, (0.0, -20.0, 18.6), (0.0, 2.1, 0.0), 49, [(-8.3, 7.6, -50, ORANGE), (8.5, 7.6, -130, BLUE)]),
    "vertical": View(6, 11, (0.0, -25.0, 23.0), (0.0, 1.5, 0.0), 47, [(-4.3, 7.0, -60, ORANGE), (4.5, 7.0, -120, BLUE)]),
    "tall": View(7, 11, (0.0, -27.0, 25.0), (0.0, 1.6, 0.0), 44, [(-4.0, 7.0, -62, ORANGE), (4.2, 7.0, -118, BLUE)]),
    "hero": View(6, 40, (0.0, -34.0, 22.0), (0.0, 0.2, -0.9), 42, [(-24, 7.6, -52, PINK), (-11.5, 7.6, -68, YELLOW), (0.4, 7.6, -90, ORANGE), (12.0, 7.6, -112, BLUE), (24, 7.6, -128, PINK)]),
    # Other ideas, see concepts.py.
    "diagonal": View(4, 34, (-15.0, -27.0, 16.0), (0.8, 1.4, -0.8), 50, [(-6.4, 9.6, -40, ORANGE), (4.0, 8.4, -70, BLUE), (14.6, 7.4, -96, PINK)]),
    "falling": View(4, 26, (-3.0, -21.0, 14.5), (0.0, -0.6, -0.6), 40, JETS, ((0.5, -14.6, 9.5), (52, -24), 14, 2.3), (9.0, 1.4)),
}


def plane(x, y, turn, color):
    def tinted(mesh):
        for corner in mesh.color_attributes["Color"].data:
            if min(corner.color[:3]) > 0.999:
                corner.color = (*linear(color), 1)

    stage._mesh_of(("jet", color), airport.jet, tinted)
    stage.put(("jet", color), airport.jet, (x, y, 0.0), turn, 1.12)


def belt(y, z, half, flights, forward, full=0.985):
    """One belt across a floor. full: how much of it is covered with bags."""
    turn = 0 if forward else 180
    kind = random.choice(("belt", "fast_belt"))
    for x in range(-half, half + 1):
        stage.put((kind, "straight"), lambda: machines.straight(kind, machines.SPEEDS[kind]), (x, y, z), turn)
    x = -half + random.random()
    while x < half:
        name = random.choice(stage.KINDS)
        stage.bag((x, y, z + stage.BELT), random.choice(flights), name, turn + random.uniform(-4, 4), scale=1.1)
        gap = 0.03 if random.random() < full else random.uniform(0.5, 1.6)
        x += {"cabin": 0.72, "trolley": 0.86, "duffel": 0.98, "box": 0.84}.get(name, 1.2) + gap


def floor(number, half):
    z, y = -STEP * (number + 1), -DEPTH * number
    stage.block((0, y + DEPTH / 2, z - 0.15), (half * 2 + 6, DEPTH + 0.1, 0.3), "4a5364", 0.7, 0.02)
    stage.block((0, y - 0.03, z - 0.07), (half * 2 + 6, 0.08, 0.16), YELLOW, 0.5, 0, 0.35)
    # The wall below the floor above, with a line of lamps under its edge.
    stage.block((0, y + DEPTH + 0.1, z + STEP / 2), (half * 2 + 6, 0.2, STEP), "24565f", 0.75)
    for x in range(-half, half + 1, 4):
        stage.block((x, y + DEPTH - 0.02, z + STEP - 0.42), (1.7, 0.07, 0.09), "ffe2b0", 0.5, 0, 9.0)
        stage.light("AREA", (x, y + DEPTH - 0.2, z + STEP - 0.45), 16, "ffd9a0", (3.0, 0.3), (x, y + 1.0, z))
    for index, row in enumerate(ROWS):
        flights = LOADS[(number * len(ROWS) + index) % len(LOADS)]
        belt(y + row, z, half, flights, (number + index) % 2 == 0)


def ground():
    stage.block((0, DEPTH + 30.1, -0.16), (160, 60, 0.32), "4d5a78", 0.85, 0.02)
    stage.block((0, DEPTH + 0.12, 0.0), (160, 0.16, 0.05), YELLOW, 0.5, 0, 0.35)
    for x in range(-70, 71, 7):
        stage.block((x, DEPTH + 5.2, 0.012), (0.14, 7.0, 0.012), "ffc21f", 0.8)


def build(name):
    view = VIEWS[name]
    stage.reset(11)
    stage.sky("ffb070", "4a63a8", 0.7)
    stage.light("SUN", (0, 0, 20), 2.6, "ffcf9c", 4.0, (12, 10, -2))
    ground()
    for number in range(view.floors):
        floor(number, view.half)
    for place in view.planes:
        plane(*place)
    if view.falling:
        at, tilt, turn, scale = view.falling
        stage.bag(at, 0, "trolley", turn, tilt, scale)
    stage.light("AREA", (0, -24, 14), 2600, "fff0dc", (view.half * 2, 6), (0, -2, -2))
    stage.camera(view.eye, view.towards, view.lens, view.blur or None)


def main():
    out, size, view, *more = sys.argv[sys.argv.index("--") + 1:]
    build(view)
    stage.render(out, tuple(int(part) for part in size.split("x")), int(more[0]) if more else 96)


if __name__ == "__main__":
    main()
