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
    "building_patrol_hut_broken": ("building_halt_broken", (0.8, 0.85, 0.75), 0),
    "building_patrol_hut_repaired": ("building_halt_repaired", (0.8, 0.88, 0.78), 0),
    "item_ford_stone": ("item_stones", (0.8, 0.85, 0.95), 0),
    "item_berry_start": ("item_kindling", (0.7, 0.9, 0.6), 0),
    "obj_ford_block": ("obj_boulder", (0.95, 1.0, 1.1), 0),
    "obj_ford_post": ("obj_bridge_post", (0.8, 0.85, 0.9), 0),
    "obj_burnt_patch": ("obj_bush_berries", (0.22, 0.18, 0.18), 0),
    "obj_berry_starts": ("obj_bush_berries", (0.6, 0.55, 0.45), 0),
    "obj_berry_spring": ("obj_bush_berries", (0.85, 1.1, 0.8), 0),
    "obj_berry_summer": ("obj_bush_berries", (0.7, 0.8, 1.3), 0),
    "obj_berry_autumn": ("obj_bush_berries", (1.4, 0.6, 0.4), 0),
    "obj_berry_winter": ("obj_bush_berries", (1.3, 1.35, 1.5), 0),
    "building_south_tower": ("building_tower3_repaired", (0.9, 1.0, 0.8), 0),
    "obj_register_down": ("obj_post_box", (0.5, 0.45, 0.4), 0),
    "obj_register_box": ("obj_post_box", (0.85, 0.95, 0.7), 0),
    "obj_cable_post": ("obj_bridge_post", (0.75, 0.75, 0.85), 0),
    "obj_cable_coil": ("obj_plank_pile", (0.9, 0.85, 0.8), 0),
    "obj_river_boom": ("obj_fallen_trunk", (0.75, 0.8, 0.75), 20),
}
PATCHES = ("obj_burnt_patch", "obj_berry_starts", "obj_berry_spring", "obj_berry_summer", "obj_berry_autumn", "obj_berry_winter")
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
        if name in PATCHES:
            # A patch, not one bush: three rows, each set half a bush along.
            bw, bh, step = w * 3 + w // 2, h + 2 * (h * 2 // 3), h * 2 // 3
            out = bytearray(bw * bh * 4)
            for row in range(3):
                for col in range(3):
                    ox, oy = col * w + (row % 2) * (w // 2), row * step
                    for y in range(h):
                        for x in range(w):
                            i = (y * w + x) * 4
                            if px[i + 3]:
                                o = ((oy + y) * bw + ox + x) * 4
                                out[o:o + 4] = px[i:i + 4]
            w, h, px = bw, bh, out
        write_png(os.path.join(OUT, name + ".png"), w, h, px)
    print("skull lake south placeholders: " + ", ".join(BORROWED))


if __name__ == "__main__":
    main()
