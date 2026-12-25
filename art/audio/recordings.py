"""Which recordings of the free libraries become the instruments of the game, see LICENCES.md.

`fetch.py` downloads exactly these files, `kit.py` cuts them.
"""

import fnmatch
import re
from collections import namedtuple

# The state of each library that was checked and used. The first word is the folder on disk.
LIBRARIES = {
    "VCSL": ("sgossner/VCSL", "c1ea7bcc3c7309650ab0da9d15c9cd1fbc4a4c7e"),
    "karoryfer.meatbass": ("sfzinstruments/karoryfer.meatbass", "ac9e859564bda286ab5ec672d00ff1aa2fef2895"),
    "karoryfer.swirly-drums": ("sfzinstruments/karoryfer.swirly-drums", "c40dafe0011cb2e54c0c220ff0fa308a11fc60f5"),
    "spanish-classical-guitar": ("freepats/spanish-classical-guitar", "6f4eb1b092acc88f5448cea1a0001bd07b971af8"),
    "upright-piano-KW": ("freepats/upright-piano-KW", "570f6c60ed2eff67accad3b85d5b452e57a3ad28"),
    "button-accordion-HN": ("freepats/button-accordion-HN", "d70d16456fd99305d1c24c612b205ab38846eb0f"),
}

STRUCK = "VCSL/Idiophones/Struck Idiophones/"
SKINS = "VCSL/Membranophones/Struck Membranophones/"
SWIRLY = "karoryfer.swirly-drums/Samples/"

# `name` finds the note and the velocity in the name of a file, `octaves` corrects the written note,
# `seconds` is how much of it is kept, `lowest` the first note that is needed.
Pitched = namedtuple("Pitched", "files name octaves seconds lowest", defaults=(0,))
Drum = namedtuple("Drum", "files seconds")

PITCHED = {
    "vibes": Pitched(STRUCK + "Vibraphone/Soft Mallets/*.wav", r"soft_([A-G]#?\d)_v(\d)", 1, 6.0),
    "vibes_hard": Pitched(STRUCK + "Vibraphone/Hard Mallets/*_v2_*.wav", r"hard_([A-G]#?\d)_v(\d)", 1, 5.0),
    "vibes_bowed": Pitched(STRUCK + "Vibraphone/Bowed/*.wav", r"bowed_([A-G]#?\d)()", 1, 11.0),
    "marimba": Pitched(STRUCK + "Marimba/*.wav", r"_([A-G]#?\d)_(soft|med|loud)", 1, 2.2),
    "glock": Pitched(STRUCK + "Glockenspiel/glock_[sm]*.wav", r"glock_(soft|medium)_([A-G]#?\d)", 1, 3.5),
    "chimes": Pitched(STRUCK + "Hand Chimes/*.wav", r"sus_([A-G]#?\d)()", 1, 7.0),
    "tubular": Pitched(STRUCK + "Tubular Bells 2/*_v2_*.wav", r"hit_([A-G]#?\d)()", 1, 6.0),
    "glass": Pitched(
        "VCSL/Idiophones/Friction Idiophones/Wine Glasses/Sustains/*/*.wav", r"_([A-G]#?\d)_(Slow|Fast)", 1, 11.0
    ),
    "harp": Pitched("VCSL/Chordophones/Composite Chordophones/Concert Harp/*_[mp]*.wav", r"Harp_([A-G]#?\d)()", 0, 6.0),
    "bass": Pitched("karoryfer.meatbass/Samples/pizz/*_vl[23]_rr[12].wav", r"^([a-g]b?\d)_vl(\d)", 0, 3.0, 28),
    "guitar": Pitched("spanish-classical-guitar/samples/*.flac", r"^([A-G]#?\d)()", 0, 4.0, 40),
    "piano": Pitched("upright-piano-KW/samples/*vL.flac", r"^([A-G]#?\d)v()", 0, 6.0),
    "accordion": Pitched("button-accordion-HN/Button Accordion HN *.flac", r"HN ([A-G]#?\d)()", -1, 6.0),
    "harmonica": Pitched(
        "VCSL/Aerophones/Free Aerophones/Harmonica-Hohner-Super64/Sustains/*_Normal*.wav", r"_([A-G]#?\d)()", 1, 6.0
    ),
    "recorder": Pitched(
        "VCSL/Aerophones/Edge-blown Aerophones/Baroque Tenor Recorder/SusVib/*.wav", r"_([A-G]#?\d)()", 1, 6.0
    ),
    "psaltery": Pitched(
        "VCSL/Chordophones/Zithers/Psaltery, Bowed and Plucked/Pluck/*.wav", r"_([A-G]#?\d)()", 1, 5.0
    ),
    "psaltery_bowed": Pitched(
        "VCSL/Chordophones/Zithers/Psaltery, Bowed and Plucked/LongBow/*.wav", r"_([A-G]#?\d)()", 1, 8.0
    ),
    "strumstick": Pitched(
        "VCSL/Chordophones/Composite Chordophones/Strumstick/Finger/*_vl[12]_*.wav", r"_([A-G]#?\d)_vl(\d)", 1, 3.0
    ),
    "kalimba": Pitched(
        "VCSL/Idiophones/Plucked Idiophones/Kalimba, Tanzania/*.wav", r"Main_([A-G]#?\d)()", 1, 2.5, 58
    ),
    "balafon": Pitched(STRUCK + "Balafon/Soft Mallet/*_vl[12]_*.wav", r"_([A-G]#?\d)_vl(\d)", 1, 1.2),
    "fm_piano": Pitched("VCSL/Electrophones/TX81Z/FM Piano/*_vl[12].wav", r"_([A-G]#?\d)_vl(\d)", 0, 6.0),
    "slit": Pitched(STRUCK + "Slit Drum/*.wav", r"LogDrum(Hi|Lo)_MedM_v(\d)", 0, 1.2),
}

# How many cents a recording is too high, where it cannot be measured: every key of the accordion sounds two reeds
# that beat. These are the numbers of the library.
KNOWN_CENTS = {
    "accordion": {
        47: 34, 50: 38, 54: 23, 55: 30, 57: 32, 59: 19, 60: 28, 62: 26, 64: 30, 66: 26, 67: 29, 69: 20, 71: 7, 72: 26,
        74: 16, 76: 22, 79: 10,
    }
}

# At most this many takes of a drum are kept.
MOST_TAKES = 8
DRUMS = {
    "shaker_a": Drum(STRUCK + "Shaker, Small/*HighFaster_Down*.wav", 0.2),
    "shaker_b": Drum(STRUCK + "Shaker, Small/*HighFaster_Up*.wav", 0.2),
    "shaker_soft": Drum(STRUCK + "Shaker, Small/*LowFaster*.wav", 0.2),
    "claves_soft": Drum(STRUCK + "Claves/Legacy/claves_[mp][pf]*.wav", 0.4),
    "wood": Drum(STRUCK + "Woodblock/wood_click_[fp]*_rr*.wav", 0.35),
    "wood_low": Drum(STRUCK + "Woodblock/wood_click3*.wav", 0.4),
    "cajon_low": Drum(STRUCK + "Cajon/Cajon_hit1_mp*.wav", 0.7),
    "cajon_mid": Drum(STRUCK + "Cajon/Cajon_hit2_[mp]p*.wav", 0.6),
    "cajon_slap": Drum(STRUCK + "Cajon/Cajon_hit3_[mp]*.wav", 0.5),
    "ratchet": Drum(STRUCK + "Ratchet/Ratchet[12]_Crank*.wav", 1.4),
    "ratchet_slow": Drum(STRUCK + "Ratchet/Ratchet[12]_Slow*.wav", 6.0),
    "brake": Drum(STRUCK + "Brake Drum/BrakeDrum[12]_*Yarn*.wav", 1.2),
    "brake_susp": Drum(STRUCK + "Brake Drum/BrakeDrum[12]_Susp*.wav", 2.4),
    "slap": Drum(STRUCK + "Slapstick/slapstick_quiet*.wav", 0.3),
    "slap_loud": Drum(STRUCK + "Slapstick/slapstick_rr*.wav", 0.5),
    "marktree": Drum(STRUCK + "Mark Trees/Legacy/*.wav", 5.0),
    "frame_low": Drum(SKINS + "Frame Drum/HDrumL_HitMuted*.wav", 1.2),
    "frame_small": Drum(SKINS + "Frame Drum/HDrumS_HitMuted_v3*.wav", 0.8),
    "bassdrum": Drum(SKINS + "Bass Drum 1/*_v[235]_*.wav", 1.6),
    "conga": Drum(SKINS + "Conga/Conga_HitN_v[23]*.wav", 0.7),
    "conga_mute": Drum(SKINS + "Conga/Conga_HitFM_v2*.wav", 0.4),
    "quinto": Drum(SKINS + "Conga/Quinto_HitN_v[23]*.wav", 0.6),
    "tumba": Drum(SKINS + "Conga/Tumba_HitN_v[34]*.wav", 0.7),
    "darbuka_low": Drum(SKINS + "Darbuka/Darbuka_1_*.wav", 0.7),
    "darbuka_high": Drum(SKINS + "Darbuka/Darbuka_3_*.wav", 0.5),
    "darbuka_snap": Drum(SKINS + "Darbuka/Darbuka_5_*.wav", 0.4),
    "bongo_high": Drum(SKINS + "Bongos/BongoH_Hit1_v[12]*.wav", 0.4),
    "bongo_low": Drum(SKINS + "Bongos/BongoL_Hit1_v[12]*.wav", 0.5),
    "cabasa": Drum(STRUCK + "Cabasa/*_Hit_*.wav", 0.3),
    "cabasa_rub": Drum(STRUCK + "Cabasa/*_Rub_*.wav", 0.4),
    "tambourine": Drum(STRUCK + "Tambourine 1/*_Hit_*.wav", 0.6),
    "tambourine_shake": Drum(STRUCK + "Tambourine 1/*_Shake_*.wav", 0.5),
    "sleigh": Drum(STRUCK + "Sleigh Bells/Sleighbells_Hit*.wav", 0.8),
    "cowbell": Drum(STRUCK + "Cowbells/Cowbell[12]_Normal_v2*.wav", 1.0),
    "triangle": Drum(STRUCK + "Triangles/Triangle1_Hit_v1*.wav", 3.0),
    "triangle_muted": Drum(STRUCK + "Triangles/Triangle1_HitFM_v1*.wav", 0.3),
    "finger_cymbal": Drum(STRUCK + "Finger Cymbals/*.wav", 3.0),
    "cymbal_swell": Drum(STRUCK + "Suspended Cymbal 1/susCymb1_cresc_[24]s.wav", 6.0),
    "stir": Drum(SWIRLY + "snare_stir/stir_dl[12]_rr*.wav", 8.0),
    "brush": Drum(SWIRLY + "snare_main/snare_hit_vl[3456]_rr*_top.wav", 0.7),
    "ride": Drum(SWIRLY + "ride/ride_vl[345]_rr*.wav", 3.5),
    "hat_foot": Drum(SWIRLY + "hat_foot/hh_foot_vl[34]_rr*.wav", 0.35),
    "kick": Drum(SWIRLY + "marching_kick/*vl[34]_rr*_reso.wav", 0.7),
}

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
VELOCITIES = {"": 2, "soft": 1, "med": 2, "medium": 2, "loud": 3, "Slow": 1, "Fast": 2}
# The two tongues of the slit drum have no written note.
TONGUES = {"Hi": 51, "Lo": 45}


def midi(name):
    """ "C#4" and "gb3" as numbers of the MIDI scale."""
    letter, sign, octave = re.match(r"([A-Ga-g])(#|b?)(\d)", name).groups()
    return STEPS[letter.upper()] + {"#": 1, "b": -1, "": 0}[sign] + 12 * (int(octave) + 1)


def note_of(instrument, path):
    """Note and velocity of a recording by its name, None when the instrument has no use for it."""
    kind = PITCHED[instrument]
    found = re.search(kind.name, path.rsplit("/", 1)[-1])
    if not found:
        return None
    note, velocity = found.groups() if instrument != "glock" else reversed(found.groups())
    number = TONGUES[note] if note in TONGUES else midi(note) + 12 * kind.octaves
    if number < kind.lowest:
        return None
    return number, VELOCITIES[velocity] if velocity in VELOCITIES else int(velocity)


def files_of(instrument, paths):
    """The recordings of an instrument out of a list of files, in a fixed order."""
    kind = DRUMS.get(instrument) or PITCHED[instrument]
    found = sorted(path for path in paths if fnmatch.fnmatchcase(path, kind.files))
    if instrument in DRUMS:
        return found[:MOST_TAKES]
    return [path for path in found if note_of(instrument, path)]
