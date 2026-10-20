"""Shared helpers for the R4 extra sheets (2026-10-20): a 3 x 5 pixel font for
tiny labels on sprites, and a labelled flow-layout sheet where each entry has a
name line, a one-line idea and its frames.
"""
import os

from PIL import Image, ImageDraw, ImageFont

FONT_PATH = "C:/Windows/Fonts/malgunbd.ttf"
FONT_PATH_THIN = "C:/Windows/Fonts/malgun.ttf"
CREAM = (0xFC, 0xF0, 0xDD)
NAVY = (0x21, 0x38, 0x4F)

# 3 x 5 glyphs for labels drawn into the sprites themselves.
GLYPHS = {
    "0": ["###", "#.#", "#.#", "#.#", "###"],
    "1": [".#.", "##.", ".#.", ".#.", "###"],
    "2": ["##.", "..#", ".#.", "#..", "###"],
    "3": ["##.", "..#", ".#.", "..#", "##."],
    "x": ["...", "#.#", ".#.", "#.#", "..."],
    "y": ["...", "#.#", ".#.", ".#.", "#.."],
    "a": ["...", ".##", "#.#", "#.#", ".##"],
    "=": ["...", "###", "...", "###", "..."],
    "+": ["...", ".#.", "###", ".#.", "..."],
    "-": ["...", "...", "###", "...", "..."],
    "!": [".#.", ".#.", ".#.", "...", ".#."],
}


def text(g, s, x, y, ch):
    """Stamp a short label with the 3 x 5 font (1 px gap between glyphs)."""
    for i, c in enumerate(s):
        rows = GLYPHS[c]
        for dy, row in enumerate(rows):
            for dx, v in enumerate(row):
                if v == "#":
                    g.put(x + i * 4 + dx, y + dy, ch)


def _font(size, bold=True):
    path = FONT_PATH if bold else FONT_PATH_THIN
    return ImageFont.truetype(path, size) if os.path.exists(path) else ImageFont.load_default()


def save_frames(out_dir, key, grids):
    os.makedirs(out_dir, exist_ok=True)
    for f, g in enumerate(grids):
        g.image().save(os.path.join(out_dir, key + ("_%d" % f if len(grids) > 1 else "") + ".png"))


def sheet(path, entries, scale=6, width=1680, title=None):
    """entries: (label, idea, [Grid, ...]). Each block = label, idea, frames."""
    font, small = _font(24), _font(18, bold=False)
    gap = 56
    blocks = []
    for label, idea, grids in entries:
        frames_w = sum(g.w * scale + 16 for g in grids) - 16
        text_w = max(font.getlength(label), small.getlength(idea)) + 8
        w = int(max(frames_w, text_w, 300))
        h = 70 + max(g.h for g in grids) * scale
        blocks.append((label, idea, grids, w, h))
    top = 40 + (50 if title else 0)
    placed, x, y, line_h = [], 40, top, 0
    for block in blocks:
        if x + block[3] > width - 40 and x > 40:
            x, y, line_h = 40, y + line_h + gap, 0
        placed.append((block, x, y))
        x += block[3] + gap
        line_h = max(line_h, block[4])
    img = Image.new("RGB", (width, y + line_h + 40), CREAM)
    draw = ImageDraw.Draw(img)
    if title:
        draw.text((40, 30), title, fill=NAVY, font=_font(30))
    for (label, idea, grids, _w, _h), x0, y0 in placed:
        draw.text((x0, y0), label, fill=NAVY, font=font)
        draw.text((x0, y0 + 32), idea, fill=NAVY, font=small)
        x = x0
        for g in grids:
            pic = g.image().resize((g.w * scale, g.h * scale), Image.NEAREST)
            img.paste(pic, (x, y0 + 66), pic)
            x += g.w * scale + 16
    img.save(path)
    return img
