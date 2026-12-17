"""Phase 6c, the year: writes the data rows 6c adds (docs/Phase 6c Spec.md).
Its rows are tagged _6c, so it is safe to run again: old _6c rows are
replaced. The journal pages' words and the hidden things live in
spoiler_text, their places in spoiler_year (both SPOILERS, never described
to the designer).

Run: python -I tools/gen_6c.py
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

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "_6c"


def load(name):
    with open(os.path.join(CONTENT, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)
        f.write("\n")


def put(name, rows, note=None):
    """Replaces this script's rows in a table with rows (each tagged)."""
    path = os.path.join(CONTENT, name + ".json")
    d = load(name) if os.path.exists(path) else {"note": note or "", "rows": []}
    if note and not d.get("note"):
        d["note"] = note
    ids = {r["id"] for r in rows}
    d["rows"] = [r for r in d["rows"] if not r.get(TAG) and r["id"] not in ids]
    for r in rows:
        r[TAG] = "0.9.17"
        d["rows"].append(r)
    save(name, d)


# --- items ---------------------------------------------------------------------------------

ITEMS = [
    {"id": "thermos", "name": "item_thermos", "kind": "keepsake", "stack": 1, "icon": "item_thermos"},
    {"id": "thermos_coffee", "name": "item_thermos_coffee", "kind": "material", "stack": 1, "icon": "item_thermos"},
    {"id": "signal_lamp", "name": "item_signal_lamp", "kind": "material", "stack": 1, "icon": "obj_signal_lamp"},
    {"id": "elf_stamp", "name": "item_elf_stamp", "kind": "tool", "stack": 1, "icon": "item_elf_stamp"},
    {"id": "old_tin", "name": "item_old_tin", "kind": "keepsake", "stack": 1, "icon": "item_old_tin"},
    {"id": "old_badge", "name": "item_old_badge", "kind": "keepsake", "stack": 1, "icon": "item_old_badge"},
    {"id": "old_photo", "name": "item_old_photo", "kind": "keepsake", "stack": 1, "icon": "item_old_photo"},
]
POSTCARDS = ["sites", "map", "visitors", "upkeep", "wildlife"]
for p in POSTCARDS:
    ITEMS.append({"id": "postcard_" + p, "name": "item_postcard_" + p, "kind": "keepsake", "stack": 1, "icon": "decor_postcard_" + p})

FURNITURE = [{"id": "postcard_" + p, "sprite": "decor_postcard_" + p, "place": "wall", "size": [1, 1], "price": 0} for p in POSTCARDS]

RECIPES = [
    {"id": "signal_lamp", "name": "recipe_signal_lamp", "station": "workbench", "inputs": {"window_glass": 1, "rope": 1, "planks": 2, "nails": 4}, "result": {"item": "signal_lamp", "count": 1}, "learned": "start"},
    {"id": "thermos_coffee", "name": "recipe_thermos_coffee", "station": "anywhere", "inputs": {"thermos_empty": 1, "coffee": 1}, "result": {"item": "thermos_coffee", "count": 1}, "learned": "start"},
]
ITEMS.append({"id": "thermos_empty", "name": "item_thermos_empty", "kind": "material", "stack": 1, "icon": "item_thermos"})

# --- the landing under Nose Island ---------------------------------------------------------

LANDING = {
    "id": "nose_landing", "name": "structure_nose_landing", "kind": "cave",
    "sprite": "building_nose_cave", "sprite_repaired": "building_nose_cave",
    "footprint": [1, 1], "door": [0, 0], "starts_repaired": True, "has_bed": False,
    "interior": {
        "size": [12, 9], "floor": "interior_floor_cave", "wall": "interior_wall_cave",
        "wall_base": "interior_wall_cave_base", "trim": "interior_trim", "wall_height": 3,
        "entry": [9, 6],
        "decor": [],
        "rugs": [],
        "furniture": [
            {"id": "pool", "kind": "decor", "pos": [2, 3], "size": [6, 2], "sprite": "int_still_pool"},
            {"id": "chair", "kind": "decor", "pos": [2, 6], "size": [1, 1], "sprite": "obj_old_camp_chair"},
            {"id": "top_step", "kind": "top_step", "pos": [8, 3], "size": [2, 2], "sprite": "int_cave_steps"},
            {"id": "door", "kind": "exit", "pos": [9, 8], "size": [1, 1], "sprite": "furniture_door"},
        ],
        "note": "Phase 6c: the landing at the bottom of Nose Island's steps (spoilers). It stands nowhere in the world: its way out is the cave's mouth.",
    },
    "repair_steps": [], "repair_tool": "hammer", "shelf_stock": [], "found_supplies": [], "starting_chest": [],
}

# --- where the pages are (SPOILERS) ---------------------------------------------------------

PAGES = [
    {"id": "page_1", "kind": "page", "n": 1, "where": "test_cabin", "pos": [6, 8]},
    {"id": "page_2", "kind": "page", "n": 2, "where": "static_tower", "pos": [6, 6]},
    {"id": "page_3", "kind": "page", "n": 3, "where": "hollow_giant", "pos": [7, 6]},
    {"id": "page_4", "kind": "page", "n": 4, "where": "hemlock_tower", "pos": [1, 6]},
    {"id": "page_5", "kind": "page", "n": 5, "where": "outdoor", "site": "logging_camp", "at": [2, 1]},
    {"id": "page_6", "kind": "page", "n": 6, "where": "outdoor", "site": "upfalls", "at": [1, 0]},
    {"id": "page_7", "kind": "page", "n": 7, "where": "raccoon", "site": "raccoon_camp"},
    {"id": "page_8", "kind": "page", "n": 8, "where": "post", "site": "elf_post"},
    {"id": "page_9", "kind": "page", "n": 9, "where": "landing", "pos": [2, 6]},
]


def main():
    put("items", ITEMS)
    put("furniture", FURNITURE)
    put("recipes", RECIPES)
    put("structures", [LANDING])
    put("town_places", [{"id": "house_fairweather", "name": "The empty blue house", "kind": "bnb"}])
    # The outfitters sell a thermos to fill with coffee.
    shops = load("shops")
    for r in shops["rows"]:
        if r["id"] == "outfitters" and not any(s["item"] == "thermos_empty" for s in r["sells"]):
            r["sells"].append({"item": "thermos_empty", "price": 25})
    save("shops", shops)
    put("spoiler_year", PAGES, "SPOILERS. Phase 6c: where the last ranger's journal pages are. where: a room, outdoor (a site's spot + at, the Upfalls ledge for upfalls), raccoon (the mayor trades it), post (comes by elf post once the elves are settled) or landing (under Nose Island).")
    print("6c rows written")


if __name__ == "__main__":
    main()
