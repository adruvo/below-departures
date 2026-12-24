"""The name of the game, drawn for it: no typeface.

BELOW stands on a yellow sign that says DEPARTURES, as it would hang in a terminal. The O is a
suitcase. All letters are built from bars, bows and slants of one weight, like letters cut from
sheet metal. A letter is `high` units high; x runs to the right, y down.

python store/logotype.py out.png [width]     only looks at it
"""

import math
import sys

from PIL import Image, ImageChops, ImageDraw

INK = (22, 24, 30)
CREAM = (255, 248, 232)
YELLOW = (255, 194, 31)
ORANGE = (255, 106, 44)
SEAM = (196, 62, 20)
FINE = 4
"""Letters are drawn this many times larger and then scaled down,"""
LEAST = 3200
"""and never narrower than this."""

WIDTHS = {"B": 74, "E": 64, "L": 60, "O": 84, "W": 112, "D": 78, "P": 72, "A": 86, "R": 76, "T": 70, "U": 78, "S": 72, "M": 98}
"""How much closer two letters stand whose shapes leave a hole between them."""
KERNING = {"LO": -3, "OW": -4, "PA": -14, "AR": -3, "RT": -2, "TU": -1}
HIGH = 100.0


class Pen:
    """A mask of one letter in units."""

    def __init__(self, wide, scale):
        self.scale = scale
        self.mask = Image.new("L", (math.ceil(wide * scale) + 2, math.ceil(HIGH * scale) + 2), 0)
        self.draw = ImageDraw.Draw(self.mask)

    def bar(self, left, top, right, bottom, light=255):
        s = self.scale
        self.draw.rectangle((left * s, top * s, right * s, bottom * s), fill=light)

    def bow(self, left, top, right, bottom, radius, corners, light=255):
        """A box of which some corners are round: top left, top right, bottom right, bottom left."""
        s = self.scale
        self.draw.rounded_rectangle((left * s, top * s, right * s, bottom * s), radius * s, fill=light, corners=corners)

    def slant(self, points, light=255):
        self.draw.polygon([(x * self.scale, y * self.scale) for x, y in points], fill=light)


RIGHT, LEFT, ALL = (False, True, True, False), (True, False, False, True), (True, True, True, True)


def letter(name, weight, scale):
    wide, w, high = WIDTHS[name], weight, HIGH
    pen = Pen(wide, scale)
    thin = w * 0.86
    if name == "B":
        middle = high * 0.49
        pen.bow(0, 0, wide - 4, middle + thin / 2, 25, RIGHT)
        pen.bow(0, middle - thin / 2, wide, high, 27, RIGHT)
        pen.bow(w, thin, wide - 4 - w, middle - thin / 2, 8, RIGHT, 0)
        pen.bow(w, middle + thin / 2, wide - w, high - thin, 9, RIGHT, 0)
    elif name in "EL":
        pen.bar(0, 0, w, high)
        pen.bar(0, high - thin, wide, high)
        if name == "E":
            pen.bar(0, 0, wide, thin)
            pen.bar(0, (high - thin) / 2 - 1, wide - 7, (high + thin) / 2 - 1)
    elif name == "O":
        pen.bow(0, 0, wide, high, 23, ALL)
        pen.bow(w, thin, wide - w, high - thin, 7, ALL, 0)
    elif name == "D":
        pen.bow(0, 0, wide, high, 34, RIGHT)
        pen.bow(w, thin, wide - w, high - thin, 14, RIGHT, 0)
    elif name in "PR":
        low = high * (0.62 if name == "P" else 0.58)
        pen.bow(0, 0, wide - (0 if name == "P" else 3), low, 27, RIGHT)
        pen.bow(w, thin, wide - w - (0 if name == "P" else 3), low - thin, 9, RIGHT, 0)
        pen.bar(0, 0, w, high)
        if name == "R":
            pen.slant([(wide * 0.36, low - 2), (wide * 0.36 + w * 1.12, low - 2), (wide + 1, high), (wide - w * 1.18, high)])
    elif name == "T":
        pen.bar(0, 0, wide, thin)
        pen.bar((wide - w) / 2, 0, (wide + w) / 2, high)
    elif name == "U":
        pen.bow(0, 0, wide, high, 31, (False, False, True, True))
        pen.bow(w, -20, wide - w, high - thin, 12, (False, False, True, True), 0)
    elif name == "S":
        middle, r = high / 2, 25
        pen.bow(0, 0, wide, middle + thin / 2, r, (True, False, False, True))
        pen.bow(0, middle - thin / 2, wide, high, r, (False, True, True, False))
        pen.bow(w, thin, wide + 9, middle - thin / 2, 8, LEFT, 0)
        pen.bow(-9, middle + thin / 2, wide - w, high - thin, 8, RIGHT, 0)
    elif name == "A":
        flat = w * 0.62
        half = wide / 2
        pen.slant([(half - flat, 0), (half + flat, 0), (wide, high), (0, high)])
        pen.slant([(half, 17), (half + 12, high * 0.6), (half - 12, high * 0.6)], 0)
        pen.slant([(half - 15.5, high * 0.6 + thin * 0.9), (half + 15.5, high * 0.6 + thin * 0.9), (half + 21, high + 2), (half - 21, high + 2)], 0)
    elif name == "M":
        pen.bar(0, 0, w, high)
        pen.bar(wide - w, 0, wide, high)
        for turn in (lambda x: x, lambda x: wide - x):
            pen.slant([(turn(0), 0), (turn(w * 1.1), 0), (turn(wide / 2 + w * 0.5), 68), (turn(wide / 2 - w * 0.5), 68)])
    elif name == "W":
        side = w * 1.06
        foot = wide * 0.27
        for turn in (lambda x: x, lambda x: wide - x):
            pen.slant([(turn(0), 0), (turn(side), 0), (turn(foot + side / 2), high), (turn(foot - side / 2 + 1), high)])
            pen.slant([(turn(foot + side / 2), high), (turn(foot - side / 2 + 1), high), (turn(wide / 2 - side * 0.42), 10), (turn(wide / 2 + side * 0.42), 10)])
    return pen.mask


def places(text, gap):
    """Where each letter of a line stands, and how wide the line is."""
    result, x = [], 0.0
    for index, name in enumerate(text):
        if index:
            x += gap + KERNING.get(text[index - 1] + name, 0)
        result.append((name, x))
        x += WIDTHS[name]
    return result, x


def line(text, weight, gap, scale, skip=""):
    """A mask of a line of letters."""
    spots, wide = places(text, gap)
    mask = Image.new("L", (math.ceil(wide * scale), math.ceil(HIGH * scale) + 2), 0)
    for name, at in spots:
        if name not in skip:
            layer = Image.new("L", mask.size, 0)
            layer.paste(letter(name, weight, scale), (round(at * scale), 0))
            mask = ImageChops.lighter(mask, layer)
    return mask


def suitcase(picture, left, top, scale, weight):
    """The O: a ring with a grip and two seams."""
    pen = ImageDraw.Draw(picture)
    wide = WIDTHS["O"]

    def box(a, b, c, d, r, fill):
        pen.rounded_rectangle((left + a * scale, top + b * scale, left + c * scale, top + d * scale), r * scale, fill=fill)

    box(wide / 2 - 24, -17, wide / 2 + 24, 12, 7, ORANGE + (255,))
    box(wide / 2 - 14, -8, wide / 2 + 14, 6, 2, (0, 0, 0, 0))
    ring = letter("O", weight, scale)
    picture.paste(ORANGE + (255,), (round(left), round(top)), ring)
    for x in (weight * 0.42, wide - weight * 0.42):
        box(x - 1.7, 24, x + 1.7, HIGH - 24, 1.7, SEAM + (255,))


ROOM = 20.0
"""Above BELOW, for the grip of the suitcase."""


def lettering(wide):
    """The name as a picture with alpha, `wide` pixels across."""
    spots, units = places("BELOW", 11.0)
    scale = max(wide * FINE, LEAST) / units
    big = line("BELOW", 25.0, 11.0, scale, skip="O")
    plate_high, plate_top = 58.0, ROOM + HIGH + 11.0
    picture = Image.new("RGBA", (big.width, math.ceil((plate_top + plate_high) * scale)), (0, 0, 0, 0))
    picture.paste(CREAM + (255,), (0, round(ROOM * scale)), big)
    suitcase(picture, dict(spots)["O"] * scale, ROOM * scale, scale, 25.0)
    pen = ImageDraw.Draw(picture)
    pen.rounded_rectangle((0, plate_top * scale, picture.width - 1, picture.height - 1), 9 * scale, fill=YELLOW + (255,))
    # DEPARTURES fills the sign, with the same room on all sides.
    room = 12.0
    small = (units - room * 2) / places("DEPARTURES", 13.0)[1] * scale
    sign = line("DEPARTURES", 23.0, 13.0, small)
    top = plate_top * scale + (plate_high * scale - HIGH * small) / 2
    picture.paste(INK + (255,), (round(room * scale), round(top)), sign)
    return picture.resize((wide, round(picture.height * wide / picture.width)), Image.LANCZOS)


def tag(text, high, ink=CREAM, ground=ORANGE):
    """A word on a plate of its own, `high` pixels high. For the capsules of the demo."""
    scale = max(high * FINE, 400) / 150.0
    word = line(text, 24.0, 13.0, scale)
    picture = Image.new("RGBA", (word.width + round(56 * scale), round(150 * scale)), (0, 0, 0, 0))
    ImageDraw.Draw(picture).rounded_rectangle((0, 0, picture.width - 1, picture.height - 1), 24 * scale, fill=ground + (255,))
    picture.paste(ink + (255,), (round(28 * scale), round(25 * scale)), word)
    return picture.resize((round(picture.width * high / picture.height), high), Image.LANCZOS)


if __name__ == "__main__":
    lettering(int(sys.argv[2]) if len(sys.argv) > 2 else 1280).save(sys.argv[1])
