"""First Days (docs/First Days Spec.md, built as 0.10.25), content side.
Runs tools/gen_fixes_01023.py first (unless --no-chain), then:

- adds the day-1 chain (Firewood for the Station, Put Up a Sign, Clear the
  Storm Mess), Meet the Mayor, the noticed "Desk's a mess" and day 2's
  Survey the Gate Area, with their spots, items, recipe and words;
- retires Get the Station Shipshape as the first job: it appears "never",
  and everything that waited on it waits on "start_done" (it, or the gate
  survey, done);
- puts the park's name ({park}) where the park is named: the title sign,
  the area signs, the radio, the pack, the mayor's welcome.

Numbers come from data/tuning/tuning.json ("first_days"). Rows it adds
carry "_fd"; running it again gives the same files.

Run: python -I tools/gen_first_days.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TUNING = os.path.join(ROOT, "data", "tuning", "tuning.json")
TAG = "0.10.25"


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def tuning():
    with open(TUNING, encoding="utf-8") as f:
        return json.load(f)["first_days"]


def put_rows(table, rows):
    """Replaces this tool's rows in a table with `rows` (each tagged)."""
    d = load(table)
    ids = {r["id"] for r in rows}
    keep = [r for r in d["rows"] if r.get("_fd") != TAG and r["id"] not in ids]
    for r in rows:
        r["_fd"] = TAG
    d["rows"] = keep + rows
    save(table, d)


# --- words ---------------------------------------------------------------------------------

TEXT = {
    # The chain.
    "jn_fd_firewood": "Firewood for the Station",
    "jnote_fd_firewood": "Last night's storm brought a big pine down just past the home clearing. The station's wood box is empty, so that's handy. Take the axe from the station chest, follow the faint path east to the tree, cut it up and stack the wood at home. Set the one good board aside; you'll want it. The Chief",
    "js_fd_axe": "Take the axe from the station chest",
    "js_fd_cut": "Cut up the downed pine",
    "js_fd_stack": "Stack {n} firewood in the station's wood box",
    "jn_fd_sign": "Put Up a Sign",
    "jnote_fd_sign": "The old park sign blew down years ago and nobody ever agreed on a name. Carve one into the good board and put it up beside the station path. Whatever you carve, that's what the place is called. The Chief",
    "js_fd_carve": "Carve the park's name into the board",
    "js_fd_put_up": "Put the sign up beside the station path",
    "jn_fd_storm": "Clear the Storm Mess",
    "jnote_fd_storm": "The storm left the clearing a mess. Pick up the branches (they make good kindling for the wood box), clear the leaves, chop the big branch on the trail, and set the trash can from the supply closet out by the gate. The Chief",
    "js_fd_branches": "Pick up the storm branches",
    "js_fd_leaves": "Clear the wet leaves",
    "jn_fd_mayor": "Meet the Mayor",
    "jnote_fd_mayor": "The Chief, on the radio: walk down to the gate and through to town before supper. Mayor Pruitt is waiting to meet you.",
    "js_fd_meet_mayor": "Meet Mayor Pruitt in town",
    "jn_fd_desk": "Desk's a mess",
    "jnote_fd_desk": "The desk, the shelf and the boots by the door could all do with a tidy. No hurry.",
    "jn_fd_survey": "Survey the Gate Area",
    "jnote_fd_survey": "Good morning, Ranger. Before anyone comes through the gate, we should know what's round it. Three spots near the gate are flagged on your map: hold the map and press C at each one to survey it. The Chief",
    "js_fd_survey_1": "Survey north of the gate",
    "js_fd_survey_2": "Survey south of the gate",
    "js_fd_survey_3": "Survey the meadow past the gate",
    "jt_kind_named": "Name",
    "jt_kind_meet": "Meet",
    # One key at a time.
    "fd_hint_fd_firewood": "Your pinned job is at the top right (J opens the clipboard). The axe is in the station chest: X opens it.",
    "fd_hint_axe": "Choose the axe on the item bar and press C, or press X at the tree. Follow the flag on the map (M) east.",
    "fd_hint_carry": "That's all the firewood. Carry it home and put it in the wood box by the stove (X opens it).",
    "fd_hint_fd_sign": "K opens the Make sheet: carve the sign from the good board.",
    "fd_hint_carve": "Type the park's name and press Enter. Choose well: it can't be changed later.",
    "fd_hint_place": "Hold the sign on the item bar and press C beside the flag on the station path.",
    "fd_hint_fd_storm": "X picks up a branch or clears the leaves.",
    "fd_hint_fd_mayor": "The gate is west along the trail. Walk through it into town.",
    "fd_hint_evening": "The rest of the day is yours. Sleep in the station bed when you're ready; the game saves when you sleep and when you quit.",
    "fd_hint_fd_survey": "Hold the map and press C on a flagged spot to survey it.",
    # The pine, the wood box, the storm.
    "fd_cut": "Cut {n} of {total}.",
    "fd_pine_done": "The last cut. Twelve good splits and one long, clean board, straight as a ruler. You set the board aside.",
    "fd_branch_done": "Kindling, into the wood box's basket.",
    "fd_leaves_done": "The leaves are raked into the brush.",
    "fd_verb_pick": "Pick it up",
    "fd_verb_leaves": "Clear the leaves",
    "fd_job_item_keep": "That's the good board for the park sign. It stays with you until the sign is carved.",
    # The name.
    "fd_card_title": "Carve the park's name",
    "fd_card_note": "3 to 24 letters. It goes on the sign and the save, and it can't be changed later.",
    "fd_card_carve": "Carve it",
    "fd_card_cancel": "Not yet",
    "fd_name_short": "A name needs at least 3 letters.",
    "fd_name_long": "That won't fit on the board: 24 letters at most.",
    "fd_name_chars": "Letters, numbers, spaces, apostrophes and hyphens only.",
    "fd_name_taken": "You already have a park by that name.",
    "fd_name_set": "The park already has its name.",
    "fd_need_board": "You need the good board to carve the sign.",
    "fd_carved": "{park}. You blow the dust out of the letters. It looks like it's always been called that.",
    "fd_sign_read": "{park}. Carved by hand, by you.",
    "fd_sign_up": "{park}, on its posts by the path. It looks like it's always stood there.",
    "fd_r_job_later": "{name} (it joins your clipboard when there's room)",
    "fd_can_wait": "No rush: this can wait.",
    # The afternoon.
    "fd_chief_radio": "The station radio crackles.\n\n\"Ranger? Chief here. I hear the clearing's tidy and there's a sign up. Nice work. Walk down to the gate and through to Humdrum before supper, would you? Mayor Pruitt's been asking after you all week. Take the evening for yourself after.\"",
    # Saving.
    "fd_resume_day": "{season}, day {day}, {time}",
    "fd_resume_job": "Pinned: {job}",
    "fd_resume_none": "Nothing pinned.",
    "fd_resume_go": "Press any key to carry on",
    # Night one: what's said outside the sealed picture.
    "fd_night_go": "Press any key",
    # The recipe and items.
    "recipe_carve_park_sign": "The park sign",
    "recipe_use_carve_park_sign": "Carve the park's name into the good board",
    "item_good_board": "Good board",
    "item_desc_good_board": "One clean pine board from the downed tree. It's for the park sign, so it can't be sold, dropped or given away.",
    "item_kindling": "Kindling",
    "item_desc_kindling": "Dry twigs and small branches, tied up. Good for starting fires.",
    "item_park_sign": "Park sign",
    "item_desc_park_sign": "The park's name, carved by hand. Put it up beside the station path.",
    "kind_job": "For a job",
    # Townsfolk.
    "fd_lyle_named": "{park}! It has a ring to it. I've told the printer, and the brochures will say it by summer.",
}

# Where the park is named (these replace the old "Dusk River Park").
RENAMED = {
    "title_park": "{park}",
    "ui_pack_park": "{ranger_title}, {park}",
    "area_sub_lantern_meadows": "{park}, the entrance",
    "area_sub_hollowpine_woods": "{park}, the first forest",
    "area_sub_skull_lake_country": "{park}, the far bank",
    "radio_header": "{park} radio, morning forecast:",
    "park_title": "{park} today",
    "src_park_map": "Maps of {park}",
    "meet_welcome_lyle": "A round man in a good hat hurries over, a little out of breath. He's been watching for you.\n\n\"Ranger! Lyle Pruitt, mayor. Welcome to Humdrum, the most ordinary town you'll ever have the pleasure of. And {park} open again! Visitors! Customers! The first thing to happen here in years.\"",
}

WELCOME = "Welcome to the park, Ranger {ranger}.\n\nThe station's yours. The radio works when it feels like it, the stove is good, and the roof only leaks over the boots. The old park sign blew down years ago and nobody ever agreed on a name, so that's your call. The clipboard's by the door.\n\nLook after yourself out there. The last ranger forgot to, sometimes.\n\nThere's a handbook in your journal. Read it or don't. I wrote half of it."


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_fixes_01023.py")])
    tn = tuning()

    # Items and the recipe.
    put_rows("items", [
        {"id": "good_board", "name": "item_good_board", "kind": "job", "stack": 1, "icon": "item_good_board"},
        {"id": "kindling", "name": "item_kindling", "kind": "material", "stack": 30, "icon": "item_kindling", "sell": 1},
        {"id": "park_sign", "name": "item_park_sign", "kind": "placeable", "stack": 1, "icon": "item_park_sign", "sprite": "obj_park_sign", "needs_tool": "hammer"},
    ])
    put_rows("recipes", [
        {"id": "carve_park_sign", "name": "recipe_carve_park_sign", "station": "anywhere", "inputs": {"good_board": 1}, "result": {"effect": "carve_sign"}, "learned": "job"},
    ])
    put_rows("job_steps", [
        {"id": "named", "stays_done": True, "label": "jt_kind_named"},
        {"id": "meet", "stays_done": True, "label": "jt_kind_meet"},
    ])

    # The spots. Positions are tiles in the world, round the station yard
    # (the door is at 17, 1440) and out east past the mapped home area.
    pine = tn["pine_at"]
    spots = [
        {"id": "fd_pine", "where": "outdoor", "pos": pine, "size": [5, 1], "sprite": "obj_downed_pine_0",
         "stages": ["obj_downed_pine_%d" % k for k in range(4)], "sprite_done": "obj_root_plate",
         "action": "axe", "verb": "jt_verb_chop", "hits": tn["cuts"], "energy": tn["cut_energy"], "minutes": tn["cut_minutes"],
         "gives": {"firewood": tn["firewood"], "good_board": tn["boards"]}, "done_text": "fd_pine_done", "hit_text": "fd_cut",
         "fx": "fx_sawdust", "shows": "first_days"},
        {"id": "fd_sign_spot", "where": "outdoor", "pos": tn["sign_at"], "size": [1, 1], "sprite": "obj_job_flag", "sprite_done": "",
         "action": "", "marker": True, "shows": "job_active:fd_sign"},
    ]
    for k, (sprite, pos, size) in enumerate([("obj_storm_branch_a", [21, 1438], [2, 1]), ("obj_storm_branch_b", [12, 1444], [2, 1]), ("obj_storm_branch_c", [30, 1438], [1, 1])]):
        spots.append({"id": "fd_branch_%d" % (k + 1), "where": "outdoor", "pos": pos, "size": size, "sprite": sprite, "sprite_done": "",
                      "action": "x", "verb": "fd_verb_pick", "gives": {"kindling": 1}, "gives_to": "ranger_station_wood",
                      "done_text": "fd_branch_done", "minutes": 5, "fx": "fx_leaf_scatter", "shows": "first_days"})
    for k, pos in enumerate([[18, 1442], [26, 1444]]):
        spots.append({"id": "fd_leaves_%d" % (k + 1), "where": "outdoor", "pos": pos, "size": [2, 1], "sprite": "obj_storm_leaves", "sprite_done": "",
                      "action": "x", "verb": "fd_verb_leaves", "done_text": "fd_leaves_done", "minutes": 10, "fx": "fx_leaf_scatter",
                      "flat": True, "shows": "first_days"})
    # Tracker #137 (0.10.26): each survey spot has a flag, on the ground and
    # on the map, until it is surveyed.
    for k, p in enumerate(tn["survey_at"]):
        spots.append({"id": "fd_survey_%d" % (k + 1), "where": "outdoor", "pos": p, "size": [1, 1], "sprite": "obj_job_flag",
                      "sprite_done": "", "action": "", "marker": True, "shows": "step_open:fd_survey,%d" % k})
    put_rows("job_spots", spots)
    js = load("job_spots")
    for r in js["rows"]:
        if r["id"] == "gate_marker":
            r["shows"] = "job_active:station_shipshape or job_active:fd_storm"
        # Tracker #135 and #136 (0.10.26): the station's dusty and messy
        # pieces and the trash bucket are gone, so it has room again. They
        # stay only for an older save still on Get the Station Shipshape.
        if r["id"] in ("station_papers", "station_shelf", "station_boots", "station_can"):
            r["shows"] = "job_active:station_shipshape"
    save("job_spots", js)

    # The station's wood box (by the stove) and its kindling basket: station
    # storage for the firewood and kindling, one store, filling up as it's
    # stocked (AR40 question 2).
    sd = load("structures")
    for r in sd["rows"]:
        if r["id"] == "ranger_station":
            furn = [f for f in r["interior"]["furniture"] if f.get("_fd") != TAG]
            furn.append({"id": "wood_box", "kind": "chest", "store": "ranger_station_wood", "pos": [3, 8], "size": [1, 1],
                         "sprite": "furniture_wood_box_0", "fill": "wood", "_fd": TAG})
            furn.append({"id": "kindling_basket", "kind": "chest", "store": "ranger_station_wood", "pos": [4, 8], "size": [1, 1],
                         "sprite": "furniture_kindling_basket", "fill": "kindling", "_fd": TAG})
            r["interior"]["furniture"] = furn
            stock = [e for e in r["shelf_stock"] if e["item"] != "trash_can"]
            r["shelf_stock"] = stock + [{"item": "trash_can", "count": 1}]
    save("structures", sd)

    # The jobs.
    surveys = tn["survey_at"]
    jobs = [
        {"id": "fd_firewood", "type": "upkeep", "giver": "chief", "name": "jn_fd_firewood", "note": "jnote_fd_firewood", "size": "small",
         "appears": "first_days", "steps": [
             {"kind": "find_thing", "label": "js_fd_axe", "item": "axe", "at": "spawn:station"},
             {"kind": "clear", "label": "js_fd_cut", "spots": ["fd_pine"], "tool": "axe"},
             {"kind": "deliver", "label": "js_fd_stack", "chest": "ranger_station_wood", "items": {"firewood": tn["firewood"]}, "keep": True}],
         "rewards": [{"kind": "recipe", "recipe": "carve_park_sign"}, {"kind": "xp", "skill": "woodcraft", "n": 30}],
         "season": "until_done", "handy": ["axe"]},
        {"id": "fd_sign", "type": "upkeep", "giver": "chief", "name": "jn_fd_sign", "note": "jnote_fd_sign", "size": "small",
         "appears": "job_done:fd_firewood", "steps": [
             {"kind": "named", "label": "js_fd_carve"},
             {"kind": "place", "label": "js_fd_put_up", "thing": "park_sign", "n": 1, "at": "spot:fd_sign_spot", "r": 3}],
         "rewards": [{"kind": "xp", "skill": "trailcraft", "n": 20}], "season": "until_done"},
        {"id": "fd_storm", "type": "upkeep", "giver": "chief", "name": "jn_fd_storm", "note": "jnote_fd_storm", "size": "small",
         "appears": "job_done:fd_sign", "steps": [
             {"kind": "clean", "label": "js_fd_branches", "spots": ["fd_branch_1", "fd_branch_2", "fd_branch_3"]},
             {"kind": "clean", "label": "js_fd_leaves", "spots": ["fd_leaves_1", "fd_leaves_2"]},
             {"kind": "clear", "label": "js_clear_branch", "spots": ["station_branch"], "tool": "axe"},
             {"kind": "place", "label": "js_set_out_can", "thing": "trash_can", "n": 1, "at": "spot:gate_marker", "r": 2}],
         "rewards": [{"kind": "unlock", "what": "catalog"}, {"kind": "money", "n": 50}, {"kind": "xp", "skill": "woodcraft", "n": 40}],
         "season": "until_done"},
        {"id": "fd_mayor", "type": "exploring", "giver": "chief", "name": "jn_fd_mayor", "note": "jnote_fd_mayor", "size": "small",
         "appears": "job_done:fd_storm", "steps": [{"kind": "meet", "label": "js_fd_meet_mayor", "person": "lyle"}],
         "rewards": [{"kind": "xp", "skill": "trailcraft", "n": 10}], "season": "until_done"},
        {"id": "fd_survey", "type": "exploring", "giver": "chief", "name": "jn_fd_survey", "note": "jnote_fd_survey", "size": "medium",
         "appears": "first_days and job_done:fd_storm and day_at_least:2", "steps": [
             {"kind": "survey", "label": "js_fd_survey_%d" % (k + 1), "at": "point_xy:%d,%d" % (p[0], p[1]), "r": tn["survey_reach"]}
             for k, p in enumerate(surveys)],
         "rewards": [{"kind": "rumor", "landmark": "test_cabin", "job": "open_cabin"}, {"kind": "rumor", "landmark": "scenic_outlook", "job": "open_outlook"},
                     {"kind": "rumor", "landmark": "kettle_pond", "job": "open_pond"}, {"kind": "xp", "skill": "surveying", "n": 60}],
         "season": "until_done"},
    ]
    put_rows("jobs", jobs)

    # Get the Station Shipshape is retired as the first job; what waited on it
    # waits on the opening being over (it, in an older save, or the survey).
    jd = load("jobs")
    for r in jd["rows"]:
        if r["id"] == "station_shipshape":
            r["appears"] = "never"
        elif "job_done:station_shipshape" in str(r.get("appears", "")):
            r["appears"] = r["appears"].replace("job_done:station_shipshape", "start_done")
        if r["id"] == "winter_mess":
            r["appears"] = "season:spring and start_done and day_at_least:%d" % tn["spring_upkeep_day"]
    save("jobs", jd)
    nd = load("noticeables")
    for r in nd["rows"]:
        r["condition"] = str(r.get("condition", "")).replace("job_done:station_shipshape", "start_done")
    save("noticeables", nd)

    # The Chief's welcome; a line for the mayor once the park has its name.
    rl = load("ranger_letters")
    for r in rl["rows"]:
        if r["id"] == "chief_welcome_1":
            r["text"] = WELCOME
    save("ranger_letters", rl)
    put_rows("dialogue", [{"id": "lyle_fd_named", "speaker": "lyle", "text": TEXT["fd_lyle_named"], "park_named": True}])
    # Sealed: the first night's trace (docs/spoilers/first_night_SPOILERS.md).
    put_rows("spoiler_dialogue", [{"id": "agnes_fd_moss", "speaker": "agnes", "text": "Moss likes a name it can hold on to.", "after_first_night": True}])
    put_rows("spoiler_text", [
        {"id": "fd_sign_moss", "text": "You carved this yesterday. The moss in the letters is older than the station."},
    ])

    # The words.
    TEXT["js_fd_stack"] = TEXT["js_fd_stack"].replace("{n}", str(tn["firewood"]))
    t = load("text")
    rows = [r for r in t["rows"] if r.get("_fd") != TAG or r["id"] not in TEXT]
    ids = {r["id"] for r in rows}
    for k, v in TEXT.items():
        if k not in ids:
            rows.append({"id": k, "text": v, "_fd": TAG})
    for r in rows:
        if r["id"] in RENAMED:
            r["text"] = RENAMED[r["id"]]
            r.pop("placeholder", None)
    t["rows"] = rows
    save("text", t)


if __name__ == "__main__":
    main()
