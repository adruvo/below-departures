"""How bright the bags of a picture are, measured on the bags themselves. Unread, held and late bags have a
sign of their own on them and are counted apart.

Run: python tools/bag_light.py MASK BEFORE AFTER      MASK comes from tools/shot.gd mask=FILE, all three show
the same moment. Prints the brightness of bags and of everything else, the loss of the darkest tenth of the
bags, and the light of the whole picture."""

import sys

import numpy as np
from PIL import Image

LUMA = np.array([0.2126, 0.7152, 0.0722])


def read(file):
    return np.asarray(Image.open(file).convert("RGB"), dtype=float) / 255


def inner(mask):
    """Without the rim of a bag, which is half floor."""
    core = mask.copy()
    for axis in (0, 1):
        for step in (-1, 1):
            core &= np.roll(mask, step, axis)
    return core


def main(mask_file, *files):
    mask = read(mask_file)
    marked = (mask[..., 0] > 0.97) & (mask[..., 1] < 0.04)
    bags = inner(marked & (mask[..., 2] > 0.97))
    signed = inner(marked & (mask[..., 2] < 0.04))
    before = None
    for file in files:
        picture = read(file)
        light = picture @ LUMA
        strong = bags & (np.ptp(picture, axis=2) > 0.25)
        there, floor = light[bags].mean(), light[~marked].mean()
        line = f"{file[-34:]:34s} bags {there:.3f}  colored parts {light[strong].mean() if strong.any() else 0:.3f}  rest {floor:.3f}  ratio {there / floor:.2f}"
        line += f" | dark 5% {np.percentile(light, 5):.2f} middle {np.median(light):.2f} below .2 {np.mean(light < 0.2):.2f}"
        if signed.any():
            line += f" | with a sign {light[signed].mean():.3f}"
        if before is not None:
            change = light[bags] / np.maximum(before[bags], 0.02)
            line += f" | bags {there / before[bags].mean() - 1:+.1%}, darkest tenth of them {np.percentile(change, 10) - 1:+.1%}"
        else:
            before = light
        print(line)


if __name__ == "__main__":
    main(*sys.argv[1:])
