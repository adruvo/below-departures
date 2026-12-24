"""The won goal: the tune of the game, 6 5 2 and at last the 1, with the whole band. Nine seconds in D.

    python art/audio/goal.py

Every gate asks with the first three of these tones; here they are answered.
"""

from mixdown import finish
from strokes import keep, write_bank
from studio import Score, bell_eq, eq, hit, tone

TEMPO, BEATS, BARS, SECONDS = 126, 4, 4, 9.0
QUESTION = ((0, 71), (1.5, 69), (2, 76))
RISE = ((0.5, 78), (1.5, 81), (2, 86))
# Two notes of the bass and the voicing of the guitar for each bar; the last one rings.
CHORDS = (((43, 50), (59, 62, 66, 69)), ((45, 45), (61, 64, 67, 71)), ((38, 45), (62, 66, 69, 76)))
LAST = 2
RUN = (62, 66, 69, 74, 78, 81, 86, 90)
LEVELS = {
    "tubular": -9,
    "vibes": -5,
    "marimba": -6,
    "guitar": -4,
    "bass": -5,
    "drums": -7,
    "glitter": -8,
}
COLOURS = {
    "tubular": lambda sound: eq(sound, 200),
    "guitar": lambda sound: bell_eq(eq(sound, 90), 4000, 5, 0.6),
}
ROOM = {"seconds": 2.2, "seed": 9, "early": 0.02, "dark": 0.62}
LUFS = -19


def compose(seed=3):
    score = Score(TEMPO, BEATS, BARS, seed, tail=5)
    dice, beat = score.dice, score.beat
    tubular = score.track("tubular", send=-7)
    vibes = score.track("vibes", pan=0.1, send=-9)
    marimba = score.track("marimba", pan=0.3, send=-12)
    guitar = score.track("guitar", pan=-0.3, send=-13)
    bass = score.track("bass", send=-24, narrow=0.2)
    drums = score.track("drums", send=-12)
    glitter = score.track("glitter", send=-6, narrow=1)
    for at, note in QUESTION:
        tubular.add(score.at(0, at, 0.004), tone("tubular", note, 3, dice, release=0.8), 0)
        vibes.add(score.at(0, at, 0.004), tone("vibes", note, 1.4 * beat, dice), -4)
    for at, note in RISE:
        vibes.add(score.at(1, at, 0.004), tone("vibes_hard", note, 1.2 * beat, dice), 0)
        marimba.add(score.at(1, at, 0.004), tone("marimba", note, 0.5, dice), 0)
    for note, level in ((74, -1), (81, -1), (86, 1)):
        vibes.add(score.at(LAST, 0, 0.008), tone("vibes", note, 3.6, dice, release=1), level)
    tubular.add(score.at(LAST, 0), tone("tubular", 74, 4, dice, release=1), 1)
    for bar, (lows, voicing) in enumerate(CHORDS):
        rings = bar == LAST
        for at in (0,) if rings else (0, 1.5, 3):
            for string, note in enumerate(voicing):
                start = score.at(bar, at, 0.004) + string * (0.03 if rings else 0.008)
                guitar.add(start, tone("guitar", note, (6 if rings else 1.2) * beat, dice), -3)
        for at, note in ((0, lows[0]),) if rings else ((0, lows[0]), (2, lows[1])):
            start = score.at(bar, at, 0.004)
            bass.add(start, tone("bass", note, (6 if rings else 1.8) * beat, dice, velocity=3), 0)
        for eighth in range(0 if rings else 8):
            shaker = "shaker_b" if eighth % 2 else "shaker_a"
            conga = "conga" if eighth in (3, 6, 7) else "conga_mute"
            drums.add(score.at(bar, eighth / 2, 0.004), hit(shaker, dice), -12 + bar * 3)
            drums.add(score.at(bar, eighth / 2, 0.004), hit(conga, dice), -8 + bar * 2)
    for step in range(6):
        drums.add(score.at(1, 2.5 + step / 4, 0.004), hit("quinto", dice, pitch=step * 0.7), -9 + step * 1.3)
    drums.add(score.at(LAST, 0), hit("bassdrum", dice), 1)
    drums.add(score.at(LAST, 0), hit("ride", dice), -4)
    glitter.add(score.at(LAST, 0), hit("marktree", dice), -10)
    for step, note in enumerate(RUN):
        marimba.add(score.at(LAST, 0.5 + step / 4, 0.005), tone("marimba", note, 0.5, dice), -6 + step * 0.4)
    return score


def main():
    sound = finish(compose(), LEVELS, COLOURS, ROOM, LUFS, SECONDS)
    write_bank("feast", {"goal": keep("feast", "goal", [sound])})


if __name__ == "__main__":
    main()
