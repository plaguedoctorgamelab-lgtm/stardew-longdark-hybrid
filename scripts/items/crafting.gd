class_name Crafting
extends RefCounted
## Crafting, recipes and ideas (O3b piece b4, from GameSession): the
## workbench and its box, kits, the pack frame, learning recipes, and the
## "you could make this" ideas.

signal backpack_grew

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var recipes_known: Dictionary = {}   # recipe id -> true
var ideas_had: Dictionary = {}       # idea id -> true
var pack_frame: bool = false         # the pack frame is made: the backpack is bigger
var expedition_pack: bool = false    # 0.9.6: bought at the Outfitters, once the frame is had (storage.expedition_pack_slots)
var kits_set: Dictionary = {}        # structure id -> true: a workbench set up there from a kit
var _hold_ideas: bool = false
var bench_boxes: Dictionary = {}       # structure id -> Inventory: each workbench's own small box
var recipes_new: Array[String] = []    # recipes learned since the last "you can make this now" pop-up
var _cooked_full: String = ""   # a meal that went in the workbench box, to offer eating


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning


## The recipes listed at a station: anywhere (the Crafting page), workbench
## (everything but cooking) or fire.
func recipes_at(station: String) -> Array:
	return content.rows("recipes").filter(func(r: Dictionary) -> bool:
		if station == "workbench":
			return r["station"] == "workbench" or r["station"] == "anywhere"
		# More Food: the stove's own recipes aren't for a campfire.
		if station == "fire" and g.food.hidden_here(r):
			return false
		return r["station"] == station)


## In a building with a workbench (the station's, or one set up from a kit).
func at_workbench() -> bool:
	return g.place.in_building() and not (g.interiors[g.place.building()] as InteriorLayout).find("workbench").is_empty()


## The building's chest, when its things count for making: at a workbench or a
## lit stove inside that building. Otherwise null.
func craft_chest() -> Inventory:
	if not g.place.in_building() or not g.structures.chests.has(g.place.building()):
		return null
	if at_workbench() or can_cook_here():
		return g.structures.chests[g.place.building()]
	return null


## The workbench's own small box in this building, when the ranger is at a
## workbench; otherwise null. Made things go in it when the backpack is
## full, and what is in it counts for making (tracker #4).
func bench_box() -> Inventory:
	if not at_workbench():
		return null
	if not bench_boxes.has(g.place.building()):
		bench_boxes[g.place.building()] = Inventory.new(content, tuning.integer("storage.bench_slots"))
	return bench_boxes[g.place.building()]


## Every container in reach while inside a building (Talking and Favors
## spec): its chests, the workbench's box and the supply shelf, wherever
## the ranger stands in the room. Outdoors, none.
func stores_in_reach() -> Array[Inventory]:
	var out: Array[Inventory] = []
	if g.place.in_town():
		return out
	# Site Jobs Rework: outdoors, a site's supply crate nearby is at hand.
	if not g.place.in_building():
		for inv: Inventory in g.park.crates_near(g.place.park_pos(), tuning.num("site_jobs.crate_reach_tiles")).values():
			out.append(inv)
		# M3 piece 3: and what's on the railcar's bed, when it's alongside.
		if g.vehicles.railcar_near(g.place.park_pos()):
			out.append(g.regions.railcar_bed)
		return out
	if g.structures.chests.has(g.place.building()):
		out.append(g.structures.chests[g.place.building()])
	var layout: InteriorLayout = g.interiors.get(g.place.building(), null)
	if layout != null:
		for f: Dictionary in layout.furniture:
			if f.has("store") and g.structures.chests.has(str(f["store"])) and not out.has(g.structures.chests[str(f["store"])]):
				out.append(g.structures.chests[str(f["store"])])
	if bench_boxes.has(g.place.building()):
		out.append(bench_boxes[g.place.building()])
	if g.structures.shelves.has(g.place.building()):
		out.append(g.structures.shelves[g.place.building()])
	if g.place.building() == Home.STATION or g.shelter_homes.has(g.place.building()):
		for trunk: Inventory in g.home_life.home_here().trunks.values():
			out.append(trunk)
	# More Food: the station's pantry, wherever the ranger stands inside.
	if g.place.building() == Home.STATION:
		out.append(g.home.pantry)
	return out


## How many of an item are at hand: the backpack, and inside a building
## every container there, without moving anything.
func have(item: String) -> int:
	# More Food: "any deli sandwich" counts each kind.
	var group := g.food.members(item)
	if not group.is_empty():
		var gnd := 0
		for m: String in group:
			gnd += have(m)
		return gnd
	var n := g.backpack.count(item)
	for inv: Inventory in stores_in_reach():
		n += inv.count(item)
	return n


func has_tool(family: String) -> bool:
	if g.backpack.find_family(family) >= 0:
		return true
	for inv: Inventory in stores_in_reach():
		if inv.find_family(family) >= 0:
			return true
	return false


## Takes n of an item: from the backpack first, then the workbench's box,
## then the room's other containers.
func _take(item: String, n: int) -> void:
	var group := g.food.members(item)
	if not group.is_empty():
		var want := n
		for m: String in group:
			var k := mini(want, have(m))
			if k > 0:
				_take(m, k)
				want -= k
		return
	var left := n
	var from: Array = [g.backpack, bench_box()]
	# More Food: cooking in the station uses the pantry first.
	if g.place.building() == Home.STATION:
		from.push_front(g.home.pantry)
	from.append_array(stores_in_reach())
	for inv: Inventory in from:
		if inv == null or left <= 0:
			continue
		var k := mini(left, inv.count(item))
		if k > 0:
			inv.remove(item, k)
			left -= k


## Whether the ranger can make things of this station here.
func station_ok(station: String) -> bool:
	match station:
		"anywhere":
			return true
		"workbench":
			return at_workbench()
		"fire":
			return can_cook_here()
	return false


## The magic slot a recipe shows: the variant whose ingredient the ranger has
## had the idea for, or {}. The slot is invisible until then.
func slot_variant(recipe_id: String) -> Dictionary:
	for v: Dictionary in content.rows("magic_variants"):
		if v["recipe"] == recipe_id and ideas_had.has(v["ingredient"]):
			return v
	return {}


## "" if the recipe can be made now, or the text id saying why not.
func craft_problem(recipe_id: String) -> String:
	if not recipes_known.has(recipe_id):
		return "msg_craft_missing"
	var r := content.row("recipes", recipe_id)
	if bool(r.get("once", false)) and _made_once(recipe_id):
		return "msg_craft_missing"
	if not station_ok(r["station"]):
		return "msg_cook_need_fire" if r["station"] == "fire" else "msg_craft_need_workbench"
	if g.food.hidden_here(r):
		return "msg_cook_need_stove"
	if r.has("tool") and not has_tool(str(r["tool"])):
		return "msg_craft_need_tool"
	if r.has("refit"):
		var v := slot_variant(recipe_id)
		if v.is_empty() or not has_tool(str(r["refit"])) or have(v["ingredient"]) < 1:
			return "msg_craft_missing"
		return ""
	for k: String in r["inputs"]:
		if have(k) < int(r["inputs"][k]):
			return "msg_craft_missing"
	var res: Dictionary = r["result"]
	if res.has("item"):
		# Room is counted after the inputs leave the backpack.
		var after := Inventory.new(content, g.backpack.size())
		after.from_array(g.backpack.to_array())
		after.copy_belt(g.backpack)
		for k: String in r["inputs"]:
			after.remove(k, mini(int(r["inputs"][k]), after.count(k)))
		var box := bench_box()
		if after.room_for(res["item"]) < int(res["count"]) and (box == null or box.room_for(res["item"]) < int(res["count"])):
			return "msg_backpack_full"
	return ""


func _made_once(recipe_id: String) -> bool:
	return recipe_id == "pack_frame" and pack_frame


## What a recipe needs and what is at hand: {name, inputs, can}.
func recipe_status(recipe_id: String) -> Dictionary:
	var r := content.row("recipes", recipe_id)
	var inputs := []
	for k: String in r["inputs"]:
		inputs.append({"item": k, "need": int(r["inputs"][k]), "have": have(k)})
	return {"name": content.text(r["name"]), "inputs": inputs, "can": craft_problem(recipe_id) == ""}


func recipe_line(recipe_id: String) -> String:
	var st := recipe_status(recipe_id)
	var parts: PackedStringArray = []
	for e: Dictionary in st["inputs"]:
		parts.append(content.text("ui_recipe_input", {"name": content.item_name(e["item"]), "have": e["have"], "need": e["need"]}))
	return content.text("ui_recipe_line", {"name": st["name"], "inputs": ", ".join(parts)})


## Makes a recipe here. A refit takes the ranger's tool and the magical
## ingredient in its slot, and gives back the changed tool in the same place.
## Making anything takes the tuned time and no energy.
func craft(recipe_id: String) -> bool:
	if not content.has("recipes", recipe_id):
		return false
	var why := craft_problem(recipe_id)
	var r := content.row("recipes", recipe_id)
	if why != "":
		g.tell(content.text(why, {"tool": content.item_name(str(r.get("tool", "saw"))).to_lower()}))
		return false
	# First Days: carving the sign opens the naming card; the board is used
	# once a name is carved (FirstDays.carve).
	if str((r["result"] as Dictionary).get("effect", "")) == "carve_sign":
		g.first.hint("carve")
		g.first.ask_naming()
		return true
	_hold_ideas = true
	if r.has("refit"):
		var v := slot_variant(recipe_id)
		var family: String = r["refit"]
		_take(v["ingredient"], 1)
		var inv := g.backpack
		var i := g.backpack.find_family(family)
		for other: Inventory in stores_in_reach():
			if i < 0 and other != null:
				inv = other
				i = inv.find_family(family)
		inv.replace_at(i, v["result"])
		g.tell(content.text("msg_refitted", {"tool": content.item_name(family).to_lower(), "ingredient": content.item_name(v["ingredient"]).to_lower()}))
	else:
		for k: String in r["inputs"]:
			_take(k, int(r["inputs"][k]))
		var res: Dictionary = r["result"]
		if str(res.get("effect", "")) == "pack_frame":
			_set_pack_frame(true)
			g.tell(content.text("msg_pack_frame"))
		else:
			var name := content.item_name(res["item"]).to_lower()
			var left := g.backpack.add(res["item"], int(res["count"]))
			if left > 0 and bench_box() != null:
				# The backpack is full: what is left goes in the bench's box.
				bench_box().add(res["item"], left)
				# A meal made with a full pack: eat it now, or leave it in
				# the box (tracker #109: the pancakes seemed to vanish).
				if content.has("foods", str(res["item"])):
					_cooked_full = str(res["item"])
				else:
					g.tell(content.text("msg_crafted_to_box", {"item": name}))
			elif left > 0:
				# Nowhere else: on the ground, never lost.
				g.ground.to_ground(str(res["item"]), left)
			else:
				g.tell(content.text("msg_cooked" if r["station"] == "fire" else "msg_crafted", {"item": name}))
	_hold_ideas = false
	if r["station"] == "fire":
		g.skills.act("cook")
		g.home_life._cooked_7b(r)
		g.food.on_cooked(r)
	elif r["station"] == "workbench":
		g.skills.act("workbench")
	_check_ideas()
	g.home_life.work_minutes(tuning.integer("crafting.minutes"))
	g.rest._check_collapse()
	if _cooked_full != "":
		var item := _cooked_full
		_cooked_full = ""
		var nm := content.item_name(item).to_lower()
		g.ask_choice("cooked_full:" + item, content.text("cook_full_title", {"item": nm}), [
			{"id": "eat", "label": content.text("cook_full_drink" if Hands.is_drink(item) else "cook_full_eat", {"item": nm})},
			{"id": "", "label": content.text("cook_full_leave")}])
	return true


## The pack frame: the backpack grows to its tuned size, keeping every item.
## How many backpack slots the item bar shows, and number keys reach.
func bar_slots() -> int:
	return mini(tuning.integer("storage.bar_slots"), g.backpack.size())


## A pack bought at the Outfitters (0.9.6): "frame" or "expedition".
func buy_pack(kind: String) -> void:
	if kind == "expedition":
		expedition_pack = true
	_set_pack_frame(true)


func _pack_slots() -> int:
	if not pack_frame:
		return tuning.integer("storage.backpack_slots")
	return tuning.integer("storage.expedition_pack_slots" if expedition_pack else "crafting.pack_frame_slots")


func _set_pack_frame(on: bool) -> void:
	pack_frame = on
	var n := _pack_slots()
	if g.backpack.size() != n:
		if n < g.backpack.size():
			g.backpack.clear()
		g.backpack.resize(n)
		if g.selected_slot < Inventory.BELT:
			g.selected_slot = mini(g.selected_slot, n - 1)
		backpack_grew.emit()


## The choices at a station: [{id, label, enabled}]. A refit shows its magic
## slot, marked with a question mark; the game never says what it will do.
## At a fire, adding firewood comes first.
func recipe_options(station: String) -> Array:
	var out := []
	if station == "fire":
		out.append({"id": "#firewood", "label": content.text("ui_add_firewood", {"n": g.backpack.count("firewood")}), "enabled": g.backpack.has("firewood")})
	# The Crafting page (K) lists every recipe known, wherever it is made; a
	# workbench or fire lists its own.
	var rows: Array = content.rows("recipes") if station == "anywhere" else recipes_at(station)
	if station == "workbench":
		var box := bench_box()
		out.append({"id": "#bench_box", "label": content.text("ui_bench_box", {"n": box.size() - box.slots.filter(func(x: Dictionary) -> bool: return x.is_empty()).size(), "m": box.size()}), "enabled": true})
	# Only recipes the ranger knows are shown: a new one is told in a pop-up
	# when it is learned (tracker #4).
	for r: Dictionary in rows:
		var id: String = r["id"]
		if not recipes_known.has(id):
			continue
		var can := craft_problem(id) == ""
		var label := ""
		if r.has("refit"):
			var v := slot_variant(id)
			if v.is_empty():
				continue
			var tool := content.text("ui_recipe_input", {"name": content.item_name(r["refit"]), "have": 1 if has_tool(r["refit"]) else 0, "need": 1})
			label = content.text("ui_slot_option", {"name": content.text(r["name"]), "inputs": tool, "ingredient": content.item_name(v["ingredient"]), "have": have(v["ingredient"])})
		else:
			label = recipe_line(id)
			if r.has("tool") and not has_tool(str(r["tool"])):
				label += " " + content.text("ui_needs_tool", {"tool": content.item_name(r["tool"]).to_lower()})
			if bool(r.get("once", false)) and _made_once(id):
				label += " " + content.text("ui_made_once")
		if not station_ok(r["station"]):
			label += " " + content.text("ui_made_at_" + str(r["station"]))
		if content.has("text", "recipe_use_" + id):
			label += "\n" + content.text("ui_recipe_use", {"use": content.text("recipe_use_" + id)})
		out.append({"id": id, "label": label, "enabled": can})
	return out


## How a recipe not yet known is learned, in a few words, or "" to keep it
## out of the lists (magic refits, and anything made with a magical
## ingredient, stay unseen until found).
func learn_hint(recipe_id: String) -> String:
	var r := content.row("recipes", recipe_id)
	if r.has("refit"):
		return ""
	for k: String in r["inputs"]:
		if str(content.row("items", k).get("kind", "")) == "magic":
			return ""
	match str(r["learned"]):
		"skill":
			for s: Dictionary in content.rows("skills"):
				for p: Dictionary in s.get("perks", []):
					if (p.get("recipes", []) as Array).has(recipe_id):
						return content.text("ui_learn_skill", {"skill": content.text(s["name"]), "level": int(p["level"])})
		"book":
			for b: Dictionary in content.rows("ranger_books"):
				if str(b.get("teaches", "")) == recipe_id:
					return content.text("ui_learn_book", {"book": b["title"]})
		"person":
			if content.has("townsfolk", str(r.get("teacher", ""))):
				return content.text("ui_learn_person", {"name": g.shops.first_name(str(r["teacher"]))})
		"idea":
			for idea: Dictionary in content.rows("ideas"):
				if (idea["recipes"] as Array).has(recipe_id):
					if idea.has("item"):
						return content.text("ui_learn_idea", {"item": content.item_name(idea["item"]).to_lower()})
					return content.text("ui_learn_idea_" + str(idea["id"]))
	return ""


## Acts on one choice from recipe_options.
func choose_recipe(option_id: String) -> bool:
	if option_id == "#bench_box":
		g.open_storage(content.text("ui_bench_box_title"), bench_box())
		return true
	if option_id.begins_with("#") and option_id != "#firewood":
		return false
	if option_id == "#firewood":
		return g.hands.feed_stove() if g.place.in_building() else g.camping.feed_campfire()
	return craft(option_id)


## Sets up a workbench kit inside a repaired cabin or tower that has none.
func set_up_kit() -> bool:
	var ok := g.place.in_building() and g.structures.is_open(g.place.building()) and ["cabin", "tower"].has(str(content.row("structures", g.place.building())["kind"]))
	if ok:
		var layout: InteriorLayout = g.interiors[g.place.building()]
		ok = g.backpack.has("workbench_kit") and layout.set_up_workbench()
		if ok:
			var spot := layout.furniture_rect(layout.find("workbench"))
			if spot.has_point(Vector2i(floori(g.place.pos().x), floori(g.place.pos().y))):
				g.place.travel({"map": g.place.building(), "door": "main"}, "kit")
	if not ok:
		g.tell(content.text("msg_kit_bad_place"))
		return false
	g.backpack.remove("workbench_kit", 1)
	kits_set[g.place.building()] = true
	g.room_changed()
	g.tell(content.text("msg_kit_set_up"))
	return true


func _set_kits(kits: Dictionary) -> void:
	kits_set = {}
	for id: String in g.interiors:
		(g.interiors[id] as InteriorLayout).remove_kit_workbench()
	for id: String in kits:
		if g.interiors.has(id) and (g.interiors[id] as InteriorLayout).set_up_workbench():
			kits_set[id] = true


## Cooking needs a lit stove indoors or a lit camp fire outdoors.
func can_cook_here() -> bool:
	# The kitchen's range cooks without a fire (Phase 4b).
	if g.place.building() == Home.STATION and g.home.has("kitchen"):
		var lay: InteriorLayout = g.interiors[g.place.building()]
		var r := lay.find("range")
		if not r.is_empty():
			var rr := lay.furniture_rect(r)
			var c := Vector2(clampf(g.place.pos().x, rr.position.x, rr.end.x), clampf(g.place.pos().y, rr.position.y, rr.end.y))
			if c.distance_to(g.place.pos()) <= tuning.num("world.interact_reach_tiles") + 0.5:
				return true
	if g.place.in_building():
		return g.structures.stove_minutes.has(g.place.building()) and g.structures.stove_lit(g.place.building())
	return g.camping.near_lit_fire()


func _reset_recipes() -> void:
	recipes_known = {}
	for r: Dictionary in content.rows("recipes"):
		if str(r["learned"]) == "start":
			recipes_known[r["id"]] = true


func learn_recipe(recipe_id: String) -> bool:
	if recipes_known.has(recipe_id) or not content.has("recipes", recipe_id):
		return false
	recipes_known[recipe_id] = true
	# Told in a pop-up: "you can make this now", what it is for and where.
	if not g._loading:
		recipes_new.append(recipe_id)
	return true


## The pop-up for recipes just learned, and clears them; "" when none.
func take_new_recipes_text() -> String:
	if recipes_new.is_empty():
		return ""
	var lines := PackedStringArray([content.text("msg_recipes_new_title")])
	for id: String in recipes_new:
		var r := content.row("recipes", id)
		var use := content.text("recipe_use_" + id) if content.has("text", "recipe_use_" + id) else ""
		lines.append(content.text("msg_recipe_new_line", {"name": content.text(r["name"]), "where": content.text("ui_where_" + str(r["station"])), "use": use}))
	recipes_new.clear()
	return "\n".join(lines)


## Ideas: the first time an item is in the backpack, the ranger learns what it
## might make, told in one line.
func _check_ideas() -> void:
	for r: Dictionary in content.rows("ideas"):
		if ideas_had.has(r["id"]) or not r.has("item") or not g.backpack.has(r["item"]):
			continue
		ideas_had[r["id"]] = true
		for rid: String in r["recipes"]:
			learn_recipe(rid)
		g.tell(content.text(r["text"]))


## The starting recipes, the plain pack (emptied), and no kits.
func new_game() -> void:
	ideas_had = {}
	expedition_pack = false
	pack_frame = false
	g.backpack.empty_to(_pack_slots())
	_reset_recipes()
	_set_kits({})
	bench_boxes = {}
	recipes_new.clear()


## The ideas had, the pack's size, the recipes known, the kits set up and
## each workbench's box, from a save. The backpack's things load after this: the
## slots are made here.
func from_dict(d: Dictionary) -> void:
	ideas_had = {}
	for id: Variant in d["ideas"]:
		ideas_had[str(id)] = true
	expedition_pack = bool(d["expedition_pack"])
	pack_frame = bool(d["pack_frame"])
	g.backpack.empty_to(_pack_slots())
	_reset_recipes()
	for id: Variant in d["recipes"]:
		recipes_known[str(id)] = true
	var kits := {}
	for id: Variant in d["kits"]:
		kits[str(id)] = true
	_set_kits(kits)
	bench_boxes = {}
	for e: Array in d["boxes"]:
		var inv := Inventory.new(content, tuning.integer("storage.bench_slots"))
		inv.from_array(e[1])
		bench_boxes[str(e[0])] = inv
	recipes_new.clear()


## The backpack may have another number of slots now (a load, a new game).
func mark_pack() -> void:
	backpack_grew.emit()


## An idea had for good, with its recipes (the gift shelf's, when it is first
## looked at empty).
func have_idea(id: String) -> void:
	ideas_had[id] = true
	for rid: String in content.row("ideas", id)["recipes"]:
		learn_recipe(rid)


## While true, things coming into the pack give no ideas yet (a pick tells
## its find first).
func hold_ideas(on: bool) -> void:
	_hold_ideas = on


func to_dict() -> Dictionary:
	return {
		"recipes": recipes_known.keys(),
		"ideas": ideas_had.keys(),
		"pack_frame": pack_frame,
		"expedition_pack": expedition_pack,
		"kits": kits_set.keys(),
		"boxes": bench_boxes.keys().map(func(k: String) -> Array: return [k, (bench_boxes[k] as Inventory).to_array()]),
	}
