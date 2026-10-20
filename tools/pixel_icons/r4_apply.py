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
# R4-12B: multiplayer ground for worlds 2 and 3, the spike strip, the explosion.
for name in ("tile_w2", "tile_w3", "tile_w2_ledge", "tile_w3_ledge"):
    FILES[name] = os.path.join(R4, "fill", name + ".png")
FILES["spike_strip"] = os.path.join(R4, "sets", "spike_strip.png")
for index in range(4):
    FILES["explosion_%d" % index] = os.path.join(R4, "fuse", "explosion_%d.png" % index)


# Character strips (user 2026-10-20: the cube, skins after the thesis). A strip
# is 7 frames of 16 x 16: 0 idle, 1 blink, 2..5 walk, 6 jump (r4_characters.py).
STRIPS = {
    "p1": (os.path.join(R4, "characters", "cube_p1.png"), "player_single"),
    "p2": (os.path.join(R4, "characters", "cube_p2.png"), "player_p2"),
}


def strip_names(prefix, idle):
    return [idle, prefix + "_blink"] + ["%s_walk_%d" % (prefix, k) for k in range(4)] + [prefix + "_air"]


def main():
    from PIL import Image

    sources = list(FILES.values()) + [source for source, _idle in STRIPS.values()]
    missing = [source for source in sources if not os.path.exists(source)]
    if missing:  # Check every source first: copy all or nothing (review A).
        raise SystemExit("missing R4 pictures: %s" % ", ".join(missing))
    for name, source in FILES.items():
        shutil.copyfile(source, os.path.join(WORLD, name + ".png"))
    names = list(FILES)
    for prefix, (source, idle) in STRIPS.items():
        strip = Image.open(source)
        frames = strip_names(prefix, idle)
        if strip.size != (16 * len(frames), 16):  # A changed strip must not save empty frames (review A2).
            raise SystemExit("unexpected strip size %s in %s" % (strip.size, source))
        for index, name in enumerate(frames):
            strip.crop((16 * index, 0, 16 * index + 16, 16)).save(os.path.join(WORLD, name + ".png"))
            names.append(name)
    with open(APPLIED, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(sorted(names), handle, indent=1)
        handle.write("\n")
    print("applied", len(names), "pictures")


if __name__ == "__main__":
    main()
