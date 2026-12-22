"""Writes assets/audio/*.ogg: every sound except the music.

Run: python art/audio/effects.py
"""

from pathlib import Path

import numpy as np
import soundfile
from synth import RATE, band, bell, decay, glide, mix, noise, random, room, seamless, seconds, sine

TARGET = Path(__file__).resolve().parents[2] / "assets" / "audio"


def click(freq, length=0.05):
    return decay(band(noise(length), freq * 0.6, min(freq * 1.8, 18000)), 0.006) * 2.2


def thud(freq=90, length=0.25, knock=900):
    body = decay(sine(glide(freq * 1.7, freq, length), length), 0.045)
    return mix((0, body), (0, click(knock) * 0.5))


def chime(notes, gap=0.26, half_life=0.5):
    """The airport gong: soft bars, one after another."""
    return mix(*[(i * gap, bell(freq, 1.9, half_life, ((1, 1.0), (2, 0.25), (3.01, 0.1), (4.2, 0.04)))) for i, freq in enumerate(notes)])


def servo(low, high, length=0.16):
    tone = sine(glide(low, high, length), length) + 0.4 * sine(glide(low * 2.01, high * 2.01, length), length)
    return band(tone * np.hanning(len(tone)), None, 3000) * 0.4


def rollers(length=9.0):
    """Many small wheels under rubber: rumble, whirr, and the tick of single rollers."""
    t = seconds(length)
    rumble = band(noise(length), 45, 190) * 2.4
    whirr = band(noise(length), 500, 1500) * (0.55 + 0.25 * np.sin(2 * np.pi * 7.1 * t)) * 0.5
    hum = (sine(98, length) + 0.5 * sine(196.4, length) + 0.25 * sine(294, length)) * 0.05
    ticks = np.zeros(len(t))
    for start in np.arange(0, length - 0.1, 0.083):
        tick = click(2400 + random.uniform(-500, 500), 0.03) * random.uniform(0.03, 0.12)
        at = int((start + random.uniform(0, 0.02)) * RATE)
        ticks[at : at + len(tick)] += tick
    return seamless(room(rumble + whirr + hum + ticks, 0.4, 0.3))


def hall(length=16.0):
    """People in a big room, far away: voices without words, steps, a trolley."""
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
    t = seconds(length)
    air = band(noise(length), 60, 420) * 0.5 * (1 + 0.2 * np.sin(2 * np.pi * t / 7))
    hum = sine(100, length) * 0.018 + sine(200, length) * 0.01
    chirp = np.sin(2 * np.pi * 4300 * t) * (np.sin(2 * np.pi * 21 * t) > 0.2)
    chirp *= np.clip(np.sin(2 * np.pi * t / 1.75), 0, 1) ** 3 * 0.012
    return seamless(room(air + hum + chirp, 0.8, 0.4))


def jet(length=5.0):
    t = seconds(length) / length
    swell = np.sin(np.pi * t) ** 1.6
    whine = sine(glide(900, 620, length), length) * 0.05 + sine(glide(1370, 930, length), length) * 0.03
    roar = band(noise(length), 70, 900) * 1.4
    return room((roar + whine) * swell, 1.0, 0.3)


def whoosh(low, high, length, peak=0.4):
    """Air that something fast pushes aside: noise whose colour climbs and falls. `peak` is when it passes."""
    t = seconds(length) / length
    swell = np.where(t < peak, (t / peak) ** 2.2, ((1 - t) / (1 - peak)) ** 1.6)
    air = noise(length)
    dull, bright = band(air, low * 0.5, low * 1.6), band(air, high * 0.5, high * 1.5)
    return (dull * (1 - swell) + bright * swell * 1.2) * swell


def rail_hum(start, end, length):
    """Small wheels that sing on a steel rail."""
    freq = glide(start, end, length)
    tone = sine(freq, length) + 0.5 * sine(freq * 2.01, length) + 0.22 * sine(freq * 3.98, length)
    return tone * (1 + 0.25 * sine(31, length)) * 0.16


def cart_go():
    """The latch lets go, the hum climbs, and it is gone."""
    length = 1.1
    away = np.linspace(0, 1, int(length * RATE))
    hum = rail_hum(140, 430, length) * np.minimum(away / 0.12, 1.0) * (1 - away) ** 1.3
    return room(mix((0, thud(120, 0.14, 1500) * 0.5), (0.04, whoosh(420, 2100, length, 0.32) * 1.5), (0.04, hum * 1.4)), 0.5, 0.22)


def cart_stop():
    """Comes in from far away, brakes, and rests against rubber."""
    length = 0.75
    near = np.linspace(0, 1, int(length * RATE))
    hum = rail_hum(390, 120, length) * near**0.7 * np.minimum((1 - near) / 0.1, 1.0)
    return room(mix((0, whoosh(380, 1500, length, 0.55)), (0, hum * 1.3), (0.7, thud(95, 0.24, 700) * 0.8), (0.82, click(1700) * 0.3)), 0.5, 0.2)


def gate_called():
    """Two warm bars, a fourth apart, with a little breath: the gate is known now."""
    warm = ((1, 1.0), (2, 0.32), (3.01, 0.07), (0.5, 0.3))
    return room(mix((0, bell(587, 1.7, 0.42, warm)), (0.24, bell(784, 2.2, 0.62, warm))), 1.5, 0.45) * 0.6


def goods_lift():
    """An old engine takes the load, the chain ticks over the wheel, a brass bell at the top."""
    length = 1.2
    t = seconds(length)
    swell = np.minimum(t / 0.12, 1.0) * np.minimum((length - t) / 0.16, 1.0)
    engine = band(sine(glide(62, 88, length), length) + 0.6 * sine(glide(125, 178, length), length) + noise(length) * 0.5, 50, 520) * swell * 0.7
    links = [(0.1 + step * 0.105, click(1250 + 160 * (step % 2), 0.04) * 0.24) for step in range(10)]
    return room(mix((0, thud(85, 0.2, 480) * 0.7), (0.02, engine), *links, (1.2, thud(105, 0.2, 620) * 0.6), (1.27, bell(1245, 0.9, 0.16) * 0.22)), 0.5, 0.2) * 0.4


def cash_big():
    """The till, the drawer, and more coins than usual."""
    coins = [(0.24 + step * 0.05, bell(1568 * 2 ** (note / 12), 0.6, 0.09) * 0.24) for step, note in enumerate((0, 4, 7, 12, 7, 12, 16, 19))]
    return room(mix((0, thud(88, 0.26, 1300) * 0.8), (0.05, servo(260, 620, 0.12)), (0.14, bell(1047, 1.3, 0.3) * 0.5), (0.14, bell(1319, 1.3, 0.3) * 0.4), *coins, (0.68, bell(2093, 1.4, 0.34) * 0.28)), 0.9, 0.28)


def skip():
    """Time rushes on: a clock that ticks faster and faster, and the air behind it."""
    length = 1.3
    at, gap, ticks = 0.0, 0.17, []
    while at < length - 0.1:
        ticks.append((at, click(2100 + 900 * at, 0.03) * (0.22 + 0.2 * at)))
        at += gap
        gap = max(gap * 0.86, 0.028)
    climb = sine(glide(220, 880, length), length) + 0.4 * sine(glide(331, 1320, length), length)
    climb *= np.linspace(0, 1, len(climb)) ** 2 * np.minimum((length - seconds(length)) / 0.05, 1.0) * 0.12
    return room(mix((0, whoosh(500, 2600, length, 0.82)), (0, climb), *ticks, (length - 0.03, bell(1175, 0.9, 0.16) * 0.35)), 0.7, 0.25)


# Brought to full level; the game sets how loud they are.
STEADY = ("rollers", "hall", "night", "jet", "lounge")

EFFECTS = {
    # Interface.
    "ui_hover": lambda: click(3400, 0.03) * 0.35,
    "ui_click": lambda: mix((0, click(1900)), (0.012, thud(210, 0.08, 1500) * 0.4)),
    "ui_confirm": lambda: mix((0, bell(784, 0.5, 0.09)), (0.07, bell(1175, 0.7, 0.13))) * 0.5,
    "ui_back": lambda: mix((0, bell(784, 0.4, 0.07)), (0.07, bell(587, 0.5, 0.09))) * 0.45,
    "ui_error": lambda: mix((0, decay(band(sine(155, 0.16) + sine(164, 0.16), None, 900), 0.06)), (0.1, decay(sine(131, 0.2), 0.06))) * 0.8,
    "hint": lambda: room(mix((0, bell(1047, 0.8, 0.16)), (0.09, bell(1568, 1.0, 0.2))) * 0.35),
    "flap": lambda: mix((0, click(2600, 0.03)), (0.008, click(1300, 0.03) * 0.7)) * 0.5,
    # Building.
    "place": lambda: mix((0, thud(130, 0.16, 1100)), (0.03, click(2800) * 0.5)),
    "place_machine": lambda: mix((0, thud(80, 0.3, 700)), (0.05, servo(300, 520)), (0.17, click(2100) * 0.6)),
    "erase": lambda: mix((0, servo(620, 240, 0.14)), (0.1, thud(100, 0.2, 600) * 0.7)),
    "rule": lambda: mix((0, click(2300)), (0.05, bell(1319, 0.4, 0.07) * 0.35)),
    "stamp": lambda: room(mix((0, thud(70, 0.35, 500) * 1.3), (0, click(900, 0.08))), 0.5, 0.3),
    "money": lambda: mix(*[(i * 0.045, bell(1760 * 2 ** (i / 6), 0.35, 0.06) * 0.3) for i in range(4)]),
    # The machine at work.
    "read": lambda: decay(sine(1865, 0.09) + 0.3 * sine(3730, 0.09), 0.04, 0.004) * 0.4,
    "push": lambda: mix((0, servo(420, 300, 0.09)), (0.04, thud(120, 0.16, 800) * 0.8)),
    "scan": lambda: decay(band(sine(glide(240, 480, 0.5), 0.5) + noise(0.5) * 0.4, 200, 1600), 0.2, 0.05) * 0.5,
    "alarm": lambda: mix((0, decay(sine(988, 0.14), 0.08)), (0.16, decay(sine(740, 0.18), 0.09))) * 0.5,
    "lift": lambda: mix((0, servo(170, 340, 0.5) * 0.7), (0.5, thud(150, 0.12, 900) * 0.6)),
    "mishap": lambda: mix((0, thud(140, 0.2, 1900)), (0.04, band(decay(noise(0.22), 0.05), 1500, 6000) * 0.5), (0.16, decay(sine(glide(520, 300, 0.3), 0.3), 0.1) * 0.5)) * 0.8,
    "load": lambda: mix((0, thud(75, 0.22, 420)), (0.03, band(decay(noise(0.12), 0.03), 300, 1800) * 0.5)),
    "lost": lambda: mix((0, decay(sine(glide(392, 330, 0.24), 0.24), 0.1)), (0.2, decay(sine(glide(311, 247, 0.34), 0.34), 0.12))) * 0.45,
    # The airport.
    "gate_open": lambda: room(chime([659, 880]), 1.4, 0.5) * 0.7,
    "announce": lambda: room(chime([784, 659, 523], 0.22), 1.6, 0.6) * 0.75,
    "gate_close": lambda: room(chime([880, 659]), 1.4, 0.5) * 0.6,
    "last_call": lambda: room(chime([988, 988, 1319], 0.16, 0.25), 1.2, 0.4) * 0.5,
    "day_start": lambda: room(chime([523, 659, 784, 1047], 0.2), 1.6, 0.5) * 0.7,
    "day_end": lambda: room(chime([1047, 784, 659, 523], 0.26), 1.6, 0.5) * 0.6,
    "goal": lambda: room(chime([523, 659, 784, 1047, 1319, 1568], 0.14, 0.8), 2.0, 0.6) * 0.7,
    "jet": jet,
    # Loops.
    "rollers": rollers,
    "hall": hall,
    "night": night,
    # The big machines, and what came with them. Last, so that the noise in all others stays as it was.
    "cart_go": cart_go,
    "cart_stop": cart_stop,
    "tower_in": lambda: mix((0, servo(240, 430, 0.26) * 0.8), (0.24, thud(135, 0.12, 1000) * 0.45), (0.27, click(1500) * 0.3)),
    "tower_out": lambda: mix((0, click(1700) * 0.3), (0.03, servo(430, 230, 0.26) * 0.8), (0.27, thud(115, 0.14, 850) * 0.5)),
    "goods_lift": goods_lift,
    "gate_called": gate_called,
    "cash_big": cash_big,
    "skip": skip,
    "spark": lambda: room(mix((0, thud(62, 0.5, 260)), (0.05, band(decay(noise(0.9), 0.16), 900, 7000) * 0.35)), 1.8, 0.5),
}


def write(name, sound, level=0.72):
    sound = np.asarray(sound)
    peak = np.max(np.abs(sound))
    if peak > level or name in STEADY:
        sound = sound * level / peak
    TARGET.mkdir(parents=True, exist_ok=True)
    with soundfile.SoundFile(TARGET / f"{name}.ogg", "w", RATE, 1 if sound.ndim == 1 else 2, "VORBIS") as file:
        # libsndfile crashes on one big vorbis write.
        for start in range(0, len(sound), RATE):
            file.write(sound[start : start + RATE])


if __name__ == "__main__":
    for effect, make in EFFECTS.items():
        write(effect, make())
    print(f"{len(EFFECTS)} sounds in {TARGET}")
