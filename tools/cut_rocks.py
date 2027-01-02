"""Cuts Mark's rocks (Art Request 52) into the collecting page's pictures:
rock_<id> (16 x 16, the page), rock_small_<id> (8 x 8, the shelf), the shelf,
the page's tab, and a stand-in badge made from his geode until his own comes.

Run: python -I tools/cut_rocks.py [folder]   (into art/final/ unless told)
"""
import os
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "art", "final")
W, H, P = read_png(os.path.join(ROOT, "art", "raw", "raw_ar52_rocks.png"))[:3]
# The sheet, left to right and top to bottom; each box without its shadow.
ROCKS = {
    "granite": (157, 27, 413, 241), "slate": (469, 27, 738, 241), "sandstone": (786, 27, 1048, 238), "quartz": (1110, 13, 1365, 245),
    "rose_quartz": (147, 262, 404, 472), "mica": (469, 265, 729, 470), "jasper": (777, 269, 1052, 472), "agate": (1103, 265, 1376, 472),
    "fools_gold": (139, 500, 386, 703), "fern": (431, 495, 707, 707), "geode": (747, 495, 1072, 707), "star": (1136, 511, 1347, 694),
}
INK = (52, 30, 32)


def paper(r, g, b):
    """The cream sheet, or the mauve shadow beside a rock."""
    return (r > 240 and g > 232 and b > 212) or (abs(r - 190) < 22 and abs(g - 160) < 22 and abs(b - 172) < 22)


def outside(box):
    """The clear pixels round a rock: paper and shadow reached from the edge."""
    x0, y0, x1, y1 = box
    seen = set()
    todo = [(x, y) for x in range(x0, x1) for y in (y0, y1 - 1)] + [(x, y) for y in range(y0, y1) for x in (x0, x1 - 1)]
    while todo:
        x, y = todo.pop()
        if (x, y) in seen or not (x0 <= x < x1 and y0 <= y < y1):
            continue
        k = (y * W + x) * 4
        if not paper(*P[k:k + 3]):
            continue
        seen.add((x, y))
        todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    return seen


def shrink(box, w, h, img, tw, ox, oy):
    """The commonest color under each new pixel; a dark one only if it rules."""
    gone = outside(box)
    sx, sy = (box[2] - box[0]) / w, (box[3] - box[1]) / h
    for ty in range(h):
        for tx in range(w):
            seen, clear, n = Counter(), 0, 0
            for y in range(int(box[1] + ty * sy), int(box[1] + (ty + 1) * sy), 2):
                for x in range(int(box[0] + tx * sx), int(box[0] + (tx + 1) * sx), 2):
                    n += 1
                    if (x, y) in gone:
                        clear += 1
                    else:
                        k = (y * W + x) * 4
                        seen[tuple(c & 0xF0 | 8 for c in P[k:k + 3])] += 1
            if n and clear <= n / 2:
                k = ((oy + ty) * tw + ox + tx) * 4
                img[k:k + 4] = bytes(seen.most_common(1)[0][0] + (255,))


def outlined(img, w, h):
    """A dark line just inside the edge, so every rock reads on any paper."""
    solid = [img[i * 4 + 3] > 0 for i in range(w * h)]
    for i in range(w * h):
        x, y = i % w, i // w
        if solid[i] and not all(0 <= a < w and 0 <= b < h and solid[b * w + a] for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
            img[i * 4:i * 4 + 4] = bytes(INK + (255,))


def rock(rid, size, line):
    b = ROCKS[rid]
    k = size / max(b[2] - b[0], b[3] - b[1])
    w, h = round((b[2] - b[0]) * k), round((b[3] - b[1]) * k)
    img = bytearray(size * size * 4)
    shrink(b, w, h, img, size, (size - w) // 2, size - h)
    if line:
        outlined(img, size, size)
    return img


def save(name, w, h, img):
    write_png(os.path.join(OUT, name + ".png"), w, h, img)


def shelf():
    """His plank three times over, so 12 rocks fit four to a board."""
    img = bytearray(32 * 32 * 4)
    for top in (8, 18, 28):
        for y, c in enumerate((INK, (248, 184, 88), (216, 136, 56), INK)):
            for x in range(32):
                if top + y < 32 and not (y in (0, 3) and x in (0, 31)):
                    k = ((top + y) * 32 + x) * 4
                    img[k:k + 4] = bytes((INK if x in (0, 31) else c) + (255,))
    return img


def badge():
    img = bytearray(32 * 32 * 4)
    for y in range(32):
        for x in range(32):
            d = ((x - 15.5) ** 2 + (y - 15.5) ** 2) ** .5
            c = INK if d > 14.6 else (232, 200, 136) if d > 12.6 else (72, 112, 120)
            if d <= 15.8:
                img[(y * 32 + x) * 4:(y * 32 + x) * 4 + 4] = bytes(c + (255,))
    g = rock("geode", 18, True)
    for y in range(18):
        for x in range(18):
            k = (y * 18 + x) * 4
            if g[k + 3]:
                j = ((y + 4) * 32 + x + 7) * 4
                img[j:j + 4] = g[k:k + 4]
    return img


if __name__ == "__main__":
    for rid in ROCKS:
        save("rock_" + rid, 16, 16, rock(rid, 16, True))
        save("rock_small_" + rid, 8, 8, rock(rid, 8, False))
    save("deco_rock_shelf", 32, 32, shelf())
    save("badge_rocks", 32, 32, badge())
    tab = bytearray(16 * 16 * 4)
    shrink((1239, 766, 1458, 984), 16, 16, tab, 16, 0, 0)
    save("guide_tab_rocks", 16, 16, tab)
