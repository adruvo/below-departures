"""Those who sign at Costa Mirage and Old Harbour. They follow the rules of `signers.py`, which exports them
with the others."""

import math

from craft import lathe
from forms import hoop, hose
from kit import DARK, STEEL, WHITE
from mathutils import Matrix, Vector
from shapes import loft
from signers import BRASS, BROWN, DEEP, FAIR, GOLD, INK, ROSY, TAN, arm, bow_tie, bust, cap_of, collar, face, laugh, moustache, on_face, panel, scarf


def lapels(m, color, wide=0.066, y=0.05):
    for side in (-1, 1):
        lapel = panel(m, (0.099, side * y, 0.47), (wide, 0.2), side * 10, -5)
        lapel.patch([(0.5 - side * 0.5, 0.0), (0.5 + side * 0.4, 0.62), (0.5 + side * 0.2, 0.98), (0.5 - side * 0.02, 0.98)], color, lift=0.003)


def glasses(m, color, lens, size=0.03, y=0.038, mat="shell", up=4.0):
    """Two round glasses with their bridge."""
    for side in (-1, 1):
        at = on_face(side * 23, up, 0.013)
        m.at(at.x, at.y, at.z, side * 14)
        if lens:
            m.tube((-0.003, 0, 0), (0.002, 0, 0), size, lens, mat, 18)
        hoop(m, (0, 0, 0), size, 0.0045, color, "shell", "x", 22, 6)
        m.at()
        hose(m, [on_face(side * 40, up, 0.014), on_face(side * 72, up + 1, 0.01), on_face(side * 92, up + 1, 0.008)], [0.0034] * 3, color, "shell", 6)
    hose(m, [on_face(-8, up + 2, 0.016), on_face(0, up + 4, 0.018), on_face(8, up + 2, 0.016)], [0.0036] * 3, color, "shell", 6)


def flower(m, at, size, color, heart=GOLD):
    at = Vector(at)
    for step in range(6):
        a = math.tau * step / 6
        m.ball(at + Vector((0, math.cos(a), math.sin(a))) * size * 0.62, (size * 0.5, size * 0.9, size * 0.9), color, "cloth", 9)
    m.ball(at + Vector((size * 0.2, 0, 0)), (size * 0.5, size * 0.6, size * 0.6), heart, "cloth", 9)


def consuelo_prado():
    """Costa Breeze. Has seen every sunset and rates them."""
    teal, black = "17a094", "2a1c1c"
    m = bust("consuelo_prado", teal, BROWN, None, 0.94)
    face(m, BROWN, black, 0.8, -0.3, "open", 4, 0.85)
    cap_of(m, black, 42, -40, 0.112)
    for y, z, size in ((0.0, 0.822, 0.1), (0.045, 0.8, 0.085), (-0.045, 0.8, 0.085)):
        m.ball((-0.035, y, z), (size, size, size * 0.85), black, "cloth", 14)
    flower(m, (0.045, 0.082, 0.785), 0.05, "e4485a")
    # Her glasses wait on the hair until six.
    for side in (-1, 1):
        at = on_face(side * 21, 48, 0.016)
        m.at(at.x, at.y, at.z, side * 14, -44)
        m.tube((-0.004, 0, 0), (0.004, 0, 0), 0.034, "3b2a24", "shell", 20)
        hoop(m, (0.003, 0, 0), 0.034, 0.005, WHITE, "shell", "x", 22, 6)
        m.at()
        hoop(m, (0.012, side * 0.107, 0.655), 0.02, 0.0042, GOLD, "shell", "y", 18, 6)
    # White beads, and the mark she gives.
    for step in range(13):
        a = math.radians(-84 + step * 14)
        m.ball((math.cos(a) * 0.088 + 0.004, math.sin(a) * 0.085, 0.59 - 0.032 * math.cos(a)), (0.02, 0.02, 0.02), WHITE, "shell", 8)
    m.tube((0.12, 0.166, 0.38), (0.12, 0.166, 0.53), 0.007, "b5814c", "wood", 8)
    m.tube((0.122, 0.166, 0.585), (0.13, 0.166, 0.585), 0.078, WHITE, "shell", 30)
    sign = panel(m, (0.1315, 0.166, 0.585), (0.12, 0.12))
    sign.ring((0.5, 0.5), 0.068, 0.005, "e4485a", 28)
    sign.number("7", (0.34, 0.2), 0.072, 0.013, "c2303a")
    arm(m, 1, teal, BROWN, (0.12, 0.166, 0.43), (0.04, 0.2, 0.37))
    arm(m, -1, teal, BROWN)
    return m


def dez_hale():
    """Flip Flop Air. Barefoot since April."""
    orange, hair = "f0813a", "e8c57e"
    m = bust("dez_hale", orange, TAN, "f3e6c8")
    face(m, TAN, "b98f4a", 1.0, -0.8, "narrow", 2)
    laugh(m, TAN)
    # Zinc on the nose.
    hose(m, [on_face(-14, -3, 0.005), on_face(0, -3, 0.022), on_face(14, -3, 0.005)], [0.006, 0.011, 0.006], WHITE, "cloth", 8)
    cap_of(m, hair, 46, -52, 0.115, low=0.7)
    for index, (y, x, long) in enumerate(((0.108, 0.02, 0.13), (0.112, -0.03, 0.15), (0.09, -0.07, 0.16), (0.09, 0.055, 0.08))):
        for side in (-1, 1):
            hose(m, [(x, side * y, 0.76), (x + 0.012, side * (y + 0.012), 0.69), (x - 0.004, side * (y + 0.004), 0.76 - long)], [0.024, 0.023, 0.005], (hair, "d4aa5c")[index % 2], "cloth", 8)
    for y in (-0.05, -0.012, 0.03):
        hose(m, [(0.03, y, 0.82), (0.09, y * 1.3 - 0.01, 0.8), (0.112, y * 1.5 - 0.025, 0.757)], [0.018, 0.02, 0.004], hair, "cloth", 8)
    # Shells on a string, palms on the shirt.
    for step in range(9):
        a = math.radians(-64 + step * 16)
        m.ball((math.cos(a) * 0.066 + 0.018, math.sin(a) * 0.066, 0.592 - 0.018 * math.cos(a)), (0.016, 0.02, 0.014), WHITE, "cloth", 7)
    collar(m, "f7a35f", 0.045)
    for y, z in ((0.09, 0.5), (-0.085, 0.45), (0.08, 0.38), (-0.095, 0.53)):
        flower(m, (0.094 - abs(y) * 0.12, y, z), 0.026, "fff1cf", "17a094")
    # The left one. The right one is somewhere on the beach.
    m.at(0.125, 0.17, 0.575, 12, 0, -14)
    outline = [(0.0, -0.09), (0.028, -0.082), (0.03, -0.03), (0.036, 0.04), (0.026, 0.085), (0.0, 0.096), (-0.028, 0.082), (-0.036, 0.04), (-0.027, -0.03), (-0.026, -0.082)]
    loft(m, [[(x, y, z) for y, z in outline] for x in (-0.009, 0.007)], "35b0c4", "rubber")
    hose(m, [(0.008, -0.031, -0.012), (0.03, -0.014, 0.032), (0.01, 0.0, 0.062), (0.03, 0.014, 0.032), (0.008, 0.031, -0.012)], [0.006] * 5, "f4c430", "rubber", 7)
    m.at()
    arm(m, 1, orange, TAN, (0.105, 0.17, 0.485), (0.04, 0.2, 0.39))
    arm(m, -1, orange, TAN)
    return m


def moved(m, y, size, x=0.0):
    """Whoever is there so far steps aside."""
    turn = Matrix.Translation((x, y, 0.42)) @ Matrix.Scale(size, 4) @ Matrix.Translation((0, 0, -0.42))
    for vert in m.mesh.verts:
        vert.co = turn @ vert.co


def marchetti_sisters():
    """Sunny Side Jets. Sisters, one signature each: yes, no, yes then."""
    yellow = "f0bc28"
    m = None
    for index, (coat, band, smile, tilt, up) in enumerate(((yellow, "c2303a", 0.9, -0.6, 3), ("fff3cf", yellow, -0.35, 0.9, -1))):
        m = bust("marchetti_sisters", coat, FAIR, None, 0.86, m)
        face(m, FAIR, "6b2f1c", smile, tilt, "open", up, 0.85)
        cap_of(m, "8a3a20", 40, -44, 0.111)
        for side in (-1, 1):
            m.ball((-0.015, side * 0.105, 0.79), (0.082, 0.078, 0.082), "8a3a20", "cloth", 14)
            m.ball((0.0, side * 0.113, 0.655), (0.02, 0.02, 0.026), GOLD, "shell", 8)
        arc = [on_face(a, 60 - abs(a) * 0.36, 0.014) for a in range(-90, 91, 18)]
        hose(m, arc, [0.012] * len(arc), band, "cloth", 8, 0.7)
        scarf(m, band)
        if index:
            # Arms folded: that is a no.
            hose(m, [(0.0, -0.13, 0.53), (0.05, -0.15, 0.43), (0.12, -0.02, 0.42), (0.11, 0.09, 0.44)], [0.04, 0.043, 0.036, 0.033], coat, "cloth", 12)
            m.ball((0.112, 0.1, 0.445), (0.055, 0.06, 0.055), FAIR, "cloth", 12)
            hose(m, [(0.0, 0.13, 0.53), (0.045, 0.155, 0.45), (0.105, 0.06, 0.4), (0.105, -0.04, 0.395)], [0.04, 0.043, 0.036, 0.034], coat, "cloth", 12)
            for vert in m.mesh.verts:
                if not vert.tag:
                    vert.co.y -= 0.125
                    vert.co.x += 0.03
            continue
        # One pen is enough for two.
        arm(m, 1, coat, FAIR, (0.1, 0.17, 0.5), (0.04, 0.19, 0.39))
        m.tube((0.12, 0.2, 0.46), (0.115, 0.15, 0.59), 0.009, "2f5f8a", "shell", 10)
        m.tube((0.115, 0.15, 0.59), (0.1138, 0.1415, 0.612), 0.009, GOLD, "shell", 10, 0.001)
        moved(m, 0.13, 0.97, -0.03)
        for vert in m.mesh.verts:
            vert.tag = True
    moved(m, 0.0, 0.84)
    return m


def flamenco_troupe():
    """Carmela Reyes. One needs to hear her feet."""
    red, black = "b3202f", "1f171b"
    m = bust("flamenco_troupe", red, TAN, None, 0.88)
    face(m, TAN, black, -0.05, 0.7, "open", 4, 0.85)
    cap_of(m, black, 37, -40, 0.109)
    m.ball((-0.09, 0, 0.72), (0.09, 0.105, 0.095), black, "shell", 16)
    # The comb stands like a gate behind her head.
    fan = [(math.sin(math.radians(a)) * (0.098 if step % 2 else 0.09), math.cos(math.radians(a)) * (0.13 if step % 2 else 0.12)) for step, a in enumerate(range(-70, 71, 10))]
    loft(m, [[(x, y, 0.76 + z) for y, z in [(-0.045, 0.02), *fan, (0.045, 0.02)]] for x in (-0.052, -0.04)], "7a4a24", "shell")
    for a in range(-50, 51, 25):
        b = math.radians(a)
        m.tube((-0.0385, math.sin(b) * 0.04, 0.76 + math.cos(b) * 0.062), (-0.0385, math.sin(b) * 0.075, 0.76 + math.cos(b) * 0.1), 0.006, GOLD, "shell", 6)
    flower(m, (0.028, -0.1, 0.752), 0.056, "e8384a", "8e1524")
    for side in (-1, 1):
        hoop(m, (0.01, side * 0.112, 0.647), 0.022, 0.0045, GOLD, "shell", "y", 18, 6)
        # Frills on the shoulders.
        for row in range(3):
            hose(m, [(0.07 - 0.012 * abs(s - 3) + 0.004, side * (0.07 + s * 0.013), 0.567 - row * 0.022 - s * 0.006 + (0.006 if s % 2 else 0)) for s in range(7)], [0.013] * 7, (red, "d63a48")[row % 2], "cloth", 7)
    arm(m, 1, red, TAN, (0.03, 0.19, 0.73), (0.0, 0.225, 0.57))
    m.at(0.06, 0.18, 0.762, 0, 20)
    for z, tilt in ((0.012, -12), (-0.012, 14)):
        m.ball((0.0, 0.0, z), (0.052, 0.056, 0.018), "4a2a18", "shell", 14)
    m.at()
    arm(m, -1, red, TAN)
    return m


def silent_retreat():
    """The Slow Water Retreat. They use very little."""
    linen, dark = "d9cfb8", "b3a68a"
    m = bust("silent_retreat", linen, DEEP, None, 1.02)
    face(m, DEEP, "4a3428", 0.55, -0.4, "closed", 0, 0.95)
    # The hood, wide and without a sound.
    cap_of(m, linen, 44, -74, 0.128, low=0.72)
    hood = [on_face(a, 46 - (abs(a) / 100) ** 1.3 * 118, 0.026) for a in range(-100, 101, 20)]
    hose(m, hood, [0.016] * len(hood), dark, "cloth", 9)
    for side in (-1, 1):
        hose(m, [(0.0, side * 0.12, 0.66), (0.02, side * 0.112, 0.6), (0.05, side * 0.08, 0.565)], [0.03, 0.036, 0.03], linen, "cloth", 10)
    hose(m, [(0.05, 0.085, 0.57), (0.105, 0.02, 0.5), (0.105, -0.045, 0.42)], [0.012, 0.013, 0.013], dark, "cloth", 8)
    # A candle, for both floors.
    lathe(m, [(0.0, 0.0), (0.05, 0.0), (0.054, 0.008), (0.03, 0.016), (0.0, 0.017)], BRASS, "shell", 24, at=(0.15, 0.0, 0.465))
    m.tube((0.15, 0, 0.48), (0.15, 0, 0.545), 0.02, "f4ead2", "cloth", 16)
    m.tube((0.15, 0, 0.545), (0.15, 0, 0.557), 0.002, INK, "cloth", 5)
    hose(m, [(0.15, 0, 0.553), (0.15, 0, 0.572), (0.15, 0.002, 0.6)], [0.006, 0.0115, 0.0], "ffb63d", "lamp", 9)
    for side in (-1, 1):
        arm(m, side, linen, DEEP, (0.13, side * 0.048, 0.448), (0.05, side * 0.18, 0.385))
    return m


def nell_tregenza():
    """Harbour Hopper. Her boat learned to fly."""
    oil, green = "f2b821", "2f6f6a"
    m = bust("nell_tregenza", green, ROSY, "e9ecea")
    face(m, ROSY, "9a4a22", 0.8, -0.3, "open", 1, 1.0)
    for yaw, pitch in ((30, -8), (37, -5), (34, -13), (-30, -8), (-37, -5), (-34, -13)):
        m.ball(on_face(yaw, pitch, -0.001), (0.006, 0.007, 0.007), "b5633a", "cloth", 6)
    cap_of(m, "b5562a", 30, -30, 0.108)
    for side in (-1, 1):
        # Plaits, tied with tarred string.
        for step in range(5):
            m.ball((0.03 + step * 0.008, side * (0.106 + step * 0.004), 0.675 - step * 0.032), (0.038, 0.036, 0.042), ("b5562a", "a34a20")[step % 2], "cloth", 9)
        m.tube((0.064, side * 0.123, 0.535), (0.066, side * 0.124, 0.518), 0.016, DARK, "cloth", 9)
    # The hat for bad weather: long behind.
    m.at(-0.004, 0, 0.752, 0, -7)
    rows = []
    for reach, z in ((0.105, -0.002), (0.142, -0.012), (0.146, -0.007), (0.118, 0.012), (0.112, 0.045), (0.085, 0.085), (0.04, 0.103), (0.001, 0.106)):
        rows.append([((math.cos(math.tau * s / 36) * reach - (0.05 * max(-math.cos(math.tau * s / 36), 0) if reach > 0.13 else 0.0)), math.sin(math.tau * s / 36) * reach, z - (0.05 * max(-math.cos(math.tau * s / 36), 0) if reach > 0.13 else 0.0)) for s in range(36)])
    loft(m, rows, oil, "shell")
    m.at()
    # Stripes under the coat.
    for z in (0.44, 0.475, 0.51, 0.545):
        wide = 0.018 + (z - 0.42) * 0.29
        m.box((0.1 - max(z - 0.51, 0) * 0.35, 0, z), (0.004, wide * 1.8, 0.012), "2c4a78", "cloth", 0)
    lapels(m, "25574f")
    # A rope with a loop that will hold.
    for step in range(4):
        hoop(m, (0.12 + step * 0.004, 0.172, 0.47 - step * 0.004), 0.055 - step * 0.003, 0.0095, ("d9b77c", "c49f60")[step % 2], "cloth", "x", 24, 7, squash=1.35)
    arm(m, 1, green, ROSY, (0.115, 0.17, 0.54), (0.04, 0.2, 0.41))
    arm(m, -1, green, ROSY)
    return m


def benedetto_fusco():
    """Grand Opera Air. Conducts with a boarding pass."""
    black, white = "24232b", "e9e6de"
    m = bust("benedetto_fusco", black, FAIR, WHITE, 0.98)
    face(m, FAIR, "bdb8ad", 0.2, 1.1, "closed", 7, 1.2)
    moustache(m, "d8d4ca", 0.9, 0.3, 0.8, 1.0)
    # Hair like the last act.
    cap_of(m, white, 58, -40, 0.107)
    for index in range(26):
        a = math.radians(52 + index * 9.9)
        x, y = math.cos(a), math.sin(a)
        far, up = 1.0 + 0.16 * ((index * 7) % 3), 0.765 - 0.05 * (index % 3)
        m.ball((x * 0.098 * far - 0.01, y * 0.108 * far, up), (0.066, 0.066, 0.058), (white, "d3cfc4")[index % 2], "cloth", 9)
        hose(m, [(x * 0.1 * far, y * 0.11 * far, up + 0.01), (x * 0.13 * far, y * 0.142 * far, up + 0.022), (x * 0.148 * far, y * 0.16 * far, up + 0.006)], [0.018, 0.014, 0.002], (white, "d3cfc4")[index % 2], "cloth", 6)
    collar(m, WHITE, 0.018)
    bow_tie(m, WHITE, 1.05)
    lapels(m, "3a3843", 0.075)
    flower(m, (0.098, -0.07, 0.5), 0.024, "c2303a", "8e1524")
    # The boarding pass gives the entry.
    arm(m, 1, black, FAIR, (0.08, 0.2, 0.63), (0.03, 0.225, 0.48))
    m.tube((0.095, 0.195, 0.635), (0.1, 0.176, 0.66), 0.012, FAIR, "cloth", 8)
    card = panel(m, (0.108, 0.182, 0.715), (0.056, 0.13), -10, 0, 16)
    card.body("f3ead4", 1, 1, "f3ead4", thick=0.003)
    card.patch([(0.0, 0.8), (1.0, 0.8), (1.0, 1.0), (0.0, 1.0)], "9b2c3f", lift=0.0024)
    for v in (0.62, 0.5, 0.38):
        card.stroke([(0.15, v), (0.85 - (0.62 - v), v)], 0.0045, INK, lift=0.0026)
    for step in range(5):
        card.stroke([(0.16 + step * 0.16, 0.08), (0.16 + step * 0.16, 0.26)], 0.003 + 0.002 * (step % 2), INK, lift=0.0026)
    arm(m, -1, black, FAIR)
    return m


def mr_smith():
    """Embassy Wings. So he says."""
    coat, hat = "4a5568", "39414f"
    m = bust("mr_smith", coat, FAIR, WHITE, 1.0)
    face(m, FAIR, "4a3a2c", -0.1, 0.2, "open", 2)
    glasses(m, INK, INK, 0.031, up=3)
    cap_of(m, "4a3a2c", 22, -30, 0.106)
    m.at(0.0, 0, 0.75, 0, 7)
    lathe(m, [(0.0, -0.004), (0.142, -0.002), (0.152, 0.006), (0.144, 0.013), (0.108, 0.008), (0.104, 0.06), (0.09, 0.096), (0.05, 0.09), (0.0, 0.086)], hat, "cloth", 36)
    lathe(m, [(0.1085, 0.008), (0.1115, 0.011), (0.1095, 0.034), (0.106, 0.036)], INK, "cloth", 36)
    m.at()
    # The collar is up, in every weather.
    for side in (-1, 1):
        rows = []
        for z, reach in ((0.55, 0.076), (0.6, 0.082), (0.655, 0.105)):
            rows.append([(math.cos(math.radians(a)) * reach, side * math.sin(math.radians(a)) * reach * 1.08, z - 0.03 * max(math.cos(math.radians(a)), 0) * (z > 0.6)) for a in range(28, 181, 19)])
        loft(m, rows if side < 0 else [row[::-1] for row in rows], coat, "cloth", caps=False)
        loft(m, [row[::-1] for row in rows] if side < 0 else rows, "3a4354", "cloth", caps=False)
    m.tube((0.09, 0, 0.6), (0.104, 0, 0.44), 0.012, "9b2c3f", "cloth", 8, 0.02)
    # A newspaper with two holes. He reads it often.
    paper = panel(m, (0.165, 0.0, 0.445), (0.27, 0.19), 0, -12)
    paper.body("ece6d6", 2, 1, thick=0.004)
    paper.stroke([(0.5, 0.02), (0.5, 0.98)], 0.003, "b9b2a0", lift=0.0026)
    for side in (-1, 1):
        middle = 0.5 + side * 0.24
        paper.stroke([(middle - 0.18, 0.88), (middle + 0.18, 0.88)], 0.015, INK, lift=0.003)
        for row in range(4):
            paper.stroke([(middle - 0.18, 0.3 - row * 0.075), (middle + 0.18 - 0.03 * row, 0.3 - row * 0.075)], 0.0042, "6d6a62", lift=0.003)
    for side in (-1, 1):
        paper.dot((0.5 + side * 0.12, 0.58), 0.016, INK, 14, lift=0.0032)
        arm(m, side, coat, FAIR, (0.16, side * 0.142, 0.42), (0.05, side * 0.2, 0.37))
    return m


def marnie_pike():
    """Fishwife Freight. Sells fish at six and seats at seven."""
    blue, cloth = "4f7386", "d64b3c"
    m = bust("marnie_pike", blue, ROSY, None, 1.22)
    face(m, ROSY, "7a4a30", 0.9, 0.5, "open", 0, 1.15)
    laugh(m, ROSY)
    # The scarf around her head, knotted in front.
    cap_of(m, cloth, 38, -66, 0.117, low=0.85)
    for yaw, pitch in ((-40, 52), (0, 74), (42, 50), (-78, 30), (78, 30), (-14, 50), (18, 55)):
        m.ball(on_face(yaw, pitch, 0.0145), (0.014, 0.014, 0.014), WHITE, "cloth", 7)
    for side in (-1, 1):
        hose(m, [on_face(0, 44, 0.016), on_face(side * 16, 56, 0.05), on_face(side * 26, 60, 0.07)], [0.014, 0.024, 0.006], cloth, "cloth", 8, 0.6)
        hoop(m, (0.012, side * 0.108, 0.645), 0.017, 0.0045, GOLD, "shell", "y", 16, 6)
    m.ball(on_face(0, 44, 0.018), (0.028, 0.03, 0.028), "b83a2e", "cloth", 10)
    # An apron that has seen it all.
    apron = panel(m, (0.1025, 0.0, 0.44), (0.17, 0.24))
    apron.body("e8e4d6", 1, 1, thick=0.004)
    for u, v in ((0.24, 0.3), (0.7, 0.2), (0.62, 0.62)):
        apron.dot((u, v), 0.011, "a9c0c4", 10, lift=0.003)
    for side in (-1, 1):
        hose(m, [(0.1, side * 0.07, 0.555), (0.06, side * 0.08, 0.59), (0.0, side * 0.085, 0.6)], [0.008] * 3, "e8e4d6", "cloth", 7)
    # Fresh.
    m.at(0.125, 0.2, 0.6, 0, 0, 12)
    rings = []
    for z, half, thick in ((-0.13, 0.012, 0.007), (-0.09, 0.018, 0.012), (-0.02, 0.04, 0.02), (0.05, 0.036, 0.021), (0.1, 0.02, 0.015), (0.125, 0.004, 0.006)):
        rings.append([(math.cos(math.tau * s / 16) * thick, math.sin(math.tau * s / 16) * half, z) for s in range(16)])
    loft(m, rings, "8fb0bd", "shell")
    loft(m, [[(x, y, -0.125 - z) for y, z in ((-0.006, 0.0), (0.006, 0.0), (0.042, 0.05), (0.0, 0.03), (-0.042, 0.05))] for x in (-0.004, 0.004)], "5f8494", "shell")
    m.ball((0.016, 0.008, 0.08), (0.008, 0.017, 0.017), WHITE, "shell", 9)
    m.ball((0.02, 0.008, 0.081), (0.005, 0.008, 0.008), INK, "shell", 7)
    hose(m, [(0.016, -0.024, 0.055), (0.021, -0.004, 0.048), (0.016, 0.02, 0.052)], [0.0025] * 3, "5f8494", "cloth", 5)
    m.at()
    arm(m, 1, blue, ROSY, (0.12, 0.205, 0.49), (0.04, 0.235, 0.4))
    arm(m, -1, blue, ROSY)
    return m


def tram_drivers():
    """They have never left before the bell."""
    navy, gold = "2c3c55", GOLD
    m = bust("tram_drivers", navy, TAN, WHITE, 1.05)
    face(m, TAN, "8c8478", 0.15, 0.5, "narrow", 1, 1.15)
    moustache(m, "a39a8c", 1.2, 0.9, 1.3)
    cap_of(m, "8c8478", 26, -36, 0.107)
    m.at(-0.002, 0, 0.762, 0, -4)
    lathe(m, [(0.0, -0.004), (0.11, -0.002), (0.113, 0.034), (0.14, 0.058), (0.136, 0.072), (0.06, 0.082), (0.0, 0.083)], navy, "cloth", 36)
    lathe(m, [(0.1125, 0.004), (0.1155, 0.007), (0.1165, 0.026), (0.1135, 0.029)], gold, "cloth", 36)
    peak = [[(math.cos(math.radians(a)) * reach, math.sin(math.radians(a)) * reach * 0.92, z) for a in range(-58, 59, 10)] for reach, z in ((0.108, 0.006), (0.152, -0.018), (0.158, -0.024), (0.15, -0.026), (0.108, -0.004))]
    loft(m, peak, INK, "shell", caps=False)
    m.at()
    # A tram on the badge.
    badge = panel(m, (0.1255, 0, 0.8), (0.05, 0.036), 0, 10)
    badge.body(gold, 1, 1, thick=0.004, mat="shell")
    badge.patch([(0.2, 0.3), (0.8, 0.3), (0.8, 0.78), (0.2, 0.78)], "9b2c3f", lift=0.0026)
    for u in (0.34, 0.66):
        badge.dot((u, 0.24), 0.004, INK, 8, lift=0.003)
        badge.patch([(u - 0.1, 0.5), (u + 0.1, 0.5), (u + 0.1, 0.7), (u - 0.1, 0.7)], WHITE, lift=0.003)
    collar(m, WHITE, 0.02)
    m.tube((0.092, 0, 0.592), (0.104, 0, 0.44), 0.012, INK, "cloth", 8, 0.02)
    lapels(m, "22304a")
    for side in (-1, 1):
        for z in (0.38, 0.43):
            m.ball((0.1, side * 0.06, z), (0.012, 0.018, 0.018), gold, "shell", 9)
    # The bell. Until then everybody stays where they are.
    arm(m, 1, navy, TAN, (0.1, 0.18, 0.58), (0.03, 0.21, 0.44))
    m.tube((0.105, 0.18, 0.56), (0.105, 0.18, 0.635), 0.012, WALNUT, "wood", 10)
    lathe(m, [(0.0, 0.0), (0.05, -0.005), (0.056, 0.0), (0.05, 0.012), (0.038, 0.04), (0.028, 0.062), (0.0, 0.07)], gold, "shell", 26, at=(0.105, 0.18, 0.632))
    m.ball((0.105, 0.18, 0.625), (0.018, 0.018, 0.018), INK, "shell", 8)
    arm(m, -1, navy, TAN)
    return m


WALNUT = "6b4226"


def chess_club():
    """From the desk to the plane in one move."""
    vest, shirt = "3c6b4c", "efe6cf"
    m = bust("chess_club", shirt, DEEP, None, 0.92)
    face(m, DEEP, "1f1a18", -0.15, 0.8, "open", 3, 0.95)
    glasses(m, GOLD, None, 0.034)
    cap_of(m, "26201e", 42, -34, 0.112)
    for index in range(16):
        a = math.tau * index / 16
        m.ball((math.cos(a) * 0.07 - 0.012, math.sin(a) * 0.088, 0.785 + 0.018 * (index % 2)), (0.056, 0.056, 0.056), "26201e", "cloth", 8)
    # A knitted vest in squares.
    front = panel(m, (0.1, 0, 0.42), (0.2, 0.2))
    front.body(vest, 1, 1, thick=0.004)
    for row in range(4):
        for column in range(4):
            if (row + column) % 2:
                u, v = 0.1 + column * 0.2, 0.08 + row * 0.2
                front.patch([(u, v), (u + 0.2, v), (u + 0.2, v + 0.2), (u, v + 0.2)], "e9dcae", lift=0.0028)
    collar(m, shirt, 0.028)
    bow_tie(m, "9b2c3f", 0.9)
    # The queen has been thinking for a while.
    lathe(m, [(0.0, 0.0), (0.036, 0.0), (0.038, 0.01), (0.028, 0.02), (0.017, 0.036), (0.014, 0.08), (0.024, 0.088), (0.016, 0.094), (0.03, 0.122), (0.026, 0.126), (0.0, 0.122)], WHITE, "shell", 24, at=(0.12, 0.17, 0.53))
    for step in range(7):
        a = math.tau * step / 7
        m.ball((0.12 + math.cos(a) * 0.026, 0.17 + math.sin(a) * 0.026, 0.659), (0.013, 0.013, 0.016), WHITE, "shell", 7)
    m.ball((0.12, 0.17, 0.664), (0.02, 0.02, 0.02), WHITE, "shell", 9)
    arm(m, 1, shirt, DEEP, (0.115, 0.172, 0.505), (0.04, 0.195, 0.39))
    # The other hand is on the clock.
    m.box((0.14, -0.13, 0.39), (0.05, 0.13, 0.07), WALNUT, "wood", 0.006)
    dials = panel(m, (0.1665, -0.13, 0.39), (0.12, 0.06))
    for u, hand in ((0.25, (0.33, 0.8)), (0.75, (0.6, 0.62))):
        dials.dot((u, 0.5), 0.023, WHITE, 20, lift=0.001)
        dials.stroke([(u, 0.5), hand], 0.004, INK, lift=0.003)
    m.tube((0.14, -0.1, 0.425), (0.14, -0.1, 0.44), 0.009, STEEL, "shell", 10)
    arm(m, -1, shirt, DEEP, (0.13, -0.155, 0.45), (0.04, -0.2, 0.39))
    return m


SEA_PEOPLE = (consuelo_prado, dez_hale, marchetti_sisters, flamenco_troupe, silent_retreat, nell_tregenza, benedetto_fusco, mr_smith, marnie_pike, tram_drivers, chess_club)
