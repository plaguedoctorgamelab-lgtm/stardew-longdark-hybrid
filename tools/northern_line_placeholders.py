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
    "obj_quarry_fence_broken": ("obj_stake_leaning", (1.0, 1.0, 1.0)),
    "obj_quarry_fence": ("obj_fence", (1.0, 1.0, 1.0)),
    "obj_quarry_derrick": ("obj_bridge_post", (0.9, 0.8, 0.7)),
    "obj_salvage_timber": ("obj_plank_pile", (0.85, 0.8, 0.75)),
    "obj_signal_dark": ("obj_signal_lamp", (0.45, 0.45, 0.5)),
    "obj_signal_clean": ("obj_signal_lamp", (0.8, 0.8, 0.85)),
    "obj_signal_lit": ("obj_signal_lamp", (1.0, 1.0, 1.0)),
    "obj_signal_green": ("obj_signal_lamp", (0.5, 1.2, 0.6)),
    "obj_cave_door": ("obj_fire_road_gate", (0.75, 0.6, 0.55)),
    "obj_line_pine": ("obj_downed_pine_0", (1.0, 1.0, 1.0)),
    "obj_trestle_broken": ("obj_bridge_post", (0.7, 0.62, 0.55)),
    "item_lamp_oil": ("item_lamp_oil", (1.0, 1.0, 1.0)),
    "item_hoist_chain": ("item_bridge_irons", (0.8, 0.85, 0.95)),
    "item_long_beams": ("item_cedar_decking", (0.85, 0.75, 0.65)),
    "item_dressed_stone": ("item_stones", (1.2, 1.15, 1.05)),
    "item_green_lens": ("item_lamp_glass", (0.5, 1.1, 0.6)),
    "item_salvage_timber": ("item_planks", (0.8, 0.75, 0.7)),
    "building_tower4_broken": ("building_tower3_broken", (0.92, 0.96, 1.04)),
    "building_tower4_repaired": ("building_tower3_repaired", (0.92, 0.96, 1.04)),
}
# The signal lamp's picture is two frames side by side, unlit and lit: which
# one each stand-in takes.
FRAME = {"obj_signal_dark": 0, "obj_signal_clean": 0, "obj_signal_lit": 1, "obj_signal_green": 1}

# Turned a quarter, to lie across the line.
TURNED = ("obj_line_pine",)


def main():
    for name, (source, shade) in BORROWED.items():
        w, h, px = read_png(os.path.join(ROOT, "art", "final", source + ".png"))
        if name in FRAME:
            half = w // 2
            x0 = FRAME[name] * half
            px = bytearray(b for y in range(h) for b in px[(y * w + x0) * 4:(y * w + x0 + half) * 4])
            w = half
        if name in TURNED:
            px = bytearray(b for y in range(w) for x in range(h) for b in px[(x * w + w - 1 - y) * 4:(x * w + w - y) * 4])
            w, h = h, w
        for i in range(0, len(px), 4):
            for n in range(3):
                px[i + n] = min(255, int(px[i + n] * shade[n]))
        write_png(os.path.join(OUT, name + ".png"), w, h, px)
    print("northern line placeholders: " + ", ".join(BORROWED))


if __name__ == "__main__":
    main()
