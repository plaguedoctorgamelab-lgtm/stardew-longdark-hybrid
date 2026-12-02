"""Writes Phase 7d's content, Moose & Beaver (docs/Moose & Beaver Spec.md),
on top of the rest of Phase 7: runs tools/gen_7c.py first (which rewrites
the wellbeing lines and activities), then adds or updates:
- the menu's items and foods, the mug and the collector's shelf;
- the shop (its menu and prices), the place (always open) and its room;
- the counter people's lines and every other word (text, mb_*);
- the journal and drift lines, and where passing time can happen;
- the regulars' visits in their routines;
- the tuning section "moose_beaver".
Rows it adds carry "_7d"; running it again gives the same files.

Run: python -I tools/gen_7d.py
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENT = os.path.join(ROOT, "data", "content")
TAG = "0.10.9"
P = "moose_beaver"


def load(name):
    return json.load(open(os.path.join(CONTENT, name + ".json"), encoding="utf-8"))


def save(name, d):
    with open(os.path.join(CONTENT, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")


def upsert(name, rows):
    """Replaces rows by id (or adds them), tagged _7d."""
    d = load(name)
    by = {r["id"]: i for i, r in enumerate(d["rows"])}
    for r in rows:
        r = dict(r, _7d=TAG)
        if r["id"] in by:
            d["rows"][by[r["id"]]] = r
        else:
            d["rows"].append(r)
    save(name, d)


# --- the menu -------------------------------------------------------------------------------

# id: (name, description, food row or None)
DISHES = {
    "poutine": ("Poutine", "Fries, squeaky cheese curds and gravy. Moose & Beaver's signature dish.", {"energy": 110, "warmth": 15, "meal": True}),
    "beaver_tail": ("Beaver tail", "Fried pastry with cinnamon sugar. A treat.", {"energy": 35, "warmth": 5}),
    "beaver_tail_maple": ("Maple beaver tail", "Fried pastry with a maple glaze. A treat.", {"energy": 35, "warmth": 5}),
    "rotisserie_chicken": ("Rotisserie chicken", "A quarter chicken off the spit, with fries. The other signature dish.", {"energy": 130, "warmth": 10, "meal": True}),
    "breakfast_sandwich": ("Breakfast sandwich", "Egg and back bacon on a bun. Good to go.", {"energy": 80, "warmth": 5, "meal": True}),
    "split_pea_soup": ("Split pea soup", "Thick and warming, with bread.", {"energy": 80, "warmth": 30, "meal": True}),
    "tourtiere": ("Tourtière", "A slice of spiced meat pie.", {"energy": 110, "warmth": 15, "meal": True}),
    "chicken_wrap": ("Chicken wrap", "Chicken and greens in a wrap. Good to go.", {"energy": 85, "warmth": 0, "meal": True}),
    "butter_tart": ("Butter tart", "Runny or firm is a matter of strong opinion.", {"energy": 25, "warmth": 0}),
    "nanaimo_bar": ("Nanaimo bar", "Three layers, no baking, all sweetness.", {"energy": 30, "warmth": 0}),
    "tea": ("Tea", "A paper cup of orange pekoe.", {"energy": 0, "warmth": 15}),
    "maple_taffy": ("Maple taffy", "Hot syrup poured on snow and rolled up on a stick. A sugaring-season special.", {"energy": 20, "warmth": 0}),
    "beaver_tail_strawberry": ("Strawberry beaver tail", "The summer special: fresh strawberries on top.", {"energy": 40, "warmth": 0}),
    "pumpkin_soup": ("Pumpkin soup", "The autumn special, with a swirl of cream.", {"energy": 85, "warmth": 30, "meal": True}),
}

# What the counter sells, in order. from/before: minutes of the day the
# dish is served from / until (lunch and supper from 11:00, breakfast until
# then). Prices sit below the Percolator's and Casa Luna's.
SELLS = [
    ("poutine", 9, {}), ("rotisserie_chicken", 12, {"from": 660}), ("tourtiere", 10, {"from": 660}),
    ("split_pea_soup", 8, {"from": 660}), ("chicken_wrap", 8, {"from": 660, "before": 1020}),
    ("pancakes", 7, {"before": 660}), ("breakfast_sandwich", 7, {"before": 660}), ("oat_porridge", 6, {"before": 660}),
    ("beaver_tail", 4, {}), ("beaver_tail_maple", 4, {}), ("butter_tart", 3, {}), ("nanaimo_bar", 3, {}),
    ("coffee", 3, {}), ("tea", 3, {}), ("hot_chocolate", 3, {}),
    ("maple_taffy", 4, {"season": "winter"}), ("maple_taffy", 4, {"season": "spring"}),
    ("beaver_tail_strawberry", 5, {"season": "summer"}), ("pumpkin_soup", 8, {"season": "autumn", "from": 660}),
]

THINGS = {
    "mb_mug": ("Moose & Beaver mug", "Murray and Bev on a mug, for the station.", {"sprite": "item_mb_mug", "place": "floor", "size": [1, 1], "price": 15}),
    "gift_shelf": ("Collector's shelf", "For Moose & Beaver's seasonal gifts. Set it down at the station and they'll go on it.",
                   {"sprite": "furniture_gift_shelf", "place": "floor", "size": [3, 1], "price": 0}),
}

# --- the gifts ------------------------------------------------------------------------------

PROMOS = {"spring": "Murray and Bev's Spring Thaw", "summer": "the Summer Paddle", "autumn": "Harvest Days", "winter": "Bev's Big Winter Bake"}
GIFTS = {
    "spring": ["an enamel pin of Murray with a crocus", "an enamel pin of Bev with a tulip", "an enamel pin of Murray with a robin on his antler",
               "an enamel pin of Bev with a trillium"],
    "summer": ["a little figurine of Bev in a canoe", "a little figurine of Murray fishing", "a little figurine of the two of them at a campfire",
               "a little figurine of Bev with a beaver tail"],
    "autumn": ["a glass with a maple leaf on it", "a glass with an oak leaf on it", "a glass with a birch leaf on it",
               "a glass with Murray kicking up leaves"],
    "winter": ["a knitted Murray ornament in a toque", "a knitted Bev ornament in a toque", "a gingerbread moose ornament",
               "a tiny beaver tail ornament with a bow"],
}

# --- the counter people ---------------------------------------------------------------------

DAY_LINES = [
    "Morning, Ranger! The booth by the window's free. I saved it with a napkin.",
    "Gus was in at seven, same as always. Black coffee, one butter tart, and an opinion about the weather.",
    "If it's on the board, we've got it. If it's not on the board, ask anyway. You never know.",
    "Those curds come from the dairy out past the creek. Squeaky means fresh.",
    "Murray's scarf on the sign needs touching up every spring. I do it myself.",
    "Bev from the gift shop says the beaver was named after her. I haven't the heart to tell her otherwise.",
    "Take a beaver tail for the road. You look like someone who's been up a hill.",
    "The photos on the wall are the farms that feed us. Good people, all of them.",
]
NIGHT_LINES = [
    "Evening. Kitchen's warm. Sit wherever you like.",
    "Quiet tonight. Just me and the rotisserie. It's good company.",
    "Stay as long as you like. Nobody here is in a hurry.",
    "A trucker came through an hour ago. Said the road's clear all the way to the pass.",
    "Late one? I'll put extra gravy on.",
    "Folks who come in at three in the morning usually need a kind word more than a menu.",
    "The neon buzzes louder after midnight. Or maybe it's just quieter.",
]

TEXT = {
    "mb_day_name": "Lorraine",
    "mb_night_name": "Desmond",
    "mb_usual_ask": "{name} looks up from the grill. \"The usual? {dish}?\"",
    "mb_usual_yes": "Yes, please ({price}g)",
    "mb_usual_no": "Something else tonight",
    "mb_usual_served": "{name} nods. It's already on the grill.",
    "mb_usual_other": "\"Menu's on the board,\" says {name}. \"Take your time.\"",
    "mb_gift": "{name} sets a little something beside your plate: {gift}, from {promo}.",
    "mb_shelf_given": "\"Every collector needs a shelf,\" says {name}, and hands you one for the station.",
    "mb_shelf_sent": "\"Every collector needs a shelf,\" says {name}. \"Your pack's full, so I'll send it up to the station.\"",
    "mb_set_done": "\"You've got the whole set!\" says {name}. \"Murray would be proud.\"",
    "mb_set_done_again": "You've got this season's whole set. Murray would be proud. I asked him.",
    "mb_storm": "The whole town seems to be here, waiting out the weather.",
    "mb_storm_enter": "The whole town seems to be in here, waiting out the weather. Somebody shuffles along to make room.",
    "mb_tipped": "You drop {price}g in the tip jar. {name} rings the little bell.",
    "shop_tip": "Leave a tip ({price}g)",
    "fx_from": "from {time}",
    "shop_too_early": "{item} is on from {time}.",
    "town_hours_always": "24 hours, every day",
    "shop_served_until": "served until {time}",
    "shop_served_from": "served from {time}",
    "shop_stamp_tip": "Tip {price}g",
}


# --- the room -------------------------------------------------------------------------------

ROOM = {
    "size": [16, 10], "floor": "interior_plank_floor", "wall": "interior_wall_logs", "trim": "interior_trim", "wall_height": 3, "entry": [8, 8],
    "decor": [
        {"sprite": "int_mb_window", "pos": [1, 0.6], "winter": "int_mb_window_steamed"},
        {"sprite": "int_mb_window", "pos": [4, 0.6], "winter": "int_mb_window_steamed"},
        {"sprite": "poster_mb_spring", "pos": [7.2, 0], "season_art": "poster_mb_"},
        {"sprite": "int_mb_menu_board", "pos": [9.5, 0.5]},
        {"sprite": "int_mb_farm_photo", "pos": [12.8, 0.4]},
        {"sprite": "int_mb_farm_photo_2", "pos": [12.8, 1.6]},
        {"sprite": "int_mb_sourcing_sign", "pos": [14.4, 1.0]},
        {"sprite": "int_mb_tip_jar", "pos": [12.2, 2.55]},
    ],
    "rugs": [{"sprite": "interior_doormat", "pos": [8, 8]}],
    "furniture": [
        {"id": "counter", "kind": "counter", "pos": [9, 4], "size": [4, 1], "sprite": "int_mb_counter"},
        {"id": "rotisserie", "kind": "decor", "pos": [13, 3], "size": [2, 1], "sprite": "int_mb_rotisserie", "frames": ["int_mb_rotisserie", "int_mb_rotisserie_2"]},
        {"id": "booth_1", "kind": "decor", "pos": [1, 3], "size": [3, 1], "sprite": "int_mb_booth"},
        {"id": "booth_2", "kind": "decor", "pos": [4, 3], "size": [3, 1], "sprite": "int_mb_booth"},
        {"id": "booth_3", "kind": "decor", "pos": [1, 6], "size": [3, 1], "sprite": "int_mb_booth"},
        {"id": "booth_4", "kind": "decor", "pos": [4, 6], "size": [3, 1], "sprite": "int_mb_booth"},
        {"id": "coat_rack", "kind": "decor", "pos": [14, 7], "size": [1, 1], "sprite": "int_mb_coat_rack", "winter": "int_mb_coat_rack_winter"},
        {"id": "plant", "kind": "decor", "pos": [1, 8], "size": [1, 1], "sprite": "int_plant_tall"},
        {"id": "door", "kind": "exit", "pos": [8, 9], "size": [1, 1], "sprite": "furniture_door"},
    ],
    "keeper_at": [10, 3],
    "guest_spots": [[2, 4], [5, 4], [2, 7], [5, 7], [12, 5]],
}

# --- the journal, drift, passing time -------------------------------------------------------

LINES = {
    ("journal", "mb_late"): [
        "A late {meal} at Moose & Beaver. No regrets.",
        "Desmond had the kettle on before I got my coat off.",
        "The neon was the only light on the road home. It always is.",
        "Poutine in the small hours is a kind of medicine. Or a {meal} is, anyway.",
    ],
    ("journal", "mb_meal"): [
        "A {meal} at the window booth, watching the road.",
        "Moose & Beaver for a {meal}. Cheap, hot, and nobody in a hurry.",
        "Lorraine knew my order before I'd sat down. A {meal}, as it happens.",
    ],
    ("drift", "diner"): [
        "The rotisserie turns. Somebody laughs at the counter.",
        "A truck goes by on the road, its headlights sweeping the window.",
        "The neon sign hums its one note.",
        "Steam from the mug fogs the glass a little.",
    ],
}

# Regulars: an early coffee, a Saturday family breakfast, a late-evening plate.
ROUTINES = {
    "gus": {"default": [[0, "house_lindqvist"], [420, P], [500, "carpentry"], [1020, "creek_path"], [1110, "house_lindqvist"]]},
    "marge": {"sat": [[0, "house_pelletier"], [540, P], [630, "outfitters"], [1050, "square_bench"], [1140, "house_pelletier"]]},
    "nell": {"sat": [[0, "house_pelletier"], [540, P], [630, "outfitters"], [1020, "creek_bridge"], [1140, "house_pelletier"]]},
    "sol": {"default": [[0, "house_arden"], [600, "creek_bridge"], [780, "house_arden"], [960, "square_green"], [1080, "house_arden"], [1260, P], [1350, "house_arden"]]},
}

TUNING = {
    "_note": "Phase 7d, Moose & Beaver (scripts/town/moose_beaver.gd). Minutes of the day: Lorraine from day_from, Desmond from night_from; a late visit is from late_from to late_to. usual_visits: late nights before Desmond knows the usual. tip: gold in the jar.",
    "day_from": 360, "night_from": 1320, "late_from": 1320, "late_to": 300, "usual_visits": 3, "tip": 1,
    "storm_weathers": ["storm", "blizzard"],
}


def main():
    subprocess.run([sys.executable, "-I", os.path.join(HERE, "gen_7c.py")], check=True)

    items, foods, text, furniture = [], [], [], []
    for iid, (name, desc, food) in DISHES.items():
        items.append({"id": iid, "name": "item_" + iid, "kind": "food", "stack": 5, "icon": "item_" + iid})
        foods.append(dict({"id": iid, "item": iid}, **food))
        text += [{"id": "item_" + iid, "text": name}, {"id": "item_desc_" + iid, "text": desc}]
    for iid, (name, desc, f) in THINGS.items():
        items.append({"id": iid, "name": "item_" + iid, "kind": "furniture", "stack": 1, "icon": f["sprite"]})
        furniture.append(dict({"id": iid}, **f))
        text += [{"id": "item_" + iid, "text": name}, {"id": "item_desc_" + iid, "text": desc}]
    for season, names in GIFTS.items():
        text.append({"id": "mb_promo_" + season, "text": PROMOS[season]})
        for k, n in enumerate(names):
            text.append({"id": "mb_gift_%s_%d" % (season, k + 1), "text": n})
    for k, l in enumerate(DAY_LINES):
        text.append({"id": "mb_day_line_%d" % k, "text": l})
    for k, l in enumerate(NIGHT_LINES):
        text.append({"id": "mb_night_line_%d" % k, "text": l})
    for k, v in TEXT.items():
        text.append({"id": k, "text": v})
    upsert("items", items)
    upsert("foods", foods)
    upsert("furniture", furniture)
    upsert("text", text)

    sells = []
    for iid, price, more in SELLS:
        e = {"item": iid, "price": price}
        if iid not in THINGS:
            e["here"] = True
        e.update(more)
        sells.append(e)
    sells.append({"item": "mb_mug", "price": THINGS["mb_mug"][2]["price"]})
    upsert("shops", [{"id": P, "here_minutes": 20, "takeaway_extra": 0, "sells": sells}])
    upsert("town_places", [{"id": P, "name": "Moose & Beaver", "always": True, "open": 0, "close": 1440, "kind": "shop", "staff": True}])
    upsert("town_interiors", [{"id": P, "interior": ROOM}])

    d = load("wellbeing_lines")
    d["rows"] = [r for r in d["rows"] if "_7d" not in r]
    for (kind, slot), ls in LINES.items():
        for k, l in enumerate(ls):
            d["rows"].append({"id": "%s.%s.%d" % (kind, slot, k + 1), "kind": kind, "slot": slot, "text": l, "_7d": TAG})
    save("wellbeing_lines", d)

    d = load("wellbeing_activities")
    for r in d["rows"]:
        if r["id"] in ("sit_while", "read"):
            if P not in r["places"]:
                r["places"].insert(0, P)
            r["vignettes"][P] = "mb_booth_night"
            r.setdefault("touch", {})["mb_booth_night"] = "window_snow"
            if r["id"] == "sit_while":
                r["drift_by_place"][P] = "diner"
    save("wellbeing_activities", d)

    d = load("routines")
    for r in d["rows"]:
        if r["id"] in ROUTINES:
            r.update(ROUTINES[r["id"]])
    save("routines", d)

    p = os.path.join(ROOT, "data", "tuning", "tuning.json")
    t = json.load(open(p, encoding="utf-8"))
    t[P] = TUNING
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(t, indent=2, ensure_ascii=False) + "\n")
    print("7d content written")


if __name__ == "__main__":
    main()
