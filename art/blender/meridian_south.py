"""The south side of Meridian Intercontinental: the forecourt in front of the check-in halls, and the wing
that money adds to a pier. Both begin at the edge of the pit (y = 0) and reach to the south (-y).
"""

import math

from forms import hoop, insert, pane, turned
from kit import DARK, Model
from meridian import CREAM, GOLD, LEAF, LEAF_DARK, LIGHT, MARBLE, MARBLE_SHADE, NAVY, PIERS, ULTRA, VELVET, letter, rays, velvet_bench
from works import figure

DEEP = 13.4
"""As far as people come from, see DOOR_AWAY in crowd_view.gd."""


def forecourt():
    """The floor of one pier, 32 fields wide, with steps down to the lawn."""
    m = Model("forecourt")
    m.box((0, -DEEP / 2 - 0.13, -0.68), (32.0, DEEP - 0.26, 1.34), MARBLE_SHADE, "cloth", 0)
    for column in range(16):
        for row in range(6):
            x, y = -15.0 + column * 2.0, -1.36 - row * 2.2
            m.box((x, y, -0.004), (1.96, 2.16, 0.012), MARBLE if (column + row) % 2 else CREAM, "cloth", 0)
    m.box((0, -DEEP + 0.16, 0.0), (32.0, 0.3, 0.02), NAVY, "shell", 0)
    m.box((0, -DEEP + 0.36, 0.0), (32.0, 0.06, 0.022), GOLD, "shell", 0)
    for step in range(4):
        m.box((0, -DEEP - 0.2 - step * 0.4, -0.16 - step * 0.3 - 0.4), (32.0, 0.42, 0.8), (MARBLE, CREAM)[step % 2], "cloth", 0)
    # Hedges between the ways in, and a lamp at each end of them.
    for x, half in ((-15.4, 0.6), (-4.5, 1.3), (15.4, 0.6)):
        y = -DEEP + 0.95
        m.box((x, y, 0.17), (half * 2, 0.62, 0.34), CREAM, "shell", 0.02)
        m.box((x, y, 0.48), (half * 2 - 0.12, 0.5, 0.4), LEAF, "cloth", 0.12, 2)
        m.box((x, y, 0.3), (half * 2 + 0.03, 0.66, 0.05), GOLD, "shell", 0)
        for side in (-half + 0.3, half - 0.3):
            m.ball((x + side, y, 0.86), (0.5, 0.5, 0.5), LEAF_DARK, "cloth", 9)
        m.tube((x, y, 0.4), (x, y, 2.1), 0.035, GOLD, "shell", 7)
        m.ball((x, y, 2.24), (0.34, 0.34, 0.34), LIGHT, "lamp", 9)
        hoop(m, (x, y, 2.24), 0.19, 0.02, GOLD, "shell", "z", 12, 4)
    return m


def rope_line(m, x, start, end, posts):
    spots = [start + (end - start) * step / (posts - 1) for step in range(posts)]
    for y in spots:
        m.tube((x, y, 0.02), (x, y, 0.07), 0.14, GOLD, "shell", 10, 0.11)
        m.tube((x, y, 0.07), (x, y, 0.72), 0.028, GOLD, "shell", 6)
        m.ball((x, y, 0.77), (0.11, 0.11, 0.11), GOLD, "shell", 7)
    for one, two in zip(spots, spots[1:]):
        for step in range(5):
            a, b = (one + (two - one) * (step + i) / 5 for i in (0, 1))
            low, high = (0.66 - 0.2 * math.sin(math.pi * (step + i) / 5) for i in (0, 1))
            m.tube((x, a, low), (x, b, high), 0.035, VELVET, "cloth", 5)


def wing(pier):
    """A carpet, a rope and a vault of glass with the letter of the pier: two more desks for its hall."""
    color = PIERS[pier][0]
    m = Model(f"wing_{pier}")
    # The carpet from the vault to the desks.
    m.box((0, -7.1, 0.012), (5.3, 10.9, 0.02), GOLD, "shell", 0)
    m.box((0, -7.1, 0.02), (5.1, 10.7, 0.02), color, "cloth", 0)
    m.box((0, -7.1, 0.026), (4.7, 10.3, 0.02), NAVY, "cloth", 0)
    for step in range(7):
        y = -3.0 - step * 1.4
        m.at(0, y, 0.037, 45)
        m.box((0, 0, 0), (0.5, 0.5, 0.004), GOLD if step % 2 else color, "cloth", 0)
        m.at()
        for side in (-1, 1):
            m.at(side * 2.0, y - 0.7, 0.037, 45)
            m.box((0, 0, 0), (0.2, 0.2, 0.004), GOLD, "cloth", 0)
            m.at()
    rope_line(m, 0.0, -3.1, -8.1, 5)
    # The vault: ribs of white and gold, every other field of glass open to the sky.
    front, back, half, spring, rise = -12.5, -9.1, 3.15, 2.1, 1.35
    ribs = 5
    steps = 14
    bow = [(math.cos(math.pi * s / steps) * half, spring + math.sin(math.pi * s / steps) * rise) for s in range(steps + 1)]
    spots = [back + (front - back) * step / (ribs - 1) for step in range(ribs)]
    for index, y in enumerate(spots):
        is_end = index in (0, ribs - 1)
        for (x0, z0), (x1, z1) in zip(bow, bow[1:]):
            m.tube((x0, y, z0), (x1, y, z1), 0.1 if is_end else 0.07, CREAM if is_end else GOLD, "shell", 6)
        for side in (-half, half):
            m.tube((side, y, 0), (side, y, spring), 0.12 if is_end else 0.08, CREAM, "shell", 10)
            m.tube((side, y, 0.0), (side, y, 0.22), 0.19, GOLD, "shell", 10, 0.14)
            m.tube((side, y, spring - 0.12), (side, y, spring + 0.04), 0.13, GOLD, "shell", 10, 0.17)
    for index, (one, two) in enumerate(zip(spots, spots[1:])):
        for step, ((x0, z0), (x1, z1)) in enumerate(zip(bow, bow[1:])):
            if (step + index) % 2 or step in (0, steps - 1):
                corners = [(x0, one, z0), (x0, two, z0), (x1, two, z1), (x1, one, z1)]
                tint = ("8fc6ee", "a9d6f4")[index % 2]
                m.face(corners, tint, "window")
                m.face(corners[::-1], tint, "window")
    for step in (2, 5, 9, 12):
        x, z = bow[step]
        m.tube((x, back, z), (x, front, z), 0.045, GOLD, "shell", 5)
    # The face to the south: a sun of gold behind the letter.
    face = Model("face")
    rays(face, 0, spring + 0.32, 0.72, 1.24, GOLD, 13, 8, 172, 0.02, 0.62)
    face.tube((0.0, 0, spring + 0.42), (0.1, 0, spring + 0.42), 0.66, color, "shell", 28)
    hoop(face, (0.09, 0, spring + 0.42), 0.66, 0.05, GOLD, "shell", "x", 28, 5)
    letter(face, pier, 0.15, 0, spring + 0.42, 0.72, LIGHT)
    face.at()
    insert(m, face, 0, front - 0.06, 0, -90)
    m.box((0, front, spring - 0.12), (half * 2, 0.14, 0.2), CREAM, "shell", 0.02)
    m.box((0, front - 0.02, spring - 0.12), (half * 2 + 0.02, 0.14, 0.07), color, "shell", 0)
    for step in range(9):
        m.ball((-2.6 + step * 0.65, front - 0.1, spring - 0.12), (0.1, 0.1, 0.1), LIGHT, "lamp", 6)
    # Places to wait at both sides, under the glass.
    for side in (-1, 1):
        insert(m, velvet_bench(), side * 2.45, -10.8, 0.03, 0 if side < 0 else 180, size=0.95)
        x = side * 2.5
        turned(m, (x, -9.45, 0.03), [(0.16, 0.0), (0.2, 0.06), (0.26, 0.4), (0.28, 0.45), (0.0, 0.42)], ULTRA, "shell", 12)
        m.ball((x, -9.45, 0.72), (0.62, 0.62, 0.62), LEAF, "cloth", 9)
        m.ball((x, -9.45, 1.12), (0.4, 0.4, 0.4), LEAF_DARK, "cloth", 8)
        m.tube((x, back + 0.5, 0.0), (x, back + 0.5, 1.5), 0.03, GOLD, "shell", 6)
        m.box((x, back + 0.5, 1.6), (0.72, 0.07, 0.42), DARK, "paint", 0.015)
        pane(m, (x, back + 0.46, 1.6), (0.62, 0.32), "7ec8ff", "screen", "right")
        pane(m, (x, back + 0.54, 1.6), (0.62, 0.32), "7ec8ff", "screen", "left")
    figure(m, -2.36, -10.5, 0.13, 0, "b5703a", "3b3f4c", 1, "2b1c14")
    figure(m, -2.36, -11.15, 0.13, 0, "e8d9b8", "2f4a70", 0, "d8d4cc")
    figure(m, 2.36, -10.9, 0.13, 180, "3f8a78", "2c3340", 2, "c98a3c")
    figure(m, 1.45, -8.9, 0.03, 120, "14192c", "14192c", 3, "2b1c14", scarf=GOLD)
    return m


def models():
    yield forecourt()
    for pier in PIERS:
        yield wing(pier)
