"""A picture for every achievement: things from the game on a round stage.

blender -b --factory-startup --python store/scenes/badges.py -- FOLDER [ACH_NAME ...]

Writes FOLDER/<name>.png, 512x512. store/make.py adds the frame and the locked version.
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import stage  # noqa: E402

import airport  # noqa: E402
import alpine  # noqa: E402
import aurora  # noqa: E402
import bpy  # noqa: E402
import costa  # noqa: E402
import dune  # noqa: E402
import express  # noqa: E402
import fogmoor  # noqa: E402
import harbour  # noqa: E402
import lighthouse  # noqa: E402
import machines  # noqa: E402
import meridian  # noqa: E402
import tower  # noqa: E402
import works  # noqa: E402
from kit import linear  # noqa: E402
from mathutils import Vector  # noqa: E402

NAVY, TEAL, PLUM, RUST, SAND, MOSS = "2c3a5c", "1f6f73", "5b3a6e", "b4522b", "c98f45", "4c6b38"
GOLD, SILVER = "ffbe2e", "d7dde6"


def bag(kind, flight, x=0.0, y=0.0, turn=0.0, z=0.0, tilt=(0.0, 0.0), scale=1.0):
    return lambda: stage.bag((x, y, z), flight, kind, turn, tilt, scale)


def thing(build, x=0.0, y=0.0, turn=0.0, z=0.0, scale=1.0, tint=None, tilt=(0.0, 0.0)):
    """A model of the game. Its white parts take the color `tint`."""
    key = (getattr(build, "__name__", str(id(build))), tint)

    def paint(mesh):
        for corner in mesh.color_attributes["Color"].data:
            if tint and min(corner.color[:3]) > 0.999:
                corner.color = (*linear(tint), 1)

    def place():
        stage._mesh_of(key, build, paint)
        stage.put(key, build, (x, y, z), turn, scale, tilt)

    return place


def belt(kind, start, end, y=0.0):
    build = lambda: machines.straight(kind, machines.SPEEDS[kind])  # noqa: E731
    build.__name__ = kind
    return [thing(build, x, y) for x in range(start, end + 1)]


def cups(color, *spots):
    return [part for x, y in spots for part in (thing(airport.pedestal, x, y), thing(airport.cup, x, y, 30, tint=color))]


def pile(rows):
    """Bags on top of each other."""
    result, number = [], 0
    for level, wide in enumerate(rows):
        for index in range(wide):
            x = (index - (wide - 1) / 2) * 0.78
            result.append(bag("trolley" if (index + level) % 2 else "cabin", number, x, 0, 90 + (number * 37) % 20 - 10, level * 0.42))
            number += 1
    return result


def named(name, build):
    build.__name__ = name
    return build


LIGHTHOUSE = named("lighthouse", lambda: lighthouse.lighthouse("lighthouse", "6d6a66", ("b8402f", harbour.LIME)))
PICKET = named("picket", lambda: airport.picket("picket", "31456b", "eeeae0", "e5484d"))

LOOP = [
    part
    for number, (x, y) in enumerate(((0, 0), (1, 0), (1, 1), (0, 1)))
    for part in (
        thing(machines.track_curve, x, y, number * 90),
        bag("trolley" if number % 2 else "cabin", number, x + (0.15 if x == 0 else -0.15), y + (0.15 if y == 0 else -0.15), number * 90 - 45, 0.5),
    )
]
BADGES = {
    "ACH_FIRST_DAY": (TEAL, [bag("trolley", 0, turn=28)]),
    "ACH_CLEAN_DAY": (NAVY, [*belt("belt", -1, 1), bag("cabin", 4, -0.9, 0, 0, 0.5), bag("trolley", 4, 0, 0, 0, 0.5), bag("cabin", 4, 0.9, 0, 0, 0.5)]),
    "ACH_FOUND_IT": (PLUM, [thing(machines.lost_found, turn=20)]),
    "ACH_PUDDLETON": (MOSS, [thing(airport.prop, turn=-50, tint="ff6a2c")]),
    "ACH_SECURITY": (NAVY, [thing(alpine.gondola, turn=30)]),
    "ACH_HIGH_SEASON": ("1d8fa0", [thing(costa.parasol, 0, 0), thing(costa.deckchair, 0.9, -0.5, 30), bag("cabin", 1, -0.8, -0.7, 20)]),
    "ACH_TWO_FLOORS": ("2f4f63", [thing(LIGHTHOUSE)]),
    "ACH_FOG": ("6d5a86", [thing(fogmoor.radar, turn=20)]),
    "ACH_CONNECTIONS": (SAND, [thing(named("camel", lambda: dune.camel("camel", False)), turn=-120)]),
    "ACH_COLD": ("22506e", [thing(aurora.huskies, turn=-60)]),
    "ACH_MERIDIAN": ("27408f", [thing(meridian.globe, turn=20)]),
    "ACH_HOMECOMING": (RUST, [thing(airport.jumbo, turn=-52, tint="ffc21f")]),
    "ACH_STAR": (TEAL, [thing(airport.hangar, turn=-60)]),
    "ACH_GOLD_ON_TIME": (NAVY, [*cups(GOLD, (0, 0)), thing(airport.jet, 0.95, -0.7, -50, scale=0.22, tint="ff6a2c")]),
    "ACH_GOLD_COMPACT": (PLUM, [*cups(GOLD, (0, 0)), bag("cabin", 4, 0.75, -0.6, 25)]),
    "ACH_GOLD_ENERGY": (MOSS, [*cups(GOLD, (0, 0)), thing(airport.hanging_lamp, 0.85, -0.2, z=1.7)]),
    "ACH_SILVER_SET": (RUST, cups(SILVER, (-0.85, 0), (0, 0.4), (0.85, 0))),
    "ACH_EIGHT_GOLD": ("27408f", cups(GOLD, (-1.3, 0.5), (-0.45, 0.9), (0.45, 0.9), (1.3, 0.5), (-0.9, -0.3), (0, -0.1), (0.9, -0.3), (0, -0.9))),
    "ACH_TROUBLE": ("7a2f35", [thing(airport.barrier, turn=-65), thing(airport.cone, 0.8, -0.8), thing(airport.cone, -0.7, -0.9)]),
    "ACH_GATE_CHANGE": (NAVY, [thing(airport.gate_notice, z=1.0, tint="ff6a2c")]),
    "ACH_STRIKE": (RUST, [thing(PICKET, -0.5, 0.2, -80), thing(PICKET, 0.1, -0.2, -90), thing(PICKET, 0.7, 0.2, -100)]),
    "ACH_GOOSE": (MOSS, [bag("pet_crate", 0, turn=-40)]),
    "ACH_CELLO": (PLUM, [bag("instrument", 6, turn=35)]),
    "ACH_POUCH": (NAVY, [bag("pouch", 1, turn=30)]),
    "ACH_EXPRESS": (RUST, [*belt("express_belt", -1, 1), bag("trolley", 2, 0.1, 0, 0, 0.5)]),
    "ACH_THOUSAND": (TEAL, pile([3, 2, 1])),
    "ACH_TEN_THOUSAND": ("27408f", pile([5, 4, 3, 2, 1])),
    "ACH_CARRIED": (SAND, [thing(airport.tug, 1.0, 0, 0), thing(airport.cart, -0.4, 0, 0), bag("trolley", 3, -0.45, 0, 0, 0.45)]),
    "ACH_TOWER": (NAVY, [thing(tower.tower, turn=30)]),
    "ACH_CART": (TEAL, [thing(express.cart_car, turn=25)]),
    "ACH_LOOP": (PLUM, LOOP),
    "ACH_FUSE": ("1b1d26", [thing(aurora.generator, turn=25)]),
    "ACH_BEAUTY": (MOSS, [thing(works.duck_pond, turn=15)]),
    "ACH_DAILY": (RUST, [thing(airport.tower, turn=20)]),
    "ACH_VISIT": ("1d8fa0", [thing(airport.stairs, 0.3, 0.2, 40), thing(airport.player, -0.6, -0.8, -90)]),
}


def corners():
    """The box round everything on the stage."""
    points = [thing.matrix_world @ Vector(corner) for thing in bpy.context.scene.objects if thing.type == "MESH" for corner in thing.bound_box]
    low = Vector(min(point[axis] for point in points) for axis in range(3))
    high = Vector(max(point[axis] for point in points) for axis in range(3))
    return points, low, high


def shoot(name, folder):
    ground, parts = BADGES[name]
    stage.reset(5)
    for part in parts:
        part()
    bpy.context.view_layer.update()
    points, low, high = corners()
    middle = (low + high) / 2
    towards = Vector((0.30, -1.0, 0.62)).normalized()
    side = Vector((-towards.y, towards.x, 0)).normalized()
    top = towards.cross(side)
    reach = max(max(abs((point - middle).dot(side)), abs((point - middle).dot(top))) for point in points)
    away = reach * 1.04 / math.tan(math.radians(14))
    size = reach
    stage.block((middle.x, middle.y, low.z - size * 0.5), (size * 60, size * 60, size), ground, 0.8)
    stage.sky("ffffff", "9fb4d8", 0.55)
    stage.light("SUN", (0, 0, 10), 3.4, "ffe6c4", 8.0, (6, 8, -9))
    stage.light("AREA", middle + Vector((-size * 3, -size * 2, size * 2.4)), 60 * size * size, "ffd0a0", size * 2, middle)
    # 14 degrees to every side.
    stage.camera(middle + towards * (away + reach), middle, 36 / (2 * math.tan(math.radians(14))))
    stage.render(str(Path(folder) / f"{name}.png"), (512, 512), 64)


def main():
    folder, *names = sys.argv[sys.argv.index("--") + 1:]
    for name in names or BADGES:
        shoot(name, folder)


if __name__ == "__main__":
    main()
