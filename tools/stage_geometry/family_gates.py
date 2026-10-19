"""R2 (2026-10-20): puzzle Stages 6, 7, 9 — gate walls that follow the function
family the Stage is named after (docs/difficulty_r2.md "R2-5").
python family_gates.py [--write]

A gate at x = a lower column (grid bottom .. lowest route point over x ± 0.6, − 0.1)
and an upper column (highest route point over x ± 0.6 + 0.6 body + 0.35·|slope|
+ 0.25 .. grid top, or the Stage's own "y_max": Stage 7 stops at 8.5). x ± 0.6: the column (0.6 wide) and the body (0.6 wide) overlap
there; 0.35·|slope|: on a slope the square body stands on a corner. Re-runnable:
the Stage's own GateWall*/FillWall* nodes are replaced. Coins, the Stage 7 middle
shelf and the hints were changed once by hand (see the doc), not here.
"""
import math
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
UNIT = 50.0
Y_MIN, Y_MAX = -1.0, 9.0

STAGES = {
    6: dict(origin=(120.0, 560.0), ext="Hazard", xs=[1.6, 16.0, 17.2, 18.4, 19.2],
            f=lambda x: 0.35 * (x - 10.6) + 0.35 * abs(x - 10.6)),
    7: dict(origin=(120.0, 510.0), ext="FillHazard", y_max=8.5, xs=[1.25, 2.5, 5.0, 7.5, 8.75, 10.0, 11.25, 12.5, 15.0, 17.5, 18.75],
            f=lambda x: 0.5 - 1.5 * math.cos(0.6283 * x)),
    9: dict(origin=(120.0, 560.0), ext="FillHazard", xs=[3.0, 6.5, 9.0, 11.0, 13.5, 17.0],
            f=lambda x: 3.8 * math.exp(-((x - 10.0) ** 2) / 12.0)),
}


def wall_nodes(origin, xs, f, ext, y_max=Y_MAX):
    out = []
    n = 1
    for x in xs:
        samples = [f(x - 0.6 + 0.05 * k) for k in range(25)]
        slope = abs((f(x + 0.001) - f(x - 0.001)) / 0.002)
        low = min(samples) - 0.1
        high = max(samples) + 0.6 + 0.35 * slope + 0.25
        pieces = [(Y_MIN, low)] if low > Y_MIN + 0.05 else []
        pieces.append((high, y_max)) # Stage 7: its grid sits 50 px higher, the top 0.5 is under the HUD bar (R3-7).
        for lo, hi in pieces:
            cx = origin[0] + x * UNIT
            cy = origin[1] - (lo + hi) * 0.5 * UNIT
            sy = (hi - lo) * UNIT / 30.0
            out.append('[node name="GateWall%d" parent="." instance=ExtResource("%s")]\nposition = Vector2(%.1f, %.1f)\nscale = Vector2(0.2500, %.4f)\n' % (n, ext, cx, cy, sy))
            n += 1
    return out


def build(number, write):
    spec = STAGES[number]
    path = os.path.join(ROOT, "stages", "stage_%d.tscn" % number)
    text = open(path, encoding="utf-8").read()
    text = re.sub(r'\n\[node name="(?:FillWall|GateWall)\d+"[^\n]*\]\nposition = [^\n]*\nscale = [^\n]*\n', '\n', text)
    text = text.rstrip("\n") + "\n\n" + "\n".join(wall_nodes(spec["origin"], spec["xs"], spec["f"], spec["ext"], spec.get("y_max", Y_MAX)))
    print("Stage %d: %d gates" % (number, len(spec["xs"])))
    if write:
        open(path, "w", encoding="utf-8", newline="\n").write(text)


if __name__ == "__main__":
    for stage in STAGES:
        build(stage, "--write" in sys.argv)
