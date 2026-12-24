"""The won goal, one for each airport: the tune of the game, 6 5 2 and at last the 1, with the band of the place.
Nine seconds in the key of its music.

    python art/audio/goal.py

Every gate asks with the first three of these tones; here they are answered.
"""

from collections import namedtuple

from colours import BUTTONS, HARP, MALLETS, NYLON, PIANO, PIPE, STEEL, THUMBS, VIBES, ZITHER, cut
from mixdown import finish
from strokes import keep, write_bank
from studio import Score, hit, tone

BEATS, BARS, SECONDS = 4, 4, 9.0
# Everything is written in D and moved by `shift` half tones. `voice` asks and answers, `strum` holds the chords, `run`
# goes up at the end, `drums` are a soft stroke, a loud one and the one that rolls into the last bar.
Feast = namedtuple("Feast", "shift tempo voice strum run drums room")
SMALL = {"seconds": 1.3, "seed": 24, "early": 0.012, "dark": 0.55}
WOODEN = {"seconds": 1.8, "seed": 34, "early": 0.015, "dark": 0.55}
OPEN = {"seconds": 2.2, "seed": 9, "early": 0.02, "dark": 0.62}
LARGE = {"seconds": 2.8, "seed": 84, "early": 0.03, "dark": 0.6}
FEASTS = {
    "puddleton": Feast(3, 112, "piano", "strumstick", "piano", ("wood_low", "wood", "cajon_mid"), SMALL),
    "alpine_halt": Feast(-7, 108, "psaltery", "guitar", "glock", ("wood_low", "sleigh", "cajon_mid"), WOODEN),
    "costa_mirage": Feast(0, 126, "vibes", "guitar", "marimba", ("conga_mute", "conga", "quinto"), OPEN),
    "old_harbour": Feast(-2, 118, "accordion", "guitar", "piano", ("cajon_low", "cajon_slap", "cajon_mid"), WOODEN),
    "fogmoor": Feast(1, 104, "vibes", "fm_piano", "vibes_hard", ("brush", "brush", "cajon_mid"), OPEN),
    "dune_gate": Feast(0, 118, "kalimba", "guitar", "harp", ("darbuka_high", "darbuka_low", "darbuka_snap"), OPEN),
    "aurora_north": Feast(0, 100, "chimes", "harp", "glock", ("frame_small", "frame_low", "frame_small"), LARGE),
    "meridian": Feast(0, 122, "vibes", "guitar", "marimba", ("cajon_mid", "conga", "quinto"), LARGE),
}
QUESTION = ((0, 71), (1.5, 69), (2, 76))
RISE = ((0.5, 78), (1.5, 81), (2, 86))
# Two notes of the bass and the voicing of the strum for each bar; the last one rings.
CHORDS = (((43, 50), (59, 62, 66, 69)), ((45, 45), (61, 64, 67, 71)), ((38, 45), (62, 66, 69, 76)))
LAST = 2
RUN = (62, 66, 69, 74, 78, 81, 86, 90)
LEVELS = {"gong": -9, "voice": -5, "run": -6, "strum": -4, "bass": -5, "drums": -7, "glitter": -8}
COLOURS = {
    "accordion": BUTTONS,
    "chimes": VIBES,
    "fm_piano": PIANO,
    "glock": cut(400),
    "guitar": NYLON,
    "harp": HARP,
    "kalimba": THUMBS,
    "marimba": MALLETS,
    "piano": PIANO,
    "psaltery": ZITHER,
    "recorder": PIPE,
    "strumstick": STEEL,
    "vibes": VIBES,
    "vibes_hard": VIBES,
}
LUFS = -19


def _melody(score, feast, shift):
    gong = score.track("gong", send=-7)
    voice = score.track("voice", pan=0.1, send=-9)
    run = score.track("run", pan=0.3, send=-12)
    dice, beat = score.dice, score.beat
    for at, note in QUESTION:
        gong.add(score.at(0, at, 0.004), tone("tubular", note + shift, 3, dice, release=0.8), 0)
        voice.add(score.at(0, at, 0.004), tone(feast.voice, note + shift, 1.4 * beat, dice), -4)
    for at, note in RISE:
        voice.add(score.at(1, at, 0.004), tone(feast.voice, note + shift, 1.2 * beat, dice), 0)
        run.add(score.at(1, at, 0.004), tone(feast.run, note + shift, 0.5, dice), 0)
    for note, level in ((74, -1), (81, -1), (86, 1)):
        voice.add(score.at(LAST, 0, 0.008), tone(feast.voice, note + shift, 3.6, dice, release=1), level)
    gong.add(score.at(LAST, 0), tone("tubular", 74 + shift, 4, dice, release=1), 1)
    for step, note in enumerate(RUN):
        run.add(score.at(LAST, 0.5 + step / 4, 0.005), tone(feast.run, note + shift, 0.5, dice), -6 + step * 0.4)


def _band(score, feast, shift):
    strum = score.track("strum", pan=-0.3, send=-13)
    bass = score.track("bass", send=-24, narrow=0.2)
    drums = score.track("drums", send=-12)
    glitter = score.track("glitter", send=-6, narrow=1)
    dice, beat = score.dice, score.beat
    soft, loud, roll = feast.drums
    # A bass has no string below its low E.
    down = shift if 38 + shift >= 31 else shift + 12
    for bar, (lows, voicing) in enumerate(CHORDS):
        rings = bar == LAST
        for at in (0,) if rings else (0, 1.5, 3):
            for string, note in enumerate(voicing):
                start = score.at(bar, at, 0.004) + string * (0.03 if rings else 0.008)
                strum.add(start, tone(feast.strum, note + shift, (6 if rings else 1.2) * beat, dice), -3)
        for at, note in ((0, lows[0]),) if rings else ((0, lows[0]), (2, lows[1])):
            start = score.at(bar, at, 0.004)
            bass.add(start, tone("bass", note + down, (6 if rings else 1.8) * beat, dice, velocity=3), 0)
        for eighth in range(0 if rings else 8):
            shaker = "shaker_b" if eighth % 2 else "shaker_a"
            drums.add(score.at(bar, eighth / 2, 0.004), hit(shaker, dice), -12 + bar * 3)
            drums.add(score.at(bar, eighth / 2, 0.004), hit(loud if eighth in (3, 6, 7) else soft, dice), -8 + bar * 2)
    for step in range(6):
        drums.add(score.at(1, 2.5 + step / 4, 0.004), hit(roll, dice, pitch=step * 0.7), -9 + step * 1.3)
    drums.add(score.at(LAST, 0), hit("bassdrum", dice), 1)
    drums.add(score.at(LAST, 0), hit("ride", dice), -7)
    glitter.add(score.at(LAST, 0), hit("marktree", dice), -10)


def compose(feast, seed=3):
    score = Score(feast.tempo, BEATS, BARS, seed, tail=5, is_loop=False)
    _melody(score, feast, feast.shift)
    _band(score, feast, feast.shift)
    colours = {role: COLOURS[getattr(feast, role)] for role in ("voice", "strum", "run")}
    return finish(score, LEVELS, {**colours, "gong": cut(200)}, feast.room, LUFS, SECONDS)


def main():
    entries = {}
    for name, feast in FEASTS.items():
        entries[f"goal_{name}"] = keep("feast", f"goal_{name}", [compose(feast)])
        print(f"  goal_{name}", flush=True)
    write_bank("feast", entries)


if __name__ == "__main__":
    main()
