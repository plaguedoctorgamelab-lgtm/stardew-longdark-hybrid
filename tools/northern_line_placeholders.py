"""Stand-in pictures for the Northern Line (M3 piece 2), until Mark's sheets
come: he draws the region's places after playing it. Written to
art/placeholder/; a finished picture of the same name in art/final/ wins with
no other change.

    python -I tools/northern_line_placeholders.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "placeholder")
# stand-in: (the picture it borrows, its shade)
BORROWED = {
    "obj_rockfall": ("obj_boulder", (1.5, 1.38, 1.22)),
    "building_tower4_broken": ("building_tower3_broken", (0.92, 0.96, 1.04)),
    "building_tower4_repaired": ("building_tower3_repaired", (0.92, 0.96, 1.04)),
}


def main():
    for name, (source, shade) in BORROWED.items():
        w, h, px = read_png(os.path.join(ROOT, "art", "final", source + ".png"))
        for i in range(0, len(px), 4):
            for n in range(3):
                px[i + n] = min(255, int(px[i + n] * shade[n]))
        write_png(os.path.join(OUT, name + ".png"), w, h, px)
    print("northern line placeholders: " + ", ".join(BORROWED))


if __name__ == "__main__":
    main()
