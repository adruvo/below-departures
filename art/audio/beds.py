"""What is always there: the belts in three states of fullness, people in the hall, the empty hall at night.

python art/audio/beds.py
"""

import numpy as np
from measure import seam
from ogg import MUSIC, write
from strokes import PEAK, tap, write_bank
from studio import RATE, Dice, eq, gain, hertz
from synth import band, noise, random, room, seamless, seconds, sine

# Knocks of cases on rubber: drum, pitch, level.
CASES = (("cajon_mid", 0, -22), ("cajon_low", 1, -23), ("cajon_slap", -5, -27))


class Belt:
    """Rubber, rollers, joints, and a motor that hums the root and the fifth. `density` from 0 to 1: an empty
    belt whispers, a full one murmurs. It gets fuller, never much louder."""

    def __init__(self, density, seconds=11.0, root=50):
        self.density, self.seconds, self.root = density, seconds, root
        self.dice = Dice(5)
        self.random = self.dice.random
        self._grains = {}

    def render(self):
        sound = self._rubber() + self._hum()
        self._add_joints(sound)
        self._add_cases(sound)
        return looped(sound)

    def _rubber(self):
        count = int(self.seconds * RATE)
        time = np.arange(count) / RATE
        noise = self.random.standard_normal((count, 2))
        hiss = eq(noise, 2200, 7500, 1) * 0.009 * (1 + 0.3 * np.sin(2 * np.pi * 1.7 * time))[:, None]
        return (eq(noise, 240, 900) * 0.09 + hiss) * (0.75 + 0.5 * self.density)

    def _hum(self):
        time = np.arange(int(self.seconds * RATE)) / RATE
        partials = ((12, 0.0022, 0.0007, 1), (19, 0.0016, -0.0009, 2), (24, 0.0012, 0.0011, 4))
        hum = sum(
            level * np.sin(2 * np.pi * hertz(self.root + step) * (1 + off) * time + phase)
            for step, level, off, phase in partials
        )
        return hum[:, None] * np.array([1, 0.9]) * (1 + 0.15 * np.sin(2 * np.pi * 0.13 * time))[:, None]

    def _grain(self, instrument, pitch, length):
        key = (instrument, round(pitch), int(self.random.integers(4)))
        if key not in self._grains:
            self._grains[key] = tap(instrument, self.dice, length, pitch)
        return self._grains[key]

    def _lay(self, sound, start, grain, side):
        sound[start : start + len(grain)] += grain * np.array([side, 1.3 - side])

    def _add_joints(self, sound):
        at = 0.0
        while at < self.seconds - 0.3:
            grain = eq(self._grain("wood_low", -4 + self.random.integers(-2, 3), 0.05), 300)
            grain = grain * gain(-21 + self.random.normal(0, 3))
            self._lay(sound, int(at * RATE), grain, self.random.uniform(0.3, 1.0))
            at += 0.24 * self.random.uniform(0.8, 1.2)

    def _add_cases(self, sound):
        for _ in range(int(self.seconds * self.density * 14)):
            start = int(self.random.uniform(0, self.seconds - 0.3) * RATE)
            instrument, pitch, level = CASES[int(self.random.integers(3))]
            grain = eq(self._grain(instrument, pitch + self.random.integers(-3, 4), 0.14), 120, 2600)
            grain = grain * gain(level + self.random.normal(0, 3))
            self._lay(sound, start, grain, self.random.uniform(0.2, 1.1))


def looped(sound, fade=1.0):
    size = int(fade * RATE)
    ramp = np.linspace(0, 1, size)[:, None] * np.pi / 2
    return np.concatenate([sound[:size] * np.sin(ramp) + sound[-size:] * np.cos(ramp), sound[size:-size]])


def hall(length=16.0):
    """People in a big room, far away: voices without words."""
    voices = np.zeros(int(length * RATE))
    for _ in range(130):
        size = random.uniform(0.12, 0.4)
        pitch = random.uniform(105, 260)
        vowel = random.choice([450, 600, 750, 1100, 1700])
        source = sum(sine(pitch * n, size) / n for n in range(1, 9))
        spoken = band(source * np.hanning(len(source)), vowel * 0.7, vowel * 1.4)
        at = int(random.uniform(0, length - 0.5) * RATE)
        voices[at : at + len(spoken)] += spoken * random.uniform(0.05, 0.2)
    air = band(noise(length), 120, 700) * 0.25
    return seamless(room(voices + air, 1.8, 1.1, 2600), 2.0)


def night(length=14.0):
    """The empty hall: ventilation, a far transformer, crickets on the apron."""
    time = seconds(length)
    air = band(noise(length), 60, 420) * 0.5 * (1 + 0.2 * np.sin(2 * np.pi * time / 7))
    hum = sine(100, length) * 0.018 + sine(200, length) * 0.01
    chirp = np.sin(2 * np.pi * 4300 * time) * (np.sin(2 * np.pi * 21 * time) > 0.2)
    chirp *= np.clip(np.sin(2 * np.pi * time / 1.75), 0, 1) ** 3 * 0.012
    return seamless(room(air + hum + chirp, 0.8, 0.4))


# Peak in the game, for those two that are computed; the belts keep the level at which they were made.
BEDS = {
    "belt_empty": lambda: Belt(0).render() * 0.5,
    "belt_busy": lambda: Belt(0.5).render() * 0.5,
    "belt_full": lambda: Belt(1).render() * 0.5,
    "hall": lambda: at_peak(hall(), 0.72),
    "night": lambda: at_peak(night(), 0.72),
}


def at_peak(sound, peak):
    return sound * peak / np.abs(sound).max()


def main():
    entries = {}
    for name, make in BEDS.items():
        sound = make()
        peak = np.abs(sound).max()
        write(f"beds/{name}", sound * PEAK / peak, MUSIC)
        entries[name] = {"gain": round(float(20 * np.log10(peak / PEAK)), 2), "seconds": round(len(sound) / RATE, 2)}
        print(f"  {name:12} {entries[name]['seconds']:.1f} s, seam {seam(sound, RATE):.2f}")
    write_bank("beds", entries)


if __name__ == "__main__":
    main()
