"""Cuts Mark's Art Request 33 sheets (Phase 7, A full life) into game pictures.

Stage one (7a) uses K1 (the ranger's face, the thread skies and marks, the
journal page, the Day off stamp, the Closed today sign) and K2 (the twelve
weekly page pictures). K3 to K5 wait for stages two and three.

Mark's sheets have a cream background and a written label under each piece;
the boxes below are placed by hand round each picture, above its label.
Pieces keep Mark's shape where it differs from the request (the skies are
drawn twice as wide as tall, so they are cut 64 x 32).

Run: python -I tools/cut_ar33.py <folder with raw_ar33_K1_face.png and raw_ar33_K2_weekly.png>
"""
import os
import sys
from collections import deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402


def load(folder, name):
    return C.Sheet(os.path.join(folder, name))


def clear_cream(s, box, tol=26):
    """Clears the cream paper flooded in from the box's edge."""
    x0, y0, x1, y1 = box
    bg = s.rgba(x0, y0)
    seen = set()
    q = deque([(x, y0) for x in range(x0, x1)] + [(x, y1 - 1) for x in range(x0, x1)] + [(x0, y) for y in range(y0, y1)] + [(x1 - 1, y) for y in range(y0, y1)])
    while q:
        x, y = q.popleft()
        if (x, y) in seen or not (x0 <= x < x1 and y0 <= y < y1):
            continue
        seen.add((x, y))
        r, g, b, a = s.rgba(x, y)
        if a >= 128 and abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2]) > tol:
            continue
        s.clear(x, y)
        q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))


def keep_disc(s, cx, cy, r):
    for y in range(max(0, cy - r - 4), min(s.h, cy + r + 5)):
        for x in range(max(0, cx - r - 4), min(s.w, cx + r + 5)):
            if (x - cx) ** 2 + (y - cy) ** 2 > r * r:
                s.clear(x, y)


def drawn(s, box):
    x0, y0, x1, y1 = box
    xs, ys = [], []
    for y in range(y0, y1):
        for x in range(x0, x1):
            if s.opaque(x, y):
                xs.append(x)
                ys.append(y)
    return [min(xs), min(ys), max(xs) + 1, max(ys) + 1]


def fill(s, box, name, w, h):
    """The box stretched to fill w x h exactly (for square-cornered pictures)."""
    px = bytearray(w * h * 4)
    x0, y0, x1, y1 = box
    sx, sy = (x1 - x0) / w, (y1 - y0) / h
    from collections import Counter
    for ty in range(h):
        for tx in range(w):
            c = Counter()
            for y in range(int(y0 + ty * sy), max(int(y0 + ty * sy) + 1, int(y0 + (ty + 1) * sy))):
                for x in range(int(x0 + tx * sx), max(int(x0 + tx * sx) + 1, int(x0 + (tx + 1) * sx))):
                    if s.opaque(x, y):
                        r, g, b, _a = s.rgba(x, y)
                        c[(r & 0xF8, g & 0xF8, b & 0xF8)] += 1
            if c:
                col = c.most_common(1)[0][0]
                i = (ty * w + tx) * 4
                px[i:i + 4] = bytes((col[0] | 4, col[1] | 4, col[2] | 4, 255))
    C.save(name, w, h, px)


def piece(s, box, name, w, h):
    clear_cream(s, box)
    C.cut_piece(s, drawn(s, box), name, w, h)


# --- K1: the face and the check-in page ---------------------------------------------------

FACES = ["bright", "content", "okay", "tired", "low"]
FACE_X = [186, 476, 768, 1058, 1350]
SKIES = ["clear", "fair", "cloudy", "drizzly", "stormy"]
SKY_BOX = [[46, 356, 312, 486], [347, 356, 609, 486], [641, 356, 899, 486], [931, 356, 1191, 486], [1226, 356, 1486, 486]]


def do_K1(folder):
    s = load(folder, "raw_ar33_K1_face.png")
    for name, cx in zip(FACES, FACE_X):
        # Only the round frame: the sparkle and the sleepy z's stay out.
        keep_disc(s, cx, 173, 116)
        piece(s, [cx - 122, 52, cx + 122, 294], "face_ranger_" + name, 32, 32)
    for name, b in zip(SKIES, SKY_BOX):
        fill(s, b, "sky_thread_" + name, 64, 32)
    piece(s, [34, 560, 160, 680], "thread_body", 16, 16)
    piece(s, [34, 698, 160, 818], "thread_mind", 16, 16)
    piece(s, [34, 836, 162, 955], "thread_heart", 16, 16)
    b = [322, 558, 1068, 962]
    clear_cream(s, b)
    d = drawn(s, b)
    C.cut_piece(s, d, "journal_page", 320, round(320 * (d[3] - d[1]) / (d[2] - d[0])))
    piece(s, [1128, 552, 1478, 642], "stamp_day_off", 96, 24)
    piece(s, [1096, 708, 1520, 935], "obj_sign_closed_today", 72, 38)


# --- K2: the weekly page's pictures ---------------------------------------------------------

COLS = [[16, 361], [392, 736], [768, 1112]]
ROWS = [[48, 310], [383, 652], [724, 990], [1064, 1330]]
SEASONS = ["spring", "summer", "autumn", "winter"]


def do_K2(folder):
    s = load(folder, "raw_ar33_K2_weekly.png")
    for r, season in enumerate(SEASONS):
        for c in range(3):
            x0, x1 = COLS[c]
            y0, y1 = ROWS[r]
            # The same 3:2 shape as the page's frame, from the picture's middle.
            h = round((x1 - x0) / 1.5)
            top = y0 + ((y1 - y0) - h) // 2
            fill(s, [x0, top, x1, top + h], "week_%s_%d" % (season, c + 1), 96, 64)


# --- K3: the sixteen vignettes (stage two) ------------------------------------------------

VIG_COLS = [[16, 416], [430, 829], [843, 1242], [1257, 1655]]
VIG_ROWS = [[48, 240], [272, 465], [497, 688], [719, 908]]
VIGS = ["read_stove", "porch", "lakeshore", "meadow", "sit_quietly", "cooking", "letters", "shower",
        "swim", "stretch", "pet_play", "pet_walk", "supper_friend", "town_green", "winter_window", "campfire"]


def do_K3(folder):
    s = load(folder, "raw_ar33_K3_vignettes.png")
    for i, name in enumerate(VIGS):
        x0, x1 = VIG_COLS[i % 4]
        y0, y1 = VIG_ROWS[i // 4]
        # Mark's frames are a little wider than the screen: the middle, at 16:9.
        w = round((y1 - y0) * 16 / 9)
        left = x0 + ((x1 - x0) - w) // 2
        fill(s, [left, y0, left + w, y1], "vig_" + name, 240, 135)


# --- K4: the handbook and the journal ----------------------------------------------------

HANDBOOK = [("body", [622, 94, 900, 372]), ("mind", [927, 94, 1203, 372]), ("heart", [1228, 94, 1506, 372]),
            ("low_day", [622, 452, 900, 728]), ("day_off", [927, 452, 1203, 728]), ("welcome", [1228, 452, 1506, 728])]


def do_K4(folder):
    s = load(folder, "raw_ar33_K4_handbook.png")
    piece(s, [20, 90, 592, 912], "handbook_cover", 128, 160)
    for name, b in HANDBOOK:
        fill(s, [b[0] + 4, b[1] + 4, b[2] - 4, b[3] - 4], "handbook_" + name, 48, 48)
    piece(s, [630, 840, 752, 982], "item_handbook", 16, 16)
    piece(s, [992, 838, 1140, 982], "item_ranger_journal", 16, 16)


# --- K5: things to hold, give and find -------------------------------------------------------

BOOKS = ["mystery", "romance", "adventure", "poetry", "folk_tales", "nature", "local_history", "cookbook", "how_to"]
BOOK_X = [[18, 176], [200, 352], [372, 522], [545, 694], [712, 866], [882, 1036], [1050, 1204], [1210, 1366], [1366, 1520]]


def do_K5(folder):
    s = load(folder, "raw_ar33_K5_things.png")
    for name, (x0, x1) in zip(BOOKS, BOOK_X):
        piece(s, [x0, 10, x1, 192], "item_book_" + name, 16, 16)
    piece(s, [18, 218, 256, 396], "item_packed_lunch", 16, 16)
    for name, b in [("cookies_note", [262, 212, 540, 400]), ("jam_jar", [545, 212, 725, 400]), ("loaf", [745, 212, 980, 400]),
                    ("wildflower_bunch", [982, 196, 1232, 410]), ("care_package", [1248, 212, 1512, 410]),
                    ("letter_home", [12, 448, 206, 608]), ("knitted_scarf", [212, 418, 422, 640]), ("knitted_hat", [424, 418, 606, 618]),
                    ("wool_socks", [610, 430, 796, 618]), ("cocoa_tin", [818, 430, 972, 618]), ("walking_stick", [978, 412, 1070, 640]),
                    ("pet_ball", [1148, 460, 1288, 600]), ("tug_toy", [1300, 448, 1530, 620])]:
        piece(s, b, "item_" + name, 16, 16)
    piece(s, [36, 636, 280, 1012], "obj_free_library", 16, 32)
    piece(s, [322, 696, 598, 1012], "obj_porch_chair", 16, 24)
    piece(s, [608, 692, 858, 1012], "obj_wash_basin", 16, 24)
    piece(s, [900, 636, 1200, 1012], "obj_station_shower", 16, 32)
    piece(s, [1228, 730, 1520, 1012], "obj_porch_gift", 16, 16)


# --- Art Request 34: eight more vignettes, and the hobby and recipe things -------------------

AR34_VIGS = ["birdwatch", "sketch", "stargaze", "garden", "skate", "snowshoe", "nap", "slow_morning"]
AR34_ITEMS = ["sketchbook", "star_chart", "bird_list", "hearty_stew", "corn_chowder", "bean_chili", "apple_crisp", "wild_rice_soup", "cinnamon_rolls"]


def do_AR34(folder):
    for name in AR34_VIGS:
        s = load(folder, "raw_ar34_vig_%s.png" % name)
        h = round(s.w * 9 / 16)
        top = (s.h - h) // 2
        fill(s, [0, top, s.w, top + h], "vig_" + name, 240, 135)
    for name in AR34_ITEMS:
        s = load(folder, "raw_ar34_item_%s.png" % name)
        # A soft dark glow round some pieces: only the solid picture is kept.
        for k in range(3, len(s.px), 4):
            if s.px[k] < 200:
                s.px[k] = 0
        C.cut_piece(s, drawn(s, [0, 0, s.w, s.h]), "item_" + name, 16, 16)


# --- Art Request 35: the people (stage three) -----------------------------------------------

AR35_VIGS = ["cat_play", "cat_lap", "slow_morning_cat", "walk_friend", "porch_two", "fishing_invite", "picnic_two", "book_club"]
AR35_COLS = [[12, 424], [439, 853], [868, 1282], [1298, 1709]]
AR35_ROWS = [[12, 449], [464, 905]]


def do_AR35(folder):
    # Mark drew these nearly square, so they keep their shape: the game shows
    # them framed on journal paper (scripts/ui/vignette_screen.gd).
    s = load(folder, "raw_ar35_N1_vignettes.png")
    for i, name in enumerate(AR35_VIGS):
        x0, x1 = AR35_COLS[i % 4]
        y0, y1 = AR35_ROWS[i // 4]
        fill(s, [x0, y0, x1, y1], "vig_" + name, 128, 136)
    s = load(folder, "raw_ar35_N2_things.png")
    piece(s, [92, 26, 502, 440], "item_thank_you_card", 16, 16)
    piece(s, [562, 26, 974, 440], "item_recipe_card_family", 16, 16)
    piece(s, [1034, 26, 1446, 440], "item_birthday_card", 16, 16)
    fill(s, [330, 490, 1110, 1000], "review_ranger_year", 96, 64)


def main():
    folder = sys.argv[1]
    do_K1(folder)
    do_K2(folder)
    do_K3(folder)
    do_K4(folder)
    do_K5(folder)
    do_AR34(folder)
    do_AR35(folder)


if __name__ == "__main__":
    main()
