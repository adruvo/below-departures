"""Cuts four scenes out of the films of tools/sound_film.cmd and measures them, so that a change of the sound can be
judged without ears and then listened to in peace.

    python art/audio/scenes.py <folder with the films> <folder for the scenes> [_workshop]

Writes a flac of every scene, one picture with their spectrograms and the numbers.
"""

import json
import struct
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import numpy as np
import soundfile
from scipy.signal import stft

import measure

FRAMES = 60
# Film, first mark, last mark. Without a last mark it is a minute.
SCENES = {
    "morning": ("puddleton", "morning", "morning_end"),
    "wave": ("costa", "wave", "wave_end"),
    "jam": ("puddleton", "jam", "jam_end"),
    "goal": ("costa", "goal", "goal_end"),
}


def sound_of(film):
    """The sound track of an AVI file of the engine: 16 or 32 bit, as the header says."""
    data = film.read_bytes()
    at = data.index(b"auds") - 12
    form = data.index(b"strf", at) + 8
    _, sides, rate, _, _, bits = struct.unpack("<HHIIHH", data[form : form + 16])
    kind = {16: "<i2", 32: "<i4"}[bits]
    pieces = []
    at = data.index(b"movi", form) + 4
    while at + 8 <= len(data):
        name, size = data[at : at + 4], struct.unpack("<I", data[at + 4 : at + 8])[0]
        if name == b"idx1":
            break
        if name == b"01wb":
            pieces.append(np.frombuffer(data, kind, size // (bits // 8), at + 8))
        at += 8 + size + size % 2
    track = np.concatenate(pieces).astype(np.float64) / 2 ** (bits - 1)
    return track.reshape(-1, sides)[:, :2], rate


def numbers(name, sound, rate):
    short = measure.short_term(sound, rate)
    middle = sound.mean(1)
    power = np.abs(np.fft.rfft(middle)) ** 2
    freqs = np.fft.rfftfreq(len(middle), 1 / rate)
    heard = power[(freqs > 20) & (freqs < 16000)].sum()
    voice = 10 * np.log10(power[(freqs >= 2000) & (freqs < 6000)].sum() / heard)
    lost = measure.loudness(sound, rate) - measure.loudness(measure.mono(sound), rate)
    return (
        f"{name:18} {measure.loudness(sound, rate):6.1f} LUFS, by three seconds {short.min():.0f} to {short.max():.0f},"
        f" true peak {measure.true_peak(sound):5.1f} dB, 2 to 6 kHz {voice:5.1f} dB, lost in mono {lost:.1f} dB,"
        f" clicks {measure.clicks(sound, rate)}"
    )


def draw(scenes, path):
    figure, rows = plt.subplots(len(scenes), 1, figsize=(15, 2.8 * len(scenes)), squeeze=False)
    for row, (name, (sound, rate)) in zip(rows[:, 0], scenes.items()):
        hop = max(1024, len(sound) // 3000)
        freqs, times, parts = stft(sound.mean(1), rate, nperseg=4096, noverlap=4096 - hop)
        level = 20 * np.log10(np.abs(parts) + 1e-7)
        row.pcolormesh(times, freqs[1:], level[1:], vmin=-100, vmax=-20, cmap="magma", rasterized=True)
        row.set_yscale("log")
        row.set_ylim(40, 16000)
        row.set_yticks([100, 1000, 10000], ["100 Hz", "1 kHz", "10 kHz"])
        row.set_title(name, loc="left", fontsize=10)
    figure.supxlabel("seconds")
    figure.tight_layout()
    figure.savefig(path, dpi=80)
    plt.close(figure)


def main():
    films, out = Path(sys.argv[1]), Path(sys.argv[2])
    design = sys.argv[3] if len(sys.argv) > 3 else ""
    marks_of = Path(__file__).resolve().parents[2] / "out" / "film"
    out.mkdir(parents=True, exist_ok=True)
    tracks, scenes = {}, {}
    for name, (film, first, last) in SCENES.items():
        source = films / f"{film}{design}.avi"
        if not source.exists():
            print(f"{name}: no film {source.name}")
            continue
        if film not in tracks:
            tracks[film] = sound_of(source)
        sound, rate = tracks[film]
        marks = json.loads((marks_of / f"{film}{design}.json").read_text())
        begin, end = (round(marks[mark] * rate / FRAMES) for mark in (first, last))
        scenes[name + design] = sound[begin:end], rate
    for name, (sound, rate) in scenes.items():
        soundfile.write(out / f"{name}.flac", sound, rate, subtype="PCM_24")
        print(numbers(name, sound, rate))
    draw(scenes, out / f"scenes{design}.png")


if __name__ == "__main__":
    main()
