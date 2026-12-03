"""Cuts Mark's Art Request 37 sheets (Talking and Favors) into game pictures,
straight into art/final/ (and a copy in art/placeholder/).

Most sheets have see-through backgrounds with a soft half-clear glow: only
pixels at least ACUT opaque count as drawn. Each piece is found by a box
placed by hand round it (from a listing of the sheet's drawn blobs), trimmed
to what is drawn, then fitted into its game size standing on the bottom
middle. The welcome tokens sit on cream cards, which are cleared.

Dot's walk sheet: Mark drew the rows facing down, up, left, right; the
game's sheets go down, right, up, left.
The ranger's wave: two frames for each facing, as a 32 x 128 sheet.
The Spend time pictures keep Mark's shape (taller than the screen is wide);
the vignette screen frames them.

Run: python -I tools/cut_ar37.py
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


def sheet(tag, cut=ACUT):
    s = C.Sheet(os.path.join(RAW, "raw_ar37_%s.png" % tag))
    for k in range(3, len(s.px), 4):
        if s.px[k] < cut:
            s.px[k] = 0
    return s


def piece(s, box, name, w, h):
    C.cut_piece(s, K.drawn(s, box), name, w, h)
    MADE.append(name)


def picture(s, box, name, h, w=None):
    """A whole picture, stretched to fill, keeping its shape at height h."""
    x0, y0, x1, y1 = box
    if w is None:
        w = max(1, round(h * (x1 - x0) / (y1 - y0)))
    K.fill(s, box, name, w, h)
    MADE.append(name)


def card(s, box, name, w, h):
    """An icon drawn on a cream card: the card is cleared first."""
    K.clear_cream(s, box)
    piece(s, box, name, w, h)


# --- T1: Dot and the post office -------------------------------------------------------------

ROWS_Y = [(6, 156), (156, 306), (306, 450), (450, 600)]   # Mark's rows: down, up, left, right
GAME_ORDER = [0, 3, 1, 2]                                  # the game's: down, right, up, left
COLS_X = [(318, 420), (480, 582), (640, 744), (800, 900)]


def walk_sheet(sh, name, height):
    boxes = []
    for r in GAME_ORDER:
        y0, y1 = ROWS_Y[r]
        for x0, x1 in COLS_X:
            boxes.append(P.bbox(sh, (x0, y0, x1, y1)))
    pic = P.person(sh, boxes, height)
    data = bytearray(64 * 128 * 4)
    for y in range(128):
        for x in range(64):
            c = pic[y][x]
            if c:
                data[(y * 64 + x) * 4:(y * 64 + x) * 4 + 4] = bytes(c)
    write_png(os.path.join(ROOT, "art", "final", name + ".png"), 64, 128, bytes(data))
    MADE.append(name)


def do_post_office():
    walk_sheet(P.Sheet("raw_ar37_1_post_office.png"), "npc_dot", 27)
    s = sheet("1_post_office")
    piece(s, [996, 18, 1224, 294], "portrait_dot_neutral", 64, 64)
    piece(s, [996, 300, 1224, 570], "portrait_dot_happy", 64, 64)
    piece(s, [30, 612, 348, 792], "int_post_parcel_shelf", 48, 32)
    piece(s, [384, 594, 732, 804], "int_post_sorting_desk", 48, 32)
    piece(s, [744, 624, 1014, 798], "int_post_mail_sacks", 32, 32)
    piece(s, [1038, 618, 1194, 798], "int_post_scales", 16, 16)
    piece(s, [1224, 600, 1452, 798], "obj_parcel_cubby", 24, 24)
    piece(s, [276, 804, 414, 1014], "obj_post_box", 16, 32)
    piece(s, [498, 918, 600, 990], "item_parcel_small", 16, 16)
    piece(s, [690, 888, 840, 990], "item_parcel_medium", 16, 16)
    piece(s, [930, 858, 1122, 990], "item_parcel_large", 16, 16)


# --- T2: the wave and the signs ---------------------------------------------------------------

WAVE = {   # the game's rows: down, right, up, left; two frames each
    0: [[174, 12, 384, 336], [474, 12, 696, 336]],
    1: [[804, 12, 1014, 336], [1128, 12, 1356, 336]],
    2: [[174, 372, 378, 708], [480, 372, 702, 708]],
    3: [[798, 372, 1020, 708], [1122, 372, 1350, 708]],
}


def do_wave_signs():
    s = sheet("2_wave_signs")
    boxes = [K.drawn(s, WAVE[r][f]) for r in range(4) for f in range(2)]
    tallest = max(b[3] - b[1] for b in boxes)
    scale = 30.0 / tallest
    w, h = 32, 128
    px = bytearray(w * h * 4)
    for k, b in enumerate(boxes):
        r, f = divmod(k, 2)
        C.shrink(s, b, scale, 16, 32, px, f * 16, r * 32, w)
    C.save("ranger_wave", w, h, px)
    MADE.append("ranger_wave")
    piece(s, [126, 750, 382, 992], "emote_wave", 16, 16)
    piece(s, [426, 804, 624, 960], "sign_news", 16, 16)
    piece(s, [684, 774, 900, 984], "sign_favor", 16, 16)
    piece(s, [984, 792, 1146, 984], "sign_thanks", 16, 16)
    piece(s, [1236, 780, 1362, 976], "sign_odd", 16, 16)


# --- T3: boards, Topics and the Gazette --------------------------------------------------------

PINS = ["wren", "rosa", "teo", "marge", "nell", "agnes", "bev", "gus", "sol", "lyle", "esme", "pip", "dot"]
PIN_X = [768, 828, 882, 942, 1002, 1062, 1116, 1176, 1236, 1290, 1350, 1404, 1464]


def do_boards():
    s = sheet("3_boards")
    note = s
    s = sheet("3_boards")
    for y in range(20, 266):
        for x in range(516, 740):
            s.clear(x, y)
    piece(s, [12, 138, 570, 954], "town_notice_board", 32, 32)
    piece(s, [12, 138, 570, 954], "obj_town_board", 48, 48)
    piece(note, [522, 30, 732, 258], "board_note", 16, 16)
    for p, x in zip(PINS, PIN_X):
        piece(s, [x, 110, x + 48, 202], "board_pin_" + p, 8, 8)
    picture(s, [558, 300, 1062, 966], "page_topics", 120)
    picture(s, [1080, 336, 1524, 918], "page_gazette", 120)


# --- T4: the Who's Who and the welcome tokens ----------------------------------------------------

TOKENS = [("token_coffee_voucher", [6, 762, 258, 1014]), ("token_plate", [264, 762, 507, 1014]), ("token_library_card", [513, 762, 755, 1014]),
          ("token_sighting_form", [760, 762, 1038, 1014]), ("token_cubby_key", [1044, 762, 1272, 1014]), ("token_spare", [1278, 762, 1530, 1014])]


def do_whos_who():
    s = sheet("4_whos_who", 1)
    picture(s, [8, 8, 1156, 748], "page_whos_who", 155, 240)
    picture(s, [1164, 60, 1524, 606], "page_whos_who_frame", 36)
    for name, box in TOKENS:
        card(s, [box[0] + 18, box[1] + 18, box[2] - 18, box[3] - 18], name, 16, 16)


# --- T5: hearts ------------------------------------------------------------------------------------

def do_hearts():
    s = sheet("7_hearts")
    for name, box in [("ui_heart_quarter", [72, 156, 540, 564]), ("ui_heart_half", [594, 156, 1056, 564]),
                      ("ui_heart_three", [1116, 156, 1578, 564]), ("ui_heart_locked", [1632, 156, 2100, 564])]:
        K.fill(s, K.drawn(s, box), name, 8, 8)
        MADE.append(name)


# --- T6: the Spend time pictures --------------------------------------------------------------------

SPEND_A = [("wren", [14, 14, 358, 532]), ("rosa", [380, 14, 718, 532]), ("teo", [740, 14, 1072, 532]), ("marge", [1094, 14, 1432, 532]),
           ("nell", [14, 560, 472, 1054]), ("agnes", [500, 560, 958, 1054]), ("bev", [980, 560, 1432, 1054])]
SPEND_B = [("gus", [20, 98, 352, 538]), ("sol", [380, 98, 712, 538]), ("lyle", [740, 98, 1072, 538]), ("esme", [1100, 98, 1432, 538]),
           ("pip", [20, 614, 472, 1030]), ("dot", [500, 614, 952, 1030]), ("trip", [980, 614, 1432, 1030])]


def do_spend():
    for tag, rows in (("5_spend_a", SPEND_A), ("8_spend_b", SPEND_B)):
        s = sheet(tag, 1)
        for who, box in rows:
            picture(s, box, "vig_st_" + who, 135)


# --- T7: postcards, the Hour and new items ------------------------------------------------------------

CARDS = [("kettle_pond", [10, 10, 380, 224]), ("outlook", [394, 10, 758, 224]), ("old_cabin", [778, 10, 1142, 224]), ("static_tower", [1156, 10, 1526, 224]),
         ("river_landing", [10, 238, 380, 440]), ("logging_camp", [394, 238, 758, 440]), ("beaver_ponds", [778, 238, 1142, 440]),
         ("lantern_night", [1156, 238, 1526, 440]), ("midsummer", [10, 454, 380, 656]), ("samhain", [394, 454, 758, 656]),
         ("big_foot_supper", [778, 454, 1142, 650])]


def do_postcards():
    s = sheet("6_postcards", 1)
    for k, box in CARDS:
        picture(s, box, "pc_" + k, 16, 24)
        picture(s, box, "pc_big_" + k, 54, 96)
    picture(s, [10, 676, 884, 1004], "vig_humdrum_hour", 135, 240)
    s = sheet("6_postcards")
    piece(s, [1158, 468, 1302, 636], "item_camp_radio", 16, 16)
    piece(s, [1308, 486, 1416, 642], "item_wild_mint", 16, 16)
    piece(s, [1420, 492, 1530, 636], "item_cedar_bough", 16, 16)
    piece(s, [912, 672, 1122, 816], "item_bunting", 16, 16)
    piece(s, [1158, 666, 1356, 822], "item_weathervane", 16, 16)
    piece(s, [1392, 666, 1506, 816], "item_copper_fox", 16, 16)
    piece(s, [960, 840, 1464, 984], "map_rumor_label", 48, 14)


# --- T8: town details ----------------------------------------------------------------------------------

DETAILS = [("hat_on_bench", [30, 30, 354, 258], 24, 16), ("grey_cat", [396, 54, 750, 252], 24, 16), ("bicycle", [780, 12, 1140, 252], 24, 16),
           ("flower_box", [1194, 12, 1506, 258], 16, 16), ("hopscotch", [18, 282, 354, 504], 24, 16), ("newspaper_bundle", [396, 282, 744, 510], 16, 16),
           ("glove_on_fence", [780, 282, 1140, 504], 16, 16), ("footprints", [1182, 288, 1524, 504], 32, 16), ("small_raincloud", [54, 522, 330, 760], 24, 24),
           ("snow_globe", [456, 522, 696, 768], 16, 16), ("pressed_leaf", [834, 528, 1074, 756], 16, 16), ("book_on_shelf", [1182, 534, 1506, 756], 16, 16),
           ("cups_in_a_row", [6, 834, 384, 972], 24, 12), ("puddle", [396, 792, 756, 1008], 24, 16), ("leaves_pile", [774, 780, 1140, 1008], 24, 16),
           ("weathervane_roof", [1164, 780, 1530, 1014], 24, 16)]


def do_details():
    s = sheet("9_details")
    for name, box, w, h in DETAILS:
        piece(s, box, "det_" + name, w, h)


def main():
    for step in (do_post_office, do_wave_signs, do_boards, do_whos_who, do_hearts, do_spend, do_postcards, do_details):
        step()
    final = os.path.join(ROOT, "art", "final")
    hold = os.path.join(ROOT, "art", "placeholder")
    for name in MADE:
        shutil.copyfile(os.path.join(final, name + ".png"), os.path.join(hold, name + ".png"))
    print("cut %d pictures" % len(MADE))


if __name__ == "__main__":
    main()
