"""Draws every picture for the Steam pages: python store/make.py

Without options it takes the plates that are there. --plates makes them first, see plates.py.
"""

import csv
import os
import shutil
import sys

from PIL import Image

import capsule
import concepts
import paint
import plates
from logotype import lettering

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(HERE, "pictures")
ICON = os.path.join(ROOT, "assets", "icon", "icon.png")
NIGHT = (30, 37, 54)
# Stills of tools/film.gd in the order of the page, with the name of the file.
SCREENSHOTS = (
    ("costa_close", "bags_in_the_curve"),
    ("meridian_hall", "the_last_day_at_meridian"),
    ("alpine", "early_bags_wait_at_alpine_halt"),
    ("puddleton_diverter", "night_shift"),
    ("puddleton_rule", "a_rule_for_a_diverter"),
    ("harbour_up", "two_floors_at_old_harbour"),
    ("aurora_dark", "the_fuse_at_aurora_north"),
    ("report", "the_true_reason"),
    ("report_place", "and_the_place"),
    ("dune", "carts_at_dune_gate"),
    ("fogmoor", "no_gates_yet_at_fogmoor"),
    ("costa", "the_evening_wave_at_costa_mirage"),
    ("meridian_racks", "racks_full_of_bags"),
    ("meridian_evening", "evening_at_meridian"),
)
DEMO_SCREENSHOTS = (
    ("demo_close", "every_bag_has_a_plane"),
    ("demo_rush", "rush_at_puddleton"),
    ("puddleton_diverter", "night_shift"),
    ("puddleton_rule", "a_rule_for_a_diverter"),
    ("report", "the_true_reason"),
)


def keep(picture, name, **options):
    path = os.path.join(OUT, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    picture.save(path, **options)
    print(f"{name}: {picture.width}x{picture.height}, {os.path.getsize(path) // 1024} KB")


def capsules(folder, demo):
    """The capsules of the game, or those of its demo, which say so."""
    small = capsule.with_word((924, 348), **capsule.SMALL, demo=demo)
    keep(small.resize((462, 174), Image.LANCZOS), folder + "/small_capsule_462x174.png")
    keep(capsule.with_word((920, 430), **capsule.HEADER, demo=demo), folder + "/header_capsule_920x430.png")
    keep(capsule.with_word((1232, 706), **capsule.MAIN, demo=demo), folder + "/main_capsule_1232x706.png")
    keep(capsule.with_word((748, 896), **capsule.VERTICAL, demo=demo), folder + "/vertical_capsule_748x896.png")


def page_background():
    """The machine in the dark. The page covers the middle, so only the sides stay bright."""
    size = (1438, 810)
    back = paint.dim(paint.cover(capsule.plate("terraces_main"), size, (0.5, 0.7), 1.15), 0.5)
    for side in ("bottom", "top"):
        back = paint.shade(back, side, 0.6, 0.55)
    keep(back, "store/page_background_1438x810.png")


def library():
    keep(capsule.with_word((600, 900), **capsule.TALL), "library/library_capsule_600x900.png")
    keep(capsule.with_word((600, 900), **capsule.TALL, demo=True), "demo/library_capsule_600x900.png")
    keep(capsule.with_word((920, 430), **capsule.HEADER), "library/library_header_920x430.png")
    keep(capsule.plate("terraces_hero"), "library/library_hero_3840x1240.png")
    keep(lettering(1280), "library/library_logo_1280.png")


def events():
    keep(paint.cover(capsule.plate("terraces_main"), (800, 450)), "events/event_cover_800x450.png")
    keep(paint.cover(capsule.plate("terraces_hero"), (1920, 622)), "events/event_header_1920x622.png")


def icons():
    """The suitcase of the program, on the ground of the pictures where Steam allows no alpha."""
    icon = Image.open(ICON).convert("RGBA")
    keep(icon, "icons/shortcut_icon_512.png")
    sizes = [(side, side) for side in (16, 24, 32, 48, 64, 128, 256)]
    keep(icon.resize((256, 256), Image.LANCZOS), "icons/shortcut_icon.ico", sizes=sizes)
    square = Image.new("RGB", icon.size, NIGHT)
    square.paste(icon, (0, 0), icon)
    keep(square.resize((184, 184), Image.LANCZOS), "icons/community_icon_184.jpg", quality=95)


def achievements():
    """One for every line of achievements.csv: in color when it is done, dark grey before."""
    folder = os.path.join(OUT, "achievements")
    shutil.rmtree(folder, ignore_errors=True)
    with open(os.path.join(HERE, "achievements.csv"), encoding="utf-8", newline="") as file:
        names = [row["api"] for row in csv.DictReader(file)]
    for name in names:
        done = paint.cover(paint.load(os.path.join(plates.BADGES, name + ".png")), (256, 256), zoom=1.12)
        keep(done, f"achievements/{name}.png")
        keep(paint.dim(done.convert("L").convert("RGB"), 0.5), f"achievements/{name}_locked.png")


def screenshots(folder, wanted):
    """Stills of the takes, untouched."""
    os.makedirs(folder)
    for index, (still, name) in enumerate(wanted, 1):
        picture = Image.open(os.path.join(plates.STILLS, f"still_{still}.png")).convert("RGB")
        if picture.size != (1920, 1080):
            sys.exit(f"{still} is {picture.size}, a screenshot has to be 1920x1080")
        picture.save(os.path.join(folder, f"{index:02d}_{name}.jpg"), quality=95, subsampling=0)


def main():
    if "--plates" in sys.argv:
        plates.make(["renders", "badges", "game"])
    capsules("store", False)
    capsules("demo", True)
    page_background()
    library()
    events()
    icons()
    achievements()
    keep(concepts.sheet(), "concepts.png")
    folder = os.path.join(HERE, "screenshots")
    shutil.rmtree(folder, ignore_errors=True)
    screenshots(folder, SCREENSHOTS)
    screenshots(os.path.join(folder, "demo"), DEMO_SCREENSHOTS)


if __name__ == "__main__":
    main()
