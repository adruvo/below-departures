"""The building, the apron and what drives and flies there. Material "shell" takes the color of
the airline or of the jacket, given by the view."""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from kit import DARK, GRAPHITE, LIMBS, STEEL, WHITE, YELLOW, Model, export, line  # noqa: E402
from machines import person  # noqa: E402

TINT = "ffffff"
GLASS = "0d1a26"


def ring(radius_y, radius_z, sides=20):
    return [
        (math.cos(math.tau * step / sides) * radius_y, math.sin(math.tau * step / sides) * radius_z)
        for step in range(sides)
    ]


def hull(m, stations, color, mat="paint", low=None):
    """A body through (x, radius_y, radius_z, height) stations. `low` paints the belly."""
    sides = 24
    for index in range(len(stations) - 1):
        a, b = stations[index], stations[index + 1]
        for step in range(sides):
            angles = (math.tau * step / sides, math.tau * (step + 1) / sides)
            points = []
            for (x, ry, rz, z), angle in ((a, angles[0]), (b, angles[0]), (b, angles[1]), (a, angles[1])):
                points.append((x, math.cos(angle) * ry, z + math.sin(angle) * rz))
            belly = low and math.sin(sum(angles) / 2) < -0.45
            quad(m, points, low if belly else color, "paint" if belly else mat)


def quad(m, points, color, mat):
    import bmesh

    part = bmesh.new()
    corners = []
    for point in points:
        if all((point[0] - c.co.x) ** 2 + (point[1] - c.co.y) ** 2 + (point[2] - c.co.z) ** 2 > 1e-10 for c in corners):
            corners.append(part.verts.new(point))
    if len(corners) > 2:
        part.faces.new(corners)
        m._add(part, color, mat)
    else:
        part.free()


def weld(m):
    import bmesh

    bmesh.ops.remove_doubles(m.mesh, verts=m.mesh.verts, dist=0.0004)
    bmesh.ops.recalc_face_normals(m.mesh, faces=m.mesh.faces)


def wing(m, root, tip, chord, end, thick, color, mat="paint"):
    """Flat tapered wing from root (x, y, z) to tip, front edge given, chords along -x."""
    (rx, ry, rz), (tx, ty, tz) = root, tip
    sections = []
    for x, y, z, c, t in ((rx, ry, rz, chord, thick), (tx, ty, tz, end, thick * 0.5)):
        sections.append([
            (x, y, z), (x - c * 0.25, y, z + t), (x - c * 0.7, y, z + t * 0.7), (x - c, y, z),
            (x - c * 0.7, y, z - t * 0.3), (x - c * 0.25, y, z - t * 0.5),
        ])
    count = 6
    for step in range(count):
        following = (step + 1) % count
        quad(m, (sections[0][step], sections[1][step], sections[1][following], sections[0][following]), color, mat)
    quad(m, sections[1][:4], color, mat)
    quad(m, (sections[1][3], sections[1][4], sections[1][5], sections[1][0]), color, mat)


def fin(m, x, z, height, chord, sweep):
    points = [(x, z), (x - sweep, z + height), (x - sweep - chord * 0.55, z + height), (x - chord, z)]
    for side in (-1, 1):
        # Each side seen from outside, so the two run opposite ways.
        around = points if side > 0 else points[::-1]
        quad(m, [(px, side * 0.05, pz) for px, pz in around], TINT, "shell")
    for (ax, az), (bx, bz) in zip(points, points[1:] + points[:1]):
        quad(m, ((ax, -0.05, az), (bx, -0.05, bz), (bx, 0.05, bz), (ax, 0.05, az)), TINT, "shell")


def gear(m, x, y, z, radius=0.17):
    m.tube((x, y, z), (x, y, radius), 0.04, STEEL, "metal", 8)
    for side in (-0.09, 0.09):
        m.tube((x, y + side - 0.05, radius), (x, y + side + 0.05, radius), radius, DARK, "rubber", 14, bevel=0.02)


def windows(m, start, end, radius_y, height, step=0.3, skip=()):
    x = start
    while x > end:
        if not any(abs(x - gap) < 0.25 for gap in skip):
            for side in (-1, 1):
                m.box((x, side * radius_y, height), (0.13, 0.03, 0.17), GLASS, "window", 0.012)
        x -= step


def door(m, x, y, z, high=0.62):
    m.box((x, y, z), (0.34, 0.04, high), "d9d5ca", "paint", 0.012)


def cockpit(m, sections, front, back, angles):
    """Panes that lie on the hull between two places along it. `sections` are those of hull()."""
    def skin(x, angle):
        for (xa, ya, za, ca), (xb, yb, zb, cb) in zip(sections, sections[1:]):
            if xb <= x <= xa:
                share = (xa - x) / (xa - xb)
                wide, high, middle = (a + (b - a) * share for a, b in ((ya, yb), (za, zb), (ca, cb)))
                turn = math.radians(angle)
                return x, wide * 1.025 * math.sin(turn), middle + high * 1.025 * math.cos(turn)
        raise ValueError(x)
    # The hull bends both ways: a flat pane would cut into it.
    steps = 6
    for start, end in angles:
        for side in (-1, 1):
            for along in range(steps):
                for around in range(steps):
                    corners = []
                    for a, b in ((0, 0), (0, 1), (1, 1), (1, 0)):
                        x = front + (back - front) * (along + a) / steps
                        x, y, z = skin(x, start + (end - start) * (around + b) / steps)
                        corners.append((x, side * y, z))
                    quad(m, corners if side > 0 else corners[::-1], GLASS, "window")


def jet():
    m = Model("plane_jet")
    r = 0.88
    sections = [(4.0, 0.02, 0.02, 1.32), (3.86, 0.3, 0.28, 1.34), (3.55, 0.56, 0.54, 1.4), (3.0, 0.78, 0.78, 1.46), (2.3, r, r, 1.5),
             (-1.6, r, r, 1.5), (-2.7, 0.7, 0.7, 1.64), (-3.6, 0.36, 0.38, 1.86), (-4.15, 0.1, 0.12, 2.02), (-4.2, 0.01, 0.01, 2.02)]
    hull(m, sections, WHITE, low="c9ccd1")
    weld(m)
    cockpit(m, sections, 3.5, 3.12, ((3, 30), (34, 58)))
    windows(m, 2.2, -1.9, 0.872, 1.62, skip=(2.0, -1.6))
    door(m, 2.0, 0.875, 1.52)
    door(m, -1.6, 0.86, 1.55)
    # Cargo door at the front, where the loader comes.
    m.box((1.25, -0.72, 0.95), (0.8, 0.06, 0.5), "8f959e", "paint", 0.012)
    m.box((0.2, 0, 0.98), (2.4, 1.3, 0.4), "c9ccd1", "paint", 0.18, 3)
    for side in (-1, 1):
        wing(m, (1.1, side * 0.6, 1.0), (-0.42, side * 2.86, 1.26), 1.9, 0.62, 0.13, "dfe2e6")
        wing(m, (-3.0, side * 0.2, 2.02), (-3.8, side * 1.5, 2.12), 0.95, 0.45, 0.06, "dfe2e6")
        m.box((-0.71, side * 2.88, 1.49), (0.5, 0.05, 0.46), TINT, "shell", 0.02)
        m.tube((0.85, side * 1.5, 0.68), (-0.35, side * 1.5, 0.7), 0.36, TINT, "shell", 20, 0.25, bevel=0.03)
        m.tube((0.86, side * 1.5, 0.68), (0.8, side * 1.5, 0.68), 0.3, DARK, "metal", 20)
        m.tube((0.95, side * 1.5, 0.68), (0.8, side * 1.5, 0.68), 0.02, STEEL, "metal", 12, 0.1)
        m.tube((-0.34, side * 1.5, 0.7), (-0.5, side * 1.5, 0.7), 0.17, STEEL, "metal", 14, 0.1)
        m.box((0.2, side * 1.5, 1.0), (0.7, 0.07, 0.22), "dfe2e6", "paint", 0.02)
        gear(m, -0.4, side * 0.62, 0.9)
    gear(m, 2.75, 0, 0.8, 0.14)
    fin(m, -2.55, 2.05, 1.55, 1.35, 0.85)
    m.box((0.35, 0, 1.2), (3.9, 1.774, 0.05), TINT, "shell", 0)
    m.box((-0.2, 0, 2.36), (3.3, 0.5, 0.06), TINT, "shell", 0.02)
    m.tube((0.3, 0, 2.38), (0.3, 0, 2.45), 0.05, "ff3b2f", "lamp", 10, 0.03)
    return m


def prop():
    m = Model("plane_prop")
    sections = [(3.1, 0.02, 0.02, 1.1), (2.95, 0.28, 0.28, 1.12), (2.6, 0.52, 0.52, 1.16), (2.0, 0.68, 0.7, 1.22), (1.4, 0.72, 0.76, 1.25),
             (-1.0, 0.72, 0.76, 1.25), (-2.2, 0.46, 0.5, 1.42), (-3.1, 0.18, 0.2, 1.6), (-3.3, 0.02, 0.02, 1.62)]
    hull(m, sections, WHITE, low="c9ccd1")
    weld(m)
    cockpit(m, sections, 2.52, 2.12, ((3, 30), (34, 58)))
    windows(m, 1.3, -1.2, 0.712, 1.38, 0.38, (-0.9,))
    door(m, -0.9, 0.712, 1.26, 0.56)
    m.box((1.3, -0.62, 0.9), (0.62, 0.06, 0.42), "8f959e", "paint", 0.012)
    for side in (-1, 1):
        wing(m, (0.75, side * 0.1, 2.02), (0.5, side * 2.9, 2.09), 1.25, 0.72, 0.14, TINT, "shell")
        m.tube((1.1, side * 1.25, 1.86), (-0.55, side * 1.25, 1.92), 0.25, WHITE, "paint", 16, 0.12, bevel=0.03)
        m.tube((1.24, side * 1.25, 1.86), (1.1, side * 1.25, 1.86), 0.04, STEEL, "metal", 12, 0.13)
        m.tube((0.1, side * 0.55, 0.95), (0.1, side * 0.72, 0.4), 0.05, STEEL, "metal", 8)
        gear(m, 0.1, side * 0.75, 0.6, 0.18)
        wing(m, (-2.45, side * 0.02, 2.62), (-2.75, side * 1.25, 2.64), 0.75, 0.45, 0.06, TINT, "shell")
    gear(m, 2.15, 0, 0.7, 0.14)
    fin(m, -2.0, 1.72, 0.95, 1.15, 0.5)
    m.box((0.2, 0, 1.04), (2.4, 1.46, 0.07), TINT, "shell", 0)
    m.box((-1.05, 0, 1.93), (0.9, 0.4, 0.06), TINT, "shell", 0.02)
    m.tube((0.0, 0, 2.02), (0.0, 0, 2.12), 0.05, "ff3b2f", "lamp", 10, 0.03)
    return m


def propeller():
    m = Model("propeller")
    for turn in range(4):
        m.at(0, 0, 0, 0, 0, turn * 90)
        m.box((0, 0, 0.32), (0.03, 0.1, 0.56), DARK, "paint", 0.012)
        m.box((0, 0, 0.57), (0.034, 0.104, 0.07), YELLOW, "paint", 0.008)
    m.at()
    m.ball((0.02, 0, 0), (0.16, 0.16, 0.16), STEEL, "metal", 10)
    return m


def jumbo():
    m = Model("plane_jumbo")
    sections = [(4.5, 0.02, 0.02, 1.62), (4.3, 0.42, 0.44, 1.68), (3.9, 0.8, 0.92, 1.84), (3.2, 1.02, 1.24, 1.98), (2.4, 1.08, 1.34, 2.02),
             (-1.8, 1.08, 1.34, 2.02), (-3.0, 0.84, 0.98, 2.24), (-4.1, 0.42, 0.48, 2.6), (-4.7, 0.05, 0.06, 2.8)]
    hull(m, sections, WHITE, low="c9ccd1")
    weld(m)
    cockpit(m, sections, 4.02, 3.66, ((3, 30), (34, 58)))
    windows(m, 2.9, -2.3, 1.076, 1.92, skip=(2.6, -1.9))
    windows(m, 2.6, -1.6, 0.9, 2.74)
    door(m, 2.6, 1.08, 1.82)
    door(m, -1.9, 1.06, 1.86)
    m.box((1.4, -0.9, 1.14), (0.9, 0.06, 0.56), "8f959e", "paint", 0.012)
    m.box((0.2, 0, 1.12), (3.0, 1.7, 0.5), "c9ccd1", "paint", 0.2, 3)
    for side in (-1, 1):
        wing(m, (1.4, side * 0.7, 1.24), (-0.7, side * 2.9, 1.62), 2.6, 0.7, 0.18, "dfe2e6")
        wing(m, (-3.3, side * 0.2, 2.7), (-4.2, side * 1.75, 2.86), 1.1, 0.5, 0.07, "dfe2e6")
        for y, x in ((1.42, 1.05), (2.35, 0.25)):
            m.tube((x, side * y, 0.86), (x - 1.1, side * y, 0.88), 0.36, TINT, "shell", 20, 0.24, bevel=0.03)
            m.tube((x + 0.01, side * y, 0.86), (x - 0.05, side * y, 0.86), 0.3, DARK, "metal", 20)
            m.box((x - 0.6, side * y, 1.22), (0.6, 0.07, 0.24), "dfe2e6", "paint", 0.02)
        gear(m, -0.3, side * 0.7, 1.1, 0.2)
        gear(m, -0.85, side * 0.7, 1.1, 0.2)
    gear(m, 3.1, 0, 1.0, 0.17)
    fin(m, -2.9, 2.95, 1.7, 1.6, 1.0)
    m.box((0.3, 0, 1.56), (4.2, 2.172, 0.07), TINT, "shell", 0)
    m.box((-0.0, 0, 3.34), (3.6, 0.62, 0.06), TINT, "shell", 0.02)
    m.tube((0.3, 0, 3.36), (0.3, 0, 3.44), 0.05, "ff3b2f", "lamp", 10, 0.03)
    return m


def loader():
    """Belt truck between the chute and the cargo door. Front (+x) at the plane."""
    m = Model("loader")
    m.box((-0.35, 0, 0.3), (1.5, 0.62, 0.26), YELLOW, "paint", 0.05, 2)
    m.box((-0.8, 0.0, 0.5), (0.4, 0.5, 0.16), GRAPHITE, "paint", 0.03)
    for x in (-0.85, 0.2):
        for y in (-0.32, 0.32):
            m.tube((x, y - 0.06, 0.16), (x, y + 0.06, 0.16), 0.16, DARK, "rubber", 14, bevel=0.02)
    m.strip(line((-1.25, 0, 0.0), (1.1, 0, 0.42)), 0.4, 0.55, 0)
    for side in (-1, 1):
        m.sweep([(-0.03, -0.1), (0.03, -0.1), (0.03, 0.06), (-0.03, 0.06)],
                [((x, side * 0.24, z + 0.55), 0) for x, _, z in ((-1.25, 0, 0), (1.1, 0, 0.42))], YELLOW)
    m.tube((0.5, 0.2, 0.4), (0.75, 0.2, 0.85), 0.03, STEEL, "metal", 8)
    m.tube((-0.8, 0.22, 0.58), (-0.8, 0.22, 0.95), 0.02, STEEL, "metal", 8)
    m.tube((-0.8, 0.22, 0.95), (-0.8, 0.22, 1.03), 0.045, "ffb020", "lamp", 10, 0.03)
    return m


def tug():
    m = Model("tug")
    m.box((0, 0, 0.28), (0.95, 0.58, 0.26), YELLOW, "paint", 0.06, 2)
    m.box((0.28, 0, 0.44), (0.34, 0.5, 0.12), YELLOW, "paint", 0.05, 2)
    m.box((-0.12, 0, 0.42), (0.26, 0.48, 0.1), DARK, "rubber", 0.03)
    m.box((-0.24, 0, 0.55), (0.05, 0.46, 0.26), DARK, "rubber", 0.02)
    for x in (-0.3, 0.3):
        for y in (-0.29, 0.29):
            m.tube((x, y - 0.05, 0.14), (x, y + 0.05, 0.14), 0.14, DARK, "rubber", 14, bevel=0.02)
    for y in (-0.26, 0.26):
        m.tube((-0.28, y, 0.4), (-0.28, y, 1.12), 0.02, DARK, "paint", 6)
        m.tube((0.12, y, 0.46), (0.06, y, 1.12), 0.02, DARK, "paint", 6)
        m.box((0.46, y * 0.7, 0.44), (0.02, 0.09, 0.07), "fff2cc", "lamp", 0.004)
    m.box((-0.11, 0, 1.14), (0.5, 0.62, 0.04), WHITE, "paint", 0.015)
    person(m, -0.12, 0, 0, "f0742b")
    return m


def cart():
    m = Model("cart")
    m.box((0, 0, 0.25), (1.1, 0.62, 0.07), GRAPHITE, "paint", 0.02)
    for x in (-0.38, 0.38):
        for y in (-0.27, 0.27):
            m.tube((x, y - 0.035, 0.11), (x, y + 0.035, 0.11), 0.11, DARK, "rubber", 12)
    m.tube((0.55, 0, 0.23), (0.85, 0, 0.2), 0.022, STEEL, "metal", 6)
    for x in (-0.52, 0.52):
        for y in (-0.28, 0.28):
            m.tube((x, y, 0.28), (x, y, 0.95), 0.018, STEEL, "metal", 6)
    m.box((0, 0, 0.97), (1.14, 0.66, 0.05), "2f8fe0", "cloth", 0.02)
    things = (((-0.3, 0.05, 0.37), (0.4, 0.42, 0.18), "e5484d"), ((0.17, 0.08, 0.4), (0.42, 0.34, 0.24), "2fa36b"),
              ((-0.22, 0, 0.55), (0.46, 0.3, 0.17), YELLOW), ((0.24, 0.02, 0.6), (0.34, 0.4, 0.15), "8b5cf6"))
    for center, size, color in things:
        m.box(center, size, color, "cloth", 0.05, 2)
    return m


def underpass():
    """Where the tractors dive below the floor: a ramp between two walls, under a striped beam."""
    m = Model("underpass")
    long, half = 6.4, 1.25
    m.box((0, 0, 0.03), (long, half * 2, 0.06), DARK, "rubber", 0)
    for step in range(6):
        m.box((-2.7 + step * 0.9, 0, 0.065), (0.5, 0.08, 0.012), WHITE, "paint", 0)
    for side in (-1, 1):
        y = side * (half + 0.12)
        m.box((0.4, y, 0.42), (long - 0.8, 0.24, 0.84), "a7aaa5", "cloth", 0.03)
        for step in range(8):
            m.box((-2.4 + step * 0.76, y, 0.88), (0.38, 0.26, 0.09), YELLOW if step % 2 else DARK, "paint", 0.01)
        for step in range(3):
            m.box((-1.6 + step * 1.6, side * half - side * 0.01, 0.62), (0.3, 0.05, 0.1), "ffe2a0", "lamp", 0.01)
        m.box((2.6, y, 1.15), (0.5, 0.34, 2.3), "bdbfb9", "cloth", 0.03)
    # The dark behind the beam is the way down.
    m.box((3.0, 0, 1.0), (0.3, half * 2, 2.0), "0a0b0e", "rubber", 0)
    m.box((2.6, 0, 2.4), (0.6, half * 2 + 0.7, 0.5), "bdbfb9", "cloth", 0.03)
    for step in range(9):
        m.box((2.28, -1.36 + step * 0.34, 2.4), (0.04, 0.17, 0.34), YELLOW if step % 2 else DARK, "paint", 0)
    m.box((3.5, 0, 0.5), (1.3, half * 2 + 0.5, 1.0), "a7aaa5", "cloth", 0.04)
    for side in (-0.8, 0.8):
        m.tube((3.5, side, 1.0), (3.5, side, 1.7), 0.24, STEEL, "metal", 12)
        m.tube((3.5, side, 1.7), (3.5, side, 1.8), 0.36, GRAPHITE, "paint", 12)
    return m


def stairs():
    m = Model("stairs")
    m.box((-0.5, 0, 0.25), (1.5, 0.56, 0.16), WHITE, "paint", 0.03)
    for x in (-1.0, 0.05):
        for y in (-0.27, 0.27):
            m.tube((x, y - 0.045, 0.13), (x, y + 0.045, 0.13), 0.13, DARK, "rubber", 12)
    for step in range(9):
        m.box((-1.05 + step * 0.14, 0, 0.36 + step * 0.1), (0.16, 0.5, 0.03), STEEL, "metal", 0.004)
    m.box((0.35, 0, 1.2), (0.42, 0.54, 0.05), STEEL, "metal", 0.01)
    for side in (-0.27, 0.27):
        m.sweep([(-0.015, 0), (0.015, 0), (0.015, 0.24), (-0.015, 0.24)], [((-1.15, side, 0.36), 0), ((0.15, side, 1.26), 0), ((0.55, side, 1.26), 0)], "2f8fe0")
    m.box((0.2, 0, 0.7), (0.12, 0.4, 0.9), WHITE, "paint", 0.02)
    return m


# The pit


def wall(name, kind):
    """Four tiles of basement wall, five high: glazed tiles in the green of the sixties below,
    cream plaster above. The room is at +x."""
    m = Model(name)
    m.box((-0.1, 0, 2.5), (0.2, 4.0, 5.0), "e8ddc2", "cloth", 0)
    for y in (-1, 1):
        m.box((0.0, y, 3.4), (0.05, 1.96, 2.9), "efe5cc", "cloth", 0.02)
    m.box((0.0, 0, 0.98), (0.03, 4.0, 1.56), "c9d8cb", "cloth", 0)
    for row in range(4):
        for step in range(10):
            shade = "5fa08c" if (row * 7 + step * 3) % 11 else "74b19c"
            m.box((0.02, -1.8 + step * 0.4, 0.39 + row * 0.37), (0.03, 0.385, 0.355), shade, "shell", 0.01)
    m.box((0.05, 0, 1.84), (0.07, 4.0, 0.12), "d9553f", "paint", 0.015)
    m.box((0.05, 0, 0.1), (0.06, 4.0, 0.2), GRAPHITE, "paint", 0.01)
    if kind == "pipes":
        for z, radius, color in ((3.9, 0.12, "b3543c"), (4.22, 0.09, STEEL), (3.62, 0.07, "3f7d8c")):
            m.tube((0.2, -2.0, z), (0.2, 2.0, z), radius, color, "paint", 14)
            for y in (-1.5, 0.5):
                m.tube((0.2, y - 0.04, z), (0.2, y + 0.04, z), radius * 1.25, GRAPHITE, "paint", 14)
        m.box((0.1, -1.0, 1.9), (0.16, 0.7, 0.9), "c2c4c6", "paint", 0.03)
        m.box((0.19, -1.0, 2.0), (0.012, 0.3, 0.2), "57ffb0", "screen", 0)
        m.tube((0.12, -0.8, 2.35), (0.12, -0.8, 3.6), 0.025, STEEL, "metal", 8)
    elif kind == "vent":
        m.box((0.24, 0, 4.05), (0.42, 4.0, 0.52), STEEL, "metal", 0.02)
        for y in (-1.2, 1.2):
            m.box((0.24, y, 3.74), (0.3, 0.7, 0.12), GRAPHITE, "paint", 0.01)
            for step in range(5):
                m.box((0.12 + step * 0.06, y, 3.675), (0.012, 0.62, 0.02), STEEL, "metal", 0)
        for y in (-2.0, 0.0):
            m.box((0.24, y, 4.05), (0.46, 0.05, 0.56), STEEL, "metal", 0.01)
    elif kind == "door":
        m.box((0.05, 0.8, 1.2), (0.1, 1.3, 2.4), GRAPHITE, "paint", 0.03)
        m.box((0.1, 0.8, 1.15), (0.05, 1.1, 2.2), "3f7d8c", "paint", 0.02)
        m.box((0.13, 0.8, 1.6), (0.012, 0.4, 0.4), "9fd7e8", "screen", 0.01)
        m.box((0.13, 0.4, 1.1), (0.05, 0.05, 0.2), STEEL, "metal", 0.01)
        m.box((0.08, 0.8, 2.62), (0.06, 0.7, 0.24), "2fa36b", "screen", 0.01)
        m.tube((0.12, -0.9, 0.5), (0.12, -0.9, 1.1), 0.09, "e5484d", "paint", 14, bevel=0.03)
        m.tube((0.12, -0.9, 1.1), (0.12, -0.9, 1.2), 0.03, DARK, "rubber", 8)
    return m


def poster(m, y, z, color, mark):
    """A framed picture for people who never come down here."""
    m.box((0.06, y, z), (0.04, 0.78, 1.08), GRAPHITE, "paint", 0.012)
    m.box((0.085, y, z), (0.01, 0.7, 1.0), color, "paint", 0)
    m.box((0.092, y, z - 0.32), (0.006, 0.5, 0.06), WHITE, "paint", 0)
    m.box((0.092, y, z - 0.42), (0.006, 0.34, 0.03), WHITE, "paint", 0)
    m.tube((0.088, y, z + 0.12), (0.096, y, z + 0.12), 0.2, mark, "paint", 24)


def wall_posters():
    m = wall("wall_posters", "")
    for y, color, mark in ((-1.25, "2f7de1", "ffc21f"), (-0.3, "e5484d", WHITE), (0.65, "1f6f5c", "f0742b")):
        poster(m, y, 1.75, color, mark)
    m.box((0.12, 1.55, 0.55), (0.24, 0.5, 1.1), "c2c4c6", "paint", 0.03)
    m.box((0.245, 1.55, 0.8), (0.012, 0.36, 0.4), "9fd7e8", "screen", 0)
    return m


def wall_cables():
    """Switch cabinets, and the cable tray that feeds the hall."""
    m = wall("wall_cables", "")
    m.box((0.22, 0, 3.6), (0.3, 4.0, 0.05), STEEL, "metal", 0.005)
    for step, color in enumerate((DARK, "b3543c", DARK, "3f7d8c", YELLOW, DARK)):
        m.tube((0.1 + step * 0.045, -2.0, 3.66), (0.1 + step * 0.045, 2.0, 3.66), 0.026, color, "rubber", 7)
    for y in (-1.3, -0.45, 0.4):
        m.box((0.17, y, 1.15), (0.3, 0.8, 1.9), "7f8a86", "paint", 0.02)
        m.box((0.325, y, 1.15), (0.01, 0.7, 1.78), "93a09b", "paint", 0.006)
        m.box((0.335, y + 0.26, 1.2), (0.02, 0.04, 0.2), DARK, "rubber", 0.005)
        m.box((0.333, y, 1.86), (0.006, 0.34, 0.1), DARK, "paint", 0)
        for lamp, color in ((-0.1, "57ffb0"), (0.0, "57ffb0"), (0.1, "ffb020")):
            m.box((0.338, y + lamp, 1.86), (0.006, 0.05, 0.04), color, "lamp", 0)
        m.tube((0.17, y, 2.1), (0.17, y, 3.6), 0.035, DARK, "rubber", 8)
    m.box((0.333, -0.45, 0.6), (0.008, 0.26, 0.24), YELLOW, "hazard", 0)
    return m


def wall_lamp():
    m = Model("wall_lamp")
    m.box((0.12, 0, 0), (0.24, 0.12, 0.08), GRAPHITE, "paint", 0.015)
    m.box((0.3, 0, -0.03), (0.22, 1.5, 0.09), GRAPHITE, "paint", 0.02)
    m.box((0.3, 0, -0.08), (0.16, 1.4, 0.02), "ffd29a", "lamp", 0.004)
    return m


def hanging_lamp():
    """Hangs from the slab above, origin at the lamp. Its light is a real one."""
    m = Model("hanging_lamp")
    m.tube((0, 0, 0.12), (0, 0, 1.6), 0.012, DARK, "rubber", 6)
    m.tube((0, 0, 0.08), (0, 0, 0.26), 0.1, GRAPHITE, "paint", 16, 0.07)
    m.tube((0, 0, -0.12), (0, 0, 0.1), 0.42, "2c6e63", "paint", 28, 0.12)
    m.tube((0, 0, -0.13), (0, 0, -0.115), 0.35, "ffd9a0", "lamp", 24)
    return m


def tool_cart():
    m = Model("tool_cart")
    m.box((0, 0, 0.5), (0.72, 0.44, 0.6), "e5484d", "paint", 0.03, 2)
    for step in range(4):
        m.box((0.0, -0.225, 0.3 + step * 0.13), (0.62, 0.015, 0.1), "c23c40", "paint", 0.008)
        m.box((0.0, -0.24, 0.32 + step * 0.13), (0.3, 0.02, 0.018), STEEL, "metal", 0.004)
    m.box((0, 0, 0.815), (0.76, 0.48, 0.03), DARK, "rubber", 0.01)
    m.tube((0.41, -0.18, 0.76), (0.41, 0.18, 0.76), 0.018, STEEL, "metal", 8)
    m.box((-0.15, 0.05, 0.85), (0.3, 0.1, 0.05), YELLOW, "paint", 0.015)
    m.tube((0.1, -0.1, 0.85), (0.28, 0.08, 0.85), 0.02, STEEL, "metal", 8)
    for x in (-0.28, 0.28):
        for y in (-0.16, 0.16):
            m.tube((x, y - 0.03, 0.09), (x, y + 0.03, 0.09), 0.09, DARK, "rubber", 12)
    return m


def reel():
    """A drum of spare cable."""
    m = Model("reel")
    for y in (-0.3, 0.3):
        m.tube((0, y - 0.03, 0.55), (0, y + 0.03, 0.55), 0.55, "b98a55", "cloth", 28)
        m.tube((0, y - 0.034, 0.55), (0, y + 0.034, 0.55), 0.12, DARK, "paint", 14)
    for step in range(6):
        y = -0.225 + step * 0.09
        m.tube((0, y - 0.044, 0.55), (0, y + 0.044, 0.55), 0.4, "2f7de1", "rubber", 24, bevel=0.03)
    return m


def pallet():
    m = Model("pallet")
    for y in (-0.36, -0.12, 0.12, 0.36):
        m.box((0, y, 0.13), (1.1, 0.16, 0.03), "b98a55", "cloth", 0.004)
    for x in (-0.48, 0, 0.48):
        m.box((x, 0, 0.06), (0.1, 0.9, 0.09), "9a7144", "cloth", 0.004)
    stack = (((-0.26, -0.2, 0.32), (0.5, 0.42, 0.34), "c79a63"), ((0.27, -0.16, 0.29), (0.48, 0.5, 0.28), "b98a55"),
             ((-0.24, 0.24, 0.28), (0.52, 0.38, 0.26), "b07f4b"), ((0.26, 0.28, 0.27), (0.5, 0.32, 0.24), "c79a63"),
             ((-0.05, 0.0, 0.62), (0.6, 0.5, 0.26), "b98a55"))
    for center, size, color in stack:
        m.box(center, size, color, "cloth", 0.012)
        m.box((center[0], center[1], center[2] + size[2] / 2 + 0.002), (size[0], 0.06, 0.004), "e3d2a4", "paint", 0)
    return m


def bin():
    m = Model("bin")
    for x, color in ((-0.36, "2fa36b"), (0.0, "2f7de1"), (0.36, YELLOW)):
        m.box((x, 0, 0.36), (0.32, 0.36, 0.66), color, "paint", 0.03, 2)
        m.box((x, 0.02, 0.72), (0.34, 0.4, 0.06), GRAPHITE, "paint", 0.02)
    return m


def worker(name, jacket, vest, skin, helmet):
    """Everybody below wears a vest and a helmet."""
    m = Model(name)
    person(m, 0, 0, 0, jacket, "2c3340", skin, helmet, vest, "helmet")
    m.limb = LIMBS["head"]
    m.ball((0.0, 0, 0.77), (0.26, 0.25, 0.2), helmet, "shell", 14)
    m.box((0.09, 0, 0.75), (0.14, 0.2, 0.02), helmet, "shell", 0.008)
    m.limb = LIMBS["arm_b"]
    m.box((0.1, 0.17, 0.32), (0.03, 0.14, 0.18), WHITE, "paint", 0.006)
    m.limb = 0
    return m


def pillar():
    m = Model("pillar")
    m.box((0, 0, 1.55), (0.62, 0.62, 3.1), "a19d95", "cloth", 0.05, 2)
    m.box((0, 0, 0.1), (0.86, 0.86, 0.2), "8d8a84", "cloth", 0.03)
    m.box((0, 0, 0.75), (0.635, 0.635, 0.6), YELLOW, "hazard", 0.05, 2)
    # Cut open at the top, like the whole building.
    m.box((0, 0, 3.105), (0.6, 0.6, 0.012), "c7453a", "hazard", 0)
    for x in (-0.18, 0.18):
        for y in (-0.18, 0.18):
            m.tube((x, y, 3.1), (x, y, 3.2), 0.022, STEEL, "metal", 6)
    return m


def barrier():
    """Closes land that is still for sale."""
    m = Model("barrier")
    for y in (-0.82, 0.82):
        m.box((0, y, 0.03), (0.4, 0.09, 0.06), DARK, "rubber", 0.015)
        m.box((0, y, 0.4), (0.05, 0.05, 0.75), STEEL, "metal", 0.01)
    m.box((0, 0, 0.66), (0.05, 1.9, 0.2), WHITE, "hazard", 0.01)
    m.box((0, 0, 0.34), (0.05, 1.9, 0.12), WHITE, "hazard", 0.01)
    return m


def deck_beam():
    """Edge of the upper floor, one field long. The origin is under the bars."""
    m = Model("deck_beam")
    m.box((0, 0, 0.13), (0.07, 1.0, 0.05), GRAPHITE, "metal", 0)
    m.box((0, 0, 0.0), (0.03, 1.0, 0.24), GRAPHITE, "metal", 0)
    m.box((0, 0, -0.12), (0.12, 1.0, 0.03), GRAPHITE, "metal", 0)
    return m


def deck_rail():
    """Railing along the edge of the upper floor, one field long."""
    m = Model("deck_rail")
    m.box((0, 0, 0.06), (0.02, 1.0, 0.12), YELLOW, "hazard", 0)
    m.box((0, 0.5, 0.44), (0.045, 0.045, 0.88), YELLOW, "paint", 0.01)
    for height in (0.45, 0.88):
        m.tube((0, -0.5, height), (0, 0.5, height), 0.022, YELLOW, "paint", 8)
    return m


def cone():
    m = Model("cone")
    m.box((0, 0, 0.02), (0.28, 0.28, 0.04), DARK, "rubber", 0.01)
    m.tube((0, 0, 0.04), (0, 0, 0.4), 0.11, "f0742b", "paint", 14, 0.025)
    m.tube((0, 0, 0.17), (0, 0, 0.26), 0.081, WHITE, "paint", 14, 0.06)
    return m


def crates():
    m = Model("crates")
    m.box((0, 0, 0.05), (1.1, 0.9, 0.08), "9a7446", "cloth", 0.01)
    for x, y, z, size, color in ((-0.25, 0.12, 0.33, 0.48, "b98a55"), (0.27, -0.1, 0.3, 0.42, "a97a45"), (-0.2, 0.1, 0.77, 0.38, "c79a64")):
        m.box((x, y, z), (size, size, size), color, "cloth", 0.012)
        m.box((x, y, z), (size + 0.006, 0.07, size + 0.006), "e3d2a4", "paint", 0)
    return m


def shelf():
    m = Model("shelf")
    for x in (-0.8, 0.8):
        for y in (-0.22, 0.22):
            m.box((x, y, 0.85), (0.05, 0.05, 1.7), "2f8fe0", "paint", 0.008)
    for z in (0.12, 0.65, 1.18, 1.68):
        m.box((0, 0, z), (1.66, 0.5, 0.04), "f0742b", "paint", 0.008)
    things = ((-0.5, 0.28, 0.3, YELLOW), (0.1, 0.26, 0.24, "8d8a84"), (0.5, 0.3, 0.34, "2fa36b"), (-0.45, 0.82, 0.28, "b98a55"),
              (0.35, 0.84, 0.32, "e5484d"), (-0.1, 1.33, 0.26, "3f7d8c"), (0.5, 1.33, 0.26, "b98a55"))
    for x, z, size, color in things:
        m.box((x, 0, z), (size * 1.2, 0.36, size), color, "cloth", 0.03)
    return m


# The terminal and the apron


def desk():
    """Check-in desk with a clerk, a scale and a screen. The passenger stands at +x."""
    m = Model("desk")
    m.box((0, 0, 0.32), (0.34, 1.0, 0.64), WHITE, "paint", 0.03, 2)
    m.box((0.175, 0, 0.36), (0.012, 0.92, 0.4), TINT, "shell", 0)
    m.box((0.02, 0, 0.66), (0.44, 1.06, 0.05), GRAPHITE, "paint", 0.015)
    m.box((-0.02, 0.3, 0.82), (0.05, 0.3, 0.22), DARK, "paint", 0.012)
    m.box((-0.05, 0.3, 0.82), (0.012, 0.25, 0.17), "9fd7e8", "screen", 0)
    m.box((0.1, -0.72, 0.1), (0.9, 0.42, 0.14), GRAPHITE, "paint", 0.02)
    m.box((0.1, -0.72, 0.18), (0.8, 0.36, 0.02), STEEL, "metal", 0.006)
    m.tube((0, 0.48, 0.66), (0, 0.48, 1.65), 0.025, STEEL, "metal", 8)
    m.tube((0, -0.48, 0.66), (0, -0.48, 1.65), 0.025, STEEL, "metal", 8)
    m.box((0.0, 0, 1.72), (0.1, 1.2, 0.36), GRAPHITE, "paint", 0.03, 2)
    m.box((0.055, 0, 1.72), (0.012, 1.1, 0.26), YELLOW, "screen", 0)
    person(m, -0.32, 0, 0, "31456b")
    return m


STYLES = ("short", "bob", "short", "bun", "cap", "long")


def passenger(name, jacket, trousers, hair, skin, case, style="short"):
    m = Model(name)
    person(m, 0, 0, 0, jacket, trousers, skin, hair, style=style, cloth="clothes")
    if case:
        # The grip is where the hand of an arm is that points back (CASE_ARM in walk.gdshaderinc).
        m.limb = LIMBS["case"]
        m.box((-0.17, -0.235, 0.155), (0.15, 0.24, 0.25), case, "clothes", 0.035)
        m.box((-0.092, -0.235, 0.155), (0.012, 0.03, 0.22), GRAPHITE, "paint", 0)
        for side in (-0.045, 0.045):
            m.tube((-0.16, -0.205 + side, 0.27), (-0.105, -0.19 + side, 0.338), 0.008, STEEL, "metal", 5)
            m.ball((-0.2, -0.235 + side * 2, 0.025), (0.05, 0.03, 0.05), DARK, "rubber", 6)
        m.tube((-0.105, -0.25, 0.338), (-0.105, -0.13, 0.338), 0.014, GRAPHITE, "paint", 6)
        m.limb = 0
    return m


def player():
    """One of a football team: red shirt with a white number, white shorts, a red duffel."""
    m = passenger("player", "d8232f", WHITE, "2b1c14", "b67c50", None)
    m.box((-0.082, 0, 0.47), (0.012, 0.05, 0.14), WHITE, "paint", 0)
    m.box((0.01, 0, 0.56), (0.17, 0.1, 0.02), WHITE, "paint", 0.004)
    m.limb = LIMBS["case"]
    m.tube((-0.02, -0.42, 0.2), (-0.02, -0.16, 0.2), 0.1, "d8232f", "cloth", 12)
    m.tube((-0.02, -0.29, 0.28), (0.03, -0.2, 0.5), 0.014, WHITE, "cloth", 6)
    m.limb = 0
    return m


def picket(name, jacket, board, mark):
    """Somebody from the desks with a sign on a stick. No words, so that no language is left out."""
    m = Model(name)
    person(m, 0, 0, 0, jacket, hair="4a2f22")
    m.tube((0.09, 0.17, 0.3), (0.09, 0.17, 1.3), 0.016, "a87443", "cloth", 6)
    m.box((0.09, 0.17, 1.34), (0.025, 0.56, 0.4), board, "paint", 0.01)
    for side in (-0.13, 0.13):
        m.box((0.107, 0.17 + side, 1.34), (0.01, 0.09, 0.26), mark, "paint", 0)
    return m


def gate_notice():
    """Hangs above a gate that lost its plane. The frame has the color of the flight."""
    m = Model("gate_notice")
    # Its face looks to +z of Godot, which is -y here.
    m.box((0, 0, 0), (2.1, 0.08, 0.78), "ffffff", "shell", 0.03, 2)
    m.box((0, -0.045, 0), (1.86, 0.012, 0.5), DARK, "paint", 0)
    for side in (-0.8, 0.8):
        m.tube((side, 0, 0.38), (side, 0, 0.75), 0.02, STEEL, "metal", 6)
    return m


def pedestal():
    m = Model("pedestal")
    m.box((0, 0, 0.05), (0.8, 0.8, 0.1), GRAPHITE, "paint", 0.02)
    m.box((0, 0, 0.45), (0.56, 0.56, 0.7), WHITE, "paint", 0.03, 2)
    m.box((0, 0, 0.83), (0.68, 0.68, 0.07), GRAPHITE, "paint", 0.02)
    return m


def cup():
    """Stands on the pedestal. All white parts take the color of the medal."""
    m = Model("cup")
    metal = "ffffff"
    m.tube((0, 0, 0.87), (0, 0, 0.95), 0.2, "3b2a1e", "paint", 20, 0.18)
    m.tube((0, 0, 0.95), (0, 0, 1.02), 0.13, metal, "shell", 20, 0.05)
    m.tube((0, 0, 1.02), (0, 0, 1.16), 0.045, metal, "shell", 14)
    m.tube((0, 0, 1.16), (0, 0, 1.6), 0.09, metal, "shell", 24, 0.27)
    m.tube((0, 0, 1.6), (0, 0, 1.64), 0.29, metal, "shell", 24)
    for side in (-1, 1):
        points = [(0, side * (0.2 + 0.2 * math.sin(math.pi * step / 6)), 1.24 + 0.3 * step / 6) for step in range(7)]
        for start, end in zip(points, points[1:]):
            m.tube(start, end, 0.028, metal, "shell", 8)
    return m


def glass_wall():
    """Two tiles of terminal front with a mullion."""
    m = Model("glass_wall")
    m.box((0, 0, 1.3), (0.03, 1.94, 2.5), "9fc4d6", "glass", 0)
    for y in (-1.0, 1.0):
        m.box((0, y, 1.3), (0.12, 0.07, 2.6), WHITE, "paint", 0.012)
    for z in (0.05, 1.7, 2.58):
        m.box((0, 0, z), (0.1, 2.0, 0.07), WHITE, "paint", 0.012)
    return m


def bench():
    m = Model("bench")
    for y in (-0.6, -0.2, 0.2, 0.6):
        m.box((0, y, 0.26), (0.32, 0.34, 0.05), "31456b", "cloth", 0.02)
        m.box((-0.17, y, 0.45), (0.05, 0.34, 0.34), "31456b", "cloth", 0.02)
    m.box((-0.02, 0, 0.18), (0.06, 1.6, 0.05), STEEL, "metal", 0.01)
    for y in (-0.6, 0.6):
        m.box((-0.02, y, 0.09), (0.3, 0.05, 0.18), STEEL, "metal", 0.01)
    return m


def plant():
    m = Model("plant")
    m.tube((0, 0, 0), (0, 0, 0.32), 0.15, WHITE, "paint", 14, 0.2, bevel=0.015)
    for step in range(9):
        angle = math.tau * step / 9
        lean = 0.26 + 0.07 * (step % 3)
        m.at(0, 0, 0.3, math.degrees(angle), 28 + 12 * (step % 3))
        m.ball((0, 0, 0.3 + lean * 0.3), (0.04, 0.17, 0.66), "3e8e4c" if step % 2 else "2f7440", "cloth", 8)
    m.at()
    return m


def mast():
    m = Model("mast")
    m.box((0, 0, 0.12), (0.4, 0.4, 0.24), "8d8a84", "cloth", 0.03)
    m.tube((0, 0, 0.2), (0, 0, 6.4), 0.09, STEEL, "metal", 12, 0.055)
    m.box((0, 0, 6.4), (0.14, 1.5, 0.1), GRAPHITE, "paint", 0.02)
    for y in (-0.55, 0, 0.55):
        m.at(0.08, y, 6.4, 0, 35)
        m.box((0.1, 0, 0), (0.12, 0.36, 0.28), GRAPHITE, "paint", 0.02)
        m.box((0.165, 0, 0), (0.012, 0.3, 0.22), "fff0cf", "lamp", 0)
    m.at()
    return m


def tower():
    m = Model("tower")
    m.tube((0, 0, 0), (0, 0, 6.2), 0.95, "d9d5ca", "cloth", 24, 0.7)
    for z in (1.6, 3.2, 4.8):
        m.tube((0, 0, z), (0, 0, z + 0.1), 1.0 - z * 0.03, YELLOW, "paint", 24, 0.99 - z * 0.03)
    m.tube((0, 0, 6.2), (0, 0, 6.9), 0.75, WHITE, "paint", 12, 1.55)
    m.tube((0, 0, 6.9), (0, 0, 8.0), 1.42, GLASS, "window", 12, 1.7)
    for step in range(12):
        angle = math.tau * (step + 0.5) / 12
        x, y = math.cos(angle), math.sin(angle)
        m.tube((x * 1.44, y * 1.44, 6.9), (x * 1.72, y * 1.72, 8.0), 0.035, WHITE, "paint", 6)
    m.tube((0, 0, 8.0), (0, 0, 8.3), 1.85, WHITE, "paint", 12, 1.6, bevel=0.03)
    m.tube((0, 0, 8.3), (0, 0, 8.7), 0.5, GRAPHITE, "paint", 12)
    m.box((0, 0, 8.85), (0.1, 1.3, 0.26), "e5484d", "paint", 0.03)
    m.tube((0.4, 0.3, 8.3), (0.4, 0.3, 9.7), 0.025, STEEL, "metal", 6)
    m.tube((0.4, 0.3, 9.7), (0.4, 0.3, 9.82), 0.05, "ff3b2f", "lamp", 10)
    return m


def hangar():
    m = Model("hangar")
    sides = 12
    outline = [(math.cos(math.pi * step / sides) * 4.0, math.sin(math.pi * step / sides) * 3.2 + 0.6) for step in range(sides + 1)]
    outline = [(4.0, 0.0), *outline, (-4.0, 0.0)]
    m.sweep(outline, line((-3, 0, 0), (3, 0, 0)), "b9c1c9", "paint")
    for step in range(7):
        x = -2.9 + step * 0.96
        m.sweep([(y * 1.012, z * 1.012) for y, z in outline], line((x, 0, 0), (x + 0.1, 0, 0)), "98a1ab", "paint")
    m.box((3.02, 0, 1.35), (0.06, 6.0, 2.7), "e8edf0", "paint", 0.02)
    for y in (-2.25, -0.75, 0.75, 2.25):
        m.box((3.06, y, 1.35), (0.03, 1.42, 2.6), TINT, "shell", 0.02)
        m.box((3.08, y, 2.1), (0.02, 1.0, 0.35), GLASS, "window", 0.01)
    return m


def tree(name, layers, color):
    m = Model(name)
    m.tube((0, 0, 0), (0, 0, 0.7), 0.1, "6b4a30", "cloth", 8, 0.07)
    for z, radius, high in layers:
        m.tube((0, 0, z), (0, 0, z + high), radius, color, "cloth", 9, 0.02)
    return m


def round_tree():
    m = Model("tree_round")
    m.tube((0, 0, 0), (0, 0, 0.9), 0.09, "6b4a30", "cloth", 8, 0.06)
    for x, y, z, size in ((0, 0, 1.45, 1.3), (0.35, 0.2, 1.15, 0.8), (-0.3, -0.25, 1.2, 0.85), (0.05, -0.3, 1.8, 0.75)):
        m.ball((x, y, z), (size, size, size * 0.9), "5f9e4a", "cloth", 9)
    return m


def windsock():
    m = Model("windsock")
    m.tube((0, 0, 0), (0, 0, 2.6), 0.04, WHITE, "paint", 8)
    for step in range(5):
        m.tube((0.05 + step * 0.22, 0, 2.5 - step * 0.03), (0.27 + step * 0.22, 0, 2.47 - step * 0.03),
               0.19 - step * 0.025, "f0742b" if step % 2 == 0 else WHITE, "cloth", 12, 0.165 - step * 0.025)
    return m


def models():
    skins = ("e0b088", "8d5a3b", "f0c8a0", "b67c50")
    looks = (("e5484d", "2c3340", "2b1c14", "2f8fe0"), ("2fa36b", "6b5b45", "151210", YELLOW), ("f0e9da", "31456b", "c98b3a", "e5484d"),
             ("8b5cf6", "22252b", "7a7f87", "e0557a"), ("f2b705", "3b4a63", "4a2f22", "2fa36b"), ("31456b", "8a7c66", "d9c08a", "f0742b"))
    for index, (jacket, trousers, hair, case) in enumerate(looks):
        yield passenger(f"passenger_{index}", jacket, trousers, hair, skins[index % 4], case, STYLES[index])
    loadmaster = Model("loadmaster")
    person(loadmaster, 0, 0, 0, "f0742b", vest="ffe14d", hair="ffe14d", style="helmet")
    yield loadmaster
    yield tree("tree_fir", ((0.5, 0.75, 1.0), (1.05, 0.6, 0.9), (1.6, 0.42, 0.9)), "3f7a52")
    for index, (jacket, vest, helmet) in enumerate((("31456b", "ffe14d", YELLOW), ("3f4a57", "f0742b", WHITE), ("31456b", "ffe14d", "2f8fe0"))):
        yield worker(f"worker_{index}", jacket, vest, skins[index], helmet)
    for index, (jacket, board, mark) in enumerate((("31456b", WHITE, "e5484d"), ("2fa36b", YELLOW, DARK), ("8b5cf6", "e5484d", WHITE))):
        yield picket(f"picket_{index}", jacket, board, mark)
    for name, kind in (("wall_plain", ""), ("wall_pipes", "pipes"), ("wall_vent", "vent"), ("wall_door", "door")):
        yield wall(name, kind)
    for build in (jet, prop, propeller, jumbo, loader, tug, cart, underpass, stairs, wall_posters, wall_cables, wall_lamp,
                  hanging_lamp, tool_cart, reel, pallet, bin, pillar, barrier, deck_beam, deck_rail, cone, crates, shelf,
                  desk, player, gate_notice, pedestal, cup, glass_wall, bench, plant, mast, tower, hangar, round_tree, windsock):
        yield build()


if __name__ == "__main__":
    export("airport", list(models()))
