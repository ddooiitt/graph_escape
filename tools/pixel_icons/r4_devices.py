"""R4-6 (2026-10-20, user decision): interactive devices the game does not have
yet — pictures only, plus the candidate rules in docs/r4_new_devices.md. No
game code; the user picks which ones (if any) to build.

python tools/pixel_icons/r4_devices.py
  -> assets/sprites/r4_candidates/devices/<name>[_<frame>].png (1x)
  -> assets/sprites/r4_candidates/devices_sheet.png (6x, labelled)
"""
import os

from PIL import Image, ImageDraw, ImageFont

from r4_samples import Grid, ROOT
from r4_hazards import disc, poly

OUT = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "devices")
SHEET = os.path.join(ROOT, "assets", "sprites", "r4_candidates", "devices_sheet.png")


def key():
    """16 px key: yellow bow with a hole, a shaft and two teeth."""
    g = Grid(16, 16)
    disc(g, 5, 5, 4.5, "Y")
    disc(g, 5, 5, 1.5, ".")
    g.rect(8, 4, 14, 6, "Y")
    g.rect(11, 7, 12, 9, "Y")
    g.rect(14, 7, 14, 8, "Y")
    g.put(3, 3, "L")
    g.put(4, 2, "L")
    g.rect(8, 6, 14, 6, "y")
    g.outline("K")
    return g


def lock_block(frame):
    """32 px lock block: frame 0 locked (keyhole), 1 opening (shackle up)."""
    g = Grid(32, 32)
    g.rect(2, 10, 29, 30, "Y")
    g.rect(2, 10, 29, 12, "L")
    g.rect(2, 28, 29, 30, "y")
    # Shackle: the right leg leaves the body when it opens.
    top = 2 if frame == 0 else 0
    g.rect(8, top, 10, 10, "G")
    g.rect(21, top, 23, 10 if frame == 0 else 5, "G")
    g.rect(8, top, 23, top + 2, "G")
    g.rect(9, top, 22, top, "g")
    # Keyhole.
    disc(g, 16, 18, 2.5, "K")
    g.rect(15, 19, 16, 24, "K")
    g.outline("K")
    return g


def spring(frame):
    """32 x 20 spring pad: frame 0 pressed, 1 launched (coil long)."""
    g = Grid(32, 20)
    base_y = 16
    g.rect(2, base_y, 29, 19, "G")
    g.rect(2, base_y, 29, base_y, "g")
    coil_top = 11 if frame == 0 else 3
    for y in range(coil_top + 3, base_y):
        if (y - coil_top) % 2 == 1:
            g.rect(9, y, 22, y, "C")  # Coil turns, the navy outline fills between.
        else:
            g.rect(12, y, 19, y, "c")
    g.rect(4, coil_top, 27, coil_top + 2, "C")
    g.rect(4, coil_top, 27, coil_top, "l")
    g.rect(4, coil_top + 2, 27, coil_top + 2, "c")
    g.outline("K")
    return g


def conveyor(frame):
    """48 x 14 conveyor (3-slice like the size sets): rollers at the ends,
    a belt whose stripes move one step per frame (4 frames)."""
    g = Grid(48, 14)
    g.rect(0, 1, 47, 12, "K")
    g.rect(1, 2, 46, 11, "G")
    for x in range(1, 47):
        if (x + frame * 2) % 8 < 3:
            g.put(x, 2, "Y")
            g.put(x, 11, "Y")
    g.rect(1, 3, 46, 10, "a")
    for x in range(4, 44):
        if (x - frame * 2) % 8 == 0:
            g.line(x, 4, x - 2, 9, "d")
    for cx in (6, 41):
        disc(g, cx + 0.5, 6.5, 4.5, "g")
        disc(g, cx + 0.5, 6.5, 1.5, "K")
        g.put(cx + (1 if frame % 2 else -1), 4, "W")
    return g


def onoff_block(color, solid):
    """16 px switch block: solid (on) or dotted outline (off)."""
    g = Grid(16, 16)
    main, dark, light = ("M", "m", "n") if color == "mint" else ("C", "c", "l")
    if solid:
        g.rect(0, 0, 15, 15, "K")
        g.rect(1, 1, 14, 14, main)
        g.rect(1, 1, 14, 2, light)
        g.rect(1, 13, 14, 14, dark)
        g.rect(5, 5, 10, 10, dark)
        g.rect(6, 6, 9, 9, light)
    else:
        for i in range(16):
            if i % 4 < 2:
                for (x, y) in ((i, 0), (i, 15), (0, i), (15, i)):
                    g.put(x, y, dark)
    return g


def onoff_switch(frame):
    """16 px switch: shows which colour is solid now (mint / coral)."""
    g = Grid(16, 16)
    g.rect(0, 2, 15, 15, "K")
    g.rect(1, 3, 14, 14, "G")
    g.rect(1, 3, 14, 4, "g")
    g.rect(3, 6, 12, 12, "M" if frame == 0 else "C")
    g.rect(3, 6, 12, 7, "n" if frame == 0 else "l")
    g.rect(6, 0, 9, 2, "K")
    return g


def root_switch(frame):
    """24 x 32 root switch: a pole on the axis line with an x-cross badge; the
    lamp lights (frame 1) when a Graph crosses y = 0 right here."""
    g = Grid(24, 32)
    g.rect(0, 24, 23, 25, "K")  # The axis line y = 0.
    for x in range(0, 24, 4):
        g.put(x + 2, 26, "K")
    g.rect(11, 8, 12, 23, "G")
    disc(g, 12, 6, 6.5, "Y" if frame else "g")
    disc(g, 10.5, 4.5, 1.5, "L" if frame else "W")
    g.line(8, 2, 16, 10, "K")
    g.line(16, 2, 8, 10, "K")
    g.rect(7, 26, 16, 30, "G")
    g.rect(7, 26, 16, 26, "g")
    g.outline("K")
    return g


def inverse_mirror(frame):
    """32 px mirror panel with the y = x line: swaps x and y of a Graph (its
    inverse); a shine moves along the glass."""
    g = Grid(32, 32)
    g.rect(1, 1, 30, 30, "K")
    g.rect(3, 3, 28, 28, "f")
    for i in range(3, 29):
        g.put(i, 31 - i, "P")  # y = x (screen y down).
        g.put(i, 30 - i, "p")
    shine = 6 if frame == 0 else 14
    for k in range(4):
        g.put(shine + k, 8 + k - 4 if shine + k < 28 else 8, "W")
    g.rect(3, 3, 28, 3, "W")
    g.rect(13, 28, 18, 31, "G")
    return g


def lens():
    """24 x 32 stretch lens on a stand: magnifier glass with a 'x a' arrow."""
    g = Grid(24, 32)
    disc(g, 12, 11, 10.5, "K")
    disc(g, 12, 11, 8.5, "f")
    disc(g, 9, 8, 2.5, "W")
    g.line(12, 5, 12, 17, "P")  # Up-down arrow: vertical stretch.
    g.put(11, 6, "P")
    g.put(13, 6, "P")
    g.put(11, 16, "P")
    g.put(13, 16, "P")
    g.rect(11, 21, 12, 28, "G")
    g.rect(6, 29, 17, 31, "G")
    g.rect(6, 29, 17, 29, "g")
    g.outline("K")
    return g


def balance(frame):
    """48 x 32 balance: two pans with shaded areas; frame 0 right heavy,
    1 level (areas equal: the door opens), 2 left heavy."""
    g = Grid(48, 32)
    tilt = (-4, 0, 4)[frame]
    g.rect(22, 6, 25, 29, "G")
    g.rect(14, 29, 33, 31, "G")
    g.rect(14, 29, 33, 29, "g")
    g.line(4, 6 + tilt, 43, 6 - tilt, "K", 2)
    for side, cx in ((-1, 8), (1, 39)):
        y = 6 + (tilt if side < 0 else -tilt)
        g.rect(cx - 6, y + 1, cx - 6, y + 12, "G")  # Straight cords.
        g.rect(cx + 6, y + 1, cx + 6, y + 12, "G")
        g.rect(cx - 7, y + 13, cx + 7, y + 14, "K")
        # A little area chart on each pan.
        for k in range(9):
            h = 2 + k // 3 if side < 0 else 4 - k // 4
            g.rect(cx - 4 + k, y + 12 - h, cx - 4 + k, y + 12, "M" if side < 0 else "O")
    disc(g, 23.5, 6.5, 2.5, "Y" if frame == 1 else "g")
    g.outline("K")
    return g


DEVICES = [
    ("key", "열쇠", lambda f: key(), 1),
    ("lock_block", "자물쇠 블록(잠김 → 열림)", lock_block, 2),
    ("spring", "스프링 점프대(눌림 → 튕김)", spring, 2),
    ("conveyor", "컨베이어(가로 반복, 4프레임)", conveyor, 4),
    ("onoff_mint", "켜짐/꺼짐 블록 민트(켜짐·꺼짐)", lambda f: onoff_block("mint", f == 0), 2),
    ("onoff_coral", "켜짐/꺼짐 블록 산호(켜짐·꺼짐)", lambda f: onoff_block("coral", f == 0), 2),
    ("onoff_switch", "켜짐/꺼짐 스위치(민트 ↔ 산호)", onoff_switch, 2),
    ("root_switch", "근 스위치(y = 0을 지나면 켜짐)", root_switch, 2),
    ("inverse_mirror", "역함수 거울(y = x)", inverse_mirror, 2),
    ("lens", "세로 늘이기 렌즈(× a)", lambda f: lens(), 1),
    ("balance", "넓이 저울(오른쪽 넓이 큼 · 같음 · 왼쪽 큼)", balance, 3),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    rows = []
    for key_name, label, make, frames in DEVICES:
        grids = [make(f) for f in range(frames)]
        for f, g in enumerate(grids):
            g.image().save(os.path.join(OUT, key_name + ("_%d" % f if frames > 1 else "") + ".png"))
        rows.append((label, grids))
    scale = 6
    font_path = "C:/Windows/Fonts/malgunbd.ttf"
    font = ImageFont.truetype(font_path, 24) if os.path.exists(font_path) else ImageFont.load_default()
    width, gap = 1560, 56
    placed, x, y, line_h = [], 40, 40, 0
    for label, grids in rows:
        w = max(sum(g.w * scale + 16 for g in grids) - 16, 400)
        h = 40 + max(g.h for g in grids) * scale
        if x + w > width - 40 and x > 40:
            x, y, line_h = 40, y + line_h + gap, 0
        placed.append(((label, grids), x, y))
        x += w + gap
        line_h = max(line_h, h)
    sheet = Image.new("RGB", (width, y + line_h + 40), (0xFC, 0xF0, 0xDD))
    draw = ImageDraw.Draw(sheet)
    for (label, grids), x0, y0 in placed:
        draw.text((x0, y0), label, fill=(0x21, 0x38, 0x4F), font=font)
        xx = x0
        for g in grids:
            img = g.image().resize((g.w * scale, g.h * scale), Image.NEAREST)
            sheet.paste(img, (xx, y0 + 40), img)
            xx += g.w * scale + 16
    sheet.save(SHEET)
    print("ok", len(rows), "devices")


if __name__ == "__main__":
    main()
