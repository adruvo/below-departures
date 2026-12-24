"""Writes content/libraries.txt: the libraries inside the game and their licences, for the credits.

  python tools/build_credits.py            after a change of native/Cargo.lock
  python tools/build_credits.py --check    exit code 0 = the file has every library that is in the game
"""

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGET = ROOT / "content" / "libraries.txt"
OWN = {"bridge", "picture", "sim"}
# Where a library lets us choose, the first of these that it offers.
CHOICE = ("MIT", "MPL-2.0")
MPL = "https://mozilla.org/MPL/2.0/"


def shipped():
    """Every package that ends up in the library of the game."""
    data = json.loads(
        subprocess.run(
            ["cargo", "metadata", "--format-version", "1", "--locked"],  # without "tools", so without the bot
            cwd=ROOT / "native", check=True, capture_output=True, encoding="utf-8",
        ).stdout
    )
    packages = {package["id"]: package for package in data["packages"]}
    links = {node["id"]: node for node in data["resolve"]["nodes"]}
    todo = [key for key, package in packages.items() if package["name"] == "bridge"]
    seen = set()
    while todo:
        key = todo.pop()
        if key in seen:
            continue
        seen.add(key)
        for link in links[key]["deps"]:
            if any(kind["kind"] is None for kind in link["dep_kinds"]):
                todo.append(link["pkg"])
    return sorted((packages[key] for key in seen), key=lambda package: package["name"])


def licence_text(package, licence):
    folder = Path(package["manifest_path"]).parent
    files = sorted(folder.glob("LICEN*"))
    fitting = [file for file in files if licence.split("-")[0] in file.name.upper()] or files
    return fitting[0].read_text(encoding="utf-8").strip() if fitting else ""


def main():
    texts = {}
    lines = []
    for package in shipped():
        if package["name"] in OWN:
            continue
        licence = next(name for name in CHOICE if name in package["license"])
        lines.append(f"{package['name']} {package['version']} ({licence}) {package['repository'] or ''}".strip())
        text = licence_text(package, licence)
        if text:
            texts.setdefault(text, []).append(package["name"])
    steam = ROOT / "addons" / "godotsteam" / "license.md"
    lines.append("godotsteam (MIT) https://codeberg.org/godotsteam/godotsteam")
    texts.setdefault(steam.read_text(encoding="utf-8").strip(), []).append("godotsteam")
    lines.append(f"\nMPL-2.0: {MPL}\nThe unchanged source code of these libraries is at the addresses above.")
    parts = ["\n".join(lines)]
    for text, names in texts.items():
        parts.append(f"{', '.join(names)}\n\n{text}")
    wanted = ("\n\n\n".join(parts) + "\n").replace("\r\n", "\n").encode("utf-8")
    if "--check" in sys.argv:
        if wanted != TARGET.read_bytes():
            sys.exit(f"{TARGET.name} is not up to date: python tools/build_credits.py")
    else:
        TARGET.write_bytes(wanted)
    print(f"{len(lines) - 1} libraries in {TARGET.name}")


if __name__ == "__main__":
    main()
