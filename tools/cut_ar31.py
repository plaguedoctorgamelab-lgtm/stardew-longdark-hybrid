"""Cuts the Phase 6b art into game pictures: Mark's AR28 sheets G4 to G7
(waves 2 to 4 and the new pieces at old sites) and his Art Request 31
sheets H1 to H4 (the shelters' insides, site pieces, the sprites' goods and
two visitors). The same tools as cut_ar28.py and cut_ar30.py.

All these sheets have a real transparent background, so only alpha decides
what's drawn. Boxes are in the sheets' own pixels.

Run: python -I tools/cut_ar31.py <folder with raw_ar28_G*.png and raw_ar31_H*.png>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar28 as K  # noqa: E402
import cut_ar30 as P  # noqa: E402


def load31(folder, tag, thr=200):
    s = C.Sheet(os.path.join(folder, "raw_ar31_%s.png" % tag))
    for k in range(3, len(s.px), 4):
        if s.px[k] < thr:
            s.px[k] = 0
    return s


def piece(s, box, name, fw, fh):
    C.cut_piece(s, K.drawn_box(s, box), name, fw, fh)


def strip(s, boxes, name, fw, fh):
    C.cut_frames(s, [K.drawn_box(s, b) for b in boxes], name, fw, fh)


def grid(s, xs, ys, cw, ch):
    """Boxes of a sheet laid out on a grid: one row of boxes per y."""
    return [[[x, y, x + cw, y + ch] for x in xs] for y in ys]


# --- AR28 G4: wave 2 -----------------------------------------------------------------------

def do_G4(folder):
    s = K.load(folder, "G4_wave2")
    piece(s, [14, 50, 243, 278], "obj_beach_umbrella", 16, 32)
    piece(s, [262, 149, 600, 276], "obj_swim_float", 32, 16)
    piece(s, [613, 88, 797, 278], "obj_sign_skating", 32, 32)
    piece(s, [825, 4, 1047, 286], "building_tower2_repaired", 72, 112)
    piece(s, [1072, 0, 1291, 293], "building_tower2_broken", 72, 112)
    strip(s, [[13, 321, 310, 527], [324, 321, 618, 528]], "obj_hot_spring", 48, 32)
    strip(s, [[632, 342, 913, 530], [926, 344, 1206, 530]], "obj_hot_spring_bear", 48, 32)
    piece(s, [1221, 309, 1512, 549], "obj_spa_timetable", 32, 32)
    strip(s, [[16, 557, 278, 766], [296, 556, 555, 766], [572, 558, 831, 766], [848, 558, 1112, 766]], "obj_upfalls_day", 80, 64)
    strip(s, [[16, 788, 278, 1004], [295, 788, 556, 1005], [573, 787, 831, 1005], [848, 787, 1115, 1004]], "obj_upfalls_night", 80, 64)
    strip(s, [[1170, 610, 1220, 690], [1255, 610, 1305, 690], [1345, 610, 1395, 690], [1433, 610, 1489, 690]], "creature_wisp", 8, 12)
    piece(s, [1142, 773, 1519, 996], "obj_fen_pool", 48, 32)


# --- AR28 G5: wave 3 -----------------------------------------------------------------------

def do_G5(folder):
    s = K.load(folder, "G5_wave3")
    piece(s, [15, 44, 304, 257], "obj_mushroom_ring", 64, 48)
    piece(s, [341, 30, 640, 257], "obj_mushroom_ring_night", 64, 48)
    piece(s, [650, 16, 924, 277], "obj_sprite_stall_1", 32, 32)
    piece(s, [951, 31, 1225, 277], "obj_sprite_stall_2", 32, 32)
    piece(s, [1252, 16, 1515, 277], "obj_sprite_stall_3", 32, 32)
    # The sprites: four rows of four, green and pink.
    ys = [312, 378, 444, 512]
    green = [[K.drawn_box(s, b) for b in r] for r in grid(s, [18, 85, 149, 214], ys, 62, 62)]
    pink = [[K.drawn_box(s, b) for b in r] for r in grid(s, [304, 371, 434, 499], ys, 62, 62)]
    K.sheet_rows(s, green, 16, 16, "npc_sprite")
    K.sheet_rows(s, pink, 16, 16, "npc_sprite_b")
    piece(s, [572, 313, 805, 565], "obj_raccoon_tent_1", 32, 32)
    piece(s, [814, 313, 1051, 565], "obj_raccoon_tent_2", 32, 32)
    piece(s, [1062, 337, 1226, 550], "npc_raccoon_mayor_big", 32, 40)
    mayor = [[K.drawn_box(s, b) for b in r] for r in grid(s, [1247, 1317, 1387, 1457], [305, 377, 455, 525], 66, 68)]
    K.sheet_rows(s, mayor, 16, 16, "npc_raccoon_mayor")
    piece(s, [15, 600, 372, 870], "obj_sign_raccoon_camp", 48, 32)
    strip(s, [[8, 915, 108, 1022], [110, 915, 208, 1022], [210, 915, 308, 1022], [310, 900, 412, 1022]], "npc_elf", 16, 16)
    piece(s, [425, 590, 952, 1000], "obj_elf_doors", 64, 48)
    piece(s, [960, 700, 1088, 945], "obj_ring_stone", 16, 32)
    piece(s, [1096, 623, 1248, 949], "obj_ring_stone_tall", 16, 48)
    piece(s, [1256, 705, 1392, 949], "obj_tooth_stone", 16, 32)
    piece(s, [1396, 705, 1524, 949], "obj_tooth_stone_glow", 16, 32)


# --- AR28 G6: wave 4 -----------------------------------------------------------------------

def do_G6(folder):
    s = K.load(folder, "G6_wave4")
    boxes = [[18, 17, 374, 347], [398, 17, 755, 347], [779, 17, 1145, 347], [1159, 17, 1528, 347]]
    strip(s, boxes, "building_lighthouse_night", 96, 88)
    # The day picture: the first frame with its beam taken out.
    C.cut_piece(s, K.drawn_box(s, boxes[0]), "_tmp_lh", 96, 88)
    src = os.path.join(C.FINAL, "_tmp_lh.png")
    t = C.Sheet(src)
    out = bytearray(t.px)
    for y in range(t.h):
        for x in range(t.w):
            i = (y * t.w + x) * 4
            r, g, b, a = out[i:i + 4]
            if a and r > 200 and g > 190 and 90 < b < 200 and not (39 <= x <= 57 and y < 30):
                out[i + 3] = 0
    C.save("building_lighthouse", t.w, t.h, out)
    os.remove(src)
    piece(s, [9, 360, 528, 672], "building_nose_cave", 80, 48)
    piece(s, [555, 472, 850, 667], "obj_island_rock_1", 32, 32)
    piece(s, [875, 475, 1206, 667], "obj_island_rock_2", 32, 32)
    piece(s, [1231, 438, 1527, 666], "obj_island_rock_3", 32, 32)
    piece(s, [74, 686, 656, 1000], "creature_bigfoot_glimpse", 80, 44)
    piece(s, [733, 734, 1453, 1001], "obj_bigfoot_prints", 80, 32)


# --- AR28 G7: new pieces at old sites -------------------------------------------------------

def do_G7(folder):
    s = K.load(folder, "G7_old_sites")
    piece(s, [470, 16, 1304, 426], "ui_radio_dial", 128, 64)
    piece(s, [66, 469, 679, 871], "obj_fishing_dock", 48, 32)
    piece(s, [718, 464, 1033, 871], "obj_coin_telescope", 24, 32)
    piece(s, [1083, 464, 1709, 871], "obj_woodshed", 48, 32)


# --- AR31 -------------------------------------------------------------------------------------

def do_H1(folder):
    s = load31(folder, "H1_insides")
    xs = [158, 435, 714]
    K.tiles(s, [[x, 34, x + 193, 227] for x in xs], [("interior_floor_treering", 3)])
    K.tiles(s, [[x, 255, x + 191, 423] for x in [159, 438, 717]], [("interior_wall_hollow", 3)])
    K.tiles(s, [[x, 451, x + 191, 611] for x in [159, 438, 717]], [("interior_wall_hollow_base", 3)])
    K.tiles(s, [[x, 640, x + 191, 800] for x in [159, 438, 717]], [("interior_wall_stone", 3)])
    K.tiles(s, [[x, 829, x + 191, 989] for x in [159, 438, 717]], [("interior_wall_stone_base", 3)])
    piece(s, [993, 79, 1433, 480], "int_round_door", 32, 32)
    piece(s, [993, 560, 1433, 967], "int_bunk", 32, 32)


def do_H2(folder):
    s = load31(folder, "H2_site_pieces")
    piece(s, [42, 12, 742, 385], "obj_bear_den", 64, 32)
    piece(s, [822, 28, 1424, 386], "obj_upfalls_ledge", 64, 40)
    strip(s, [[100, 457, 189, 630], [281, 457, 374, 631]], "obj_wisp_lantern", 16, 32)
    piece(s, [281, 457, 374, 631], "item_wisp_lantern", 16, 16)
    piece(s, [453, 416, 680, 640], "obj_leftovers_bin", 24, 24)
    piece(s, [766, 469, 863, 638], "obj_elf_mailbox", 16, 24)
    strip(s, [[63, 705, 303, 968], [345, 679, 581, 968]], "patron_lost", 32, 32)
    piece(s, [679, 757, 855, 947], "item_lighthouse_logbook", 16, 16)
    piece(s, [979, 427, 1491, 957], "int_lamp_room", 64, 64)


H3 = [["item_starlight_jar", "item_dew_pearl", "item_moonmoss", "item_echo_shell", "item_thistle_silk"],
      ["item_lost_button", "item_odd_sock", "item_bottle_cap", "item_lost_mitten", "item_mushroom_lantern"]]


def do_H3(folder):
    s = load31(folder, "H3_goods")
    rows = C.rows_of(C.pieces(s, 6))
    for names, row in zip(H3, rows):
        for name, b in zip(names, row):
            C.cut_piece(s, b, name, 16, 16)


def do_H4(folder):
    s = load31(folder, "H4_visitors")
    P.person(s, [215, 35, 607, 1011], "patron_swimmer")
    P.person(s, [901, 8, 1305, 1011], "patron_skater")


def guide_sheets():
    """The guide's sheets for the new creatures: the animals' layout, a row
    of frames for each of three facings (from the pictures cut above)."""
    from pngio import read_png
    for src, name, fw, fh in (("creature_wisp", "animal_wisp", 8, 12), ("npc_elf", "animal_elf", 16, 16), ("npc_sprite", "animal_sprite_folk", 16, 16)):
        w, h, px = read_png(os.path.join(C.FINAL, src + ".png"))
        row = bytes(px[:w * fh * 4])
        C.save(name, w, fh * 3, bytearray(row * 3))


def main():
    folder = sys.argv[1]
    for f in (do_G4, do_G5, do_G6, do_G7, do_H1, do_H2, do_H3, do_H4):
        f(folder)
    guide_sheets()


if __name__ == "__main__":
    main()
