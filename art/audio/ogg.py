"""Writes the finished sounds to assets/audio, the same bytes for the same sound.

Every ogg stream carries a number that libsndfile draws by the clock. Here it is made from the name, so that a
file changes only when its sound does.
"""

import zlib
from pathlib import Path

import numpy as np
import soundfile
from kit import RATE

TARGET = Path(__file__).resolve().parents[2] / "assets" / "audio"
# Vorbis quality from 0 to 1: music, and short sounds, whose edges matter.
MUSIC, SHORT = 0.3, 0.7
# Samples of silence around a stroke: 4 and 16 ms.
BEFORE, AFTER = 176, 706
# A page of ogg: the number of the stream and the checksum lie here, then the table of its pieces.
SERIAL, CHECKSUM, PIECES = 14, 22, 26


def _crc_table():
    table = []
    for byte in range(256):
        value = byte << 24
        for _ in range(8):
            value = (value << 1 ^ 0x04C11DB7 if value & 0x80000000 else value << 1) & 0xFFFFFFFF
        table.append(value)
    return table


CRC = _crc_table()


def _crc(page):
    value = 0
    for byte in page:
        value = (value << 8 & 0xFFFFFFFF) ^ CRC[value >> 24 ^ byte]
    return value


def _with_serial(data, serial):
    """The same stream under another number."""
    out = bytearray(data)
    at = 0
    while at < len(out):
        table = at + PIECES + 1
        count = out[at + PIECES]
        end = table + count + sum(out[table : table + count])
        out[at + SERIAL : at + SERIAL + 4] = serial.to_bytes(4, "little")
        out[at + CHECKSUM : at + CHECKSUM + 4] = bytes(4)
        out[at + CHECKSUM : at + CHECKSUM + 4] = _crc(out[at:end]).to_bytes(4, "little")
        at = end
    return bytes(out)


def write(name, sound, quality=SHORT, target=TARGET):
    """`name` may hold a folder: "machine/push_1"."""
    path = target / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    sound = np.clip(np.asarray(sound), -1, 1)
    sides = 1 if sound.ndim == 1 else 2
    with soundfile.SoundFile(path, "w", RATE, sides, "VORBIS", compression_level=1 - quality) as file:
        # libsndfile crashes on one big vorbis write.
        for start in range(0, len(sound), RATE):
            file.write(sound[start : start + RATE])
    path.write_bytes(_with_serial(path.read_bytes(), zlib.crc32(name.encode("utf-8"))))


def write_short(name, sound):
    """A stroke with a little silence around it, into which vorbis can smear its edges unheard."""
    write(name, np.concatenate([np.zeros((BEFORE, 2)), sound, np.zeros((AFTER, 2))]))


def write_layers(piece, layers, quality=MUSIC):
    """The layers of a piece of music, all of one length."""
    for layer, sound in layers.items():
        write(f"music/{piece}_{layer}", sound, quality)
