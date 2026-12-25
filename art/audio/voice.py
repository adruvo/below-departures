"""The voice of the airports: a small formant synthesiser. Nobody was recorded, nobody is imitated and no words exist.

A source like vocal cords runs through five resonances that glide from sound to sound; hiss and stops come from noise.
"""

from collections import namedtuple

import numpy as np
from numba import njit
from scipy.ndimage import gaussian_filter1d
from studio import RATE, bell_eq, eq, wet

# Resonances in Hz for a warm alto.
VOWELS = {
    "a": (850, 1350, 2700),
    "e": (560, 2050, 2850),
    "i": (330, 2550, 3200),
    "o": (510, 950, 2750),
    "u": (370, 850, 2650),
    "y": (330, 1900, 2600),
}
NEUTRAL = (580, 1550, 2750)
# How it is made (stop or flowing), resonances while it sounds, how much voice it has, its noise (centre, width,
# level), and how many seconds it takes.
Consonant = namedtuple("Consonant", "is_stop formants voiced noise seconds")
CONSONANTS = {
    "m": Consonant(False, (300, 1050, 2300), 0.55, None, 0.075),
    "n": Consonant(False, (300, 1550, 2600), 0.55, None, 0.065),
    "l": Consonant(False, (380, 1250, 2800), 0.75, None, 0.06),
    "r": Consonant(False, (450, 1350, 1750), 0.7, None, 0.055),
    "v": Consonant(False, (320, 1200, 2500), 0.5, (5200, 5000, 0.035), 0.06),
    "w": Consonant(False, (330, 700, 2300), 0.7, None, 0.06),
    "j": Consonant(False, (300, 2350, 3100), 0.7, None, 0.055),
    "b": Consonant(True, (300, 900, 2300), 0.25, (900, 900, 0.12), 0.055),
    "d": Consonant(True, (320, 1750, 2700), 0.25, (3800, 2500, 0.12), 0.05),
    "g": Consonant(True, (300, 1900, 2400), 0.25, (1900, 1200, 0.12), 0.055),
    "t": Consonant(True, (350, 1800, 2700), 0, (4800, 3500, 0.3), 0.075),
    "k": Consonant(True, (350, 1850, 2450), 0, (2100, 1400, 0.28), 0.08),
    "p": Consonant(True, (320, 950, 2300), 0, (1200, 1500, 0.22), 0.075),
    "s": Consonant(False, (350, 1700, 2700), 0, (7200, 3600, 0.15), 0.1),
    "f": Consonant(False, (350, 1100, 2400), 0, (6500, 7000, 0.06), 0.085),
    "h": Consonant(False, (550, 1500, 2700), 0, (1700, 2200, 0.08), 0.06),
}
STRESSED, LIGHT, BREATH = 0.15, 0.095, 0.24
# Pitch falls over a sentence by so many half tones, a stressed syllable rises by so many.
FALLS, RISES = 2.5, 3.2
# Width and strength of the five resonances; the upper two never move.
WIDTHS, AMOUNTS = (75, 100, 140, 210, 280), (2.2, 6.0, 8.8, 6.4, 4.8)
STILL = (3750, 4700)
# A person: the pitch, the length of the throat against an alto, the pace, and how much air is in the voice.
Speaker = namedtuple("Speaker", "pitch throat pace air")
Sound = namedtuple("Sound", "formants voiced noise is_stop seconds syllable is_stressed is_vowel")


@njit(cache=False)
def _formants(source, freqs, widths, amounts):
    """Resonators beside each other whose tuning may change with every sample."""
    out = np.zeros(len(source))
    for index in range(freqs.shape[0]):
        one = two = 0.0
        damping = np.exp(-np.pi * widths[index] / 44100)
        sign = 1 if index % 2 == 0 else -1
        for at in range(len(source)):
            turn = 2 * damping * np.cos(2 * np.pi * freqs[index, at] / 44100)
            now = source[at] * (1 - damping) + turn * one - damping * damping * two
            two, one = one, now
            out[at] += now * amounts[index] * sign
    return out


def _sounds(text, speaker):
    """Syllables like "vO-la mi-rE-ta . dE-lo": a capital is stressed, a dot is a breath."""
    out, syllable = [], 0
    for word in text.split():
        if word == ".":
            out.append(Sound(NEUTRAL, 0, None, False, BREATH, syllable, False, False))
            continue
        for part in word.split("-"):
            for letter in part:
                if letter in CONSONANTS:
                    kind = CONSONANTS[letter]
                    seconds = kind.seconds * speaker.pace
                    out.append(Sound(kind.formants, kind.voiced, kind.noise, kind.is_stop, seconds, syllable, False, False))
                else:
                    is_stressed = letter.isupper()
                    seconds = (STRESSED if is_stressed else LIGHT) * speaker.pace
                    out.append(Sound(VOWELS[letter.lower()], 1, None, False, seconds, syllable, is_stressed, True))
            syllable += 1
        out[-1] = out[-1]._replace(seconds=out[-1].seconds * 1.18)
    out[-1] = out[-1]._replace(seconds=out[-1].seconds * 1.9)
    return out, syllable


def _hiss(sound, random):
    """The noise of a consonant."""
    centre, width, level = sound.noise
    count = int(sound.seconds * RATE)
    noise = random.standard_normal((count, 1))
    noise = eq(noise, max(centre - width / 2, 100), min(centre + width / 2, 15000))[:, 0]
    place = np.arange(count) / count
    if sound.is_stop:
        shape = np.where(place < 0.5, 0, np.exp(-(place - 0.5) * 9)) * 1.3
    else:
        shape = np.sin(place * np.pi) ** 0.7
    return noise * shape * level


def _cords(pitch):
    """Vocal cords open slowly and shut fast; the slope of that is what a voice is made of."""
    place = np.cumsum(pitch) / RATE % 1
    opening = 0.5 - 0.5 * np.cos(np.pi * place / 0.44)
    closing = np.cos(np.pi / 2 * (place - 0.44) / 0.14)
    glottal = np.where(place < 0.44, opening, np.where(place < 0.58, closing, 0))
    return eq((np.diff(glottal, prepend=0) * 30)[:, None], None, 5200, 1)[:, 0], glottal


def speak(text, speaker, seed):
    """One sentence, one channel."""
    random = np.random.default_rng(seed)
    sounds, syllables = _sounds(text, speaker)
    total = sum(sound.seconds for sound in sounds) + 0.12
    count = int(total * RATE)
    time = np.arange(count) / RATE
    knots, tracks, voiced, places, pitches = [], [[], [], []], [], [], []
    noise = np.zeros(count)
    at = 0.02
    for sound in sounds:
        hold = 0.35 if sound.is_vowel else 0.25
        for share in (hold, 1 - hold):
            knots.append(at + sound.seconds * share)
            for index in range(3):
                tracks[index].append(sound.formants[index] / speaker.throat * random.normal(1, 0.012))
            voiced.append(sound.voiced * (1.0 if sound.is_stressed else 0.82))
        fallen = -sound.syllable / max(syllables, 1) * FALLS + (RISES if sound.is_stressed else 0)
        places.append(at + sound.seconds / 2)
        pitches.append(speaker.pitch * 2 ** (fallen / 12))
        if sound.noise:
            hiss = _hiss(sound, random)
            start = int(at * RATE)
            noise[start : start + len(hiss)] += hiss
        at += sound.seconds
    pitch = gaussian_filter1d(np.interp(time, places, pitches), 0.035 * RATE)
    pitch *= 1 + 0.006 * np.sin(2 * np.pi * 5.2 * time) + gaussian_filter1d(random.standard_normal(count), 900) * 0.12
    source, glottal = _cords(pitch)
    loud = gaussian_filter1d(np.interp(time, knots, voiced), 0.008 * RATE)
    breath = eq(random.standard_normal((count, 1)), 1500, 7000)[:, 0] * speaker.air * (0.4 + glottal)
    freqs = [gaussian_filter1d(np.interp(time, knots, track), 0.011 * RATE) for track in tracks]
    freqs += [np.full(count, freq / speaker.throat) for freq in STILL]
    voice = _formants((source + breath) * loud, np.array(freqs), np.array(WIDTHS, float), np.array(AMOUNTS, float))
    voice = eq((voice + np.diff(voice, prepend=0) * 5)[:, None], 150)[:, 0]
    edge = np.minimum(np.minimum(time / 0.01, (total - time) / 0.09), 1).clip(0)
    return (voice / np.abs(voice).max() + noise * 1.6) * edge * 0.5


def tannoy(voice, answer, distance, tail):
    """Horn loudspeakers under a ceiling: no bass, a hump at 2 kHz, a little dirt, several of them at different
    distances."""
    sound = np.repeat(voice[:, None], 2, 1)
    sound = bell_eq(eq(sound, 330, 5600), 1900, 3, 0.8)
    sound = np.tanh(sound * 2.2) / 2.2
    out = np.zeros((len(sound) + int(tail * RATE), 2))
    for late, level, side in ((0, 1, -0.2), (0.031, 0.55, 0.6), (0.067, 0.35, -0.7), (0.118, 0.18, 0.3)):
        start = int(late * RATE)
        sides = np.array([1 - max(side, 0), 1 + min(side, 0)])
        out[start : start + len(sound)] += eq(sound, None, 5200 - late * 18000) * level * sides
    return out * (1 - 0.35 * distance) + wet(out, answer) * distance * 1.6
