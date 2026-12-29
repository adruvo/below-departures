"""The people who sign: head and shoulders of everybody with a name, for the pictures on their letters.

They are the figures of the halls (`person` in machines.py: the same head on the same shoulders, front to
+x), seen from so near that they need a face, rounder forms, a hat, the colour of their airline and one
thing in the hand. They never stand in a hall, so they are not in the game: Run by Blender without a
window this writes out/portraits/signers.glb, and tools/keepsakes.gd photographs them.
"""

import math
import sys
from pathlib import Path

from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).parent))
from craft import lathe  # noqa: E402
from forms import hoop, hose, triangles  # noqa: E402
from kit import DARK, STEEL, WHITE, Model, export  # noqa: E402
from paper import Sheet  # noqa: E402
from shapes import loft, oval, smooth  # noqa: E402

GOLD, BRASS, INK = "dba63c", "b98d45", "2a2c33"
FAIR, ROSY, TAN, BROWN, DEEP = "f2c9a4", "efb795", "d9a066", "a86b42", "7a4a2e"
LIPS = {FAIR: "b5574a", ROSY: "a94a40", TAN: "94493a", BROWN: "6e2f28", DEEP: "4e211d"}
FLUSH = {FAIR: "eda58c", ROSY: "e78f78", TAN: "cd8455", BROWN: "9a5638", DEEP: "8a4a32"}
HEAD = Vector((0, 0, 0.7))


def on_face(yaw, pitch, lift=0.0):
    """A place on the head, in degrees to the left and up from the nose."""
    a, b = math.radians(yaw), math.radians(pitch)
    return HEAD + Vector((math.cos(b) * math.cos(a) * (0.1 + lift), math.cos(b) * math.sin(a) * (0.1 + lift), math.sin(b) * (0.105 + lift)))


def bust(name, coat, skin, shirt=None, wide=1.0, m=None):
    """Shoulders, neck and head. With `m` somebody else is there already."""
    m = m or Model(name)
    rings = []
    for z, deep, half in ((0.3, 0.092, 0.128), (0.42, 0.096, 0.132), (0.5, 0.094, 0.137), (0.545, 0.084, 0.132), (0.575, 0.066, 0.108), (0.592, 0.05, 0.072), (0.6, 0.04, 0.045)):
        rings.append([(x, y * wide, z) for x, y in oval((0, 0), (deep, half), 2.5, 28)])
    loft(m, rings, coat, "cloth")
    m.tube((0, 0, 0.57), (0, 0, 0.64), 0.05, skin, "cloth", 18)
    if shirt:
        # The gap of the coat, a wedge of shirt.
        shown = Sheet(m, lambda u, v: Vector((0.099 - 0.045 * max(v - 0.55, 0.0) ** 1.5, (u - 0.5) * 0.1, 0.42 + v * 0.17)), (0.1, 0.17))
        for step in range(6):
            low, high = step / 6, (step + 1) / 6
            shown.patch([(0.5 - low * 0.5, low), (0.5 + low * 0.5, low), (0.5 + high * 0.5, high), (0.5 - high * 0.5, high)][0 if step else 1:], shirt)
    m.ball(HEAD, (0.2, 0.2, 0.21), skin, "cloth", 28)
    for side in (-1, 1):
        m.ball((-0.004, side * 0.1, 0.694), (0.034, 0.026, 0.048), skin, "cloth", 10)
    return m


def arm(m, side, coat, skin, hand=None, elbow=None, glove=None):
    """Hangs down, or holds up what is at `hand`."""
    top, over = (0, side * 0.07, 0.548), (0, side * 0.122, 0.532)
    if hand is None:
        hose(m, [top, over, (0.0, side * 0.158, 0.47), (0.012, side * 0.17, 0.38), (0.03, side * 0.168, 0.3)], [0.022, 0.043, 0.046, 0.042, 0.038], coat, "cloth", 14)
        return
    elbow = elbow or (0.03, side * 0.19, 0.4)
    wrist = Vector(hand) + (Vector(elbow) - Vector(hand)).normalized() * 0.034
    hose(m, [top, over, (0.0, side * 0.163, 0.475), elbow, tuple(wrist)], [0.022, 0.043, 0.046, 0.043, 0.034], coat, "cloth", 14)
    m.ball(hand, (0.062, 0.062, 0.062), glove or skin, "cloth", 14)
    for step in range(3):
        m.ball(Vector(hand) + Vector((0.024, 0.0, 0.016 - step * 0.017)), (0.03, 0.05, 0.02), glove or skin, "cloth", 8)


def face(m, skin, brow, smile=0.5, tilt=0.0, eyes="open", brow_up=0.0, nose=1.0, flush=True):
    """`tilt` above 0 is stern, below 0 kind. `smile` from -1 to 1."""
    for side in (-1, 1):
        if eyes == "closed":
            hose(m, [on_face(side * (13 + step * 6), 2 - 5 * math.sin(math.pi * step / 3), 0.001) for step in range(4)], [0.0035, 0.005, 0.005, 0.0035], INK, "cloth", 6)
        else:
            tall = {"open": 0.034, "narrow": 0.021, "wide": 0.04}[eyes]
            at = on_face(side * 22, 3, -0.003)
            m.ball(at, (0.018, 0.025, tall), INK, "shell", 12)
            m.ball(at + Vector((0.008, -0.004, tall * 0.2)), (0.007, 0.0075, 0.0085), WHITE, "shell", 6)
            if eyes == "narrow":
                hose(m, [on_face(side * (12 + step * 7), 8.5 + (1 - abs(step - 1.5)) * 1.0, 0.0) for step in range(4)], [0.004, 0.0075, 0.0075, 0.004], skin, "cloth", 6)
        lift = 19 + brow_up
        hose(m, [on_face(side * (11 + step * 8), lift + 3 * math.sin(math.pi * step / 3) + tilt * (step - 1.5) * 3, 0.003) for step in range(4)], [0.004, 0.0072, 0.0068, 0.003], brow, "cloth", 8, steps=2)
        if flush:
            m.ball(on_face(side * 40, -15, -0.0055), (0.026, 0.036, 0.03), FLUSH[skin], "cloth", 10)
    m.ball(on_face(0, -7, 0.006), (0.034 * nose, 0.034 * nose, 0.03 * nose), FLUSH[skin], "cloth", 12)
    curve = [on_face(-17 + step * 34 / 6, -29 + (8 * (abs(step - 3) / 3) ** 2 - 3) * smile, 0.0008) for step in range(7)]
    hose(m, curve, [0.0025, 0.0042, 0.0046, 0.0046, 0.0046, 0.0042, 0.0025], LIPS[skin], "cloth", 6, steps=2)


def laugh(m, skin):
    """An open mouth instead of a line."""
    m.ball(on_face(0, -31, -0.007), (0.028, 0.062, 0.042), "5a1f1c", "cloth", 14)
    m.ball(on_face(0, -25, -0.003), (0.018, 0.044, 0.012), WHITE, "cloth", 10)


def cap_of(m, color, front, back, reach=0.113, mat="cloth", low=1.0, count=32):
    """What lies on a head: hair, a hood, a helmet. Its rim is `front` degrees up over the nose and `back`
    in the neck; `low` bends the way between the two."""
    rings = []
    for share, wide in ((0.0, reach - 0.016), (0.0, reach), (0.2, reach + 0.003), (0.42, reach + 0.004), (0.62, reach + 0.003), (0.8, reach + 0.001), (0.93, reach)):
        ring = []
        for step in range(count):
            angle = math.tau * step / count
            way = (0.5 + 0.5 * math.cos(angle)) ** low
            edge = back + (front - back) * way
            up = math.radians(edge + (90 - edge) * share)
            ring.append(tuple(HEAD + Vector((math.cos(angle) * math.cos(up) * wide - 0.003, math.sin(angle) * math.cos(up) * wide, math.sin(up) * wide * 1.05))))
        rings.append(ring)
    loft(m, rings, color, mat)


def moustache(m, color, wide=1.0, droop=1.0, thick=1.0, curl=0.0):
    for side in (-1, 1):
        points = [on_face(side * 1, -15, 0.008), on_face(side * 11 * wide, -17, 0.01), on_face(side * 21 * wide, -20 - 5 * droop, 0.009), on_face(side * 29 * wide, -21 - 8 * droop + curl * 14, 0.012)]
        if curl:
            points.append(on_face(side * 31 * wide, -10 + curl * 6, 0.022))
        sizes = [0.011 * thick, 0.0155 * thick, 0.011 * thick, 0.005, 0.003][: len(points)]
        hose(m, points, sizes, color, "cloth", 10)


def beard(m, color, thick=0.02, low=0.0):
    """Around the chin from ear to ear."""
    rings = []
    for step in range(15):
        yaw = -88 + step * 176 / 14
        side = math.cos(math.radians(yaw))
        rings.append([tuple(on_face(yaw, pitch, lift)) for pitch, lift in ((-14 - 10 * side, -0.004), (-20 - 10 * side, thick * 0.6), (-38 - 6 * side, thick * (1.0 + low * side)), (-56 - 6 * side, thick * (1.0 + low * side)), (-74, 0.0), (-60, -0.01))])
    loft(m, rings, color, "cloth")


def glasses(m, color, radius=0.029, thick=0.0042, lens=None):
    for side in (-1, 1):
        at = on_face(side * 23, 3, 0.012)
        m.at(at.x, at.y, at.z, side * 17)
        hoop(m, (0, 0, 0), radius, thick, color, "shell", "x", 22, 6)
        if lens:
            m.tube((-0.002, 0, 0), (0.0, 0, 0), radius, lens, "glass", 20)
        m.at()
        a = on_face(side * 41, 5, 0.012)
        m.tube(a, (0.0, side * 0.108, 0.71), thick * 0.8, color, "shell", 6)
    hose(m, [on_face(-7.5, 5, 0.013), on_face(0, 7, 0.016), on_face(7.5, 5, 0.013)], [thick * 0.9] * 3, color, "shell", 6)


def collar(m, color, open_by=0.03):
    """Two points of a shirt."""
    for side in (-1, 1):
        points = [Vector((0.052, side * 0.004, 0.612)), Vector((0.03, side * 0.052, 0.622)), Vector((0.07, side * 0.055, 0.576)), Vector((0.093, side * open_by, 0.562))]
        for offset, flip in ((0.0, side < 0), (-0.006, side > 0)):
            shown = [point + Vector((offset, 0, 0)) for point in points]
            m.face(shown[::-1] if flip else shown, color, "cloth")


def bow_tie(m, color, size=1.0, z=0.578):
    for side in (-1, 1):
        hose(m, [(0.092, side * 0.004, z), (0.095, side * 0.026 * size, z), (0.09, side * 0.048 * size, z)], [0.007, 0.016 * size, 0.021 * size], color, "cloth", 10)
    m.ball((0.098, 0, z), (0.022, 0.022, 0.024), color, "cloth", 10)


def scarf(m, color, tail=None):
    ring = [(math.cos(math.tau * s / 14) * 0.066 + 0.006, math.sin(math.tau * s / 14) * 0.074, 0.592 - 0.012 * math.cos(math.tau * s / 14)) for s in range(14)]
    hose(m, ring, [0.026] * 14, color, "cloth", 10, closed=True, steps=2)
    if tail:
        hose(m, tail, [0.022] + [0.03] * (len(tail) - 1), color, "cloth", 10, 0.6)


def panel(m, middle, size, turn=0.0, tilt=0.0, roll=0.0):
    """A sheet that faces +x, turned around `middle`."""
    wide, high = size
    place = Matrix.Rotation(math.radians(turn), 3, "Z") @ Matrix.Rotation(math.radians(tilt), 3, "Y") @ Matrix.Rotation(math.radians(roll), 3, "X")
    return Sheet(m, lambda u, v: Vector(middle) + place @ Vector((0, (u - 0.5) * wide, (v - 0.5) * high)), size)


def leaned(m, degrees):
    """The whole person to one side."""
    turn = Matrix.Translation((0, 0, 0.42)) @ Matrix.Rotation(math.radians(degrees), 4, "X") @ Matrix.Translation((0, 0, -0.42))
    for vert in m.mesh.verts:
        vert.co = turn @ vert.co
    return m


def feather(m, foot, tip, wide, color, quill="d9cdb4"):
    foot, tip = Vector(foot), Vector(tip)
    points = [foot.lerp(tip, share) + Vector((0, 0, 0.02 * math.sin(math.pi * share))) for share in (0.0, 0.2, 0.5, 0.8, 1.0)]
    hose(m, points, [0.004, wide * 0.8, wide, wide * 0.7, 0.0], color, "cloth", 8, 0.7)
    m.tube(foot + (foot - tip) * 0.08, foot, 0.003, quill, "cloth", 5)


# Everybody.


def maud_finch():
    """Flies the plane, sells the tickets, sweeps the plane."""
    m = bust("maud_finch", "8a5a34", FAIR)
    face(m, FAIR, "d8d2c6", 0.9, -0.6)
    for side in (-1, 1):
        for y, z, size in ((0.094, 0.755, 0.05), (0.106, 0.72, 0.046)):
            m.ball((0.052, side * y, z), (size, size, size), "eee9de", "cloth", 10)
    cap_of(m, "6e4022", 40, -62, 0.118, "strap", 0.8)
    for side in (-1, 1):
        hose(m, [(0.02, side * 0.112, 0.72), (0.03, side * 0.113, 0.66), (0.045, side * 0.094, 0.61)], [0.026, 0.024, 0.01], "6e4022", "strap", 10)
        at = HEAD + Vector((0.082, side * 0.037, 0.086))
        m.at(at.x, at.y, at.z, side * 12, -42)
        hoop(m, (0, 0, 0), 0.031, 0.009, BRASS, "shell", "x", 20, 8)
        m.tube((-0.008, 0, 0), (0.002, 0, 0), 0.03, "8fc6d8", "glass", 18)
        m.box((0.004, -0.008, 0.008), (0.003, 0.009, 0.02), WHITE, "shell", 0)
        m.at()
    strap = [(math.cos(math.radians(a)) * 0.118 - 0.004, math.sin(math.radians(a)) * 0.118, 0.765 - 0.012 * math.cos(math.radians(a))) for a in range(38, 323, 19)]
    hose(m, strap, [0.009] * len(strap), "3b2415", "strap", 6, 1.5)
    scarf(m, "f0b429", [(0.055, -0.055, 0.585), (0.09, -0.085, 0.53), (0.098, -0.08, 0.46), (0.1, -0.1, 0.4)])
    # The third of her jobs.
    m.tube((0.02, 0.2, 0.36), (-0.03, 0.215, 0.84), 0.011, "b5814c", "wood", 10)
    m.at(-0.032, 0.2155, 0.85, 0, -6)
    m.tube((0, 0, -0.03), (0, 0, 0.012), 0.026, RED_ROPE, "cloth", 12, 0.034)
    for step in range(7):
        a = math.tau * step / 6
        x, y = (math.cos(a) * 0.018, math.sin(a) * 0.022) if step < 6 else (0, 0)
        m.tube((x, y, 0.008), (x * 2.3, y * 2.3, 0.098), 0.013, ("d8b05a", "c79c48")[step % 2], "cloth", 7, 0.018)
    m.at()
    arm(m, 1, "8a5a34", FAIR, (0.03, 0.203, 0.5), (0.03, 0.19, 0.39))
    arm(m, -1, "8a5a34", FAIR)
    return m


RED_ROPE = "b8392f"


def edmund_gander():
    """Breeder and chairman. Not related."""
    m = bust("edmund_gander", "7f95a8", ROSY, WHITE)
    face(m, ROSY, "e9e5da", 0.1, 0.4, brow_up=1, nose=1.15)
    moustache(m, "f1ede2", 1.25, 1.0, 1.25)
    for side in (-1, 1):
        hose(m, [(0.02, side * 0.103, 0.735), (0.035, side * 0.107, 0.69), (0.052, side * 0.094, 0.645)], [0.016, 0.025, 0.018], "f1ede2", "cloth", 10)
    cap_of(m, "e6e1d5", 38, -34, 0.108)
    # Bowler, and somebody left a feather there.
    m.at(-0.004, 0, 0.752, 0, -5)
    lathe(m, [(0.0, -0.004), (0.15, -0.002), (0.157, 0.01), (0.15, 0.014), (0.113, 0.01), (0.114, 0.05), (0.1, 0.092), (0.066, 0.118), (0.0, 0.126)], "4d4339", "cloth", 36)
    lathe(m, [(0.1135, 0.01), (0.1165, 0.014), (0.1165, 0.038), (0.113, 0.042)], "2c2620", "cloth", 36)
    feather(m, (0.02, 0.112, 0.02), (-0.06, 0.15, 0.17), 0.024, WHITE)
    m.at()
    # The glass for reading contracts, on its chain.
    at = on_face(-23, 3, 0.012)
    m.at(at.x, at.y, at.z, -17)
    hoop(m, (0, 0, 0), 0.03, 0.0048, GOLD, "shell", "x", 22, 6)
    m.at()
    hose(m, [(0.09, -0.066, 0.69), (0.1, -0.09, 0.62), (0.1, -0.07, 0.53), (0.1, -0.035, 0.49)], [0.0028] * 4, GOLD, "shell", 5)
    collar(m, WHITE)
    bow_tie(m, "2f4a66")
    for side in (-1, 1):
        lapel = panel(m, (0.098, side * 0.058, 0.5), (0.07, 0.15), side * 12, -8)
        lapel.patch([(0.5 - side * 0.42, 0.0), (0.5 + side * 0.3, 0.55), (0.5 + side * 0.1, 0.98), (0.5 - side * 0.02, 0.98)], "6a8094", lift=0.004)
    # His stick has the head of a goose.
    m.tube((0.09, 0.2, 0.3), (0.09, 0.2, 0.56), 0.0105, "5b3a22", "wood", 10)
    hose(m, [(0.09, 0.2, 0.53), (0.09, 0.2, 0.58), (0.096, 0.198, 0.615), (0.115, 0.192, 0.632)], [0.017, 0.017, 0.02, 0.022], WHITE, "shell", 12)
    hose(m, [(0.12, 0.19, 0.632), (0.148, 0.182, 0.624), (0.166, 0.176, 0.616)], [0.013, 0.011, 0.003], "e88a2c", "shell", 8)
    for y in (0.175, 0.211):
        m.ball((0.124, y, 0.638), (0.008, 0.008, 0.009), INK, "shell", 6)
    arm(m, 1, "7f95a8", ROSY, (0.09, 0.2, 0.49), (0.03, 0.195, 0.39))
    arm(m, -1, "7f95a8", ROSY)
    return m


def philippa_wren():
    """Has never carried anything. The cup does not count."""
    m = bust("philippa_wren", "7a54c4", FAIR, None, 0.9)
    face(m, FAIR, "b9aca0", 0.15, -0.8, "closed", 5, 0.85)
    cap_of(m, "e9e4da", 34, -40, 0.112)
    for y, z in ((0.1, 0.72), (-0.1, 0.72), (0.108, 0.755), (-0.108, 0.755)):
        m.ball((-0.01, y, z), (0.07, 0.05, 0.06), "e9e4da", "cloth", 12)
    # A hat like a tray, worn where one sees it.
    m.at(0.012, -0.01, 0.782, 0, -9, -11)
    lathe(m, [(0.0, -0.004), (0.12, -0.002), (0.19, -0.018), (0.196, -0.012), (0.188, -0.005), (0.118, 0.012), (0.1, 0.014), (0.098, 0.056), (0.09, 0.066), (0.0, 0.07)], "9a78dd", "cloth", 40)
    lathe(m, [(0.1, 0.012), (0.1025, 0.016), (0.1025, 0.04), (0.098, 0.044)], "f3ecff", "cloth", 40)
    for a, color, size in ((-58, "f2a7bd", 0.048), (-32, "fbe3a1", 0.04), (-84, "ffffff", 0.038)):
        x, y = math.cos(math.radians(a)) * 0.112, math.sin(math.radians(a)) * 0.112
        for leaf in range(5):
            b = math.tau * leaf / 5
            m.ball((x + math.cos(math.radians(a)) * 0.004, y + math.cos(b) * size * 0.36, 0.034 + math.sin(b) * size * 0.36), (size * 0.5, size * 0.62, size * 0.62), color, "cloth", 8)
        m.ball((x + math.cos(math.radians(a)) * 0.016, y + math.sin(math.radians(a)) * 0.008, 0.034), (0.014, 0.016, 0.016), GOLD, "cloth", 7)
    # The wren.
    m.ball((0.01, 0.05, 0.1), (0.085, 0.06, 0.058), "8a5a36", "cloth", 14)
    m.ball((0.028, 0.052, 0.092), (0.055, 0.05, 0.045), "ead2ac", "cloth", 12)
    m.ball((0.046, 0.054, 0.134), (0.047, 0.045, 0.043), "8a5a36", "cloth", 12)
    m.tube((0.066, 0.055, 0.134), (0.09, 0.057, 0.132), 0.006, "3a2c20", "shell", 6, 0.001)
    m.tube((-0.025, 0.048, 0.112), (-0.05, 0.046, 0.165), 0.014, "6e4527", "cloth", 7, 0.016)
    for side in (-1, 1):
        m.ball((0.058, 0.054 + side * 0.0185, 0.139), (0.008, 0.006, 0.009), INK, "shell", 6)
    m.at()
    for step in range(15):
        a = math.radians(-75 + step * 150 / 14)
        m.ball((math.cos(a) * 0.082 + 0.012, math.sin(a) * 0.078, 0.582 - 0.03 * math.cos(a)), (0.0185,) * 3, "fbf4e6", "shell", 9)
    # Tea, with the little finger where it belongs.
    m.at(0.115, 0.135, 0.545)
    lathe(m, [(0.0, 0.0), (0.02, 0.0), (0.022, 0.006), (0.04, 0.02), (0.05, 0.045), (0.053, 0.056), (0.049, 0.056), (0.044, 0.044), (0.0, 0.042)], "fdf8ee", "shell", 24)
    lathe(m, [(0.0, 0.0435), (0.044, 0.0445)], "a5652c", "shell", 24)
    lathe(m, [(0.0455, 0.032), (0.051, 0.044), (0.0515, 0.047), (0.0465, 0.034)], GOLD, "shell", 24)
    lathe(m, [(0.0, -0.006), (0.03, -0.005), (0.066, 0.006), (0.064, 0.009), (0.028, 0.0), (0.0, 0.0)], "fdf8ee", "shell", 28)
    hoop(m, (0.0, 0.062, 0.03), 0.017, 0.0045, "fdf8ee", "shell", "x", 14, 6)
    m.at()
    arm(m, 1, "7a54c4", FAIR, (0.1, 0.205, 0.55), (0.04, 0.19, 0.4), WHITE)
    hose(m, [(0.112, 0.225, 0.56), (0.122, 0.245, 0.585), (0.126, 0.25, 0.612)], [0.0095, 0.0088, 0.007], WHITE, "cloth", 8)
    arm(m, -1, "7a54c4", FAIR)
    return m


def walter_coombe():
    """Postmaster. Has never lost a letter and mentions it."""
    navy, orange = "2f3b56", "e5743a"
    m = bust("walter_coombe", navy, ROSY, WHITE)
    face(m, ROSY, "8d8880", 0.0, 0.0, nose=1.2)
    moustache(m, "a29c92", 1.15, 1.7, 1.45)
    glasses(m, "35322e", 0.029, 0.0038)
    cap_of(m, "a29c92", 28, -36, 0.108)
    # The cap, its peak and the horn of the post.
    m.at(0.0, 0, 0.756, 0, -4)
    lathe(m, [(0.108, 0.0), (0.113, 0.0), (0.114, 0.034), (0.108, 0.036)], orange, "cloth", 36)
    lathe(m, [(0.112, 0.034), (0.13, 0.06), (0.139, 0.074), (0.134, 0.084), (0.0, 0.092)], navy, "cloth", 36)
    m.at()
    visor = []
    for reach, z in ((0.108, 0.764), (0.14, 0.756), (0.168, 0.74), (0.172, 0.736), (0.168, 0.733), (0.138, 0.748), (0.108, 0.756)):
        visor.append([(math.cos(math.radians(a)) * reach * (1.0 if reach < 0.11 else 0.86 + 0.14 * math.cos(math.radians(a * 1.2))), math.sin(math.radians(a)) * min(reach, 0.116), z) for a in range(-64, 65, 8)])
    loft(m, visor, "191c24", "shell", caps=False)
    hoop(m, (0.122, 0, 0.808), 0.013, 0.0048, GOLD, "shell", "x", 16, 6)
    hose(m, [(0.123, -0.013, 0.808), (0.123, -0.026, 0.799), (0.123, -0.036, 0.8)], [0.004, 0.005, 0.0095], GOLD, "shell", 7)
    collar(m, WHITE, 0.02)
    hose(m, [(0.09, 0, 0.576), (0.1, 0, 0.55), (0.1, 0, 0.44)], [0.009, 0.013, 0.02], orange, "cloth", 8)
    # The strap of his bag.
    hose(m, [(0.02, 0.1, 0.586), (0.08, 0.06, 0.55), (0.104, -0.02, 0.47), (0.1, -0.12, 0.37)], [0.012] * 4, "6b4226", "strap", 8, 1.4)
    # The one that came by itself: a pigeon on the shoulder.
    m.at(0.0, 0.158, 0.588, -22)
    hose(m, [(-0.09, 0, -0.012), (-0.045, 0, 0.004), (0.0, 0, 0.022), (0.03, 0, 0.034), (0.045, 0, 0.066), (0.05, 0, 0.09)], [0.012, 0.03, 0.045, 0.043, 0.026, 0.02], "9aa6b5", "cloth", 14)
    hose(m, [(0.035, 0, 0.045), (0.047, 0, 0.066)], [0.0375, 0.0285], "5d8f86", "cloth", 14, steps=1)
    m.ball((0.056, 0, 0.1), (0.05, 0.044, 0.044), "8795a6", "cloth", 14)
    m.tube((0.076, 0, 0.098), (0.1, 0, 0.09), 0.0075, "e8b04a", "shell", 7, 0.002)
    for side in (-1, 1):
        m.ball((-0.018, side * 0.036, 0.018), (0.105, 0.028, 0.058), "7a8797", "cloth", 12)
        m.ball((0.064, side * 0.02, 0.105), (0.01, 0.006, 0.01), orange, "shell", 7)
        m.ball((0.066, side * 0.0215, 0.105), (0.006, 0.005, 0.006), INK, "shell", 6)
        m.tube((0.01, side * 0.016, -0.03), (0.012, side * 0.016, -0.012), 0.005, "d8703a", "cloth", 5)
    m.at()
    # Not lost.
    letter = panel(m, (0.135, -0.155, 0.545), (0.13, 0.088), -10, -6, 10)
    letter.body("fbf3df", 1, 1, thick=0.006)
    letter.stroke([(0.02, 0.97), (0.5, 0.42), (0.98, 0.97)], 0.004, "c9b993")
    letter.dot((0.5, 0.45), 0.014, "b8392f", 14, lift=0.003)
    arm(m, -1, navy, ROSY, (0.122, -0.165, 0.488), (0.05, -0.2, 0.39))
    arm(m, 1, navy, ROSY)
    return m


def ada_klein():
    """Plans in seconds and has a watch to prove it."""
    m = bust("ada_klein", "f1f3f5", FAIR, "2f86cc")
    face(m, FAIR, "23212a", 0.12, 0.35, "narrow", 3, 0.85)
    hose(m, [(math.cos(math.tau * s / 12) * 0.052, math.sin(math.tau * s / 12) * 0.054, 0.605) for s in range(12)], [0.017] * 12, "2f86cc", "cloth", 8, closed=True, steps=1)
    glasses(m, "1f6fb0", 0.031, 0.0058)
    # A bob that was cut with a ruler.
    black = "24222b"
    cap_of(m, black, 33, -28, 0.119, "shell", 0.62)
    rings = []
    for z, reach in ((0.775, 0.098), (0.75, 0.116), (0.71, 0.1235), (0.66, 0.127), (0.625, 0.127), (0.612, 0.122), (0.61, 0.104), (0.66, 0.1), (0.75, 0.094)):
        rings.append([(math.cos(math.radians(a)) * reach * 0.96 - 0.003, math.sin(math.radians(a)) * reach, z) for a in range(56, 305, 8)])
    loft(m, rings, black, "shell", caps=False)
    fringe = []
    for pitch, lift in ((62, 0.021), (40, 0.021), (27, 0.017), (26, 0.008), (40, 0.004)):
        fringe.append([tuple(on_face(yaw, pitch, lift)) for yaw in range(-56, 57, 8)])
    loft(m, fringe, black, "shell", caps=False)
    m.tube((-0.09, 0.075, 0.79), (0.02, 0.135, 0.725), 0.0068, "f2b632", "wood", 7)
    m.tube((0.02, 0.135, 0.725), (0.036, 0.144, 0.7155), 0.0068, "e9cfa3", "wood", 7, 0.001)
    for side in (-1, 1):
        lapel = panel(m, (0.1, side * 0.05, 0.49), (0.07, 0.2), side * 9, -5)
        lapel.patch([(0.5 - side * 0.5, 0.0), (0.5 + side * 0.35, 0.62), (0.5 + side * 0.25, 0.98), (0.5 - side * 0.05, 0.96)], "dbe0e6", lift=0.004)
    # Two minutes. That is generous.
    m.at(0.125, 0.18, 0.57, 6, -4)
    m.tube((-0.012, 0, 0), (0.01, 0, 0), 0.056, STEEL, "shell", 30, bevel=0.004)
    m.tube((0.01, 0, 0), (0.0125, 0, 0), 0.047, "fbfaf5", "shell", 28)
    m.tube((0, 0, 0.055), (0, 0, 0.074), 0.009, STEEL, "shell", 10)
    m.tube((0, 0, 0.072), (0, 0, 0.084), 0.0145, "1f6fb0", "shell", 12)
    dial = Sheet(m, lambda u, v: Vector((0.0125, (u - 0.5) * 0.094, (v - 0.5) * 0.094)), (0.094, 0.094))
    dial.patch([(0.5, 0.5), *[(0.5 + math.sin(math.radians(a)) * 0.4, 0.5 + math.cos(math.radians(a)) * 0.4) for a in range(0, 73, 12)]], "7cc0ee")
    for step in range(12):
        a = math.tau * step / 12
        dial.stroke([(0.5 + math.sin(a) * 0.38, 0.5 + math.cos(a) * 0.38), (0.5 + math.sin(a) * 0.45, 0.5 + math.cos(a) * 0.45)], 0.004, INK)
    dial.stroke([(0.5, 0.5), (0.5, 0.88)], 0.005, INK)
    dial.stroke([(0.5, 0.5), (0.5 + math.sin(1.257) * 0.38, 0.5 + math.cos(1.257) * 0.38)], 0.006, "d8392f")
    dial.dot((0.5, 0.5), 0.005, INK, 8, lift=0.003)
    m.at()
    arm(m, 1, "f1f3f5", FAIR, (0.115, 0.185, 0.488), (0.04, 0.2, 0.39))
    arm(m, -1, "f1f3f5", FAIR)
    return m


def reto_aebischer():
    """Used to race, still leans into corners."""
    red = "d8434a"
    m = bust("reto_aebischer", red, TAN)
    # The sun of thirty winters came as far as his goggles.
    for side in (-1, 1):
        m.ball(on_face(side * 21, 4, -0.0128), (0.03, 0.074, 0.068), "ecc096", "cloth", 16)
    beard(m, "a9774c", 0.0025)
    face(m, TAN, "5a3a22", 0.95, 0.35, "open", flush=False)
    cap_of(m, red, 30, -48, 0.128, "shell", 0.75)
    for side in (-1, 1):
        m.ball((0.0, side * 0.115, 0.675), (0.07, 0.04, 0.095), red, "shell", 16)
        m.ball((0.004, side * 0.132, 0.675), (0.036, 0.014, 0.05), WHITE, "shell", 12)
        hose(m, [(0.022, side * 0.112, 0.645), (0.045, side * 0.082, 0.605), (0.055, side * 0.02, 0.59)], [0.006] * 3, INK, "strap", 6)
    # A stripe over the helmet, and the goggles up.
    rows = [[tuple(HEAD + Vector((math.cos(math.radians(a)) * 0.1335 - 0.003, y, math.sin(math.radians(a)) * 0.1335 * 1.05))) for y in (-0.016, 0.016)] for a in range(62, 176, 9)]
    for low, high in zip(rows, rows[1:]):
        m.face([low[0], low[1], high[1], high[0]], WHITE, "shell")
    lens = []
    for pitch, lift in ((32, 0.03), (35, 0.047), (45, 0.052), (55, 0.047), (58, 0.03)):
        lens.append([tuple(on_face(yaw, pitch - abs(yaw) * 0.1, lift)) for yaw in range(-54, 55, 9)])
    loft(m, lens, lambda index, side: (("20242c", "f2a43a", "f7bd62", "20242c")[index], "shell"), caps=False)
    band = [(math.cos(math.radians(a)) * 0.131 - 0.003, math.sin(math.radians(a)) * 0.131, 0.767) for a in range(52, 309, 16)]
    hose(m, band, [0.0095] * len(band), INK, "strap", 6, 1.6)
    # Number seven, of course.
    bib = Sheet(m, lambda u, v: Vector((0.0995 - 0.35 * ((u - 0.5) * 0.17) ** 2 - 0.02 * max(v - 0.7, 0), (u - 0.5) * 0.17, 0.36 + v * 0.185)), (0.17, 0.185))
    bib.body(WHITE, 8, 3, thick=0.002)
    bib.number("7", (0.33, 0.3), 0.105, 0.022, "2b3a66", lift=0.003)
    for side in (-1, 1):
        hose(m, [(0.09, side * 0.07, 0.54), (0.06, side * 0.085, 0.585), (0.0, side * 0.09, 0.59)], [0.007] * 3, WHITE, "cloth", 6)
        arm(m, side, red, TAN)
    # Two skis on the shoulder, tips up.
    for shift in (0.0, 0.03):
        ski = smooth([(0.3, 0.02), (0.55, 0.012), (0.72, 0.016), (0.775, 0.034), (0.8, 0.06)], 4)
        rows = [[(-0.055 - shift + x, -0.178 - shift * 1.3 + y * math.sqrt(1.0 - min(max((z - 0.7) / 0.104, 0.0), 0.97) ** 2), z + shift) for x, y in ((0, -0.021), (0, 0.021), (-0.011, 0.021), (-0.011, -0.021))] for z, x in ski]
        loft(m, rows, lambda index, side: ("f2f0e8" if index % 5 == 2 else "2f6f9f", "shell"))
    return leaned(m, -11)


def britt_halvorsen():
    """One plane on skis, one on order."""
    blue, snow, blond = "5fa9cf", "f4f8fb", "ecc56a"
    m = bust("britt_halvorsen", "2d5877", FAIR)
    face(m, FAIR, "c79a45", 1.0, -0.5, "open")
    for yaw, pitch in ((-34, -6), (-28, -10), (-39, -11), (34, -6), (28, -10), (39, -11)):
        m.ball(on_face(yaw, pitch, -0.001), (0.005, 0.007, 0.007), "c9895f", "cloth", 6)
    cap_of(m, blond, 36, -38, 0.109)
    # Knitted by an aunt: flakes on white, a bobble as big as a fist.
    cap_of(m, blue, 37, -16, 0.121, "cloth", 0.9)
    rim = [(math.cos(math.tau * s / 24) * 0.112, math.sin(math.tau * s / 24) * 0.119, 0.734 + 0.036 * math.cos(math.tau * s / 24)) for s in range(24)]
    hose(m, rim, [0.02] * 24, snow, "cloth", 10, closed=True, steps=1)
    wave = []
    for step in range(49):
        a = -150 + step * 300 / 48
        up = math.radians(52 + (4 if step % 2 else -4))
        wave.append(tuple(HEAD + Vector((math.cos(math.radians(a)) * math.cos(up) * 0.1275 - 0.003, math.sin(math.radians(a)) * math.cos(up) * 0.1275, math.sin(up) * 0.1275 * 1.05))))
    hose(m, wave, [0.0052] * len(wave), snow, "cloth", 5, steps=1)
    for step in range(16):
        a, b = step * 2.4, math.acos(1 - 2 * (step + 0.5) / 16)
        m.ball(Vector((-0.003, 0, 0.86)) + Vector((math.cos(a) * math.sin(b), math.sin(a) * math.sin(b), math.cos(b))) * 0.026, (0.036,) * 3, snow, "cloth", 7)
    for side in (-1, 1):
        for step in range(6):
            m.ball((0.052 + step * 0.0095, side * (0.105 + 0.008 * math.sin(step * 1.2)), 0.655 - step * 0.031), (0.042, 0.043, 0.042), blond if step % 2 else "e0b455", "cloth", 10)
        m.tube((0.105, side * 0.106, 0.478), (0.106, side * 0.106, 0.466), 0.017, "d8434a", "cloth", 10)
        m.tube((0.106, side * 0.106, 0.466), (0.108, side * 0.106, 0.43), 0.012, blond, "cloth", 8, 0.018)
    # The yoke of the pullover.
    for z, reach, color in ((0.574, 1.02, snow), (0.548, 1.02, "d8434a"), (0.52, 1.02, snow)):
        deep, half = (0.069, 0.11) if z > 0.57 else (0.085, 0.132) if z > 0.54 else (0.092, 0.137)
        ring = [(x, y, z) for x, y in oval((0, 0), (deep * reach, half * reach), 2.5, 28)]
        hose(m, ring, [0.0055] * 28, color, "cloth", 6, closed=True, steps=1)
    hose(m, [(math.cos(math.tau * s / 12) * 0.054, math.sin(math.tau * s / 12) * 0.056, 0.606) for s in range(12)], [0.017] * 12, "2d5877", "cloth", 8, closed=True, steps=1)
    # A snow shoe looks over the shoulder.
    m.at(-0.07, -0.19, 0.62, 12, 0, 8)
    frame = [(0, math.sin(math.tau * s / 16) * 0.066, 0.05 - math.cos(math.tau * s / 16) * 0.185) for s in range(16)]
    hose(m, frame, [0.0095] * 16, "a0632f", "wood", 8, closed=True, steps=1)
    for step in range(7):
        z = -0.09 + step * 0.046
        half = 0.066 * math.sqrt(max(1 - ((z - 0.05) / 0.185) ** 2, 0.02))
        m.tube((0, -half, z), (0, half, z + 0.018 * (-1) ** step), 0.0035, "ead9b0", "cloth", 5)
        m.tube((0, -half, z + 0.02), (0, half, z - 0.012), 0.0035, "ead9b0", "cloth", 5)
    m.at()
    for side in (-1, 1):
        arm(m, side, "2d5877", FAIR)
    return m


def husky(m, x, y, z, turn):
    """The one with the pale eyes, at the height of a shoulder."""
    coat, white = "66717f", "f5f2ea"
    m.at(x, y, z, turn)
    hose(m, [(-0.05, 0, -0.26), (-0.04, 0, -0.14), (-0.03, 0, -0.04)], [0.1, 0.085, 0.07], coat, "cloth", 18)
    hose(m, [(0.0, 0, -0.26), (0.0, 0, -0.14), (0.0, 0, -0.05)], [0.082, 0.066, 0.05], white, "cloth", 18)
    hose(m, [(math.cos(math.tau * s / 16) * 0.082 - 0.022, math.sin(math.tau * s / 16) * 0.082, -0.085) for s in range(16)], [0.0125] * 16, "d8343c", "strap", 8, 1.3, closed=True, steps=1)
    m.ball((0.062, 0, -0.105), (0.02, 0.03, 0.032), GOLD, "shell", 10)
    m.ball((0, 0, 0), (0.17, 0.168, 0.15), coat, "cloth", 22)
    for side in (-1, 1):
        m.ball((0.03, side * 0.042, -0.018), (0.115, 0.084, 0.098), white, "cloth", 16)
        m.ball((0.066, side * 0.028, 0.041), (0.03, 0.03, 0.019), white, "cloth", 10)
        hose(m, [(-0.012, side * 0.05, 0.05), (-0.016, side * 0.06, 0.09), (-0.018, side * 0.065, 0.128)], [0.031, 0.021, 0.0], coat, "cloth", 10)
        hose(m, [(0.012, side * 0.051, 0.055), (0.001, side * 0.0595, 0.086), (-0.01, side * 0.064, 0.112)], [0.017, 0.011, 0.0], "d9b8a8", "cloth", 8)
        m.ball((0.078, side * 0.034, 0.018), (0.016, 0.021, 0.021), INK, "shell", 12)
        m.ball((0.083, side * 0.034, 0.018), (0.01, 0.0155, 0.0155), "8fcdec", "shell", 10)
        m.ball((0.087, side * 0.034, 0.018), (0.005, 0.0075, 0.0085), INK, "shell", 8)
    hose(m, [(0.06, 0, -0.012), (0.105, 0, -0.018), (0.135, 0, -0.02), (0.146, 0, -0.02)], [0.046, 0.034, 0.026, 0.012], white, "cloth", 14)
    m.ball((0.146, 0, -0.006), (0.028, 0.036, 0.026), INK, "shell", 12)
    m.ball((0.12, 0.012, -0.05), (0.034, 0.026, 0.038), "e88a94", "cloth", 10)
    m.at()


def jonas_rask():
    """Speaks for fourteen dogs. One of them came along to check."""
    slate, fur = "56657a", "e7dcc6"
    m = bust("jonas_rask", slate, ROSY, None, 1.05)
    face(m, ROSY, "8a4320", 0.3, -0.2, "open", nose=1.1)
    beard(m, "a9552a", 0.024, 0.6)
    moustache(m, "a9552a", 1.2, 1.0, 1.25)
    cap_of(m, slate, 48, -70, 0.133, "cloth", 0.55)
    # The rim of the hood.
    for step in range(26):
        a = math.tau * step / 26
        y, z = math.sin(a) * 0.118, 0.708 + math.cos(a) * 0.121
        x = 0.05 + 0.026 * math.cos(a)
        size = 0.05 + 0.008 * (step % 3 - 1)
        m.ball((x, y, z), (size, size, size), (fur, "d6c7aa", "f3ebdb")[step % 3], "cloth", 9)
    hose(m, [(0.094, 0, 0.58), (0.102, 0, 0.5), (0.1, 0, 0.38)], [0.006] * 3, INK, "shell", 6)
    for z in (0.53, 0.45):
        m.tube((0.1, -0.03, z), (0.1, 0.03, z), 0.009, "a0632f", "wood", 8)
    husky(m, 0.05, 0.17, 0.53, -10)
    arm(m, -1, slate, ROSY)
    arm(m, 1, slate, ROSY)
    return m


def margrit_zumstein():
    """Posts cheese to people above the road. It is not the smell."""
    m = bust("margrit_zumstein", "f3eee2", ROSY, None, 1.05)
    face(m, ROSY, "b3aaa0", 0.85, -0.7, "open", nose=1.1)
    cap_of(m, "c9c2b6", 38, -30, 0.108)
    green = "3f7a56"
    cap_of(m, green, 47, -50, 0.117, "cloth", 0.7)
    for yaw, pitch in ((-40, 56), (0, 62), (40, 56), (-75, 38), (75, 38), (-20, 74), (30, 76), (-64, 20), (64, 20), (-100, 50), (100, 50)):
        m.ball(on_face(yaw, pitch, 0.0195), (0.015, 0.015, 0.012), "f6efdd", "cloth", 7)
    for side in (-1, 1):
        hose(m, [(0.028, side * 0.102, 0.645), (0.054, side * 0.062, 0.603), (0.076, side * 0.012, 0.588)], [0.014, 0.014, 0.012], green, "cloth", 8)
        hose(m, [(0.08, 0, 0.586), (0.098, side * 0.03, 0.565), (0.104, side * 0.05, 0.535)], [0.009, 0.017, 0.012], green, "cloth", 8, 1.2)
        # Bodice.
        hose(m, [(-0.02, side * 0.09, 0.592), (0.062, side * 0.084, 0.565), (0.098, side * 0.07, 0.5), (0.1, side * 0.062, 0.36)], [0.018] * 4, "8f3a34", "cloth", 8)
        m.box((0.094, side * 0.03, 0.4), (0.016, 0.07, 0.14), "8f3a34", "cloth", 0.006)
    m.ball((0.092, 0, 0.587), (0.022, 0.024, 0.022), green, "cloth", 9)
    for z in (0.375, 0.41, 0.445):
        m.tube((0.105, -0.018, z), (0.105, 0.018, z + 0.016), 0.004, "f6efdd", "cloth", 5)
    # A wheel of the good one, a slice is missing.
    m.at(0.115, 0.135, 0.465, -14, 0, 0)
    outline = [(math.cos(math.radians(a)) * 0.118, math.sin(math.radians(a)) * 0.118) for a in range(78, 78 + 306, 9)]
    ring = [(0.0, 0.0), *outline]
    for back, ahead, reach, color in ((-0.034, 0.034, 1.0, "c98a34"), (-0.03, 0.0365, 0.93, "f3cf63")):
        rows = [[(x, y * reach + (0 if reach == 1 else 0.002), z * reach) for y, z in ring] for x in (back, ahead)]
        loft(m, rows, color, "cloth")
    for y, z, size in ((-0.05, 0.03, 0.03), (0.01, -0.055, 0.036), (-0.07, -0.03, 0.022), (0.055, -0.02, 0.024), (-0.01, 0.075, 0.02), (-0.03, -0.09, 0.018)):
        m.ball((0.036, y, z), (0.008, size, size), "d29f35", "cloth", 12)
    m.at()
    arm(m, -1, "f3eee2", ROSY)
    arm(m, 1, "f3eee2", ROSY, (0.15, 0.07, 0.395), (0.03, 0.2, 0.41))
    return m


def bruno():
    """Director of a circus. Eleven clowns, one suitcase."""
    red, black = "c2303a", "22212a"
    m = bust("bruno", red, TAN, WHITE, 1.06)
    face(m, TAN, black, 0.7, 0.6, "wide", 4, 1.1)
    moustache(m, black, 1.55, 0.4, 1.0, 1.0)
    m.tube(on_face(0, -42, 0.004), on_face(0, -58, 0.02), 0.011, black, "cloth", 8, 0.003)
    cap_of(m, black, 34, -36, 0.109, "shell")
    m.at(-0.004, 0.0, 0.762, 0, -5, 5)
    lathe(m, [(0.0, -0.004), (0.14, 0.0), (0.158, 0.012), (0.16, 0.02), (0.15, 0.016), (0.106, 0.012), (0.1, 0.06), (0.102, 0.12), (0.114, 0.163), (0.112, 0.17), (0.0, 0.172)], black, "shell", 40)
    lathe(m, [(0.1055, 0.012), (0.1085, 0.014), (0.103, 0.052), (0.099, 0.054)], red, "shell", 40)
    m.at()
    collar(m, WHITE, 0.022)
    bow_tie(m, black, 1.25)
    for side in (-1, 1):
        m.at(-0.002, side * 0.132, 0.572, 0, 0, side * -24)
        m.tube((0, 0, -0.004), (0, 0, 0.012), 0.05, GOLD, "shell", 20, 0.044)
        for step in range(14):
            a = math.tau * step / 14
            m.tube((math.cos(a) * 0.046, math.sin(a) * 0.046, 0.0), (math.cos(a) * 0.052, math.sin(a) * 0.052, -0.034), 0.0068, "f0c860", "cloth", 5)
        m.at()
        lapel = panel(m, (0.1, side * 0.062, 0.47), (0.085, 0.2), side * 12, -5)
        lapel.patch([(0.5 - side * 0.5, 0.0), (0.5 + side * 0.4, 0.62), (0.5 + side * 0.15, 0.98), (0.5 - side * 0.02, 0.98)], black, lift=0.004)
        for z in (0.4, 0.45):
            m.ball((0.098, side * 0.09, z), (0.014, 0.02, 0.02), GOLD, "shell", 9)
    # For those at the back.
    m.at(0.1, 0.172, 0.505, 22, -24)
    lathe_along(m, [(-0.075, 0.018), (-0.05, 0.02), (0.02, 0.034), (0.07, 0.06), (0.078, 0.066)], "f4efe2", 22)
    lathe_along(m, [(0.07, 0.0605), (0.08, 0.069), (0.084, 0.069), (0.082, 0.06), (0.03, 0.028)], GOLD, 22)
    lathe_along(m, [(-0.02, 0.0265), (0.0, 0.031), (0.004, 0.032)], red, 22)
    m.tube((0.08, 0, 0), (0.0846, 0, 0), 0.059, "b3a994", "cloth", 22)
    m.tube((0.08, 0, 0), (0.0854, 0, 0), 0.03, "4b443c", "cloth", 18)
    m.at()
    arm(m, 1, red, TAN, (0.09, 0.17, 0.467), (0.03, 0.205, 0.38), WHITE)
    arm(m, -1, red, TAN)
    return m


def lathe_along(m, profile, color, sides=20, mat="shell"):
    """A turned body that lies along x: pairs of (x, radius)."""
    loft(m, [[(x, math.cos(math.tau * s / sides) * r, math.sin(math.tau * s / sides) * r) for s in range(sides)] for x, r in profile], color, mat)


def fondue_club():
    """The youngest of them. The pot is the hat of the club, the cheese is not washed off."""
    red, cheese = "c8402f", "f6c944"
    m = bust("fondue_club", "35506b", ROSY, None, 1.12)
    face(m, ROSY, "6b4024", 0.9, -0.5, "open", 3, 1.1)
    laugh(m, ROSY)
    cap_of(m, "6b4024", 30, -34, 0.11)
    m.at(-0.002, 0, 0.765, 0, -5, -5)
    lathe(m, [(0.1, -0.006), (0.128, 0.002), (0.142, 0.03), (0.143, 0.06), (0.134, 0.088), (0.128, 0.09), (0.1, 0.084)], red, "shell", 40)
    lathe(m, [(0.0, 0.106), (0.06, 0.102), (0.11, 0.094), (0.132, 0.09), (0.138, 0.084), (0.132, 0.078)][::-1], cheese, "shell", 40)
    for a, long in ((-62, 0.045), (-38, 0.07), (-12, 0.036), (8, 0.055), (30, 0.082), (52, 0.04), (75, 0.06), (100, 0.04), (-90, 0.05)):
        x, y = math.cos(math.radians(a)), math.sin(math.radians(a))
        hose(m, [(x * 0.128, y * 0.128, 0.092), (x * 0.1435, y * 0.1435, 0.078), (x * 0.147, y * 0.147, 0.09 - long * 0.7), (x * 0.146, y * 0.146, 0.088 - long)], [0.012, 0.0135, 0.0105, 0.0135], cheese, "shell", 8)
    m.tube((0.0, 0.135, 0.045), (-0.01, 0.235, 0.075), 0.013, "4a2f1f", "wood", 10, 0.017)
    m.at()
    # The bib, in the checks of every such place.
    size = (0.19, 0.2)
    bib = Sheet(m, lambda u, v: Vector((0.103 - 0.9 * ((u - 0.5) * 0.19) ** 2 - 0.05 * max(v - 0.75, 0.0), (u - 0.5) * 0.19 * (1.0 - 0.45 * max(v - 0.72, 0.0)), 0.385 + v * 0.2)), size)
    bib.body(WHITE, 8, 8, thick=0.003)
    for a in range(8):
        for b in range(8):
            if (a + b) % 2:
                bib.patch([(a / 8, b / 8), ((a + 1) / 8, b / 8), ((a + 1) / 8, (b + 1) / 8), (a / 8, (b + 1) / 8)], "d4594a", lift=0.002)
    scarf_ring = [(math.cos(math.tau * s / 14) * 0.06 + 0.004, math.sin(math.tau * s / 14) * 0.066, 0.596) for s in range(14)]
    hose(m, scarf_ring, [0.012] * 14, WHITE, "cloth", 8, closed=True, steps=1)
    # Bread, on the long fork.
    m.tube((0.12, -0.19, 0.42), (0.1, -0.2, 0.69), 0.0055, STEEL, "shell", 8)
    m.tube((0.122, -0.189, 0.4), (0.116, -0.192, 0.47), 0.011, "2f5a4c", "shell", 10)
    m.at(0.1, -0.201, 0.715, 24, 8, 14)
    m.box((0, 0, 0), (0.066, 0.066, 0.062), "e8c088", "cloth", 0.012, 2)
    m.box((0, 0, -0.022), (0.069, 0.069, 0.02), "a9642c", "cloth", 0.008, 2)
    m.box((0, 0, 0.022), (0.074, 0.074, 0.03), cheese, "shell", 0.013, 2)
    for y, long in ((-0.022, 0.05), (0.012, 0.075)):
        hose(m, [(0.034, y, 0.02), (0.039, y, 0.0), (0.038, y, 0.02 - long)], [0.01, 0.009, 0.0115], cheese, "shell", 8)
    m.at()
    arm(m, -1, "35506b", ROSY, (0.12, -0.19, 0.45), (0.04, -0.21, 0.375))
    arm(m, 1, "35506b", ROSY)
    return m


def mountain_rescue():
    """Hopes that nobody needs them. Hurry."""
    orange, dark = "ee7a28", "2a2f3a"
    m = bust("mountain_rescue", orange, BROWN, None, 1.06)
    face(m, BROWN, "1f1814", 0.35, 0.2, "open", flush=False)
    beard(m, "2a1f1a", 0.005)
    cap_of(m, "1f1814", 30, -40, 0.108)
    cap_of(m, "f4f4f0", 36, -18, 0.128, "shell", 0.9)
    rim = [(math.cos(math.tau * s / 28) * 0.124 - 0.003, math.sin(math.tau * s / 28) * 0.128, 0.723 + 0.044 * math.cos(math.tau * s / 28)) for s in range(28)]
    hose(m, rim, [0.0085] * 28, orange, "shell", 8, closed=True, steps=1)
    for side in (-1, 1):
        rows = [[tuple(HEAD + Vector((math.cos(math.radians(a)) * 0.133 - 0.003, side * (0.044 + s * 0.014) * math.cos(math.radians((a - 90) * 0.5)), math.sin(math.radians(a)) * 0.1335 * 1.05 - 0.007))) for s in (-side * 0.5, side * 0.5)] for a in range(48, 150, 8)]
        for low, high in zip(rows, rows[1:]):
            m.face([low[0], low[1], high[1], high[0]], orange, "shell")
        hose(m, [(0.022, side * 0.112, 0.7), (0.036, side * 0.1, 0.645), (0.06, side * 0.05, 0.595), (0.066, 0, 0.587)], [0.0062] * 4, dark, "strap", 6)
    # The lamp is on.
    m.at(0.112, 0, 0.786, 0, -20)
    m.box((0, 0, 0), (0.034, 0.066, 0.046), dark, "shell", 0.01, 2)
    m.tube((0.014, 0, 0), (0.025, 0, 0), 0.0205, "fff0c0", "lamp", 18)
    m.at()
    band = [(math.cos(math.radians(a)) * 0.13 - 0.003, math.sin(math.radians(a)) * 0.131, 0.752 + 0.03 * math.cos(math.radians(a))) for a in range(16, 345, 18)]
    hose(m, band, [0.0065] * len(band), dark, "strap", 6, 1.7)
    hose(m, [(math.cos(math.tau * s / 12) * 0.056, math.sin(math.tau * s / 12) * 0.06, 0.606) for s in range(12)], [0.02] * 12, dark, "cloth", 8, closed=True, steps=1)
    # A rope over the shoulder, thirty metres of it.
    for step in range(4):
        shift = step * 0.0165
        hose(m, [(-0.02, -0.092 - shift, 0.588 - shift * 0.4), (0.066, -0.066 - shift, 0.576 - shift * 0.6), (0.108, 0.0 - shift, 0.49 - shift * 0.4), (0.112, 0.08 - shift, 0.41 - shift * 0.3), (0.09, 0.13 - shift, 0.33)], [0.0105] * 5, ("3f7fc4", "6aa5dd")[step % 2], "cloth", 8)
    # The cross of the mountains, white.
    badge = Sheet(m, lambda u, v: Vector((0.1, -0.082 + (u - 0.5) * 0.05, 0.43 + (v - 0.5) * 0.05)), (0.05, 0.05))
    badge.stroke([(0.5, 0.02), (0.5, 0.98)], 0.018, WHITE)
    badge.stroke([(0.02, 0.5), (0.98, 0.5)], 0.018, WHITE)
    m.at(0.112, 0.19, 0.555, -8, -4, -8)
    m.box((0, 0, 0), (0.036, 0.056, 0.11), dark, "shell", 0.01, 2)
    m.box((0.019, 0, 0.026), (0.003, 0.038, 0.026), "9fd7c0", "screen", 0)
    for step in range(3):
        m.box((0.019, 0, -0.004 - step * 0.012), (0.003, 0.034, 0.005), "59606e", "shell", 0)
    m.tube((0, -0.017, 0.05), (0, -0.017, 0.135), 0.0068, dark, "rubber", 8, 0.0045)
    m.ball((0, 0.016, 0.058), (0.016, 0.016, 0.014), orange, "shell", 8)
    m.at()
    arm(m, 1, orange, BROWN, (0.11, 0.187, 0.497), (0.04, 0.205, 0.385), dark)
    arm(m, -1, orange, BROWN)
    return m


def miss_okoro():
    """Counts to twenty-eight all day long."""
    coral, teal, sun = "e4574c", "1f7f86", "f4b63c"
    m = bust("miss_okoro", teal, DEEP, "f7ead0", 0.92)
    face(m, DEEP, "1c1412", 1.0, -0.4, "open", 2, 1.0)
    # A head wrap with a knot, higher than any child in the class.
    cap_of(m, coral, 40, -40, 0.12, "cloth", 0.8)
    for turn, z, wide, color in ((0, 0.792, 0.112, coral), (25, 0.828, 0.104, sun), (55, 0.862, 0.088, coral)):
        ring = [(math.cos(math.tau * s / 20) * wide - 0.02, math.sin(math.tau * s / 20) * wide, z + 0.016 * math.cos(math.tau * s / 20 + math.radians(turn))) for s in range(20)]
        hose(m, ring, [0.03] * 20, color, "cloth", 10, closed=True, steps=1)
    m.ball((-0.02, 0, 0.872), (0.16, 0.16, 0.07), coral, "cloth", 16)
    m.ball((0.092, 0.02, 0.815), (0.055, 0.06, 0.055), sun, "cloth", 12)
    for side in (-1, 1):
        hose(m, [(0.094, 0.02 + side * 0.01, 0.815), (0.1, 0.02 + side * 0.05, 0.842), (0.092, 0.02 + side * 0.076, 0.862)], [0.01, 0.022, 0.012], sun, "cloth", 9, 1.2)
        hoop(m, (0.008, side * 0.112, 0.645), 0.024, 0.0045, GOLD, "shell", "x", 18, 6)
    glasses(m, GOLD, 0.03, 0.0036)
    collar(m, "f7ead0", 0.04)
    for side in (-1, 1):
        hose(m, [(0.05, side * 0.06, 0.594), (0.09, side * 0.045, 0.53), (0.108, side * 0.012, 0.46)], [0.0042] * 3, sun, "cloth", 6)
    m.tube((0.112, -0.014, 0.447), (0.112, 0.012, 0.447), 0.016, STEEL, "shell", 14)
    m.box((0.114, 0.022, 0.456), (0.014, 0.03, 0.012), STEEL, "shell", 0.003)
    # The paddle that everybody follows.
    m.tube((0.12, -0.19, 0.4), (0.108, -0.2, 0.6), 0.0085, "b5814c", "wood", 8)
    m.at(0.106, -0.201, 0.665, -4, -3)
    m.tube((-0.006, 0, 0), (0.006, 0, 0), 0.08, sun, "shell", 32, bevel=0.003)
    sign = Sheet(m, lambda u, v: Vector((0.0062, (u - 0.5) * 0.16, (v - 0.5) * 0.16)), (0.16, 0.16))
    sign.dot((0.5, 0.5), 0.066, WHITE, 28)
    sign.number("28", (0.21, 0.29), 0.066, 0.0125, "27324a", lift=0.0025)
    m.at()
    arm(m, -1, teal, DEEP, (0.118, -0.191, 0.46), (0.04, -0.205, 0.38))
    arm(m, 1, teal, DEEP)
    return m


def albert_quill():
    """Travels on every first day, always to the next place. Writes postcards, and they are right."""
    coat, felt, white = "6f5138", "5a3c26", "ece7dc"
    m = bust("albert_quill", coat, FAIR, "e9e0cb", 0.96)
    face(m, FAIR, white, 0.45, -0.9, "open", 1, 1.15)
    beard(m, white, 0.012, 0.5)
    moustache(m, white, 1.0, 1.0, 1.0)
    glasses(m, BRASS, 0.026, 0.0034)
    cap_of(m, white, 26, -44, 0.111)
    # A felt hat that has been to all eight airports.
    m.at(0.002, 0, 0.76, 0, -3, 3)
    rows = []
    for reach, z in ((0.0, -0.006), (0.12, -0.004), (0.166, -0.002), (0.172, 0.004), (0.164, 0.008), (0.112, 0.008), (0.107, 0.05), (0.098, 0.1), (0.084, 0.112), (0.05, 0.098), (0.0, 0.092)):
        ring = []
        for step in range(36):
            a = math.tau * step / 36
            # The brim dips in front, the crown is pinched.
            dip = -0.022 * max(math.cos(a), 0.0) ** 2 * (reach > 0.115) + 0.012 * math.sin(a) ** 2 * (reach > 0.115)
            pinch = 1.0 - 0.2 * max(math.cos(a), 0.0) ** 3 * (z > 0.06)
            ring.append((math.cos(a) * max(reach, 0.001) * (0.98 if reach > 0.115 else 1.04), math.sin(a) * max(reach, 0.001) * (0.94 if z < 0.06 else 0.94 * pinch), z + dip))
        rows.append(ring)
    loft(m, rows, felt, "cloth")
    hose(m, [(math.cos(math.tau * s / 24) * 0.114, math.sin(math.tau * s / 24) * 0.104, 0.021) for s in range(24)], [0.0115] * 24, "2e2119", "cloth", 6, 1.3, closed=True, steps=1)
    m.at()
    m.tube((-0.03, 0.118, 0.745), (0.075, 0.116, 0.715), 0.006, "e0a83a", "wood", 7)
    m.tube((0.075, 0.116, 0.715), (0.092, 0.1157, 0.71), 0.006, "e9cfa3", "wood", 7, 0.001)
    scarf(m, "5f7d6e", [(0.06, 0.05, 0.586), (0.095, 0.07, 0.53), (0.102, 0.066, 0.45), (0.1, 0.075, 0.39)])
    # Today's postcard: a belt with a loop, and a stamp.
    card = panel(m, (0.14, -0.155, 0.55), (0.15, 0.102), -8, -8, 8)
    card.body("f7efda", 1, 1, thick=0.004)
    card.patch([(0.05, 0.08), (0.55, 0.08), (0.55, 0.92), (0.05, 0.92)], "9cc7d6")
    card.patch([(0.05, 0.08), (0.55, 0.08), (0.55, 0.34), (0.05, 0.42)], "7da56a", lift=0.002)
    card.stroke([(0.3, 0.3), (0.3, 0.74)], 0.011, WHITE, lift=0.003)
    card.stroke([(0.13, 0.52), (0.3, 0.62), (0.47, 0.52)], 0.009, WHITE, lift=0.0032)
    card.stroke([(0.23, 0.33), (0.3, 0.38), (0.37, 0.33)], 0.007, WHITE, lift=0.0032)
    card.patch([(0.8, 0.66), (0.95, 0.66), (0.95, 0.92), (0.8, 0.92)], "b8392f")
    for row in range(3):
        card.stroke([(0.6 + step * 0.045, 0.5 - row * 0.15 + (0.03 if step % 2 else -0.03)) for step in range(9)], 0.0032, "3a4a72")
    arm(m, -1, coat, FAIR, (0.128, -0.165, 0.484), (0.05, -0.2, 0.385))
    arm(m, 1, coat, FAIR)
    return m


def harold():
    """The goose. He is not flying."""
    white, shade, beak = "f8f4ea", "ddd6c7", "ef8a2b"
    m = Model("harold")
    hose(m, [(-0.02, 0, 0.26), (-0.005, 0, 0.36), (0.0, 0, 0.44), (0.0, 0, 0.51), (0.0, 0, 0.58), (0.008, 0, 0.66), (0.018, 0, 0.72)], [0.15, 0.155, 0.12, 0.076, 0.058, 0.054, 0.054], white, "cloth", 26, steps=4)
    for side in (-1, 1):
        for step in range(3):
            m.ball((-0.05 - step * 0.012, side * (0.135 + step * 0.012), 0.36 - step * 0.035), (0.2, 0.05, 0.16 - step * 0.02), (shade, white, shade)[step], "cloth", 16)
    m.ball((0.03, 0, 0.765), (0.158, 0.14, 0.146), white, "cloth", 26)
    # A beak that has said no.
    rows = []
    for x, wide, high, z in ((0.075, 0.046, 0.04, 0.752), (0.105, 0.043, 0.036, 0.75), (0.15, 0.034, 0.024, 0.742), (0.185, 0.027, 0.014, 0.736), (0.198, 0.015, 0.007, 0.734)):
        rows.append([(x, y, up) for y, up in oval((0, z), (wide, high), 2.2, 18)])
    loft(m, rows, beak, "shell")
    for side in (-1, 1):
        hose(m, [(0.1, side * 0.041, 0.738), (0.15, side * 0.033, 0.731), (0.19, side * 0.019, 0.7305), (0.199, 0, 0.7305)], [0.0028] * 4, "8a4512", "cloth", 6)
        m.ball((0.128, side * 0.021, 0.773), (0.012, 0.006, 0.006), "a85a18", "cloth", 6)
        at = Vector((0.081, side * 0.049, 0.788))
        m.ball(at, (0.018, 0.021, 0.026), INK, "shell", 12)
        m.ball(at + Vector((0.008, 0.001, 0.006)), (0.006, 0.006, 0.007), WHITE, "shell", 6)
        # On principle.
        hose(m, [(0.108, side * 0.02, 0.7985), (0.094, side * 0.045, 0.8085), (0.07, side * 0.062, 0.817)], [0.007, 0.01, 0.006], shade, "cloth", 8)
    for step, (x, y, tall) in enumerate(((0.0, 0.0, 0.035), (-0.018, 0.016, 0.028), (-0.02, -0.014, 0.026))):
        m.tube((x, y, 0.828), (x - 0.03, y * 2.2, 0.838 + tall), 0.012, white, "cloth", 7, 0.002)
    # The number of his crate, on a string. He has kept it.
    ring = [(math.cos(math.tau * s / 14) * 0.082 + 0.002, math.sin(math.tau * s / 14) * 0.08, 0.523 - 0.014 * math.cos(math.tau * s / 14)) for s in range(14)]
    hose(m, ring, [0.007] * 14, "b8392f", "strap", 7, closed=True, steps=2)
    tag = panel(m, (0.15, 0.006, 0.452), (0.13, 0.1), 0, -20, 4)
    tag.body("f0e0b4", 1, 1, thick=0.005)
    tag.stroke([(0.04, 0.06), (0.96, 0.06), (0.96, 0.94), (0.04, 0.94), (0.04, 0.06)], 0.004, "9c2f22")
    tag.number("11", (0.24, 0.18), 0.064, 0.0135, INK)
    m.tube((0.084, 0.004, 0.512), (0.128, 0.006, 0.497), 0.003, "b8392f", "cloth", 5)
    for vert in m.mesh.verts:
        vert.co.z += 0.045
    return m


def ms_grey():
    """She inspects. No small talk."""
    grey, dark, steel = "8b9098", "4a4e57", "5f646e"
    m = bust("ms_grey", grey, FAIR, WHITE, 0.92)
    face(m, FAIR, dark, -0.35, 0.75, "narrow", 1, 0.8, False)
    cap_of(m, steel, 38, -38, 0.109, "shell")
    m.ball((-0.115, 0, 0.72), (0.09, 0.1, 0.1), steel, "shell", 14)
    # A hat without a joke.
    m.at(0.0, 0, 0.77, 0, -5)
    lathe(m, [(0.0, -0.002), (0.108, 0.0), (0.112, 0.004), (0.112, 0.056), (0.106, 0.062), (0.0, 0.064)], dark, "cloth", 40)
    lathe(m, [(0.1125, 0.006), (0.1145, 0.008), (0.1145, 0.02), (0.1125, 0.022)], "c9ccd2", "cloth", 40)
    m.at()
    # Glasses with corners.
    for side in (-1, 1):
        at = on_face(side * 23, 3, 0.012)
        m.at(at.x, at.y, at.z, side * 17)
        shape = [(0.0, side * a, b) for a, b in ((-0.027, 0.012), (0.012, 0.017), (0.036, 0.029), (0.028, -0.006), (0.014, -0.02), (-0.014, -0.02), (-0.026, -0.008))]
        hose(m, shape, [0.0043] * len(shape), INK, "shell", 6, closed=True, steps=2)
        m.at()
    hose(m, [on_face(-7, 7, 0.013), on_face(0, 8, 0.016), on_face(7, 7, 0.013)], [0.0036] * 3, INK, "shell", 6)
    collar(m, WHITE, 0.018)
    m.ball((0.1, 0, 0.567), (0.014, 0.024, 0.024), dark, "shell", 10)
    for side in (-1, 1):
        lapel = panel(m, (0.099, side * 0.05, 0.47), (0.07, 0.2), side * 10, -5)
        lapel.patch([(0.5 - side * 0.5, 0.0), (0.5 + side * 0.4, 0.62), (0.5 + side * 0.2, 0.98), (0.5 - side * 0.02, 0.98)], "757a83", lift=0.003)
    # The tape around her neck. It is the only colour she allows.
    tape = [(0.112, -0.074, 0.34), (0.112, -0.072, 0.44), (0.1, -0.072, 0.53), (0.05, -0.075, 0.592), (-0.03, -0.055, 0.622), (-0.055, 0, 0.625), (-0.03, 0.055, 0.622), (0.05, 0.075, 0.592), (0.1, 0.072, 0.53), (0.112, 0.074, 0.44), (0.112, 0.076, 0.34)]
    path = smooth(tape, 5)
    rows = []
    for index, point in enumerate(path):
        a, b = Vector(path[max(index - 1, 0)]), Vector(path[min(index + 1, len(path) - 1)])
        way = (b - a).normalized()
        out = Vector((point[0], point[1], 0.03))
        if point[0] > 0.0:
            out = Vector((1, 0, 0)).lerp(Vector((point[0], point[1], max(point[2] - 0.55, 0) * 6)), 0.6)
        out.normalize()
        side = way.cross(out).normalized()
        rows.append([tuple(Vector(point) + side * s * 0.0155 + out * o) for s, o in ((-1, 0.004), (1, 0.004), (1, -0.003), (-1, -0.003))])
    loft(m, rows, "f2c12e", "strap")
    for index in range(1, len(rows) - 1):
        a, b = Vector(rows[index][0]), Vector(rows[index][1])
        out = (Vector(rows[index][0]) - Vector(rows[index][3])).normalized() * 0.0008
        up = (Vector(rows[index + 1][0]) - Vector(rows[index][0])).normalized() * 0.0042
        long = 0.85 if index % 3 == 0 else 0.45
        m.face([a + out, a.lerp(b, long) + out, a.lerp(b, long) + out + up, a + out + up], INK, "cloth")
        m.face([a + out + up, a.lerp(b, long) + out + up, a.lerp(b, long) + out, a + out], INK, "cloth")
    # What she writes down.
    m.at(0.13, 0.168, 0.525, -12, -10, -6)
    m.box((0, 0, 0), (0.008, 0.13, 0.17), "6b4a30", "wood", 0.003)
    page = Sheet(m, lambda u, v: Vector((0.0046, (u - 0.5) * 0.114, -0.078 + v * 0.145)), (0.114, 0.145))
    page.body("fbf8ef", 1, 1, thick=0.001)
    for row in range(5):
        v = 0.8 - row * 0.165
        page.stroke([(0.1, v), (0.15, v - 0.045), (0.24, v + 0.05)], 0.0055, "3f7f62" if row != 2 else "b8392f")
        page.stroke([(0.36, v), (0.88 - 0.12 * (row % 2), v)], 0.005, "8b9098")
    m.box((0.008, 0, 0.078), (0.012, 0.05, 0.02), STEEL, "shell", 0.004)
    m.at()
    arm(m, 1, grey, FAIR, (0.128, 0.178, 0.452), (0.04, 0.198, 0.38))
    arm(m, -1, grey, FAIR)
    return m


def bo_larkin():
    """Runs with ten. Eleven is a different job."""
    vest, shirt, ginger = "f08a24", "e9eef2", "b8552a"
    m = bust("bo_larkin", shirt, ROSY, None, 0.94)
    # The vest of the hall over a white shirt.
    rings = []
    for z, deep, half in ((0.298, 0.099, 0.134), (0.42, 0.103, 0.138), (0.5, 0.101, 0.137), (0.555, 0.086, 0.1)):
        rings.append([(x, y * 0.94, z) for x, y in oval((0, 0), (deep, half), 2.5, 28)])
    loft(m, rings, vest, "cloth")
    for z in (0.36, 0.44):
        band = [(math.cos(math.tau * s / 28), math.sin(math.tau * s / 28)) for s in range(28)]
        hose(m, [(0.105 * abs(c) ** 0.8 * (1 if c > 0 else -1), 0.132 * abs(s) ** 0.8 * (1 if s > 0 else -1), z) for c, s in band], [0.008] * 28, "eef3d2", "strap", 6, 1.6, closed=True, steps=1)
    face(m, ROSY, ginger, 0.9, -0.5, "wide", 2, 0.9)
    laugh(m, ROSY)
    # Hair that has been running as well.
    cap_of(m, ginger, 42, -30, 0.11)
    for step in range(7):
        a = math.radians(-66 + step * 22)
        top = HEAD + Vector((0.055 + 0.02 * math.cos(a), 0.085 * math.sin(a), 0.085))
        hose(m, [top, top + Vector((-0.02, 0.008 * math.sin(a), 0.035)), top + Vector((-0.06, 0.02 * math.sin(a), 0.05))], [0.024, 0.02, 0.004], ginger, "cloth", 8)
    # A band around the head, for the sweat.
    ring = [tuple(HEAD + Vector((math.cos(math.tau * s / 24) * 0.112 - 0.002, math.sin(math.tau * s / 24) * 0.111, 0.05 + 0.01 * math.cos(math.tau * s / 24)))) for s in range(24)]
    hose(m, ring, [0.0125] * 24, "2f7fbf", "cloth", 8, 1.5, closed=True, steps=1)
    # Two cases of the ten.
    for side, color, strap in ((-1, "3d7f8a", "e6d7ae"), (1, "b23f35", "3a2b22")):
        m.at(0.115, side * 0.205, 0.345, side * 14)
        m.box((0, 0, 0), (0.075, 0.13, 0.17), color, "shell", 0.014)
        m.box((0.002, 0, 0.035), (0.078, 0.134, 0.014), strap, "strap", 0.002)
        hose(m, [(0, -0.03, 0.084), (0, -0.026, 0.108), (0, 0.026, 0.108), (0, 0.03, 0.084)], [0.006] * 4, DARK, "shell", 7)
        m.at()
        arm(m, side, shirt, ROSY, (0.122, side * 0.2, 0.452), (0.03, side * 0.2, 0.4))
    return m


def ines_vidal():
    """Closes gates. Can look for her pen for exactly twenty seconds."""
    navy, wine, black = "27406b", "a3324a", "221a1c"
    m = bust("ines_vidal", navy, BROWN, WHITE, 0.88)
    face(m, BROWN, black, 0.35, 0.1, "open", 4, 0.8)
    cap_of(m, black, 40, -34, 0.11)
    m.ball((-0.095, 0, 0.77), (0.085, 0.09, 0.085), black, "shell", 16)
    # The pen. It has been there all the time.
    m.tube((-0.1, -0.075, 0.755), (-0.075, 0.098, 0.812), 0.0062, "e8b63a", "shell", 8)
    m.tube((-0.075, 0.098, 0.812), (-0.0725, 0.113, 0.817), 0.0062, "3a2b22", "shell", 8, 0.001)
    # The small hat of the gates.
    m.at(0.01, 0, 0.79, 0, -8, 5)
    lathe(m, [(0.0, -0.004), (0.082, 0.0), (0.086, 0.006), (0.078, 0.036), (0.0, 0.042)], navy, "cloth", 32)
    lathe(m, [(0.0865, 0.004), (0.0885, 0.008), (0.0868, 0.016), (0.085, 0.017)], GOLD, "cloth", 32)
    m.at()
    collar(m, WHITE, 0.022)
    # The scarf with a knot at the side.
    ring = [(math.cos(math.tau * s / 14) * 0.058 + 0.004, math.sin(math.tau * s / 14) * 0.063, 0.603 - 0.008 * math.cos(math.tau * s / 14)) for s in range(14)]
    hose(m, ring, [0.014] * 14, wine, "cloth", 9, closed=True, steps=2)
    hose(m, [(0.055, 0.035, 0.598), (0.092, 0.058, 0.572), (0.102, 0.075, 0.53)], [0.012, 0.017, 0.022], wine, "cloth", 9, 0.6)
    hose(m, [(0.055, 0.035, 0.598), (0.098, 0.036, 0.568), (0.11, 0.03, 0.528)], [0.012, 0.016, 0.02], wine, "cloth", 9, 0.6)
    for side in (-1, 1):
        m.ball((0.004, side * 0.114, 0.668), (0.014, 0.014, 0.014), GOLD, "shell", 10)
        lapel = panel(m, (0.099, side * 0.05, 0.47), (0.066, 0.2), side * 10, -5)
        lapel.patch([(0.5 - side * 0.5, 0.0), (0.5 + side * 0.4, 0.62), (0.5 + side * 0.2, 0.98), (0.5 - side * 0.02, 0.98)], "1d3154", lift=0.003)
    # The hand that says: one moment.
    arm(m, -1, navy, BROWN, (0.13, -0.178, 0.545), (0.05, -0.2, 0.42))
    for finger in range(4):
        y = -0.202 + finger * 0.016
        hose(m, [(0.134, y, 0.56), (0.138, y - 0.001 + finger * 0.001, 0.596), (0.134, y - 0.002 + finger * 0.002, 0.622 - 0.006 * abs(finger - 1.6))], [0.0095, 0.009, 0.007], BROWN, "cloth", 8)
    arm(m, 1, navy, BROWN)
    return m


def gustav_rehn():
    """Can wake a motor. It will do that once."""
    blue, grey, oil = "3f5f86", "9a968e", "37322d"
    m = bust("gustav_rehn", blue, TAN, "c9b48a", 1.08)
    face(m, TAN, grey, -0.1, 0.35, "narrow", 0, 1.3)
    beard(m, grey, 0.018, 0.2)
    moustache(m, grey, 1.05, 1.3, 1.35)
    cap_of(m, grey, 24, -40, 0.108)
    # A flat cap, older than the belts.
    m.at(0.012, 0, 0.765, 0, 4)
    rows = []
    for reach, z in ((0.0, -0.004), (0.112, -0.002), (0.128, 0.012), (0.124, 0.034), (0.09, 0.056), (0.0, 0.062)):
        rows.append([(math.cos(math.tau * s / 32) * max(reach, 0.001) * 1.02 + 0.01, math.sin(math.tau * s / 32) * max(reach, 0.001) * 0.95, z - 0.012 * math.cos(math.tau * s / 32) * (z > 0.02)) for s in range(32)])
    loft(m, rows, "5b5348", "cloth")
    hose(m, [(0.098, -0.075, 0.0), (0.142, -0.045, -0.006), (0.152, 0, -0.008), (0.142, 0.045, -0.006), (0.098, 0.075, 0.0)], [0.012, 0.015, 0.016, 0.015, 0.012], "4a4339", "cloth", 8, 0.5)
    m.at()
    # A smear he has not noticed since Tuesday.
    m.ball(on_face(48, -4, -0.004), (0.018, 0.04, 0.014), oil, "cloth", 8)
    for side in (-1, 1):
        hose(m, [(0.02, side * 0.075, 0.578), (0.085, side * 0.07, 0.53), (0.106, side * 0.066, 0.43)], [0.012] * 3, "2f4766", "cloth", 8, 0.5)
        m.ball((0.112, side * 0.066, 0.45), (0.012, 0.022, 0.022), BRASS, "shell", 10)
    pocket = panel(m, (0.107, 0, 0.385), (0.11, 0.075), 0, -2)
    pocket.body("34506f", 1, 1, thick=0.004)
    m.tube((0.113, -0.02, 0.37), (0.113, -0.02, 0.45), 0.006, "d9b23c", "shell", 8)
    # The spanner, held like a pen.
    a, b = Vector((0.128, -0.19, 0.4)), Vector((0.128, -0.16, 0.6))
    m.tube(a, b, 0.0105, STEEL, "shell", 10)
    for side in (-1, 1):
        hose(m, [b, b + Vector((0, side * 0.026, 0.016)), b + Vector((0, side * 0.024 + 0.006, 0.046))], [0.011, 0.012, 0.008], STEEL, "shell", 8)
    arm(m, -1, blue, TAN, (0.13, -0.184, 0.46), (0.045, -0.21, 0.385))
    arm(m, 1, blue, TAN)
    return m


def mrs_pell():
    """Can stop a queue with one sentence about the system."""
    lilac, silver, rim = "9a7fb0", "dcdce2", "8c2f52"
    m = bust("mrs_pell", lilac, FAIR, "f6efe2", 0.98)
    face(m, FAIR, "a9a6ad", 0.75, -0.9, "open", 2, 0.9)
    # A wave that was set on Friday and holds until Friday.
    cap_of(m, silver, 36, -46, 0.114, "cloth", 0.7)
    for ring_at, (reach, z, size, count) in enumerate(((0.112, 0.735, 0.03, 13), (0.095, 0.785, 0.031, 11), (0.055, 0.815, 0.032, 7))):
        for step in range(count):
            a = math.tau * (step + 0.5 * (ring_at % 2)) / count
            if ring_at == 0 and math.cos(a) > 0.45:
                continue
            m.ball((math.cos(a) * reach - 0.006, math.sin(a) * reach, z), (size * 1.9, size * 1.9, size * 1.7), silver, "cloth", 12)
    glasses(m, rim, 0.031, 0.0046)
    # The chain of the glasses, and pearls.
    for side in (-1, 1):
        hose(m, [(0.0, side * 0.113, 0.705), (0.0, side * 0.122, 0.65), (0.03, side * 0.1, 0.6)], [0.0028] * 3, GOLD, "shell", 6)
        m.ball((0.006, side * 0.113, 0.662), (0.018, 0.018, 0.018), "f7f0e6", "shell", 10)
    for step in range(13):
        a = math.radians(-84 + step * 14)
        m.ball((math.cos(a) * 0.09 + 0.01, math.sin(a) * 0.082, 0.582 - 0.03 * math.cos(a)), (0.017, 0.017, 0.017), "f7f0e6", "shell", 10)
    for side in (-1, 1):
        lapel = panel(m, (0.1, side * 0.055, 0.46), (0.06, 0.2), side * 10, -5)
        lapel.patch([(0.5 - side * 0.5, 0.0), (0.5 + side * 0.4, 0.62), (0.5 + side * 0.2, 0.98), (0.5 - side * 0.02, 0.98)], "866a9d", lift=0.003)
    # The handset. The system is on the line.
    a, b = Vector((0.03, 0.132, 0.735)), Vector((0.085, 0.118, 0.615))
    hose(m, [a, a.lerp(b, 0.5) + Vector((0.012, 0.035, 0)), b], [0.014, 0.012, 0.014], "b8392f", "shell", 10)
    m.ball(a, (0.04, 0.036, 0.046), "b8392f", "shell", 14)
    m.ball(b, (0.044, 0.036, 0.04), "b8392f", "shell", 14)
    arm(m, 1, lilac, FAIR, (0.072, 0.16, 0.655), (0.05, 0.215, 0.5))
    arm(m, -1, lilac, FAIR)
    return m


def tobias():
    """Lost and found. The hats are not his, not one of them."""
    moss, mustard = "56683f", "c9962f"
    m = bust("tobias", moss, TAN, "e8dfca", 1.03)
    face(m, TAN, "cfc8bb", 0.8, -1.0, "open", 2, 1.3)
    beard(m, "d9d3c6", 0.02, 0.9)
    moustache(m, "e4dfd4", 1.1, 1.0, 1.2)
    cap_of(m, "d9d3c6", 26, -44, 0.109)
    # A flat cap, a straw hat on it, and a fez that somebody misses.
    m.at(0.0, 0, 0.762, 0, -6, 3)
    rows = []
    for reach, z in ((0.104, -0.004), (0.12, 0.004), (0.136, 0.022), (0.128, 0.042), (0.09, 0.056), (0.001, 0.06)):
        rows.append([(math.cos(math.tau * s / 32) * reach * (1.0 + 0.12 * max(math.cos(math.tau * s / 32), 0) ** 2) + 0.004, math.sin(math.tau * s / 32) * reach, z - 0.012 * max(math.cos(math.tau * s / 32), 0) ** 2) for s in range(32)])
    loft(m, rows, "7a6a55", "cloth")
    brim = [[(math.cos(math.radians(a)) * reach * (0.92 + 0.08 * math.cos(math.radians(a))), math.sin(math.radians(a)) * reach * 0.86, z) for a in range(-56, 57, 8)] for reach, z in ((0.11, 0.004), (0.16, -0.012), (0.168, -0.019), (0.16, -0.021), (0.11, -0.006))]
    loft(m, brim, "655745", "cloth", caps=False)
    m.at(0.0, 0.01, 0.815, 0, -3, -7)
    lathe(m, [(0.0, -0.004), (0.13, -0.002), (0.134, 0.004), (0.13, 0.009), (0.086, 0.008), (0.084, 0.044), (0.078, 0.048), (0.0, 0.048)], "ecd08a", "cloth", 36)
    lathe(m, [(0.0855, 0.009), (0.088, 0.011), (0.087, 0.029), (0.0845, 0.031)], "2f5f8a", "cloth", 36)
    m.at(-0.004, 0.0, 0.862, 0, 0, 9)
    lathe(m, [(0.0, 0.0), (0.056, 0.0), (0.0575, 0.004), (0.045, 0.062), (0.042, 0.065), (0.0, 0.066)], "b8323a", "cloth", 28)
    hose(m, [(0, 0, 0.066), (0.028, 0.03, 0.068), (0.046, 0.044, 0.056), (0.053, 0.048, 0.03)], [0.0035, 0.0035, 0.0035, 0.0035], INK, "cloth", 6)
    m.tube((0.053, 0.048, 0.034), (0.055, 0.05, 0.004), 0.0055, INK, "cloth", 8, 0.0095)
    m.at()
    collar(m, "e8dfca", 0.03)
    for side in (-1, 1):
        hose(m, [(-0.01, side * 0.078, 0.594), (0.066, side * 0.07, 0.566), (0.1, side * 0.045, 0.49), (0.101, side * 0.02, 0.4)], [0.019] * 4, mustard, "cloth", 8)
    # Everything is somewhere: keys, and a label for whatever comes next.
    m.at(0.13, 0.165, 0.545)
    hoop(m, (0, 0, 0), 0.044, 0.0052, BRASS, "shell", "x", 26, 7)
    for turn, long, color in ((-32, 0.082, STEEL), (-6, 0.09, GOLD), (24, 0.078, "8c6a3a")):
        a = math.radians(turn - 90)
        y, z = math.cos(a), math.sin(a)
        start = Vector((0.004, y * 0.044, z * 0.044))
        end = start + Vector((0, y, z)) * long
        hoop(m, start + Vector((0, y, z)) * 0.012, 0.0125, 0.0045, color, "shell", "x", 14, 6)
        m.tube(start + Vector((0, y, z)) * 0.024, end, 0.0048, color, "shell", 7)
        for back in (0.004, 0.018):
            foot = end - Vector((0, y, z)) * back
            m.tube(foot, foot + Vector((0, -z, y)) * 0.016, 0.0042, color, "shell", 6)
    m.at()
    arm(m, 1, moss, TAN, (0.122, 0.165, 0.595), (0.05, 0.215, 0.44))
    label = panel(m, (0.112, -0.076, 0.455), (0.066, 0.092), -8, -4, -7)
    label.body("f0e0b4", 1, 1, thick=0.003)
    label.ring((0.5, 0.86), 0.006, 0.003, "9c2f22", 10)
    label.stroke([(0.24, 0.52), (0.34, 0.68), (0.62, 0.7), (0.72, 0.55), (0.5, 0.4), (0.5, 0.3)], 0.009, "9c2f22", soft=3)
    label.dot((0.5, 0.15), 0.0065, "9c2f22", 10)
    arm(m, -1, moss, TAN)
    return m


EVERYBODY = (maud_finch, edmund_gander, philippa_wren, walter_coombe, ada_klein, reto_aebischer, britt_halvorsen, jonas_rask, margrit_zumstein, bruno, fondue_club, mountain_rescue, miss_okoro, albert_quill, harold, ms_grey, tobias, bo_larkin, ines_vidal, gustav_rehn, mrs_pell)


if __name__ == "__main__":
    from signers_dune import DUNE_PEOPLE
    from signers_moor import MOOR_PEOPLE
    from signers_middle import MIDDLE_PEOPLE
    from signers_north import NORTH_PEOPLE
    from signers_sea import SEA_PEOPLE

    export("signers", triangles([build() for build in (*EVERYBODY, *SEA_PEOPLE, *MOOR_PEOPLE, *DUNE_PEOPLE, *NORTH_PEOPLE, *MIDDLE_PEOPLE)]), "out/portraits")
