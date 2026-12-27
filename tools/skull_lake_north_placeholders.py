"""Stand-in pictures for the region past the river (M3 piece 3), until Mark's sheets
come: he draws the region's places after playing it. Written to
art/placeholder/; a finished picture of the same name in art/final/ wins with
no other change.

    python -I tools/skull_lake_north_placeholders.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "placeholder")
# stand-in: (the picture it borrows, its shade)
BORROWED = {
    "building_siding_broken": ("building_halt_broken", (0.92, 1.0, 1.04)),
    "building_siding_repaired": ("building_halt_repaired", (0.92, 1.0, 1.04)),
    "obj_crossing_broken": ("obj_plank_pile", (0.7, 0.65, 0.6)),
    "obj_crossing_mended": ("obj_plank_pile", (1.0, 1.0, 1.0)),
    "obj_buffer_stop": ("obj_bridge_post", (0.9, 0.55, 0.45)),
    "obj_freight_shed": ("obj_supply_crate", (0.9, 0.85, 0.8)),
    "obj_handcar_shed_broken": ("building_sawmill_broken", (0.9, 0.85, 0.85)),
    "obj_handcar_shed": ("building_sawmill_repaired", (0.95, 0.9, 0.9)),
    "obj_shed_pallet": ("obj_plank_pile", (0.85, 0.8, 0.7)),
    "obj_load_rails": ("obj_plank_pile", (0.6, 0.62, 0.7)),
    "obj_load_wheels": ("obj_boulder", (0.6, 0.55, 0.5)),
    "obj_load_jack": ("obj_bridge_post", (0.6, 0.62, 0.7)),
    "obj_ferry_post_broken": ("obj_bridge_post", (0.7, 0.62, 0.55)),
    "obj_ferry_post": ("obj_bridge_post", (1.0, 1.0, 1.0)),
    "obj_ferry_raft": ("obj_dock", (1.0, 1.0, 1.0)),
    "obj_creek_jam": ("obj_downed_pine_0", (0.8, 0.75, 0.7)),
    "item_ferry_winch": ("item_bridge_irons", (0.9, 0.85, 0.8)),
    "item_cable_drum": ("item_rope", (0.65, 0.7, 0.8)),
    "item_ferry_timbers": ("item_cedar_decking", (0.8, 0.8, 0.75)),
    "item_iron_runners": ("item_bridge_irons", (0.7, 0.75, 0.9)),
    "item_load_rails": ("item_bridge_irons", (0.6, 0.62, 0.7)),
    "item_load_wheels": ("item_stones", (0.6, 0.55, 0.5)),
    "item_load_jack": ("item_hammer", (0.7, 0.7, 0.8)),
}


def main():
    for name, (source, shade) in BORROWED.items():
        w, h, px = read_png(os.path.join(ROOT, "art", "final", source + ".png"))
        for i in range(0, len(px), 4):
            for n in range(3):
                px[i + n] = min(255, int(px[i + n] * shade[n]))
        write_png(os.path.join(OUT, name + ".png"), w, h, px)
    print("skull lake north placeholders: " + ", ".join(BORROWED))


if __name__ == "__main__":
    main()
