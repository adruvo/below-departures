"""Checks the finished files with numbers: what can be wrong without anybody listening.

    python art/audio/check.py

Short sounds: they begin and end at zero, are as loud as their table says, all takes alike, and a laptop plays
them. Music has a page of its own, check_music.py.
"""

import json
import sys
from pathlib import Path

import check_music
from announcements import LENGTHS
from interface import INTERFACE
from machine import MACHINE
from measure import clicks, ends, load, loudness, true_peak
from ogg import TARGET
from signals import SIGNALS
from strokes import BANK, laptop_loses, loudest
from studio import RATE
from tones import TONES

# Decibels a short sound may miss its table by, how loud its ends may be, what a laptop may take away.
MISS, QUIET, LAPTOP = 1.0, -60.0, 6.0
PEAK = -1.0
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


def check_long(findings, name, path, seconds, gain=0.0):
    """A file that is played once: it ends in silence, does not click and is as long as the game thinks."""
    sound, rate = load(path)
    first, last = ends(sound)
    findings.expect(max(first, last) < QUIET, name, f"ends at {first:.0f} and {last:.0f} dB")
    findings.expect(clicks(sound, rate) == 0, name, "clicks")
    findings.expect(abs(len(sound) / rate - seconds) < 0.05, name, "not as long as the bank says")
    findings.expect(true_peak(sound) + gain < PEAK, name, f"peak at {true_peak(sound):.1f} dB")
    return sound


def check_feasts(findings):
    levels = {}
    for name, entry in bank("feast").items():
        sound = check_long(findings, name, TARGET / "feast" / f"{name}_1.ogg", entry["seconds"], entry["gain"])
        levels[name] = loudness(sound, RATE) + entry["gain"]
    print("  goals: " + ", ".join(f"{name[5:]} {level:.1f}" for name, level in levels.items()) + " LUFS")
    findings.expect(max(levels.values()) - min(levels.values()) < 1.5, "goals", "not equally loud")


def check_announcements(findings):
    levels = []
    for airport, sentences in json.loads(LENGTHS.read_text(encoding="utf-8")).items():
        for kind, seconds in sentences.items():
            sound = check_long(findings, f"{airport}_{kind}", TARGET / "announcements" / f"{airport}_{kind}.ogg", seconds)
            levels.append(loudness(sound, RATE))
    print(f"  {len(levels)} announcements from {min(levels):.1f} to {max(levels):.1f} LUFS")
    findings.expect(max(levels) - min(levels) < 1.5, "announcements", "not equally loud")


def main():
    findings = Findings()
    check_tables(findings)
    check_tones(findings)
    check_feasts(findings)
    check_announcements(findings)
    check_music.check(findings)
    size = sum(path.stat().st_size for path in TARGET.rglob("*.ogg")) / 2**20
    findings.expect(size < MEGABYTES, "all files", f"{size:.0f} MB")
    print(f"  {findings.count} checks, {size:.1f} MB of sound")
    if findings.wrong:
        sys.exit("\n".join(findings.wrong))


if __name__ == "__main__":
    main()
