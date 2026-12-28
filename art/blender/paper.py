"""Paper and what is drawn on it: sheets that lean, bend or are folded, and ink that follows them.

A sheet is told by `spot(u, v)`, u from 0 at the left to 1 at the right and v from 0 at the foot to 1 at
the head, as seen from its front. Ink and patches are given in the same two numbers.
"""

import math

import bmesh
from mathutils import Vector
from shapes import smooth

GLYPHS = {
    "0": [[(0.5, 1.0), (0.1, 0.8), (0.05, 0.5), (0.1, 0.2), (0.5, 0.0), (0.9, 0.2), (0.95, 0.5), (0.9, 0.8), (0.5, 1.0)]],
    "1": [[(0.14, 0.7), (0.56, 0.98)], [(0.56, 1.0), (0.56, 0.0)]],
    "2": [[(0.08, 0.74), (0.24, 0.95), (0.55, 1.0), (0.85, 0.84), (0.82, 0.56), (0.45, 0.26), (0.06, 0.0)], [(0.06, 0.0), (0.5, 0.0), (0.95, 0.0)]],
    "3": [[(0.1, 0.86), (0.46, 1.0), (0.86, 0.84), (0.8, 0.62), (0.42, 0.54), (0.88, 0.42), (0.92, 0.16), (0.5, 0.0), (0.08, 0.12)]],
    "4": [[(0.66, 1.0), (0.05, 0.32)], [(0.05, 0.32), (0.98, 0.32)], [(0.72, 0.62), (0.72, 0.0)]],
    "5": [[(0.9, 1.0), (0.2, 1.0), (0.14, 0.56), (0.48, 0.64), (0.82, 0.54), (0.92, 0.3), (0.76, 0.07), (0.4, 0.0), (0.06, 0.12)]],
    "6": [[(0.84, 0.96), (0.46, 0.9), (0.16, 0.62), (0.07, 0.3), (0.24, 0.05), (0.6, 0.0), (0.88, 0.16), (0.88, 0.42), (0.6, 0.55), (0.28, 0.48), (0.1, 0.3)]],
    "7": [[(0.06, 1.0), (0.94, 1.0)], [(0.94, 1.0), (0.36, 0.0)]],
    "8": [[(0.5, 0.54), (0.16, 0.66), (0.16, 0.9), (0.5, 1.0), (0.84, 0.9), (0.84, 0.66), (0.5, 0.54), (0.1, 0.4), (0.06, 0.13), (0.5, 0.0), (0.94, 0.13), (0.9, 0.4), (0.5, 0.54)]],
    "9": [[(0.92, 0.72), (0.6, 0.46), (0.16, 0.52), (0.08, 0.8), (0.45, 1.0), (0.88, 0.9), (0.94, 0.6), (0.8, 0.2), (0.44, 0.0)]],
}
"""Strokes of what is written large, on a square of 0 to 1."""


def leaning(wide, high, tilt=14.0, foot=(0.0, 0.0, 0.0), curl=0.0, folds=0, depth=0.0, roll=0.0):
    """A sheet that faces -y and leans back by `tilt` degrees. `curl` bends its head forward, `folds`
    are ridges `depth` deep across it, `roll` turns it on its foot."""
    lean, turned = math.radians(tilt), math.radians(roll)

    def spot(u, v):
        across, up = (u - 0.5) * wide, v * high
        ahead = curl * v * v * high
        if folds:
            share = u * folds
            ahead += depth * (1.0 - abs((share % 2.0) - 1.0))
        x = across * math.cos(turned) - up * math.sin(turned)
        tall = across * math.sin(turned) + up * math.cos(turned)
        return Vector((foot[0] + x, foot[1] + math.sin(lean) * tall - math.cos(lean) * ahead, foot[2] + math.cos(lean) * tall + math.sin(lean) * ahead))

    return spot


class Sheet:
    def __init__(self, m, spot, size, cuts=()):
        """`size` is width and height, for ink that is as wide across as along. `cuts` are the places
        (u) of folds that nothing drawn may bridge."""
        self.m, self.spot, self.size, self.cuts = m, spot, size, tuple(cuts)

    def on(self, u, v, lift=0.0):
        step = 0.004
        a, b = max(u - step, 0.0), min(u + step, 1.0)
        for cut in self.cuts:
            if a < cut < b:
                a, b = (cut, b) if u >= cut else (a, cut)
        c, d = max(v - step, 0.0), min(v + step, 1.0)
        across = Vector(self.spot(b, v)) - Vector(self.spot(a, v))
        up = Vector(self.spot(u, d)) - Vector(self.spot(u, c))
        return Vector(self.spot(u, v)) + across.cross(up).normalized() * lift

    def body(self, color, columns=1, rows=6, back=None, mat="cloth", thick=0.004, rim=None):
        """The paper itself. `rim(v)` moves its left edge, for a page that was torn out."""
        rim = rim or (lambda v: 0.0)

        def grid(lift):
            found = []
            for b in range(rows + 1):
                v = b / rows
                left = rim(v)
                found.append([self.on(left + (1.0 - left) * a / columns, v, lift) for a in range(columns + 1)])
            return found

        front, behind = grid(0.0), grid(-thick)
        for faces, paint in ((front, color), (behind, back or color)):
            part = bmesh.new()
            verts = [[part.verts.new(point) for point in row] for row in faces]
            for low, high in zip(verts, verts[1:]):
                for a in range(columns):
                    corners = (low[a], low[a + 1], high[a + 1], high[a])
                    part.faces.new(corners if faces is front else corners[::-1])
            self.m._add(part, paint, mat)
        part = bmesh.new()
        edge = [(b, 0) for b in range(rows, -1, -1)] + [(0, a) for a in range(1, columns + 1)]
        edge += [(b, columns) for b in range(1, rows + 1)] + [(rows, a) for a in range(columns - 1, 0, -1)]
        pairs = [(part.verts.new(front[b][a]), part.verts.new(behind[b][a])) for b, a in edge]
        for (near, far), (over, beyond) in zip(pairs, pairs[1:] + pairs[:1]):
            part.faces.new((near, far, beyond, over))
        self.m._add(part, color, mat)

    def patch(self, outline, color, mat="cloth", lift=0.0012):
        """A flat shape. Where a fold goes through it, it is folded too."""
        bounds = [-1.0, *self.cuts, 2.0]
        for low, high in zip(bounds, bounds[1:]):
            piece = _clipped(_clipped(outline, low, 1), high, -1)
            if len(piece) < 3:
                continue
            area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(piece, piece[1:] + piece[:1]))
            if abs(area) < 1e-7:
                continue
            piece = piece if area > 0 else piece[::-1]
            inside = (max(low, 0.0) + 1e-5, min(high, 1.0) - 1e-5)
            part = bmesh.new()
            face = part.faces.new([part.verts.new(self.on(min(max(u, inside[0]), inside[1]), v, lift)) for u, v in piece])
            bmesh.ops.triangulate(part, faces=[face])
            self.m._add(part, color, mat)

    def stroke(self, points, width, color, mat="cloth", lift=0.002, soft=0):
        """Ink along a line, `width` in the measure of the sheet's size. `soft` rounds it."""
        if soft:
            points = smooth(points, soft)
        points = self._folded(points)
        wide, high = self.size
        flat = [Vector((u * wide, v * high)) for u, v in points]
        flat = [flat[0]] + [here for last, here in zip(flat, flat[1:]) if (here - last).length > 1e-5]
        if len(flat) < 2:
            return
        part = bmesh.new()
        rows = []
        for index, here in enumerate(flat):
            before, after = flat[max(index - 1, 0)], flat[min(index + 1, len(flat) - 1)]
            way = (after - before).normalized()
            side = Vector((-way.y, way.x)) * width / 2
            ends = way * (width * 0.4 if index == len(flat) - 1 else -width * 0.4 if index == 0 else 0.0)
            rows.append([part.verts.new(self.on(min(max(p.x / wide, 0.0), 1.0), min(max(p.y / high, 0.0), 1.0), lift)) for p in (here + ends + side, here + ends - side)])
        for (a, b), (c, d) in zip(rows, rows[1:]):
            part.faces.new((a, b, d, c))
        self.m._add(part, color, mat)

    def _folded(self, points):
        found = [points[0]]
        for a, b in zip(points, points[1:]):
            crossed = [cut for cut in self.cuts if min(a[0], b[0]) < cut < max(a[0], b[0])]
            for cut in sorted(crossed, reverse=a[0] > b[0]):
                found.append((cut, a[1] + (b[1] - a[1]) * (cut - a[0]) / (b[0] - a[0])))
            found.append(b)
        return found

    def ring(self, middle, radius, width, color, steps=16, start=0.0, end=360.0, **more):
        wide, high = self.size
        self.stroke([
            (middle[0] + math.cos(math.radians(start + (end - start) * s / steps)) * radius / wide,
             middle[1] + math.sin(math.radians(start + (end - start) * s / steps)) * radius / high)
            for s in range(steps + 1)
        ], width, color, **more)

    def dot(self, middle, radius, color, sides=10, squash=1.0, **more):
        wide, high = self.size
        self.patch([
            (middle[0] + math.cos(math.tau * s / sides) * radius / wide, middle[1] + math.sin(math.tau * s / sides) * radius * squash / high)
            for s in range(sides)
        ], color, **more)

    def number(self, text, corner, height, width, color, lean=0.0, **more):
        """Digits with their lower left corner at `corner` (u, v), `height` in the measure of the sheet."""
        wide, high = self.size
        for index, digit in enumerate(text):
            for line in GLYPHS[digit]:
                points = [((corner[0] + ((a * 0.62 + index * 0.82 + lean * b) * height) / wide), corner[1] + b * height / high) for a, b in line]
                self.stroke(points, width, color, soft=3 if len(points) > 3 else 0, **more)

    def writing(self, rng, start, end, height, width, color, slope=0.0, lift=0.002):
        """A line in somebody's hand: round words that no one can read, which is how K. Brandt wrote."""
        wide, high = self.size
        u, stop = start[0], end
        while u < stop - 0.03:
            size = min(rng.uniform(0.07, 0.19), stop - u)
            count = max(round(size * wide / (height * 0.5)), 2)
            step, line = size / count, []
            for letter in range(count):
                tall = 1.25 if letter == 0 or rng.random() < 0.18 else rng.uniform(0.45, 0.62)
                for part in range(6):
                    turn = math.tau * part / 6
                    rise = tall * (1.0 - math.cos(turn)) / 2
                    # A pen goes back a little at the top of every letter.
                    ahead = letter + part / 6 + 0.26 * math.sin(turn)
                    line.append((u + step * ahead + 0.2 * rise * height / wide, start[1] + slope * (u - start[0]) + rise * height / high))
            self.stroke(line, width, color, lift=lift)
            u += size + 0.024


def _clipped(outline, limit, sign):
    found = []
    for a, b in zip(outline, outline[1:] + outline[:1]):
        inside, after = (a[0] - limit) * sign >= 0, (b[0] - limit) * sign >= 0
        if inside:
            found.append(a)
        if inside != after:
            share = (limit - a[0]) / (b[0] - a[0])
            found.append((limit, a[1] + (b[1] - a[1]) * share))
    return found
