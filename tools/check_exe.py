"""Looks into an exported Windows exe: does it carry the icon, name and version of the game?

Run: python tools/check_exe.py build/windows/BelowDepartures.exe [folder for the pictures]
Needs pefile and Pillow.
"""

import io
import re
import struct
import sys
from pathlib import Path

import pefile
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[1]
ICON = ROOT / "assets" / "icon" / "icon.png"
RT_ICON = 3
RT_GROUP_ICON = 14
SIZES = {16, 32, 48, 256}
"""Average difference per channel, of 255. Shrinking in two programs is never quite the same."""
TOLERANCE = 6.0


def resources(exe, kind):
    """The data of all resources of a kind, by their number or name."""
    found = {}
    for group in exe.DIRECTORY_ENTRY_RESOURCE.entries:
        if group.id != kind:
            continue
        for entry in group.directory.entries:
            place = entry.directory.entries[0].data.struct
            found[entry.id if entry.name is None else str(entry.name)] = exe.get_data(place.OffsetToData, place.Size)
    return found


def pictures(exe):
    """Every size of the icon of the exe, read the way Windows does."""
    icons = resources(exe, RT_ICON)
    group = next(iter(resources(exe, RT_GROUP_ICON).values()))
    _, _, count = struct.unpack_from("<HHH", group)
    result = {}
    for index in range(count):
        *head, number = struct.unpack_from("<BBBBHHIH", group, 6 + index * 14)
        data = icons[number]
        ico = struct.pack("<HHH", 0, 1, 1) + struct.pack("<BBBBHHII", *head, 22) + data
        picture = Image.open(io.BytesIO(ico)).convert("RGBA")
        result[picture.width] = picture
    return result


def flat(picture, size):
    """On grey, so that see-through corners compare too."""
    ground = Image.new("RGBA", (size, size), (128, 128, 128, 255))
    ground.alpha_composite(picture.resize((size, size), Image.LANCZOS))
    return ground.convert("RGB")


def words(exe):
    found = {}
    for info in exe.FileInfo[0]:
        for table in getattr(info, "StringTable", []):
            found.update({key.decode(): value.decode() for key, value in table.entries.items()})
    return found


def main(path, folder=None):
    exe = pefile.PE(path)
    ours = Image.open(ICON).convert("RGBA")
    problems = []
    found = pictures(exe)
    if not SIZES <= found.keys():
        problems.append(f"icon sizes {sorted(found)}, wanted at least {sorted(SIZES)}")
    for size, picture in sorted(found.items()):
        apart = ImageStat.Stat(ImageChops.difference(flat(picture, size), flat(ours, size))).mean
        print(f"icon {size:3}: difference {max(apart):.1f}")
        if max(apart) > TOLERANCE:
            problems.append(f"the icon of {size} pixels is not ours")
        if folder:
            Path(folder).mkdir(parents=True, exist_ok=True)
            picture.save(Path(folder) / f"exe_icon_{size}.png")
    project = (ROOT / "project.godot").read_text(encoding="utf-8")
    name, version = (re.search(rf'^config/{key}="(.+)"$', project, re.M)[1] for key in ("name", "version"))
    said = words(exe)
    print({key: said.get(key) for key in ("ProductName", "FileDescription", "ProductVersion", "FileVersion")})
    for key in ("ProductName", "FileDescription"):
        if not said.get(key, "").startswith(name):
            problems.append(f"{key} is {said.get(key)!r}")
    for key in ("ProductVersion", "FileVersion"):
        if not said.get(key, "").startswith(version):
            problems.append(f"{key} is {said.get(key)!r}, not {version}")
    for problem in problems:
        print("WRONG:", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
