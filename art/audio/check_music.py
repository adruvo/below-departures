"""Reads and measures the music like a strict teacher who cannot hear.

    python art/audio/check_music.py [piece ...]

On paper: no long note rubs against its chord, the tune is no string of copies, nobody plays like a machine.
In the files: no bar is a copy of another, loops without a seam, no clicks, one loudness, neither dull nor bright,
the energy lies on the tones of the chord, little is lost in mono and on a laptop.
"""

import importlib
import json
import sys
from collections import Counter, namedtuple

import numpy as np
from band import Band
from measure import clicks, fall, load, loudness, mono, seam, shares, short_term, true_peak
from mixdown import CHARTS
from ogg import TARGET
from play import names
from scipy.signal import resample_poly
from studio import RATE, eq

# Loudness of whole pieces, their highest peak, the jump at the end of a round, how alike two bars may be.
LUFS, PEAK, SEAM, ALIKE = (-22.0, -19.5), -1.0, 1.5, 0.95
# How many dB the spectrum falls in an octave between 125 Hz and 4 kHz. Records of sixty years fall about 5.
FALL = (4.0, 6.0)
# Share of the tonal energy that lies on tones of the chord, what mono and a laptop may take away (dB), and the most
# of the energy that may lie above 6 kHz.
IN_KEY, MONO, LAPTOP, AIR = 0.68, 2.6, 2.5, -14.0
# A tune: share of its time on tones of the chord, and of its bars that come again note for note. Spread of the
# loudness (dB) of the notes of one player.
ON_CHORD, AGAIN, SPREAD = 0.7, 0.34, 1.0

Paper = namedtuple("Paper", "rubs on_chord again range spread notes")
Heard = namedtuple("Heard", "seconds lufs peak seam clicks fall in_key alike quiet loud mono laptop air copies")


def rubs(song):
    """Long notes of the tune that lie a half tone over a tone of the chord."""
    found = []
    for first, _, notes in song.tunes():
        for bar, beat, length, note in notes:
            chord = song.bars[first + bar].chord
            known = set(chord.tones) | set(chord.machine) | {chord.bass}
            if length >= 1 and note % 12 not in known and (note - 1) % 12 in known:
                found.append(f"bar {first + bar + 1} beat {beat + 1:g}: {note} over {chord.name}")
    return found


def on_paper(song):
    on, whole, bars, used = 0.0, 0.0, [], []
    for first, _, notes in song.tunes():
        by_bar = {}
        for bar, beat, length, note in notes:
            chord = song.bars[first + bar].chord
            whole += length
            on += length * (note % 12 in set(chord.tones) | set(chord.machine) | {chord.bass})
            by_bar.setdefault(bar, []).append((beat, length, note))
            used.append(note)
        bars += [tuple(notes) for notes in by_bar.values()]
    again = sum(count - 1 for count in Counter(bars).values()) / len(bars)
    score = Band(song, 1).play()
    spread = min(np.std([level for _, level in track.strokes]) for track in score.tracks.values() if len(track.strokes) > 9)
    return Paper(rubs(song), on / whole, again, max(used) - min(used), spread, len(used))


def in_key(sound, chart):
    """Share of the energy between 200 Hz and 2 kHz that lies on tones of the chord, bar by bar."""
    size = 60 / chart["tempo"] * chart["beats"] * RATE
    out = []
    for number, (_, bass, tones) in enumerate(chart["bars"]):
        piece = sound.mean(1)[int(number * size) : int((number + 1) * size)]
        power = np.abs(np.fft.rfft(piece * np.hanning(len(piece)))) ** 2
        freqs = np.fft.rfftfreq(len(piece), 1 / RATE)
        heard = (freqs > 200) & (freqs < 2000)
        names_of = np.round(69 + 12 * np.log2(freqs[heard] / 440)).astype(int) % 12
        out.append(power[heard][np.isin(names_of, [*tones, bass])].sum() / power[heard].sum())
    return np.array(out)


def alike(sound, chart):
    """For each bar how much the most similar other one is like it; 1 is a copy."""
    bar = int(60 / chart["tempo"] * chart["beats"] * RATE) // 6
    voice = resample_poly(eq(sound, 200, 3000).mean(1), 1, 6)
    count = min(len(chart["bars"]), len(voice) // bar)
    bars = voice[: count * bar].reshape(count, bar)
    size = 2 ** int(np.ceil(np.log2(2 * bar)))
    spectra = np.fft.rfft(bars, size)
    energy = np.sqrt((bars**2).sum(1)) + 1e-9
    best = np.zeros(count)
    for one in range(count):
        for other in range(one):
            match = np.abs(np.fft.irfft(spectra[one] * np.conj(spectra[other]))[:60]).max() / (energy[one] * energy[other])
            best[one], best[other] = max(best[one], match), max(best[other], match)
    return best


def heard(chart, layers):
    full = sum(layers)
    level = loudness(full, RATE)
    moments = short_term(full, RATE)
    like = alike(full, chart)
    return Heard(
        len(full) / RATE, level, true_peak(full), seam(full, RATE), clicks(full, RATE), fall(full, RATE),
        in_key(full, chart).mean(), np.median(like), np.percentile(moments, 5), np.percentile(moments, 95),
        level - loudness(mono(full), RATE), level - loudness(eq(full, 250, order=4), RATE), shares(full, RATE)["air"],
        int((like > ALIKE).sum()),
    )


def judge(findings, name, chart, sound, layers):
    findings.expect(len({len(layer) for layer in layers}) == 1, name, "layers of different lengths")
    seconds = len(chart["bars"]) * chart["beats"] * 60 / chart["tempo"]
    findings.expect(abs(sound.seconds - seconds) < 0.001, name, "not as long as its chart")
    findings.expect(LUFS[0] <= sound.lufs <= LUFS[1], name, f"{sound.lufs:.1f} LUFS")
    findings.expect(sound.peak < PEAK, name, f"peak at {sound.peak:.1f} dB")
    findings.expect(sound.seam < SEAM, name, f"seam {sound.seam:.2f}")
    findings.expect(sound.clicks == 0, name, "clicks")
    findings.expect(FALL[0] <= sound.fall <= FALL[1], name, f"falls {sound.fall:.1f} dB an octave")
    findings.expect(sound.in_key > IN_KEY, name, f"only {sound.in_key:.0%} on the chord")
    findings.expect(sound.copies == 0, name, f"{sound.copies} bars are copies")
    findings.expect(sound.mono < MONO, name, f"mono loses {sound.mono:.1f} dB")
    findings.expect(sound.laptop < LAPTOP, name, f"a laptop loses {sound.laptop:.1f} dB")
    findings.expect(sound.air < AIR, name, f"{sound.air:.1f} dB above 6 kHz")


def check_paper(findings, name):
    song = getattr(importlib.import_module(f"pieces.{name}"), "SONG", None)
    if song is None:
        return
    paper = on_paper(song)
    for rub in paper.rubs:
        findings.expect(False, name, f"rubs, {rub}")
    findings.expect(paper.on_chord > ON_CHORD, name, f"the tune is on the chord for {paper.on_chord:.0%}")
    findings.expect(paper.again <= AGAIN, name, f"{paper.again:.0%} of the bars of the tune come again")
    findings.expect(paper.spread > SPREAD, name, f"somebody plays within {paper.spread:.1f} dB")
    print(
        f"  {name:26} on paper: {paper.notes} notes, on the chord {paper.on_chord:.0%}, again {paper.again:.0%},"
        f" range {paper.range}, least spread {paper.spread:.1f} dB"
    )


def check(findings, wanted=()):
    for name in names():
        if wanted and name not in wanted:
            continue
        check_paper(findings, name)
        chart = json.loads((CHARTS / f"{name}.json").read_text(encoding="utf-8"))
        layers = [load(TARGET / "music" / f"{name}_{layer}.ogg")[0] for layer in chart["layers"]]
        sound = heard(chart, layers)
        judge(findings, name, chart, sound, layers)
        print(
            f"  {name:26} {sound.seconds:.0f} s, {sound.lufs:.1f} LUFS ({sound.quiet:.0f} to {sound.loud:.0f}), peak"
            f" {sound.peak:.1f}, fall {sound.fall:.1f}, on chord {sound.in_key:.0%}, alike {sound.alike:.2f},"
            f" seam {sound.seam:.2f}, mono {sound.mono:.1f}, laptop {sound.laptop:.1f}, air {sound.air:.0f}"
        )


if __name__ == "__main__":
    from check import Findings

    page = Findings()
    check(page, sys.argv[1:])
    if page.wrong:
        sys.exit("\n".join(page.wrong))
