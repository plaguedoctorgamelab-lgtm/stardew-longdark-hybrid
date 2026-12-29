"""Stand-in pictures for River and Swamp (M3 piece 5), until Mark's sheets
come: he draws the region's places after playing it. Written to
art/placeholder/; a finished picture of the same name in art/final/ wins with
no other change.

    python -I tools/river_and_swamp_placeholders.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "placeholder")
# stand-in: (the picture it borrows, its shade, the size of one frame, if it is a sheet)
BORROWED = {
    "item_gate_wheel": ("item_stones", (0.75, 0.6, 0.55), None),
    "item_peat": ("item_firewood", (0.4, 0.35, 0.35), None),
    "building_trapper_shack_broken": ("building_boathouse_broken", (0.75, 0.85, 0.75), None),
    "building_trapper_shack_repaired": ("building_boathouse_repaired", (0.8, 0.9, 0.8), None),
    "int_pump": ("obj_water_pump", (1.0, 1.0, 1.0), None),
    "obj_water_gate": ("obj_bridge_post", (0.6, 0.55, 0.55), None),
    "obj_water_gate_wheel": ("obj_bridge_post", (0.95, 0.65, 0.55), None),
    "obj_board_pile": ("obj_plank_pile", (0.85, 0.9, 0.85), None),
    "obj_lick_stake": ("obj_bridge_post", (0.7, 0.65, 0.5), None),
    "obj_lick_rope": ("obj_bridge_post", (1.1, 1.0, 0.8), None),
    "obj_lick_log": ("obj_plank_pile", (0.6, 0.55, 0.5), None),
    "obj_lick_seat": ("obj_plank_pile", (1.1, 1.0, 0.85), None),
    "obj_lick_moose": ("creature_gord_moose", (0.85, 0.85, 0.85), (48, 48)),
    "obj_crib_logs": ("obj_plank_pile", (0.75, 0.7, 0.7), None),
    "obj_peat_bank": ("obj_boulder", (0.4, 0.33, 0.3), None),
    "obj_peat_cut": ("obj_boulder", (0.25, 0.2, 0.2), None),
    "obj_peat_wet": ("obj_plank_pile", (0.3, 0.27, 0.3), None),
    "obj_peat_stack": ("obj_plank_pile", (0.45, 0.38, 0.35), None),
    "obj_follow_light": ("obj_wisp_lantern", (1.2, 1.15, 0.8), (16, 32)),
}


# The visitors at the rope at dusk: the game's own visitor layers, from behind.
VISITORS = (("visitor_hat_cap", (0.9, 0.5, 0.4)), ("visitor_hat_beanie", (0.5, 0.7, 0.9)), ("visitor_hat_wide", (0.9, 0.8, 0.5)))
PERSON = (16, 24)
FROM_BEHIND = 2     # the sheet's row


def visitors():
    pw, ph = PERSON
    w = pw * len(VISITORS)
    out = bytearray(w * ph * 4)
    for k, (hat, shade) in enumerate(VISITORS):
        for layer in ("visitor_body", "visitor_pants", "visitor_hair", hat):
            sw, _, px = read_png(os.path.join(ROOT, "art", "final", layer + ".png"))
            for y in range(ph):
                for x in range(pw):
                    i = ((FROM_BEHIND * ph + y) * sw + x) * 4
                    if px[i + 3]:
                        o = (y * w + k * pw + x) * 4
                        tint = shade if layer != "visitor_body" else (1.0, 1.0, 1.0)
                        out[o:o + 4] = bytes([min(255, int(px[i + n] * tint[n])) for n in range(3)] + [px[i + 3]])
    write_png(os.path.join(OUT, "obj_lick_visitors.png"), w, ph, out)


def main():
    visitors()
    for name, (source, shade, frame) in BORROWED.items():
        w, h, px = read_png(os.path.join(ROOT, "art", "final", source + ".png"))
        if frame:       # the first picture of a sheet: (wide, high)
            fw, fh = frame
            px = bytearray(b"".join(bytes(px[y * w * 4:(y * w + fw) * 4]) for y in range(fh)))
            w, h = fw, fh
        for i in range(0, len(px), 4):
            for n in range(3):
                px[i + n] = min(255, int(px[i + n] * shade[n]))
        write_png(os.path.join(OUT, name + ".png"), w, h, px)
    print("river and swamp placeholders: " + ", ".join(BORROWED))


if __name__ == "__main__":
    main()
