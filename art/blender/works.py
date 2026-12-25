"""Landmarks: what money buys because it is lovely. They stand in the departures hall upstairs or on the
apron, never in the machine hall, so they may wear more color than what is below.

x runs from west to east, y to the north, away from the camera. `carousel_ride` turns around its middle.
"""

import math
import random
import sys
from pathlib import Path

import bmesh
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import costa  # noqa: E402
from belting import BRASS, SHELL  # noqa: E402
from craft import cloth, lathe  # noqa: E402
from forms import facets, hoop, insert, rock, rod, triangles, turned  # noqa: E402
from kit import DARK, GRAPHITE, STEEL, WHITE, Model, export  # noqa: E402
from shapes import arrow  # noqa: E402

BULB = "ffd994"
STONE = ("a9a59a", "bdb8ab", "938f86", "c9c3b4")
LEAF, LEAF_DARK, REED = "6fa04c", "4b7d3d", "8a9c4a"
WOOD, WOOD_DARK, PALE_WOOD = "b07a45", "7d5330", "d3a870"
SKIN = ("e8b48c", "b67c50", "f0c8a4", "7d4f31")


def somebody(jacket, trousers, skin, hair, vest=None):
    """Like `person` in machines.py with a third of the sides: they come in crowds and stay small."""
    m = Model("somebody")
    for side in (-0.055, 0.055):
        m.box((0, side, 0.17), (0.1, 0.085, 0.32), trousers, "cloth", 0)
        m.box((0.02, side, 0.025), (0.15, 0.09, 0.05), DARK, "rubber", 0)
    m.ball((0, 0, 0.44), (0.2, 0.28, 0.36), jacket, "cloth", 9)
    if vest:
        m.ball((0, 0, 0.45), (0.215, 0.295, 0.27), vest, "cloth", 9)
    for side in (-0.15, 0.15):
        m.tube((0, side * 0.9, 0.55), (0.07, side * 1.1, 0.33), 0.036, jacket, "cloth", 5)
        m.ball((0.075, side * 1.1, 0.31), (0.07, 0.07, 0.07), skin, "cloth", 5)
    m.ball((0, 0, 0.7), (0.2, 0.2, 0.21), skin, "cloth", 9)
    m.ball((-0.015, 0, 0.735), (0.212, 0.212, 0.18), hair, "cloth", 9)
    return m


def figure(m, x, y, z, turn, jacket, trousers="2c3340", skin=0, hair="4a2f22", tilt=0.0, roll=0.0, size=1.0, hat=None, vest=None, scarf=None):
    """Somebody who enjoys the place. `tilt` leans forward."""
    one = somebody(jacket, trousers, SKIN[skin], hair, vest)
    if hat:
        one.ball((-0.01, 0, 0.765), (0.225, 0.225, 0.15), hat, "cloth", 8)
        one.ball((-0.02, 0, 0.86), (0.08, 0.08, 0.08), WHITE, "cloth", 5)
    if scarf:
        hoop(one, (0, 0, 0.6), 0.085, 0.035, scarf, "cloth", "z", 8, 4)
        for step in range(3):
            one.tube((-0.08 - step * 0.12, 0.03, 0.6 + 0.03 * (step % 2)), (-0.2 - step * 0.12, 0.03, 0.6 + 0.03 * ((step + 1) % 2)), 0.032, scarf, "cloth", 4)
    insert(m, one, x, y, z, turn, tilt, roll, size)


def outline(wide, deep, count, power=2.0, wobble=0.0, seed=1):
    """A closed line around the middle, rounder or squarer, a little uneven."""
    rng = random.Random(seed)
    waves = [(rng.uniform(0, math.tau), step) for step in (2, 3, 5)]
    points = []
    for step in range(count):
        a = math.tau * step / count
        c, s = math.cos(a), math.sin(a)
        reach = (abs(c) ** power + abs(s) ** power) ** (-1 / power)
        reach *= 1 + sum(wobble * math.sin(a * times + shift) / times**0.5 for shift, times in waves)
        points.append((c * reach * wide, s * reach * deep))
    return points


def shrunk(points, by):
    """The same line, `by` further inside."""
    result = []
    for x, y in points:
        far = math.hypot(x, y)
        result.append((x * (far - by) / far, y * (far - by) / far))
    return result


def string_of_lights(m, start, end, sag, count, colors=(BULB,), bulb=0.075, shift=0):
    """A wire that hangs through, with a bulb every now and then."""
    spots = []
    for step in range(count + 1):
        share = step / count
        point = Vector(start).lerp(Vector(end), share)
        point.z -= sag * 4 * share * (1 - share)
        spots.append(point)
    for one, two in zip(spots, spots[1:]):
        m.tube(one, two, 0.012, "3a3a3a", "rubber", 3)
    for step, spot in enumerate(spots[1:-1]):
        m.ball((spot.x, spot.y, spot.z - bulb * 0.6), (bulb, bulb, bulb * 1.25), colors[(step + shift) % len(colors)], "lamp", 5)


# Puddleton Regional: ducks


def duck(m, x, y, z, turn, body="f4efe2", head="f4efe2", wing="dcd4c2", size=1.0, beak="f0932b", collar=None):
    one = Model("duck")
    one.ball((0, 0, 0.11), (0.5, 0.31, 0.27), body, "cloth", 10)
    one.tube((-0.17, 0, 0.14), (-0.33, 0, 0.27), 0.085, body, "cloth", 8, 0.015)
    for side in (-1, 1):
        one.ball((-0.04, side * 0.135, 0.15), (0.32, 0.075, 0.17), wing, "cloth", 7)
    one.tube((0.15, 0, 0.14), (0.21, 0, 0.36), 0.085, collar or body, "cloth", 8, 0.07)
    one.ball((0.225, 0, 0.4), (0.21, 0.18, 0.18), head, "cloth", 8)
    one.box((0.35, 0, 0.375), (0.13, 0.1, 0.035), beak, "paint", 0)
    for side in (-1, 1):
        one.ball((0.275, side * 0.075, 0.43), (0.03, 0.03, 0.035), DARK, "shell", 5)
    insert(m, one, x, y, z, turn, size=size)


def ripple(m, x, y, z, radius):
    hoop(m, (x, y, z), radius, 0.014, "c6e6e4", "glass", "z", 18, 3, squash=0.4)


def lily(m, x, y, z, radius, turn, flower=None):
    rim = [(math.cos(math.radians(turn + 24 + a * 312 / 11)) * radius, math.sin(math.radians(turn + 24 + a * 312 / 11)) * radius) for a in range(12)]
    m.at(x, y, z)
    m.slab([(0, 0)] + rim, 0.0, 0.022, LEAF if radius > 0.17 else "82b25a", "cloth")
    if flower:
        for ring, (count, reach, high, wide) in enumerate(((6, 0.085, 0.045, 0.11), (4, 0.045, 0.085, 0.09))):
            for step in range(count):
                a = math.tau * step / count + ring
                m.ball((math.cos(a) * reach, math.sin(a) * reach, high), (wide, wide, 0.07), flower, "cloth", 5)
        m.ball((0, 0, 0.11), (0.06, 0.06, 0.05), "ffd35c", "cloth", 5)
    m.at()


def reeds(m, x, y, count, reach, rng, high=1.0):
    for step in range(count):
        a, far = rng.uniform(0, math.tau), reach * math.sqrt(rng.random())
        px, py = x + math.cos(a) * far, y + math.sin(a) * far * 0.7
        lean, up = rng.uniform(-0.12, 0.12), high * rng.uniform(0.7, 1.15)
        if step % 3 == 0:
            m.tube((px, py, 0.1), (px + lean, py, up), 0.014, REED, "cloth", 4)
            m.tube((px + lean, py, up - 0.02), (px + lean * 1.2, py, up + 0.22), 0.042, "7a4c2a", "cloth", 7)
            m.tube((px + lean * 1.2, py, up + 0.2), (px + lean * 1.25, py, up + 0.33), 0.01, REED, "cloth", 3)
        else:
            turn = rng.uniform(0, math.pi)
            wx, wy = math.cos(turn) * 0.035, math.sin(turn) * 0.035
            base, middle, tip = Vector((px, py, 0.1)), Vector((px + lean, py, up * 0.6)), Vector((px + lean * 3.2, py + lean, up * 0.95))
            side = Vector((wx, wy, 0))
            color = LEAF_DARK if step % 2 else REED
            for flip in (False, True):
                sides = [[base - side, base + side, middle + side, middle - side], [middle - side, middle + side, tip]]
                facets(m, [face[::-1] if flip else face for face in sides], color, "cloth")


def willow(m, x, y, rng):
    """It leans over the water and its twigs hang down to it."""
    trunk = [(x, y, 0.1), (x + 0.06, y, 0.75), (x + 0.22, y - 0.05, 1.35), (x + 0.34, y - 0.1, 1.8)]
    for (start, end), (thick, thin) in zip(zip(trunk, trunk[1:]), ((0.2, 0.15), (0.15, 0.12), (0.12, 0.09))):
        m.tube(start, end, thick, WOOD_DARK, "wood", 9, thin)
    top = Vector(trunk[-1])
    m.ball((top.x, top.y, top.z + 0.2), (1.25, 1.15, 0.72), "6b9845", "cloth", 10)
    for ring, (count, reach, low) in enumerate(((19, 0.92, 0.6), (15, 0.66, 1.0), (9, 0.4, 1.5))):
        for step in range(count):
            a = math.tau * (step + 0.5 * ring) / count + rng.uniform(-0.1, 0.1)
            down = low + rng.uniform(-0.12, 0.35)
            cx, cy = math.cos(a), math.sin(a)
            wide = Vector((-cy, cx, 0)) * (0.12 + ring * 0.02)
            # No two twigs are alike, or the tree looks like an umbrella.
            far, lift = rng.uniform(0.82, 1.1), rng.uniform(-0.1, 0.1)
            peak = top + Vector((cx * 0.08, cy * 0.08, 0.6 + ring * 0.04))
            high = top + Vector((cx * reach * far * 0.66, cy * reach * far * 0.62, 0.46 + ring * 0.07 + lift))
            bend = top + Vector((cx * reach * far, cy * reach * far * 0.92, ring * 0.1 + lift))
            end = Vector((top.x + cx * reach * far * 1.06, top.y + cy * reach * far * 0.98, down))
            color = ("7da84f", "6b9845", "94bd62")[(step + ring) % 3]
            sides = [[peak, high + wide, high - wide], [high - wide, high + wide, bend + wide, bend - wide], [bend - wide, bend + wide, end]]
            for flip in (False, True):
                facets(m, [face[::-1] if flip else face for face in sides], color, "cloth")


def footbridge(m, x, deep, high):
    """Planks over an arch, a rail on both sides. It leads along y."""
    count = 15

    def spot(share):
        return Vector((x, -deep / 2 + deep * share, 0.14 + high * math.sin(math.pi * share)))

    for step in range(count):
        share = (step + 0.5) / count
        slope = math.degrees(math.atan2(high * math.pi * math.cos(math.pi * share), deep))
        at = spot(share)
        m.at(at.x, at.y, at.z, 0, 0, slope)
        m.box((0, 0, 0), (0.78, deep / count * 1.02, 0.05), PALE_WOOD if step % 2 else "c4935a", "wood", 0)
        m.at()
    for side in (-0.36, 0.36):
        aside = Vector((side, 0, 0))
        for step in range(8):
            m.tube(spot(step / 8) + aside - Vector((0, 0, 0.05)), spot((step + 1) / 8) + aside - Vector((0, 0, 0.05)), 0.045, WOOD_DARK, "wood", 5)
            rail = Vector((0, 0, 0.42))
            m.tube(spot(step / 8) + aside + rail, spot((step + 1) / 8) + aside + rail, 0.032, "b5432f", "paint", 6)
        for step in range(5):
            foot = spot(step / 4) + aside
            m.box((foot.x, foot.y, foot.z + 0.2), (0.06, 0.06, 0.5), "b5432f", "paint", 0)
            m.ball((foot.x, foot.y, foot.z + 0.49), (0.1, 0.1, 0.1), "f3e3c0", "paint", 7)


def garden_lamp(m, x, y, high=1.25):
    m.tube((x, y, 0.08), (x, y, high), 0.028, "2f3b36", "metal", 7)
    m.tube((x, y, 0.08), (x, y, 0.2), 0.07, "2f3b36", "metal", 8, 0.04)
    m.tube((x, y, high), (x, y, high + 0.2), 0.075, BULB, "lamp", 8, 0.1)
    m.tube((x, y, high + 0.2), (x, y, high + 0.3), 0.14, "2f3b36", "metal", 8, 0.02)


def park_bench(m, x, y, z, turn):
    """Looks along +x before it is turned."""
    one = Model("seat")
    for step in range(3):
        one.box((-0.1 + step * 0.13, 0, 0.36), (0.11, 1.3, 0.04), WOOD, "wood", 0.01)
    for step in range(2):
        one.at(-0.2 - step * 0.03, 0, 0.5 + step * 0.15, 0, -12)
        one.box((0, 0, 0), (0.035, 1.3, 0.11), WOOD, "wood", 0.01)
    one.at()
    for side in (-0.55, 0.55):
        rod(one, [(0.17, side, 0), (0.14, side, 0.33), (-0.16, side, 0.33), (-0.25, side, 0.72)], 0.024, "2f3b36", "metal", 5)
        one.tube((-0.14, side, 0.33), (-0.2, side, 0), 0.024, "2f3b36", "metal", 5)
    insert(m, one, x, y, z, turn)


def duck_pond():
    """A piece of the park outside that was allowed in. The ducks came by themselves."""
    m = Model("duck_pond")
    rng = random.Random(4)
    lawn = outline(2.86, 1.86, 44, 3.4, 0.012, 3)
    m.slab(lawn, 0.0, 0.1, "8d877b", "cloth", 0.03)
    m.slab(shrunk(lawn, 0.1), 0.1, 0.15, "6d9a48", "cloth", 0.02)
    shore = [(x + 0.1, y - 0.1) for x, y in outline(2.0, 1.22, 40, 2.3, 0.05, 8)]
    m.slab(shore, 0.12, 0.17, "4b7f86", "glass")
    for index, by in enumerate((0.0, 0.3, 0.62)):
        inner = shrunk(shore, by)
        m.face([(x, y, 0.176 + index * 0.004) for x, y in inner], ("7fc2bd", "58a6ad", "3f8d9c")[index], "glass")
    for index, (x, y) in enumerate(shore):
        if abs(x - 1.05) < 0.5:
            # The bridge.
            continue
        far = 1 + 0.13 / math.hypot(x, y)
        size = rng.uniform(0.27, 0.42)
        rock(m, (x * far, y * far, 0.08), (size, size * 0.85, rng.uniform(0.17, 0.27)), STONE[index % 4], "cloth", rng, 6, 2, 0.0, 0.55)
    footbridge(m, 1.05, 3.1, 0.52)
    willow(m, -2.05, 1.05, rng)
    reeds(m, 2.3, 0.92, 26, 0.36, rng, 0.95)
    reeds(m, -1.75, -1.2, 18, 0.26, rng, 0.62)
    for x, y, radius, turn, flower in (
        (-0.95, 0.62, 0.25, 40, "f2a3bd"), (-0.55, 0.86, 0.17, 160, None), (-0.4, 0.45, 0.21, 250, "fbf6ec"), (1.72, -0.5, 0.23, 120, "f2a3bd"),
        (1.98, -0.12, 0.16, 20, None), (-1.45, -0.42, 0.19, 300, "fbf6ec"), (-1.62, -0.05, 0.15, 70, None), (0.2, 0.92, 0.18, 200, None),
    ):
        lily(m, x, y, 0.188, radius, turn, flower)
    # Mother in front, the small ones behind her in a row, father on his own.
    duck(m, -0.95, -0.58, 0.16, 188, size=1.05)
    for step in range(4):
        duck(m, -0.5 + step * 0.3, -0.6 + 0.08 * math.sin(step * 2.0), 0.165, 184, "f6d25a", "f6d25a", "eec244", 0.56)
    duck(m, 0.12, 0.3, 0.16, 150, "b9b3a6", "2f7a53", "8f7a63", 1.05, "e9c04a", "f4efe2")
    duck(m, 1.75, 0.35, 0.16, 250, "c9a883", "a27c58", "8a6a4a", 0.95)
    ripple(m, -0.95, -0.58, 0.186, 0.34)
    ripple(m, 0.12, 0.3, 0.186, 0.34)
    ripple(m, 1.75, 0.35, 0.186, 0.3)
    # One is on land and wants bread.
    duck(m, -0.55, -1.6, 0.15, 190, size=0.95)
    park_bench(m, -2.42, 0.0, 0.14, 0)
    figure(m, -2.32, -0.24, 0.24, -20, "8a5f8f", "4a4f5c", 0, "d8d4cc")
    figure(m, 1.05, -0.12, 0.68, 180, "d9553f", "31507a", 2, "7a4a26", size=0.8)
    m.ball((0.86, -0.3, 1.02), (0.07, 0.07, 0.07), "e2b877", "cloth", 6)
    # The sign: a duck and nothing else.
    for side in (-0.2, 0.2):
        m.box((2.4 + side, -1.22, 0.42), (0.05, 0.05, 0.66), WOOD_DARK, "wood", 0.01)
    m.box((2.4, -1.25, 0.68), (0.58, 0.05, 0.38), "2f6b52", "paint", 0.02)
    m.box((2.4, -1.245, 0.68), (0.62, 0.03, 0.42), "f3e3c0", "paint", 0.015)
    m.at(2.36, -1.285, 0.64)
    m.ball((0, 0, 0), (0.24, 0.015, 0.13), "f3e3c0", "paint", 10)
    m.ball((0.09, 0, 0.1), (0.1, 0.015, 0.1), "f3e3c0", "paint", 8)
    m.box((0.16, 0, 0.095), (0.06, 0.015, 0.025), "f0932b", "paint", 0)
    m.at()
    for x, y in ((-2.5, -1.35), (0.35, 1.52), (2.45, 1.4)):
        garden_lamp(m, x, y)
    for step in range(20):
        # Daisies in the grass.
        a = rng.uniform(0, math.tau)
        x, y = math.cos(a) * 2.58, math.sin(a) * 1.62
        if abs(x) > 2.1 or abs(y) > 1.4:
            m.ball((x, y, 0.175), (0.07, 0.07, 0.04), ("fbf6ec", "f7d774", "f2a3bd")[step % 3], "cloth", 5)
    return m


# Alpine Halt: ice


def snowy_fir(m, x, y, high, lights):
    """The tree in the middle of the ice, with snow on its boughs and lights in it."""
    m.tube((x, y, 0.1), (x, y, 0.42), 0.38, "8a5a34", "wood", 14, 0.42)
    hoop(m, (x, y, 0.32), 0.41, 0.025, "b5433f", "paint", "z", 16, 4)
    m.tube((x, y, 0.42), (x, y, 0.7), 0.09, WOOD_DARK, "wood", 8)
    tiers = 5
    for tier in range(tiers):
        share = tier / tiers
        z, wide = 0.55 + share * (high - 0.7), 0.88 * (1 - share) + 0.14
        step_up = (high - 0.55) / tiers * 1.55
        points = 9
        for low, up, reach, color in ((0.0, step_up, 1.0, "2f6b4a"), (step_up * 0.42, step_up + 0.05, 0.6, "eef4f8")):
            rim = []
            for step in range(points * 2):
                a = math.tau * step / (points * 2) + tier * 0.4
                far = wide * reach * (1.0 if step % 2 else 0.76 if low == 0.0 else 0.9)
                rim.append(Vector((x + math.cos(a) * far, y + math.sin(a) * far, z + low - (0.07 if step % 2 else 0.0))))
            peak, foot = Vector((x, y, z + up)), Vector((x, y, z + low + 0.05))
            sides = []
            for step in range(points * 2):
                following = (step + 1) % (points * 2)
                sides.append((rim[step], rim[following], peak))
                if low == 0.0:
                    sides.append((rim[following], rim[step], foot))
            facets(m, sides, color, "cloth")
        for step in range(points):
            a = math.tau * (step * 2 + 1) / (points * 2) + tier * 0.4
            m.ball((x + math.cos(a) * wide, y + math.sin(a) * wide, z - 0.08), (0.085, 0.085, 0.085), lights[(step + tier) % len(lights)], "lamp" if step % 2 == 0 else "shell", 5)
    top = Vector((x, y, high + 0.32))
    for turn in (0, 90):
        m.at(top.x, top.y, top.z, turn)
        tips = [(math.cos(math.radians(90 + s * 36)) * (0.21 if s % 2 == 0 else 0.09), math.sin(math.radians(90 + s * 36)) * (0.21 if s % 2 == 0 else 0.09)) for s in range(10)]
        for back in (False, True):
            facets(m, [[(a, 0, b) for a, b in (tips[::-1] if back else tips)]], "ffdf8a", "lamp")
        m.at()


def skates(m, x, y, z, turn):
    m.at(x, y, z, turn)
    for side in (-0.055, 0.055):
        m.box((0.02, side, -0.03), (0.24, 0.016, 0.05), STEEL, "metal", 0)
    m.at()


def skater(m, x, y, turn, jacket, trousers, skin, hat, lean=8.0, size=1.0, scarf=None):
    skates(m, x, y, 0.21, turn)
    figure(m, x, y, 0.215, turn, jacket, trousers, skin, tilt=lean, size=size, hat=hat, scarf=scarf)


def boards_around(m, wide, deep, gap):
    """The low fence: white boards, a red line, a wooden rail. Open for `gap` in the middle of the south."""
    corner = 0.9
    path = [(gap, -deep), (wide - corner, -deep)]
    for start, cx, cy in ((-90, wide - corner, -deep + corner), (0, wide - corner, deep - corner), (90, -wide + corner, deep - corner), (180, -wide + corner, -deep + corner)):
        path += [(cx + math.cos(math.radians(start + s * 22.5)) * corner, cy + math.sin(math.radians(start + s * 22.5)) * corner) for s in range(1, 5)]
        if start == -90:
            path.append((wide, 0))
        elif start == 0:
            path.append((0, deep))
        elif start == 90:
            path.append((-wide, 0))
    path += [(-gap, -deep)]
    for (x0, y0), (x1, y1) in zip(path, path[1:]):
        length = math.hypot(x1 - x0, y1 - y0)
        m.at((x0 + x1) / 2, (y0 + y1) / 2, 0, math.degrees(math.atan2(y1 - y0, x1 - x0)))
        m.box((0, 0, 0.33), (length + 0.03, 0.07, 0.36), "f2f0ea", "paint", 0)
        m.box((0, 0, 0.24), (length + 0.032, 0.076, 0.06), "b5433f", "paint", 0)
        m.box((0, 0, 0.54), (length + 0.06, 0.14, 0.07), WOOD, "wood", 0)
        m.ball((0, 0, 0.585), (length + 0.05, 0.13, 0.07), "eef4f8", "cloth", 6)
        m.at()
        m.box((x0, y0, 0.32), (0.12, 0.12, 0.5), WOOD_DARK, "wood", 0)
    for side in (-gap, gap):
        m.box((side, -deep, 0.45), (0.15, 0.15, 0.75), WOOD_DARK, "wood", 0.02)
        m.ball((side, -deep, 0.9), (0.2, 0.2, 0.2), BULB, "lamp", 8)


def ice_rink():
    """A round on the ice before the flight. The tree stays up the whole year."""
    m = Model("ice_rink")
    m.slab(outline(3.3, 2.58, 40, 7.0), 0.0, 0.12, WOOD_DARK, "wood", 0.02)
    for step in range(20):
        x = -3.04 + step * 0.32
        m.box((x, 0, 0.125), (0.3, 4.9 if abs(x) < 2.9 else 4.2, 0.03), "a87f55" if step % 2 else "b78d62", "wood", 0)
    ice = outline(2.86, 2.12, 44, 6.0)
    m.slab(ice, 0.13, 0.17, "cfe6f2", "shell")
    m.face([(x, y, 0.174) for x, y in shrunk(ice, 0.05)], "bfdff0", "glass")
    m.face([(x, y, 0.177) for x, y in shrunk(ice, 0.55)], "d6ecf6", "glass")
    rng = random.Random(9)
    for radius, start, end in ((1.5, 10, 140), (1.42, 170, 320), (1.75, 200, 290), (1.0, 40, 170), (1.62, 330, 400), (1.05, 210, 330)):
        # Lines of the blades.
        spots = [(math.cos(math.radians(start + (end - start) * s / 12)) * radius * 1.3, math.sin(math.radians(start + (end - start) * s / 12)) * radius) for s in range(13)]
        for (x0, y0), (x1, y1) in zip(spots, spots[1:]):
            across = Vector((-(y1 - y0), x1 - x0, 0)).normalized() * 0.012
            one, two = Vector((x0, y0, 0.181)), Vector((x1, y1, 0.181))
            m.face([one - across, two - across, two + across, one + across], "f8fcff", "paint")
    boards_around(m, 2.98, 2.24, 0.52)
    for x, y, wide in ((-2.72, 1.98, 0.8), (2.7, 1.96, 0.9), (2.74, -1.96, 0.7), (-2.7, -1.98, 0.75), (-1.5, 2.06, 0.6), (1.7, 2.08, 0.55)):
        m.ball((x, y, 0.17), (wide, wide * 0.7, 0.34), "f4f8fb", "cloth", 8)
    snowy_fir(m, 0, 0.1, 2.75, ("ff6b57", BULB, "7fc4ff", BULB))
    poles = [(-2.98, -2.24), (0, 2.34), (2.98, -2.24), (2.98, 2.24), (-2.98, 2.24)]
    for x, y in poles:
        m.tube((x, y, 0.1), (x, y, 2.35), 0.055, WOOD, "wood", 8, 0.04)
        m.ball((x, y, 2.42), (0.17, 0.17, 0.17), BULB, "lamp", 8)
        m.ball((x, y, 0.62), (0.3, 0.3, 0.12), "f4f8fb", "cloth", 7)
    colors = (BULB, "ff8a6b", BULB, "8fd0ff")
    for index, (x, y) in enumerate(poles):
        string_of_lights(m, (x, y, 2.32), (0, 0.1, 2.95), 0.3, 9, colors, 0.1, index)
    for (x0, y0), (x1, y1) in (((-2.98, 2.24), (0, 2.34)), ((0, 2.34), (2.98, 2.24)), ((-2.98, -2.24), (-2.98, 2.24)), ((2.98, -2.24), (2.98, 2.24))):
        string_of_lights(m, (x0, y0, 2.32), (x1, y1, 2.32), 0.42, 8, colors, 0.09)
    # Round and round, against the clock.
    skater(m, 1.75, -0.75, 62, "d9553f", "2c3340", 0, "f3e3c0", 14, 1.0, "f7d774")
    skater(m, 1.05, 1.38, 160, "3f8a78", "3b3f4c", 1, "b5433f", 10, 1.0, "f4f8fb")
    skater(m, -1.72, 1.0, 212, "e2a33a", "2f4a70", 2, "3f6fa8", 12, 0.78)
    skater(m, -2.0, 0.62, 214, "7a5a9c", "2c3340", 0, "e8d9b8", 8)
    skater(m, -0.85, -1.42, 338, "4b86c4", "3b3f4c", 3, "d9553f", 16, 1.0, "d9553f")
    # He sat down for a moment, he says.
    figure(m, 0.62, -1.3, 0.12, 200, "c8587c", "31507a", 2, tilt=-32, size=0.85, hat="f4f8fb")
    # The goose needs no skates.
    goose = Model("goose")
    duck(goose, 0, 0, 0, 0, "f7f4ea", "f7f4ea", "e3ddcd", 1.25)
    for side in (-0.06, 0.06):
        goose.tube((0, side, -0.12), (0, side, 0.04), 0.018, "f0932b", "paint", 5)
        goose.box((0.04, side, -0.12), (0.13, 0.08, 0.02), "f0932b", "paint", 0)
    goose.tube((0.24, 0, 0.36), (0.29, 0, 0.42), 0.12, "b5433f", "cloth", 9)
    insert(m, goose, 2.12, 0.55, 0.3, 80)
    figure(m, -1.95, -2.42, 0.12, 80, "5d6b52", "3b3f4c", 1, hat="c9a36a")
    return m


# Costa Mirage: water


def helix(turns, start, radius, top, bottom, steps):
    """A way down around the middle, from `start` degrees."""
    path = []
    for step in range(steps + 1):
        share = step / steps
        angle = start - turns * 360 * share
        rad = math.radians(angle)
        path.append(((math.cos(rad) * radius, math.sin(rad) * radius, top + (bottom - top) * share), angle - 90))
    return path


def ring_float(m, x, y, z, color, turn=0.0, tilt=0.0, radius=0.27):
    one = Model("ring")
    for step in range(8):
        hoop(one, (0, 0, 0), radius, 0.1, color if step % 2 else "fbf6ec", "shell", "z", 3, 6, step * 45, step * 45 + 45)
    insert(m, one, x, y, z, turn, tilt)


def swimmer(m, x, y, z, turn, skin, hair, suit):
    """Only what looks out of the water."""
    m.at(x, y, z, turn)
    m.ball((0, 0, 0.03), (0.19, 0.29, 0.22), suit, "cloth", 7)
    m.ball((0, 0, 0.2), (0.2, 0.2, 0.21), SKIN[skin], "cloth", 8)
    m.ball((-0.015, 0, 0.235), (0.212, 0.212, 0.18), hair, "cloth", 8)
    for side in (-1, 1):
        m.tube((0, side * 0.1, 0.07), (0.15, side * 0.2, 0.05), 0.04, SKIN[skin], "cloth", 5)
    m.at()


def water_slide():
    """Flight delayed? Once more, then."""
    m = Model("water_slide")
    LIME, BLUE, CORAL, SAND, WATER = "f7f3ea", "2f8fb8", "e5674d", "e8d5b0", "35bcd2"
    deck = outline(3.2, 2.7, 40, 7.0)
    m.slab(deck, 0.0, 0.1, "c8683f", "cloth", 0.02)
    m.slab(shrunk(deck, 0.08), 0.1, 0.15, SAND, "cloth", 0.015)
    for column in range(11):
        for row in range(9):
            if (column + row) % 2 == 0:
                x, y = -2.75 + column * 0.55, -2.2 + row * 0.55
                if (abs(x) / 3.0) ** 7 + (abs(y) / 2.5) ** 7 > 0.55:
                    continue
                m.face([(x - 0.27, y - 0.27, 0.152), (x + 0.27, y - 0.27, 0.152), (x + 0.27, y + 0.27, 0.152), (x - 0.27, y + 0.27, 0.152)], "f3e7cd", "cloth")
    pool = [(x + 0.75, y - 0.35) for x, y in outline(1.95, 1.65, 40, 3.0, 0.04, 5)]
    m.slab([(x + (x - 0.75) * 0.09, y + (y + 0.35) * 0.1) for x, y in pool], 0.12, 0.34, LIME, "cloth", 0.03)
    for index in range(40):
        # Tiles along the rim, blue and white.
        (x0, y0), (x1, y1) = pool[index], pool[(index + 1) % 40]
        out = [Vector((x + (x - 0.75) * 0.094, y + (y + 0.35) * 0.105, 0)) for x, y in ((x0, y0), (x1, y1))]
        up = [Vector((0, 0, h)) for h in (0.17, 0.3)]
        m.face([out[0] + up[0], out[1] + up[0], out[1] + up[1], out[0] + up[1]], BLUE if index % 2 else "8fd0dc", "shell")
    m.face([(x, y, 0.345) for x, y in pool], "8fe0e6", "glass")
    m.face([(0.75 + (x - 0.75) * 0.93, -0.35 + (y + 0.35) * 0.93, 0.35) for x, y in pool], WATER, "glass")
    m.face([(0.75 + (x - 0.75) * 0.6, -0.35 + (y + 0.35) * 0.6, 0.354) for x, y in pool], "23a3c4", "glass")
    for step in range(9):
        # Lamps under the rim.
        x, y = pool[step * 40 // 9]
        m.at(0.75 + (x - 0.75) * 0.95, -0.35 + (y + 0.35) * 0.95, 0.36)
        m.tube((0, 0, 0), (0, 0, 0.012), 0.075, "a8f4ff", "lamp", 8)
        m.at()
    # The tower: a mast, a platform with a striped roof, stairs behind it.
    cx, cy, top = -1.35, 1.0, 3.3
    m.tube((cx, cy, 0.12), (cx, cy, 5.0), 0.13, LIME, "paint", 12)
    for step in range(9):
        m.tube((cx, cy, 0.3 + step * 0.42), (cx, cy, 0.46 + step * 0.42), 0.136, BLUE, "paint", 12)
    m.tube((cx, cy, 0.12), (cx, cy, 0.3), 0.36, LIME, "cloth", 16, 0.24)
    m.tube((cx, cy, top - 0.1), (cx, cy, top), 0.86, WOOD, "wood", 16)
    m.tube((cx, cy, top - 0.18), (cx, cy, top - 0.1), 0.9, BLUE, "paint", 16)
    for step in range(12):
        a = math.radians(step * 30)
        if step in (0, 1, 5):
            continue
        m.tube((cx + math.cos(a) * 0.8, cy + math.sin(a) * 0.8, top), (cx + math.cos(a) * 0.8, cy + math.sin(a) * 0.8, top + 0.5), 0.025, LIME, "paint", 5)
    for start, end in ((60, 150), (180, 330)):
        for lift in (0.27, 0.5):
            hoop(m, (cx, cy, top + lift), 0.8, 0.026, LIME, "paint", "z", 8, 5, start, end)
    roof = [Vector((cx, cy, 5.25))]
    for step in range(12):
        a, b = math.radians(step * 30), math.radians(step * 30 + 30)
        rim = [Vector((cx + math.cos(t) * 1.12, cy + math.sin(t) * 1.12, 4.55)) for t in (a, b)]
        color = LIME if step % 2 else BLUE
        facets(m, [(rim[0], rim[1], roof[0]), (rim[1], rim[0], roof[0] - Vector((0, 0, 0.05)))], color, "cloth")
        drop = Vector((0, 0, 0.16))
        facets(m, [(rim[0] - drop, rim[1] - drop, rim[1], rim[0]), (rim[0], rim[1], rim[1] - drop, rim[0] - drop)], CORAL if step % 2 else LIME, "cloth")
    m.tube((cx, cy, 5.2), (cx, cy, 5.75), 0.025, LIME, "paint", 6)
    for flip in (1, -1):
        facets(m, [[(cx, cy, 5.72), (cx, cy, 5.46), (cx + 0.5, cy + 0.06, 5.59)][::flip]], CORAL, "cloth")
    m.ball((cx, cy, 5.77), (0.1, 0.1, 0.1), BULB, "lamp", 7)
    # Stairs along the north side, from the west up to the platform.
    foot, head = Vector((-2.95, 2.2, 0.15)), Vector((cx - 0.35, 1.72, top))
    steps = 15
    way = (head - foot).normalized()
    turn = math.degrees(math.atan2(way.y, way.x))
    for step in range(steps):
        at = foot.lerp(head, (step + 0.5) / steps)
        m.at(at.x, at.y, at.z, turn)
        m.box((0, 0, 0), (0.17, 0.56, 0.04), WOOD if step % 2 else PALE_WOOD, "wood", 0)
        m.at()
    aside = Vector((-way.y, way.x, 0)).normalized() * 0.28
    for side in (-1, 1):
        m.tube(foot + aside * side, head + aside * side, 0.035, BLUE, "paint", 6)
        rail = Vector((0, 0, 0.42))
        m.tube(foot + aside * side + rail, head + aside * side + rail, 0.025, LIME, "paint", 6)
        for step in range(5):
            at = foot.lerp(head, step / 4) + aside * side
            m.tube(at, at + rail, 0.02, LIME, "paint", 5)
    m.tube((head.x, head.y, 0.12), (head.x, head.y, top - 0.1), 0.05, LIME, "paint", 8)
    # The slide itself: out of the platform, twice around the mast, into the pool.
    path = helix(1.72, 28, 1.06, top - 0.02, 0.62, 40)
    path = [((x + cx, y + cy, z), heading) for (x, y, z), heading in path]
    (lx, ly, lz), heading = path[-1]
    ahead = Vector((math.cos(math.radians(heading)), math.sin(math.radians(heading)), 0))
    for step in range(1, 6):
        at = Vector((lx, ly, lz)) + ahead * step * 0.24
        path.append(((at.x, at.y, lz - 0.15 * (step / 5) ** 0.7), heading))
    trough = [(math.cos(math.radians(180 + s * 22.5)) * 0.37, math.sin(math.radians(180 + s * 22.5)) * 0.34 + 0.26) for s in range(9)]
    shell = trough + [(a * 0.86, 0.26 + (b - 0.26) * 0.84) for a, b in trough[::-1]]
    shell[8:10] = [(0.37, 0.3), (0.31, 0.3)]
    shell[0], shell[-1] = (-0.37, 0.3), (-0.31, 0.3)
    m.sweep(shell, path, CORAL, "shell")
    m.sweep([(-0.235, 0.075), (0.235, 0.075), (0.2, 0.05), (-0.2, 0.05)], path, "a5ecf2", "glass")
    for side in (-0.34, 0.34):
        m.sweep([(side - 0.045, 0.28), (side + 0.045, 0.28), (side + 0.045, 0.35), (side - 0.045, 0.35)], path, "fbeee0", "shell")
    for step in range(4, 40, 7):
        (x, y, z), _ = path[step]
        m.tube((cx, cy, z - 0.28), (x, y, z - 0.03), 0.04, LIME, "paint", 6)
    # A gate where it begins, so that nobody starts from the side.
    (x, y, z), heading = path[0]
    m.at(x, y, z, heading)
    hoop(m, (0, 0, 0.3), 0.36, 0.055, "fbeee0", "shell", "x", 10, 6, 0, 180)
    m.box((-0.02, 0, 0.17), (0.05, 0.7, 0.34), CORAL, "shell", 0.012)
    m.at()
    end = Vector(path[-1][0]) + ahead * 0.25
    for step in range(11):
        a = step * 0.62
        m.ball((end.x + math.cos(a) * 0.3, end.y + math.sin(a) * 0.25, 0.37), (0.24, 0.22, 0.12 + 0.07 * (step % 3)), "eefcff", "cloth", 5)
    # Somebody comes down in a ring, somebody stands at the top and thinks about it.
    (x, y, z), heading = path[22]
    ring_float(m, x, y, z + 0.24, "f2b23c", heading, 6)
    figure(m, x, y, z + 0.02, heading, "4b86c4", SKIN[2], 2, "7a4a26", tilt=-24, size=0.82)
    figure(m, cx + 0.42, cy + 0.38, top, 30, "f2a3bd", SKIN[1], 1, "2b1c14", size=0.85)
    at = foot.lerp(head, 0.45)
    figure(m, at.x, at.y, at.z, turn, "3f8a78", SKIN[0], 0, "a8743c", size=0.85)
    for x, y, color, turn in ((1.55, 0.35, "e5674d", 20), (2.05, -0.8, "3f8fc0", 50), (0.35, -1.45, "f2b23c", 0)):
        ring_float(m, x, y, 0.38, color, turn)
    swimmer(m, 2.05, -0.8, 0.34, 150, 1, "2b1c14", "e5674d")
    swimmer(m, 0.95, -1.05, 0.34, 80, 2, "c98a3c", "f2a3bd")
    swimmer(m, 1.05, 0.5, 0.34, 220, 3, "2b1c14", "f7d774")
    for step in range(8):
        m.at(1.4, -0.38, 0.47)
        a = step * 45
        lathe_part(m, a, a + 45, 0.15, ("fbf6ec", "e5674d", "fbf6ec", "3f8fc0")[step % 4])
        m.at()
    # Dry land.
    insert(m, costa.parasol(), -2.3, -1.55, 0.14, 0, size=0.98)
    insert(m, costa.deckchair(), -2.5, -0.65, 0.2, 200)
    insert(m, costa.deckchair(), -2.1, -2.2, 0.2, 160)
    insert(m, costa.parasol(), 2.4, 2.05, 0.14, 20, size=0.92)
    insert(m, costa.deckchair(), 1.55, 2.12, 0.2, -100)
    insert(m, costa.orange_tree(), 0.35, 2.18, 0.14, 0, size=0.9)
    for x, y, turn, color in ((-1.45, -2.25, 8, "8fd0dc"), (2.75, 1.25, 85, "f2a3bd")):
        m.at(x, y, 0.16, turn)
        m.box((0, 0, 0), (0.4, 0.85, 0.02), color, "cloth", 0)
        for share in (-0.3, 0.0, 0.3):
            m.box((0, share, 0.004), (0.4, 0.09, 0.02), LIME, "cloth", 0)
        m.at()
    return m


def lathe_part(m, start, end, radius, color):
    """A slice of a ball."""
    turned(m, (0, 0, 0), [(math.sin(math.pi * s / 8) * radius, -math.cos(math.pi * s / 8) * radius) for s in range(9)], color, "shell", 2, start=start, end=end)


# Old Harbour City: a carousel

IVORY, BOTTLE, BRASS, WINE = "f3e6c8", "2f5d54", "d2a24a", "9c3b3a"


def horse(coat, mane, saddle):
    """One that has run in circles since 1911. It looks along +x, its pole goes through the middle."""
    m = Model("horse")
    m.ball((0, 0, 0.62), (0.72, 0.29, 0.34), coat, "shell", 10)
    m.ball((0.22, 0, 0.66), (0.32, 0.28, 0.36), coat, "shell", 7)
    m.tube((0.26, 0, 0.7), (0.47, 0, 1.05), 0.14, coat, "shell", 7, 0.085)
    m.at(0.55, 0, 1.06, 0, 38)
    m.ball((0, 0, 0), (0.36, 0.15, 0.18), coat, "shell", 8)
    m.ball((0.14, 0, -0.01), (0.12, 0.12, 0.13), "e9cfae", "shell", 6)
    m.at()
    for side in (-0.05, 0.05):
        m.tube((0.45, side, 1.12), (0.44, side * 1.3, 1.24), 0.035, coat, "shell", 5, 0.005)
    for step in range(4):
        share = step / 3
        m.ball((0.38 - share * 0.24, 0, 1.13 - share * 0.33), (0.22, 0.11, 0.24), mane, "cloth", 6)
    for step in range(4):
        m.ball((-0.38 - step * 0.055, 0, 0.66 - step * 0.09), (0.17 - step * 0.015, 0.11, 0.22), mane, "cloth", 6)
    for x, side, knee, hoof in ((0.26, -0.08, (0.47, 0.42), (0.36, 0.22)), (0.24, 0.08, (0.4, 0.34), (0.52, 0.2)), (-0.24, -0.08, (-0.34, 0.38), (-0.5, 0.24)), (-0.22, 0.08, (-0.22, 0.34), (-0.4, 0.16))):
        m.tube((x, side, 0.56), (knee[0], side, knee[1]), 0.07, coat, "shell", 5, 0.045)
        m.tube((knee[0], side, knee[1]), (hoof[0], side, hoof[1]), 0.042, coat, "shell", 5, 0.035)
        m.box((hoof[0], side, hoof[1] - 0.01), (0.09, 0.08, 0.08), "3b2a1e", "shell", 0)
    m.ball((-0.02, 0, 0.76), (0.36, 0.31, 0.12), saddle, "cloth", 6)
    m.box((-0.02, 0, 0.66), (0.26, 0.31, 0.16), saddle, "cloth", 0)
    m.box((-0.02, 0, 0.6), (0.28, 0.315, 0.035), BRASS, "metal", 0)
    m.box((-0.18, 0, 0.84), (0.05, 0.2, 0.1), saddle, "cloth", 0)
    hoop(m, (0.19, 0, 0.69), 0.172, 0.018, BRASS, "metal", "x", 8, 3)
    return m


def little_boat(hull, stripe):
    """For those who are afraid of horses."""
    m = Model("boat")
    count = 9
    rings = []
    for step in range(count):
        share = step / (count - 1)
        x = -0.55 + 1.15 * share
        wide = 0.27 * (1 - max(share - 0.45, 0) ** 2 * 3.1) * (0.8 + 0.2 * min(share * 4, 1))
        low = 0.28 + 0.16 * max(share - 0.6, 0) ** 1.5 * 3
        high = 0.62 + 0.2 * max(share - 0.5, 0) ** 1.6 * 3
        rings.append([Vector((x, max(wide, 0.012) * a, low + (high - low) * b)) for a, b in ((-1, 1), (-0.8, 0.45), (-0.3, 0), (0.3, 0), (0.8, 0.45), (1, 1))])
    skin, band = [], []
    for one, two in zip(rings, rings[1:]):
        for side in range(5):
            (band if side in (0, 4) else skin).append((one[side], one[side + 1], two[side + 1], two[side]))
        skin.append((one[5] - Vector((0, 0, 0.12)), one[0] - Vector((0, 0, 0.12)), two[0] - Vector((0, 0, 0.12)), two[5] - Vector((0, 0, 0.12))))
        for side in (0, 5):
            m.tube(one[side], two[side], 0.028, BRASS, "metal", 5)
    for faces, color in ((skin, hull), (band, stripe)):
        part = bmesh.new()
        for face in faces:
            part.faces.new([part.verts.new(point) for point in face])
            part.faces.new([part.verts.new(point) for point in face[::-1]])
        m._add(part, color, "shell")
    facets(m, [tuple(rings[0]), tuple(rings[0][::-1])], stripe, "shell")
    m.box((-0.25, 0, 0.58), (0.14, 0.46, 0.04), WOOD, "wood", 0.01)
    m.tube((0, 0, 0.0), (0, 0, 0.32), 0.05, BRASS, "metal", 8)
    return m


def carousel_ride():
    """The part that turns: floor, mounts on brass poles, the roof with its lamps."""
    m = Model("carousel_ride")
    low, rim, brow = 0.42, 2.98, 2.08
    m.tube((0, 0, low - 0.08), (0, 0, low), 2.2, BOTTLE, "paint", 32)
    m.tube((0, 0, low), (0, 0, low + 0.02), 2.12, "b98a58", "wood", 32)
    for step in range(16):
        a = math.tau * step / 16
        m.at(math.cos(a) * 1.5, math.sin(a) * 1.5, low + 0.022, math.degrees(a))
        m.box((0, 0, 0), (1.2, 0.03, 0.012), "8a6038", "wood", 0)
    m.at()
    # The heart: mirrors and painted panels, a machine nobody sees.
    for step in range(8):
        a = math.tau * (step + 0.5) / 8
        m.at(math.cos(a) * 0.54, math.sin(a) * 0.54, 0, math.degrees(a))
        m.box((0, 0, 1.6), (0.06, 0.45, 2.3), IVORY if step % 2 else WINE, "shell", 0)
        m.box((0.03, 0, 1.6), (0.03, 0.31, 1.5), "bfd3d6" if step % 2 else "e9c877", "shell" if step % 2 == 0 else "glass", 0)
        m.box((0.045, 0.225, 1.6), (0.05, 0.045, 2.35), BRASS, "metal", 0)
        m.ball((0.07, 0, 2.55), (0.11, 0.11, 0.11), BULB, "lamp", 5)
        m.at()
    # Under the roof it glows.
    m.tube((0, 0, rim - 0.12), (0, 0, rim - 0.1), 1.95, IVORY, "paint", 24)
    count = 16
    for step in range(count):
        a, b = math.tau * step / count, math.tau * (step + 1) / count
        color = IVORY if step % 2 else BOTTLE
        profile = ((brow + 0.08, rim), (1.45, rim + 0.4), (0.8, rim + 0.76), (0.42, rim + 1.16))
        for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
            facets(m, [[(math.cos(a) * r0, math.sin(a) * r0, z0), (math.cos(b) * r0, math.sin(b) * r0, z0), (math.cos(b) * r1, math.sin(b) * r1, z1), (math.cos(a) * r1, math.sin(a) * r1, z1)]], color, "cloth")
        for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
            m.tube((math.cos(a) * r0, math.sin(a) * r0, z0 + 0.01), (math.cos(a) * r1, math.sin(a) * r1, z1 + 0.01), 0.022, BRASS, "metal", 4)
        # The valance: a painted board with a scallop below it.
        middle = (a + b) / 2
        wide = 2 * brow * math.sin(math.pi / count)
        m.at(math.cos(middle) * brow, math.sin(middle) * brow, rim - 0.1, math.degrees(middle))
        m.box((0.03, 0, 0), (0.06, wide + 0.02, 0.3), WINE if step % 2 else IVORY, "paint", 0)
        m.box((0.05, 0, 0.16), (0.09, wide + 0.05, 0.05), BRASS, "metal", 0)
        bow = [(0.06, wide / 2 * math.cos(math.pi * s / 6), -0.14 - 0.15 * math.sin(math.pi * s / 6)) for s in range(7)]
        facets(m, [bow[::-1], bow], IVORY if step % 2 else WINE, "paint")
        m.box((0.06, 0, 0.0), (0.03, 0.17, 0.17), BRASS if step % 2 else BOTTLE, "shell", 0)
        m.ball((0.09, wide / 2, 0.02), (0.13, 0.13, 0.13), BULB, "lamp", 5)
        m.ball((0.09, 0, -0.24), (0.085, 0.085, 0.085), BULB, "lamp", 5)
        m.at()
        m.ball((math.cos(a) * 1.47, math.sin(a) * 1.47, rim + 0.44), (0.1, 0.1, 0.1), BULB, "lamp", 5)
    lathe(m, [(0.5, 0), (0.52, 0.1), (0.36, 0.16), (0.3, 0.42), (0.38, 0.48), (0.1, 0.78), (0.0, 0.84)], WINE, "shell", 14, (0, 0, rim + 1.12))
    for z, radius in ((rim + 1.24, 0.5), (rim + 1.58, 0.37)):
        hoop(m, (0, 0, z), radius, 0.03, BRASS, "metal", "z", 14, 5)
    m.tube((0, 0, rim + 1.9), (0, 0, rim + 2.35), 0.022, BRASS, "metal", 6)
    m.ball((0, 0, rim + 1.98), (0.17, 0.17, 0.17), BRASS, "metal", 9)
    for flip in (1, -1):
        facets(m, [[(0, 0, rim + 2.34), (0, 0, rim + 2.08), (0.42, 0.05, rim + 2.21)][::flip]], WINE, "cloth")
    # Eight places: horses, a boat after every third one.
    herd = [
        ("f1ead9", "8a6038", WINE), ("6b4a34", "2b1c14", "3f7a8c"), ("d9b98c", "f3e6c8", BOTTLE), None,
        ("f1ead9", "4a4b50", "3f7a8c"), ("a8683c", "f3e6c8", WINE), ("55565c", "d8d4cc", "c98f2f"), None,
    ]
    riders = {0: ("d9553f", 0, "4a2f22"), 2: ("4b86c4", 1, "2b1c14"), 3: ("e2a33a", 2, "a8743c"), 6: ("3f8a78", 0, "c98a3c")}
    for index, look in enumerate(herd):
        a = math.tau * index / 8
        lift = 0.13 * math.sin(index * 2.4)
        x, y, turn = math.cos(a) * 1.68, math.sin(a) * 1.68, math.degrees(a) + 90
        m.tube((x, y, low), (x, y, rim - 0.1), 0.026, BRASS, "metal", 6)
        if look:
            insert(m, horse(*look), x, y, low + 0.08 + lift, turn, size=1.04)
        else:
            insert(m, little_boat(IVORY if index == 3 else "3f7a8c", WINE if index == 3 else IVORY), x, y, low - 0.05, turn, size=1.1)
        if index in riders:
            jacket, skin, hair = riders[index]
            # Legs hang down at both sides of the saddle.
            seat = low + (0.62 + lift if look else 0.2)
            back = Vector((-math.sin(a), math.cos(a), 0)) * (-0.06 if look else -0.22)
            figure(m, x + back.x, y + back.y, seat, turn, jacket, "31507a", skin, hair, size=0.72)
    return m


def carousel_base():
    """What stands still: steps, a brass fence and the booth with the tickets."""
    m = Model("carousel_base")
    for radius, low, high, color in ((2.62, 0.0, 0.12, "6e6a63"), (2.5, 0.12, 0.24, "8a857b"), (2.34, 0.24, 0.33, "a9a294")):
        m.tube((0, 0, low), (0, 0, high), radius, color, "cloth", 40, bevel=0.015)
    m.tube((0, 0, 0.3), (0, 0, 0.36), 0.7, GRAPHITE, "metal", 16)
    # Lamps in the lowest step.
    for step in range(20):
        a = math.tau * (step + 0.5) / 20
        m.ball((math.cos(a) * 2.5, math.sin(a) * 2.5, 0.17), (0.07, 0.07, 0.07), BULB, "lamp", 6)
    for step in range(25):
        # Open in the south, where people get on.
        a = math.radians(-52 + step * 284 / 24)
        x, y = math.cos(a) * 2.42, math.sin(a) * 2.42
        m.tube((x, y, 0.2), (x, y, 0.62), 0.02, BRASS, "metal", 5)
        if step % 4 == 0:
            m.ball((x, y, 0.68), (0.1, 0.1, 0.1), BRASS, "metal", 7)
    for lift in (0.4, 0.6):
        hoop(m, (0, 0, lift), 2.42, 0.02, BRASS, "metal", "z", 40, 4, -52, 232)
    # The booth.
    x, y = 2.62, -1.95
    m.at(x, y, 0, 0)
    m.box((0, 0, 0.05), (1.02, 1.02, 0.1), "6e6a63", "cloth", 0.02)
    m.box((0, 0, 0.5), (0.86, 0.86, 0.82), BOTTLE, "paint", 0.02)
    for a, b, wide, deep in ((0, -0.44, 0.62, 0.03), (0.44, 0, 0.03, 0.62), (-0.44, 0, 0.03, 0.62)):
        m.box((a, b, 0.5), (wide, deep, 0.52), IVORY, "paint", 0.01)
        m.box((a * 1.02, b * 1.02, 0.5), (wide * 0.78 if wide > 0.1 else 0.03, deep * 0.78 if deep > 0.1 else 0.03, 0.38), WINE, "paint", 0.01)
    m.box((0, -0.04, 0.94), (1.0, 1.04, 0.07), BRASS, "metal", 0.015)
    for a in (-0.39, 0.39):
        for b in (-0.39, 0.39):
            m.tube((a, b, 0.95), (a, b, 1.72), 0.035, BRASS, "metal", 7)
    m.box((0, 0.4, 1.32), (0.76, 0.03, 0.74), WINE, "paint", 0.01)
    m.box((0, 0, 1.75), (0.96, 0.96, 0.1), IVORY, "paint", 0.02)
    for step in range(8):
        a, b = math.radians(step * 45 + 22.5), math.radians(step * 45 + 67.5)
        rim = [(math.cos(t) * 0.74, math.sin(t) * 0.74, 1.8) for t in (a, b)]
        facets(m, [(rim[0], rim[1], (0, 0, 2.4)), (rim[1], rim[0], (0, 0, 1.78))], IVORY if step % 2 else WINE, "cloth")
        m.ball(rim[0], (0.1, 0.1, 0.1), BULB, "lamp", 6)
    m.ball((0, 0, 2.44), (0.14, 0.14, 0.14), BRASS, "metal", 8)
    m.box((0, -0.03, 1.66), (0.5, 0.03, 0.02), BULB, "lamp", 0)
    m.at()
    figure(m, x, y + 0.08, 0.66, -90, "3b3f4c", "2c3340", 0, "d8d4cc")
    # The next ones.
    figure(m, x - 0.12, y - 0.78, 0, 90, "b5703a", "3b3f4c", 1, "2b1c14")
    figure(m, x - 0.5, y - 0.72, 0, 70, "f2a3bd", "4a4f5c", 2, "c98a3c", size=0.72)
    figure(m, -0.35, -2.58, 0.0, 90, "4b86c4", "2c3340", 3, "2b1c14", size=0.74)
    m.tube((-0.28, -2.52, 0.42), (-0.25, -2.5, 1.35), 0.006, "8a8a8a", "cloth", 3)
    m.ball((-0.25, -2.5, 1.5), (0.27, 0.27, 0.33), "d9553f", "shell", 9)
    return m


# Dune Gate Hub: the crew


def crew_shelter():
    """Shade, tea and a clock: the reason why the bags of other planes come quicker."""
    m = Model("crew_shelter")
    SAND, COBALT, CLAY = "d9c39a", "2f66a8", "b5653c"
    m.box((0, 0, 0.05), (4.9, 3.1, 0.1), SAND, "cloth", 0.02)
    for x in (-1.9, 1.9):
        m.box((x, -1.5, 0.105), (0.9, 0.1, 0.02), STEEL, "hazard", 0)
    posts = [(-2.2, 1.3, 2.35), (2.2, 1.3, 2.35), (-2.2, -0.05, 2.08), (2.2, -0.05, 2.08)]
    for x, y, high in posts:
        m.tube((x, y, 0.08), (x, y, high), 0.06, WOOD_DARK, "wood", 8)
        m.tube((x, y, 0.08), (x, y, 0.3), 0.14, CLAY, "cloth", 10, 0.1)
        m.ball((x, y, high + 0.05), (0.15, 0.15, 0.15), "e9c877", "metal", 8)

    def spot(u, v):
        x, y = -2.45 + 4.9 * u, 1.5 - 1.75 * v
        return (x, y, 2.45 - 0.35 * v - 0.12 * math.sin(math.pi * u) * math.sin(math.pi * v))

    cloth(m, spot, 14, 6, COBALT, "cloth", 0.03, (COBALT, COBALT, "f3ead6"))
    for step in range(14):
        x0, x1 = -2.45 + 0.35 * step, -2.1 + 0.35 * step
        for flip in (1, -1):
            facets(m, [[(x0, -0.25, 2.1), (x1, -0.25, 2.1), ((x0 + x1) / 2, -0.27, 1.88)][::-flip]], ("e9a23c", "f3ead6")[step % 2], "cloth")
    # Back wall with helmets, a clock and the plan of the day.
    m.box((0, 1.36, 0.95), (4.2, 0.1, 1.7), "e8dcc0", "cloth", 0.02)
    m.box((0, 1.3, 0.28), (4.2, 0.05, 0.36), COBALT, "shell", 0.01)
    m.tube((-1.5, 1.31, 1.38), (-1.5, 1.26, 1.38), 0.26, "f7f3ea", "paint", 20)
    hoop(m, (-1.5, 1.26, 1.38), 0.26, 0.028, "e9c877", "metal", "y", 20, 5)
    for angle, reach in ((60, 0.13), (-20, 0.19)):
        a = math.radians(angle)
        m.tube((-1.5, 1.245, 1.38), (-1.5 + math.cos(a) * reach, 1.245, 1.38 + math.sin(a) * reach), 0.014, DARK, "paint", 4)
    m.box((-0.45, 1.29, 1.32), (0.95, 0.04, 0.62), "4a6f5c", "paint", 0.012)
    for row in range(3):
        for column in range(4):
            m.box((-0.78 + column * 0.22, 1.265, 1.5 - row * 0.18), (0.16, 0.012, 0.09), ("f3ead6", "e9a23c", "8fb7d8")[(row + column) % 3], "paint", 0)
    for step, color in enumerate(("e9a23c", "f3ead6", "e9a23c", "f3ead6")):
        x = 0.55 + step * 0.42
        m.tube((x, 1.31, 1.42), (x, 1.2, 1.42), 0.015, STEEL, "metal", 5)
        m.ball((x, 1.18, 1.42), (0.25, 0.2, 0.2), color, "shell", 9)
        m.box((x, 1.14, 1.05), (0.27, 0.08, 0.4), "d8792f" if step % 2 else "e9a23c", "cloth", 0.03)
    # A low table with tea, two benches with rugs.
    m.tube((0.1, -0.55, 0.36), (0.1, -0.55, 0.42), 0.5, "e9c877", "metal", 20)
    m.tube((0.1, -0.55, 0.1), (0.1, -0.55, 0.36), 0.18, WOOD_DARK, "wood", 8, 0.3)
    lathe(m, [(0.09, 0), (0.12, 0.08), (0.06, 0.18), (0.02, 0.23), (0.0, 0.25)], STEEL, "metal", 10, (0.12, -0.45, 0.42))
    for step in range(4):
        a = step * 1.57 + 0.6
        m.tube((0.1 + math.cos(a) * 0.33, -0.55 + math.sin(a) * 0.33, 0.42), (0.1 + math.cos(a) * 0.33, -0.55 + math.sin(a) * 0.33, 0.51), 0.035, CLAY, "glass", 7)
    for x in (-1.0, 1.2):
        m.box((x, -0.55, 0.27), (0.5, 1.7, 0.1), WOOD, "wood", 0.015)
        for y in (-1.25, 0.15):
            m.box((x, y, 0.15), (0.42, 0.1, 0.2), WOOD_DARK, "wood", 0.01)
        for step, color in enumerate((CLAY, "f3ead6", COBALT, "f3ead6", CLAY)):
            m.box((x, -1.07 + step * 0.26, 0.335), (0.52, 0.26, 0.04), color, "cloth", 0.01)
    m.tube((-1.85, 0.85, 0.1), (-1.85, 0.85, 0.75), 0.2, "f7f3ea", "shell", 14)
    m.tube((-1.85, 0.85, 0.75), (-1.85, 0.85, 1.12), 0.17, "8fd0e8", "glass", 14, 0.13)
    for x in (-1.5, 0.0, 1.5):
        m.tube((x, 0.0, 2.15), (x, 0.0, 1.82), 0.01, DARK, "rubber", 4)
        m.ball((x, 0.0, 1.76), (0.17, 0.17, 0.2), BULB, "lamp", 8)
    for x, y, z, turn, hair in ((-0.98, -0.3, 0.08, 0, "2b1c14"), (1.18, -0.75, 0.08, 180, "4a2f22")):
        figure(m, x, y, z, turn, "2f4a70", "3b3f4c", 1, hair, vest="e9a23c")
    figure(m, 1.95, -1.1, 0.1, -20, "2f4a70", "3b3f4c", 3, "e9a23c", vest="e9a23c")
    return m


def rebooking_counter():
    """A counter with a drawer for every airline, a stamp, and a clock whose arrow goes round once more. Two people wait."""
    m = Model("rebooking_counter")
    # The counter, with a drawer for every airline.
    m.box((0.5, -0.58, 0.32), (1.86, 0.36, 0.62), SHELL, "paint", 0.03, 2)
    m.box((0.5, -0.58, 0.655), (1.94, 0.44, 0.05), "8c8374", "wood", 0.014)
    for step in range(5):
        x = -0.24 + step * 0.37
        m.box((x, -0.765, 0.4), (0.3, 0.014, 0.17), "cfc7ae", "paint", 0.004)
        m.box((x, -0.776, 0.4), (0.1, 0.016, 0.025), BRASS, "metal", 0)
    # The printer, and the strip of new tags that hangs out of it.
    m.box((1.12, -0.6, 0.8), (0.36, 0.28, 0.24), GRAPHITE, "paint", 0.03, 2)
    m.box((1.12, -0.6, 0.93), (0.24, 0.05, 0.02), DARK, "rubber", 0)
    m.box((1.12, -0.448, 0.74), (0.15, 0.012, 0.2), WHITE, "paint", 0)
    for z, wide in ((0.8, 0.11), (0.775, 0.08), (0.75, 0.11), (0.7, 0.06)):
        m.box((1.12, -0.44, z), (wide, 0.006, 0.012), DARK, "paint", 0)
    m.tube((1.24, -0.6, 0.92), (1.24, -0.6, 0.97), 0.035, "ffb020", "lamp", 12)
    # The stamp lies beside the belt and swings over it when a bag gets its tag.
    pivot = (-0.02, 0.4)
    m.tube((-0.02, -0.4, 0.66), (-0.02, -0.4, 1.02), 0.05, STEEL, "metal", 12, bevel=0.01)
    m.box((0.3, -0.4, 0.98), (0.68, 0.06, 0.055), WHITE, "arm", 0.012, uv=pivot)
    m.box((0.3, -0.4, 1.01), (0.5, 0.03, 0.012), DARK, "arm", 0, uv=pivot)
    m.box((0.6, -0.4, 0.92), (0.2, 0.17, 0.1), GRAPHITE, "arm", 0.02, uv=pivot)
    m.box((0.6, -0.4, 0.855), (0.16, 0.13, 0.03), BRASS, "arm", 0.006, uv=pivot)
    # The board on its post: the hands of a clock, and the arrow that goes round once more.
    m.tube((1.32, -1.26, 0), (1.32, -1.26, 1.3), 0.03, STEEL, "metal", 10)
    m.at(1.32, -1.26, 1.34, 90, -16)
    m.box((0, 0, 0), (0.62, 0.62, 0.05), GRAPHITE, "paint", 0.02)
    rounds = [(math.cos(a) * 0.2, math.sin(a) * 0.2) for a in (math.radians(60 - step * 18) for step in range(16))]
    for (ax, ay), (bx, by) in zip(rounds, rounds[1:]):
        m.tube((ax, ay, 0.034), (bx, by, 0.034), 0.024, WHITE, "paint", 6)
    arrow(m, (rounds[-1][0], rounds[-1][1], 0.03), 0.2, WHITE, "paint", 60 - 15 * 18 - 90, 0.012)
    m.box((0, 0.055, 0.034), (0.034, 0.13, 0.012), WHITE, "paint", 0)
    m.box((0.045, 0, 0.034), (0.11, 0.034, 0.012), WHITE, "paint", 0)
    m.at()
    m.at()
    # Behind it the clerk, before it somebody who had time for one more coffee.
    figure(m, -0.28, 0.0, 0.0, 180, "2f4a70", "3b3f4c", 1, "2b1c14", vest="e9a23c")
    figure(m, 0.2, -1.35, 0.0, 0, "b5523b", "3b3f4c", 0, "4a2f22")
    m.box((-0.28, -1.35, 0.23), (0.28, 0.42, 0.38), "c8553d", "cloth", 0.05)
    return m


def models():
    for build in (duck_pond, ice_rink, water_slide, carousel_ride, carousel_base, crew_shelter, rebooking_counter):
        yield build()


if __name__ == "__main__":
    export("works", triangles(list(models())))
