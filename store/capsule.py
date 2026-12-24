"""How the name stands on the pictures."""

import os

from PIL import Image

import paint
import plates
from logotype import lettering, tag

SMALL = dict(scene="terraces_small", word=0.66, at=(0.5, 0.42))
HEADER = dict(scene="terraces_header", word=0.58, at=(0.5, 0.36))
MAIN = dict(scene="terraces_main", word=0.54, at=(0.5, 0.33))
VERTICAL = dict(scene="terraces_vertical", word=0.82, at=(0.5, 0.205))
TALL = dict(scene="terraces_tall", word=0.86, at=(0.5, 0.185))


def plate(name):
    return paint.load(os.path.join(plates.PLATES, name + ".png"))


def with_word(size, scene, word, at, demo=False):
    """A scene with the name on it. word: its share of the width; at: where its middle is."""
    picture = plate(scene) if isinstance(scene, str) else scene
    picture = paint.bloom(paint.cover(picture, (size[0] * 2, size[1] * 2)), 0.01, 0.25, 0.7)
    letters = lettering(round(picture.width * word))
    corner = (picture.width * at[0] - letters.width / 2, picture.height * at[1] - letters.height / 2)
    under, room = paint.shadow(letters, round(letters.width * 0.028), 1.5)
    picture = paint.lay(picture, under, (corner[0] - room, corner[1] - room))
    picture = paint.lay(picture, letters, corner)
    if demo:
        # In the corner, where it hides neither the name nor a plane.
        high = min(picture.height, picture.width * 0.5)
        sign = tag("DEMO", round(high * 0.17))
        under, room = paint.shadow(sign, round(high * 0.03), 1.3)
        gap = high * 0.045
        place = (picture.width - sign.width - gap, picture.height - sign.height - gap)
        picture = paint.lay(picture, under, (place[0] - room, place[1] - room))
        picture = paint.lay(picture, sign, place)
    return picture.resize(size, Image.LANCZOS)
