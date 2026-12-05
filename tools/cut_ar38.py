"""Cuts Mark's Art Request 38 sheets (Hester and Books) into game pictures,
straight into art/final/ (and a copy in art/placeholder/).

The sheets are see-through with a soft half-clear glow round each piece:
only pixels at least ACUT opaque count as drawn (as for AR37). Each piece's
box comes from a listing of the sheet's drawn blobs; it is trimmed to what
is drawn, then fitted into its game size standing on the bottom middle.

Mark's sheets, as sent (5 December 2026):
  raw_ar38_1  H6: book covers, two pictures, town details
  raw_ar38_2  H3: the shop's furniture and Hester's flat
  raw_ar38_3  H2: Quill & Cobweb outside, day and night, the crow bell, badge
  raw_ar38_4  H1: Hester's walk sheet and faces, Margin, the pin, a town map
  raw_ar38_5  H5: the Research page, the folder, twelve old photographs
  raw_ar38_6  H4: the Historical Society, its furniture, six old maps

Hester's and Margin's walk rows are drawn facing down, left, right, up; the
game's sheets go down, right, up, left.

Run: python -I tools/cut_ar38.py
"""
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402
import cut_ar21_people as P  # noqa: E402
from pngio import write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art", "raw")
ACUT = 200
MADE = []


def sheet(n, cut=ACUT):
    s = C.Sheet(os.path.join(RAW, "raw_ar38_%d.png" % n))
    for k in range(3, len(s.px), 4):
        if s.px[k] < cut:
            s.px[k] = 0
    return s


def piece(s, box, name, w, h):
    C.cut_piece(s, K.drawn(s, box), name, w, h)
    MADE.append(name)


def picture(s, box, name, h, w=None):
    """A whole picture, stretched to fill, keeping its shape at height h."""
    box = K.drawn(s, box)
    x0, y0, x1, y1 = box
    if w is None:
        w = max(1, round(h * (x1 - x0) / (y1 - y0)))
    K.fill(s, box, name, w, h)
    MADE.append(name)


# --- H1: Hester and Margin -------------------------------------------------------------------

HESTER_ROWS = [  # Mark's rows: down, left, right, up
    [[42, 18, 114, 156], [150, 18, 216, 156], [252, 18, 318, 156], [354, 18, 426, 156]],
    [[30, 162, 108, 294], [132, 162, 210, 294], [234, 162, 312, 294], [342, 162, 420, 294]],
    [[30, 300, 108, 432], [138, 300, 216, 432], [246, 300, 318, 432], [348, 300, 426, 432]],
    [[36, 444, 108, 582], [144, 444, 210, 582], [246, 444, 318, 582], [348, 444, 426, 582]],
]
MARGIN_ROWS = [
    [[48, 618, 90, 714], [144, 618, 192, 714], [240, 618, 288, 720], [342, 618, 384, 720]],
    [[24, 720, 102, 798], [120, 726, 204, 798], [222, 720, 306, 798], [318, 726, 402, 798]],
    [[30, 822, 114, 894], [132, 822, 210, 894], [228, 822, 312, 894], [330, 822, 414, 894]],
    [[48, 912, 90, 1008], [150, 912, 192, 1008], [246, 912, 288, 1002], [348, 912, 390, 1008]],
]
GAME_ORDER = [0, 2, 3, 1]   # the game's rows: down, right, up, left
FACES = [("neutral", [450, 18, 714, 360]), ("happy", [726, 18, 990, 360]), ("sly", [1002, 18, 1254, 360]), ("flustered", [1260, 18, 1524, 360])]


def do_hester():
    sh = P.Sheet("raw_ar38_4.png")
    boxes = []
    for r in GAME_ORDER:
        for b in HESTER_ROWS[r]:
            boxes.append(P.bbox(sh, tuple(b)))
    pic = P.person(sh, boxes, 27)
    data = bytearray(64 * 128 * 4)
    for y in range(128):
        for x in range(64):
            c = pic[y][x]
            if c:
                data[(y * 64 + x) * 4:(y * 64 + x) * 4 + 4] = bytes(c)
    write_png(os.path.join(ROOT, "art", "final", "npc_hester.png"), 64, 128, bytes(data))
    MADE.append("npc_hester")
    s = sheet(4)
    for face, box in FACES:
        piece(s, box, "portrait_hester_" + face, 64, 64)
    rows = [[K.drawn(s, b) for b in MARGIN_ROWS[r]] for r in GAME_ORDER]
    C.cut_animal(s, rows, "npc_margin", 16, 16)
    MADE.append("npc_margin")
    piece(s, [468, 600, 546, 726], "margin_sit", 16, 16)
    piece(s, [444, 756, 558, 840], "margin_sleep", 16, 16)
    piece(s, [456, 876, 546, 1008], "board_pin_hester", 8, 8)
    picture(s, [582, 396, 1524, 1014], "page_town_map", 155)


# --- H2: Quill & Cobweb outside -------------------------------------------------------------

def do_outside():
    s = sheet(3)
    piece(s, [60, 24, 576, 990], "town_quill_cobweb", 80, 150)
    piece(s, [618, 24, 1140, 990], "town_quill_cobweb_night", 80, 150)
    piece(s, [1260, 132, 1434, 348], "det_brass_crow", 16, 16)
    piece(s, [1260, 384, 1476, 600], "det_brass_crow_clack", 16, 16)
    piece(s, [1248, 678, 1476, 888], "clip_quill_cobweb", 16, 16)


# --- H3: inside, and Hester's flat -------------------------------------------------------------

INSIDE = [
    ("int_qc_tall_shelf", [60, 6, 402, 294], 48, 48),
    ("int_qc_tall_shelf_b", [450, 0, 762, 294], 48, 48),
    ("int_qc_ladder", [810, 30, 1008, 294], 16, 32),
    ("int_qc_counter", [1044, 18, 1500, 300], 48, 32),
    ("int_qc_reading_chair", [30, 324, 384, 588], 40, 32),
    ("int_qc_stair", [420, 324, 732, 588], 32, 32),
    ("int_qc_bay_window", [780, 324, 1098, 594], 48, 40),
    ("int_qc_bay_window_fog", [1176, 324, 1494, 594], 48, 40),
    ("int_qc_display_table", [72, 606, 378, 822], 32, 24),
    ("int_qc_candles", [480, 636, 660, 810], 16, 16),
    ("int_qc_cobweb_corner", [810, 636, 1020, 792], 16, 16),
    ("int_hf_bed", [1170, 600, 1482, 822], 48, 40),
    ("int_hf_book_stacks", [108, 840, 306, 1020], 24, 24),
    ("int_hf_window", [438, 834, 678, 1020], 32, 32),
    ("int_hf_stove", [816, 798, 1002, 1020], 24, 32),
    ("int_hf_armchair", [1152, 822, 1392, 1020], 32, 32),
]


def do_inside():
    s = sheet(2)
    for name, box, w, h in INSIDE:
        piece(s, box, name, w, h)


# --- H4: the Historical Society -----------------------------------------------------------------

MAPS = ["survey_1902", "hiking_club", "fire", "fishing", "creek", "badgers"]
MAP_X = [(12, 264), (276, 528), (534, 780), (786, 1026), (1038, 1278), (1290, 1530)]


def do_society():
    s = sheet(6)
    piece(s, [6, 12, 582, 390], "town_historical_society", 128, 96)
    piece(s, [582, 186, 804, 390], "clip_historical", 16, 16)
    piece(s, [810, 54, 1122, 390], "int_hs_archive_shelf", 32, 48)
    piece(s, [1146, 84, 1524, 390], "int_hs_map_drawers", 48, 40)
    piece(s, [18, 414, 528, 744], "int_hs_desk", 48, 32)
    piece(s, [576, 432, 1014, 744], "int_hs_photos_wall", 32, 24)
    piece(s, [1056, 462, 1518, 744], "int_hs_display_case", 48, 32)
    for m, (x0, x1) in zip(MAPS, MAP_X):
        picture(s, [x0, 786, x1, 1008], "int_map_" + m, 22)
        picture(s, [x0, 786, x1, 1008], "map_big_" + m, 96)


# --- H5: research and old photographs --------------------------------------------------------------

PHOTOS = [("founding", [816, 36, 1188, 264]), ("bandstand", [1236, 36, 1602, 264]),
          ("old_bridge", [18, 294, 390, 522]), ("first_rangers", [426, 294, 792, 522]), ("survey_party", [822, 294, 1188, 522]), ("homestead", [1224, 294, 1596, 522]),
          ("hiking_club", [18, 546, 402, 762]), ("logging", [432, 546, 798, 756]), ("fire_tower", [828, 546, 1194, 762]), ("main_street", [1230, 546, 1596, 762]),
          ("fair", [276, 780, 762, 960]), ("lake_boat", [858, 780, 1338, 960])]


def do_research():
    s = sheet(5)
    picture(s, [48, 12, 372, 264], "page_research", 117)
    piece(s, [474, 30, 738, 258], "icon_research_folder", 16, 16)
    for name, box in PHOTOS:
        picture(s, box, "photo_" + name, 40)


# --- H6: books and town details -------------------------------------------------------------------

COVERS = [("item_book_ghost_story", [54, 30, 252, 258]), ("item_book_childrens", [282, 24, 480, 252]),
          ("item_book_pennywhistle_1", [510, 30, 690, 252]), ("item_book_pennywhistle_2", [714, 30, 894, 252]),
          ("item_book_pennywhistle_3", [918, 30, 1098, 252]), ("item_book_pennywhistle_4", [1122, 30, 1302, 252]),
          ("item_book_plain", [1326, 30, 1500, 252])]
DETAILS = [("det_paper_crow", [18, 768, 252, 972], 16, 16), ("det_shop_key", [282, 768, 480, 984], 16, 16),
           ("det_chalkboard_purple", [480, 738, 750, 996], 24, 24), ("det_returned_book", [750, 762, 960, 978], 16, 16),
           ("det_candle_in_window", [978, 738, 1230, 990], 16, 16), ("det_pressed_leaf_book", [1248, 774, 1524, 972], 16, 16)]


def do_books():
    s = sheet(1)
    for name, box in COVERS:
        piece(s, box, name, 16, 16)
    for name, box, w, h in DETAILS:
        piece(s, box, name, w, h)
    s = sheet(1, 1)
    picture(s, [12, 288, 762, 702], "vig_st_hester", 135)
    picture(s, [774, 288, 1524, 702], "vig_qc_candlelight", 135)


def main():
    for step in (do_hester, do_outside, do_inside, do_society, do_research, do_books):
        step()
    final = os.path.join(ROOT, "art", "final")
    hold = os.path.join(ROOT, "art", "placeholder")
    # The game's other moods: sad is her flustered face, surprised her sly one.
    for frm, to in (("flustered", "sad"), ("sly", "surprised")):
        shutil.copyfile(os.path.join(final, "portrait_hester_%s.png" % frm), os.path.join(final, "portrait_hester_%s.png" % to))
        MADE.append("portrait_hester_" + to)
    for name in MADE:
        shutil.copyfile(os.path.join(final, name + ".png"), os.path.join(hold, name + ".png"))
    print("cut %d pictures" % len(MADE))


if __name__ == "__main__":
    main()
