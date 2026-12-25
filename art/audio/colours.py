"""How the instruments are coloured before they are mixed: what each of them does not need is taken away, and
the soft recordings get back the edge that a small loudspeaker plays."""

from studio import bell_eq, eq


def cut(low, high=None):
    return lambda sound: eq(sound, low, high)


def lifted(low, freq, decibels, high=None, width=0.6):
    return lambda sound: bell_eq(eq(sound, low, high), freq, decibels, width)


BASS = lifted(38, 850, 3.5, 5000, 0.7)
KICK = cut(45)
BRUSHES = cut(230)
SHAKERS = cut(2200)
SKINS = lifted(70, 1800, 3)
HANDS = lifted(150, 1800, 5)
WOOD = cut(400, 9000)
PIANO = lifted(75, 2600, 7)
FM = lifted(80, 2400, 3)
NYLON = lifted(80, 4200, 6)
DARK_NYLON = lifted(85, 1600, 3, 4200)
STEEL = cut(170, 7500)
REEDS = cut(220, 3800)
BUTTONS = lifted(160, 1100, 2, 4200)
PIPE = cut(300, 5200)
MALLETS = lifted(140, 3000, 5)
VIBES = lifted(180, 3200, 5)
HARP = lifted(120, 3500, 4)
ZITHER = cut(220, 7000)
THUMBS = lifted(180, 2600, 3, 7500)
BELLS = cut(500, 9000)
BOWED = cut(240, 6000)
AIR = cut(220, 5000)
