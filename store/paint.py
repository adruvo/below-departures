"""Small tools for building pictures out of layers. Light is added, never pasted."""

import numpy as np
from PIL import Image, ImageFilter


def load(path):
    return Image.open(path).convert("RGB")


def cover(picture, size, centre=(0.5, 0.5), zoom=1.0):
    """Cuts a piece of this shape out of a picture and scales it. zoom above 1 comes closer."""
    wide, high = picture.size
    scale = max(size[0] / wide, size[1] / high) * zoom
    piece = (size[0] / scale, size[1] / scale)
    left = min(max(centre[0] * wide - piece[0] / 2, 0), wide - piece[0])
    top = min(max(centre[1] * high - piece[1] / 2, 0), high - piece[1])
    return picture.resize(size, Image.LANCZOS, box=(left, top, left + piece[0], top + piece[1]))


def _numbers(picture):
    return np.asarray(picture.convert("RGB"), np.float32) / 255.0


def _picture(numbers):
    return Image.fromarray((np.clip(numbers, 0, 1) * 255 + 0.5).astype(np.uint8))


def shine(under, light, centre, wide, strength=1.0):
    """Lays a picture on black over another one as light. centre and wide in pixels."""
    high = round(light.height * wide / light.width)
    layer = Image.new("RGB", under.size)
    layer.paste(light.resize((round(wide), high), Image.LANCZOS), (round(centre[0] - wide / 2), round(centre[1] - high / 2)))
    a, b = _numbers(under), np.clip(_numbers(layer) * strength, 0, 1)
    return _picture(1 - (1 - a) * (1 - b))


def bloom(picture, share=0.02, strength=0.5, above=0.55):
    """The glow around whatever is brighter than `above`."""
    a = _numbers(picture)
    bright = np.clip(a - above, 0, 1) / (1 - above) * a
    glow = _numbers(_picture(bright).filter(ImageFilter.GaussianBlur(picture.width * share)))
    return _picture(1 - (1 - a) * (1 - np.clip(glow * strength, 0, 1)))


def tint(size, centre, radius, colour, strength):
    """A soft round light on black."""
    x = (np.arange(size[0]) - centre[0]) / radius
    y = (np.arange(size[1]) - centre[1]) / radius
    fall = np.exp(-(x[None, :] ** 2 + y[:, None] ** 2)) * strength
    return _picture(fall[..., None] * np.asarray(colour, np.float32) / 255.0)


def add(under, light):
    a, b = _numbers(under), _numbers(light)
    return _picture(1 - (1 - a) * (1 - b))


def dim(picture, share):
    return _picture(_numbers(picture) * share)


def shade(picture, side, reach, share):
    """Darkens one side so that words can be read there. side: left, right, top or bottom."""
    wide, high = picture.size
    along = np.linspace(0, 1, wide if side in ("left", "right") else high)
    if side in ("right", "bottom"):
        along = along[::-1]
    fall = 1 - share * np.clip(1 - along / reach, 0, 1) ** 1.4
    fall = fall[None, :, None] if side in ("left", "right") else fall[:, None, None]
    return _picture(_numbers(picture) * fall)


def lay(under, over, corner):
    """A picture with alpha on top of another one."""
    layer = Image.new("RGBA", under.size, (0, 0, 0, 0))
    layer.paste(over, (round(corner[0]), round(corner[1])))
    return Image.alpha_composite(under.convert("RGBA"), layer).convert("RGB")


def shadow(over, blur, strength):
    """What a word throws on the picture below it, as a layer of its own."""
    room = blur * 3
    alpha = Image.new("L", (over.width + room * 2, over.height + room * 2))
    alpha.paste(over.getchannel("A"), (room, room))
    alpha = alpha.filter(ImageFilter.GaussianBlur(blur)).point(lambda value: min(int(value * strength), 255))
    result = Image.new("RGBA", alpha.size, (3, 9, 14, 0))
    result.putalpha(alpha)
    return result, room
