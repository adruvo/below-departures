"""Checks the finished files with numbers: what can be wrong without anybody listening.

    python art/audio/check.py

Short sounds: they begin and end at zero, are as loud as their table says, all takes alike, and a laptop plays
them. Music: no bar is a copy of another, loops without a seam, no clicks, as loud as every other piece.
"""

import json
import sys
from pathlib import Path

import numpy as np
from interface import INTERFACE
from machine import MACHINE
from measure import clicks, ends, load, loudness, seam, true_peak
from mixdown import CHARTS
from ogg import TARGET
from scipy.signal import resample_poly
from signals import SIGNALS
from strokes import BANK, laptop_loses, loudest
from studio import RATE, eq
from tones import TONES

# Decibels a short sound may miss its table by, how loud its ends may be, what a laptop may take away.
MISS, QUIET, LAPTOP = 1.0, -60.0, 6.0
# Loudness of whole pieces, their highest peak, the jump at the end of a round, how alike two bars may be.
LUFS, PEAK, SEAM, ALIKE = (-22.0, -18.5), -1.0, 1.5, 0.95
# Everything together stays below this.
MEGABYTES = 150


class Findings:
    def __init__(self):
        self.count, self.wrong = 0, []

    def expect(self, is_right, name, what):
        self.count += 1
        if not is_right:
            self.wrong.append(f"{name}: {what}")


def bank(folder):
    return json.loads((BANK / f"{folder}.json").read_text(encoding="utf-8"))


def check_short(findings, name, path, level, down):
    sound, _ = load(path)
    first, last = ends(sound)
    findings.expect(max(first, last) < QUIET, name, f"ends at {first:.0f} and {last:.0f} dB")
    findings.expect(abs(loudest(sound) + down - level) < MISS, name, f"{loudest(sound) + down:.1f} dB, not {level}")
    findings.expect(clicks(sound, RATE) == 0 or len(sound) < RATE, name, "clicks")
    return sound


def check_tables(findings):
    for folder, table in (("machine", MACHINE), ("interface", INTERFACE), ("signals", SIGNALS)):
        entries = bank(folder)
        findings.expect(list(entries) == list(table), folder, "the bank does not list the table")
        for name, entry in entries.items():
            for take in range(1, entry["takes"] + 1):
                path = TARGET / folder / f"{name}_{take}.ogg"
                sound = check_short(findings, path.stem, path, table[name].level, entry["gain"])
                lost = laptop_loses(sound)
                findings.expect(lost < LAPTOP, path.stem, f"a laptop loses {lost:.1f} dB")


def check_tones(findings):
    for name, entry in bank("tones").items():
        for note in entry["notes"]:
            for take in range(1, entry["takes"] + 1):
                path = TARGET / "tones" / f"{name}_{note}_{take}.ogg"
                check_short(findings, path.stem, path, TONES[name].level, entry["gain"])


def check_feast(findings):
    """The won goal: one long file with a bank of its own."""
    entry = bank("feast")["goal"]
    sound, rate = load(TARGET / "feast" / "goal_1.ogg")
    first, last = ends(sound)
    findings.expect(max(first, last) < QUIET, "goal", f"ends at {first:.0f} and {last:.0f} dB")
    findings.expect(clicks(sound, rate) == 0, "goal", "clicks")
    findings.expect(abs(len(sound) / rate - entry["seconds"]) < 0.05, "goal", "not as long as the bank says")
    findings.expect(true_peak(sound) + entry["gain"] < PEAK, "goal", f"peak at {true_peak(sound):.1f} dB")


def alike(sound, chart):
    """For each bar how much the most similar other one is like it; 1 is a copy."""
    bar = int(60 / chart["tempo"] * chart["beats"] * RATE) // 6
    voice = resample_poly(eq(sound, 200, 3000).mean(1), 1, 6)
    count = min(len(chart["bars"]), len(voice) // bar)
    bars = voice[: count * bar].reshape(count, bar)
    size = 2 ** int(np.ceil(np.log2(2 * bar)))
    spectra = np.fft.rfft(bars, size)
    energy = np.sqrt((bars**2).sum(1))
    best = np.zeros(count)
    for one in range(count):
        for other in range(count):
            if one != other:
                match = np.abs(np.fft.irfft(spectra[one] * np.conj(spectra[other]))[:60]).max()
                best[one] = max(best[one], match / (energy[one] * energy[other]))
    return best


def check_music(findings):
    for path in sorted(CHARTS.glob("*.json")):
        chart = json.loads(path.read_text(encoding="utf-8"))
        layers = [load(TARGET / "music" / f"{path.stem}_{layer}.ogg")[0] for layer in chart["layers"]]
        findings.expect(len({len(layer) for layer in layers}) == 1, path.stem, "layers of different lengths")
        seconds = len(chart["bars"]) * chart["beats"] * 60 / chart["tempo"]
        findings.expect(abs(len(layers[0]) / RATE - seconds) < 0.001, path.stem, "not as long as its chart")
        full = sum(layers)
        level = loudness(full, RATE)
        findings.expect(LUFS[0] <= level <= LUFS[1], path.stem, f"{level:.1f} LUFS")
        findings.expect(true_peak(full) < PEAK, path.stem, f"peak at {true_peak(full):.1f} dB")
        findings.expect(seam(full, RATE) < SEAM, path.stem, f"seam {seam(full, RATE):.2f}")
        findings.expect(clicks(full, RATE) == 0, path.stem, "clicks")
        copies = int((alike(full, chart) > ALIKE).sum())
        findings.expect(copies == 0, path.stem, f"{copies} bars are copies")
        print(f"  {path.stem:22} {len(full) / RATE:.0f} s, {level:.1f} LUFS, median likeness of bars", end=" ")
        print(f"{np.median(alike(full, chart)):.2f}")


def main():
    findings = Findings()
    check_tables(findings)
    check_tones(findings)
    check_feast(findings)
    check_music(findings)
    size = sum(path.stat().st_size for path in TARGET.rglob("*.ogg")) / 2**20
    findings.expect(size < MEGABYTES, "all files", f"{size:.0f} MB")
    print(f"  {findings.count} checks, {size:.1f} MB of sound")
    if findings.wrong:
        sys.exit("\n".join(findings.wrong))


if __name__ == "__main__":
    main()
