"""Cuts Mark's Art Request 48 sheets (the park gate and the night, 25 December
2026) into game pictures, straight into art/final/.

raw_ar48_gate.png   the arch, the arch in snow, and the lantern
raw_ar48_night.png  the ranger's window: clear, rain, snow and dawn

The arch is as tall as asked (80) and wider (116, not 96), so it keeps its
shape and the park's name has room on the board.

Run: python -I tools/cut_ar48.py
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOLID = 228   # the soft glow round each thing on the sheet is fainter than this
GATE = {"obj_park_arch": ([0, 20, 945, 690], 116, 80), "obj_park_arch_snow": ([955, 20, 1930, 690], 116, 80),
        "obj_park_arch_lantern": ([1965, 250, 2135, 510], 16, 16)}
NIGHT = {"vig_night_clear": (0, 0), "vig_night_rain": (1, 0), "vig_night_snow": (0, 1), "vig_night_dawn": (1, 1)}


def sheet(name):
    return C.Sheet(os.path.join(ROOT, "art", "raw", "raw_ar48_%s.png" % name))


def drawn(s, box):
    """Clears the glow in the box, and returns the box round what is left: rows
    and columns with a few solid pixels, not a stray one."""
    for y in range(box[1], box[3]):
        for x in range(box[0], box[2]):
            if s.rgba(x, y)[3] < SOLID:
                s.clear(x, y)
    # What is left of the glow, spreading in from the cleared part: near white.
    # The snow is safe behind its blue outline.
    edge = [(x, y) for y in range(box[1], box[3]) for x in range(box[0], box[2]) if not s.opaque(x, y)]
    while edge:
        x, y = edge.pop()
        for i, j in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if box[0] <= i < box[2] and box[1] <= j < box[3] and s.opaque(i, j) and min(s.rgba(i, j)[:3]) >= 190:
                s.clear(i, j)
                edge.append((i, j))
    cols = [x for x in range(box[0], box[2]) if sum(s.opaque(x, y) for y in range(box[1], box[3])) >= 6]
    rows = [y for y in range(box[1], box[3]) if sum(s.opaque(x, y) for x in range(box[0], box[2])) >= 6]
    return [cols[0], rows[0], cols[-1] + 1, rows[-1] + 1]


def main():
    s = sheet("gate")
    for name, (box, w, h) in GATE.items():
        b = drawn(s, box)
        print(name, b)
        C.cut_piece(s, b, name, w, h)
    s = sheet("night")
    w, h = s.w / 2, s.h / 2
    for name, (cx, cy) in NIGHT.items():
        K.fill(s, [int(cx * w), int(cy * h), int((cx + 1) * w), int((cy + 1) * h)], name, 240, 135)
    for name in list(GATE) + list(NIGHT):
        shutil.copyfile(os.path.join(C.FINAL, name + ".png"), os.path.join(ROOT, "art", "placeholder", name + ".png"))


if __name__ == "__main__":
    main()
