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
# game code (which sets the display size) needs no change — except where a
# group below says the code now reads the picture size (spikes, tower).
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
# R4-12C: puzzle hazards (saw for moving / orbit / blink, spike column).
for index in range(4):
    FILES["saw_%d" % index] = os.path.join(R4, "hazards", "saw_%d.png" % index)
FILES["spike_column"] = os.path.join(R4, "hazards", "spike_column.png")
# R4-13A (user picks 2026-10-20): puzzle floor / multiplayer wall spikes C (32 px,
# same square ratio), plate and gate pieces A (same size and 9-patch margins).
FILES["spikes"] = os.path.join(R4, "gaps", "spikes_c.png")
for name in ("plate_tile", "gate_tile"):
    FILES[name] = os.path.join(R4, "gaps", name + ".png")
# R4-13B: 32 px electric tower (ART.tower reads the picture width for its scale).
for name in ("tower_top", "tower_on_0", "tower_on_1", "tower_mid", "tower_base"):
    FILES[name] = os.path.join(R4, "gaps", name + ".png")
# R4-13C: 3-1 spear set 16 x 48 (head / shaft / butt), drawn by _add_spears.
FILES["spear"] = os.path.join(R4, "gaps", "spear.png")
# R4-13D: a 48 px picture per boss kind (make_boss picks by boss_kind); the
# old shared boss_0..3 stay in world/ but are no longer drawn.
for kind in ("castle", "generator", "gatekeeper"):
    for index in range(4):
        FILES["boss_%s_%d" % (kind, index)] = os.path.join(R4, "gaps", "boss_%s_%d.png" % (kind, index))

# T2 (user picks 2026-10-20): puzzle laser stages get the thorn pillar (16 x 48,
# 12-row caps, drawn like the spike column); multiplayer puzzle spike walls get
# a socket where they meet the ground or ceiling.
for name in ("thorn_pillar", "column_socket"):
    FILES[name] = os.path.join(R4, "t2", name + ".png")
# T2-A2: a ragged earth clump above a floating hanging spike strip, per world.
for name in ("spike_clump_w1", "spike_clump_w2", "spike_clump_w3"):
    FILES[name] = os.path.join(R4, "t2", name + ".png")
# T2-D5: standable half block per world (48 x 8, r4_halfblock.py; drawn at 3x = 24 px).
for name in ("half_block_w1", "half_block_w2", "half_block_w3"):
    FILES[name] = os.path.join(R4, "t2", name + ".png")

# T2-D6 (user decision B 2026-10-21): decor without collision that looked
# standable gets a round or sloped top (r4_d6.py); same size and anchor.
for name in ("cannon_stand", "clone_booth_0", "clone_booth_1", "clone_booth_2", "launcher_pad",
             "tower_top", "tower_on_0", "tower_on_1"):
    FILES[name] = os.path.join(R4, "t2", "d6", name + ".png")

# T3-F6 (user 2026-10-22): 1-5 area lift — open door shows the real background,
# pixel lift instead of the blue bar (r4_t3.py).
for name in ("area_door_open", "area_lift"):
    FILES[name] = os.path.join(R4, "t3", name + ".png")
# T3-F4: puzzle thorn pillar / socket with solid block caps (r4_t3.py).
for name in ("thorn_pillar", "column_socket"):
    FILES[name] = os.path.join(R4, "t3", name + ".png")

# The puzzle's electric barrier: sets/barrier_v in the puzzle's danger red
# instead of teal (every puzzle hazard is red; teal is player 1's colour).
RECOLOURS = {
    "barrier_red_%d" % index: os.path.join(R4, "t3", "barrier_v_%d.png" % index) for index in range(2)  # T3-F4 block caps
}
TEAL_TO_RED = {
    (0x19, 0x5D, 0x5A): (0x9E, 0x35, 0x27),
    (0x2B, 0xA1, 0x9C): (0xE0, 0x60, 0x4F),
    (0x5B, 0xD8, 0xD2): (0xF5, 0xAA, 0xA0),
    (0xB9, 0xEE, 0xEC): (0xFF, 0xDA, 0xCB),
}


# Character strips (user 2026-10-20: the cube, skins after the thesis). A strip
# is 7 frames of 16 x 16: 0 idle, 1 blink, 2..5 walk, 6 jump (r4_characters.py).
STRIPS = {
    "p1": (os.path.join(R4, "characters", "cube_p1.png"), "player_single"),
    "p2": (os.path.join(R4, "characters", "cube_p2.png"), "player_p2"),
}

# R4-12D death pictures (death/, r4_death.py): square frames in a row, saved
# as death_<kind>_<slot>_<n> for ART.death_burst.
DEATHS = {
    "death_%s_%s" % (kind, slot): os.path.join(R4, "death", "%s_%s.png" % (kind, slot))
    for kind in ("shock", "spike") for slot in ("p1", "p2")
}


def strip_names(prefix, idle):
    return [idle, prefix + "_blink"] + ["%s_walk_%d" % (prefix, k) for k in range(4)] + [prefix + "_air"]


def main():
    from PIL import Image

    sources = list(FILES.values()) + list(RECOLOURS.values()) + list(DEATHS.values()) + [source for source, _idle in STRIPS.values()]
    missing = [source for source in sources if not os.path.exists(source)]
    if missing:  # Check every source first: copy all or nothing (review A).
        raise SystemExit("missing R4 pictures: %s" % ", ".join(missing))
    for name, source in FILES.items():
        shutil.copyfile(source, os.path.join(WORLD, name + ".png"))
    names = list(FILES)
    for name, source in RECOLOURS.items():
        picture = Image.open(source).convert("RGBA")
        picture.putdata([TEAL_TO_RED.get(pixel[:3], pixel[:3]) + (pixel[3],) for pixel in picture.getdata()])
        picture.save(os.path.join(WORLD, name + ".png"))
        names.append(name)
    for prefix, source in DEATHS.items():
        strip = Image.open(source)
        side = strip.size[1]
        if strip.size[0] % side:  # Whole square frames only.
            raise SystemExit("unexpected strip size %s in %s" % (strip.size, source))
        for index in range(strip.size[0] // side):
            strip.crop((side * index, 0, side * index + side, side)).save(os.path.join(WORLD, "%s_%d.png" % (prefix, index)))
            names.append("%s_%d" % (prefix, index))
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
