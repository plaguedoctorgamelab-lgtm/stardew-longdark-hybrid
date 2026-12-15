"""Hollowpine Woods (Region Development, Stage 2, Area 2), 0.11.0. The one gen
script for the area (tracker fixes for it go here too). Runs
tools/gen_fixes_01053.py first (unless --no-chain), then writes:

- structures: Cedar Knob Fire Tower and Hollowpine Halt (beds, interiors);
- the five sites' rows (sites, landmarks, region_sites, jobs, job_spots);
- the easy fixes: the Kiln Track, the rest of the Old Fire Road, the
  Station Road (its gate opens only from the Hollowpine side);
- Sugaring Off, every spring while the sap runs;
- the bridge gate, step 2: Mend the bridge waits for the kiln's bridge irons;
- the Hollowpine Woods' last job (the Halt), which opens the Northern Line;
- items and text.

Run after tools/bake_world.py (it reads the baked spots; the bake reads the
structures this writes, so a first run is chain, bake, chain). Rows it
writes carry "_hw"; running it again gives the same files.

Run: python -I tools/gen_hollowpine.py
"""
import copy
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
WORLD = os.path.join(ROOT, "data", "world", "world.json")
TAG = "_hw"
BUILD = "0.11.0"
AREA = "hollowpine_woods"

# --- the five sites (spots from the bake: region.json lines.sites) -------------------------------
# repair: outdoor pieces to build, as gen_regions. props: pictures round the spot
# ("block": [dx, dy, w, h] tiles made solid, from the spot).
SITES = [
    {"id": "charcoal_kiln", "code": "H2", "name": "The Charcoal Kiln", "hint": "Kiln?",
     "note": "A notice on a post, in the last ranger's hand: \"The old charcoal kiln. The burners made charcoal here for the railway's forges. It's cracked and leaning and I've kept folk away from it. Shore it up and it'll stand another hundred years, and the history walkers would love it. The railway's old bridge irons are still stacked in the yard, by the way.\"",
     "repair": [
         {"id": "kiln_shore", "needs": {"planks": 6, "nails": 4, "stones": 10}, "sprite": "obj_charcoal_kiln", "sprite_done": "obj_charcoal_kiln_shored",
          "at": [0, -1], "size": [3, 1], "action": "hammer", "verb": "Shore up the kiln",
          "done": "Two timber braces hold the cracked side, and the fallen arch is bricked up neat. The kiln stands square again."},
         {"id": "kiln_ash_pit", "needs": {}, "sprite": "obj_firepit", "sprite_done": "", "at": [4, 2], "size": [1, 1], "action": "x",
          "verb": "Rake through the ash pit",
          "done": "Under the old ash, in a tin box gone green: the burners' ledger. Cords of wood, sacks of charcoal, and in the margins the burners' own notes on the weather and the woods. It goes in the Log."}],
     "repair_label": "Shore up the kiln: 6 planks, 4 nails, 10 stones (hammer)",
     "repair_label_2": "Rake through the ash pit beside it (X)",
     "props": [{"sprite": "obj_history_sign", "at": [-4, 2], "size": [0, 0], "shows": "site_open:charcoal_kiln"}],
     "earn": {"source": "tour", "n": [1, 3], "seasons": ["spring", "summer", "autumn"]}, "money": 120,
     "rewards_extra": [{"kind": "things", "items": {"bridge_irons": 1}},
                       {"kind": "story", "text": "hw_ledger_story", "label": "hw_ledger_label"}]},
    {"id": "cedar_knob", "code": "H3", "name": "Cedar Knob Fire Tower", "hint": "Tower?", "structure": "cedar_knob",
     "note": "A notice on a post: \"CEDAR KNOB LOOKOUT. The second fire tower. The stairs are rotten and the aerial came down in a storm, so the radio's been dead for years. Mend her, string a new aerial (there's a coil of wire in the trunk inside), and call the Chief.\"",
     "radio_label": "Take the aerial wire from the tower's trunk and call the Chief on the radio (X at the radio)",
     "money": 150},
    {"id": "sap_camp", "code": "H1", "name": "The Sugarbush Sap Camp", "hint": "Shack?",
     "note": "A notice on a post: \"THE SUGARBUSH. Best sugar maples in the park. Fix the shack's roof and its firebox, tap the four big maples (a spout and a bucket each, on the shelf), and every spring when the sap runs we'll boil it down for syrup. The pancake breakfast used to fill the whole clearing.\"",
     "repair": [
         {"id": "sap_shack", "needs": {"planks": 6, "nails": 6, "roofing": 1}, "sprite": "building_sugar_shack_broken", "sprite_done": "building_sugar_shack_repaired",
          "sprite_busy": "building_sugar_shack_boiling", "at": [2, -2], "size": [4, 1], "action": "hammer", "verb": "Mend the sugar shack",
          "done": "The shack has a roof again, and the evaporator's firebox is sound. It smells of old smoke and sugar."}],
     "repair_label": "Mend the sugar shack's roof and firebox: 6 planks, 6 nails, 1 roofing (hammer)",
     "maples": [[-6, -1], [-5, 3], [4, 3], [7, -1]],
     "maple_label": "Tap the four big maples (X at each)",
     "props": [{"sprite": "obj_sugar_maple", "at": [-9, -4], "size": [0, 0], "maple": True},
               {"sprite": "obj_sugar_maple", "at": [9, -5], "size": [0, 0], "maple": True},
               {"sprite": "obj_sugar_maple", "at": [1, 6], "size": [0, 0], "maple": True}],
     "earn": {"source": "entrance", "n": [2, 5], "seasons": ["spring"]}, "money": 120},
    {"id": "star_tarn", "code": "H4", "name": "The Star Tarn", "hint": "Pool?", "settle": "fact:star_chart_full", "magic": True,
     "note": "A notice on a post, the ink run: \"The little tarn in the pines. On clear nights it shows stars, and they are NOT the sky's stars. I started a chart, one page a night, and never finished. Clear nights only, and not when the moon's full: it washes them out.\"",
     "settle_label": "On a clear night (9 pm to 4 am, not at full moon), X at the tarn's edge: copy one page of the star chart a night, five in all",
     "props": [{"sprite": "obj_star_tarn", "at": [0, -2], "size": [0, 0], "tarn": True, "block": [-2, -4, 4, 3]}],
     "money": 100},
    {"id": "hollowpine_halt", "code": "H5", "name": "Hollowpine Halt", "hint": "Station?", "structure": "hollowpine_halt",
     "note": "From the Chief, on the radio: \"You've done the whole wood. One more: Hollowpine Halt, the old railway stop up on the line. Get the roof on and the stove lit and you'll have a bed up there. The key to the Rail Gate east hangs behind the ticket window, last I heard. Past that gate is the Northern Line.\"",
     "money": 200},
]

SITE_CLEAR = {"charcoal_kiln": 5, "cedar_knob": 5, "sap_camp": 7, "star_tarn": 5, "hollowpine_halt": 6}

STRUCTURES_NEW = {
    "cedar_knob": {"from": "hemlock_tower", "name": "Cedar Knob Fire Tower", "kind": "tower",
                   "sprite": "building_tower3_broken", "sprite_repaired": "building_tower3_repaired",
                   "repair_prefix": "ck", "starting_chest": [{"item": "aerial_wire", "count": 1}]},
    "hollowpine_halt": {"from": "test_cabin", "name": "Hollowpine Halt", "kind": "cabin",
                        "sprite": "building_halt_broken", "sprite_repaired": "building_halt_repaired"},
}

ITEMS = [
    {"id": "bridge_irons", "kind": "material", "stack": 1, "name": "Bridge irons",
     "desc": "The railway's old iron straps and bolts, from the charcoal kiln's yard. They held the Old Bridge together once."},
    {"id": "line_key", "kind": "material", "stack": 1, "name": "Rail Gate key",
     "desc": "A brass railway key with a red tag: \"LINE GATE, EAST\". From behind Hollowpine Halt's ticket window."},
    {"id": "aerial_wire", "kind": "material", "stack": 5, "name": "Aerial wire",
     "desc": "A coil of copper wire for a radio aerial."},
    {"id": "sap_bucket", "kind": "material", "stack": 8, "name": "Bucket of sap",
     "desc": "Maple sap, thin and clear and faintly sweet. Forty buckets boil down to a jar of syrup; the old evaporator is kinder than that."},
    {"id": "maple_syrup", "kind": "food", "stack": 10, "name": "Maple syrup",
     "desc": "A jar of the Sugarbush's own syrup, dark amber. A good gift, and good on anything.", "energy": 12},
    {"id": "tarn_chart", "kind": "material", "stack": 1, "name": "Star chart",
     "desc": "Five pages of stars that are not in the sky, copied from the Star Tarn. The last page's stars make the shape of a railway lamp."},
]

TEXT = {
    "structure_cedar_knob": "Cedar Knob Fire Tower",
    "structure_hollowpine_halt": "Hollowpine Halt",
    "repair_step_platform": "Platform",
    "hw_ledger_story": "The charcoal burners' ledger, found in the Charcoal Kiln's ash pit: cords of wood and sacks of charcoal, and in the margins their notes. \"Owls loud tonight.\" \"Snow on the Knob.\" \"Saw the stars in the little tarn again. Joe won't go up there.\"",
    "hw_ledger_label": "The burners' ledger, in the Log",
    "jt_r_unlock_report_in": "Report in: at any fire tower's radio, the Chief hears what you've finished",
    # The Star Tarn.
    "hw_tarn_day": "A small dark pool in the pines, ringed with mossy stones. Just water, by day. The notice said to come on a clear night.",
    "hw_tarn_cloud": "Clouds over the tarn: the water shows nothing but dark. A clear night, then.",
    "hw_tarn_moon": "The full moon lies on the water and washes everything else out. Another night.",
    "hw_tarn_early": "Not dark enough yet. The stars come into the tarn after nine.",
    "hw_tarn_today": "You've copied tonight's page already. The tarn's stars don't change till tomorrow night.",
    "hw_tarn_page": "The water is full of stars, bright and close, and none of them are the sky's. You copy what you see. (Page {n} of {of})",
    "hw_tarn_full": "The fifth page. Laid side by side, the last stars make a shape: an old railway lamp, its light pointing north up the hill, to the Halt. The chart goes in the Log.",
    "hw_tarn_done": "The tarn's stars, the ones from the chart. They're still not the sky's.",
    "hw_tarn_not_yet": "The notice post first: the tarn's job is written there.",
    # The Sap Camp.
    "hw_sap_none": "A tapped maple, spout and bucket. The sap only runs in early spring, the first two weeks.",
    "hw_sap_got": "The bucket's full of thin sweet sap. You swap it for an empty one.",
    "hw_sap_today": "This tree's given its bucket today. Tomorrow.",
    "hw_sap_no_job": "The sap's running, drip by drip. The Sugaring Off job on your clipboard says what to do with it.",
    "hw_boil_need": "The evaporator takes 4 buckets of sap and 6 firewood. You have {sap} buckets and {wood} firewood.",
    "hw_boil_done": "Three hours of stoking and stirring, the shack full of sweet steam, and the sap boils down to two jars of dark amber syrup.",
    "hw_boil_idle": "The sugar shack's evaporator, cold till the sap runs in spring.",
    # Report in.
    "hw_radio_title": "The radio",
    "hw_radio_report": "Report in",
    "hw_radio_listen": "Listen",
    "hw_report_none": "You report in. The Chief, crackly: \"Nothing finished since you last called? That's all right. Take your time out there.\"",
    "hw_report_some": "You report in: {list}. The Chief, crackly: \"Good work. That's all logged. Keep at it.\"",
    "hw_radio_hiss": "The radio hisses: no aerial. The notice said there's wire in the trunk.",
    # The gates.
    "hw_gate_other_side": "The gate's bolted from the other side. It opens from the woods.",
    "hw_rail_gate_shut": "A striped railway gate across the track, padlocked. The key would be at the Halt.",
    "rg_fire_road_done_bridge": "The Chief, on the radio: \"Road's open? Good work. Hollowpine Woods is next: the Old Fire Road runs north to it. And that bridge over the Dusk River: it needs its old irons. The charcoal burners in Hollowpine used to keep a stack. Find the kiln.\"",
    "hw_irons_bridge": "The Chief, on the radio: \"Bridge irons from the kiln? That's the Old Bridge sorted, then. I've put it on your clipboard.\"",
    "hw_nl_reached": "The Rail Gate swings open. East along the line, the old railway runs on into the trees: the Northern Line.",
}

# Partial and full trails, the gates and the rest live in region.json (the bake); the
# jobs here name their points (trail_job_points) and spots.
EASY_FIXES = [
    {"id": "hw_kiln_track", "name": "The Kiln Track",
     "note": "From the Chief: \"There's an old cart track off the fire road, just north of the gate: the Kiln Track. It runs west to the charcoal kiln and on up to Cedar Knob. Clear the brush off it and you've a way into the wood.\"",
     "label": "Clear the brush off the Kiln Track: from the fire road to the kiln and Cedar Knob (saw or axe)",
     "points": "road_kiln_track", "appears": "job_done:rg_fire_road", "money": 60},
    {"id": "hw_fire_road_rest", "name": "The Rest of the Old Fire Road",
     "note": "From the Chief: \"The fire road's open as far as the first stretch. Four more trunks lie across it between there and the railway. Clear them and the whole road's ours again.\"",
     "label": "Clear the four trunks from the rest of the fire road, north to the railway (saw and axe)",
     "points": "fire_road_rest", "appears": "job_done:rg_fire_road", "money": 80},
    {"id": "hw_station_road", "name": "The Station Road",
     "note": "From the Chief: \"The old Station Road ran from the Halt down to the meadows by the bird hide. There's a gate where it comes through the rocks, bolted on the wood's side. Clear the road and open the gate, and it's a short way home.\"",
     "label": "Clear the brush off the Station Road (saw or axe)",
     "gate_label": "Open the Station Road gate, from the wood's side (X)",
     "points": "road_station_road", "appears": "site_open:hollowpine_halt", "money": 60},
]

# Lines written before this area that it rewrites (the Chief's fire-road note
# now points to the kiln's irons).
REWRITE = {"rg_fire_road_done_bridge"}

STATION_GATE = [417, 950]
RAIL_GATE = [469, 740]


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


def structures(texts):
    sd = load("structures")
    rows = {r["id"]: r for r in sd["rows"]}
    sd["rows"] = [r for r in sd["rows"] if TAG not in r]
    for sid, c in STRUCTURES_NEW.items():
        r = copy.deepcopy(rows[c["from"]])
        for k in [k for k in r if k.startswith("_")]:
            del r[k]
        r.update({"id": sid, "name": "structure_" + sid, "kind": c["kind"], "sprite": c["sprite"], "sprite_repaired": c["sprite_repaired"],
                  "starting_chest": c.get("starting_chest", []), "has_bed": True})
        inter = r["interior"]
        inter["furniture"] = [f for f in inter["furniture"] if not any(k.startswith("_") for k in f)]
        if sid == "cedar_knob":
            r["footprint"], r["door"] = [3, 3], [1, 2]
            r["repair_steps"] = [dict(st, id=st["id"].replace("ht_", "ck_")) for st in r["repair_steps"]]
            for f in inter["furniture"]:
                if f["id"] == "radio":
                    f["kind"] = "radio"
                    f["sprite"] = "int_tower_radio_set"
                    f["sprite_on"] = "int_tower_radio_set_on"
            inter["furniture"].append({"id": "note_board", "kind": "note_board", "pos": [4, 3], "size": [1, 1], "sprite": "furniture_note_board"}) \
                if not any(f["kind"] == "note_board" for f in inter["furniture"]) else None
            r["note"] = "Hollowpine Woods (0.11.0): Cedar Knob, laid out like the other towers (Art Request 44). Its radio, strung with an aerial, lets the ranger report in."
        else:
            r["footprint"], r["door"] = [6, 3], [2, 2]
            r["repair_steps"] = [{"id": "halt_roof", "name": "repair_step_roof", "materials": {"roofing": 3, "nails": 6}},
                                 {"id": "halt_platform", "name": "repair_step_platform", "materials": {"planks": 6, "nails": 6}}]
            inter["decor"] = [{"sprite": "int_halt_timetable", "pos": [2, 1]}, {"sprite": "interior_window_curtains", "pos": [5, 0]},
                              {"sprite": "furniture_coat_hook", "pos": [8, 1]}]
            furn = []
            for f in inter["furniture"]:
                if f["id"] == "bed":
                    f = {"id": "bed", "kind": "bed", "pos": [1, 4], "size": [3, 1], "sprite": "int_halt_bench"}
                elif f["id"] in ("table", "chair"):
                    continue
                elif f["id"] == "stove":
                    # A row down, so the ticket window and the board face open floor.
                    f = dict(f, pos=[7, 5])
                furn.append(f)
            furn.append({"id": "halt_key", "kind": "job_spot", "pos": [6, 3], "size": [2, 1], "sprite": "int_ticket_window"})
            # Clear of the repair kit's spot (3..5 along the back wall).
            furn.append({"id": "note_board", "kind": "note_board", "pos": [8, 3], "size": [1, 1], "sprite": "furniture_note_board"})
            inter["furniture"] = furn
            r["found_supplies"] = [{"item": "firewood", "min": 2, "max": 4}, {"item": "tin_of_beans", "min": 0, "max": 2}, {"item": "nails", "min": 0, "max": 4}]
            r["note"] = "Hollowpine Woods (0.11.0): the old railway halt's waiting room (Art Request 44): the bench is the bed, the timetable on the wall, the ticket window with the Rail Gate's key."
        texts["structure_" + sid] = c["name"]
        sd["rows"].append(tagged(r))
    save("structures", sd)


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_fixes_01053.py")])
    texts = dict(TEXT)

    def text(i, t):
        texts[i] = t
        return i

    structures(texts)
    with open(WORLD, encoding="utf-8") as f:
        world = json.load(f)
    pts = world["trail_job_points"]
    if "site_hollowpine_halt" not in pts:
        # The first run: the bake hasn't stood the new sites yet.
        print("hollowpine: structures written; bake the world, then run again")
        t = load("text")
        have = {r["id"] for r in t["rows"]}
        t["rows"] = [r for r in t["rows"] if TAG not in r]
        for k, v in texts.items():
            if k not in have:
                t["rows"].append(tagged({"id": k, "text": v}))
        save("text", t)
        return

    sites = strip(load("sites"))
    landmarks = strip(load("landmarks"))
    jobs = strip(load("jobs"))
    spots = strip(load("job_spots"))
    items = strip(load("items"))
    foods = strip(load("foods"))
    rsites = load("region_sites")
    rsites["rows"] = [r for r in rsites["rows"] if TAG not in r]

    for s in SITES:
        sid = s["id"]
        spot = pts["site_" + sid]
        text("landmark_" + sid, s["name"])
        text("landmark_hint_" + sid, s["hint"])
        landmarks["rows"].append(tagged({"id": sid, "name": "landmark_" + sid, "kind": "site", "reveal_radius": 18,
                                         "hint": {"text": "landmark_hint_" + sid, "offset": [6, -5], "radius": 24, "rumor": True}}))
        row = {"id": sid, "name": "landmark_" + sid, "structure": s.get("structure", ""), "landmark": sid, "spot": spot,
               "magic": bool(s.get("magic", False)), "reach": "trail", "area": AREA, "code": s["code"]}
        if "settle" in s:
            row["settle"] = s["settle"]
        rspots = [rp["id"] for rp in s.get("repair", [])] + ["sap_maple_%d" % k for k in range(len(s.get("maples", [])))]
        if rspots:
            row["repair_spots"] = rspots
        sites["rows"].append(tagged(row))
        jid = "open_" + sid
        steps = [{"kind": "pack", "label": "js_pack"},
                 {"kind": "find", "label": text("js_find_" + sid, "Find " + lower_the(s["name"])), "site": sid},
                 {"kind": "map", "label": text("js_map_" + sid, "Map it"), "site": sid}]
        if s.get("structure"):
            steps.append({"kind": "repair", "label": text("js_repair_" + sid, "Repair " + lower_the(s["name"]) + " (hammer)"),
                          "structure": s["structure"]})
        for k, rp in enumerate(s.get("repair", [])):
            lab = s["repair_label"] if k == 0 else s["repair_label_%d" % (k + 1)]
            steps.append({"kind": "repair", "label": text("js_repair_%s_%d" % (sid, k), lab), "spot": rp["id"]})
            sr = {"id": rp["id"], "where": "outdoor", "pos": [spot[0] + rp["at"][0] - rp["size"][0] // 2, spot[1] + rp["at"][1]],
                  "size": rp["size"], "sprite": rp["sprite"], "sprite_done": rp["sprite_done"], "action": rp["action"],
                  "needs": rp["needs"], "verb": text("fb_verb_" + rp["id"], rp["verb"]),
                  "done_text": text("fb_done_" + rp["id"], rp["done"]), "minutes": 90 if rp["needs"] else 20}
            if "sprite_busy" in rp:
                sr["sprite_busy"] = rp["sprite_busy"]
            spots["rows"].append(tagged(sr))
        if s.get("maples"):
            ids = []
            for k, at in enumerate(s["maples"]):
                mid = "sap_maple_%d" % k
                ids.append(mid)
                spots["rows"].append(tagged({"id": mid, "where": "outdoor", "pos": [spot[0] + at[0], spot[1] + at[1]], "size": [1, 1],
                                             "sprite": "obj_sugar_maple", "sprite_autumn": "obj_sugar_maple_autumn", "sprite_winter": "obj_sugar_maple_bare",
                                             "sprite_done": "obj_sugar_maple_tapped", "action": "x", "needs": {},
                                             "verb": text("fb_verb_sap_maple", "Tap the maple"),
                                             "done_text": text("fb_done_sap_maple", "You drive a spout into the trunk and hang a covered bucket on it."),
                                             "minutes": 15, "shows": "job_active:open_sap_camp or job_done:open_sap_camp"}))
            steps.append({"kind": "clean", "label": text("js_tap_" + sid, s["maple_label"]), "spots": ids})
        if sid == "cedar_knob":
            spots["rows"].append(tagged({"id": "cedar_radio", "where": "cedar_knob", "furniture": "radio", "action": "x",
                                         "needs": {"aerial_wire": 1}, "verb": text("fb_verb_cedar_radio", "String the aerial and call the Chief"),
                                         "done_text": text("fb_done_cedar_radio", "You climb the ladder with the wire and string it from the roof mast. Back at the set, the valves warm, the hiss clears, and the Chief's voice comes through: \"Cedar Knob? Well, I'll be. I hear you loud and clear. Call in from any tower when you've finished something, and I'll log it.\""),
                                         "minutes": 45}))
            steps.append({"kind": "repair", "label": text("js_radio_" + sid, s["radio_label"]), "spot": "cedar_radio"})
        if sid == "hollowpine_halt":
            steps.append({"kind": "light", "label": text("js_light_" + sid, "Light the stove in the waiting room"), "structure": sid})
            spots["rows"].append(tagged({"id": "halt_key", "where": "hollowpine_halt", "furniture": "halt_key", "action": "x",
                                         "needs": {}, "gives": {"line_key": 1}, "verb": text("fb_verb_halt_key", "Reach behind the ticket window"),
                                         "done_text": text("fb_done_halt_key", "On a hook behind the grille: a brass key with a red tag. \"LINE GATE, EAST.\""),
                                         "minutes": 5}))
            steps.append({"kind": "repair", "label": text("js_key_" + sid, "Take the key from behind the ticket window"), "spot": "halt_key"})
            spots["rows"].append(tagged({"id": "rail_gate", "where": "outdoor", "pos": RAIL_GATE, "size": [1, 1],
                                         "sprite": "obj_rail_gate", "sprite_done": "obj_rail_gate_open", "action": "x",
                                         "needs": {"line_key": 1}, "verb": text("fb_verb_rail_gate", "Unlock the Rail Gate"),
                                         "done_text": text("fb_done_rail_gate", "The padlock opens with the brass key, and the striped arm swings up off the track."),
                                         "minutes": 10, "blocks": True}))
            steps.append({"kind": "repair", "label": text("js_gate_" + sid, "Unlock the Rail Gate on the railbed east"), "spot": "rail_gate"})
        steps.append({"kind": "join_trail", "label": text("js_join_" + sid, "Join it to the park's trails"), "site": sid})
        steps.append({"kind": "sign", "label": text("js_sign_" + sid, "Put up a sign naming it"), "site": sid})
        if "settle" in s:
            steps.append({"kind": "settle", "label": text("js_settle_" + sid, s["settle_label"]), "site": sid})
        steps.append({"kind": "open", "label": text("js_open_" + sid, "Declare it open"), "site": sid})
        appears = "start_done and site_found:%s" % sid
        last = sid == "hollowpine_halt"
        if last:
            appears += "".join(" and site_open:" + o["id"] for o in SITES if o["id"] != sid)
        rewards = [{"kind": "money", "n": s["money"]}, {"kind": "xp", "skill": "surveying", "n": 150 if last else 120}]
        if sid == "cedar_knob":
            rewards.insert(0, {"kind": "unlock", "what": "report_in"})
        rewards += s.get("rewards_extra", [])
        jr = {"id": jid, "type": "exploring", "giver": "chief" if last else "last_ranger", "name": text("jn_" + jid, "Open " + lower_the(s["name"])),
              "note": text("jnote_" + jid, s["note"]), "size": "large", "appears": appears, "steps": steps, "rewards": rewards,
              "season": "until_done", "handy": ["hammer"], "area": AREA}
        if last:
            jr["last_of_area"] = True
        jobs["rows"].append(tagged(jr))
        props = []
        for p in s.get("props", []):
            props.append(dict(p))
        rsites["rows"].append(tagged({"id": sid, "code": s["code"], "spot": spot, "notice_at": [-3, -2], "job": jid,
                                      "props": props, "earn": s.get("earn"), "name": "landmark_" + sid}))

    # The easy fixes.
    for e in EASY_FIXES:
        steps = [{"kind": "clear", "label": text("js_" + e["id"], e["label"]), "points": e["points"]}]
        if e["id"] == "hw_station_road":
            spots["rows"].append(tagged({"id": "station_road_gate", "where": "outdoor", "pos": STATION_GATE, "size": [1, 1],
                                         "sprite": "obj_wood_gate", "sprite_done": "obj_wood_gate_open", "action": "x",
                                         "needs": {}, "from_side": [-1, 0], "verb": text("fb_verb_station_road_gate", "Draw the bolt"),
                                         "done_text": text("fb_done_station_road_gate", "The bolt's stiff, but it draws. The gate swings open onto the meadows."),
                                         "minutes": 5, "blocks": True}))
            steps.append({"kind": "repair", "label": text("js_hw_station_road_gate", e["gate_label"]), "spot": "station_road_gate"})
        jobs["rows"].append(tagged({"id": e["id"], "type": "trail", "giver": "chief", "name": text("jn_" + e["id"], e["name"]),
                                    "note": text("jnote_" + e["id"], e["note"]), "size": "medium", "appears": e["appears"], "steps": steps,
                                    "rewards": [{"kind": "money", "n": e["money"]}, {"kind": "xp", "skill": "trailcraft", "n": 80}],
                                    "season": "until_done", "handy": ["saw", "axe"], "area": AREA}))

    # Sugaring Off: every spring, while the sap runs.
    jobs["rows"].append(tagged({"id": "sugaring_off", "type": "upkeep", "every_year": True, "giver": "last_ranger", "name": text("jn_sugaring_off", "Sugaring Off"),
                                "note": text("jnote_sugaring_off", "The sap's running at the Sugarbush! Gather a bucket from each tapped maple (X), bring firewood, and boil it down in the shack's evaporator. The sap only runs for the first two weeks of spring."),
                                "size": "medium", "appears": "season:spring and site_open:sap_camp",
                                "steps": [{"kind": "pack", "label": text("js_sugaring_pack", "Gather 4 buckets of sap from the tapped maples, and bring 6 firewood"),
                                           "items": {"sap_bucket": 4, "firewood": 6}},
                                          {"kind": "collect", "label": text("js_sugaring_boil", "Boil it down in the shack's evaporator (X at the shack): 3 hours"),
                                           "place": "sugaring"}],
                                "rewards": [{"kind": "money", "n": 40}, {"kind": "xp", "skill": "woodcraft", "n": 60}],
                                "season": "spring", "area": AREA}))

    # The bridge gate, step 2 (decided 14 Dec): Mend the bridge waits for the kiln's irons.
    for r in jobs["rows"]:
        if r["id"] == "mend_bridge":
            r["appears"] = "job_done:find_bridge and job_done:open_charcoal_kiln"
            for stp in r["steps"]:
                if stp["kind"] == "pack":
                    stp["items"] = dict(stp.get("items", {}), bridge_irons=1)
            r[TAG + "_bridge"] = BUILD
    for r in spots["rows"]:
        if r["id"] == "bridge_mend":
            r["needs"] = dict(r.get("needs", {}), bridge_irons=1)
            r[TAG + "_bridge"] = BUILD

    for it in ITEMS:
        text("item_" + it["id"], it["name"])
        text("item_desc_" + it["id"], it["desc"])
        items["rows"].append(tagged({"id": it["id"], "name": "item_" + it["id"], "kind": it["kind"], "stack": it["stack"], "icon": "item_" + it["id"]}))
        if it["kind"] == "food":
            foods["rows"].append(tagged({"id": it["id"], "item": it["id"], "energy": it["energy"], "warmth": 0}))

    # The area's last job opens the Northern Line.
    areas = load("park_areas")
    for a in areas["rows"]:
        if a["id"] == AREA:
            a["last_job"] = "open_hollowpine_halt"

    t = load("text")
    t["rows"] = [r for r in t["rows"] if TAG not in r]
    have = {r["id"]: r for r in t["rows"]}
    for k, v in texts.items():
        if k in have:
            # Only the lines this area means to rewrite; others keep theirs.
            if k in REWRITE:
                have[k]["text"] = v
                have[k][TAG + "_text"] = BUILD
                continue
            sys.exit("gen_hollowpine: text %s is already in the game" % k)
        t["rows"].append(tagged({"id": k, "text": v}))
    for name, d in (("sites", sites), ("landmarks", landmarks), ("jobs", jobs), ("job_spots", spots), ("items", items),
                    ("foods", foods), ("text", t), ("region_sites", rsites), ("park_areas", areas)):
        save(name, d)
    print("hollowpine: %d sites, %d easy fixes, %d text lines" % (len(SITES), len(EASY_FIXES), len(texts)))


if __name__ == "__main__":
    main()
