"""The machine below an airport as steps: every floor lies lower and nearer than the one above, so
that all belts can be seen at once. On every floor a mixed belt turns around, and a diverter leaves each of
two flights a belt of its own. Planes stand on the ground above in the evening light.

blender -b --factory-startup --python store/scenes/terraces.py -- OUT.png WIDTHxHEIGHT VIEW [SAMPLES]

VIEW is one of the names in VIEWS.
"""

import math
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
FRONT = 0.6
"""The nearest of the three belts of a floor, from its edge. One tile lies between them."""
ORANGE, BLUE, PINK, YELLOW = "ff6a2c", "2fa8ff", "ff4f9a", "ffc21f"

JETS = [(-7.6, 7.4, -62, ORANGE), (0.6, 8.2, -90, BLUE), (8.8, 7.4, -118, PINK)]


PAIRS = [(0, 2), (4, 1), (3, 5), (7, 6), (8, 0), (1, 2), (3, 4)]
"""The two flights of each floor, the upper floor first: the near belt after the turn, and the far one."""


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
    turns: tuple = (6.0,)
    """Where the belts of a floor turn around, one floor after the other."""
    lamps: float = 40.0


TWO = [(-7.5, 7.5, -48, ORANGE), (7.7, 7.5, -132, BLUE)]
VIEWS = {
    # The ground takes the upper part: that is where the name stands, between two planes.
    "small": View(1, 14, (0.0, -14.0, 18.4), (0.0, 2.95, 0.0), 58, [(-6.5, 7.3, -48, ORANGE), (6.7, 7.3, -132, BLUE)], turns=(5.2,), lamps=75.0),
    "header": View(3, 14, (0.0, -16.0, 19.4), (0.0, 1.9, 0.0), 48, TWO, turns=(5.9, -5.9)),
    "main": View(4, 16, (0.0, -18.4, 21.6), (0.0, 1.3, -0.4), 47, [(-8.3, 7.6, -50, ORANGE), (8.5, 7.6, -130, BLUE)], turns=(6.4, -6.4)),
    "vertical": View(6, 12, (0.0, -23.5, 25.0), (0.0, 0.7, -0.5), 46, [(-4.3, 7.0, -60, ORANGE), (4.5, 7.0, -120, BLUE)], turns=(4.0, -4.0)),
    "tall": View(7, 12, (0.0, -25.5, 27.0), (0.0, 0.8, -0.5), 43, [(-4.0, 7.0, -62, ORANGE), (4.2, 7.0, -118, BLUE)], turns=(3.6, -3.6)),
    "hero": View(6, 40, (0.0, -34.0, 24.0), (0.0, 0.2, -0.9), 42, [(-24, 7.6, -52, PINK), (-11.5, 7.6, -68, YELLOW), (0.4, 7.6, -90, ORANGE), (12.0, 7.6, -112, BLUE), (24, 7.6, -128, PINK)], turns=(9.0, -5.0, 3.0, -10.0)),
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


def way(corners):
    """Points on the middle of a belt along these corners, a tenth of a tile apart, round at each turn."""
    points = []
    for index, (x, y) in enumerate(corners[:-1]):
        to_x, to_y = corners[index + 1]
        size = math.hypot(to_x - x, to_y - y)
        dx, dy = (to_x - x) / size, (to_y - y) / size
        begin = 0.5 if index else 0.0
        end = size - (0.5 if index + 2 < len(corners) else 0.0)
        points += [(x + dx * at / 10, y + dy * at / 10) for at in range(round(begin * 10), round(end * 10))]
        if index + 2 < len(corners):
            on_x, on_y = corners[index + 2]
            turn = math.hypot(on_x - to_x, on_y - to_y)
            ex, ey = (on_x - to_x) / turn, (on_y - to_y) / turn
            for step in range(8):
                angle = math.pi / 2 * step / 8
                back, on = 0.5 * (1 - math.sin(angle)), 0.5 * (1 - math.cos(angle))
                points.append((to_x - dx * back + ex * on, to_y - dy * back + ey * on))
    return points


def heading(points, index):
    here, there = points[max(index - 2, 0)], points[min(index + 2, len(points) - 1)]
    return math.degrees(math.atan2(there[1] - here[1], there[0] - here[0]))


def load(corners, z, flights, full=0.985):
    """Bags one behind the other along a belt. full: how much of it is covered."""
    points = way(corners)
    at = random.random() * 0.5
    while round(at * 10) < len(points):
        name = random.choice(stage.KINDS)
        index = round(at * 10)
        stage.bag((*points[index], z + stage.BELT), random.choice(flights), name, heading(points, index) + random.uniform(-4, 4), scale=1.12)
        gap = 0.03 if random.random() < full else random.uniform(0.5, 1.6)
        at += {"cabin": 0.74, "trolley": 0.88, "duffel": 1.0, "box": 0.86}.get(name, 1.24) + gap


def straight(x, y, z, turn):
    stage.put("belt", lambda: machines.straight("fast_belt", 2), (x, y, z), turn)


def sorter(z, y, start, end, flights):
    """A mixed belt runs from `start` to `end` in front, turns around, and a diverter there gives the near
    flight a belt back; the far one goes on to the next."""
    on = 1 if end > start else -1
    out, back = (0, 180) if on > 0 else (180, 0)
    near, middle, far = y, y + 1, y + 2
    for step in range(int(abs(end - start))):
        x = start + on * step
        straight(x, near, z, out)
        straight(x, middle, z, back)
        straight(x, far, z, back)
    # Both corners bend to the left, or to the right, seen in the direction of the bags.
    side = (1, on, 1)
    stage.put("corner", lambda: machines.curve("fast_belt", 2), (end, near, z), 90, side)
    stage.put("corner", lambda: machines.curve("fast_belt", 2), (end, far, z), back, side)
    stage.put("diverter", machines.diverter, (end, middle, z), 90, side)
    load([(start, near), (end, near), (end, far)][:2] + [(end, middle - 0.35)], z, flights)
    load([(end, middle + 0.75), (end, far), (start, far)], z, flights[1:])
    load([(end - on * 0.95, middle), (start, middle)], z, flights[:1])


def floor(number, view):
    half, turn = view.half, view.turns[number % len(view.turns)]
    z, y = -STEP * (number + 1), -DEPTH * number
    stage.block((0, y + DEPTH / 2, z - 0.15), (half * 2 + 6, DEPTH + 0.1, 0.3), "4a5364", 0.7, 0.02)
    stage.block((0, y - 0.03, z - 0.07), (half * 2 + 6, 0.08, 0.16), YELLOW, 0.5, 0, 0.35)
    # The wall below the floor above, with a line of lamps under its edge.
    stage.block((0, y + DEPTH + 0.1, z + STEP / 2), (half * 2 + 6, 0.2, STEP), "24565f", 0.75)
    for x in range(-half, half + 1, 4):
        stage.block((x, y + DEPTH - 0.02, z + STEP - 0.42), (1.7, 0.07, 0.09), "ffe2b0", 0.5, 0, 9.0)
        stage.light("AREA", (x, y + DEPTH - 0.2, z + STEP - 0.45), view.lamps, "ffeed8", (3.0, 0.3), (x, y + 0.6, z))
    flights = PAIRS[number % len(PAIRS)]
    # Two machines back to back, so that no floor is empty beside the turn.
    way_out = 1 if turn > 0 else -1
    sorter(z, y + FRONT, -way_out * half, turn, flights)
    sorter(z, y + FRONT, way_out * half, turn + way_out * 2, PAIRS[(number + 3) % len(PAIRS)])


def ground():
    stage.block((0, DEPTH + 30.1, -0.16), (160, 60, 0.32), "4d5a78", 0.85, 0.02)
    stage.block((0, DEPTH + 0.12, 0.0), (160, 0.16, 0.05), YELLOW, 0.5, 0, 0.35)
    for x in range(-70, 71, 7):
        stage.block((x, DEPTH + 5.2, 0.012), (0.14, 7.0, 0.012), "ffc21f", 0.8)


def build(name):
    view = VIEWS[name]
    stage.reset(11)
    stage.sky("ffb070", "4a63a8", 0.7)
    stage.light("SUN", (0, 0, 20), 1.5, "ffcf9c", 4.0, (12, 10, -2))
    ground()
    for number in range(view.floors):
        floor(number, view)
    for place in view.planes:
        plane(*place)
    if view.falling:
        at, tilt, turn, scale = view.falling
        stage.bag(at, 0, "trolley", turn, tilt, scale)
    stage.light("AREA", (0, -24, 14), 3400, "fff0dc", (view.half * 2, 6), (0, -2, -2))
    stage.camera(view.eye, view.towards, view.lens, view.blur or None)


def main():
    out, size, view, *more = sys.argv[sys.argv.index("--") + 1:]
    build(view)
    stage.render(out, tuple(int(part) for part in size.split("x")), int(more[0]) if more else 96)


if __name__ == "__main__":
    main()
