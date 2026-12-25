"""Makes every sound of the game again, from the recordings to the finished files, and checks them.

    pip install -r art/audio/requirements.txt
    python art/audio/build.py

The same recordings and scripts give the same bytes, so after a build `git status` shows what really changed.
The steps run one after the other and take about forty minutes.
"""

import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = (
    HERE.parents[1] / "assets" / "audio",
    HERE.parents[1] / "content" / "bank",
    HERE.parents[1] / "content" / "music",
    HERE.parents[1] / "store" / "music",
)
STEPS = (
    "fetch",
    "kit",
    "machine",
    "interface",
    "signals",
    "tones",
    "beds",
    "play",
    "nights",
    "goal",
    "announcements",
    "film",
    "check",
)


def main():
    begin = time.time()
    for folder in OUT:
        # The import settings of Godot stay, everything that is made here goes.
        for path in [*folder.rglob("*.ogg"), *folder.rglob("*.json")]:
            path.unlink()
    for step in STEPS:
        print(f"-- {step}, {time.time() - begin:.0f} s", flush=True)
        subprocess.run([sys.executable, str(HERE / f"{step}.py")], check=True)
    print(f"All sounds made in {(time.time() - begin) / 60:.1f} minutes")


if __name__ == "__main__":
    main()
