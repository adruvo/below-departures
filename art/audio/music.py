"""The computed pieces: quiet lounge jazz for the menu, the nights, and the airports without a piece of their own.

    python art/audio/music.py

Every piece has two layers of the same length that play together: electric piano and bass are always there,
brushes, shaker and vibraphone come in when the belts are full.
"""

from dataclasses import dataclass

import numpy as np
from measure import loudness
from mixdown import Piece, write_chart
from ogg import write_layers
from studio import gain
from synth import RATE, band, bell, decay, noise, random, room, seconds, sine


@dataclass
class Style:
    """How a piece is played: `chords` are MIDI notes, bass first. `strokes` are (beat, length) of the piano in a bar,
    `walk` is (beat, step over the root, length) of the bass, `shakes` the beats of the shaker."""

    piece: Piece
    chords: list
    scale: list
    rounds: int
    strokes: tuple
    walk: tuple
    shakes: tuple
    brushes: tuple


# As loud as the pieces that are played on instruments.
LUFS = -20.0
BOSSA = ((0, 1.4), (1.5, 1.0), (2.5, 1.4))
STYLES = [
    # A slow bossa in F.
    Style(
        Piece(
            "lounge",
            "Lounge",
            tempo=84,
            beats=4,
            steps=4,
            masks=("x.....x...x.....", "x..x..x...x.....", "x..x..x...x..x.."),
            gong=(74, 72, 79, 77),
        ),
        [
            [41, 57, 60, 64, 67],  # Fmaj9
            [38, 57, 60, 65, 69],  # Dm7
            [43, 58, 62, 65, 69],  # Gm9
            [36, 58, 62, 64, 69],  # C13
            [45, 55, 60, 64, 67],  # Am7
            [38, 54, 60, 63, 69],  # D7b9
            [43, 58, 62, 65, 70],  # Gm7
            [36, 58, 61, 64, 68],  # C7b9
        ],
        [65, 67, 69, 72, 74, 76, 77, 79, 81],
        4,
        BOSSA,
        ((0, 0, 1.4), (1.5, 7, 0.5), (2, 7, 1.4), (3.5, 0, 0.5)),
        (0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5),
        (0, 1.5, 3),
    ),
    # A waltz in E flat for the first bags of the morning.
    Style(
        Piece(
            "first_shift",
            "First Shift",
            tempo=104,
            beats=3,
            steps=2,
            masks=("x.....", "x..x..", "x..x.x"),
            gong=(72, 70, 77, 75),
        ),
        [
            [39, 58, 62, 65, 67],  # Ebmaj9
            [36, 58, 62, 63, 67],  # Cm9
            [41, 56, 60, 63, 67],  # Fm9
            [34, 56, 60, 62, 67],  # Bb13
            [43, 58, 62, 65, 69],  # Gm9
            [36, 58, 61, 64, 69],  # C13b9
            [41, 56, 60, 63, 68],  # Fm7
            [34, 56, 59, 63, 66],  # Bb7 altered
            [44, 60, 63, 67, 70],  # Abmaj9
            [44, 59, 63, 66, 70],  # Abm9
            [43, 58, 62, 65, 70],  # Gm7
            [36, 58, 61, 64, 68],  # C7b9
        ],
        [63, 65, 67, 70, 72, 74, 75, 77, 79],
        4,
        ((0, 1.2), (1.5, 1.2)),
        ((0, 0, 1.8), (2, 7, 0.8)),
        (0, 1, 1.66, 2, 2.66),
        (1, 2),
    ),
    # Late, slow and minor: the long quiet hours.
    Style(
        Piece(
            "night_mail",
            "Night Mail",
            tempo=66,
            beats=4,
            steps=4,
            masks=("x.........x.....", "x.....x...x.....", "x..x..x...x..x.."),
            gong=(69, 67, 74, 72),
        ),
        [
            [45, 55, 60, 64, 71],  # Am9
            [38, 57, 60, 64, 65],  # Dm9
            [43, 57, 59, 65, 69],  # G13
            [36, 55, 59, 64, 67],  # Cmaj9
            [41, 57, 60, 64, 67],  # Fmaj9
            [47, 57, 62, 65, 69],  # Bm7b5
            [40, 56, 62, 65, 67],  # E7 altered
            [45, 55, 60, 64, 67],  # Am7
        ],
        [69, 71, 72, 74, 76, 79, 81, 83, 84],
        3,
        ((0, 2.6), (2.5, 1.3)),
        ((0, 0, 2.4), (2.5, 7, 0.5), (3, 12, 0.9)),
        (0.5, 1.5, 2.5, 3.5),
        (1, 3),
    ),
    # A light swing in G when everybody wants to fly at once.
    Style(
        Piece(
            "rush_hour",
            "Rush Hour",
            tempo=112,
            beats=4,
            steps=3,
            masks=("x....x......", "x....x..x...", "x....x..x..x"),
            gong=(76, 74, 81, 79),
        ),
        [
            [43, 59, 62, 66, 69],  # Gmaj9
            [40, 59, 62, 66, 67],  # Em9
            [45, 55, 60, 64, 71],  # Am9
            [38, 54, 60, 64, 71],  # D13
            [47, 57, 62, 66, 69],  # Bm7
            [40, 56, 62, 65, 71],  # E7b9
            [45, 55, 60, 64, 67],  # Am7
            [38, 54, 60, 63, 71],  # D13b9
            [36, 59, 62, 64, 67],  # Cmaj9
            [41, 57, 60, 63, 67],  # F9
            [43, 59, 62, 66, 69],  # Gmaj9
            [38, 54, 60, 64, 69],  # D9
        ],
        [67, 69, 71, 74, 76, 78, 79, 81, 83],
        4,
        ((0.66, 0.6), (2, 0.9), (3.66, 0.7)),
        ((0, 0, 0.95), (1, 4, 0.95), (2, 7, 0.95), (3, 9, 0.95)),
        (0, 1, 1.66, 2, 3, 3.66),
        (1, 3),
    ),
]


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


def compose(style):
    """Both layers of a piece, seamless loops of the same length."""
    piece = style.piece
    beat = 60 / piece.tempo
    bar = beat * piece.beats
    size = int(bar * len(style.chords) * style.rounds * RATE)
    tracks = {name: np.zeros(size + RATE * 4) for name in ("piano", "bass", "drums", "vibes")}

    def play(track, at, sound, level):
        start = int(at * RATE)
        tracks[track][start : start + len(sound)] += sound * level

    for turn in range(style.rounds):
        for index, chord in enumerate(style.chords):
            start = (turn * len(style.chords) + index) * bar
            for stroke, (at, length) in enumerate(style.strokes):
                if turn == 0 and stroke == 1:
                    continue
                # Never all notes at once.
                for voice, note in enumerate(chord[1:]):
                    late = voice * 0.009 + random.uniform(0, 0.008)
                    play("piano", start + at * beat + late, piano(note, length * beat), random.uniform(0.09, 0.13))
            for at, step, length in style.walk:
                play("bass", start + at * beat, bass(chord[0] + step, length * beat), 0.3)
            for at in style.shakes:
                play("drums", start + at * beat, shaker(), 0.16 if at % 1 else 0.09)
            for at in style.brushes:
                play("drums", start + at * beat, brush(), 0.13)
            if turn % 2 == 1:
                spot = random.choice(4)
                for half in sorted(random.choice(piece.beats * 2, size=3, replace=False)):
                    spot = int(np.clip(spot + random.integers(-2, 3), 0, len(style.scale) - 1))
                    tone = bell(freq(style.scale[spot]), 1.6, 0.5, ((1, 1.0), (3.98, 0.18), (9.9, 0.03)))
                    play("vibes", start + half * beat / 2, tone, 0.085)
    calm = room(tracks["piano"] + tracks["bass"], 1.2, 0.22, 4200)
    drums, vibes = room(tracks["drums"], 1.2, 0.22, 4200), room(tracks["vibes"], 2.2, 0.8, 5200)
    run = np.zeros((max(len(drums), len(vibes)), *drums.shape[1:]))
    run[: len(drums)] += drums
    run[: len(vibes)] += vibes
    return {"calm": looped(calm, size), "run": looped(run, size)}


def looped(sound, size):
    """What rings after the last bar belongs to the first one of the next round."""
    loop = sound[:size].copy()
    loop[: len(sound) - size] += sound[size:]
    return loop


def main():
    for style in STYLES:
        layers = compose(style)
        level = gain(LUFS - loudness(sum(layers.values()), RATE))
        write_layers(style.piece.name, {name: sound * level for name, sound in layers.items()})
        chords = [("", chord[0], [note % 12 for note in chord[:0:-1]]) for chord in style.chords]
        write_chart(style.piece, layers, chords * style.rounds)


if __name__ == "__main__":
    main()
