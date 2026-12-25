"""Plays the nights: a ground that loops, hardly there, and single phrases that the game sets over it.

    python art/audio/nights.py [airport ...]

The ground is a piece like any other, with one layer and a chart. The chart also says in which bar of the eight each
phrase may begin and how long it is.
"""

import sys
from dataclasses import replace

import numpy as np
import theory
from band import Band, Chair, Part, Singer, Song, mixed
from colours import AIR, BASS, BOWED, BUTTONS, DARK_NYLON, FM, HARP, NYLON, PIANO, PIPE, REEDS, THUMBS, VIBES, ZITHER
from measure import loudness
from mixdown import Piece, finish, write_chart
from night_songs import NIGHTS
from ogg import MUSIC, SHORT, write, write_layers
from pads import FELT, FROST
from players import Bass, Comp, Pad, Wheel
from studio import RATE, gain

# Loudness of the ground, and of a phrase while it sounds.
GROUND, PHRASE = -34.0, -25.5
# A phrase rings on after its last note, and then come so many samples of nothing.
RINGS, REST = 3.5, 2205
# The first samples come up from nothing.
EDGE = 220
# The chords come twice in a round, played a little differently.
TURNS = 2

VOICES = {
    "piano": (Singer("piano", velocity=1, legato=0.4, release=0.6, late=0.02), PIANO),
    "harmonica": (Singer("harmonica", legato=0.05, release=0.2, grace=0.15, late=0.03), REEDS),
    "guitar": (Singer("guitar", legato=0.4, release=0.3, grace=0.15, late=0.02), DARK_NYLON),
    "accordion": (Singer("accordion", legato=0.04, release=0.2, grace=0.12, late=0.03), BUTTONS),
    "recorder": (Singer("recorder", legato=0.05, release=0.25, grace=0.15, late=0.03), PIPE),
    "psaltery": (Singer("psaltery", legato=0.8, release=0.8, late=0.02), ZITHER),
    "psaltery_bowed": (Singer("psaltery_bowed", legato=0.2, release=0.6, late=0.04), BOWED),
    "glock": (Singer("glock", velocity=1, legato=1, release=0.9, late=0.02), ZITHER),
    "vibes": (Singer("vibes", velocity=1, legato=0.5, release=0.9, late=0.02), VIBES),
    "glass": (Singer("glass", legato=0.4, release=1, late=0.04), AIR),
    "chimes": (Singer("chimes", legato=1, release=1.2, late=0.02), VIBES),
    "kalimba": (Singer("kalimba", legato=1, release=0.4, late=0.02), THUMBS),
    "harp": (Singer("harp", legato=1, release=0.8, late=0.02), HARP),
}
ROLLS = [((0, 3.8, -1, "up"),), ((0, 1.8, -3, "low"), (1.5, 2.3, -1, "top")), ((1, 2.8, -2, "up"),)]
SHORT_ROLLS = [((0, 2.8, -1, "up"),), ((0, 2.8, -3, "low"), (1, 1.9, -1, "top"))]
BROKEN = ["0 . . 2 . . 4 .", ". 1 . . 3 . . .", "0 . 2 . . . . 3", ". . 2 . . 4 . ."]
SHORT_BROKEN = ["0 . 2 . . .", ". . 1 . 3 .", "0 . . 4 . ."]
COLOURS = {"piano": PIANO, "guitar": NYLON, "fm_piano": FM, "harp": HARP, "psaltery": ZITHER}


def second(night):
    """Who breaks the silence of the ground now and then."""
    instrument = night.ground[1]
    if instrument in ("harp", "psaltery"):
        return Wheel(instrument, (52, 76), SHORT_BROKEN if night.beats == 3 else BROKEN, 3, 0.25, release=0.8)
    return Comp(instrument, (48, 69), SHORT_ROLLS if night.beats == 3 else ROLLS, 0.03, release=0.6, velocity=1)


def song(name):
    night = NIGHTS[name]
    count = len(theory.chords(night.chords))
    partials = FROST if night.ground[0] == "frost" else FELT
    chairs = {
        "pad": Chair(-31, Pad("", (53, 74), (0, 1, 3), partials=partials, early=0.8), 0, -5, 1, AIR),
        "hands": Chair(-32, second(night), -0.2, -8, 0.9, COLOURS[night.ground[1]]),
        "bass": Chair(-34, Bass("bass", 28, [((0, night.beats - 0.3, 1, 0),)]), 0, -16, 0.15, BASS),
    }
    steps = 4
    mask = "".join("x" if step % steps == 0 else "." for step in range(night.beats * steps))
    # Every other time the bass stays silent.
    parts = [Part(night.chords, out=("bass",) if turn % 2 == 0 else ()) for turn in range(TURNS)]
    return Song(
        piece=Piece(f"night_{name}", night.title, night.tempo, night.beats, steps, (mask,) * 3, night.gong),
        scale=night.scale,
        chairs=chairs,
        singers={},
        layers={"calm": tuple(chairs)},
        parts=parts,
        room=night.room,
        lufs=GROUND,
        fall=5.8,
    ), count


def phrase(whole, night, number):
    """One phrase alone in the hall, as long as it rings."""
    bar, who, text = night.phrases[number]
    notes = theory.tune(text, night.beats)
    singer, colour = VOICES[who]
    band = Band(replace(whole, once=1), 100 + number)
    band.score.track(who, send=-7, narrow=0.7)
    band.song.singers[who] = singer
    band.sing(who, singer, 0, Part(""), notes)
    last_bar, beat, length, _ = notes[-1]
    seconds = (last_bar * night.beats + beat + length) * band.score.beat + RINGS
    chairs = dict.fromkeys(band.score.tracks, 0.0)
    sound = finish(band.score, chairs, {who: colour}, night.room, PHRASE, seconds, 2.0)
    sound = np.concatenate([sound * gain(PHRASE - loudness(sound, RATE)), np.zeros((REST, 2))])
    sound[:EDGE] *= np.linspace(0, 1, EDGE)[:, None]
    return sound, [bar, round(len(sound) / RATE, 2)]


def make(name):
    # The ground is so soft that a coarse ogg would leave a step where it loops.
    night = NIGHTS[name]
    whole, count = song(name)
    write_layers(whole.piece.name, mixed(whole), SHORT)
    entries = []
    for number in range(len(night.phrases)):
        sound, entry = phrase(whole, night, number)
        write(f"music/{whole.piece.name}_{number + 1}", np.clip(sound, -1, 1), MUSIC)
        entries.append(entry)
    chart = [(bar.chord.name, bar.chord.bass, list(bar.chord.machine)) for bar in whole.bars]
    write_chart(whole.piece, whole.layers, chart, {"phrase_bars": count, "phrases": entries})


def main(wanted):
    for name in wanted or NIGHTS:
        make(name)
        print(f"  night_{name}", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
