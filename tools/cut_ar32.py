"""Cuts the Phase 6c art into game pictures: Mark's AR28 sheet G8 (the Log's
mystery icons, review stamps, status ribbons, map icons and badges) and his
Art Request 32 sheets J1 to J4 (the mysteries' pieces, home pieces, Humdrum's
additions and the small odd things). The same tools as cut_ar31.py.

G8's review letter has its own words baked in, so the game draws the review
on a clipboard sheet instead and uses only the stamps.

Run: python -I tools/cut_ar32.py <folder with raw_ar28_G8_log.png and raw_ar32_J*.png>
"""
import os
import sys
from collections import deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cut_ar25 as C  # noqa: E402
import cut_ar28 as K  # noqa: E402


def load(folder, name, thr=200):
    s = C.Sheet(os.path.join(folder, name))
    for k in range(3, len(s.px), 4):
        if s.px[k] < thr:
            s.px[k] = 0
    return s


def defringe(s, rounds=4):
    """Clears the pure red and yellow halo some sheets have round each piece:
    only pixels touching the transparent background, a few rounds deep."""
    def fringe(r, g, b):
        return (r > 215 and g < 70 and b < 70) or (r > 215 and g > 190 and b < 70)
    for _ in range(rounds):
        kill = []
        for y in range(1, s.h - 1):
            for x in range(1, s.w - 1):
                if not s.opaque(x, y):
                    continue
                r, g, b, _a = s.rgba(x, y)
                if fringe(r, g, b) and any(not s.opaque(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    kill.append((x, y))
        for x, y in kill:
            s.clear(x, y)


def piece(s, box, name, fw, fh):
    C.cut_piece(s, K.drawn_box(s, box), name, fw, fh)


def strip_left(s, boxes, name, fw, fh):
    """Frames at one scale, each standing at the bottom left of its frame, so
    a piece that grows to the right (a lamp's beam) doesn't jump."""
    bs = [K.drawn_box(s, b) for b in boxes]
    sc = min(min(fw / (b[2] - b[0]), fh / (b[3] - b[1])) for b in bs)
    w = fw * len(bs)
    px = bytearray(w * fh * 4)
    for k, b in enumerate(bs):
        tw = max(1, round((b[2] - b[0]) * sc))
        C.shrink(s, b, sc, tw, fh, px, k * fw, 0, w)
    C.save(name, w, fh, px)


# --- AR28 G8: the Log, the review, status and badges ----------------------------------------

MAP_ICONS = {
    # The lab's matching of Mark's eighteen generic icons to the far bank's sites.
    "logging_camp": [1277, 150, 1360, 216], "teeth": [1375, 150, 1465, 214], "upfalls": [1482, 150, 1570, 216],
    "left_eye_island": [1275, 218, 1360, 287], "jawbone_campground": [1374, 218, 1466, 287], "hollow_giant": [1486, 218, 1570, 287],
    "wisp_fen": [1275, 297, 1360, 357], "elf_post": [1486, 297, 1574, 357],
    "nose_island": [1275, 362, 1361, 420], "ring_of_nine": [1387, 362, 1466, 420], "raccoon_camp": [1492, 362, 1566, 423],
    "sprite_market": [1283, 430, 1358, 492], "beaver_ponds": [1393, 430, 1455, 492], "birch_point": [1488, 430, 1566, 488],
    "river_landing": [1275, 496, 1367, 564], "hemlock_tower": [1387, 496, 1466, 564], "right_eye_island": [1482, 503, 1574, 564],
}

BADGES = [["badge_far_bank_found", "badge_skull_on_map", "badge_first_canoe", "badge_first_cart", "badge_nose_on_ice", "badge_nine_pages"],
          ["badge_lighthouse_answered", "badge_sign_stayed", "badge_four_shadows", "badge_sprite_night", "badge_five_star", "badge_famous"]]


def do_G8(folder):
    s = load(folder, "raw_ar28_G8_log.png")
    defringe(s)
    piece(s, [245, 8, 382, 149], "log_mystery_ranger", 32, 32)
    piece(s, [408, 8, 565, 153], "log_mystery_lighthouse", 32, 32)
    piece(s, [598, 7, 740, 150], "log_mystery_signs", 32, 32)
    for n, y in enumerate([(174, 245), (254, 322), (332, 399), (410, 479), (487, 569)]):
        piece(s, [652, y[0], 866, y[1]], "stamp_review_%d" % (n + 1), 64, 24)
    for n, y in enumerate([(172, 244), (252, 326), (330, 404), (408, 484), (486, 568)]):
        piece(s, [882, y[0], 1258, y[1]], "ui_status_%d" % (n + 1), 96, 20)
    for site, box in MAP_ICONS.items():
        piece(s, box, "map_icon_" + site, 12, 12)
    tops = [(596, 786), (790, 990)]
    xs = [(96, 316), (338, 558), (580, 796), (820, 1034), (1060, 1276), (1300, 1516)]
    for names, (y0, y1) in zip(BADGES, tops):
        for name, (x0, x1) in zip(names, xs):
            piece(s, [x0, y0, x1, y1], name, 32, 32)


# --- AR32 J1: the mysteries' pieces ---------------------------------------------------------

def do_J1(folder):
    s = load(folder, "raw_ar32_J1_mysteries.png")
    K.tiles(s, [[37, 48, 172, 184], [185, 48, 313, 184], [325, 48, 456, 184]], [("interior_floor_cave", 3)])
    K.tiles(s, [[514, 46, 652, 185], [666, 46, 800, 184], [814, 46, 947, 184]], [("interior_wall_cave", 3)])
    K.tiles(s, [[1008, 46, 1151, 184], [1173, 46, 1325, 185], [1346, 46, 1499, 185]], [("interior_wall_cave_base", 3)])
    piece(s, [124, 226, 494, 480], "int_cave_steps", 48, 32)
    piece(s, [585, 225, 1411, 480], "int_still_pool", 128, 40)
    piece(s, [76, 512, 336, 788], "obj_old_camp_chair", 24, 26)
    piece(s, [400, 526, 586, 769], "item_thermos", 16, 16)
    piece(s, [632, 550, 881, 756], "item_folded_note", 16, 16)
    strip_left(s, [[919, 520, 1114, 775], [1174, 515, 1500, 775]], "obj_signal_lamp", 32, 24)
    piece(s, [159, 804, 315, 1000], "item_elf_stamp", 16, 16)
    piece(s, [384, 859, 530, 984], "mark_elf_stamp", 8, 8)
    piece(s, [630, 885, 832, 962], "item_clue_thread", 16, 16)
    piece(s, [905, 860, 1085, 966], "item_clue_crumb", 16, 16)
    piece(s, [1190, 845, 1330, 995], "item_clue_footprint", 16, 16)


# --- AR32 J2: home pieces -------------------------------------------------------------------

def do_J2(folder):
    s = load(folder, "raw_ar32_J2_home.png")
    defringe(s, 6)
    C.cut_frames(s, [K.drawn_box(s, [80, 28, 311, 331]), K.drawn_box(s, [460, 28, 691, 331])], "obj_shelter_lantern", 16, 24)
    # The swirl: three of Mark's frames rising, then an empty one (gone).
    # Only above the grass he drew under each.
    bs = [K.drawn_box(s, b) for b in ([700, 0, 1040, 284], [1040, 0, 1380, 284], [1380, 0, 1720, 284])]
    sc = min(32 / max(b[2] - b[0] for b in bs), 32 / max(b[3] - b[1] for b in bs))
    w = 32 * 4
    px = bytearray(w * 32 * 4)
    for k, b in enumerate(bs):
        C.shrink(s, b, sc, 32, 32, px, k * 32, 0, w)
    C.save("fx_wisp_swirl", w, 32, px)
    for name, x0 in zip(("sites", "map", "visitors", "upkeep", "wildlife"), (54, 485, 915, 1344, 1774)):
        piece(s, [x0, 405, x0 + 345, 694], "decor_postcard_" + name, 16, 16)


# --- AR32 J3: Humdrum grows -----------------------------------------------------------------

def do_J3(folder):
    s = load(folder, "raw_ar32_J3_humdrum.png")
    piece(s, [27, 13, 190, 325], "obj_postcard_rack", 16, 32)
    piece(s, [225, 19, 561, 322], "obj_saturday_stall", 48, 44)
    piece(s, [586, 15, 889, 319], "obj_bnb_sign", 32, 32)
    piece(s, [922, 48, 1200, 318], "obj_window_box", 32, 32)
    piece(s, [1229, 15, 1521, 325], "obj_bus_stop", 32, 32)
    rows = [[[24, 354, 105, 502], [139, 354, 218, 502], [253, 354, 330, 502], [365, 354, 443, 502]],
            [[22, 522, 101, 663], [137, 522, 210, 663], [250, 524, 328, 663], [363, 521, 440, 663]],
            [[22, 680, 98, 825], [137, 681, 214, 825], [248, 681, 323, 825], [364, 681, 439, 825]],
            [[22, 846, 99, 989], [135, 846, 215, 989], [250, 848, 328, 989], [367, 846, 442, 989]]]
    K.sheet_rows(s, rows, 16, 32, "npc_ottoline")
    K.sheet_rows(s, [[[496, 370, 648, 550]], [[669, 372, 1048, 550]], [[497, 579, 648, 760]], [[664, 582, 1041, 760]]], 80, 48, "vehicle_park_bus")
    for mood, box in (("neutral", [1067, 372, 1283, 636]), ("happy", [1308, 372, 1521, 636]),
                      ("sad", [1064, 671, 1273, 943]), ("surprised", [1300, 671, 1521, 943])):
        piece(s, box, "portrait_ottoline_" + mood, 64, 64)


# --- AR32 J4: small odd things --------------------------------------------------------------

def clear_disc(s, centre, radius, moon):
    """Mark drew the heron on a round moonlit scene. Inside the disc, the
    scene is all blues (sky, trees, water) and the moon; the heron is warm
    white and neutral grey. So inside the circle every clearly blue pixel,
    and the moon, are cleared."""
    import math
    cx, cy = centre
    mx, my, mr = moon
    for y in range(cy - radius, cy + radius):
        for x in range(cx - radius, cx + radius):
            if not (0 <= x < s.w and 0 <= y < s.h) or not s.opaque(x, y):
                continue
            if math.hypot(x - cx, y - cy) >= radius:
                continue
            r, g, b, _a = s.rgba(x, y)
            if b - r >= 22 or math.hypot(x - mx, y - my) < mr:
                s.clear(x, y)
    # What's left of the scene (its rim, the moon's edge, glints on the
    # water) is in small loose bits: keep only big pieces.
    seen = set()
    for y in range(cy - radius - 6, cy + radius):
        for x in range(cx - radius - 6, cx + radius + 6):
            if (x, y) in seen or not (0 <= x < s.w and 0 <= y < s.h) or not s.opaque(x, y):
                continue
            part, q = [], deque([(x, y)])
            seen.add((x, y))
            while q:
                a, b = q.popleft()
                part.append((a, b))
                for nx, ny in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                    if (nx, ny) not in seen and 0 <= nx < s.w and 0 <= ny < s.h and s.opaque(nx, ny):
                        seen.add((nx, ny))
                        q.append((nx, ny))
            if len(part) < 1500:
                for a, b in part:
                    s.clear(a, b)


def do_J4(folder):
    s = load(folder, "raw_ar32_J4_odd_things.png")
    clear_disc(s, (178, 148), 124, (225, 78, 32))
    clear_disc(s, (528, 148), 124, (580, 78, 32))
    boxes = [[28, 25, 300, 505], [398, 25, 648, 505]]
    C.cut_frames(s, [K.drawn_box(s, b) for b in boxes], "creature_great_heron", 64, 96)
    piece(s, [640, 290, 960, 505], "item_old_tin", 16, 16)
    piece(s, [990, 238, 1200, 505], "item_old_badge", 16, 16)
    piece(s, [1222, 262, 1522, 508], "item_old_photo", 16, 16)
    piece(s, [62, 646, 363, 984], "item_library_card", 16, 16)
    piece(s, [443, 691, 736, 986], "obj_fish_vane", 16, 24)
    piece(s, [852, 525, 1383, 988], "obj_sprite_stall_last", 48, 48)


def main():
    folder = sys.argv[1]
    for f in (do_G8, do_J1, do_J2, do_J3, do_J4):
        f(folder)


if __name__ == "__main__":
    main()
