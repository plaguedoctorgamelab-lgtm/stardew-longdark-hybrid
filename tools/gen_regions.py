"""Region Development Spec, phase one (Stage 0 and Stage 1, Lantern Meadows).
Runs tools/gen_fixes_01042.py first (unless --no-chain), then writes:

- park_areas.json: the six areas, in order, with their shapes and last jobs;
- region_sites.json: what the game draws and pays at the new sites (props,
  the site notice post, earnings), read by scripts/game/regions.gd;
- the new sites' rows (sites, landmarks, job_spots, jobs, items, text).

Run after tools/bake_world.py (it reads the baked spots). Rows it writes
carry "_rg"; running it again gives the same files.

Run: python -I tools/gen_regions.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
WORLD = os.path.join(ROOT, "data", "world", "world.json")
TAG = "_rg"
BUILD = "0.10.48"

# --- the six areas (tile coordinates; the first shape a point falls in wins) ---------------------
AREAS = [
    {"id": "lantern_meadows", "name": "Lantern Meadows", "sub": "{park}, the meadows by the station",
     # 0.10.54 (tracker #167): the west edge follows ring one's ridge (the
     # fire road's cut is the one way north), keeps the creek inside, and a
     # corridor runs along the cart trail past the logging camp to the bridge.
     "shape": [[0, 1214], [212, 1214], [214, 1188], [300, 1184], [360, 1104], [400, 964], [540, 844], [740, 844],
               [760, 826], [800, 822], [828, 808], [880, 806], [880, 840], [840, 870], [800, 872], [775, 882],
               [740, 892], [718, 930], [700, 964], [660, 1104], [470, 1144], [385, 1184], [385, 1472], [0, 1472]],
     "center": [190, 1330], "emblem": "map_area_lantern_meadows", "last_job": "rg_fire_road"},
    {"id": "hollowpine_woods", "name": "The Hollowpine Woods", "sub": "{park}, the first forest",
     "shape": [[0, 544], [470, 544], [470, 904], [400, 964], [360, 1104], [300, 1184], [214, 1188], [212, 1214], [0, 1214]],
     "center": [220, 900], "emblem": "map_area_hollowpine_woods", "last_job": ""},
    {"id": "northern_line", "name": "The Northern Line", "sub": "{park}, the old railway",
     "shape": [[470, 544], [880, 544], [880, 844], [540, 844], [470, 904]],
     "center": [660, 700], "emblem": "", "last_job": ""},
    {"id": "river_and_swamp", "name": "River and Swamp", "sub": "{park}, the river and the swamp",
     "shape": [[700, 844], [900, 844], [900, 1472], [385, 1472], [385, 1184], [470, 1144], [660, 1104], [700, 964]],
     "center": [640, 1250], "emblem": "", "last_job": ""},
    {"id": "skull_lake_north", "name": "Skull Lake North", "sub": "{park}, the far bank",
     "shape": [[880, 544], [1472, 544], [1472, 1044], [900, 1044], [900, 844], [880, 844]],
     "center": [1200, 680], "emblem": "map_area_skull_lake_country", "last_job": ""},
    {"id": "skull_lake_south", "name": "Skull Lake South", "sub": "{park}, south of the lake",
     "shape": [[900, 1044], [1472, 1044], [1472, 1472], [900, 1472]],
     "center": [1180, 1260], "emblem": "", "last_job": ""},
]

# --- Lantern Meadows' new sites (L2 was cut by Mark) ---------------------------------------------
# repair: job spots to build, in order, {id, needs, sprite, sprite_done, at [dx, dy], size, verb, done}.
# props: pictures round the spot, as in far_sites.json. settle: a far/creature fact that settles it.
SITES = [
    {"id": "picnic_terraces", "code": "L1", "name": "The Picnic Terraces", "hint": "Steps?",
     "note": "A notice on a post, in the last ranger's hand: \"These flat steps, a good walk south of the Outlook, were the old picnic ground. Wall them up again and put out tables and bins (the flags by this post mark where), and the day visitors will come and eat their sandwiches looking at the view.\"",
     "repair": [
         {"id": "terrace_walls", "needs": {"stones": 8}, "sprite": "", "sprite_done": "obj_terrace_wall", "at": [0, 2], "size": [3, 1],
          "verb": "Wall up the terraces", "done": "Three low stone walls hold the steps flat again."},
         {"id": "terrace_tables", "needs": {"planks": 6, "nails": 4}, "sprite": "", "sprite_done": "obj_picnic_table", "at": [-3, -1], "size": [1, 1],
          "verb": "Set out tables and bins", "done": "Picnic tables on the terraces, and bins beside them."}],
     "repair_label": "Wall up the terraces at the flag by the notice post: 8 stones (X, hammer in your pack)",
     "repair_label_2": "Set out tables and bins at the other flag: 6 planks, 4 nails (X)",
     "props": [
         {"sprite": "obj_terrace_wall", "at": [0, -3], "size": [0, 0], "shows": "spot_done:terrace_walls"},
         {"sprite": "obj_terrace_wall", "at": [0, 5], "size": [0, 0], "shows": "spot_done:terrace_walls"},
         {"sprite": "obj_picnic_table", "at": [3, -1], "size": [0, 0], "shows": "spot_done:terrace_tables"},
         {"sprite": "obj_picnic_table", "at": [0, 4], "size": [0, 0], "shows": "spot_done:terrace_tables"},
         {"sprite": "obj_trash_can", "at": [5, 0], "size": [0, 0], "shows": "spot_done:terrace_tables"}],
     "earn": {"source": "entrance", "n": [2, 6], "seasons": ["spring", "summer", "autumn"]}, "money": 100},
    {"id": "trout_pool", "code": "L3", "name": "The Trout Pool", "hint": "Pool?",
     "note": "A notice on a post: \"TROUT POOL. The best fishing in the meadows, if anyone would build the anglers a dock again. Visitors only: the ranger has work to do.\"",
     "repair": [
         {"id": "anglers_dock", "needs": {"planks": 6, "nails": 6}, "sprite": "", "sprite_done": "obj_fishing_dock", "at": [-3, 1], "size": [3, 1],
          "verb": "Build the anglers' dock", "done": "A dock reaches out over the pool. Anglers will pay to stand on it."}],
     "repair_label": "Build the anglers' dock: 6 planks, 6 nails",
     "props": [
         {"sprite": "obj_anglers_sign", "at": [2, -2], "size": [0, 0], "shows": "site_open:trout_pool"}],
     "earn": {"source": "fishing", "n": [1, 4], "seasons": ["spring", "summer", "autumn"]}, "money": 100},
    {"id": "bird_blind", "code": "L4", "name": "The Meadow Bird Blind", "hint": "Hide?", "settle": "fact:bird_log_full",
     "note": "A notice on a post: \"Gord's Meadow has more birds than anywhere in the park. The old hide fell in years back. Rebuild it, then sit in it and keep the bird log, so the birders know what to look for.\"",
     "repair": [
         {"id": "bird_blind_hide", "needs": {"planks": 8, "nails": 6, "roofing": 1}, "sprite": "obj_bird_blind", "sprite_done": "obj_bird_blind_built", "at": [0, 0], "size": [3, 1],
          "verb": "Rebuild the hide", "done": "The hide stands again, with a long low slot to watch through."}],
     "repair_label": "Rebuild the hide: 8 planks, 6 nails, 1 roofing",
     "settle_label": "Keep the bird log: sit in the hide on five days",
     "props": [],
     "earn": {"source": "tour", "n": [1, 3], "seasons": ["spring", "summer", "autumn"]}, "money": 100},
    {"id": "hum_stones", "code": "L5", "name": "The Hum Stones", "hint": "Stones?", "settle": "fact:hum_tuned", "magic": True,
     "note": "A notice on a post, the paper soft with rain: \"Five old stones in the woods west of the stream. On rainy nights they hum, each its own note. I think they were a chime once, played low to high. I never got the order right.\"",
     "settle_label": "On a rainy night, press X at each stone (or strike it with the hammer), lowest note to highest",
     "props": "hum",
     "earn": {"source": "tour", "n": [1, 3], "only_days": "rain"}, "money": 100},
]

# The stones' places round their spot.
HUM_AT = [[-4, -1], [-2, -3], [1, -3], [3, -1], [0, 2]]

FIRE_ROAD = {
    "id": "rg_fire_road", "code": "L6", "name": "The Old Fire Road",
    "note": "From the Chief: \"The meadows look grand. Next: the Old Fire Road, west of the station. It runs north along the fence all the way to the old railway, and it's been chained shut since before my time. The last ranger kept the key under the flat stone by the Old Cabin's woodpile. Open the gate, clear the first stretch, and Hollowpine Woods is yours.\"",
    "key_at": [349, 1257],
}

TEXT = {
    "rg_notice": "A notice on a post.",
    "rg_notice_done": "The notice has a tick on it now, in your own hand.",
    "rg_notice_later": "A notice on a post. The paper says the site's work starts once the station's own first jobs are done.",
    "rg_area_reached": "{area} is open to you now.",
    "rg_fire_road_done": "The Chief, on the radio: \"Road's open? Good work. Hollowpine Woods is next: the Old Fire Road runs north to it. There'll be notices out there when you're ready.\"",
    "rg_supply_drop": "The weekly supply drop came: {list}.",
    "rg_supply_drop_1": "The supply truck left this week's planks and nails: {list}.",
    "rg_supply_drop_2": "Fresh supplies in the lockers: {list}.",
    "rg_supply_line": "{items} at {place}",
    "rg_cart_bed": "The cart bed",
    "rg_canoe_bag": "The canoe's dry bag",
    "rg_vehicle_title": "The {vehicle}",
    "rg_vehicle_ride": "Get in",
    "rg_vehicle_store": "Open the storage",
    "rg_hide_sit": "You sit in the hide with the log open. {bird} goes past the slot. You write it down. ({n} of {of} days)",
    "rg_hide_today": "You've kept the bird log today already. Tomorrow.",
    "rg_hide_full": "The bird log is full: five days of birds. The birders will be glad of it.",
    "rg_hide_dark": "Too dark to see birds now. Come back by day.",
    "rg_hide_not_yet": "The hide needs rebuilding before you can sit in it.",
    "rg_hum_quiet": "An old standing stone, mossy, with one carved line. Quiet now. The notice said they hum on rainy nights: come back after dark when it rains.",
    "rg_hum_note_0": "The stone hums under your hand: a deep, slow note you feel in your boots.",
    "rg_hum_note_1": "The stone hums under your hand: a low note, like a far-off horn.",
    "rg_hum_note_2": "The stone hums under your hand: a middle note, warm and round.",
    "rg_hum_note_3": "The stone hums under your hand: a high note, clear as a bell.",
    "rg_hum_note_4": "The stone hums under your hand: a thin high note, almost a whistle.",
    "rg_hum_right": "The note holds and joins the one before. ({n} of 5)",
    "rg_hum_wrong": "The hum breaks off. All five stones go quiet, then begin again, one by one. Start from the lowest.",
    "rg_hum_tuned": "All five notes hang in the rain together, lowest to highest: a chord the woods seem to have been waiting for. Then the stones go still. It goes in the Log.",
    "rg_hum_played": "The stones hum their chord again, lowest to highest, and the rain seems softer for it.",
    "rg_key_stone": "A flat stone by the woodpile.",
    "area_northern_line": "The Northern Line",
    "area_river_and_swamp": "River and Swamp",
    "area_skull_lake_north": "Skull Lake North",
    "area_skull_lake_south": "Skull Lake South",
    "item_gate_key": "Fire road key",
    "item_desc_gate_key": "A big old iron key on a ring, with a cardboard tag: \"F.R.\" It opens the Old Fire Road gate.",
}

BIRDS = ["A blue jay", "A pair of chickadees", "A cardinal", "A crow", "A woodpecker", "A hawk, very high", "A robin", "Some sparrows"]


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


def tagged(r):
    r = dict(r)
    r[TAG] = BUILD
    return r


def lower_the(n):
    return "the" + n[3:] if n.startswith("The ") else n


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_fixes_01042.py")])
    with open(WORLD, encoding="utf-8") as f:
        world = json.load(f)
    pts = world["trail_job_points"]
    texts = dict(TEXT)

    def text(i, t):
        texts[i] = t
        return i

    sites = strip(load("sites"))
    landmarks = strip(load("landmarks"))
    jobs = strip(load("jobs"))
    spots = strip(load("job_spots"))
    items = strip(load("items"))
    out = {"note": "Region Development Spec: the new sites as the game draws and pays them (written by tools/gen_regions.py; do not edit by hand). Read by scripts/game/regions.gd. props as in far_sites.json; notice: the site notice post (rule 4), at its spot plus notice_at.",
           "rows": []}
    for s in SITES:
        sid = s["id"]
        spot = pts["site_" + sid]
        text("landmark_" + sid, s["name"])
        text("landmark_hint_" + sid, s["hint"])
        landmarks["rows"].append(tagged({"id": sid, "name": "landmark_" + sid, "kind": "site", "reveal_radius": 18,
                                         "hint": {"text": "landmark_hint_" + sid, "offset": [6, -5], "radius": 24, "rumor": True}}))
        row = {"id": sid, "name": "landmark_" + sid, "structure": "", "landmark": sid, "spot": spot,
               "magic": bool(s.get("magic", False)), "reach": "trail", "area": "lantern_meadows", "code": s["code"]}
        if "settle" in s:
            row["settle"] = s["settle"]
        if s.get("repair"):
            row["repair_spots"] = [rp["id"] for rp in s["repair"]]
        sites["rows"].append(tagged(row))
        jid = "open_" + sid
        steps = [{"kind": "pack", "label": "js_pack"},
                 {"kind": "find", "label": text("js_find_" + sid, "Find " + lower_the(s["name"])), "site": sid},
                 {"kind": "map", "label": text("js_map_" + sid, "Map it"), "site": sid}]
        for k, rp in enumerate(s.get("repair", [])):
            lab = s["repair_label"] if k == 0 else s["repair_label_%d" % (k + 1)]
            steps.append({"kind": "repair", "label": text("js_repair_%s_%d" % (sid, k), lab), "spot": rp["id"]})
            spots["rows"].append(tagged({"id": rp["id"], "where": "outdoor",
                                         "pos": [spot[0] + rp["at"][0] - rp["size"][0] // 2, spot[1] + rp["at"][1]],
                                         "size": rp["size"], "sprite": rp["sprite"], "sprite_done": rp["sprite_done"], "action": "hammer",
                                         "needs": rp["needs"], "verb": text("fb_verb_" + rp["id"], rp["verb"]),
                                         "done_text": text("fb_done_" + rp["id"], rp["done"]), "minutes": 90}))
        steps.append({"kind": "join_trail", "label": text("js_join_" + sid, "Join it to the park's trails"), "site": sid})
        steps.append({"kind": "sign", "label": text("js_sign_" + sid, "Put up a sign naming it"), "site": sid})
        if "settle" in s:
            steps.append({"kind": "settle", "label": text("js_settle_" + sid, s["settle_label"]), "site": sid})
        steps.append({"kind": "open", "label": text("js_open_" + sid, "Declare it open"), "site": sid})
        jobs["rows"].append(tagged({"id": jid, "type": "exploring", "giver": "last_ranger", "name": text("jn_" + jid, "Open " + lower_the(s["name"])),
                                    "note": text("jnote_" + jid, s["note"]), "size": "large",
                                    "appears": "start_done and site_found:%s" % sid, "steps": steps,
                                    "rewards": [{"kind": "money", "n": s["money"]}, {"kind": "xp", "skill": "surveying", "n": 120}],
                                    "season": "until_done", "handy": ["hammer"], "area": "lantern_meadows"}))
        props = s["props"]
        if props == "hum":
            props = []
            for k, at in enumerate(HUM_AT):
                props.append({"sprite": "obj_hum_stone_%d" % k, "at": at, "size": [1, 1], "hum": k})
        out["rows"].append({"id": sid, "code": s["code"], "spot": spot, "notice_at": [-3, -2], "job": jid,
                            "props": props, "earn": s.get("earn"), "name": "landmark_" + sid})
    # L6, the last job: the Old Fire Road.
    fr = FIRE_ROAD
    gate = pts["fire_road_gate"]
    spots["rows"].append(tagged({"id": "fire_road_key", "where": "outdoor", "pos": fr["key_at"], "size": [1, 1],
                                 "sprite": "detail_flat_stone", "sprite_done": "", "action": "x", "needs": {},
                                 "gives": {"gate_key": 1}, "shows": "job_active:rg_fire_road",
                                 "verb": text("fb_verb_fire_road_key", "Lift the stone"),
                                 "done_text": text("fb_done_fire_road_key", "Under the stone, wrapped in oilcloth: a big iron key tagged \"F.R.\""), "minutes": 5}))
    spots["rows"].append(tagged({"id": "fire_road_gate", "where": "outdoor", "pos": [gate[0] - 1, gate[1]], "size": [3, 1],
                                 "sprite": "obj_fire_road_gate", "sprite_done": "obj_fire_road_gate_open", "action": "x",
                                 "needs": {"gate_key": 1}, "verb": text("fb_verb_fire_road_gate", "Unlock the gate"),
                                 "done_text": text("fb_done_fire_road_gate", "The padlock gives with a shriek of rust. The chain slides off and the gate swings open onto the old road north."),
                                 # 0.10.54 (#167): shut, it fills the cut through the ridge.
                                 "minutes": 20, "blocks": True}))
    jobs["rows"].append(tagged({"id": fr["id"], "type": "exploring", "giver": "chief", "name": text("jn_" + fr["id"], fr["name"]),
                                "note": text("jnote_" + fr["id"], fr["note"]), "size": "large",
                                "appears": " and ".join("site_open:" + s["id"] for s in SITES),
                                "steps": [{"kind": "find_thing", "label": text("js_rg_fire_road_key", "Find the gate key by the Old Cabin's woodpile"), "item": "gate_key"},
                                          {"kind": "repair", "label": text("js_rg_fire_road_gate", "Unlock the gate on the Old Fire Road"), "spot": "fire_road_gate"},
                                          {"kind": "clear", "label": text("js_rg_fire_road_clear", "Clear the first stretch of the road north: saw and axe"), "points": "fire_road_first"}],
                                "rewards": [{"kind": "money", "n": 150}, {"kind": "xp", "skill": "trailcraft", "n": 150}],
                                "season": "until_done", "handy": ["saw", "axe"], "area": "lantern_meadows", "last_of_area": True}))
    for k, b in enumerate(BIRDS):
        text("rg_bird_%d" % k, b)
    items["rows"].append(tagged({"id": "gate_key", "name": "item_gate_key", "kind": "material", "stack": 1, "icon": "item_gate_key"}))
    # The areas.
    areas = {"note": "Region Development Spec: the park's six areas, in order (written by tools/gen_regions.py). shape: tile coordinates; the first shape a point falls in wins. last_job: finishing it opens the next area.",
             "rows": []}
    # walled: rock along its borders with the other walled areas (0.10.54,
    # tracker #167; laid by tools/ring_lines.py from region.json "area_walls").
    with open(os.path.join(ROOT, "data", "world", "region.json"), encoding="utf-8") as f:
        walled = set(json.load(f)["lines"].get("area_walls", {}).get("areas", []))
    for k, a in enumerate(AREAS):
        text("area_" + a["id"], a["name"])
        text("area_sub_" + a["id"], a["sub"])
        areas["rows"].append({"id": a["id"], "order": k + 1, "name": "area_" + a["id"], "shape": a["shape"], "center": a["center"],
                              "emblem": a["emblem"], "last_job": a["last_job"], "walled": a["id"] in walled})
    text("rg_walled_back", "You wake at the station. The woods past the rocks are shut to you for now.")
    # Stage 0: a note board in every shelter (the towers have theirs).
    sd = load("structures")
    for r in sd["rows"]:
        at = {"test_cabin": [6, 3], "hollow_giant": [6, 5]}.get(r["id"])
        if at is None or "interior" not in r:
            continue
        furn = [f for f in r["interior"]["furniture"] if TAG not in f]
        if not any(f.get("kind") == "note_board" for f in furn):
            furn.append({"id": "note_board", "kind": "note_board", "pos": at, "size": [1, 1], "sprite": "furniture_note_board", TAG: BUILD})
        r["interior"]["furniture"] = furn
    save("structures", sd)
    # Text, last: rows already written by others keep theirs.
    t = load("text")
    t["rows"] = [r for r in t["rows"] if TAG not in r]
    have = {r["id"] for r in t["rows"]}
    for k, v in texts.items():
        if k in have:
            continue
        t["rows"].append(tagged({"id": k, "text": v}))
    for name, d in (("sites", sites), ("landmarks", landmarks), ("jobs", jobs), ("job_spots", spots), ("items", items), ("text", t)):
        save(name, d)
    save("region_sites", out)
    save("park_areas", areas)
    print("regions: %d sites, %d areas, %d text lines" % (len(SITES), len(AREAS), len(texts)))


if __name__ == "__main__":
    main()
