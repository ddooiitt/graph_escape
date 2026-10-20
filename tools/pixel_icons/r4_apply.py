"""R4 apply (2026-10-20, user: "apply the map pictures once T1 is done"):
copies the adopted R4 pictures over the game files in assets/sprites/world/
under the same names, and records those names in r4_applied.json so
tools/export_pixel_icons.gd stops writing the old 16 px versions over them.
The plan is docs/r4_asset_mapping.md; the drawings stay in their R4 folders.

python tools/pixel_icons/r4_apply.py
then re-import (tools/godot_test.ps1 -Import) before running the game or tests.
"""
import json
import os
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
WORLD = os.path.join(ROOT, "assets", "sprites", "world")
R4 = os.path.join(ROOT, "assets", "sprites", "r4_candidates")
SAMPLES = os.path.join(ROOT, "assets", "sprites", "r4_samples")
APPLIED = os.path.join(HERE, "r4_applied.json")

# Game file name -> R4 source. Same aspect ratio as the old picture, so the
# game code (which sets the display size) needs no change.
FILES = {
    "coin_single": os.path.join(SAMPLES, "coin.png"),
    "door_single": os.path.join(SAMPLES, "door.png"),
    "item_integral": os.path.join(SAMPLES, "item_integral.png"),
}
for name in (
    "item_derivative", "item_gravity", "door_p1", "door_p2", "door_shared", "door_portal",
    "coin_p1", "coin_p2", "flag", "lever_on", "lever_off", "box", "ball",
    "arrow", "launcher", "dial", "repair", "bomb_0", "bomb_1", "cannon_stand", "cannon_barrel",
    "launcher_pad", "clone_button", "clone_booth_0", "clone_booth_1", "clone_booth_2",
):
    FILES[name] = os.path.join(R4, "fill", name + ".png")


def main():
    missing = [source for source in FILES.values() if not os.path.exists(source)]
    if missing:  # Check every source first: copy all or nothing (review A).
        raise SystemExit("missing R4 pictures: %s" % ", ".join(missing))
    for name, source in FILES.items():
        shutil.copyfile(source, os.path.join(WORLD, name + ".png"))
    with open(APPLIED, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(sorted(FILES), handle, indent=1)
        handle.write("\n")
    print("applied", len(FILES), "pictures")


if __name__ == "__main__":
    main()
