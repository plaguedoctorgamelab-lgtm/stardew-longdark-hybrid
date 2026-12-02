"""Cuts Mark's Art Request 36 sheets (Moose & Beaver, Phase 7d) into game
pictures, straight into art/final/.

Mark's six sheets have see-through backgrounds, with a soft half-clear
glow round some pieces: only pixels at least ACUT opaque count as drawn.
Each piece is found by a box placed by hand round it (from a listing of the
sheet's drawn blobs), trimmed to what is drawn, then fitted into its game
size standing on the bottom middle, as tools/cut_ar25.py does.

The two counter people are 4 x 4 walk sheets. Mark drew the rows facing
down, left, right and up; the game's sheets go down, right, up, left, so
the rows are reordered. Every frame of a person shares one scale and
stands on one row, like tools/cut_ar21_people.py.

The booth-at-night picture is wider than the screen: the middle 16:9 is
kept, centred on the ranger and the window.

Run: python -I tools/cut_ar36.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar33 as K  # noqa: E402
import cut_ar21_people as P  # noqa: E402
from pngio import write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art", "raw")
ACUT = 200


def sheet(tag):
    s = C.Sheet(os.path.join(RAW, "raw_ar36_%s.png" % tag))
    for k in range(3, len(s.px), 4):
        if s.px[k] < ACUT:
            s.px[k] = 0
    return s


def piece(s, box, name, w, h):
    C.cut_piece(s, K.drawn(s, box), name, w, h)


# --- the building --------------------------------------------------------------------------

def do_building():
    s = sheet("3_building")
    piece(s, [0, 40, 850, 700], "town_moose_beaver", 128, 112)
    piece(s, [860, 40, 1740, 700], "town_moose_beaver_night", 128, 112)
    piece(s, [1750, 20, 2172, 700], "town_mascot_statue", 32, 48)


# --- inside ---------------------------------------------------------------------------------

def do_inside():
    s = sheet("4_inside")
    piece(s, [20, 40, 480, 330], "int_mb_booth", 48, 32)
    piece(s, [485, 15, 1180, 330], "int_mb_counter", 64, 32)
    piece(s, [1185, 0, 1478, 330], "int_mb_rotisserie", 32, 32)
    piece(s, [1480, 0, 1774, 330], "int_mb_rotisserie_2", 32, 32)
    piece(s, [10, 332, 620, 712], "int_mb_menu_board", 48, 32)
    piece(s, [630, 340, 820, 712], "int_mb_coat_rack", 16, 32)
    piece(s, [830, 340, 1080, 712], "int_mb_coat_rack_winter", 16, 32)
    piece(s, [1130, 345, 1410, 530], "int_mb_farm_photo", 24, 16)
    piece(s, [1130, 531, 1410, 712], "int_mb_farm_photo_2", 24, 16)
    piece(s, [1470, 360, 1740, 712], "int_mb_sourcing_sign", 16, 16)
    piece(s, [140, 715, 330, 887], "int_mb_tip_jar", 16, 16)
    piece(s, [460, 715, 820, 887], "int_mb_window", 48, 24)
    piece(s, [850, 715, 1210, 887], "int_mb_window_steamed", 48, 24)


# --- the menu -------------------------------------------------------------------------------

MENU = [
    ("poutine", [10, 80, 315, 330]), ("beaver_tail", [318, 80, 620, 330]), ("beaver_tail_maple", [621, 80, 912, 330]),
    ("rotisserie_chicken", [913, 80, 1255, 330]),
    ("breakfast_sandwich", [5, 360, 296, 640]), ("split_pea_soup", [297, 360, 620, 640]), ("tourtiere", [625, 360, 920, 640]),
    ("chicken_wrap", [921, 360, 1255, 640]),
    ("butter_tart", [5, 650, 300, 930]), ("nanaimo_bar", [310, 650, 610, 930]), ("tea", [640, 650, 900, 930]),
    ("maple_taffy", [920, 650, 1255, 930]),
    ("beaver_tail_strawberry", [5, 960, 300, 1230]), ("pumpkin_soup", [301, 960, 600, 1230]), ("mb_bag", [601, 930, 930, 1230]),
    ("mb_mug", [931, 950, 1255, 1230]),
]


def do_menu():
    s = sheet("2_menu")
    for name, box in MENU:
        piece(s, box, "item_" + name, 16, 16)


# --- people and mascots ---------------------------------------------------------------------

ROWS_Y = [(30, 280), (280, 515), (515, 750), (750, 1000)]   # Mark's rows: down, left, right, up
GAME_ORDER = [0, 2, 3, 1]                                    # the game's: down, right, up, left
DAY_X = [(10, 128), (128, 230), (230, 333), (333, 450)]
NIGHT_X = [(485, 608), (608, 716), (716, 829), (829, 945)]


def walk_sheet(sh, cols, name, height):
    boxes = []
    for r in GAME_ORDER:
        y0, y1 = ROWS_Y[r]
        for x0, x1 in cols:
            boxes.append(P.bbox(sh, (x0, y0, x1, y1)))
    pic = P.person(sh, boxes, height)
    data = bytearray(64 * 128 * 4)
    for y in range(128):
        for x in range(64):
            c = pic[y][x]
            if c:
                data[(y * 64 + x) * 4:(y * 64 + x) * 4 + 4] = bytes(c)
    write_png(os.path.join(ROOT, "art", "final", name + ".png"), 64, 128, bytes(data))
    print("wrote", name, 64, 128)


def do_people():
    sh = P.Sheet("raw_ar36_6_people.png")
    walk_sheet(sh, DAY_X, "npc_mb_day", 26)
    walk_sheet(sh, NIGHT_X, "npc_mb_night", 27)
    s = sheet("6_people")
    piece(s, [1005, 15, 1215, 255], "portrait_mb_day_neutral", 64, 64)
    piece(s, [1220, 15, 1415, 255], "portrait_mb_day_happy", 64, 64)
    piece(s, [985, 258, 1208, 505], "portrait_mb_night_neutral", 64, 64)
    piece(s, [1210, 258, 1415, 505], "portrait_mb_night_happy", 64, 64)
    piece(s, [965, 515, 1205, 1000], "mascot_murray", 48, 64)
    piece(s, [1218, 700, 1520, 1000], "mascot_bev", 32, 48)


# --- the gifts and their shelf --------------------------------------------------------------

GIFT_ROWS = [("spring", (0, 268)), ("summer", (268, 530)), ("autumn", (530, 756)), ("winter", (756, 1020))]
GIFT_X = [(5, 258), (259, 488), (489, 745), (746, 980)]


def do_gifts():
    s = sheet("5_gifts")
    for season, (y0, y1) in GIFT_ROWS:
        for k, (x0, x1) in enumerate(GIFT_X):
            piece(s, [x0, y0, x1, y1], "gift_%s_%d" % (season, k + 1), 16, 16)
    piece(s, [982, 170, 1530, 890], "furniture_gift_shelf", 48, 64)


# --- posters and the booth at night ---------------------------------------------------------

def do_posters():
    s = sheet("1_posters")
    for k, season in enumerate(["spring", "summer", "autumn", "winter"]):
        x0 = [230, 542, 854, 1166][k]
        piece(s, [x0, 5, x0 + 276, 440], "poster_mb_" + season, 32, 48)
    # 297..1375 wide, 450..932 tall: the middle 16:9, a little right of
    # centre so the ranger and the whole window stay in.
    h = 932 - 450
    w = round(h * 16 / 9)
    left = 470
    K.fill(s, [left, 450, left + w, 932], "vig_mb_booth_night", 240, 135)


def main():
    do_building()
    do_inside()
    do_menu()
    do_people()
    do_gifts()
    do_posters()


if __name__ == "__main__":
    main()
