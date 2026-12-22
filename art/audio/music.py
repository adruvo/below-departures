"""Writes assets/audio/lounge.ogg: quiet lounge music for a long evening of building.

A slow bossa: electric piano chords, a soft bass, brushes, a vibraphone that comes and goes.
Run: python art/audio/music.py
"""

import numpy as np
from effects import write
from synth import RATE, band, bell, decay, noise, random, room, seconds, sine

BEAT = 60 / 84
BAR = BEAT * 4
# Chords as MIDI notes, bass first.
CHORDS = [
    [41, 57, 60, 64, 67],  # Fmaj9
    [38, 57, 60, 65, 69],  # Dm7
    [43, 58, 62, 65, 69],  # Gm9
    [36, 58, 62, 64, 69],  # C13
    [45, 55, 60, 64, 67],  # Am7
    [38, 54, 60, 63, 69],  # D7b9
    [43, 58, 62, 65, 70],  # Gm7
    [36, 58, 61, 64, 68],  # C7b9
]
SCALE = [65, 67, 69, 72, 74, 76, 77, 79, 81]
ROUNDS = 4


def freq(note):
    return 440 * 2 ** ((note - 69) / 12)


def piano(note, length):
    """Tine piano: a sine whose bell-like second operator fades fast."""
    t = seconds(length)
    strike = np.exp(-t * 5) * 1.3 + 0.22
    tone = np.sin(2 * np.pi * freq(note) * t + strike * np.sin(2 * np.pi * freq(note) * t))
    tine = np.sin(2 * np.pi * freq(note) * 14 * t) * np.exp(-t * 30) * 0.05
    sway = 1 + 0.13 * np.sin(2 * np.pi * 4.6 * t)
    return decay((tone + tine) * sway, length * 0.42, 0.006) * np.minimum((length - t) / 0.05, 1)


def bass(note, length):
    t = seconds(length)
    tone = sine(freq(note), length) + 0.35 * sine(freq(note) * 2, length) * np.exp(-t * 6)
    return decay(tone, length * 0.6, 0.012) * np.minimum((length - t) / 0.04, 1)


def brush(length=0.18, bright=5200):
    return decay(band(noise(length), 1800, bright), 0.035, 0.02)


def shaker():
    return decay(band(noise(0.07), 6000, 12000), 0.012, 0.012)


def compose():
    size = int(BAR * len(CHORDS) * ROUNDS * RATE)
    tail = RATE * 4
    tracks = {name: np.zeros(size + tail) for name in ("piano", "bass", "drums", "vibes")}

    def play(track, at, sound, level):
        start = int(at * RATE)
        tracks[track][start : start + len(sound)] += sound * level

    for turn in range(ROUNDS):
        for index, chord in enumerate(CHORDS):
            start = (turn * len(CHORDS) + index) * BAR
            # Chords fall a little before and after the beat, never all notes at once.
            for beat, length in ((0, 1.4), (1.5, 1.0), (2.5, 1.4)):
                if turn == 0 and beat == 1.5:
                    continue
                for voice, note in enumerate(chord[1:]):
                    late = voice * 0.009 + random.uniform(0, 0.008)
                    play("piano", start + beat * BEAT + late, piano(note, length * BEAT), random.uniform(0.09, 0.13))
            for beat, step, length in ((0, 0, 1.4), (1.5, 7, 0.5), (2, 7, 1.4), (3.5, 0, 0.5)):
                play("bass", start + beat * BEAT, bass(chord[0] + step, length * BEAT), 0.3)
            if turn > 0:
                for half in range(8):
                    play("drums", start + half * BEAT / 2, shaker(), 0.16 if half % 2 else 0.09)
                for beat in (0, 1.5, 3):
                    play("drums", start + beat * BEAT, brush(), 0.13)
            if turn in (1, 3):
                spot = random.choice(4)
                for beat in sorted(random.choice(8, size=3, replace=False)):
                    spot = int(np.clip(spot + random.integers(-2, 3), 0, len(SCALE) - 1))
                    note = SCALE[spot]
                    bar = bell(freq(note), 1.6, 0.5, ((1, 1.0), (3.98, 0.18), (9.9, 0.03)))
                    play("vibes", start + beat * BEAT / 2, bar, 0.085)
    dry = tracks["piano"] + tracks["bass"] + tracks["drums"]
    wet = room(dry, 1.2, 0.22, 4200) + room(tracks["vibes"], 2.2, 0.8, 5200)[: len(dry) + int(1.2 * RATE)]
    # What rings after the last bar belongs to the first one of the next round.
    loop = wet[:size].copy()
    loop[: len(wet) - size] += wet[size:]
    return loop


if __name__ == "__main__":
    write("lounge", compose(), 0.6)
    print("music written")
