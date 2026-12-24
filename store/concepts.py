"""Five ideas for the capsule with the same name on them, to be judged at the size of a list."""

import os

from PIL import Image

import capsule
import plates

# In a shop full of dark factories the first question is what the machine moves, and for whom.
IDEAS = {
    "two planes, one row of suitcases": capsule.SMALL,
    "a machine without an end": dict(scene="terraces_diagonal", word=0.8, at=(0.5, 0.5)),
    "one suitcase falls": dict(scene="terraces_falling", word=0.6, at=(0.36, 0.5)),
    "the ground cut open": dict(scene="underground_wide", word=0.8, at=(0.5, 0.5)),
    "a picture of the game": dict(scene="game", word=0.8, at=(0.5, 0.5)),
}
SIZES = ((462, 174), (231, 87), (184, 69), (120, 45))
GROUND = (27, 40, 56)


def sheet():
    """Every idea in every size in which Steam shows it."""
    room = 16
    wide = sum(size[0] for size in SIZES) + room * (len(SIZES) + 1)
    result = Image.new("RGB", (wide, (SIZES[0][1] + room) * len(IDEAS) + room), GROUND)
    for row, options in enumerate(IDEAS.values()):
        if options["scene"] == "game":
            still = os.path.join(plates.STILLS, "still_costa_close.png")
            options = {**options, "scene": Image.open(still).convert("RGB")}
        x = room
        for size in SIZES:
            picture = capsule.with_word((924, 348), **options).resize(size, Image.LANCZOS)
            result.paste(picture, (x, room + row * (SIZES[0][1] + room)))
            x += size[0] + room
    return result
