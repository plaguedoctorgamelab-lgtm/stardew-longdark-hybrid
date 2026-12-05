"""Cuts Mark's Art Request 39 sheets (Gate Campground and More Food) into
game pictures, straight into art/final/ (and a copy in art/placeholder/).

As for AR37 and AR38, the sheets are see-through with a soft half-clear
glow round each piece: only pixels at least ACUT opaque count as drawn.
Each piece's box comes from a listing of the sheet's drawn blobs; it is
trimmed to what is drawn, then fitted into its game size standing on the
bottom middle. Pieces that swap for each other (tents by day and lit, the
woodpile's four levels, the bakery case's three) share one scale.

Mark's sheets, as sent (5 December 2026):
  raw_ar39_1  F5: campfire cooking, campfire meals, new stove recipes
  raw_ar39_2  F2: the pantry, the grocery deli and shelves, the bakery
  raw_ar39_3  F1: the gate campground
  raw_ar39_4  F4: food icons for the Percolator and Casa Luna
  raw_ar39_5  F3: food icons for the grocery

Run: python -I tools/cut_ar39.py
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art", "raw")
ACUT = 200
MADE = []
ICON = 32


def sheet(n, cut=ACUT):
    s = C.Sheet(os.path.join(RAW, "raw_ar39_%d.png" % n))
    for k in range(3, len(s.px), 4):
        if s.px[k] < cut:
            s.px[k] = 0
    return s


def main_box(s, box):
    """What is drawn in the box, leaving out stray specks: blobs under 2%
    of the biggest one (bits of a neighbour's glow) don't count."""
    x0, y0, x1, y1 = box
    seen = set()
    blobs = []
    for sy in range(y0, y1):
        for sx in range(x0, x1):
            if (sx, sy) in seen or not s.opaque(sx, sy):
                continue
            q = [(sx, sy)]
            seen.add((sx, sy))
            n, bx0, by0, bx1, by1 = 0, sx, sy, sx, sy
            while q:
                x, y = q.pop()
                n += 1
                bx0, by0, bx1, by1 = min(bx0, x), min(by0, y), max(bx1, x), max(by1, y)
                for xx, yy in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if x0 <= xx < x1 and y0 <= yy < y1 and (xx, yy) not in seen and s.opaque(xx, yy):
                        seen.add((xx, yy))
                        q.append((xx, yy))
            blobs.append((n, bx0, by0, bx1 + 1, by1 + 1))
    big = max(b[0] for b in blobs)
    keep = [b for b in blobs if b[0] >= big * 0.02]
    return [min(b[1] for b in keep), min(b[2] for b in keep), max(b[3] for b in keep), max(b[4] for b in keep)]


def piece(s, box, name, w, h):
    C.cut_piece(s, main_box(s, box), name, w, h)
    MADE.append(name)


def same_scale(s, items, w, h):
    """Several pieces at one scale, each its own file (they swap in game)."""
    boxes = [K.drawn(s, b) for _n, b in items]
    scale = min(min(w / (b[2] - b[0]), h / (b[3] - b[1])) for b in boxes)
    for (name, _b), box in zip(items, boxes):
        px = bytearray(w * h * 4)
        C.shrink(s, box, scale, w, h, px, 0, 0, w)
        C.save(name, w, h, px)
        MADE.append(name)


def strip(s, name, boxes, w, h):
    C.cut_frames(s, [K.drawn(s, b) for b in boxes], name, w, h)
    MADE.append(name)


def picture(s, box, name, w, h):
    K.fill(s, K.drawn(s, box), name, w, h)
    MADE.append(name)


# --- F1: the gate campground ----------------------------------------------------------------------

def do_campground():
    s = sheet(3)
    tents = [("obj_tent_a", [703, 28, 957, 178]), ("obj_tent_b", [991, 46, 1227, 178]), ("obj_tent_c", [1255, 41, 1517, 181]),
             ("obj_tent_a_lit", [703, 216, 958, 370]), ("obj_tent_b_lit", [988, 235, 1227, 370]), ("obj_tent_c_lit", [1255, 231, 1517, 373])]
    same_scale(s, tents, 32, 32)
    piece(s, [40, 386, 282, 591], "obj_water_pump", 24, 24)
    piles = [("obj_camp_woodpile_%d" % k, b) for k, b in enumerate(
        [[343, 414, 605, 579], [635, 414, 896, 579], [926, 414, 1186, 579], [1216, 414, 1478, 579]])]
    same_scale(s, piles, 32, 32)
    piece(s, [21, 639, 381, 986], "obj_camp_notice_board", 32, 32)
    same_scale(s, [("obj_camp_lantern", [389, 689, 508, 986]), ("obj_camp_lantern_lit", [535, 689, 654, 986])], 16, 32)
    s = sheet(3, 1)
    # The corner before it's built: a whole scene, shown on the build sheet.
    picture(s, [19, 16, 660, 371], "gate_corner_before", 96, 54)
    # The fireside picture, cropped to the game's 16:9.
    picture(s, [745, 605, 1461, 1008], "vig_gate_campfire", 240, 135)


# --- F2: the pantry, the grocery and the bakery -----------------------------------------------------

def do_rooms():
    s = sheet(2)
    same_scale(s, [("int_pantry_cupboard", [42, 11, 283, 346]), ("int_pantry_cupboard_open", [326, 11, 598, 346])], 32, 48)
    piece(s, [618, 19, 926, 353], "int_deli_counter", 48, 48)
    piece(s, [937, 52, 1217, 331], "int_grocery_shelf_tins", 32, 32)
    piece(s, [1244, 52, 1511, 330], "int_grocery_shelf_ramen", 32, 32)
    piece(s, [14, 406, 340, 677], "int_grocery_freezer", 32, 32)
    piece(s, [376, 361, 575, 708], "int_snack_rack", 16, 32)
    same_scale(s, [("int_bakery_case", [628, 385, 920, 692]), ("int_bakery_case_half", [935, 385, 1223, 692]),
                   ("int_bakery_case_empty", [1239, 385, 1527, 692])], 32, 32)
    piece(s, [79, 717, 374, 1007], "int_bread_basket", 24, 24)
    piece(s, [432, 724, 752, 1009], "int_pie_stand", 24, 24)
    piece(s, [816, 720, 1115, 1014], "int_rosa_special_board", 24, 24)


# --- F3: the grocery's food --------------------------------------------------------------------------

GROCERY = [
    ("item_ham_cheese_sandwich", [7, 65, 224, 276]), ("item_egg_salad_sandwich", [233, 69, 444, 273]),
    ("item_turkey_club", [456, 32, 655, 273]), ("item_grilled_cheese", [662, 86, 876, 273]),
    ("item_veggie_wrap", [887, 69, 1100, 272]), ("item_soup_cup", [1133, 9, 1288, 276]),
    ("item_mac_cheese", [5, 324, 218, 507]), ("item_prep_shepherds_pie", [226, 304, 433, 507]),
    ("item_prep_lasagna", [447, 305, 652, 507]), ("item_prep_beef_stew", [665, 304, 871, 507]),
    ("item_prep_roast_chicken", [884, 304, 1090, 507]), ("item_prep_pot_pie", [1104, 304, 1310, 507]),
    ("item_prep_pea_risotto", [9, 534, 214, 737]), ("item_prep_corn_chowder", [227, 534, 433, 737]),
    ("item_prep_pumpkin_soup", [447, 535, 652, 737]), ("item_prep_winter_chili", [665, 534, 871, 737]),
    ("item_rice", [893, 547, 1089, 741]), ("item_pasta", [1128, 537, 1285, 733]),
    ("item_onion", [19, 769, 178, 953]), ("item_potato", [209, 782, 420, 947]),
    ("item_carrot", [447, 755, 636, 947]), ("item_tinned_tomatoes", [670, 759, 811, 954]),
    ("item_bacon", [832, 772, 1082, 958]), ("item_chicken", [1097, 760, 1299, 950]),
    ("item_ramen_packet", [20, 988, 234, 1173]), ("item_cup_noodles", [289, 968, 487, 1189]),
    ("item_granola_bar", [527, 1002, 757, 1175]), ("item_jerky", [804, 988, 995, 1176]),
    ("item_dried_fruit", [1066, 991, 1275, 1176]),
]


def do_grocery():
    s = sheet(5)
    for name, box in GROCERY:
        piece(s, box, name, ICON, ICON)


# --- F4: the Percolator and Casa Luna ------------------------------------------------------------------

CAFE = [
    ("item_coffee", [97, 0, 261, 200]), ("item_hot_chocolate", [374, 0, 542, 200]),
    ("item_muffin", [641, 30, 781, 200]), ("item_trail_breakfast", [863, 8, 1086, 200]),
    ("item_croissant", [1180, 25, 1422, 200]),
    ("item_scone", [55, 210, 295, 372]), ("item_cookie", [365, 210, 565, 372]),
    ("item_brownie", [615, 210, 840, 372]), ("item_pie_slice", [885, 210, 1125, 382]),
    ("item_bread_bowl_soup", [1180, 205, 1460, 372]),
    ("item_cookie_box", [45, 380, 320, 565]), ("item_hot_cross_buns", [350, 385, 605, 550]),
    ("item_berry_tart", [650, 390, 885, 550]), ("item_pumpkin_bread", [935, 395, 1165, 555]),
    ("item_gingerbread", [1245, 378, 1420, 558]),
    ("item_tamales", [28, 570, 282, 722]), ("item_pozole", [345, 570, 566, 722]),
    ("item_enchiladas", [600, 578, 885, 722]), ("item_churros", [912, 563, 1168, 722]),
    ("item_huevos_rancheros", [1198, 570, 1476, 722]),
    ("item_breakfast_burrito", [12, 730, 250, 876]), ("item_chilaquiles", [286, 735, 560, 876]),
    ("item_carnitas_tacos", [582, 735, 872, 876]), ("item_chicken_mole", [896, 735, 1166, 850]),
    ("item_chiles_rellenos", [1190, 725, 1492, 862]),
    ("item_bean_burrito", [12, 882, 238, 1024]), ("item_chips_salsa", [256, 880, 520, 1024]),
    ("item_elote", [540, 880, 780, 1024]), ("item_flan", [780, 880, 1010, 1024]),
    ("item_mexican_hot_chocolate", [1050, 865, 1245, 1024]), ("item_rosa_special", [1280, 880, 1496, 1024]),
]


def do_cafe():
    s = sheet(4, 250)
    for name, box in CAFE:
        piece(s, box, name, ICON, ICON)


# --- F5: food in the park ------------------------------------------------------------------------------

PARK = [
    ("item_ramen_bowl", [16, 304, 285, 532]), ("item_beans_on_toast", [323, 340, 606, 532]),
    ("item_foil_potatoes", [625, 324, 898, 534]), ("item_eggs_bacon", [926, 305, 1198, 533]),
    ("item_toasted_sandwich", [1214, 327, 1516, 534]),
    ("item_smores", [34, 570, 266, 770]), ("item_smores_kit", [305, 552, 575, 769]),
    ("item_vegetable_soup", [619, 567, 881, 763]), ("item_chicken_noodle_soup", [910, 567, 1170, 762]),
    ("item_grilled_cheese_tomato", [1196, 549, 1511, 772]),
    ("item_potato_hash", [64, 787, 356, 1018]), ("item_rice_beans", [404, 796, 676, 1013]),
    ("item_baked_apples", [717, 797, 1046, 1017]),
]


def do_park():
    s = sheet(1)
    strip(s, "fx_fire_pot", [[30, 0, 268, 292], [280, 0, 512, 292]], 16, 16)
    strip(s, "fx_fire_pan", [[528, 20, 756, 287], [777, 20, 1005, 287]], 16, 16)
    piece(s, [1025, 35, 1278, 286], "fx_foil_packet", 16, 16)
    piece(s, [1314, 64, 1495, 286], "fx_smores_stick", 16, 16)
    for name, box in PARK:
        piece(s, box, name, ICON, ICON)


def main():
    for step in (do_campground, do_rooms, do_grocery, do_cafe, do_park):
        step()
    final = os.path.join(ROOT, "art", "final")
    hold = os.path.join(ROOT, "art", "placeholder")
    for name in MADE:
        shutil.copyfile(os.path.join(final, name + ".png"), os.path.join(hold, name + ".png"))
    print("cut %d pictures" % len(MADE))


if __name__ == "__main__":
    main()
