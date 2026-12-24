"""Writes content/build.txt: which state of the files an export was made of. Run before every export.

A state that was never committed has a "+" behind its number.
"""

import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def git(*words: str) -> str:
    return subprocess.run(["git", *words], cwd=ROOT, check=True, capture_output=True, text=True).stdout.strip()


def main() -> None:
    changed = "+" if git("status", "--porcelain", "--untracked-files=no") else ""
    number = git("rev-parse", "--short=10", "HEAD") + changed
    (ROOT / "content/build.txt").write_bytes((number + "\n").encode())
    print(f"Build {number}")


if __name__ == "__main__":
    main()
