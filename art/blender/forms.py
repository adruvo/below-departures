"""Round and flat forms on top of kit.py: turned profiles, hoops, bent rods, small panes.

They follow `Model.at` like every other piece.
"""

import math

import bmesh
from kit import MAT
from mathutils import Matrix, Vector
from shapes import loft, smooth


def turned(m, center, profile, color, mat="paint", sides=16, flutes=0, depth=0.0, start=0.0, end=360.0):
    """An outline of (radius, height) pairs turned around z. With `flutes` the radius waves."""
    part = bmesh.new()
    full = abs(end - start - 360.0) < 1e-6
    count = sides if full else sides + 1
    rings = []
    for radius, z in profile:
        ring = []
        for step in range(count):
            angle = math.radians(start + (end - start) * step / sides)
            wide = radius * (1.0 - depth * (0.5 + 0.5 * math.cos(flutes * angle))) if flutes else radius
            ring.append(part.verts.new((center[0] + math.cos(angle) * wide, center[1] + math.sin(angle) * wide, center[2] + z)))
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        for step in range(sides):
            following = (step + 1) % count
            part.faces.new((low[step], low[following], high[following], high[step]))
    bmesh.ops.remove_doubles(part, verts=part.verts, dist=0.0002)
    m._add(part, color, mat)


def hoop(m, center, radius, thick, color, mat="metal", facing="x", sides=20, around=6, start=0.0, end=360.0, squash=1.0):
    """A ring of round bar. It lies flat with facing z and hangs on a wall with facing x."""
    part = bmesh.new()
    full = abs(end - start - 360.0) < 1e-6
    count = sides if full else sides + 1
    rings = []
    for step in range(count):
        angle = math.radians(start + (end - start) * step / sides)
        ring = []
        for turn in range(around):
            bar = math.tau * turn / around
            reach, lift = radius + math.cos(bar) * thick, math.sin(bar) * thick * squash
            a, b = math.cos(angle) * reach, math.sin(angle) * reach
            place = {"x": (lift, a, b), "y": (a, -lift, b), "z": (a, b, lift)}[facing]
            ring.append(part.verts.new(Vector(center) + Vector(place)))
        rings.append(ring)
    for step in range(sides):
        near, far = rings[step], rings[(step + 1) % count]
        for turn in range(around):
            following = (turn + 1) % around
            part.faces.new((near[turn], far[turn], far[following], near[following]))
    bmesh.ops.recalc_face_normals(part, faces=part.faces)
    m._add(part, color, mat)


def rod(m, points, radius, color, mat="metal", sides=8):
    """A pipe through all points, with elbows where it bends."""
    for start, end in zip(points, points[1:]):
        m.tube(start, end, radius, color, mat, sides)
    for point in points[1:-1]:
        m.ball(point, (radius * 2.05,) * 3, color, mat, max(sides, 6))


def disc(m, center, radius, thick, color, mat="paint", sides=24):
    """A round plate on a wall, its face to the room at +x."""
    x, y, z = center
    m.tube((x, y, z), (x + thick, y, z), radius, color, mat, sides)


def around(center, radius, count, start=0.0, end=360.0):
    """Places on a circle on the wall: (angle, y, z)."""
    whole = abs(end - start - 360.0) < 1e-6
    steps = count if whole else count - 1
    for step in range(count):
        angle = start + (end - start) * step / steps
        yield angle, center[0] + math.cos(math.radians(angle)) * radius, center[1] + math.sin(math.radians(angle)) * radius


def pane(m, center, size, color, mat="window", facing="front"):
    """Two triangles in front of a wall. `facing`: front +x, back -x, left +y, right -y, up."""
    wide, high = size[0] / 2, size[1] / 2
    across, up = {
        "front": ((0, 1, 0), (0, 0, 1)),
        "back": ((0, -1, 0), (0, 0, 1)),
        "left": ((-1, 0, 0), (0, 0, 1)),
        "right": ((1, 0, 0), (0, 0, 1)),
        "up": ((1, 0, 0), (0, 1, 0)),
    }[facing]
    across, up, center = Vector(across) * wide, Vector(up) * high, Vector(center)
    m.face([center - across - up, center + across - up, center + across + up, center - across + up], color, mat)


def rock(m, center, size, color, mat, rng, sides=7, levels=3, lean=0.0, top=0.35):
    """A broken block with flat sides: ice, stone. Faces keep hard edges."""
    rings = []
    for level in range(levels + 1):
        share = level / levels
        wide = 1.0 - (1.0 - top) * share**1.3
        ring = []
        for step in range(sides):
            angle = math.tau * (step + rng.uniform(-0.3, 0.3)) / sides
            reach = wide * rng.uniform(0.78, 1.12) * 0.5
            lift = share + (rng.uniform(-0.1, 0.1) if 0 < level else 0.0)
            ring.append(Vector((center[0] + math.cos(angle) * reach * size[0] + lean * share, center[1] + math.sin(angle) * reach * size[1], center[2] + lift * size[2])))
        rings.append(ring)
    flat = []
    for low, high in zip(rings, rings[1:]):
        for step in range(sides):
            following = (step + 1) % sides
            flat.append((low[step], low[following], high[following]))
            flat.append((low[step], high[following], high[step]))
    peak = sum(rings[-1], Vector()) / sides + Vector((0, 0, size[2] * 0.08))
    for step in range(sides):
        flat.append((rings[-1][step], rings[-1][(step + 1) % sides], peak))
    facets(m, flat, color, mat)


def facets(m, faces, color, mat="paint"):
    """Loose flat faces. They share no corner, so every edge stays hard."""
    part = bmesh.new()
    for face in faces:
        part.faces.new([part.verts.new(point) for point in face])
    m._add(part, color, mat)


def calm(m, limit=0.24, low=None, high=None, free=0.9):
    """Bags are the color of the hall, so what stands next to them stays pale. No face keeps more
    saturation than `limit`; with `low` and `high` the limit grows to `free` between these heights.
    What glows keeps its color. What is added afterwards does too: signs."""
    glows = {MAT["lamp"], MAT["screen"], MAT["window"]}
    for face in m.mesh.faces:
        if round(1.0 - face.loops[0][m.info].uv.y) in glows:
            continue
        most = limit
        if low is not None:
            share = (face.calc_center_median().z - low) / (high - low)
            most += (free - limit) * min(max(share, 0.0), 1.0)
        for loop in face.loops:
            paint = [max(channel, 0.0) ** (1 / 2.2) for channel in loop[m.color][:3]]
            top, bottom = max(paint), min(paint)
            if top <= 0.0 or (top - bottom) / top <= most:
                continue
            grey = 0.3 * paint[0] + 0.59 * paint[1] + 0.11 * paint[2]
            keep = most * grey / ((top - bottom) - most * (top - grey))
            loop[m.color] = (*((grey + (channel - grey) * keep) ** 2.2 for channel in paint), 1.0)
    return m


def insert(m, other, x=0.0, y=0.0, z=0.0, turn=0.0, tilt=0.0, roll=0.0, size=1.0):
    """Puts a whole model into another one and uses it up."""
    place = (
        Matrix.Translation((x, y, z))
        @ Matrix.Rotation(math.radians(turn), 4, "Z")
        @ Matrix.Rotation(math.radians(tilt), 4, "Y")
        @ Matrix.Rotation(math.radians(roll), 4, "X")
        @ Matrix.Scale(size, 4)
    )
    copies = {vert: m.mesh.verts.new(place @ vert.co) for vert in other.mesh.verts}
    for face in other.mesh.faces:
        made = m.mesh.faces.new([copies[vert] for vert in face.verts])
        made.smooth = True
        for loop, origin in zip(made.loops, face.loops):
            loop[m.color] = origin[other.color]
            loop[m.uv].uv = origin[other.uv].uv
            loop[m.info].uv = origin[other.info].uv
    other.mesh.free()


def triangles(models):
    """Tells how heavy each model is, for the limits in the brief of the art."""
    for model in models:
        count = sum(len(face.verts) - 2 for face in model.mesh.faces)
        print(f"TRI {model.name}: {count}")
    return models


def hose(m, points, sizes, color, mat="paint", sides=10, flat=1.0, closed=False, steps=3, caps=True):
    """One smooth skin along a curve through `points`, with a radius for each of them. `flat` squeezes
    it upright. A size of 0 closes an end in a tip."""
    knots = [(*point, size) for point, size in zip(points, sizes)]
    path = smooth(knots, steps, closed)
    count = len(path)
    rings, side = [], None
    for index, (x, y, z, size) in enumerate(path):
        before = path[index - 1] if index or closed else path[index]
        after = path[(index + 1) % count] if index < count - 1 or closed else path[index]
        way = (Vector(after[:3]) - Vector(before[:3])).normalized()
        if side is None:
            side = way.cross(Vector((0, 0, 1)))
            if side.length < 0.01:
                side = Vector((0, 1, 0))
        side = (side - way * side.dot(way)).normalized()
        up = side.cross(way)
        size = max(size, 0.0004)
        ring = []
        for step in range(sides):
            angle = math.tau * step / sides
            away = side * math.cos(angle) * size + up * math.sin(angle) * size
            ring.append((x + away.x, y + away.y, z + away.z * flat))
        rings.append(ring)
    loft(m, rings, color, mat, caps, closed)
