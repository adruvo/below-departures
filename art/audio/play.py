"""Plays pieces of music: every one is a file in pieces/.

    python art/audio/play.py                       all of them
    python art/audio/play.py second_suitcase       one or more by name
    python art/audio/play.py second_suitcase=2     another take of the same piece
"""

import importlib
import sys
import time
from pathlib import Path

import band

PIECES = Path(__file__).resolve().parent / "pieces"


def names():
    return sorted(path.stem for path in PIECES.glob("*.py"))


def play(name, seed=1):
    piece = importlib.import_module(f"pieces.{name}")
    if hasattr(piece, "SONG"):
        band.make(piece.SONG, seed)
    else:
        piece.make(seed)


def main(wanted):
    for word in wanted or names():
        name, _, seed = word.partition("=")
        begin = time.time()
        play(name, int(seed or 1))
        print(f"  {name:28} {time.time() - begin:.0f} s", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
