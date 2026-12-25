"""Twenty-four announcements in no language at all, out of the loudspeakers of eight halls.

    python art/audio/announcements.py

What they say stands in the captions (locale/strings.csv, ANNOUNCE_...). The syllables only follow its rhythm. The gong
before a sentence is rung by the game, in the key of the music.
"""

import json
from pathlib import Path

import numpy as np
from measure import loudness, true_peak
from ogg import MUSIC, write
from studio import RATE, room, to_lufs
from voice import Speaker, speak, tannoy

LENGTHS = Path(__file__).resolve().parents[2] / "content" / "announcements.json"
SPEAKERS = {
    "alto": Speaker(196, 1.0, 1.0, 0.035),
    "tenor": Speaker(122, 1.15, 1.06, 0.045),
    "elder": Speaker(158, 1.07, 1.14, 0.06),
}
# Who speaks at which airport, in what hall, and how far away the loudspeakers hang.
HALLS = {
    "puddleton": ("elder", {"seconds": 0.9, "seed": 25, "early": 0.01, "dark": 0.5}, 0.3),
    "alpine_halt": ("alto", {"seconds": 1.4, "seed": 35, "early": 0.014, "dark": 0.55}, 0.35),
    "costa_mirage": ("alto", {"seconds": 1.6, "seed": 5, "early": 0.02, "dark": 0.6}, 0.4),
    "old_harbour": ("tenor", {"seconds": 1.6, "seed": 45, "early": 0.02, "dark": 0.5}, 0.4),
    "fogmoor": ("elder", {"seconds": 2.0, "seed": 55, "early": 0.02, "dark": 0.75}, 0.5),
    "dune_gate": ("tenor", {"seconds": 2.2, "seed": 65, "early": 0.032, "dark": 0.5}, 0.45),
    "aurora_north": ("alto", {"seconds": 3.0, "seed": 6, "early": 0.03, "dark": 0.65}, 0.45),
    "meridian": ("tenor", {"seconds": 2.8, "seed": 85, "early": 0.03, "dark": 0.6}, 0.5),
}
SENTENCES = {
    "puddleton": {
        "last_call": "vO-la mi-rE-ta . dE-lo bA-ni-ko . tU-ra sO-lE-na",
        "gate_change": "dI-na ka-lO-me . so vE-ri tA-no",
        "trouble": "ho-lA-mi . nE-ku tI-ra dO-la . sE-na mU-re",
    },
    "alpine_halt": {
        "last_call": "lA-ri vO-me . ta-nE-lo hU-ra . fI-ne sO-ka",
        "gate_change": "mE-no sa-lI-ta . rO-ve dU-ni",
        "trouble": "nO-ra ti-mE-lo . kA-vi sU-ne lO-ma",
    },
    "costa_mirage": {
        "last_call": "sO-la ma-rI-na . pE-do kA-li-to . bO-na vE-la",
        "gate_change": "tA-lo re-mI-so . nU-va lE-ra dI-ko",
        "trouble": "o-lE-na . mA-ro sU-ti pE-la . dO-ri nA",
    },
    "old_harbour": {
        "last_call": "gO-ran mE-da . tU-lo ha-rI-vo . lE-sa nO-re",
        "gate_change": "bA-ro nI-lu . sE-vo dA-ma tO-ri",
        "trouble": "hE-ro lU-na . mO-ta ge-rA-vi . sO-du",
    },
    "fogmoor": {
        "last_call": "mU-lo hE-na . wO-ri sa-mE-lu . nI-ro vA-le",
        "gate_change": "lO-we mi-nA-ru . tE-li hO-sa . mU-na",
        "trouble": "vU-ra mO-ne . lI-sa we-lO-ru . nA-mo hE",
    },
    "dune_gate": {
        "last_call": "ha-lI-ma sO-re . dU-na ti-rA-ke . bE-lo nU-ra",
        "gate_change": "sA-ri mo-dE-la . kU-ne tA-ro",
        "trouble": "ta-mO-ra . lE-ni sU-ka hA-lo . rI-ma dE-no",
    },
    "aurora_north": {
        "last_call": "I-la sU-me nO-ra . tE-vi lu-mA-ne . hO-li sE-a",
        "gate_change": "nI-ve ha-lO-sa . mE-ri tU-lo",
        "trouble": "sO-li nE-ma . vA-ru li-sE-no . tU-ma lA-i",
    },
    "meridian": {
        "last_call": "dO-re ma-nI-la . sE-to vA-lu-me . rO-ka tI-ne . lA-so",
        "gate_change": "mO-na ti-lE-ro . sA-vu kI-de . nO-ra lE-ma",
        "trouble": "a-tE-no . lU-ri sO-ma dE-va . kI-no ra-lU-se",
    },
}
# Loudness of a sentence by itself, and how long the hall rings after it.
LUFS, TAIL, PEAK = -21.0, 1.6, 0.9


def make(airport, kind):
    who, hall, distance = HALLS[airport]
    seed = sum(map(ord, airport + kind))
    said = tannoy(speak(SENTENCES[airport][kind], SPEAKERS[who], seed), room(**hall), distance, TAIL)
    said = to_lufs(said, LUFS)
    fade = int(0.5 * RATE)
    said[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 2
    return said * min(1.0, PEAK / np.abs(said).max())


def main():
    lengths = {}
    for airport, sentences in SENTENCES.items():
        lengths[airport] = {}
        for kind in sentences:
            said = make(airport, kind)
            write(f"announcements/{airport}_{kind}", said, MUSIC)
            lengths[airport][kind] = round(len(said) / RATE, 2)
            print(f"  {airport:14} {kind:12} {lengths[airport][kind]} s, {loudness(said, RATE):.1f} LUFS, peak {true_peak(said):.1f}")
    LENGTHS.write_bytes((json.dumps(lengths, indent=2) + "\n").encode("utf-8"))


if __name__ == "__main__":
    main()
