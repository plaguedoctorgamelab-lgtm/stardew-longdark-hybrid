"""Makes sign_need (the "!" over someone who needs you) from Mark's drawing
(art/raw/raw_sign_need.png, 8 Dec 2026, Townsfolk Talk Spec).

His drawing is a big, slightly uneven pixel grid, so shrinking it gives a
ragged balloon. Instead the "!" is drawn on the "..." sign's own balloon
(art/final/sign_news.png), so the two signs are the same shape, in the gold
taken from Mark's drawing: a stem 2 wide and 5 tall, a gap, a 2 x 1 dot.

Run: python -I tools/cut_sign_need.py
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FINAL = os.path.join(ROOT, "art", "final")


def gold():
    """The most common strongly yellow colour in Mark's drawing."""
    w, h, px = read_png(os.path.join(ROOT, "art", "raw", "raw_sign_need.png"))
    count = {}
    for i in range(0, len(px), 4 * 7):
        r, g, b, a = px[i:i + 4]
        if a > 200 and r > 200 and 140 < g < 230 and b < 80:
            count[(r, g, b)] = count.get((r, g, b), 0) + 1
    return max(count, key=count.get)


def main():
    w, h, px = read_png(os.path.join(FINAL, "sign_news.png"))
    out = bytearray(px)
    i = (6 * w + 7) * 4         # a balloon-white pixel
    white = bytes(out[i:i + 4])
    for x in range(1, 15):      # the news dots sit on row 8: paint them white
        i = (8 * w + x) * 4
        out[i:i + 4] = white
    r, g, b = gold()
    for y in (5, 6, 7, 8, 9, 11):
        for x in (7, 8):
            i = (y * w + x) * 4
            out[i:i + 4] = bytes((r, g, b, 255))
    for folder in ("final", "placeholder"):
        write_png(os.path.join(ROOT, "art", folder, "sign_need.png"), w, h, bytes(out))
    print("sign_need: gold", (r, g, b))


if __name__ == "__main__":
    main()
