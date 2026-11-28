"""Cuts Mark's Art Request 29 and 30 sheets into game pictures, with the same
tools as cut_ar25.py.

- raw_ar29_split_station: the station with its living wing (three looks),
  the nightstand (plain and lit), the supply closet, the station chest, and
  the inside wall and its doorway.
- raw_ar30_patrons: eighteen park patrons, one front pose each.
- raw_ar30_oddballs: eight oddballs, their polaroids, and the badge.
- raw_ar30_town: the grocery, Dot and her portrait, the grocery's furniture,
  the big campground (summer and winter), the area emblems, the area banner,
  the sign-in sheet, the ingredients and new dishes, the recipe card and the
  two packs.

People are drawn once, from the front. The lab makes the four facings from
that pose and steps it for walking: a one-pixel bob on alternate frames.

The big campground is drawn as a framed scene with sky and trees behind, so
its pieces (the arch, tents, fire ring, logs and pump) are cut out of the
scene by flooding the background from each piece's edge, then laid out on a
12 x 6 tile pad.

Run: python -I tools/cut_ar30.py <folder with raw_ar29_*.png and raw_ar30_*.png>
"""
import os
import sys
from collections import deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402


def load(folder, tag, thr=200):
    s = C.Sheet(os.path.join(folder, tag + ".png"))
    for k in range(3, len(s.px), 4):
        if s.px[k] < thr:
            s.px[k] = 0
    return s


def drawn_box(s, box):
    x0, y0, x1, y1 = box[:4]
    xs, ys = [], []
    for y in range(y0, y1):
        for x in range(x0, x1):
            if s.opaque(x, y):
                xs.append(x)
                ys.append(y)
    return [min(xs), min(ys), max(xs) + 1, max(ys) + 1]


def scaled(s, box, scale, name):
    """A piece at an exact scale, its picture just big enough."""
    w = max(1, round((box[2] - box[0]) * scale))
    h = max(1, round((box[3] - box[1]) * scale))
    px = bytearray(w * h * 4)
    C.shrink(s, box, scale, w, h, px, 0, 0, w)
    C.save(name, w, h, px)
    return w, h


def blit(dst, dw, src, sw, sh, x, y):
    for yy in range(sh):
        for xx in range(sw):
            i = (yy * sw + xx) * 4
            if src[i + 3]:
                tx, ty = x + xx, y + yy
                j = (ty * dw + tx) * 4
                dst[j:j + 4] = src[i:i + 4]


def person(s, box, name, fw=16, fh=32):
    """A whole person: 4 facings x 4 walking frames from one front pose.
    Right and up use the front pose; left is it mirrored."""
    one = bytearray(fw * fh * 4)
    sc = min(fw / (box[2] - box[0]), (fh - 1) / (box[3] - box[1]))
    C.shrink(s, box, sc, fw, fh - 1, one, 0, 1, fw)
    flip = bytearray(len(one))
    for y in range(fh):
        for x in range(fw):
            i = (y * fw + x) * 4
            j = (y * fw + fw - 1 - x) * 4
            flip[j:j + 4] = one[i:i + 4]
    w, h = fw * 4, fh * 4
    px = bytearray(w * h * 4)
    for row in range(4):
        src = flip if row == 3 else one
        for col in range(4):
            bob = 1 if col % 2 == 1 else 0
            for y in range(fh - bob):
                a = ((y + bob) * fw) * 4
                j = ((row * fh + y) * w + col * fw) * 4
                for x in range(fw):
                    if src[a + x * 4 + 3]:
                        px[j + x * 4:j + x * 4 + 4] = src[a + x * 4:a + x * 4 + 4]
    C.save(name, w, h, px)


def split_two(s, box):
    """Two people drawn touching: split at the emptiest column in the middle."""
    x0, y0, x1, y1 = box[:4]
    best, bx = None, (x0 + x1) // 2
    for x in range(x0 + (x1 - x0) // 3, x1 - (x1 - x0) // 3):
        n = sum(1 for y in range(y0, y1) if s.opaque(x, y))
        if best is None or n < best:
            best, bx = n, x
    return drawn_box(s, [x0, y0, bx, y1]), drawn_box(s, [bx, y0, x1, y1])


# --- AR29: the split station ---------------------------------------------------------

STATION_SCALE = 0.33


def do_ar29(folder):
    s = load(folder, "raw_ar29_split_station")
    rows = C.rows_of(C.pieces(s, 6))
    a, b, c = rows
    for box, name in zip(a, ["building_station", "building_station_shipshape", "building_station_two_rooms"]):
        w, h = scaled(s, box, STATION_SCALE, name)
        # Where the station's own door is in the picture: the main door's
        # middle, the same distance in from the left in all three.
        print("   ", name, "main door at", round((box[0] + 323 - box[0]) * STATION_SCALE), "px of", w)
    C.cut_piece(s, b[0], "furniture_nightstand", 16, 24)
    C.cut_piece(s, b[1], "furniture_nightstand_lit", 16, 24)
    C.cut_piece(s, b[2], "furniture_supply_closet", 32, 32)
    C.cut_piece(s, b[3], "int_chest_station", 32, 32)
    C.cut_piece(s, c[0], "interior_inner_wall", 16, 16)
    C.cut_piece(s, c[1], "interior_inner_doorway", 16, 16)


# --- AR30: patrons and oddballs -------------------------------------------------------

PATRONS = [
    ["patron_hiker_pack", "patron_poles_man", "patron_poles_woman", "patron_runner", "patron_birder", "patron_photographer"],
    ["patron_wheelchair", "patron_cryptid_hunter", "patron_mum", "patron_dad_carrier", "patron_kid_boots", "patron_kid_net"],
    ["patron_camper_chair", "patron_camper_guitar", "patron_angler", "patron_tourist", "patron_tour_guide", None],
]
ODDBALLS = ["banana", "armour", "ball_gown", "dinosaur", "wizard", "beekeeper", "tuxedo", "mime"]


def do_patrons(folder):
    s = load(folder, "raw_ar30_patrons")
    rows = C.rows_of(C.pieces(s, 6))
    for r, names in zip(rows, PATRONS):
        for b, n in zip(r, names):
            if n:
                person(s, b, n)
    scout, leader = split_two(s, rows[2][5])
    person(s, scout, "patron_scout")
    person(s, leader, "patron_scout_leader")


def do_oddballs(folder):
    s = load(folder, "raw_ar30_oddballs")
    rows = C.rows_of(C.pieces(s, 6))
    people = rows[0] + rows[1]
    shots = rows[2] + rows[3]
    for k, n in enumerate(ODDBALLS):
        person(s, people[k], "oddball_" + n)
        C.cut_piece(s, shots[k], "log_oddball_" + n, 48, 48)
    C.cut_piece(s, rows[4][0], "badge_nothing_surprises", 32, 32)


# --- AR30: the town sheet ---------------------------------------------------------------

TOWN = {
    "town_grocery": ([34, 3, 408, 367], 112, 128),
    "int_shop_counter_grocery": ([822, 130, 1082, 352], 64, 32),
    "int_produce_stand": ([1085, 100, 1320, 355], 48, 32),
    "int_grocery_fridge": ([1335, 29, 1496, 357], 32, 48),
    "map_area_lantern_meadows": ([40, 645, 250, 815], 48, 40),
    "map_area_hollowpine_woods": ([293, 645, 500, 815], 48, 40),
    "map_area_skull_lake_country": ([540, 645, 752, 815], 48, 40),
    "ui_area_banner": ([785, 640, 1092, 785], 144, 68),
    "ui_sign_in_sheet": ([1160, 636, 1450, 840], 200, 140),
    "item_flour": ([28, 818, 132, 920], 32, 32),
    "item_eggs": ([142, 838, 262, 915], 32, 32),
    "item_milk": ([272, 812, 348, 920], 32, 32),
    "item_butter": ([362, 836, 470, 915], 32, 32),
    "item_sugar": ([480, 822, 580, 920], 32, 32),
    "item_oats": ([594, 822, 676, 920], 32, 32),
    "item_cheese": ([686, 834, 780, 916], 32, 32),
    "item_honey": ([790, 822, 884, 920], 32, 32),
    "item_pancakes": ([12, 926, 146, 1016], 32, 32),
    "item_oat_porridge": ([160, 930, 290, 1016], 32, 32),
    "item_bannock": ([304, 930, 440, 1016], 32, 32),
    "item_wild_omelette": ([446, 930, 600, 1016], 32, 32),
    "item_berry_pie": ([608, 930, 745, 1016], 32, 32),
    "item_mushroom_toast": ([752, 930, 898, 1016], 32, 32),
    "item_recipe_card": ([904, 886, 1100, 1016], 32, 32),
    "item_pack_frame": ([1120, 845, 1300, 1020], 32, 32),
    "item_expedition_pack": ([1312, 835, 1510, 1020], 32, 32),
}


def do_town(folder):
    s = load(folder, "raw_ar30_town")
    for name, (box, fw, fh) in TOWN.items():
        C.cut_piece(s, drawn_box(s, box), name, fw, fh)
    person(s, drawn_box(s, [433, 24, 607, 361]), "npc_dot")
    for mood in ("neutral", "happy", "sad"):
        C.cut_piece(s, drawn_box(s, [617, 41, 801, 227]), "portrait_dot_" + mood, 64, 64)
    do_campground(folder)


# --- the big campground -------------------------------------------------------------------

def keyed(s, box, winter, opening=None):
    """A copy of the sheet with box's background flooded away from its edge.
    opening: a part inside the piece (under the arch) where every background
    colour goes, and in summer the path too."""
    x0, y0, x1, y1 = box

    def bg(c):
        r, g, b, a = c
        if a < 200:
            return True
        if b > r + 18 and b >= g - 10:
            return True          # sky and far mountains
        if g > r + 6 and g > b + 4:
            return True          # grass, trees and leaves
        if winter and min(r, g, b) > 165 and max(r, g, b) - min(r, g, b) < 50:
            return True          # snow
        if min(r, g, b) > 220:
            return True          # clouds
        return False

    k = C.Sheet.__new__(C.Sheet)
    k.w, k.h = s.w, s.h
    k.px = bytearray(s.px)
    q = deque([(x, y0) for x in range(x0, x1)] + [(x, y1 - 1) for x in range(x0, x1)] + [(x0, y) for y in range(y0, y1)] + [(x1 - 1, y) for y in range(y0, y1)])
    seen = set()
    while q:
        x, y = q.popleft()
        if (x, y) in seen or not (x0 <= x < x1 and y0 <= y < y1):
            continue
        seen.add((x, y))
        if not bg(k.rgba(x, y)):
            continue
        k.clear(x, y)
        q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    if opening:
        ox0, oy0, ox1, oy1 = opening
        for y in range(oy0, oy1):
            for x in range(ox0, ox1):
                if not winter or bg(k.rgba(x, y)):
                    k.clear(x, y)
    return k


CAMP_SCALE = 0.27
CAMP_SUMMER = [
    # box in the sheet, (centre x, bottom y) on the 192 x 96 pad
    ([40, 380, 290, 615], (34, 94), [106, 468, 238, 615]),       # the arch
    ([305, 462, 415, 552], (90, 44)),      # A-frame tent
    ([435, 478, 545, 552], (128, 44)),     # dome tent
    ([555, 458, 690, 552], (170, 44)),     # cabin tent
    ([366, 574, 432, 612], (102, 80)),     # log bench
    ([440, 566, 526, 610], (128, 78)),     # fire ring
    ([530, 574, 597, 612], (154, 80)),     # log bench
]
CAMP_WINTER = [
    ([825, 380, 1065, 615], (34, 94), [880, 468, 1016, 615]),     # the arch, closed for winter
    ([1078, 512, 1197, 552], (90, 44)),    # empty pads
    ([1206, 512, 1322, 552], (128, 44)),
    ([1328, 512, 1442, 552], (170, 44)),
    ([1138, 566, 1372, 616], (128, 80)),   # benches and fire ring under snow
]


def campground(s, parts, winter, name):
    W, H = 192, 96
    out = bytearray(W * H * 4)
    for part in parts:
        box, (cx, by) = part[0], part[1]
        k = keyed(s, box, winter, part[2] if len(part) > 2 else None)
        b = drawn_box(k, box)
        w = max(1, round((b[2] - b[0]) * CAMP_SCALE))
        h = max(1, round((b[3] - b[1]) * CAMP_SCALE))
        one = bytearray(w * h * 4)
        C.shrink(k, b, CAMP_SCALE, w, h, one, 0, 0, w)
        x = max(0, min(W - w, cx - w // 2))
        y = max(0, min(H - h, by - h))
        blit(out, W, one, w, h, x, y)
    C.save(name, W, H, out)


def do_campground(folder):
    s = C.Sheet(os.path.join(folder, "raw_ar30_town.png"))
    campground(s, CAMP_SUMMER, False, "fac_campground_big")
    campground(s, CAMP_WINTER, True, "fac_campground_big_winter")


def main():
    folder = sys.argv[1]
    do_ar29(folder)
    do_patrons(folder)
    do_oddballs(folder)
    do_town(folder)


if __name__ == "__main__":
    main()
