"""T3-F6 (user play feedback 2026-10-22): single 1-5 zone 3 area lift.
- area_door_open: the open door showed a dark hole that did not match the
  world 1 sky. Now the doorway is empty (the real background shows through),
  with the shutter rolled up under the lintel and the two steel posts.
- area_lift: pixel picture for the lift (was a plain blue bar), in the area
  lift's own blue (AREA_COLOR 3f7fbf) with steel end caps.
The grids are also the JXJI pixel assets in JXJI/게임_그림.jxji.json (jxji_catalog.py).

python tools/pixel_icons/r4_t3.py   -> r4_candidates/t3/*.png, then r4_apply.py
"""
import os

from PIL import Image

from r4_samples import ROOT

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "t3")
COLOURS = {
    "K": "21384F", "A": "8C928F", "B": "D8CDB8", "C": "EDC76B",
    "U": "3F7FBF", "u": "2C5C8F", "L": "7FB2E5",
}

DOOR_OPEN = [  # 16 x 32: lintel + rolled-up shutter on top, posts on the sides.
    "KKKKKKKKKKKKKKKK",
    "KBBBBBBBBBBBBBBK",
    "KAAAAAAAAAAAAAAK",
    "KKKKKKKKKKKKKKKK",
    "KABAAAAAAAAAAAAK",
    "KABAKAAAAAAKAAAK",
    "KKKKKKKKKKKKKKKK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KAK..........KAK",
    "KKK..........KKK",
]

LIFT = [  # 33 x 7: drawn at about 3x over the 100 x 20 lift.
    ".KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK.",
    "KBBKLLLLLLLLLLLLLLLLLLLLLLLLLKBBK",
    "KAAKUUUUUUUUUUUUUUUUUUUUUUUUUKAAK",
    "KAKKUUUuUUUUUUUuUUUUUUUuUUUUUKKAK",
    "KAAKUUUUUUUUUUUUUUUUUUUUUUUUUKAAK",
    "KAAKuuuuuuuuuuuuuuuuuuuuuuuuuKAAK",
    ".KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK.",
]


def picture(rows):
    image = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        assert len(row) == image.width, (y, len(row))
        for x, ch in enumerate(row):
            if ch != ".":
                image.putpixel((x, y), tuple(int(COLOURS[ch][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return image


def main():
    os.makedirs(OUT, exist_ok=True)
    picture(DOOR_OPEN).save(os.path.join(OUT, "area_door_open.png"))
    picture(LIFT).save(os.path.join(OUT, "area_lift.png"))


if __name__ == "__main__":
    main()
