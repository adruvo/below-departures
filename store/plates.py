"""Makes everything that the pictures are cut from: renders by Blender, films and stills by the game.

BLENDER_BIN and GODOT_BIN name the programs, STORE_WORK the folder for everything large, by default
out/store. Each can be made again alone: python store/plates.py [renders] [badges] [game]
"""

import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
WORK = os.environ.get("STORE_WORK", os.path.join(ROOT, "out", "store"))
PLATES = os.path.join(WORK, "plates")
BADGES = os.path.join(PLATES, "badges")
FILMS = os.path.join(WORK, "film")
# The game always writes stills and marks here.
STILLS = os.path.join(ROOT, "out", "film")
# Scene, view, size. Small pictures are rendered at twice their size.
RENDERS = (
    ("terraces", "small", (1386, 522)),
    ("terraces", "header", (1840, 860)),
    ("terraces", "main", (1848, 1059)),
    ("terraces", "vertical", (1122, 1344)),
    ("terraces", "tall", (1200, 1800)),
    ("terraces", "hero", (3840, 1240)),
    ("terraces", "diagonal", (1386, 522)),
    ("terraces", "falling", (1386, 522)),
    ("underground", "wide", (1386, 522)),
)


def blender(scene, *words):
    program = os.environ.get("BLENDER_BIN", "blender")
    script = os.path.join(HERE, "scenes", scene + ".py")
    found = subprocess.run([program, "-b", "--factory-startup", "--python-exit-code", "1", "--python", script, "--", *words], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if found.returncode:
        sys.exit(found.stdout[-3000:] + found.stderr[-3000:])


def renders():
    for scene, view, size in RENDERS:
        target = os.path.join(PLATES, f"{scene}_{view}.png")
        blender(scene, target, "%dx%d" % size, view, "160")
        print("rendered", target)


def game(*takes):
    """Films and stills of the running game, see tools/film.gd."""
    subprocess.run([os.path.join(ROOT, "tools", "film.cmd"), *takes], check=True, env={**os.environ, "FILM_OUT": FILMS})


def make(wanted):
    os.makedirs(BADGES, exist_ok=True)
    if "renders" in wanted:
        renders()
    if "badges" in wanted:
        blender("badges", BADGES)
    if "game" in wanted:
        game()


if __name__ == "__main__":
    make(sys.argv[1:] or ["renders", "badges", "game"])
