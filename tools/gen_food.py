"""More Food spec content (docs/More Food Spec.md), drafted by the lab. Used
by tools/gen_gate_food.py, which passes its helpers in.

- Stage 1, the pantry: 40 slots from the start (tuning home.pantry_slots),
  the leftovers and lunch words.
- Stage 2, the grocery: the deli (sandwiches, the soup of the day, mac and
  cheese), prepared meals (heated at a stove or fire), staples at $1-4,
  ramen, cup noodles and the snack rack; its counters in the room.
- Stage 3, the Percolator Cafe & Bakery (morning bakes, all-day bakes, to
  take home, seasonal bakes, the bakery case) and Casa Luna (breakfast,
  mains, sides, Rosa's special; open from 8:00).
- Stage 4, food in the park: six campfire recipes, eight stove recipes,
  the s'mores kit, campers sharing a plate.
Every price and energy is from the spec's Data and tuning table.
"""

ICON = {}   # item -> icon, where they differ


def item(i, name, stack=10, icon=None, kind="food", **extra):
    r = {"id": i, "name": "item_" + i, "kind": kind, "stack": stack, "icon": icon or "item_" + i}
    r.update(extra)
    return r, name


# --- what there is to eat ----------------------------------------------------------------

# id, name, energy, warmth, meal, extra food columns, item extra
DELI = [
    ("ham_cheese_sandwich", "Ham and cheese sandwich", 80, 0, {"pack": True}),
    ("egg_salad_sandwich", "Egg salad sandwich", 80, 0, {"pack": True}),
    ("turkey_club", "Turkey club", 90, 0, {"pack": True}),
    ("grilled_cheese", "Grilled cheese", 80, 0, {"pack": True}),
    ("veggie_wrap", "Veggie wrap", 80, 0, {"pack": True}),
    ("mac_cheese", "Mac and cheese pot", 90, 10, {"pack": True}),
]
SANDWICHES = ["ham_cheese_sandwich", "egg_salad_sandwich", "turkey_club", "grilled_cheese", "veggie_wrap"]
SOUPS = [("soup_tomato", "Tomato soup (cup)"), ("soup_chicken_noodle", "Chicken noodle soup (cup)"),
         ("soup_split_pea", "Split pea soup (cup)"), ("soup_chili", "Chili (cup)")]
PREPARED = [("prep_shepherds_pie", "Shepherd's pie (to heat)", ""), ("prep_lasagna", "Lasagna (to heat)", ""),
            ("prep_beef_stew", "Beef stew (to heat)", ""), ("prep_roast_chicken", "Roast chicken dinner (to heat)", ""),
            ("prep_pot_pie", "Chicken pot pie (to heat)", ""), ("prep_pea_risotto", "Spring pea risotto (to heat)", "spring"),
            ("prep_corn_chowder", "Corn chowder (to heat)", "summer"), ("prep_pumpkin_soup", "Pumpkin soup (to heat)", "autumn"),
            ("prep_winter_chili", "Winter chili (to heat)", "winter")]
# Staples: id, name, price, raw energy (0: for cooking only)
STAPLES_NEW = [("rice", "Rice", 2, 0), ("pasta", "Pasta", 2, 0), ("onion", "Onion", 1, 0), ("potato", "Potato", 1, 0),
               ("carrot", "Carrot", 1, 10), ("tinned_tomatoes", "Tinned tomatoes", 2, 0), ("bacon", "Bacon", 4, 0),
               ("chicken", "Chicken", 4, 0)]
STAPLE_PRICES = {"flour": 3, "eggs": 4, "milk": 2, "butter": 3, "sugar": 2, "oats": 2, "cheese": 4, "loaf": 3, "apple": 1, "tin_of_beans": 2}
SNACKS = [("granola_bar", "Granola bar"), ("jerky", "Beef jerky"), ("dried_fruit", "Dried fruit")]

BAKES_MORNING = [("cinnamon_rolls", 4), ("croissant", 4), ("scone", 4), ("breakfast_sandwich", 8)]
BAKES_ALL_DAY = [("cookie", "Cookie", 3, 25), ("brownie", "Brownie", 3, 25), ("pie_slice", "Slice of pie", 5, 45)]
SEASONAL_BAKES = [("hot_cross_buns", "Hot cross buns", "spring"), ("berry_tart", "Berry tart", "summer"),
                  ("pumpkin_bread", "Pumpkin bread", "autumn"), ("gingerbread", "Gingerbread", "winter")]
CASA_BREAKFAST = [("huevos_rancheros", "Huevos rancheros"), ("breakfast_burrito", "Breakfast burrito"), ("chilaquiles", "Chilaquiles")]
CASA_MAINS = [("carnitas_tacos", "Carnitas tacos"), ("chicken_mole", "Chicken mole"), ("chiles_rellenos", "Chiles rellenos"),
              ("bean_burrito", "Bean and rice burrito")]
CASA_SIDES = [("chips_salsa", "Chips and salsa", ""), ("elote", "Elote", "summer"), ("flan", "Flan", "")]
ROSA_SPECIALS = [("birria", "Birria"), ("sopes", "Sopes"), ("chicken_tinga", "Chicken tinga"), ("carne_asada", "Carne asada"),
                 ("cochinita_pibil", "Cochinita pibil"), ("tostadas", "Tostadas"), ("pambazo", "Pambazo"),
                 ("enmoladas", "Enmoladas"), ("tlayuda", "Tlayuda"), ("caldo_de_res", "Caldo de res")]

CAMPFIRE = [
    # recipe id, name, inputs, result item, result name, energy, warmth, meal
    ("ramen", "Ramen", {"ramen_packet": 1}, "ramen_bowl", "Bowl of ramen", 60, 20, True),
    ("beans_on_toast", "Beans on toast", {"tin_of_beans": 1, "loaf": 1}, "beans_on_toast", "Beans on toast", 95, 20, True),
    ("foil_potatoes", "Foil-packet potatoes", {"potato": 2, "onion": 1, "butter": 1}, "foil_potatoes", "Foil-packet potatoes", 100, 20, True),
    ("eggs_bacon", "Campfire eggs and bacon", {"eggs": 1, "bacon": 1}, "eggs_bacon", "Campfire eggs and bacon", 100, 20, True),
    ("toasted_sandwich", "Toasted sandwich", {"deli_sandwich": 1}, "toasted_sandwich", "Toasted sandwich", 90, 20, True),
    ("smores", "S'mores", {"smores_kit": 1}, "smores", "S'mores", 30, 10, False),
]
STOVE = [
    # recipe id, name, inputs, item, energy, warmth, learned, teacher, icon
    ("vegetable_soup", "Vegetable soup", {"carrot": 1, "potato": 1, "onion": 1}, 100, 35, "card", "", "item_vegetable_soup"),
    ("chicken_noodle_soup", "Chicken noodle soup", {"chicken": 1, "pasta": 1, "carrot": 1}, 110, 35, "letter", "", "item_chicken_noodle_soup"),
    ("grilled_cheese_tomato", "Grilled cheese and tomato soup", {"loaf": 1, "cheese": 1, "tinned_tomatoes": 1}, 110, 25, "card", "", "item_grilled_cheese_tomato"),
    ("potato_hash", "Potato hash", {"potato": 2, "onion": 1, "eggs": 1}, 110, 15, "letter", "", "item_potato_hash"),
    ("beef_stew", "Beef stew", {"potato": 1, "carrot": 1, "onion": 1, "tinned_tomatoes": 1}, 120, 40, "card", "", "item_prep_beef_stew"),
    ("rice_beans", "Rice and beans", {"rice": 1, "tin_of_beans": 1, "onion": 1}, 110, 20, "person", "rosa", "item_rice_beans"),
    ("baked_apples", "Baked apples", {"apple": 2, "oats": 1, "sugar": 1}, 60, 15, "person", "wren", "item_baked_apples"),
    ("mac_cheese_home", "Mac and cheese", {"pasta": 1, "cheese": 1, "milk": 1}, 100, 15, "card", "", "item_mac_cheese"),
]

LINES = [
    ("wren_bake_01", "wren", "Up at four, rolls out at five. By noon they're gone. That's the whole business plan."),
    ("wren_bake_02", "wren", "Croissants are mostly butter and patience. I have a lot of butter."),
    ("wren_bake_03", "wren", "The bakery case is the best thing that ever happened to this counter. Don't tell the espresso machine."),
    ("wren_bake_04", "wren", "Whole pies to take home. Bring one to someone. It works on everybody, I've tested it."),
    ("dot_deli_01", "dot", "Soup of the day's on the board. I write it in chalk so I can change my mind."),
    ("dot_deli_02", "dot", "Ramen's two dollars. Don't let anyone tell you that's not dinner."),
    ("dot_deli_03", "dot", "Full pack? I'll send it up to the station with the post van. It's there by supper."),
    ("rosa_food_01", "rosa", "Breakfast from eight now. Huevos rancheros. You'll thank me by ten."),
    ("rosa_food_02", "rosa", "The special is whatever I felt like cooking. Today I felt like cooking."),
    ("rosa_food_03", "rosa", "Sit. Eat. Nobody leaves Casa Luna hungry. It's the only rule."),
]


def rows():
    """All the rows to write, by table."""
    items, foods, text = [], [], {}

    def add(i, name, energy=None, warmth=0, meal=False, food_extra=None, **item_extra):
        r, nm = item(i, name, **item_extra)
        items.append(r)
        text["item_" + i] = nm
        if energy is not None:
            f = {"id": i, "item": i, "energy": energy, "warmth": warmth}
            if meal:
                f["meal"] = True
            f.update(food_extra or {})
            foods.append(f)

    # Stage 2: the grocery.
    for i, nm, e, w, x in DELI:
        add(i, nm, e, w, True, x, stack=5)
    add("deli_sandwich", "Any deli sandwich", kind="group", icon="item_ham_cheese_sandwich", stack=1, members=SANDWICHES)
    for i, nm in SOUPS:
        add(i, nm, 60, 30, True, {"daily": "soup"}, stack=5, icon="item_soup_cup")
    for i, nm, season in PREPARED:
        add(i, nm, 110, 20, True, {"heat": True}, stack=5)
    for i, nm, _p, raw in STAPLES_NEW:
        add(i, nm, raw if raw else None, 0, False, {"raw": True} if raw else None, stack=20)
    add("ramen_packet", "Instant ramen packet", stack=20)
    add("cup_noodles", "Cup noodles", 50, 20, True, {"hot_water": True}, stack=10)
    for i, nm in SNACKS:
        add(i, nm, 25, 0, False, None, stack=20)
    add("smores_kit", "S'mores kit", stack=10)

    # Stage 3: the Percolator and Casa Luna.
    add("croissant", "Croissant", 40, 0, False, None, stack=10)
    add("scone", "Scone", 40, 0, False, None, stack=10)
    for i, nm, _p, e in BAKES_ALL_DAY:
        add(i, nm, e, 0, False, None, stack=12 if i == "cookie" else 8)
    add("bread_bowl_soup", "Soup in a bread bowl", 100, 40, True, None, stack=5)
    add("cookie_box", "Dozen cookies", None, stack=5, opens={"cookie": 12})
    add("whole_pie", "Whole pie", None, stack=5, icon="item_berry_pie", opens={"pie_slice": 8})
    for i, nm, season in SEASONAL_BAKES:
        add(i, nm, 40, 0, False, None, stack=10)
    for i, nm in CASA_BREAKFAST:
        add(i, nm, 110, 10, True, None, stack=5)
    for i, nm in CASA_MAINS:
        add(i, nm, 130, 10, True, None, stack=5)
    for i, nm, season in CASA_SIDES:
        add(i, nm, 30, 0, False, None, stack=5)
    add("mexican_hot_chocolate", "Mexican hot chocolate", 15, 25, False, None, stack=5)
    for i, nm in ROSA_SPECIALS:
        add("rosa_special_" + i, "Rosa's special: " + nm.lower(), 140, 20, True, {"daily": "rosa"}, stack=5, icon="item_rosa_special")

    # Stage 4: the campfire's and the stove's.
    for rid, rnm, inputs, res, resnm, e, w, meal in CAMPFIRE:
        if res not in [r["id"] for r in items]:
            add(res, resnm, e, w, meal, {"cooked": True}, stack=5)
    for rid, rnm, inputs, e, w, learned, teacher, icon in STOVE:
        res = rid
        add(res, rnm, e, w, True, {"cooked": True}, stack=5, icon=icon)
    return items, foods, text


def shops(load):
    """The three shops' new lines, on top of what each sells now."""
    d = {r["id"]: r for r in load("shops")["rows"]}
    perc = d["percolator"]
    sells = [x for x in perc["sells"] if x["item"] in ("coffee", "hot_chocolate", "muffin", "trail_breakfast")]
    for i, price in BAKES_MORNING:
        sells.append({"item": i, "price": price, "here": True, "before": 720, "bake": True})
    for i, nm, price, e in BAKES_ALL_DAY:
        sells.append({"item": i, "price": price, "here": True})
    sells.append({"item": "bread_bowl_soup", "price": 9, "here": True, "cold": True})
    for i, nm, season in SEASONAL_BAKES:
        sells.append({"item": i, "price": 5, "here": True, "season": season})
    sells += [{"item": "loaf", "price": 5}, {"item": "cookie_box", "price": 18}, {"item": "whole_pie", "price": 18}]
    perc["sells"] = sells
    perc["note"] = "More Food spec: the Percolator Cafe & Bakery. Morning bakes (bake) sell 4 a day each until noon; cold: on cold days only."

    casa = d["casa_luna"]
    sells = [x for x in casa["sells"] if x["item"] in ("tamales", "pozole", "enchiladas", "churros")]
    for i, nm in CASA_BREAKFAST:
        sells.append({"item": i, "price": 12, "here": True, "before": 660})
    for i, nm in CASA_MAINS:
        sells.append({"item": i, "price": 17, "here": True})
    for i, nm, season in CASA_SIDES:
        x = {"item": i, "price": 5, "here": True}
        if season:
            x["season"] = season
        sells.append(x)
    sells.append({"item": "mexican_hot_chocolate", "price": 5, "here": True})
    for i, nm in ROSA_SPECIALS:
        sells.append({"item": "rosa_special_" + i, "price": 16, "here": True, "from": 600, "daily": "rosa"})
    casa["sells"] = sells
    casa["note"] = "More Food spec: breakfast 8:00-11:00, the mains, sides and sweets, and Rosa's special from 10:00 (one a day, daily: rosa)."

    groc = d["grocery"]
    mine = set(STAPLE_PRICES) | {i for i, *_ in DELI} | {i for i, _ in SOUPS} | {i for i, *_ in PREPARED} | {i for i, *_ in STAPLES_NEW}
    mine |= {i for i, _ in SNACKS} | {"ramen_packet", "cup_noodles", "trail_mix", "smores_kit"} | {"card_" + r[0] for r in STOVE}
    keep = [x for x in groc["sells"] if x["item"] not in mine]
    staples = [{"item": k, "price": v} for k, v in STAPLE_PRICES.items()]
    staples += [{"item": i, "price": p} for i, nm, p, raw in STAPLES_NEW]
    deli = [{"item": i, "price": 9 if i == "turkey_club" else (8 if i == "mac_cheese" else 7)} for i, nm, e, w, x in DELI]
    deli += [{"item": i, "price": 6, "daily": "soup"} for i, nm in SOUPS]
    prepared = []
    for i, nm, season in PREPARED:
        x = {"item": i, "price": 13}
        if season:
            x["season"] = season
        prepared.append(x)
    rack = [{"item": "ramen_packet", "price": 2}, {"item": "cup_noodles", "price": 3}]
    rack += [{"item": i, "price": 2} for i, nm in SNACKS] + [{"item": "trail_mix", "price": 2}, {"item": "smores_kit", "price": 4}]
    seeds = [x for x in keep if x["item"].startswith("seeds_")]
    cards = [x for x in keep if x["item"].startswith("card_")]
    other = [x for x in keep if x not in seeds and x not in cards]
    cards += [{"item": "card_" + rid, "price": 25, "learn": rid} for rid, nm, inp, e, w, learned, t, ic in STOVE if learned == "card"]
    groc["sells"] = deli + prepared + staples + rack + other + seeds + cards
    groc["note"] = "More Food spec: Dot's grocery, Humdrum's everyday food shop: the deli (the soup of the day changes daily), prepared meals to heat at home, staples at $1-4, ramen, the snack rack; seeds in their seasons; recipe cards."
    return [perc, casa, groc]


def interiors(load):
    d = {r["id"]: r for r in load("town_interiors")["rows"]}
    out = []
    g = d["grocery"]
    f = [x for x in g["interior"]["furniture"] if x["id"] not in ("fridge_2", "deli", "tins", "ramen", "freezer", "snacks")]
    f += [{"id": "deli", "kind": "decor", "pos": [3, 3], "size": [3, 1], "sprite": "int_deli_counter"},
          {"id": "tins", "kind": "decor", "pos": [4, 6], "size": [2, 1], "sprite": "int_grocery_shelf_tins"},
          {"id": "ramen", "kind": "decor", "pos": [9, 8], "size": [2, 1], "sprite": "int_grocery_shelf_ramen"},
          {"id": "freezer", "kind": "decor", "pos": [1, 8], "size": [2, 1], "sprite": "int_grocery_freezer"},
          {"id": "snacks", "kind": "decor", "pos": [11, 5], "size": [1, 1], "sprite": "int_snack_rack"}]
    g["interior"]["furniture"] = f
    out.append(g)
    p = d["percolator"]
    f = [x for x in p["interior"]["furniture"] if x["id"] not in ("bakery_case", "bread_basket", "pie_stand")]
    f += [{"id": "bakery_case", "kind": "decor", "pos": [5, 3], "size": [2, 1], "sprite": "int_bakery_case"},
          {"id": "bread_basket", "kind": "decor", "pos": [1, 5], "size": [1, 1], "sprite": "int_bread_basket"},
          {"id": "pie_stand", "kind": "decor", "pos": [7, 3], "size": [1, 1], "sprite": "int_pie_stand"}]
    p["interior"]["furniture"] = f
    out.append(p)
    c = d["casa_luna"]
    dec = [x for x in c["interior"]["decor"] if x.get("sprite") != "int_rosa_special_board"]
    dec.append({"sprite": "int_rosa_special_board", "pos": [12, 1]})
    c["interior"]["decor"] = dec
    out.append(c)
    return out


TEXT = {
    "ui_pantry": "Pantry",
    "pantry_title": "The pantry",
    "pantry_open": "Open the pantry",
    "pantry_pack": "Pack a lunch: {item}",
    "pantry_ready": "{n} ready meals",
    "msg_pantry_packed": "You pack the {item} for later.",
    "msg_pantry_only_food": "Only food and cooking things go in the pantry.",
    "msg_pantry_full": "The pantry's full. Some of it will have to wait in your pack.",
    "msg_leftover": "There's enough for two. The second {item} goes in the pantry.",
    "msg_sent_to_pantry": "No room in your pack: {name} will send the {item} up to the station pantry by 18:00.",
    "msg_pantry_delivered": "A delivery came to the station: {items} in the pantry.",
    "msg_needs_heat": "That needs heating first, at a stove or a fire.",
    "msg_heated": "You heat the {item} through.",
    "msg_needs_hot_water": "Cup noodles need hot water: a stove, a fire or a thermos.",
    "msg_for_cooking": "That's for cooking.",
    "msg_opened": "You open the {box}: {n} {item}.",
    "msg_cook_need_stove": "That one wants a proper stove.",
    "shop_bake_left": "{n} left",
    "shop_bake_saved": "saved for you",
    "shop_sold_out": "{item}: sold out today. Back tomorrow morning.",
    "shop_wren_saved": "\"Saved you one, love. Don't tell the mayor.\"",
    "shop_rosa_bigger": "Rosa gives you the bigger plate.",
    "shop_soup_of_day": "Soup of the day",
    "fx_cold_days": "cold days",
    "fx_heat_at_home": "heat at home",
    "gc_share_plate": "A camper hands you a plate of {item}. \"Go on, we made too much.\" You eat with them by the fire.",
    "item_use_cookie_box": "twelve cookies",
    "item_use_whole_pie": "eight slices",
    "item_use_ramen_packet": "cook at a stove or fire",
    "item_use_smores_kit": "toast at a fire",
    "hint_x_pantry": "X: the pantry ({n} ready meals)",
    "shop_send_pantry": "Pack full: it goes to the pantry",
    "wb_teach_rice_beans": "Rosa slides a card across the counter. \"Rice and beans. My mother's way. Don't change anything.\" You know how to make rice and beans now.",
    "wb_teach_baked_apples": "Wren writes on a napkin. \"Baked apples. Oats, sugar, a hot oven, and patience.\" You know how to make baked apples now.",
    "wb_teach_rosa": "Rosa teaches you one of hers.",
}


def build(upsert, drop, text, tuning, load, save):
    items, foods, tx = rows()
    upsert("items", items)
    upsert("foods", foods)
    tx.update(TEXT)
    # The staples' raw names for the recipe cards.
    for rid, rnm, inputs, e, w, learned, teacher, icon in STOVE:
        tx["recipe_" + rid] = rnm
        if learned == "card":
            tx["item_card_" + rid] = "Recipe card: " + rnm.lower()
    for rid, rnm, inputs, res, resnm, e, w, meal in CAMPFIRE:
        tx["recipe_" + rid] = rnm
        tx["recipe_use_" + rid] = "A hot bite by any campfire."
    for rid, rnm, inputs, e, w, learned, teacher, icon in STOVE:
        tx["recipe_use_" + rid] = "A proper meal from the station stove."
        if learned == "card":
            tx["item_desc_card_" + rid] = "Read it to learn the recipe for the station stove."
    # Cards for things that aren't eaten as they are.
    for i, nm, _p, raw in STAPLES_NEW:
        if not raw:
            tx["item_desc_" + i] = "For cooking."
    tx["item_desc_deli_sandwich"] = "Any sandwich from the deli counter."
    tx["kind_group"] = "Any of a kind"
    upsert("items", [{"id": "card_" + rid, "name": "item_card_" + rid, "kind": "page", "stack": 1, "icon": "item_recipe_card"}
                     for rid, rnm, inp, e, w, learned, t, ic in STOVE if learned == "card"])
    recipes = []
    for rid, rnm, inputs, res, resnm, e, w, meal in CAMPFIRE:
        recipes.append({"id": rid, "name": "recipe_" + rid, "station": "fire", "inputs": inputs, "result": {"item": res, "count": 1},
                        "learned": "start", "campfire": True})
    for rid, rnm, inputs, e, w, learned, teacher, icon in STOVE:
        r = {"id": rid, "name": "recipe_" + rid, "station": "fire", "inputs": inputs, "result": {"item": rid, "count": 1},
             "learned": learned, "stove_only": True}
        if teacher:
            r["teacher"] = teacher
        if rid == "baked_apples":
            r["hearts"] = 6
        recipes.append(r)
    upsert("recipes", recipes)
    upsert("shops", shops(load))
    upsert("town_interiors", interiors(load))
    places = {r["id"]: r for r in load("town_places")["rows"]}
    perc = dict(places["percolator"], name="The Percolator Café & Bakery")
    casa = dict(places["casa_luna"], open=480)
    upsert("town_places", [perc, casa])
    folk = {r["id"]: r for r in load("townsfolk")["rows"]}
    upsert("townsfolk", [dict(folk["wren"], role="Runs The Percolator Café & Bakery")])
    rout = {r["id"]: r for r in load("routines")["rows"]}
    upsert("routines", [dict(rout["rosa"], default=[[0, "house_mendoza"], [450, "casa_luna"], [1320, "house_mendoza"]])])
    upsert("dialogue", [{"id": i, "speaker": who, "text": t} for i, who, t in LINES])
    tastes = {r["id"]: r for r in load("gift_tastes")["rows"]}
    a = dict(tastes["_all"])
    if "whole_pie" not in a["like"]:
        a["like"] = a["like"] + ["whole_pie"]
    rows_t = [a]
    for who in ("dot", "gus", "wren"):
        r = dict(tastes[who])
        if "whole_pie" not in r["love"]:
            r["love"] = r["love"] + ["whole_pie"]
        rows_t.append(r)
    upsert("gift_tastes", rows_t)
    text(tx)
    t = load_tuning()
    home = t["home"]
    home["pantry_slots"] = 40
    save_tuning(t)
    tuning("food", {
        "leftover_portions": 2, "send_by": 1080, "heat_minutes": 5, "bakes_per_day": 4, "bake_sellout_from": 450,
        "bake_until": 720, "saved_hearts": 4, "rosa_hearts": 4, "rosa_bigger": 0.25, "share_chance": 0.25,
        "pack_before": 660, "cold_seasons": ["autumn", "winter"], "cold_weathers": ["rain", "storm", "snow", "blizzard", "fog"],
    }, "More Food spec: two portions from a station supper (one to the pantry), deliveries by 18:00, prepared meals heat in 5 minutes, 4 of each morning bake until noon (the town buys them up from 7:30), Wren saves one from 4 hearts, Rosa's bigger plate (+25%) from 4 hearts, a camper shares a plate 1 evening in 4, lunch is packed before 11:00; cold days for the bread bowl.")


def load_tuning():
    import json
    import os
    p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "tuning", "tuning.json")
    return json.load(open(p, encoding="utf-8"))


def save_tuning(t):
    import json
    import os
    p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "tuning", "tuning.json")
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(t, indent=2, ensure_ascii=False) + "\n")
