"""Keeps the demo free of what belongs to the full game (content/index.json says what that is).

  python tools/demo_files.py            exit code 0 = export_presets.cfg leaves out the right files
  python tools/demo_files.py --write    writes the lists into export_presets.cfg

An airport that is not in the demo loses its file, its look, every model that only looks like it use, its music and its
announcements. The ending stays out too, and the demo has no Model Room.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRESETS = ROOT / "export_presets.cfg"
# What no export holds.
ALWAYS = "test/*, tools/*, docs/*, art/*, native/*, addons/gdUnit4/*, out/*, build/*, reports/*"
PRESET = re.compile(r'(\nname="[^"]* Demo"\n.*?\nexclude_filter=")([^"]*)(")', re.DOTALL)
MODEL = re.compile(r'"([a-z0-9_]+)/[a-z0-9_]+"')


def models_of(airport: str) -> set[str]:
    look = (ROOT / f"content/looks/{airport}.json").read_text(encoding="utf-8")
    return set(MODEL.findall(look))


def pieces_of(airport: str) -> set[str]:
    stage = json.loads((ROOT / "content/sounds.json").read_text(encoding="utf-8"))["stages"][airport]
    return {*stage.get("day", []), *stage.get("night", [])}


def sounds_of(demo: list[str], others: list[str]) -> list[str]:
    kept = set().union(*(pieces_of(airport) for airport in demo))
    pieces = sorted(set().union(*(pieces_of(airport) for airport in others)) - kept)
    files = [f"assets/audio/music/{piece}_*.ogg" for piece in pieces] + ["assets/audio/music/everybody_home.ogg"]
    return files + [f"assets/audio/announcements/{airport}_*.ogg" for airport in others]


def left_out() -> list[str]:
    index = json.loads((ROOT / "content/index.json").read_text(encoding="utf-8"))
    airports = index["airports"]
    demo = [entry["id"] for entry in airports if entry.get("demo")]
    others = [entry["id"] for entry in airports if not entry.get("demo")]
    kept = set().union(*(models_of(airport) for airport in demo))
    models = sorted(set().union(*(models_of(airport) for airport in others)) - kept)
    files = [f"content/{kind}/{airport}.json" for airport in others for kind in ("airports", "looks")]
    files += ["content/boards.json", "content/answers.json", "content/boards/*.json"]
    return files + [f"assets/models/{model}.glb" for model in models] + sounds_of(demo, others)


def main() -> int:
    text = PRESETS.read_text(encoding="utf-8")
    wanted = ", ".join([ALWAYS, *left_out()])
    missing = [name for name in left_out() if not any(ROOT.glob(name))]
    if missing:
        print("No such file: " + ", ".join(missing))
        return 1
    new, count = PRESET.subn(lambda found: found[1] + wanted + found[3], text)
    if count != 2:
        print(f"{count} presets of the demo instead of 2")
        return 1
    if "--write" in sys.argv:
        PRESETS.write_bytes(new.encode("utf-8"))
    elif new != text:
        print("The demo leaves out the wrong files: python tools/demo_files.py --write")
        return 1
    print(f"Demo OK, {len(left_out())} files stay out")
    return 0


if __name__ == "__main__":
    sys.exit(main())
