"""The light that falls through the roof of every airport, seen on its floor: one picture that repeats.

Run: python art/light/roofs.py [name...]   writes assets/textures/roofs/<name>.png, white is sun.
Everything is in fields. The edges are soft, as those of light are that fell from high up, and nothing is
finer than a third of a field, so that nothing flickers from far away (the picture has mipmaps too)."""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "textures" / "roofs"
PIXELS = 1024
# Pixels in every direction for one of the picture, against steps on slanted edges.
FINER = 2
SOFT = 0.13


class Roof:
    """A canvas of `wide` by `deep` fields that goes on at the other side."""

    def __init__(self, wide, deep):
        count = PIXELS * FINER
        self.size = (wide, deep)
        self.x, self.z = np.meshgrid(
            (np.arange(count) + 0.5) * wide / count, (np.arange(count) + 0.5) * deep / count
        )
        self.sun = np.zeros_like(self.x)

    def around(self, x, z):
        """Every spot counted from a place, the short way around the canvas."""
        wide, deep = self.size
        return (self.x - x + wide / 2) % wide - wide / 2, (self.z - z + deep / 2) % deep - deep / 2

    def add(self, shape, light=1.0):
        self.sun = np.maximum(self.sun, shape * light)

    def save(self, name, soft=SOFT, dust=0.16):
        light = self.sun * (1.0 - dust * clouds(self.x / self.size[0], self.z / self.size[1]))
        light = blurred(light, soft / self.size[0], soft / self.size[1])
        rows = light.reshape(PIXELS, FINER, PIXELS, FINER).mean((1, 3))
        OUT.mkdir(parents=True, exist_ok=True)
        Image.fromarray((np.clip(rows, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / f"{name}.png")
        print(f"{name}: {rows.mean():.2f} of the floor in the sun")


def clouds(u, v):
    """Dirt on old glass, 0 to 1, that repeats with the canvas."""
    rng = np.random.default_rng(5)
    total = np.zeros_like(u)
    for _ in range(14):
        a, b = rng.integers(1, 7, 2)
        total += np.sin(2 * np.pi * (a * u + b * v * rng.choice([-1, 1]) + rng.random()))
    return np.clip(total / 14 * 1.6 + 0.5, 0, 1)


def blurred(light, wide, deep):
    """Gauss with these widths, as shares of the canvas, around its edges."""
    count = light.shape[0]
    wave = np.fft.fftfreq(count) * count
    down = np.exp(-2 * (np.pi * wave * deep) ** 2)[:, None]
    across = np.exp(-2 * (np.pi * wave[: count // 2 + 1] * wide) ** 2)[None, :]
    return np.fft.irfft2(np.fft.rfft2(light) * down * across, light.shape)


def box(x, z, half_wide, half_deep):
    return (np.abs(x) < half_wide) & (np.abs(z) < half_deep)


def bars(along, every, wide):
    """1 between the bars of a window, 0 below one of them."""
    return np.abs((along / every + 0.5) % 1.0 - 0.5) * every > wide / 2


def sheds():
    """Puddleton: a workshop with a saw tooth roof, one long band of panes after the other."""
    roof = Roof(24, 24)
    for row, z in enumerate((4, 12, 20)):
        x, off = roof.around(0, z)
        band = np.abs(off) < 1.75
        panes = bars(roof.x + row * 0.7, 1.5, 0.16) & bars(off, 1.75, 0.13)
        # Every fourth truss is wide, there the band is closed.
        truss = np.abs((roof.x + row * 4) % 12 - 6) > 0.35
        roof.add(band & panes & truss)
    roof.save("sheds")


def dormers():
    """Alpine Halt: small windows in a steep roof of timber, in pairs."""
    roof = Roof(24, 24)
    for column in range(3):
        for row in range(4):
            middle = 4 + column * 8 + (row % 2) * 4
            for side in (-1.25, 1.25):
                x, z = roof.around(middle + side, 3 + row * 6)
                x = x + z * 0.28
                pane = box(x, z, 0.98, 1.25) & bars(x + 0.49, 0.98, 0.15) & bars(z + 0.62, 1.25, 0.15)
                roof.add(pane)
    roof.save("dormers")


def blinds():
    """Costa Mirage: wide openings under slats of white wood, stripe beside stripe."""
    roof = Roof(24, 24)
    for column in range(2):
        for row in range(3):
            x, z = roof.around(6 + column * 12 + (row % 2) * 1.5, 4 + row * 8)
            slats = bars(z + x * 0.16, 0.8, 0.3)
            roof.add(box(x, z, 5.1, 3.0) & slats & (np.abs(x) > 0.16))
    roof.save("blinds", soft=0.09, dust=0.05)


def portholes():
    """Old Harbour City: round windows in brick vaults, with a cross of iron."""
    roof = Roof(24, 24)
    for column in range(3):
        for row in range(3):
            x, z = roof.around(4 + column * 8 + (row % 2) * 4, 4 + row * 8)
            away = np.hypot(x, z)
            spokes = (np.abs(x) > 0.1) & (np.abs(z) > 0.1)
            roof.add((away < 1.95) & (spokes | (away < 0.5)) & (np.abs(away - 1.2) > 0.08))
            for side in (-2.9, 2.9):
                x, z = roof.around(4 + column * 8 + (row % 2) * 4 + side, 4 + row * 8)
                roof.add(np.hypot(x, z) < 0.6, 0.85)
    roof.save("portholes")


def nave():
    """Fogmoor: one long band of milky glass over the middle of a grand old station."""
    roof = Roof(24, 24)
    x, z = roof.around(0, 9)
    glass = np.exp(-((np.abs(z) / 4.6) ** 6))
    ribs = 1.0 - 0.55 * ~bars(roof.x, 4.0, 0.42) - 0.22 * ~bars(roof.x + 2.0, 4.0, 0.2)
    purlins = 1.0 - 0.3 * ~bars(z + 1.15, 2.3, 0.2)
    roof.add(glass * ribs * purlins)
    roof.save("nave", soft=0.3)


def lattice():
    """Dune Gate: large stars and crosses cut into the shade over a palace, one beside the other."""
    roof = Roof(24, 24)
    for column in range(4):
        for row in range(4):
            x, z = roof.around(3 + column * 6, 3 + row * 6)
            star = np.minimum(np.maximum(abs(x), abs(z)), (abs(x) + abs(z)) * 0.7071)
            roof.add((star < 1.85) & ~((star > 0.95) & (star < 1.2)))
            u, v = roof.around(column * 6, row * 6)
            cross = np.minimum(np.maximum(abs(u), abs(v) * 2.6), np.maximum(abs(u) * 2.6, abs(v)))
            roof.add(cross < 1.1, 0.9)
    roof.save("lattice", soft=0.08, dust=0.08)


def low_sun():
    """Aurora North: a sun that never climbs throws every window three times as long over the floor."""
    roof = Roof(32, 24)
    for column in range(2):
        for row in range(3):
            x, z = roof.around(8 + column * 16 + (row % 3) * 5, 4 + row * 8)
            z = z + x * 0.22
            fade = 1.0 - 0.45 * np.clip((x + 6) / 12, 0, 1)
            roof.add(box(x, z, 6.2, 1.55) * bars(x + 2.05, 4.1, 0.36) * bars(z, 1.55, 0.14) * fade)
    roof.save("low_sun", soft=0.16)


def arches():
    """Meridian: half rounds of glass as high as a house, with rays from the middle of their foot."""
    roof = Roof(32, 32)
    for column in range(2):
        for row in range(2):
            x, z = roof.around(8 + column * 16 + row * 8, 10 + row * 16)
            away = np.hypot(x, z)
            angle = np.arctan2(-z, x)
            rays = np.abs((angle / (np.pi / 8)) % 1.0 - 0.5) < 0.5 - 0.12 / np.maximum(away * np.pi / 8, 0.12)
            fan = (away < 6.6) & (z < 0) & (rays | (away < 1.4)) & (np.abs(away - 1.7) > 0.12) & (np.abs(away - 4.4) > 0.12)
            foot = box(x, z - 1.75, 6.6, 1.45) & bars(x, 1.65, 0.2)
            roof.add(fan | foot)
    roof.save("arches", soft=0.16)


ALL = {
    "sheds": sheds,
    "dormers": dormers,
    "blinds": blinds,
    "portholes": portholes,
    "nave": nave,
    "lattice": lattice,
    "low_sun": low_sun,
    "arches": arches,
}

if __name__ == "__main__":
    for wanted in sys.argv[1:] or ALL:
        ALL[wanted]()
