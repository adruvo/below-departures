"""Shapes for the big machines that the kit has no word for: bows, lofted bodies, digits, arrows,
and pieces that ride up and down."""

import math

import bmesh
from kit import MAT


def loft(m, rings, color, mat="paint", caps=True, closed=False):
    """A body through rings of points, all with the same count. `color` may be a function of the
    ring and the side."""
    pieces = {}
    count = len(rings[0])
    lengths = len(rings) if closed else len(rings) - 1
    for index in range(lengths):
        for side in range(count):
            paint = color(index, side) if callable(color) else color
            pieces.setdefault(paint, []).append((index, side))
    whole = bmesh.new()
    verts = [[whole.verts.new(point) for point in ring] for ring in rings]
    paints = list(pieces)
    known = set(m.mesh.verts)
    for number, paint in enumerate(paints):
        for index, side in pieces[paint]:
            a, b = verts[index], verts[(index + 1) % len(rings)]
            after = (side + 1) % count
            whole.faces.new((a[side], b[side], b[after], a[after])).material_index = number
    if caps and not closed:
        whole.faces.new(verts[0])
        whole.faces.new(verts[-1][::-1])
    bmesh.ops.recalc_face_normals(whole, faces=whole.faces)
    for number, paint in enumerate(paints):
        part = whole.copy()
        others = [face for face in part.faces if face.material_index != number]
        bmesh.ops.delete(part, geom=others, context="FACES")
        m._add(part, *(paint if isinstance(paint, tuple) else (paint, mat)))
    whole.free()
    # Pieces of different paint are one body, so that light runs on over the seam.
    bmesh.ops.remove_doubles(m.mesh, verts=[v for v in m.mesh.verts if v not in known], dist=0.00005)


def smooth(points, steps=4, closed=False):
    """A soft curve through points of two numbers."""
    count = len(points)
    found = []
    for index in range(count if closed else count - 1):
        if closed:
            a, b, c, d = (points[(index + k) % count] for k in (-1, 0, 1, 2))
        else:
            a, b, c, d = (points[min(max(index + k, 0), count - 1)] for k in (-1, 0, 1, 2))
        for step in range(steps):
            t = step / steps
            found.append(tuple(
                0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t**3)
                for p, q, r, s in zip(a, b, c, d)
            ))
    return found if closed else [*found, points[-1]]


def bow(m, curve, x, wide, thick, color, mat="paint", closed=False, edge=0.0, shift=0.0):
    """A bent bar: the curve lies across the way of the bags (y, z), the bar is `wide` along it.
    `shift` moves it outwards."""
    count = len(curve)
    rings = []
    for index, (y, z) in enumerate(curve):
        before = curve[index - 1] if index or closed else curve[index]
        after = curve[(index + 1) % count] if index < count - 1 or closed else curve[index]
        dy, dz = after[0] - before[0], after[1] - before[1]
        size = math.hypot(dy, dz)
        ny, nz = dz / size, -dy / size
        w, t = wide / 2, thick / 2
        e = min(edge, w * 0.9, t * 0.9)
        outline = ((-w, t), (w, t), (w, -t), (-w, -t))
        if e > 0:
            outline = ((-w + e, t), (w - e, t), (w, t - e), (w, -t + e), (w - e, -t), (-w + e, -t), (-w, -t + e), (-w, t - e))
        rings.append([(x + a, y + ny * (b + shift), z + nz * (b + shift)) for a, b in outline])
    loft(m, rings, color, mat, True, closed)


def oval(middle, half, power=2.0, steps=40, start=0.0, end=360.0):
    """Points (y, z) on a rounded box between circle (2) and square (more)."""
    whole = abs(end - start) >= 360
    found = []
    for step in range(steps if whole else steps + 1):
        angle = math.radians(start + (end - start) * step / steps)
        c, s = math.cos(angle), math.sin(angle)
        found.append((
            middle[0] + half[0] * math.copysign(abs(c) ** (2 / power), c),
            middle[1] + half[1] * math.copysign(abs(s) ** (2 / power), s),
        ))
    return found


def round_way(x0, x1, y0, y1, radius, steps=4):
    """A path around a rectangle with round corners, for `Model.sweep` with caps off."""
    path = []
    for cx, cy, start in ((x1 - radius, y1 - radius, 0), (x0 + radius, y1 - radius, 90), (x0 + radius, y0 + radius, 180), (x1 - radius, y0 + radius, 270)):
        for step in range(steps + 1):
            angle = math.radians(start + 90 * step / steps)
            path.append(((cx + math.cos(angle) * radius, cy + math.sin(angle) * radius, 0), math.degrees(angle) + 90))
    return [*path, path[0]]


SEGMENTS = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}


def digits(m, text, height, color, mat="lamp", bar=0.16):
    """Numbers of seven bars, flat on x and y around the place of the model, read from +y down."""
    wide = height * 0.52
    step = wide + height * 0.24
    thick = height * bar
    left = -(len(text) - 1) * step / 2
    for index, digit in enumerate(text):
        x = left + index * step
        for name in SEGMENTS[digit]:
            up = {"a": 1, "g": 0, "d": -1}.get(name)
            if up is not None:
                m.box((x, up * (height - thick) / 2, 0), (wide - thick, thick, 0.012), color, mat, 0)
            else:
                side = 1 if name in "bc" else -1
                high = 1 if name in "bf" else -1
                m.box((x + side * (wide - thick) / 2, high * (height - thick) / 4, 0), (thick, (height - thick) / 2 + thick * 0.4, 0.012), color, mat, 0)


def arrow(m, center, size, color, mat="lamp", turn=0.0, thick=0.014, slim=1.0):
    """A flat arrow on x and y that points to +x before it is turned."""
    s = size / 2
    shaft, head, neck = 0.17 * s * slim, 0.62 * s * slim, s - 0.9 * s * slim
    shape = ((-s, -shaft), (neck, -shaft), (neck, -head), (s, 0), (neck, head), (neck, shaft), (-s, shaft))
    c, d = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    m.slab([(center[0] + x * c - y * d, center[1] + x * d + y * c) for x, y in shape], center[2], center[2] + thick, color, mat)


def chevron(m, center, size, color, mat="lamp", turn=0.0, thick=0.012):
    """The head of an arrow, open at its back."""
    s = size / 2
    shape = ((-0.5 * s, -s), (0.0, -s), (0.6 * s, 0), (0.0, s), (-0.5 * s, s), (0.1 * s, 0))
    c, d = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    m.slab([(center[0] + x * c - y * d, center[1] + x * d + y * c) for x, y in shape], center[2], center[2] + thick, color, mat)


class riding:
    """Everything built inside rides `far` up when a bag is carried, see CAR in machine.gdshaderinc."""

    def __init__(self, m, far):
        self.m, self.far = m, far

    def __enter__(self):
        self.known = set(self.m.mesh.faces)

    def __exit__(self, *_):
        for face in self.m.mesh.faces:
            if face not in self.known:
                for loop in face.loops:
                    # Stored upside down, see Model._add.
                    loop[self.m.uv].uv = (0.0, 1.0 - self.far)
                    loop[self.m.info].uv = (0, 1.0 - MAT["car"])
