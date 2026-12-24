"""Single tones that the game plays in the chord of the music: voices of the machine, gongs, phrases.

    python art/audio/tones.py

The voices come in steps of a whole tone, the gongs in steps of three half tones; the game bends the nearest one.
"""

from collections import namedtuple

import numpy as np
from strokes import PEAK, loudest, shut, write_bank
from studio import RATE, Dice, eq, gain, tone
from ogg import write_short

# Lowest and highest note, half tones from one to the next, which recording, seconds until it is damped and how slowly, loudness, takes.
Voice = namedtuple("Voice", "instrument low high step velocity seconds release level takes")
TONES = {
    "marimba": Voice("marimba", 51, 90, 2, 1, 0.5, 0.2, -26, 2),
    "harp": Voice("harp", 51, 84, 2, 1, 0.5, 0.2, -26, 2),
    "slit": Voice("slit", 39, 51, 2, 1, 0.5, 0.2, -26, 2),
    "vibes": Voice("vibes", 66, 87, 2, 1, 0.5, 0.2, -26, 2),
    "chimes": Voice("chimes", 66, 87, 2, 1, 0.5, 0.2, -26, 2),
    "wood_tone": Voice("balafon", 60, 84, 2, 1, 0.5, 0.2, -26, 2),
    "piano_tone": Voice("piano", 45, 87, 2, 2, 0.5, 0.2, -26, 2),
    "guitar_tone": Voice("guitar", 45, 79, 2, 2, 0.5, 0.2, -26, 2),
    "zither_tone": Voice("psaltery", 55, 85, 2, 2, 0.6, 0.3, -26, 2),
    "kalimba_tone": Voice("kalimba", 63, 89, 2, 2, 0.5, 0.25, -26, 2),
    "glock_tone": Voice("glock", 72, 92, 2, 1, 0.5, 0.3, -27, 2),
    "tubular_gong": Voice("tubular", 60, 84, 3, 2, 1.8, 0.9, -25, 1),
    "chimes_gong": Voice("chimes", 60, 84, 3, 2, 1.8, 0.9, -25, 1),
    "glock_gong": Voice("glock", 60, 84, 3, 2, 1.8, 0.9, -26, 1),
    "vibes_gong_high": Voice("vibes", 60, 84, 3, 2, 1.8, 0.8, -25, 1),
    "vibes_gong": Voice("vibes", 54, 84, 3, 2, 2.0, 0.6, -29, 1),
}

# Strings and metal that a crowded belt would make shrill lose what is above, 6 dB an octave from here.
SOFT = {"zither_tone": 1300, "glock_tone": 1600, "chimes": 2200, "harp": 2600}


def main():
    entries = {}
    for name, voice in TONES.items():
        dice = Dice(sum(map(ord, name)))
        notes = list(range(voice.low, voice.high + 1, voice.step))
        sounds = {}
        for note in notes:
            for take in range(1, voice.takes + 1):
                sound = tone(voice.instrument, note, voice.seconds, dice, voice.velocity, voice.release)
                sound = shut(eq(sound, None, SOFT.get(name), 1))
                # All notes of an instrument are equally loud.
                sounds[f"{note}_{take}"] = sound * gain(voice.level - loudest(sound))
        peak = max(np.abs(sound).max() for sound in sounds.values())
        for key, sound in sounds.items():
            write_short(f"tones/{name}_{key}", sound * PEAK / peak)
        entries[name] = {
            "notes": notes,
            "takes": voice.takes,
            "gain": round(float(20 * np.log10(peak / PEAK)), 2),
            "seconds": round(max(map(len, sounds.values())) / RATE, 2),
        }
        print(f"  {name:14} {len(sounds)} tones")
    write_bank("tones", entries)


if __name__ == "__main__":
    main()
