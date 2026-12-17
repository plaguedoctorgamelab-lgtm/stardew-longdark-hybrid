"""Writes Phase 6b's data (docs/Phase 6b Spec.md) into the game's tables
from one description of the far bank's fifteen sites.

Run after tools/bake_world.py (it reads the baked spots):

    python -I tools/gen_6b.py [wave]

wave (1 to 4, default 4) is the last wave written: each build adds one.
Rows it writes carry "_6b" and are replaced on every run, so it can be run
again safely. The lab's secret answers (tastes, deals) go to the spoiler
tables, as in 5b.
"""
# RETIRED (M0 fix 3, decision D8, 17 Dec 2026): this script sits outside the
# content chain and would undo later work if run. It refuses to run. Its rows
# are now maintained by the chain (see memory for the chain top) until the
# chain retires in M1.
import sys as _sys
print("%s is retired (M0, decision D8): it would undo later work. Not run." % __file__.replace("\\", "/").rsplit("/", 1)[-1])
_sys.exit(3)

import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "data", "content")
WORLD = os.path.join(ROOT, "data", "world", "world.json")
TAG = "_6b"

# --- the sites ------------------------------------------------------------------------------
# id: site id. wave: 1 to 4. name: its name. hint: the map's rumor word.
# structure: its building, if it has one. reach: "trail" or "water"
# (islands: reached by canoe or over the ice, no trail to join).
# settle: what settles a magic site (a job done, or a far fact).
# repair: a job spot to mend, {id, needs, sprite, sprite_done, at, size, verb, done}.
# props: pictures around the spot: {sprite, at [dx, dy], size (solid tiles,
#   [0, 0] for none), frames, fps, night, night_frames, shows}.
# earn: {source, n [lo, hi] parties a day, seasons, shows}. Paid each evening.
# note: the last ranger's page for the job card.

SITES = [
    {"id": "hollow_giant", "wave": 1, "name": "The Hollow Giant", "hint": "Big tree?", "structure": "hollow_giant",
     "note": "A page of the last ranger's journal: \"Somebody built a room inside the biggest hemlock on the far bank. Round door. Stove. I slept better there than at the station. Don't tell the station.\"",
     "repair_label": "Mend the door and window, and sweep it out: hammer",
     "props": [], "earn": None, "rewards_money": 120},
    {"id": "beaver_ponds", "wave": 1, "name": "The Beaver Ponds", "hint": "Ponds?",
     "note": "A page of the last ranger's journal: \"Beavers have dammed the creek below the landing into three ponds and a swamp. Boardwalk across would make the best wildlife watching in the park. Bring boots.\"",
     "repair": {"id": "beaver_boardwalk", "needs": {"planks": 6, "nails": 4}, "sprite": "", "sprite_done": "obj_boardwalk", "at": [0, 5], "size": [3, 1],
                "verb": "Build", "done": "A boardwalk crosses the wet ground. The beavers watch it go in, unimpressed.", "action": "hammer"},
     "repair_label": "Build a boardwalk over the wet ground: hammer",
     "props": [{"sprite": "obj_beaver_dam", "at": [0, 7], "size": [3, 1]},
               {"sprite": "obj_beaver_lodge", "at": [-6, 5], "size": [2, 1]},
               {"sprite": "obj_beaver_lodge", "at": [6, 7], "size": [2, 1]}],
     "earn": {"source": "tour", "n": [1, 3], "seasons": ["spring", "summer", "autumn"]}, "rewards_money": 100},
    {"id": "birch_point", "wave": 2, "name": "Birch Point", "hint": "Beach?",
     "note": "A page of the last ranger's journal: \"West end of the lake's jaw: white birches, a sand beach, the warmest water in the park. Somebody's old swim raft is sunk off the point.\"",
     "repair": {"id": "birch_float", "needs": {"planks": 4, "rope": 2}, "sprite": "", "sprite_done": "", "at": [0, 2], "size": [1, 1],
                "verb": "Raise the raft", "done": "The swim raft floats again, anchored off the beach.", "action": "x"},
     "repair_label": "Raise the old swim raft: planks and rope",
     "props": [{"sprite": "obj_beach_umbrella", "at": [-3, 1], "size": [0, 0], "shows": "season:summer and site_open:birch_point"},
               {"sprite": "obj_beach_umbrella", "at": [2, 2], "size": [0, 0], "shows": "season:summer and site_open:birch_point"},
               {"sprite": "obj_swim_float", "at": "water", "size": [0, 0], "shows": "spot_done:birch_float and far:not_frozen"},
               {"sprite": "obj_sign_skating", "at": [3, -1], "size": [1, 1], "shows": "far:frozen and site_open:birch_point"}],
     "earn": {"source": "entrance", "n": [2, 5], "seasons": ["summer", "winter"]}, "rewards_money": 100},
    {"id": "jawbone_campground", "wave": 2, "name": "Jawbone Campground", "hint": "Campground?",
     "note": "A page of the last ranger's journal: \"Along the jaw of the lake: a campground, the biggest the park ever had. Fire rings still there. Bathroom roof is in the lake.\"",
     "repair": {"id": "jawbone_bathroom", "needs": {"planks": 6, "nails": 6, "roofing": 2}, "sprite": "", "sprite_done": "fac_bathroom", "at": [5, -2], "size": [2, 2],
                "verb": "Repair", "done": "The campground's bathroom has a roof again.", "action": "hammer"},
     "repair_label": "Mend the bathroom: hammer",
     "props": [{"sprite": "fac_campground_big", "at": [-1, 1], "size": [0, 0], "shows": "site_open:jawbone_campground and not:season:winter"},
               {"sprite": "fac_campground_big_winter", "at": [-1, 1], "size": [0, 0], "shows": "site_open:jawbone_campground and season:winter"}],
     "earn": {"source": "camping", "n": [3, 8], "seasons": ["spring", "summer", "autumn"]}, "rewards_money": 150},
    {"id": "hemlock_tower", "wave": 2, "name": "Hemlock Tower", "hint": "Tower?", "structure": "hemlock_tower",
     "note": "A page of the last ranger's journal: \"Second fire tower, on the rise above the lake. Stone bottom, fish on the roof. From the cab you can see the whole lake. The radio picks up the lake's weather, which is its own thing.\"",
     "repair_label": "Mend the stair and the cab: hammer",
     "props": [], "earn": None, "rewards_money": 150},
    {"id": "left_eye_island", "wave": 2, "name": "Left Eye Island", "hint": "Hot spring?", "reach": "water", "settle": "job:cj_bears",
     "note": "A page of the last ranger's journal: \"Hot spring on the left eye island. Never freezes. Bears think it's theirs. They are not wrong.\"",
     "props": [{"sprite": "obj_hot_spring", "frames": 2, "fps": 1.5, "at": [0, 0], "size": [3, 1], "shows": "not:far:bears_bathing"},
               {"sprite": "obj_hot_spring_bear", "frames": 2, "fps": 0.7, "at": [0, 0], "size": [3, 1], "shows": "far:bears_bathing"},
               {"sprite": "obj_spa_timetable", "at": [3, 1], "size": [1, 1], "shows": "far:fact:bears_timetable"},
               {"sprite": "obj_bear_den", "at": [-4, -3], "size": [3, 1], "shows": "season:winter"},
               {"sprite": "obj_island_rock_1", "at": [5, -2], "size": [1, 1]},
               {"sprite": "obj_island_rock_3", "at": [-6, 2], "size": [1, 1]}],
     "earn": {"source": "tour", "n": [1, 3], "seasons": ["summer", "autumn"], "days": "even"}, "rewards_money": 120},
    {"id": "upfalls", "wave": 2, "name": "Upfalls", "hint": "Falls?", "settle": "fact:upfalls_ledge",
     "note": "A page of the last ranger's journal: \"Waterfall on the river above the bridge. Pretty by day. Do not go there after dark unless you want to go UP.\"",
     "props": [{"sprite": "obj_upfalls_day", "frames": 4, "fps": 6, "night": "obj_upfalls_night", "at": "river", "size": [0, 0]},
               {"sprite": "obj_upfalls_ledge", "at": [0, -4], "size": [0, 0]}],
     "earn": {"source": "tour", "n": [1, 3], "seasons": ["spring", "summer", "autumn"]}, "rewards_money": 100},
    {"id": "wisp_fen", "wave": 2, "name": "Wisp Fen", "hint": "Lights?", "settle": "job:cj_wisps",
     "note": "A page of the last ranger's journal: \"Little lights over the fen east of the beaver ponds, at dusk. I lost my good gloves on the far bank. Found them at the fen three days later, folded.\"",
     "props": [{"sprite": "obj_fen_pool", "at": [-3, 1], "size": [2, 1]},
               {"sprite": "obj_fen_pool", "at": [3, -2], "size": [2, 1]},
               {"sprite": "obj_fen_pool", "at": [1, 3], "size": [2, 1]}],
     "earn": {"source": "tour", "n": [1, 2], "seasons": ["summer", "autumn"]}, "rewards_money": 100},
    {"id": "sprite_market", "wave": 3, "name": "The Sprite Market", "hint": "Mushrooms?", "settle": "job:cj_sprites",
     "note": "A page of the last ranger's journal: \"Fairy ring in the meadow north of the lake. Empty by day. I went back at night. There were STALLS. Somebody sold me a jar of starlight for a button. I have no buttons left.\"",
     "props": [{"sprite": "obj_mushroom_ring", "night": "obj_mushroom_ring_night", "at": [0, 1], "size": [0, 0]},
               {"sprite": "obj_sprite_stall_1", "at": [-4, -1], "size": [2, 1], "shows": "far:night"},
               {"sprite": "obj_sprite_stall_2", "at": [0, -3], "size": [2, 1], "shows": "far:night"},
               {"sprite": "obj_sprite_stall_3", "at": [4, -1], "size": [2, 1], "shows": "far:night"}],
     "earn": {"source": "tour", "n": [1, 3], "seasons": ["spring", "summer", "autumn"], "shows": "far:shown:sprites"}, "rewards_money": 100},
    {"id": "raccoon_camp", "wave": 3, "name": "Raccoon Camp", "hint": "Camp?", "settle": "job:cj_raccoons",
     "note": "A page of the last ranger's journal: \"Old campground on the north shore. Raccoons live in the tents. They have a mayor. He wears a bottle cap. Do not laugh at the bottle cap.\"",
     "props": [{"sprite": "obj_raccoon_tent_1", "at": [-4, -1], "size": [2, 1]},
               {"sprite": "obj_raccoon_tent_2", "at": [0, -3], "size": [2, 1]},
               {"sprite": "obj_raccoon_tent_1", "at": [4, -1], "size": [2, 1]},
               {"sprite": "obj_sign_raccoon_camp", "at": [-2, 3], "size": [2, 1]},
               {"sprite": "obj_leftovers_bin", "at": [3, 2], "size": [1, 1], "shows": "far:deal:leftovers"}],
     "earn": {"source": "camping", "n": [1, 4], "seasons": ["spring", "summer", "autumn"]}, "rewards_money": 120},
    {"id": "elf_post", "wave": 3, "name": "The Elf Post Office", "hint": "Old oak?", "settle": "job:cj_elves",
     "note": "A page of the last ranger's journal: \"Big oak by the Hollow Giant has three doors at the bottom the size of my hand. One has a mailbox. I left a note. Next morning my boots were laced.\"",
     "props": [{"sprite": "obj_elf_doors", "at": [0, -1], "size": [3, 1]}],
     "earn": None, "rewards_money": 80},
    {"id": "ring_of_nine", "wave": 3, "name": "The Ring of Nine", "hint": "Stones?",
     "note": "A page of the last ranger's journal: \"Stone circle on the bald hill. Nine stones, one tall with a sun on it. On the turning days at dawn its shadow points somewhere it shouldn't reach.\"",
     "props": "ring", "earn": {"source": "tour", "n": [3, 6], "only_days": "turning"}, "rewards_money": 100},
    {"id": "teeth", "wave": 3, "name": "The Teeth", "hint": "Stones?", "settle": "fact:teeth_tune",
     "note": "A page of the last ranger's journal: \"Standing stones along the lake's south shore, curved like teeth. On aurora nights they HUM. One at a time. Like they're spelling something.\"",
     "props": "teeth", "earn": {"source": "tour", "n": [2, 4], "only_days": "aurora"}, "rewards_money": 100},
    {"id": "right_eye_island", "wave": 4, "name": "Right Eye Island", "hint": "Lighthouse?", "reach": "water", "settle": "fact:logbook_read",
     "note": "A page of the last ranger's journal: \"There is a lighthouse on the right eye island. I didn't build it. Nobody I've asked built it. It's lit every night.\"",
     "props": [{"sprite": "building_lighthouse", "night": "building_lighthouse_night", "night_frames": 4, "fps": 2, "at": [0, 1], "size": [3, 1]},
               {"sprite": "obj_island_rock_2", "at": [-6, 1], "size": [1, 1]}],
     "earn": {"source": "tour", "n": [1, 3], "seasons": ["winter"], "shows": "far:frozen"}, "rewards_money": 120},
    {"id": "nose_island", "wave": 4, "name": "Nose Island", "hint": "Cave?", "reach": "water",
     "note": "A page of the last ranger's journal: \"Cave in the nose island. Steps going down, rope rail. Old. Older than the park. I'm going to look.\"",
     "props": [{"sprite": "building_nose_cave", "at": [0, -1], "size": [4, 1]},
               {"sprite": "obj_island_rock_1", "at": [5, 2], "size": [1, 1]}],
     "earn": None, "rewards_money": 80},
]

# The new pieces at old sites (Phase 6b Spec, 5): a job each, with wave 1.
OLD_PIECES = [
    {"id": "pond_dock", "site": "kettle_pond", "name": "A dock for Kettle Pond", "sprite": "obj_fishing_dock", "size": [3, 1],
     "needs": {"planks": 6, "nails": 6}, "verb": "Build", "done": "A fishing dock with a rod rack. Anglers will pay for this.",
     "note": "From the Chief: \"Anglers keep asking for a dock at Kettle Pond. If you've the planks, they've the money.\"",
     "unlock": "pond_dock", "earn": {"source": "fishing", "n": [1, 3], "seasons": ["spring", "summer", "autumn"]}},
    {"id": "outlook_telescope", "site": "outlook", "name": "A telescope for the outlook", "sprite": "obj_coin_telescope", "size": [1, 1],
     "needs": {"nails": 4, "repair_kit": 1}, "verb": "Set up", "done": "The coin telescope turns smoothly. You can see a very long way.",
     "note": "From the Chief: \"Found a coin telescope in the stores. Put it on the outlook. Visitors love paying a coin to look at things they could see for free.\"",
     "unlock": "telescope", "earn": {"source": "gift_shelf", "n": [2, 5], "price": 1}},
    {"id": "cabin_woodshed", "site": "old_cabin", "name": "A woodshed and tent pads", "sprite": "obj_woodshed", "size": [3, 1],
     "needs": {"planks": 8, "nails": 6, "roofing": 2}, "verb": "Build", "done": "A woodshed, and two tent pads cleared beside it. The Old Cabin has a little campground now.",
     "note": "From the Chief: \"Campers keep pitching by the Old Cabin anyway. Give them a woodshed and two proper pads.\"",
     "unlock": "cabin_pads", "earn": {"source": "camping", "n": [0, 2], "seasons": ["spring", "summer", "autumn"]}},
    {"id": "tower_dial", "site": "static_tower", "name": "Tune Static Tower's radio", "sprite": "", "size": [1, 1], "where": "static_tower",
     "needs": {"nails": 2}, "verb": "Fix the dial", "done": "The tuning dial turns freely now. Turn it with X at the radio.",
     "note": "A page of the last ranger's journal: \"The tower radio's dial is stuck. There's a second station somewhere past the park one, very quiet. I want to hear it properly.\"",
     "unlock": "radio_dial", "earn": None, "appears": "job_done:tower_radio and job_done:mend_bridge"},
    {"id": "gord_loop", "site": "", "name": "A loop trail for Gord's Meadow", "sprite": "obj_bench", "size": [1, 1],
     "needs": {"planks": 4, "nails": 4}, "verb": "Build", "done": "A loop trail and two benches at Gord's Meadow. Visitors walk it on full-moon nights.",
     "note": "From the Chief: \"Folk keep asking about the meadow by the old burn. If it's all right to send them, give them a loop and somewhere to sit.\"",
     "unlock": "gord_loop", "appears": "creature:gord_shown", "earn": {"source": "tour", "n": [1, 3], "only_days": "full_moon"}},
]

# The five creatures (Phase 6b Spec, sections 3 and 4).
CREATURES = [
    {"id": "bears", "wave": 2, "site": "left_eye_island", "name": "The bears at the spring", "animal": "bear", "choice": False,
     "out": {"sprite": "animal_bear", "n": 2, "phases": ["dawn", "day"], "seasons": ["spring", "summer", "autumn"]},
     "line": "Three bears with very firm views on bathing etiquette.",
     "job": {"name": "The bears' timetable", "appears": "site_found:left_eye_island",
             "note": "The bears at the hot spring chase visitors off. Politely. Firmly. Find out what they want.",
             "steps": [
                 {"kind": "wait_at", "label": "Watch the spring at two different hours", "fact": "bears_watched", "n": 2, "phase": "distinct"},
                 {"kind": "be_near", "label": "Spend an hour near the bears at dawn, three days", "fact": "near:bears", "n": 3},
                 {"kind": "wait_at", "label": "Work out what they want: X at the spring", "fact": "bears_learned", "phase": "x"},
                 {"kind": "bring", "label": "Put up a timetable they can read: 2 planks", "fact": "bears_timetable", "item": "planks", "count": 2, "gate": True}]},
     "tastes": {"loves": ["berry_pie"], "likes": ["berries", "apple", "honey"], "wont": ["coffee", "hot_soup"]}},
    {"id": "wisps", "wave": 2, "site": "wisp_fen", "name": "The wisps", "animal": "wisp", "choice": True,
     "out": {"sprite": "creature_wisp", "n": 5, "phases": ["dusk", "night"], "seasons": ["spring", "summer", "autumn", "winter"]},
     "line": "Little drifting lights over Wisp Fen. They find lost things, and give them back folded.",
     "job": {"name": "Coax the wisps", "appears": "site_found:wisp_fen",
             "note": "Things lost on the far bank turn up at the fen. So, perhaps, could people.",
             "steps": [
                 {"kind": "wait_at", "label": "Watch the lights at dusk", "fact": "wisps_watched", "phase": "dusk"},
                 {"kind": "feed", "label": "Find what draws them: give them something", "fact": "fed_love:wisps"},
                 {"kind": "lay_trail", "label": "Set a wisp lantern on each fen pool", "fact": "wisp_lanterns", "item": "wisp_lantern", "spots": "fen_pools"},
                 {"kind": "wait_at", "label": "Wait at the fen at dusk", "fact": "wisps_gathered", "phase": "dusk", "gate": True}]},
     "tastes": {"loves": ["pine_resin_candle"], "likes": ["glowcap_lantern", "honey"], "wont": ["coffee"]}},
    {"id": "sprites", "wave": 3, "site": "sprite_market", "name": "The sprites", "animal": "sprite_folk", "choice": True,
     "out": {"sprite": "npc_sprite", "alt": "npc_sprite_b", "n": 4, "phases": ["night"], "seasons": ["spring", "summer", "autumn"]},
     "line": "Small, winged, keen traders. They want odd things and they want them now.",
     "job": {"name": "Earn the sprites' trust", "appears": "site_found:sprite_market",
             "note": "The empty fairy ring north of the lake is a market after dark. The sellers don't trust rangers yet.",
             "steps": [
                 {"kind": "wait_at", "label": "Visit the ring at night", "fact": "sprites_visited", "phase": "night"},
                 {"kind": "feed", "label": "Bring them odd things: three gifts", "fact": "fed:sprites", "n": 3},
                 {"kind": "be_near", "label": "Spend an hour at the market, three nights", "fact": "near:sprites", "n": 3},
                 {"kind": "hearts", "label": "Two paw hearts with the sprites", "creature": "sprites", "n": 2}]},
     "tastes": {"loves": ["lost_button", "odd_sock", "bottle_cap"], "likes": ["lost_mitten", "feather_blue_jay", "feather_crow"], "wont": ["nails", "hammer"]}},
    {"id": "raccoons", "wave": 3, "site": "raccoon_camp", "name": "The raccoons", "animal": "raccoon", "choice": False,
     "out": {"sprite": "animal_raccoon", "n": 4, "phases": ["dusk", "night"], "seasons": ["spring", "summer", "autumn"], "mayor": "npc_raccoon_mayor"},
     "line": "Raccoon Camp's citizens. Their mayor wears a bottle cap and takes it very seriously.",
     "job": {"name": "A deal with Raccoon Town", "appears": "site_found:raccoon_camp",
             "note": "The raccoons will share the old campground. For a price. The mayor will tell you the price.",
             "steps": [
                 {"kind": "wait_at", "label": "Meet the mayor: X at him at dusk", "fact": "raccoons_met", "phase": "x"},
                 {"kind": "be_near", "label": "Spend an hour at the camp at night, twice", "fact": "near:raccoons", "n": 2},
                 {"kind": "choose", "label": "Agree a deal with the mayor", "fact": "raccoons_deal"},
                 {"kind": "keep", "label": "Keep the deal two weeks running", "fact": "raccoons_weeks", "n": 2, "gate": True}]},
     "tastes": {"loves": ["churros", "muffin"], "likes": ["sandwich", "trail_mix", "apple"], "wont": ["rose_hip_tea"]},
     "deals": [{"id": "leftovers", "label": "A leftovers bin by the bathroom, filled once a week (any food)"},
               {"id": "caps", "label": "A bottle-cap toll: one bottle cap a week"},
               {"id": "naming", "label": "Call it Racoon Town on the brochure, spelled their way (stop by the sign weekly)"}]},
    {"id": "elves", "wave": 3, "site": "elf_post", "name": "The elves", "animal": "elf", "choice": True,
     "out": {"sprite": "npc_elf", "n": 3, "phases": ["dusk"], "seasons": ["spring", "summer", "autumn", "winter"]},
     "line": "Tiny, red-capped, always carrying a letter bigger than themselves.",
     "job": {"name": "The Elf Post Office", "appears": "site_found:elf_post",
             "note": "Three tiny doors at the foot of the old oak, and a mailbox. Somebody here delivers things.",
             "steps": [
                 {"kind": "wait_at", "label": "Find the doors at dusk", "fact": "elves_found", "phase": "dusk"},
                 {"kind": "choose", "label": "Leave a letter in the tiny mailbox", "fact": "elves_letter"},
                 {"kind": "be_near", "label": "Spend an hour near them at dusk, three times", "fact": "near:elves", "n": 3},
                 {"kind": "bring", "label": "A small kindness: mend the smallest door's hinge (1 nail)", "fact": "elves_hinge", "item": "nails", "count": 1},
                 {"kind": "choose", "label": "Promise to keep their secret", "fact": "elves_secret", "gate": True}]},
     "tastes": {"loves": ["honey", "muffin"], "likes": ["berries", "hazelnuts", "sweets"], "wont": ["tin_of_beans"]}},
]

NEW_ITEMS = [
    {"id": "starlight_jar", "name": "Jar of starlight", "kind": "magic", "icon": "item_starlight_jar"},
    {"id": "dew_pearl", "name": "Dew pearl", "kind": "magic", "icon": "item_dew_pearl"},
    {"id": "moonmoss", "name": "Moonmoss", "kind": "magic", "icon": "item_moonmoss"},
    {"id": "echo_shell", "name": "Echo shell", "kind": "magic", "icon": "item_echo_shell"},
    {"id": "thistle_silk", "name": "Thistle silk", "kind": "magic", "icon": "item_thistle_silk"},
    {"id": "mushroom_lantern", "name": "Mushroom lantern", "kind": "magic", "icon": "item_mushroom_lantern"},
    {"id": "lost_button", "name": "Lost button", "kind": "odd", "icon": "item_lost_button"},
    {"id": "odd_sock", "name": "Odd sock", "kind": "odd", "icon": "item_odd_sock"},
    {"id": "bottle_cap", "name": "Bottle cap", "kind": "odd", "icon": "item_bottle_cap"},
    {"id": "wisp_lantern", "name": "Wisp lantern", "kind": "material", "icon": "item_wisp_lantern"},
    {"id": "heron_feather", "name": "Heron feather", "kind": "magic", "icon": "item_feather_owl"},
    {"id": "lighthouse_logbook", "name": "Lighthouse logbook", "kind": "material", "icon": "item_lighthouse_logbook"},
]
SPRITE_GOODS = ["starlight_jar", "dew_pearl", "moonmoss", "echo_shell", "thistle_silk", "mushroom_lantern"]
ODD_THINGS = ["lost_button", "odd_sock", "bottle_cap", "lost_mitten"]


def lower_the(n):
    return "the" + n[3:] if n.startswith("The ") else n


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def strip(d):
    d["rows"] = [r for r in d["rows"] if TAG not in r]
    return d


def tagged(r, build):
    r = dict(r)
    r[TAG] = build
    return r


BUILD = {1: "0.9.10", 2: "0.9.11", 3: "0.9.13", 4: "0.9.14"}


def main():
    wave = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    with open(WORLD, encoding="utf-8") as f:
        world = json.load(f)
    pts = world["trail_job_points"]
    texts = []

    def text(i, t):
        texts.append({"id": i, "text": t})
        return i

    sites = strip(load("sites"))
    landmarks = strip(load("landmarks"))
    jobs = strip(load("jobs"))
    spots = strip(load("job_spots"))
    far = {"note": "Phase 6b: the far bank's sites, as the game draws and pays them (written by tools/gen_6b.py; do not edit by hand). props: pictures around a site, at in tiles; shows is a jobs condition, with far: atoms (scripts/game/far_sites.gd).", "rows": []}
    live = [s for s in SITES if s["wave"] <= wave]
    for s in live:
        sid = s["id"]
        b = BUILD[s["wave"]]
        spot = pts["site_" + sid]
        lm = sid
        if sid in ("left_eye_island", "right_eye_island", "nose_island"):
            lm = sid
        text("landmark_" + sid, s["name"])
        text("landmark_hint_" + sid, s["hint"])
        if not any(r["id"] == lm for r in landmarks["rows"]):
            landmarks["rows"].append(tagged({"id": lm, "name": "landmark_" + sid, "kind": "site", "reveal_radius": 20,
                                             "hint": {"text": "landmark_hint_" + sid, "offset": [7, -5], "radius": 30, "rumor": True}}, b))
        row = {"id": sid, "name": "landmark_" + sid, "structure": s.get("structure", ""), "landmark": lm, "spot": spot,
               "magic": "settle" in s, "wave": s["wave"], "reach": s.get("reach", "trail")}
        if "settle" in s:
            row["settle"] = s["settle"]
        sites["rows"].append(tagged(row, b))
        # The opening job.
        jid = "open_" + sid
        steps = [{"kind": "pack", "label": "js_pack"},
                 {"kind": "find", "label": text("js_find_" + sid, "Find " + lower_the(s["name"])), "site": sid},
                 {"kind": "map", "label": text("js_map_" + sid, "Map it"), "site": sid}]
        if s.get("structure"):
            steps.append({"kind": "repair", "label": text("js_repair_" + sid, s["repair_label"]), "structure": s["structure"]})
        elif s.get("repair"):
            rp = s["repair"]
            steps.append({"kind": "repair", "label": text("js_repair_" + sid, s["repair_label"]), "spot": rp["id"]})
            spots["rows"].append(tagged({"id": rp["id"], "where": "outdoor", "pos": [spot[0] + rp["at"][0] - rp["size"][0] // 2, spot[1] + rp["at"][1]],
                                         "size": rp["size"], "sprite": rp["sprite"], "sprite_done": rp["sprite_done"], "action": rp["action"],
                                         "needs": rp["needs"], "verb": text("fb_verb_" + rp["id"], rp["verb"]), "done_text": text("fb_done_" + rp["id"], rp["done"]),
                                         "minutes": 90}, b))
        if s.get("reach", "trail") == "trail":
            steps.append({"kind": "join_trail", "label": text("js_join_" + sid, "Join it to the park's trails"), "site": sid})
        else:
            steps[1]["label"] = text("js_find_" + sid, "Reach it: by canoe, or over the ice in winter")
        steps.append({"kind": "sign", "label": text("js_sign_" + sid, "Put up a sign naming it"), "site": sid})
        if "settle" in s:
            steps.append({"kind": "settle", "label": text("js_settle_" + sid, {
                "job:cj_bears": "Settle things with the bears",
                "job:cj_wisps": "Settle the wisps",
                "job:cj_sprites": "Earn the sprites' trust",
                "job:cj_raccoons": "Strike a deal with the raccoons",
                "job:cj_elves": "Win the elves over",
                "fact:upfalls_ledge": "Ride the falls up to the ledge, after dark",
                "fact:teeth_tune": "Learn the Teeth's tune on aurora nights",
                "fact:logbook_read": "Read the lighthouse's logbook"}[s["settle"]]), "site": sid})
        steps.append({"kind": "open", "label": text("js_open_" + sid, "Declare it open"), "site": sid})
        wave_cond = {1: "job_done:mend_bridge", 2: "far:wave:2", 3: "far:wave:3", 4: "far:wave:4"}[s["wave"]]
        jobs["rows"].append(tagged({"id": jid, "type": "exploring", "giver": "last_ranger", "name": text("jn_" + jid, "Open " + lower_the(s["name"])),
                                    "note": text("jnote_" + jid, s["note"]), "size": "large",
                                    "appears": "%s or site_found:%s" % (wave_cond, sid), "steps": steps,
                                    "rewards": [{"kind": "money", "n": s["rewards_money"]}, {"kind": "xp", "skill": "surveying", "n": 150}],
                                    "season": "until_done", "handy": ["hammer"], "on_add": {"rumor": lm}}, b))
        # What the game draws and pays.
        props = s["props"]
        if props == "ring":
            props = []
            import math
            for k in range(9):
                a = -math.pi / 2 + k * 2 * math.pi / 9
                dx, dy = round(4.5 * math.cos(a)), round(3.5 * math.sin(a))
                props.append({"sprite": "obj_ring_stone_tall" if k == 0 else "obj_ring_stone", "at": [dx, dy], "size": [1, 1]})
        elif props == "teeth":
            props = []
            for p in pts["teeth_stones"]:
                props.append({"sprite": "obj_tooth_stone", "night": "", "at": [p[0] - spot[0], p[1] - spot[1]], "size": [1, 1], "glow": "obj_tooth_stone_glow"})
        far["rows"].append({"id": sid, "wave": s["wave"], "spot": spot, "props": props, "earn": s.get("earn"), "name": "landmark_" + sid})
    # The new pieces at old sites.
    if wave >= 1:
        for p in OLD_PIECES:
            b = BUILD[1]
            if p["site"] == "":
                g = world["gate"]
                at = [int(g[0]) + 600 + 3, int(g[1]) - 505 + 2]
            elif p.get("where"):
                at = None
            else:
                srow = [r for r in sites["rows"] if r["id"] == p["site"]][0]
                lm = srow.get("spot") if srow["structure"] == "" else None
                if lm is None:
                    st = [x for x in world["structures"] if x["id"] == srow["structure"]][0]
                    lm = [st["door"][0] + 4, st["door"][1] + 1]
                at = [int(lm[0]) + 3, int(lm[1]) + 3]
            sp = {"id": p["id"], "where": p.get("where", "outdoor"), "size": p["size"], "sprite": "", "sprite_done": p["sprite"],
                  "action": "hammer" if p.get("where") is None else "x", "needs": p["needs"],
                  "verb": text("fb_verb_" + p["id"], p["verb"]), "done_text": text("fb_done_" + p["id"], p["done"]), "minutes": 60}
            if p.get("where"):
                sp["furniture"] = "radio"
            else:
                sp["pos"] = at
            spots["rows"].append(tagged(sp, b))
            jobs["rows"].append(tagged({"id": "piece_" + p["id"], "type": "exploring", "giver": "chief" if p["note"].startswith("From the Chief") else "last_ranger",
                                        "name": text("jn_piece_" + p["id"], p["name"]), "note": text("jnote_piece_" + p["id"], p["note"]), "size": "small",
                                        "appears": p.get("appears", "job_done:mend_bridge and site_open:" + p["site"]),
                                        "steps": [{"kind": "pack", "label": "js_pack", "items": p["needs"]},
                                                  {"kind": "repair", "label": text("js_piece_" + p["id"], p["verb"] + ": " + ", ".join("%d %s" % (n, k.replace("_", " ")) for k, n in p["needs"].items())), "spot": p["id"]}],
                                        "rewards": [{"kind": "unlock", "what": p["unlock"]}, {"kind": "money", "n": 40}],
                                        "season": "until_done"}, b))
            far["rows"].append({"id": "piece_" + p["id"], "piece": True, "spot": at, "props": [], "earn": p["earn"], "needs_unlock": p["unlock"], "name": "jn_piece_" + p["id"]})
    # Creatures.
    creatures = strip(load("creatures"))
    cjobs = strip(load("creature_jobs"))
    secret = strip(load("spoiler_creatures"))
    animals = strip(load("animals"))
    for c in CREATURES:
        if c["wave"] > wave:
            continue
        b = BUILD[c["wave"]]
        cid = c["id"]
        text("cr_name_" + cid, c["name"])
        creatures["rows"].append(tagged({"id": cid, "name": "cr_name_" + cid, "animal": c["animal"], "job": "cj_" + cid,
                                         "stays": "stay", "far": True, "site": c["site"], "choice": c["choice"], "out": c["out"]}, b))
        steps = []
        for k, st in enumerate(c["job"]["steps"]):
            st = dict(st)
            st["label"] = text("cjs_%s_%d" % (cid, k), st["label"])
            st.setdefault("at", "site:" + c["site"])
            if st["kind"] == "hearts":
                st["fact"] = "hearts:" + cid
            steps.append(st)
        cjobs["rows"].append(tagged({"id": "cj_" + cid, "type": "creature", "giver": "creature", "appears": c["job"]["appears"],
                                     "name": text("cj_" + cid, c["job"]["name"]), "note": text("cjnote_" + cid, c["job"]["note"]),
                                     "size": "large", "season": "until_done", "steps": steps,
                                     "rewards": [{"kind": "xp", "skill": "lore", "n": 50}, {"kind": "money", "n": 60}]}, b))
        sr = {"id": cid}
        sr.update(c["tastes"])
        if "deals" in c:
            sr["offerings"] = [{"id": d["id"], "label": text("crs_deal_" + d["id"], d["label"])} for d in c["deals"]]
        secret["rows"].append(tagged(sr, b))
        for ch in ("secret", "hint", "public"):
            pass
        text("cr_brochure_hint_" + cid, "Strange lights and small voices are reported on the far bank." if cid != "raccoons" else "Raccoon Camp: please respect the residents.")
        text("cr_brochure_public_" + cid, "See %s on the far bank!" % lower_the(c["name"]))
        text("crs_five_" + cid, "Five paw hearts. %s treat you as one of their own now. Something small and kind is waiting at the nearest shelter." % c["name"])
        if c["animal"] not in ("bear", "raccoon"):
            fw, fh, cols = {"sprite_folk": (16, 16, 4), "elf": (16, 16, 4), "wisp": (8, 12, 4)}[c["animal"]]
            animals["rows"].append(tagged({"id": c["animal"], "kind": "cousin", "cousin_of": "", "hours": c["out"]["phases"], "seasons": c["out"]["seasons"],
                                           "chance": 0.0, "shy": 0.0, "speed": 1.0, "frame": [fw, fh], "cols": cols, "sprite": "animal_" + c["animal"], "park": True,
                                           "chips": ["chip_night"], "name": text("animal_" + c["animal"], c["name"][4:].capitalize() if c["name"].startswith("The ") else c["name"]),
                                           "line": text("guide_line_" + c["animal"], c["line"]), "ground": [], "group": [1, 1], "homes": 0, "eats": ""}, b))
    if wave >= 1:
        animals["rows"].append(tagged({"id": "beaver", "kind": "animal", "cousin_of": "", "hours": ["dawn", "day", "dusk"], "seasons": ["spring", "summer", "autumn"],
                                       "chance": 0.0, "shy": 3.0, "speed": 1.0, "frame": [16, 16], "cols": 6, "sprite": "animal_beaver",
                                       "chips": ["chip_water"], "name": text("animal_beaver", "Beaver"),
                                       "line": text("guide_line_beaver", "Busy, flat-tailed, and convinced every stream wants to be a pond."),
                                       "ground": [], "group": [1, 2], "homes": 0, "eats": ""}, "0.9.10"))
    # Items.
    items = strip(load("items"))
    have = {r["id"] for r in items["rows"]}
    for it in NEW_ITEMS:
        if it["id"] in have:
            continue
        r = {"id": it["id"], "name": text("item_" + it["id"], it["name"]), "kind": it["kind"] if it["kind"] not in ("magic", "odd") else "material", "stack": 20, "icon": it["icon"]}
        items["rows"].append(tagged(r, "0.9.10"))
    recipes = strip(load("recipes"))
    if wave >= 2:
        recipes["rows"].append(tagged({"id": "wisp_lantern", "name": text("recipe_wisp_lantern", "Wisp lantern"), "station": "anywhere",
                                       "inputs": {"window_glass": 1, "pine_resin_candle": 1}, "result": {"item": "wisp_lantern", "count": 3}, "learned": "start"}, "0.9.11"))
    far["sprite_goods"] = SPRITE_GOODS
    far["odd_things"] = ODD_THINGS
    far["wave"] = wave
    # Text: the far bank's lines.
    for k, v in FAR_TEXT.items():
        text(k, v)
    t = load("text")
    have_t = {r["id"] for r in t["rows"] if TAG not in r}
    t["rows"] = [r for r in t["rows"] if TAG not in r]
    seen = set()
    for r in texts:
        if r["id"] in have_t or r["id"] in seen:
            continue
        seen.add(r["id"])
        t["rows"].append(tagged(r, "0.9.10"))
    for name, d in (("sites", sites), ("landmarks", landmarks), ("jobs", jobs), ("job_spots", spots), ("creatures", creatures),
                    ("creature_jobs", cjobs), ("spoiler_creatures", secret), ("animals", animals), ("items", items), ("recipes", recipes), ("text", t)):
        save(name, d)
    with open(os.path.join(CONTENT, "far_sites.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(far, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print("6b data written for waves 1 to %d: %d sites, %d text lines" % (wave, len(live), len(seen)))


FAR_TEXT = {
    "far_earned": "The far bank earned {money} today: {list}.",
    "far_lift_up": "The water lifts you, slow and cold and gentle, all the way to the ledge.",
    "far_lift_down": "You step off the edge and float down with the spray.",
    "far_lift_day": "By day it's just a waterfall. A very pretty one.",
    "far_ledge": "On the ledge: an old heron's nest the size of a bathtub, and a view right up the river. Your map fills in to the north.",
    "far_ledge_feather": "There's a long grey feather in the nest. You take it.",
    "far_spring_warm": "You soak in the spring until you're warm right through.",
    "far_spring_bears": "The bears look at you. It's their day. You back away politely.",
    "far_spring_visitors": "Visitors' day at the spring. The bears are sulking in the trees.",
    "far_timetable": "The timetable: paw prints on odd days, boots on even days. The bears study it gravely.",
    "far_bears_learned": "A bear taps the rock where a sign might go, then points at the sun. Then at you. Then at the sun again. They want to know whose day it is.",
    "far_den": "A bear's sleeping bottom fills the den's doorway. It snores.",
    "far_lost_visitor": "Someone's lost on the far bank, near {place}. They'll be sitting somewhere waiting.",
    "far_lost_found": "Found! They were sitting on a log, perfectly fine and very glad to see you. They leave a {money} tip at the box.",
    "far_lost_wisps": "The wisps led a lost visitor back to the trail near {place}. They left a {money} tip and a card about the \"nice lights\".",
    "far_lost_here": "\"Oh thank goodness. I followed some very pretty lights and then I didn't.\"",
    "far_market_closed": "An empty fairy ring. Pale mushrooms, nothing else. By day.",
    "far_market_wants": "The sprites look at what you're holding. Then at you. They want something odd.",
    "far_market_trade": "The sprite takes the {item} and hands over {good}.",
    "far_market_traded": "This stall has traded with you tonight. Come back tomorrow night.",
    "far_market_not_yet": "The stall-keepers turn their backs. They don't trade with strangers.",
    "far_lantern_laid": "Wisp lantern set on the pool ({n} of {of}).",
    "far_lantern_wants": "A wisp lantern would sit nicely on this pool.",
    "far_mayor": "The mayor adjusts his bottle cap and looks at you down his nose, which is hard, because he's very short.",
    "far_mayor_met": "\"Racoon Town,\" says the mayor's whole manner. \"Population: us. State your business.\"",
    "far_deal_title": "The mayor's terms",
    "far_deal_agreed": "The mayor shakes your finger. A deal.",
    "far_deal_kept": "The raccoons accept this week's due.",
    "far_deal_wants": "The deal's due this week: {what}.",
    "far_deal_done": "Already settled this week.",
    "far_bin": "The leftovers bin. The lid is held down with a rock the raccoons can lift easily.",
    "far_elves_doors": "Three tiny doors at the foot of the oak. One has a mailbox.",
    "far_letter_title": "A letter for the elves",
    "far_letter_0": "\"Hello. I'm the new ranger. Is there anything you need?\"",
    "far_letter_1": "\"Thank you for lacing my boots.\"",
    "far_letter_2": "\"Dear post office: what's your opening hours?\"",
    "far_letter_left": "You fold the letter very small and post it. Something inside says \"ooh\".",
    "far_secret_title": "The elves' secret",
    "far_secret_0": "\"I promise.\"",
    "far_secret_1": "\"Cross my heart.\"",
    "far_secret_kept": "A tiny voice: \"Good. Then you can have the post.\"",
    "far_hinge": "You fix the smallest door's hinge with the smallest nail you own. It swings without a squeak.",
    "far_post_title": "Elf post: send up to three things",
    "far_post_sent": "Posted to {where}. It'll be there by morning.",
    "far_post_arrived": "The elf post brought {n} things to {where}'s mailbox.",
    "far_post_empty": "The elf mailbox. Put something in from your hands to send it to another shelter.",
    "far_ring_quiet": "Nine stones on a bald hill. The tall one has a sun carved in it.",
    "far_ring_shadow": "Dawn on a turning day. The tall stone's shadow stretches impossibly far across the land, and ends in a circle on your map.",
    "far_ring_found": "This is where the shadow pointed. {what}",
    "far_teeth_quiet": "A curved standing stone. On aurora nights, people say, they hum.",
    "far_teeth_hum": "The stone hums under your hand. One note. Another stone further along begins to glow.",
    "far_teeth_wrong": "Silence. That wasn't the stone that was glowing.",
    "far_teeth_half": "Half the tune. The stones go quiet. The rest will have to wait for another aurora.",
    "far_teeth_learned": "The whole tune, long notes and short. It goes in the Log.",
    "far_logbook": "A lighthouse keeper's logbook, in neat handwriting. Every entry is dated the day after it was written.",
    "far_cave_not_yet": "The steps go down further than your lantern reaches. Not yet.",
    "far_lighthouse": "A small white and red lighthouse. The door is unlocked. Nobody's home.",
    "far_telescope": "You look through the coin telescope. Far off, something you haven't found yet: it goes on your map.",
    "far_telescope_none": "You look through the coin telescope. Everything out there is already on your map.",
    "far_lake_forecast": "Lake forecast: {line}",
    "far_lake_open": "Open water. The lake freezes on winter {day}.",
    "far_lake_frozen": "The ice is thick and safe. Walk to the islands.",
    "far_lake_melt": "The melt is on. Fords run deep until spring {day}.",
    "far_lake_storm": "Wind on the lake today. Stay off it in a canoe.",
    "far_dial": "You turn the dial past the park station. Static, static... and then, very quietly, a voice reading tomorrow's weather: {weather}.",
    "far_dial_stuck": "The tuning dial is stuck fast.",
    "jt_kind_settle": "Settle",
    "recipe_use_wisp_lantern": "Three lanterns to set on Wisp Fen's pools, for the wisps.",
    "item_desc_starlight_jar": "A few points of starlight, corked. Sprite goods: a magic ingredient.",
    "item_desc_dew_pearl": "Morning dew that forgot to evaporate. Sprite goods: a magic ingredient.",
    "item_desc_moonmoss": "Pale silver moss that grows only where moonlight pools. A magic ingredient.",
    "item_desc_echo_shell": "Hold it to your ear and it says back whatever you said yesterday. A magic ingredient.",
    "item_desc_thistle_silk": "Thistledown spun into shining thread. A magic ingredient.",
    "item_desc_mushroom_lantern": "A glowing mushroom cap with a loop to carry it by. A magic ingredient.",
    "item_desc_lost_button": "Somebody's coat button. The sprites would love it.",
    "item_desc_odd_sock": "One striped sock. Its partner is out there somewhere. The sprites would love it.",
    "item_desc_bottle_cap": "A bent bottle cap. Raccoon currency, and sprites like them too.",
    "item_desc_wisp_lantern": "A small glass lantern on a stake. Set one on a fen pool at Wisp Fen.",
    "item_desc_heron_feather": "A long grey feather from the nest on the Upfalls ledge. A magic ingredient.",
    "item_desc_lighthouse_logbook": "The Right Eye lighthouse's logbook. Every entry is dated the day after it was written.",
    "structure_hollow_giant": "The Hollow Giant",
    "structure_hemlock_tower": "Hemlock Tower",
    "repair_step_hg_door": "Rehang the round door",
    "repair_step_hg_window": "Glaze the little window",
    "repair_step_hg_sweep": "Sweep out the leaves",
    "far_step_counted": "That counts ({name}).",
    "far_bring_needs": "You'll need {n} {item} for this.",
    "far_due_leftovers": "any food, in the bin",
    "far_post_full": "That shelter's mailbox is full until morning.",
    "far_logbook_entries": "\"Clear. Light lit at dusk.\" \"Wind from the north. Ice by the seventh, I'd say.\" \"A ranger crossed the bridge today. Good.\"",
    "far_lake_header": "Lake weather, from Hemlock Tower:",
    "far_shadow_spring_equinox": "Half-buried in the mud by the beaver ponds: a brass button off an old ranger's coat.",
    "far_shadow_midsummer": "On the Upfalls ledge, at noon: a date cut in the rock, 1961, and a long grey feather.",
    "far_shadow_autumn_equinox": "At the logging camp: a cache of old trail markers and good planks, wrapped in oilcloth.",
    "far_shadow_midwinter": "The shadow points to the station itself.",
}

if __name__ == "__main__":
    main()
