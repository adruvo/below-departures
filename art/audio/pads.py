"""Sounds that stand still in the air: computed, because no instrument holds a tone so evenly."""

import numpy as np
from studio import RATE, hertz

# Partials and their strength: cold like glass, or warm like the pipes of a small organ far away.
FROST = ((1, 1), (2, 0.5), (3, 0.32), (4, 0.12), (5, 0.13), (7, 0.05), (9, 0.03))
FELT = ((1, 1), (2, 0.28), (3, 0.2), (4, 0.05), (5, 0.04))


def frost(note, seconds, dice, partials=FROST):
    """A pad of slow, slightly wandering partials."""
    random = dice.random
    count = int(seconds * RATE)
    time = np.arange(count) / RATE
    turn = 2 * np.pi * time
    out = np.zeros((count, 2))
    for partial, strength in partials:
        for side in (0, 1):
            freq = hertz(note) * partial * 2 ** (random.normal(0, 4) / 1200)
            swell = 1 + 0.4 * np.sin(random.uniform(0.05, 0.22) * turn + random.uniform(0, 6.3))
            drift = 2.5 * np.sin(random.uniform(0.08, 0.2) * turn)
            out[:, side] += strength * swell * np.sin(freq * turn + drift + random.uniform(0, 6.3))
    edge = np.minimum(np.minimum(time / 1.6, (seconds - time) / 2.0), 1)
    return out * (np.sin(edge * np.pi / 2) ** 2)[:, None] * 0.06
