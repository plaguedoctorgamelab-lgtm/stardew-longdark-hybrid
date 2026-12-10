"""Town Engine Spec (docs/Town Engine Spec.md), content side. Runs
tools/gen_gate_food.py first (unless --no-chain), then:

- writes the "places" table: every place and spot people can stand, with
  its map, kind, keepers, staff and residents;
- reworks "routines": each person gets a list of stops for every weekday
  (and, where they have one, for rainy weekdays), each stop
  [minute, place, activity]. A keeper's stop at their shop is "work"
  exactly during the hours the shop kept before this spec, so the shop is
  open because the keeper is in it. Stops in a building that is shut at
  that hour, for someone who neither lives nor works there, are clipped
  to its open hours;
- removes the shops' own hours (open, close, closed) from "town_places";
  Moose & Beaver keeps "always" (it has no keeper and never closes);
- writes "facts" (every fact a line can test) and "fallback_lines" (safe
  small talk per person, for any weather, season and time of day).

Rows it adds carry "_te". Running it again gives the same files.

Run: python -I tools/gen_town_engine.py
"""
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TUNING = os.path.join(ROOT, "data", "tuning", "tuning.json")
TAG = "0.10.22"
DAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]

# The hours each shop kept before this spec, and who keeps it. These become
# the keepers' working stops; the game itself no longer has an hours table.
# Town Hall: kept by Mayor Pruitt (his routine already had him there those
# hours), so Dot can keep the grocery all day.
SHOPS = {
    "percolator": {"keepers": ["wren"], "open": 300, "close": 1080, "closed": ["wed"]},
    "casa_luna": {"keepers": ["rosa"], "staff": ["teo"], "open": 480, "close": 1320, "closed": ["mon"]},
    "outfitters": {"keepers": ["marge"], "staff": ["nell"], "open": 540, "close": 1020, "closed": ["sun"]},
    "gifts": {"keepers": ["bev"], "open": 600, "close": 1080, "closed": ["tue"]},
    "carpentry": {"keepers": ["gus"], "open": 540, "close": 1020, "closed": ["sat", "sun"]},
    "library": {"keepers": ["agnes"], "open": 540, "close": 1140, "closed": ["thu"]},
    "town_hall": {"keepers": ["lyle"], "staff": ["dot"], "open": 540, "close": 960, "closed": ["sat", "sun"]},
    "grocery": {"keepers": ["dot"], "open": 480, "close": 1080, "closed": ["mon"]},
    "caravan": {"keepers": ["esme"], "open": 1080, "close": 1380, "closed": []},
    "quill_cobweb": {"keepers": ["hester"], "open": 600, "close": 1140, "closed": ["sun"]},
}
PIP_HOME_BY = 990  # 16:30, before the earliest (winter) dusk
BUILDING_KINDS = ("home", "shop", "caravan", "bnb")


def load(name):
    return json.load(open(os.path.join(CONTENT, name + ".json"), encoding="utf-8"))


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")


def at(stops, minute):
    """The place held at a minute by an old-style stop list [[min, place], ...]."""
    p = stops[0][1]
    for s in stops:
        if s[0] <= minute:
            p = s[1]
    return p


def places_table(town_places, folk):
    world = json.load(open(os.path.join(ROOT, "data", "world", "town.json"), encoding="utf-8"))
    rows = []
    residents = {}
    for f in folk:
        residents.setdefault(f["home"], []).append(f["id"])
    tp = {r["id"]: r for r in town_places}
    for pid, tile in world["places"].items():
        r = {"id": pid, "map": "town", "tile": tile}
        if pid in tp:
            kind = tp[pid]["kind"]
            r["kind"] = kind
            r["name"] = tp[pid]["name"]
            if pid in SHOPS:
                r["keepers"] = SHOPS[pid]["keepers"]
                if SHOPS[pid].get("staff"):
                    r["staff"] = SHOPS[pid]["staff"]
            if bool(tp[pid].get("always", False)):
                r["always"] = True
            if residents.get(pid):
                r["residents"] = residents[pid]
        else:
            r["kind"] = "outdoor"
        r["_te"] = TAG
        rows.append(r)
    return rows


def member(person, place, places):
    p = places.get(place, {})
    return person in p.get("keepers", []) or person in p.get("staff", []) or person in p.get("residents", [])


def open_window(place, day):
    s = SHOPS.get(place)
    if s is None or day in s["closed"]:
        return None
    return (s["open"], s["close"])


def convert(person, old, home, places):
    """Old routine row (default / weekday / rain lists) -> {day: stops}."""
    out = {"days": {}, "rain": {}}
    for wet in (False, True):
        if wet and "rain" not in old:
            continue
        for day in DAYS:
            # A weekday of its own (a day off, a closed day) beats rain.
            base = old.get(day) or (old["rain"] if wet else old["default"])
            minutes = sorted(set([s[0] for s in base] + [0]))
            # Where they'd be each minute boundary, then the work overlay.
            marks = set(minutes)
            for shop, s in SHOPS.items():
                if person in s["keepers"] and open_window(shop, day):
                    marks.update(open_window(shop, day))
            for pl in places.values():
                w = open_window(pl["id"], day)
                if w:
                    marks.update(w)
            stops = []
            for m in sorted(marks):
                if m >= 1440:
                    continue
                place = at(base, m)
                act = "home" if place == home else "out"
                work = None
                for shop, s in SHOPS.items():
                    w = open_window(shop, day)
                    if person in s["keepers"] and w and w[0] <= m < w[1]:
                        work = shop
                if work:
                    place, act = work, "work"
                elif place in SHOPS and person in SHOPS[place]["keepers"] + SHOPS[place].get("staff", []) and place != home:
                    w = open_window(place, day)
                    act = "work" if (person in SHOPS[place].get("staff", []) and w and w[0] <= m < w[1]) else "prep"
                elif places.get(place, {}).get("kind") in BUILDING_KINDS and not member(person, place, places):
                    w = open_window(place, day)
                    always = places.get(place, {}).get("always", False)
                    if not always and (w is None or not (w[0] <= m < w[1])):
                        # A shut building they don't belong in: stay where
                        # they were, or go home.
                        prev = stops[-1] if stops else [0, home, "home"]
                        place, act = prev[1], prev[2]
                if not stops or stops[-1][1] != place or stops[-1][2] != act:
                    stops.append([m, place, act])
            (out["rain"] if wet else out["days"])[day] = stops
    if not out["rain"]:
        del out["rain"]
    return out


def facts_rows(dialogue, grapevine, sites):
    rows = {}
    for r in grapevine:
        rows["news:" + r["id"]] = {"kind": "news", "scope": "public"}
    for r in dialogue:
        ev = r.get("event")
        if ev:
            big = ev.startswith("site:") or ev.startswith("milestone:")
            rows["event:" + ev] = {"kind": "park", "scope": "big" if big else "public"}
    out = []
    for k in sorted(rows):
        out.append(dict({"id": k}, **rows[k], _te=TAG))
    return out


TIME_WORDS = r"\b(morning|mornings|afternoon|evening|tonight|tomorrow morning|dawn|dusk|sunset|sunrise|midnight|noon|breakfast time)\b"
WEATHER_WORDS = r"\b(rain|raining|rainy|snow|snowing|snowy|storm|stormy|thunder|fog|foggy|sunny|sunshine|drizzle|blizzard)\b"
SEASON_WORDS = r"\b(spring|summer|autumn|winter)\b"
DAYOFF_WORDS = r"\b(day off)\b"


def safe(r):
    """A line that fits any weather, season and time of day."""
    # Dialog Rework rows (0.10.27, "_dr") are answers to the ranger's
    # questions, not small talk; they were never fallbacks, and leaving them
    # out keeps a full chain run giving the same files.
    if "_dr" in r:
        return False
    if any(k in r for k in ("time", "weather", "season", "event", "festival", "min_hearts", "max_hearts",
                            "dating", "partner", "romancing", "not_dating", "notice_many", "intro", "at_work", "mood", "patter")):
        return False
    t = r["text"].lower()
    return not any(re.search(p, t) for p in (TIME_WORDS, WEATHER_WORDS, SEASON_WORDS, DAYOFF_WORDS))


def fallback_rows(dialogue, folk):
    out = []
    for f in folk:
        lines = [r["id"] for r in dialogue if r["speaker"] == f["id"] and safe(r)]
        out.append({"id": f["id"], "lines": lines, "_te": TAG})
    return out


PATHS = [
    {
        "id": "town",
        "map": "town",
        "ground_cost": {
            "c": 1.0,
            "p": 1.0,
            "g": 1.0,
            "b": 1.0,
            "l": 2.5,
            "f": 6.0,
            "d": 3.0,
            "s": 8.0
        },
        "wall_cost": 3.0,
        "note_row": "Walks (cobbles, paving, gravel, boards) are the network; grass is crossed only when it saves a long way round; a tile next to a wall or object costs more, so nobody hugs walls. Each place's tile is its door or standing spot.",
        "_te": "0.10.22"
    },
    {
        "id": "interiors",
        "map": "interior",
        "door_to_spot": True,
        "note_row": "In a room: from the door, along the floor, to the person's spot (shops.people_in places them).",
        "_te": "0.10.22"
    }
]


MOMENTS = {
    "tf_chat_sol_0": {"weather": "fog", "time": "morning"},
    "tf_fog_sol": {"time": "morning"},
    "tf_chat_esme_0": {"time": "evening"},
}


TEXT = {
    "te_today": "today",
    "te_tomorrow": "tomorrow",
    "te_move_closed": "\"About {what}: {place} won't be open then, I'm afraid.\"",
    "te_move_busy": "\"About {what}: I've been asked to work then, I'm sorry.\"",
    "te_move_festival": "\"About {what}: the whole town's at the festival that day!\"",
    "te_move_storm": "\"About {what}: with this storm, {place}'s shutting early.\"",
    "te_move_taken": "\"About {what}: I've gone and double-booked myself.\"",
    "te_move_offer": "\"Could we do {day} instead?\"",
    "te_move_no_day": "\"Let's find another time soon.\"",
    "te_move_take": "{day} works",
    "te_move_take_any": "That works",
    "te_move_let_go": "Let's leave it for now",
    "te_move_yes": "\"Wonderful. {day} it is, then.\"",
    "te_move_no": "\"Another time, then. No harm done.\"",
    "te_plan_note": "A note from {name}:\n\n{line}\n\nCome and find me in town to say which.",
    "te_note_sign": "(Tucked into the station door.)",
    "te_no_day": "\"I'd love to, but I can't see a day that works this week. Ask me again soon?\"",
    "te_suggest_closed": "\"It's shut that day, so how about {day}?\"",
    "te_suggest_busy": "\"I'm working then. {day} suits better.\"",
    "te_suggest_festival": "\"That's festival day! {day}, maybe?\"",
    "te_suggest_storm": "\"Not in this weather. {day}?\"",
    "te_suggest_past": "\"Bit late for that today. {day}?\"",
    "te_suggest_taken": "\"I've already got plans then. {day}?\"",
    "te_anything_else": "Anything else?",
    "te_thanks": "\"I heard what you did. Thank you, truly.\"",
    "te_favor_lead": "\"Ranger! Just who I hoped to see. Could I ask you something?\"",
    "te_see_you": "See you later",
}


def add_text():
    t = load("text")
    rows = [r for r in t["rows"] if r.get("_te") != TAG or r["id"] not in TEXT]
    ids = {r["id"] for r in rows}
    for k, v in TEXT.items():
        if k not in ids:
            rows.append({"id": k, "text": v, "_te": TAG})
    t["rows"] = rows
    save("text", t)


def main():
    if "--no-chain" not in sys.argv:
        subprocess.check_call([sys.executable, "-I", os.path.join(HERE, "gen_gate_food.py")])
    tp = load("town_places")
    folk = load("townsfolk")["rows"]
    prow = places_table(tp["rows"], folk)
    places = {r["id"]: r for r in prow}
    save("places", {"note": "Town Engine Spec: every place and spot townsfolk can stand. kind: home, shop, caravan, bnb, sight or outdoor. keepers open a shop by being at work in it; staff and residents may be inside when it's shut. always: open with nobody in it (Moose & Beaver). Written by tools/gen_town_engine.py.", "rows": prow})
    for r in tp["rows"]:
        for k in ("open", "close", "closed"):
            r.pop(k, None)
        if r["id"] == "moose_beaver":
            r["always"] = True
        if r["id"] in SHOPS:
            r["keeper"] = SHOPS[r["id"]]["keepers"][0]
    tp["note"] = "Phase 4: Humdrum's buildings: names, kinds and keepers. Town Engine Spec: no opening hours here; a shop is open when its keeper's day puts them at work in it (see routines and places)."
    save("town_places", tp)
    homes = {f["id"]: f["home"] for f in folk}
    rt = load("routines")
    for r in rt["rows"]:
        if "days" in r:
            # Already converted: earlier generators in the chain may add back
            # old-style keys; their stops are already in "days".
            for k in [k for k in r if k in DAYS or k == "default" or (k == "rain" and isinstance(r[k], list))]:
                r.pop(k)
            continue
        old = {k: v for k, v in r.items() if k in DAYS or k in ("default", "rain")}
        conv = convert(r["id"], old, homes[r["id"]], places)
        for k in list(old):
            r.pop(k)
        r.update(conv)
        r["home"] = homes[r["id"]]
        r["_te"] = TAG
    # Pip is home by winter dusk every day (the content checker).
    for r in rt["rows"]:
        if r["id"] != "pip":
            continue
        for table in ("days", "rain"):
            for day, stops in r.get(table, {}).items():
                kept = [s for s in stops if s[0] < PIP_HOME_BY]
                if kept[-1][1] != r["home"]:
                    kept.append([PIP_HOME_BY, r["home"], "home"])
                r[table][day] = kept
    rt["note"] = "Town Engine Spec: each person's day, as stops [minute, place, activity] for every weekday; 'rain' for rainy weekdays where they keep one. activity: work (a keeper at work opens their shop), prep (at their workplace before it opens), home or out. Written by tools/gen_town_engine.py from the Phase 4 routines and the old shop hours."
    save("routines", rt)
    dl = load("dialogue")
    # Lines that named a moment without its condition (the content checker).
    for r in dl["rows"]:
        if r["id"] in MOMENTS:
            r.update(MOMENTS[r["id"]])
    save("dialogue", dl)
    dialogue = dl["rows"]
    save("facts", {"note": "Town Engine Spec: every fact a line or favor can test. scope: public (spreads by the grapevine), big (stays fresh a season), private.", "rows": facts_rows(dialogue, load("grapevine")["rows"], [])})
    save("fallback_lines", {"note": "Town Engine Spec: safe small talk per person: lines that fit any weather, season and time of day.", "rows": fallback_rows(dialogue, folk)})
    t = json.load(open(TUNING, encoding="utf-8"))
    t["town_engine"] = {
        "note": "Town Engine Spec. news_fresh_days: fresh news is brought up unprompted; big_fresh_days: a big moment stays fresh about a season; recheck_before: a plan is checked again this many minutes before it starts (and each morning); stuck_seconds: no progress this long and a walker retries once, then is moved out of view; arrive_tiles: arriving counts this close; sim_days: the town simulation's days per season and weather; sim_step: minutes between its checks; plan_early, plan_late: a plan holds its person this long either side of its time; plan_minutes: how long a plan lasts; reschedule_days: how far ahead a moved plan looks.",
        "news_fresh_days": 7, "big_fresh_days": 28, "recheck_before": 60, "stuck_seconds": 3.0, "arrive_tiles": 0.5,
        "sim_days": 14, "sim_step": 10, "plan_early": 30, "plan_late": 30, "plan_minutes": 90, "reschedule_days": 7,
        "view_tiles": 15.0, "beats_per_item": 3,
    }
    with open(TUNING, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(t, indent=2, ensure_ascii=False) + "\n")
    save("path_network", {"note": "Town Engine Spec: how townsfolk walk. The town's network is its walks: ground_cost by ground letter (see data/world/town.json ground_art), wall_cost added beside anything solid. Lab call: worked out from the baked ground, not hand-placed points, so it never drifts from the map.", "rows": PATHS})
    ti = load("town_interiors")
    for r in ti["rows"]:
        if r["id"] == "town_hall":
            # The mayor at his desk (his old guest spot); the post counter is
            # for whoever works it (Dot on Mondays).
            r["interior"]["spots"] = {"lyle": [10, 3]}
    save("town_interiors", ti)
    add_text()
    print("town engine content written")


if __name__ == "__main__":
    main()
