"""Downloads the free recordings that the sounds and the music are played with.

    python art/audio/fetch.py          the files of samples.json that are missing, each one checked
    python art/audio/fetch.py --pin    writes samples.json again, after a change of recordings.py

The recordings are not in the repository. samples.json names every file with its git checksum at the commit in
recordings.py, so what is played with today can be fetched and proven again at any time.
"""

import hashlib
import json
import os
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

from recordings import DRUMS, LIBRARIES, PITCHED, files_of

HERE = Path(__file__).resolve().parent
PINNED = HERE / "samples.json"
# About 340 MB, outside of git. SAMPLES points somewhere else.
FOLDER = Path(os.environ.get("SAMPLES", HERE.parents[1] / "out" / "samples"))
TRIES = 4


def ask(address):
    """Some servers want a name of the program that asks."""
    request = urllib.request.Request(address, headers={"User-Agent": "sample-fetch"})
    for attempt in range(TRIES):
        try:
            with urllib.request.urlopen(request, timeout=90) as answer:
                return answer.read()
        except OSError:
            if attempt == TRIES - 1:
                raise
            time.sleep(2 + 3 * attempt)


def git_hash(data):
    """The name under which git keeps these bytes; the commit vouches for it."""
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def pin():
    """Asks each library for its files and keeps those that the kit is made of."""
    files = {}
    for folder, (repository, commit) in LIBRARIES.items():
        tree = json.loads(ask(f"https://api.github.com/repos/{repository}/git/trees/{commit}?recursive=1"))["tree"]
        files.update({f"{folder}/{entry['path']}": entry["sha"] for entry in tree if entry["type"] == "blob"})
    kept = set()
    for instrument in (*PITCHED, *DRUMS):
        kept.update(files_of(instrument, files))
    PINNED.write_bytes((json.dumps({path: files[path] for path in sorted(kept)}, indent=0) + "\n").encode("utf-8"))
    print(f"{len(kept)} files pinned")


def pinned():
    """Every recording and its checksum."""
    return json.loads(PINNED.read_text(encoding="utf-8"))


def fetch():
    """Brings what is missing and stops at the first file that is not what was checked."""
    fresh, size = 0, 0
    for path, checksum in pinned().items():
        target = FOLDER / path
        if target.exists():
            data = target.read_bytes()
        else:
            library, name = path.split("/", 1)
            repository, commit = LIBRARIES[library]
            data = ask(f"https://raw.githubusercontent.com/{repository}/{commit}/{urllib.parse.quote(name)}")
            fresh += 1
        if git_hash(data) != checksum:
            raise SystemExit(f"{path} is not the file that was checked")
        if not target.exists():
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
        size += len(data)
    print(f"{len(pinned())} recordings, {size >> 20} MB, {fresh} of them fetched now, all checksums right")


if __name__ == "__main__":
    pin() if "--pin" in sys.argv[1:] else fetch()
