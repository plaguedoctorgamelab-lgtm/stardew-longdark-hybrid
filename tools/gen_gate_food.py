"""Writes the Gate Campground spec's content (docs/Gate Campground Spec.md)
and the More Food spec's (docs/More Food Spec.md) on top of everything
before it: runs tools/gen_hester.py first (the top of the content chain
until now), then adds or updates:
- the Gate Campground: its pad and the bathroom pad beside it, the camp's
  layout (tent spots, fire, benches, pump, woodpile, notice board,
  lanterns, the library slot), campfire_lines (stories, tunes, chat and the
  sing-along), the woodpile and ash jobs, the sitting pastime and its text;
- More Food (see gen_food.py, stages 1 to 4).
Rows it adds carry "_gf"; running it again gives the same files.

Run: python -I tools/gen_gate_food.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TUNING = os.path.join(ROOT, "data", "tuning", "tuning.json")
TAG = "0.10.21"
sys.path.insert(0, HERE)
import gen_gate_lines as L  # noqa: E402
import gen_food as F  # noqa: E402


def load(name):
    return json.load(open(os.path.join(CONTENT, name + ".json"), encoding="utf-8"))


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")


def upsert(name, rows, note=None):
    p = os.path.join(CONTENT, name + ".json")
    d = load(name) if os.path.exists(p) else {"note": note or "", "rows": []}
    if note:
        d["note"] = note
    by = {r["id"]: i for i, r in enumerate(d["rows"])}
    for r in rows:
        r = dict(r, _gf=TAG)
        if r["id"] in by:
            d["rows"][by[r["id"]]] = r
        else:
            d["rows"].append(r)
            by[r["id"]] = len(d["rows"]) - 1
    save(name, d)


def drop(name, ids):
    d = load(name)
    d["rows"] = [r for r in d["rows"] if r["id"] not in ids]
    save(name, d)


def text(m):
    upsert("text", [{"id": k, "text": v} for k, v in m.items()])


def tuning(section, values, note):
    with open(TUNING, encoding="utf-8") as f:
        t = json.load(f)
    t[section] = dict({"note": note}, **values)
    with open(TUNING, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(t, indent=2, ensure_ascii=False) + "\n")


# --- the Gate Campground -------------------------------------------------------------------

# In the north-west corner of the entrance clearing: open grass between the
# west trees (x 3-6) and the long grass to the east, north of the garden
# and the station. Points in "camp" are tiles inside the pad, where a
# picture stands (its bottom middle).
GATE_PAD = {
    "id": "gate_campground", "site": "gate", "facility": "campground", "pos": [7, 1418], "size": [10, 6],
    "gate_camp": True, "tents": 6, "parties": 2,
    "spur": [[10, 1424], [10, 1440]],
    "camp": {
        "tents": [[1.2, 1.9], [3.4, 1.4], [6.4, 1.4], [8.7, 1.9], [1.1, 4.3], [9.0, 4.4]],
        "tent_art": ["obj_tent_a", "obj_tent_b", "obj_tent_c", "obj_tent_a", "obj_tent_c", "obj_tent_b"],
        "fire": [5.0, 3.6],
        "benches": [[3.4, 3.5], [6.6, 3.5], [5.0, 4.8]],
        "pump": [8.5, 5.8],
        "woodpile": [1.4, 5.9],
        "board": [6.6, 5.9],
        "lanterns": [[2.5, 5.5], [7.7, 2.6]],
        "library": [4.9, 5.9],
        "before": [5.0, 3.6],
    },
    "_why": "0.10.21: Gate Campground spec, in the clearing's north-west corner; a spur of trail down to the station trail",
}
GATE_BATH = {"id": "gate_camp_bathroom", "site": "gate", "facility": "bathroom", "pos": [17, 1419], "size": [2, 2],
             "_why": "0.10.21: Gate Campground spec, the bathroom pad beside it"}


def gate():
    upsert("pads", [GATE_PAD, GATE_BATH])
    upsert("campfire_lines", [dict(r) for r in L.LINES],
           "Gate Campground spec: what the campers say and play at the gate campground's fire, while the ranger sits there. kind story (about 1 evening in 3), tune, chat, sing (the weekly summer sing-along).")
    upsert("wellbeing_activities", [{
        "id": "sit_gate_fire", "threads": {"heart": 0.25, "mind": 0.1}, "full": 60, "places": ["gate_fire"], "social": True, "nature": True,
        "from": 1020, "to": 1320, "vignettes": {"any": "gate_campfire"}, "touch": {"gate_campfire": "fire"}, "drift": "gate_fire"}])
    upsert("job_templates", [
        {"id": "gate_woodpile", "type": "upkeep", "check": "gate_wood_low", "name": "jtn_gate_woodpile",
         "notes": ["jtnote_gate_woodpile_0", "jtnote_gate_woodpile_1", "jtnote_gate_woodpile_2"], "size": "small",
         "steps": [{"kind": "stock_woodpile", "label": "js_t_gate_woodpile"}], "rewards": [{"kind": "money", "n": 15}]},
        {"id": "gate_ash", "type": "upkeep", "check": "gate_ash", "name": "jtn_gate_ash",
         "notes": ["jtnote_gate_ash_0", "jtnote_gate_ash_1"], "size": "small",
         "steps": [{"kind": "clear_ash", "label": "js_t_gate_ash"}], "rewards": [{"kind": "money", "n": 10}]},
    ])
    upsert("job_steps", [{"id": "stock_woodpile", "stays_done": False, "label": "jt_kind_stock_woodpile"},
                         {"id": "clear_ash", "stays_done": True, "label": "jt_kind_clear_ash"}])
    tuning("gate_camp", {
        "arrive_from": 900, "arrive_until": 1080, "wake_from": 420, "wake_until": 600,
        "second_night_chance": 0.25, "quiet_from": 1320, "quiet_until": 420, "evening_from": 1080,
        "wood_most": 20, "wood_start": 20, "wood_per_party": 1, "wood_busy_night": 4, "wood_low": 6,
        "empty_mood": -1, "sing_mood": 1, "sing_chance": 0.25, "story_share": 0.34, "tune_share": 0.25,
        "ash_weekend_parties": 4, "sit_reach_tiles": 2.6, "piece_reach_tiles": 1.4, "fire_light_minutes": 120,
        "glow_fire_tiles": 4.5, "glow_tent_tiles": 1.8, "glow_lantern_tiles": 2.2, "lights_out_step": 12,
    }, "Gate Campground spec: arrivals 15:00-18:00 and leaving 07:00-10:00 (minutes), 1 in 4 stay a second night, quiet hours 22:00-07:00; the woodpile holds 20, a busy night burns 4 (1 a party); an empty pile costs a camper's mood 1, never below content; the sing-along about weekly in summer; a story about 1 evening in 3; lights go out one by one every lights_out_step minutes after 22:00.")
    text(L.TEXT)


def main():
    if "--no-chain" not in sys.argv:
        subprocess.run([sys.executable, "-I", os.path.join(HERE, "gen_hester.py")], check=True)
    gate()
    F.build(upsert, drop, text, tuning, load, save)
    print("Gate Campground and More Food content written")


if __name__ == "__main__":
    main()
