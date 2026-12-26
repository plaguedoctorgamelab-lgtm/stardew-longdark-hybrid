"""Cuts Mark's Art Request 49 picture (the title sign, 25 December 2026) into
art/final/title_sign.png.

raw_ar49_sign.png is the whole sign at 2172 x 724, the same shape as the game's
288 x 96, so nothing is trimmed and the posts stay where the menu hangs.

Run: python -I tools/cut_ar49.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    s = C.Sheet(os.path.join(ROOT, "art", "raw", "raw_ar49_sign.png"))
    C.cut_piece(s, [0, 0, s.w, s.h], "title_sign", 288, 96)


if __name__ == "__main__":
    main()
