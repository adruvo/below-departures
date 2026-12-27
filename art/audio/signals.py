"""What the airport says and what goes wrong. Bells and phrases are not here: they are tones, in the key of the
airport, and stand in content/sounds.json.

    python art/audio/signals.py
"""

import numpy as np
from strokes import Sound, air, bump, mix, motor, short, tap, write_table
from studio import RATE, bell_eq, eq, hit, tone


def alarm(dice, _):
    """Two strokes on a damped brake drum, half a tone apart: small, dry, and not to be mistaken."""
    metal = [
        (at, eq(short(hit("brake_susp", dice, pitch=pitch), 0.22), 400), -2) for at, pitch in ((0, 8.6), (0.15, 7.6))
    ]
    bars = [(at, tone("vibes_hard", note, 0.13, dice, 2, 0.1), 0) for at, note in ((0, 82), (0.15, 81))]
    return mix(*metal, *bars, (0, tap("wood", dice, 0.05, -1, 600), -4))


def harmed(dice, _):
    """A case bursts: a slap, and two tones that go down."""
    return mix(
        (0, tap("cajon_slap", dice, 0.16, -4)),
        (0.02, tap("slap_loud", dice, 0.12, -5, 600), -9),
        (0.13, tone("slit", 54, 0.1, dice, 2), -5),
        (0.23, tone("slit", 50, 0.18, dice, 2), -5),
    )


def lost(dice, _):
    """A bag stays behind. Said quietly, nobody is scolded."""
    return mix((0, tone("slit", 50, 0.2, dice, 2)), (0.14, tone("slit", 45, 0.3, dice, 2), -1))


def jam_knock(dice, index):
    """Somebody knocks from inside of the belt. The box above the drum is there for small loudspeakers."""
    parts = []
    for at, note, level in ((0, 42, 0), (0.18, 41, -3)):
        parts.append((at, eq(tone("slit", note, 0.5, dice, 1, 0.2), None, 900), level))
        parts.append((at, tap("cajon_mid", dice, 0.12, index - 2, 280, 1400), level + 5))
    return mix(*parts)


def time_stops(dice, _):
    """The clock of the hall takes four more steps, each later and lower than the last, and stands."""
    steps = ((0, 2, 0), (0.17, 0, -1), (0.42, -2, -2), (0.78, -5, -3))
    ticks = [(at, tap("wood", dice, 0.08, pitch, 400), level) for at, pitch, level in steps]
    return mix(
        *ticks,
        (0.78, tap("frame_low", dice, 0.7, -4), 1),
        (0.78, tone("vibes", 57, 0.9, dice, 1, 0.8), -6),
    )


def fuse(dice, index):
    """A flash behind a steel door, and every motor of the hall runs down."""
    return mix(
        (0, tap("slap_loud", dice, 0.06, 2, 900)),
        (0.005, tap("brake", dice, 0.25, -3 + index, 500), -5),
        (0.03, tap("cajon_low", dice, 0.3, -4), 0),
        (0.05, motor(dice, 1.7, 294, 37, lambda time: (1 - time) ** 0.8 * np.minimum(time / 0.03, 1), 0.2), 2),
        (0.05, air(dice, 1.4, 200, 1800, lambda time: (1 - time) ** 2), -14),
    )


def power_back(dice, _):
    """The switch, the motors climb to their tone, and two bars say that it is over."""
    return mix(
        (0, tap("brake", dice, 0.12, 2, 500), -7),
        (0, tap("cajon_low", dice, 0.2, 0), -3),
        (0.06, motor(dice, 1.3, 49, 294, lambda time: time**0.6 * np.minimum((1 - time) / 0.25, 1), 0.2), 0),
        (1.0, tone("vibes", 74, 0.5, dice, 1, 0.5), -1),
        (1.18, tone("vibes", 81, 0.9, dice, 1, 0.7), 0),
    )


def plane_door(dice, _):
    return mix(
        (0, motor(dice, 0.7, 130, 98, bump), -6),
        (0.68, tap("bassdrum", dice, 0.5, 1), 0),
        (0.68, tap("cajon_slap", dice, 0.15, -9, 150), -4),
        (0.86, tap("wood_low", dice, 0.1, -7, 200), -3),
    )


def turbines(dice, seconds, swell, start, end, goes):
    """Two engines behind glass: the roar follows the swell, the whine falls, all of it moves across the picture."""
    count = int(seconds * RATE)
    time = np.linspace(0, 1, count)
    size = swell(time)
    noise = dice.random.standard_normal((count, 2))
    roar = eq(noise, 60, 420) * 1.4 + eq(noise, 420, 1600) * (0.5 * size)[:, None]
    way = time * np.pi / 2 * 0.9
    way = way if goes else np.pi / 2 * 0.9 - way
    pan = np.stack([np.cos(way), np.sin(way + 0.05)], 1) * 1.3
    phase = np.cumsum(start * (end / start) ** time) / RATE * 2 * np.pi
    whine = (np.sin(phase) + 0.5 * np.sin(1.498 * phase + 1)) * 0.035
    return (roar + whine[:, None]) * size[:, None] * pan * 0.3


def takeoff(dice, _):
    return turbines(dice, 7.0, lambda time: np.sin(np.pi * time**0.75) ** 1.7, 740, 554.4, True)


def landing(dice, _):
    """It comes in, two wheels touch the ground, and the engines push against it."""
    rolls = turbines(
        dice,
        5.0,
        lambda time: np.minimum(time / 0.35, 1) ** 2 * np.minimum((1 - time) / 0.5, 1) ** 1.4,
        587,
        440,
        False,
    )
    wheels = [
        (at, air(dice, 0.16, 900, 5000, lambda time: (1 - time) ** 2 * np.minimum(time / 0.1, 1)), -19)
        for at in (1.5, 1.62)
    ]
    return mix((0, rolls), *wheels)


def firework(dice, index):
    """Far away over the field: a soft boom, and then it rains."""
    rain = air(dice, 1.5, 1800, 9000, lambda time: np.minimum(time / 0.06, 1) * (1 - time) ** 2.6)
    grains = dice.random.random(len(rain)) ** 24
    sparks = eq(rain * grains[:, None] * 3, 1500)
    return mix(
        (0, tap("bassdrum", dice, 0.8, -3 + index * 1.5)),
        (0, tap("frame_low", dice, 0.6, -5 + index), -4),
        (0.07, sparks, 6),
        (0.05, rain, -20),
    )


def telephone(dice, index):
    """The old one on the wall: a clapper between two bells, once long, and the wood it hangs on."""
    strokes = []
    for number in range(24):
        note = (88, 91)[number % 2]
        strokes.append((0.02 + number * 0.044, short(tone("glock", note, 0.2, dice, 1, 0.2), 0.24), -1.5 * (number % 2) - index))
        strokes.append((0.02 + number * 0.044, tap("wood", dice, 0.03, 3, 900, 6000), -15))
    return mix(*strokes, (1.06, short(tone("glock", 88, 0.8, dice, 1, 0.6), 0.7), -3))


def goose(dice, index):
    """One word, and it is a no."""
    seconds = 0.24
    count = int(seconds * RATE)
    time = np.linspace(0, 1, count)
    pitch = (430 + 25 * index) * (1 + 0.22 * np.sin(np.pi * time**0.6)) * (1 - 0.16 * time)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    reed = sum(np.sin(phase * partial + dice.random.random()) / partial**0.55 for partial in range(1, 15))
    throat = bell_eq(bell_eq(np.stack([reed, reed], 1), 1150, 11, 0.7), 2700, 7, 0.8)
    shape = np.minimum(time / 0.06, 1) * (1 - time) ** 0.7
    breath = air(dice, seconds, 1200, 6000, lambda now: np.minimum(now / 0.05, 1) * (1 - now))
    return mix((0, eq(throat, 350, 6500) * shape[:, None]), (0, breath, -16))


SIGNALS = {
    "alarm": Sound(2, -21, alarm),
    "harmed": Sound(3, -23, harmed, (150, 7)),
    "lost": Sound(2, -27, lost),
    "jam_knock": Sound(3, -26, jam_knock, (190, 5)),
    "time_stops": Sound(2, -23, time_stops, (90, 3)),
    "fuse": Sound(2, -22, fuse, (80, 3)),
    "power_back": Sound(2, -24, power_back, (90, 2)),
    "plane_door": Sound(2, -25, plane_door, (70, 4)),
    "takeoff": Sound(2, -26, takeoff),
    "landing": Sound(2, -30, landing),
    "firework": Sound(3, -26, firework, (60, 3)),
    "telephone": Sound(2, -21, telephone),
    "goose": Sound(3, -24, goose),
}


if __name__ == "__main__":
    write_table("signals", SIGNALS)
