"""Checks that nobody reaches up a layer and that no file grows too long (docs/architecture.md).

  python tools/check_layers.py            exit code 0 = as it should be, or no worse than written down
  python tools/check_layers.py --write    writes down what is left in tools/layer_debts.txt

The debts are what the code owed when the check came. One may shrink or go, none may grow, and one
that is paid has to leave the list.
"""

import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEBTS = ROOT / "tools/layer_debts.txt"

# Folders of src and those above them, whose classes they must not name.
ABOVE = {
    "core": ("airport", "ui", "game"),
    "data": ("airport", "ui", "game"),
    "platform": ("airport", "ui", "game"),
    "airport": ("ui", "game"),
    "ui": ("game",),
}
# The interface asks through Airport and never the simulation itself.
SIMULATION = re.compile(r"\bsim\.")

LONGEST = {"src/**/*.gd": 350, "native/*/src/**/*.rs": 400}


def code_of(path: Path) -> str:
    """The text without strings and comments."""
    text = path.read_text(encoding="utf-8")
    return re.sub(r'"(?:\\.|[^"\\\n])*"|#[^\n]*', '""', text)


def layer_of(path: Path) -> str:
    return path.relative_to(ROOT / "src").parts[0]


def owed() -> Counter:
    """What is wrong now: (file, kind) and how much of it."""
    debts: Counter = Counter()
    scripts = sorted((ROOT / "src").rglob("*.gd"))
    layers = {}
    for path in scripts:
        name = re.search(r"^class_name (\w+)", path.read_text(encoding="utf-8"), re.M)
        if name:
            layers[name.group(1)] = layer_of(path)
    for path in scripts:
        name, layer, code = path.relative_to(ROOT).as_posix(), layer_of(path), code_of(path)
        for word, count in Counter(re.findall(r"\b[A-Z]\w+", code)).items():
            if layers.get(word) in ABOVE.get(layer, ()):
                debts[name, layers[word]] += count
        if layer == "ui":
            debts[name, "simulation"] += len(SIMULATION.findall(code))
    for pattern, longest in LONGEST.items():
        for path in sorted(ROOT.glob(pattern)):
            lines = len(path.read_text(encoding="utf-8").splitlines())
            if lines > longest:
                debts[path.relative_to(ROOT).as_posix(), "lines"] = lines
    return +debts


def written() -> Counter:
    debts: Counter = Counter()
    for line in DEBTS.read_text(encoding="utf-8").splitlines():
        if line and not line.startswith("#"):
            name, kind, count = line.split()
            debts[name, kind] = int(count)
    return debts


def main() -> int:
    now = owed()
    if "--write" in sys.argv:
        head = "# file, what it reaches for or 'lines', how often. See tools/check_layers.py.\n"
        rows = [f"{name} {kind} {count}\n" for (name, kind), count in sorted(now.items())]
        DEBTS.write_bytes((head + "".join(rows)).encode())
        return 0
    allowed = written()
    problems = []
    for (name, kind), count in sorted(now.items()):
        if count > allowed[name, kind]:
            problems.append(f"{name}: {kind} {count}, {allowed[name, kind]} allowed")
    for name, kind in sorted(set(allowed) - set(now)):
        problems.append(f"{name}: {kind} is paid, take it off the list")
    print("\n".join(problems) or f"Layers OK, {len(now)} debts left")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
