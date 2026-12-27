"""Stand-in pictures for Skull Lake South (M3 piece 4), until Mark's sheets
come: he draws the region's places after playing it. Written to
art/placeholder/; a finished picture of the same name in art/final/ wins with
no other change.

    python -I tools/skull_lake_south_placeholders.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "placeholder")
# stand-in: (the picture it borrows, its shade, how many tiles wide to repeat it, or 0)
BORROWED = {
    "item_log_pole": ("item_shovel", (0.85, 0.8, 0.75), 0),
    "obj_river_boom": ("obj_fallen_trunk", (0.75, 0.8, 0.75), 20),
}
TILE = 16


def main():
    for name, (source, shade, wide) in BORROWED.items():
        w, h, px = read_png(os.path.join(ROOT, "art", "final", source + ".png"))
        for i in range(0, len(px), 4):
            for n in range(3):
                px[i + n] = min(255, int(px[i + n] * shade[n]))
        if wide:
            across = wide * TILE
            out = bytearray(across * h * 4)
            for y in range(h):
                for x in range(across):
                    out[(y * across + x) * 4:(y * across + x) * 4 + 4] = px[(y * w + x % w) * 4:(y * w + x % w) * 4 + 4]
            w, px = across, out
        write_png(os.path.join(OUT, name + ".png"), w, h, px)
    print("skull lake south placeholders: " + ", ".join(BORROWED))


if __name__ == "__main__":
    main()
