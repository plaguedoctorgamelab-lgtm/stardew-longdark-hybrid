"""Cuts Mark's Art Request 50 sheet (the October night and the Northern
Line's emblem, 26 December 2026) into game pictures, straight into art/final/.

raw_ar50_october_night.png  engine, car, caboose; Carl twice, badge, emblem

The three pieces of the train share one scale, so their wheels and couplings
match: none is stretched to the size asked for. Left out: the smoke (the game
adds puffs that move), the loose sparkles, and the bit of rail by Carl, since
the caboose has its own.

The emblem is 64 wide, not 48: at 48 no letter of its words is readable. The
words are set again here in letters three pixels wide, in Mark's place and
colour. Carl's eyes and moustache are put back too, since each is thinner
than a game pixel.

Run: python -I tools/cut_ar50.py
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from collections import Counter  # noqa: E402

import cut_ar25 as C  # noqa: E402
from pngio import write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOLID = 228   # the soft glow round each thing on the sheet is fainter than this
TRAIN = 48 / 326.0   # game pixels to a sheet pixel: the engine stands 48 tall
CARL = 32 / 414.0
# name: (box, canvas w, h, scale or 0 to fill, rects cleared first)
CUTS = {
    "ghost_train_engine": ([10, 100, 552, 436], 96, 48, TRAIN, [[10, 100, 404, 160], [404, 100, 438, 109]]),
    "ghost_train_car": ([556, 140, 1084, 436], 80, 48, TRAIN, []),
    "ghost_train_caboose": ([1096, 110, 1530, 436], 64, 48, TRAIN, []),
    "ghost_carl_1": ([10, 520, 300, 950], 24, 32, CARL, [[10, 740, 57, 950], [57, 802, 78, 950]]),
    "ghost_carl_2": ([325, 520, 625, 950], 24, 32, CARL, [[325, 740, 371, 950], [371, 802, 392, 950]]),
    "badge_midnight_train": ([630, 545, 1020, 935], 24, 24, 0, []),
    "map_area_northern_line": ([1024, 570, 1530, 885], 64, 40, 0, []),
}


SKY, CREAM, INK, MUSTACHE = (10, 30, 62), (252, 226, 170), (16, 28, 52), (96, 146, 172)
LETTERS = {"N": "110101101101101", "O": "111101101101111", "R": "110101110101101", "T": "111010010010010",
           "H": "101101111101101", "E": "111100110100111", "L": "100100100100111", "I": "111010010010111"}
TOUCH = {
    "ghost_carl_1": [(11, 8, INK), (14, 8, INK)] + [(x, 10, MUSTACHE) for x in range(10, 17)],
    "ghost_carl_2": [(10, 8, INK), (13, 8, INK), (12, 11, (176, 84, 52))] + [(x, 10, MUSTACHE) for x in range(8, 16)],
}


def words(out, w, text):
    """The emblem's words, over the ones too small to read."""
    left, top = (w - len(text) * 4 + 2) // 2, 9
    for y in range(top - 1, top + 7):
        for x in range(left - 1, left + len(text) * 4 - 1):
            out[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes(SKY + (255,))
    for n, ch in enumerate(text):
        for k, on in enumerate(LETTERS.get(ch, "")):
            if on == "1":
                i = ((top + k // 3) * w + left + n * 4 + k % 3) * 4
                out[i:i + 4] = bytes(CREAM + (255,))


def biggest(s, box):
    """The solid pixels of the largest joined piece in the box."""
    x0, y0, x1, y1 = box
    left = {(x, y) for y in range(y0, y1) for x in range(x0, x1) if s.rgba(x, y)[3] >= SOLID}
    best = set()
    while left:
        start = left.pop()
        part, todo = {start}, [start]
        while todo:
            x, y = todo.pop()
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n in left:
                    left.remove(n)
                    part.add(n)
                    todo.append(n)
        if len(part) > len(best):
            best = part
    return best


def cut(s, name):
    box, w, h, scale, rects = CUTS[name]
    for a, b, c, d in rects:
        for y in range(b, d):
            for x in range(a, c):
                s.clear(x, y)
    part = biggest(s, box)
    xs, ys = [p[0] for p in part], [p[1] for p in part]
    x0, y0, x1, y1 = min(xs), min(ys), max(xs) + 1, max(ys) + 1
    k = scale or min(w / (x1 - x0), h / (y1 - y0))
    tw, th = min(w, max(1, round((x1 - x0) * k))), min(h, max(1, round((y1 - y0) * k)))
    ox = (w - tw) // 2
    oy = h - th if scale else (h - th) // 2
    out = bytearray(w * h * 4)
    for ty in range(th):
        for tx in range(tw):
            ax, bx = x0 + tx * (x1 - x0) / tw, x0 + (tx + 1) * (x1 - x0) / tw
            ay, by = y0 + ty * (y1 - y0) / th, y0 + (ty + 1) * (y1 - y0) / th
            cell = [(x, y) for y in range(int(ay), max(int(ay) + 1, int(by))) for x in range(int(ax), max(int(ax) + 1, int(bx)))]
            seen = [s.rgba(x, y)[:3] for x, y in cell if (x, y) in part]
            if len(seen) * 2 < len(cell):
                continue
            # The commonest shade of the cell, then the mean of that shade.
            key = Counter(tuple(v // 24 for v in c) for c in seen).most_common(1)[0][0]
            like = [c for c in seen if tuple(v // 24 for v in c) == key]
            i = ((oy + ty) * w + ox + tx) * 4
            out[i:i + 4] = bytes([sum(c[n] for c in like) // len(like) for n in range(3)] + [255])
    if name == "map_area_northern_line":
        words(out, w, "NORTHERN LINE")
    for x, y, col in TOUCH.get(name, []):
        i = (y * w + x) * 4
        out[i:i + 4] = bytes(col + (255,))
    path = os.path.join(ROOT, "art", "final", name + ".png")
    write_png(path, w, h, out)
    shutil.copyfile(path, os.path.join(ROOT, "art", "placeholder", name + ".png"))
    print(name, [x0, y0, x1, y1], "->", tw, th, "on", w, h)


def main():
    s = C.Sheet(os.path.join(ROOT, "art", "raw", "raw_ar50_october_night.png"))
    for name in CUTS:
        cut(s, name)


if __name__ == "__main__":
    main()
