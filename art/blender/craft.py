"""Shapes that several airports need, on top of kit.py: turned bodies, hanging cloth, arches and
stars. Everything lands in a Model, at its current place."""

import math

import bmesh
from mathutils import Vector

from kit import line


def lathe(m, profile, color, mat="paint", sides=16, at=(0, 0, 0), squeeze=1.0):
    """Turns a line of (radius, height) around the upright axis. Radius 0 closes an end."""
    part = bmesh.new()
    rings = []
    for radius, height in profile:
        if radius <= 1e-5:
            rings.append([part.verts.new((at[0], at[1], at[2] + height))])
            continue
        rings.append(
            [
                part.verts.new(
                    (
                        at[0] + math.cos(math.tau * s / sides) * radius,
                        at[1] + math.sin(math.tau * s / sides) * radius * squeeze,
                        at[2] + height,
                    )
                )
                for s in range(sides)
            ]
        )
    for low, high in zip(rings, rings[1:]):
        for s in range(sides):
            t = (s + 1) % sides
            corners = [low[s % len(low)], low[t % len(low)], high[t % len(high)], high[s % len(high)]]
            corners = list(dict.fromkeys(corners))
            if len(corners) > 2:
                part.faces.new(corners)
    m._add(part, color, mat)


def cloth(m, spot, across, along, color, mat="cloth", thick=0.03, stripes=None):
    """A sheet through the points of `spot(u, v)`, u and v from 0 to 1, seen from both sides.
    `stripes` are colors that take turns across."""
    for offset, flip in ((0.0, False), (-thick, True)):
        parts = {}
        grid = [[Vector(spot(a / across, b / along)) + Vector((0, 0, offset)) for b in range(along + 1)] for a in range(across + 1)]
        for a in range(across):
            paint = stripes[a % len(stripes)] if stripes else color
            part, seen = parts.setdefault(paint, (bmesh.new(), {}))
            for b in range(along):
                corners = [(a, b), (a + 1, b), (a + 1, b + 1), (a, b + 1)]
                if flip:
                    corners.reverse()
                verts = []
                for key in corners:
                    if key not in seen:
                        seen[key] = part.verts.new(grid[key[0]][key[1]])
                    verts.append(seen[key])
                part.faces.new(verts)
        for paint, (part, _) in parts.items():
            m._add(part, paint, mat)


def arch(half, spring, rise=None, steps=10, bottom=0.0):
    """Outline (across, up) of an opening: upright sides, then a round or a pointed top."""
    rise = half if rise is None else rise
    points = [(half, bottom), (half, spring)]
    if rise > half * 1.05:
        # Two circles that meet in a point.
        radius = (half * half + rise * rise) / (2 * half)
        end = math.asin(min(rise / radius, 1.0))
        side = [(half - radius + math.cos(end * s / steps) * radius, spring + math.sin(end * s / steps) * radius) for s in range(1, steps + 1)]
        points += side + [(-y, z) for y, z in reversed(side[:-1])]
    else:
        points += [(math.cos(math.pi * s / (2 * steps)) * half, spring + math.sin(math.pi * s / (2 * steps)) * rise) for s in range(1, 2 * steps)]
    return points + [(-half, spring), (-half, bottom)]


def prism(m, outline, back, front, color, mat="paint", y=0.0):
    """An outline (across, up) that sticks out of a wall from x `back` to x `front`."""
    m.sweep([(a + y, b) for a, b in outline], line((back, 0, 0), (front, 0, 0)), color, mat)


def around(m, outline, width, back, front, color, mat="paint", y=0.0):
    """A frame of `width` around an open outline, like the stones of an arch."""
    count = len(outline)
    outer = []
    for index, (a, b) in enumerate(outline):
        before = Vector(outline[max(index - 1, 0)])
        after = Vector(outline[min(index + 1, count - 1)])
        way = (after - before).normalized()
        outer.append((a + way.y * width, b - way.x * width))
    prism(m, outer + outline[::-1], back, front, color, mat, y)


def wall_around(m, outline, half, top, back, front, color, mat="paint", bottom=0.0, y=0.0):
    """A piece of wall from -half to half with an opening in it that stands on the ground."""
    prism(m, [(half, bottom), (half, top), (-half, top), (-half, bottom)] + outline[::-1], back, front, color, mat, y)


def star(radius, points=8, inner=0.7654, turn=0.0):
    """Corners of a star. 0.7654 is the one that two squares make."""
    return [
        (
            math.cos(math.tau * s / (points * 2) + turn) * radius * (inner if s % 2 else 1.0),
            math.sin(math.tau * s / (points * 2) + turn) * radius * (inner if s % 2 else 1.0),
        )
        for s in range(points * 2)
    ]


def lattice(m, x, low, high, size, color, mat="paint", hole=0.42, inside=None):
    """A screen in the plane x with a star cut out of every square. `low` and `high` are its
    corners (y, z), `inside(y, z)` says whether a square belongs to it."""
    part = bmesh.new()
    columns = max(round((high[0] - low[0]) / size), 1)
    rows = max(round((high[1] - low[1]) / size), 1)
    wide, tall = (high[0] - low[0]) / columns, (high[1] - low[1]) / rows
    for column in range(columns):
        for row in range(rows):
            middle = (low[0] + (column + 0.5) * wide, low[1] + (row + 0.5) * tall)
            if inside and not inside(*middle):
                continue
            tips = star(hole * 2.0 / 2.0)
            rim = []
            for a, b in tips:
                reach = 0.5 / max(abs(a), abs(b))
                rim.append((a * reach, b * reach))
            count = len(tips)
            for s in range(count):
                t = (s + 1) % count
                corners = [tips[s], rim[s], rim[t], tips[t]]
                part.faces.new([part.verts.new((x, middle[0] + a * wide, middle[1] + b * tall)) for a, b in corners])
    bmesh.ops.remove_doubles(part, verts=part.verts, dist=1e-4)
    m._add(part, color, mat)


def cushion(m, center, size, color, mat="cloth", bevel=0.4):
    """A soft block."""
    m.box(center, size, color, mat, min(size) * bevel, 2)


def front(m, x, y, z, wide, tall, color, mat="paint"):
    """A thin piece of pattern on a wall: only the side that faces the room."""
    a, b = wide / 2, tall / 2
    m.face([(x, y - a, z - b), (x, y + a, z - b), (x, y + a, z + b), (x, y - a, z + b)], color, mat)


def flat(m, x, y, z, wide, deep, color, mat="cloth"):
    """A thin piece of pattern that lies on something: only its upper side."""
    a, b = wide / 2, deep / 2
    m.face([(x - a, y - b, z), (x + a, y - b, z), (x + a, y + b, z), (x - a, y + b, z)], color, mat)
