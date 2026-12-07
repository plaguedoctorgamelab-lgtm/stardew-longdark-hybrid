"""Cuts Mark's Art Request 41 pictures (eating out, tracker #140) into the
240 x 135 vignettes, straight into art/final/.

Mark's pictures, as sent (7 December 2026), one picture each, 16:9:
  raw_ar41_percolator_morning, raw_ar41_percolator_cold,
  raw_ar41_casa_luna_supper, raw_ar41_casa_luna_lunch,
  raw_ar41_mb_lunch, raw_ar41_takeaway_bench

Each is the whole picture, cropped to exactly 16:9 round its middle and
brought down to 240 x 135 by the commonest colour in each cell, as the
other vignettes were (cut_ar33.fill).

Run: python -I tools/cut_ar41.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art", "raw")
NAMES = ["percolator_morning", "percolator_cold", "casa_luna_supper", "casa_luna_lunch", "mb_lunch", "takeaway_bench"]


def main():
    for n in NAMES:
        s = C.Sheet(os.path.join(RAW, "raw_ar41_%s.png" % n))
        w, h = s.w, s.h
        if w * 9 > h * 16:
            cw, ch = h * 16 // 9, h
        else:
            cw, ch = w, w * 9 // 16
        x0, y0 = (w - cw) // 2, (h - ch) // 2
        K.fill(s, [x0, y0, x0 + cw, y0 + ch], "vig_eat_" + n, 240, 135)


if __name__ == "__main__":
    main()
