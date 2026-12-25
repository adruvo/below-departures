"""From the tracks of a score to the files of the game: layers, one-shots and the chart that the machine reads."""

import json
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from measure import loudness
from scipy.ndimage import uniform_filter1d
from studio import RATE, bell_eq, eq, gain, limit, press, room, to_lufs, wet

CHARTS = Path(__file__).resolve().parents[2] / "content" / "music"
# How much of the room is heard, and what it leaves to the bass.
WET, ROOM_FROM = 2.2, 170


@dataclass
class Piece:
    """What the game has to know about a piece besides its chords. `steps` is how many places a beat has for the
    voices of the machine; `masks` say which of them they may use in a bar, for thin, busy and crowded belts, so
    that many bags become a figure and not a rain; `gong` are the tones 6 5 2 1 of the tune in this key."""

    name: str
    title: str
    tempo: float
    beats: int
    steps: int
    masks: tuple
    gong: tuple

    def facts(self, layers):
        return {
            "title": self.title,
            "tempo": self.tempo,
            "beats": self.beats,
            "steps": self.steps,
            "masks": self.masks,
            "gong": self.gong,
            "layers": list(layers),
        }


def _played(score, chairs, levels, colours, answer, shine):
    """Some tracks of a score, coloured, balanced and in their room."""
    dry = np.zeros((score.count, 2))
    send = np.zeros((score.count, 2))
    for chair in chairs:
        track = score.tracks[chair]
        colour = colours.get(chair, lambda sound: sound)
        sound = colour(track.sound) * gain(levels[chair])
        dry += sound
        send += sound * gain(track.send)
    return bell_eq(dry + eq(wet(send, answer), ROOM_FROM) * WET, 2600, shine, 0.35)


def _envelope(after, before):
    """What a master did to the size of a sound."""
    return (np.abs(after).max(1) + 1e-6) / (np.abs(before).max(1) + 1e-6)


def stems(score, layers, levels, colours, place, lufs, shine):
    """Layers that add up to the finished piece: the master works on all of them as one."""
    answer = room(**place)
    parts = {
        name: score.wrap(_played(score, chairs, levels, colours, answer, shine)) for name, chairs in layers.items()
    }
    full = sum(parts.values())
    threshold = 20 * np.log10(np.sqrt((full**2).mean())) + 5
    pressed = press(full + 1e-9, threshold, ratio=1.8, attack=0.03, release=0.25)
    squeeze = uniform_filter1d(_envelope(pressed, full), 441)
    parts = {name: sound * squeeze[:, None] for name, sound in parts.items()}
    full = sum(parts.values())
    level = gain(lufs - loudness(full, RATE))
    edge = uniform_filter1d(_envelope(limit(full * level), full * level), 45)
    return {name: sound * level * edge[:, None] for name, sound in parts.items()}


def finish(score, levels, colours, place, lufs, seconds, shine=4.0):
    """A piece that is played once, with an end."""
    sound = _played(score, score.tracks, levels, colours, room(**place), shine)[: int(seconds * RATE)]
    fade = int(1.2 * RATE)
    sound[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade))[:, None]
    return limit(press(to_lufs(sound, lufs), -14, 1.6))


def write_chart(piece, layers, chords, more=None):
    """What the machine needs to play along. For every bar the bass and the tones it may use, best first, as
    steps of the scale of twelve. `more` is what only some pieces have."""
    CHARTS.mkdir(parents=True, exist_ok=True)
    bars = ",\n".join("    " + json.dumps([name, bass % 12, tones]) for name, bass, tones in chords)
    facts = {**piece.facts(layers), **(more or {})}
    lines = ",\n".join(f"  {json.dumps(key)}: {json.dumps(value)}" for key, value in facts.items())
    text = "{\n" + lines + ',\n  "bars": [\n' + bars + "\n  ]\n}\n"
    (CHARTS / f"{piece.name}.json").write_bytes(text.encode("utf-8"))
