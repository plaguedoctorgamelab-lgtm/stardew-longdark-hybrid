class_name Park
extends RefCounted
## The park that runs while the ranger is away (phase 3): money, visitors,
## facilities and small placed things, upkeep and mess, troll badgers, staff,
## the suggestion box and the Chief's letters.
##
## Everything here is simulated in game minutes, whether or not the ranger can
## see it. A party of visitors is one record moving along the trail network;
## the park view draws it as characters when the ranger is near, so it keeps
## its place, plans, trash and mood whichever way it is shown. The session
## calls advance_to() every frame and on_new_day() at the turn of each day.

signal changed            # something placed, built, dropped or moved: redraw
signal pad_built(pad_id: String)   # the last hammer blow on a facility
signal note(text: String) # a line for the ranger, shown as a message

var tuning: Tuning
var content: ContentDB
var world: WorldData
var clock: GameClock
var money: Money = Money.new()
var net: TrailNet
var visitors: ParkVisitors    # who comes, and each party's day
var office: ParkOffice        # staff, cards, letters, notes, the weekly report
var gift_shelf: Inventory
var _s: WeakRef

# --- state (all saved) ---------------------------------------------------------
var pads: Dictionary = {}       # pad id -> {state: ordered|kit|building|built, done, clean}
var things: Dictionary = {}     # tile -> {id, trash, lit, tipped}
var litter: Dictionary = {}     # tile -> look (0..2)
var orders: Array = []          # {cat, pad}: arrives at 6:00
var shelf_waiting: Array = []   # [item, count] that did not fit on the shelf yet
var rent_mode: String = "ranger"
var badgers: Array = []         # {place, tile, away_until, nap}
var mess_nights: Dictionary = {}
var diggings: Dictionary = {}   # tile -> ground before the badger dug it
var events: Array = []          # today's happenings: {type, place, n}
var week: Dictionary = {}
var met_badger: bool = false
var morning_lines: PackedStringArray = []
var offered: Dictionary = {}     # 0.9.6: pads the Chief has offered (the big summer campground)
var raid_today: Dictionary = {} # place -> true: a badger will raid a picnic there today
# Site Jobs Rework (0.11.3): catalog orders sent to a site wait there in a crate.
var crates: Dictionary = {}     # site id -> Inventory
var deliver_to: String = ""     # "" the station's shelf, or a found site

var rng := RandomNumberGenerator.new()
var _in_morning: bool = false   # what is said now waits for the morning's lines


func _init(session: GameSession) -> void:
	_s = weakref(session)
	tuning = session.tuning
	content = session.content
	world = session.world
	clock = session.clock
	visitors = ParkVisitors.new(session)
	office = ParkOffice.new(session)
	var g: Array = world.meta["gate"]
	net = TrailNet.new(world, tuning, Vector2i(int(g[0]) + 1, int(g[1])))
	gift_shelf = Inventory.new(content, tuning.integer("money.gift_shelf_slots"))
	for r: Dictionary in content.rows("items"):
		if r.get("kind", "") == "gift" or r.has("sell"):
			gift_shelf.only[r["id"]] = true
	_reset_week()


func s() -> GameSession:
	return _s.get_ref()


func today() -> int:
	return clock.absolute_day()


## Visitors' walking speed, in tiles per game minute.
func speed() -> float:
	var per_minute := tuning.num("time.real_seconds_per_step") / tuning.num("time.minutes_per_step")
	return tuning.num("movement.trail_speed_tiles") * per_minute * tuning.num("visitors.speed_share")


func week_day(day: int = -1) -> int:
	if day < 0:
		day = today()
	return posmod(day, tuning.integer("money.week_days")) + 1


# --- starting, saving and loading ---------------------------------------------

func new_game() -> void:
	visitors.new_game()
	office.new_game()
	offered = {}
	_clear_footprints()
	money.reset(tuning.integer("money.start"))
	pads = {}
	things = {}
	litter = {}
	orders = []
	shelf_waiting = []
	crates = {}
	deliver_to = ""
	rent_mode = "ranger"
	badgers = []
	mess_nights = {}
	_undo_diggings()
	events = []
	_reset_week()
	met_badger = false
	morning_lines = []
	raid_today = {}
	gift_shelf.clear()
	_apply_footprints()
	_gate_ground()
	net.mark_dirty()
	visitors.begin_day()
	office._refresh_board()
	_seed_rng()
	visitors._plan_arrivals()
	morning_lines = []
	changed.emit()


## Gate Campground spec: the corner's spur of trail, in new games and on every load.
func _gate_ground() -> void:
	if s().gate_camp != null:
		s().gate_camp.apply_ground()


func _gate(home: String) -> bool:
	return home == GateCamp.PAD


func _reset_week() -> void:
	week = {"visitors": 0, "mood_sum": 0.0, "mood_n": 0, "filthy": {}, "badger_nights": 0, "grumbled": false, "dirty_days": 0, "bath_days": 0, "best_card": ""}


func _seed_rng() -> void:
	rng.seed = hash([s().seed_value, today(), "park"])


static func _v2(v: Variant) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


static func _v2i(v: Variant) -> Vector2i:
	return Vector2i(int(v[0]), int(v[1]))


static func _tkey(t: Vector2i) -> String:
	return "%d,%d" % [t.x, t.y]


static func _tparse(k: String) -> Vector2i:
	var p := k.split(",")
	return Vector2i(int(p[0]), int(p[1]))


func to_dict() -> Dictionary:
	var th := {}
	for t: Vector2i in things:
		th[_tkey(t)] = (things[t] as Dictionary).duplicate()
	var li := {}
	for t: Vector2i in litter:
		li[_tkey(t)] = litter[t]
	var dg := {}
	for t: Vector2i in diggings:
		dg[_tkey(t)] = diggings[t]
	var bd := []
	for b: Dictionary in badgers:
		var c := b.duplicate()
		c["tile"] = [b["tile"].x, b["tile"].y]
		bd.append(c)
	var out := {
		"money": money.to_dict(),
		"pads": pads.duplicate(true),
		"offered": offered.keys(),
		"things": th,
		"litter": li,
		"orders": orders.duplicate(true),
		"shelf_waiting": shelf_waiting.duplicate(true),
		"crates": _crates_to_dict(),
		"deliver_to": deliver_to,
		"rent_mode": rent_mode,
		"badgers": bd,
		"mess_nights": mess_nights.duplicate(),
		"diggings": dg,
		"events": events.duplicate(true),
		"week": week.duplicate(true),
		"met_badger": met_badger,
		"raid_today": raid_today.keys(),
		"gift_shelf": gift_shelf.to_array(),
	}
	out.merge(visitors.to_dict())
	out.merge(office.to_dict())
	return out


## Loads the park.
func from_dict(d: Dictionary) -> void:
	_clear_footprints()
	_undo_diggings()
	money.from_dict(d["money"])
	visitors.from_dict(d)
	office.from_dict(d)
	pads = {}
	offered = {}
	for id: Variant in d["offered"]:
		offered[str(id)] = true
	for id: String in d["pads"]:
		var p: Dictionary = d["pads"][id]
		pads[id] = {"state": str(p["state"]), "done": int(p["done"]), "clean": float(p["clean"])}
	things = {}
	for k: String in d["things"]:
		var th: Dictionary = d["things"][k]
		things[_tparse(k)] = {"id": str(th["id"]), "trash": int(th["trash"]), "lit": int(th["lit"]), "tipped": bool(th["tipped"])}
	litter = {}
	for k: String in d["litter"]:
		# A game from before 0.11.73 may have some on the road to town.
		if (Vector2(_tparse(k)) + Vector2(0.5, 0.5)).distance_to(_gate_mid()) >= tuning.num("upkeep.litter_gate_clear_tiles"):
			litter[_tparse(k)] = int(d["litter"][k])
	orders = (d["orders"] as Array).duplicate(true)
	shelf_waiting = []
	for w: Array in d["shelf_waiting"]:
		shelf_waiting.append([str(w[0]), int(w[1])])
	crates = {}
	for site: String in d["crates"]:
		crate(site).from_array(d["crates"][site])
	deliver_to = str(d["deliver_to"])
	rent_mode = str(d["rent_mode"])
	badgers = []
	for c: Dictionary in d["badgers"]:
		var b := c.duplicate()
		b["tile"] = _v2i(c["tile"])
		badgers.append(b)
	mess_nights = {}
	for k: String in d["mess_nights"]:
		mess_nights[k] = int(d["mess_nights"][k])
	diggings = {}
	for k: String in d["diggings"]:
		var t := _tparse(k)
		diggings[t] = str(d["diggings"][k])
		world.set_ground(t, "dug_earth")
	events = (d["events"] as Array).duplicate(true)
	week = (d["week"] as Dictionary).duplicate(true)
	week["mood_sum"] = float(week["mood_sum"])
	met_badger = bool(d["met_badger"])
	raid_today = {}
	for k: Variant in d["raid_today"]:
		raid_today[str(k)] = true
	gift_shelf.from_array(d["gift_shelf"])
	morning_lines = []
	_apply_footprints()
	_seed_rng()


## Once a save is all in and the land is settled: the visitors' ways are
## worked out again.
func after_load() -> void:
	_gate_ground()
	net.mark_dirty()
	for p: Dictionary in visitors.parties:
		visitors._replan_path(p)
	money.mark_changed()
	changed.emit()


# --- places: the gate and the sites ----------------------------------------------

func sites() -> Array:
	return content.rows("sites")


func place_ids() -> Array:
	var out := ["gate"]
	for r: Dictionary in sites():
		out.append(r["id"])
	return out


## Where a pad is, in words: its own place ("the gate campground") or its site's.
func pad_place(pad_id: String) -> String:
	var r := pad_row(pad_id)
	if str(r.get("place_text", "")) != "":
		return content.text(str(r["place_text"]))
	return place_name(str(r.get("site", "")))


func place_name(place: String) -> String:
	if place == "gate":
		return content.text("place_gate")
	if content.has("sites", place):
		return content.text(content.row("sites", place)["name"])
	return place


## Where a place is, in tiles.
func place_spot(place: String) -> Vector2:
	if place == "gate":
		return Vector2(net.start) + Vector2(0.5, 0.5)
	var r := content.row("sites", place)
	if str(r["structure"]) != "":
		return s().door_front(r["structure"])
	return _v2(r["spot"]) + Vector2(0.5, 0.5)


## The trail tile visitors stand on to visit a place, or (-1, -1).
func place_node(place: String) -> Vector2i:
	if place == "gate":
		return net.nearest(place_spot("gate"), tuning.num("visitors.door_reach_tiles"))
	return net.nearest(place_spot(place), tuning.num("visitors.site_reach_tiles"))


func site_ready(place: String) -> bool:
	if place == "gate":
		return true
	return s().sites.site_ready(place)


func gate_node() -> Vector2i:
	return place_node("gate")


# --- pads and facilities -----------------------------------------------------------

func pad_rows() -> Array:
	return content.rows("pads") + content.rows("spoiler_pads")


func pad_row(id: String) -> Dictionary:
	if content.has("pads", id):
		return content.row("pads", id)
	return content.row("spoiler_pads", id)


func fac_row(pad_id: String) -> Dictionary:
	return content.row("facilities", pad_row(pad_id)["facility"])


## Pads show once their site is ready; the lookout's once its tower is open.
func pad_shown(pad_id: String) -> bool:
	var r := pad_row(pad_id)
	if not site_ready(r["site"]):
		return false
	# 0.10.29 (tracker #145): a pad that belongs to another (the campground's
	# own bathroom) is offered once that one is ordered.
	var after := str(r.get("after", ""))
	if after != "" and pad_state(after) == "" and pad_state(pad_id) == "":
		return false
	if not pad_offered(pad_id):
		return false
	var need := str(fac_row(pad_id).get("needs_open", ""))
	return need == "" or s().structures.is_open(need)


## A facility the Chief offers in its season (the big summer campground) is
## there only once offered; the rest always are.
func pad_offered(pad_id: String) -> bool:
	return not fac_row(pad_id).has("offered_season") or offered.has(pad_id) or pad_state(pad_id) != ""


## A campground is shut in its closed season (the big one in winter).
func fac_closed(pad_id: String) -> bool:
	var f := fac_row(pad_id)
	return f.has("closed_season") and s().clock.season == int(f["closed_season"])


func pad_state(pad_id: String) -> String:
	if bool(pad_row(pad_id).get("built", false)):
		return "built"
	return str((pads.get(pad_id, {}) as Dictionary).get("state", ""))


func built(pad_id: String) -> bool:
	return pad_state(pad_id) == "built"


func pad_rect(pad_id: String) -> Rect2i:
	var r := pad_row(pad_id)
	return Rect2i(_v2i(r["pos"]), _v2i(r["size"]))


func pad_center(pad_id: String) -> Vector2:
	var rc := pad_rect(pad_id)
	return Vector2(rc.position) + Vector2(rc.size) / 2.0


## The trail tile beside a facility that visitors use it from.
func pad_node(pad_id: String) -> Vector2i:
	var r := pad_row(pad_id)
	if str(r["facility"]) == "tower_lookout":
		return place_node(r["site"])
	var rc := pad_rect(pad_id)
	var half := maxf(rc.size.x, rc.size.y) / 2.0
	return net.nearest(pad_center(pad_id), half + tuning.num("visitors.facility_reach_tiles"))


func built_pads(facility: String, place: String = "") -> Array:
	var out := []
	for r: Dictionary in pad_rows():
		if r["facility"] == facility and (place == "" or r["site"] == place) and built(r["id"]):
			out.append(r["id"])
	return out


func _pad_tiles(pad_id: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rc := pad_rect(pad_id)
	for y in range(rc.position.y, rc.end.y):
		for x in range(rc.position.x, rc.end.x):
			out.append(Vector2i(x, y))
	return out


func _footprint(pad_id: String, on: bool) -> void:
	var f := fac_row(pad_id)
	if str(f.get("lays", "")) != "":
		for t in _pad_tiles(pad_id):
			if world.baked_ground_at(t) in ["shallows", "deep_water"]:
				world.set_ground(t, f["lays"] if on else "")
				s().land_changed_at(t)
	elif bool(f.get("solid", false)):
		for t in _pad_tiles(pad_id):
			world.set_blocked(t, on)
		s().sites.reach_changed()


func _apply_footprints() -> void:
	for r: Dictionary in pad_rows():
		if built(r["id"]):
			_footprint(r["id"], true)
	for t: Vector2i in things:
		if bool(_thing_row(things[t]["id"]).get("solid", false)):
			world.set_blocked(t, true)


func _clear_footprints() -> void:
	for r: Dictionary in pad_rows():
		if built(r["id"]):
			_footprint(r["id"], false)
	for t: Vector2i in things:
		world.set_blocked(t, false)


func _undo_diggings() -> void:
	for t: Vector2i in diggings:
		world.set_ground(t, diggings[t])
	diggings = {}


## Takes the next hammer action on a kit at a pad. Returns {ok, done, total, built}.
func build_action(pad_id: String) -> Dictionary:
	var st := pad_state(pad_id)
	if st != "kit" and st != "building":
		return {"ok": false}
	var p: Dictionary = pads[pad_id]
	p["state"] = "building"
	p["done"] = int(p["done"]) + 1
	var total := int(fac_row(pad_id)["actions"])
	var finished := int(p["done"]) >= total
	if finished:
		p["state"] = "built"
		p["clean"] = tuning.num("upkeep.clean_full")
		_footprint(pad_id, true)
		net.mark_dirty()
		pad_built.emit(pad_id)
	changed.emit()
	return {"ok": true, "done": int(p["done"]), "total": total, "built": finished}


func take_down(pad_id: String) -> int:
	if not built(pad_id) or bool(pad_row(pad_id).get("built", false)):
		return 0
	_footprint(pad_id, false)
	pads.erase(pad_id)
	for b: Dictionary in badgers:
		if str(b.get("nap", "")) == pad_id:
			b["nap"] = ""
	var refund := roundi(int(fac_row(pad_id)["price"]) * tuning.num("facilities.refund_share"))
	money.earn(today(), "refund", refund)
	net.mark_dirty()
	changed.emit()
	return refund


func refund_for(pad_id: String) -> int:
	return roundi(int(fac_row(pad_id)["price"]) * tuning.num("facilities.refund_share"))


# --- the catalog ----------------------------------------------------------------------

## What can be ordered now: [{id, cat, pad, label, price, enabled}].
func catalog_options() -> Array:
	var out := ordered_lines()
	if not crate_sites().is_empty():
		out.append({"id": "dest", "label": content.text("ui_catalog_dest", {"place": dest_name(deliver_to)}), "enabled": true})
	var jb: Jobs = s().jobs
	for r: Dictionary in content.rows("catalog"):
		var price := int(r["price"])
		# Some lines wait for a job's reward: benches, picnic tables.
		if str(r.get("unlock", "")) != "" and not jb.unlocks.has(str(r["unlock"]).trim_prefix("catalog_")) and not jb.unlocks.has(str(r["unlock"])):
			continue
		if r["kind"] == "kit":
			for pr: Dictionary in pad_rows():
				if pr["facility"] != r["facility"] or not pad_shown(pr["id"]) or pad_state(pr["id"]) != "":
					continue
				out.append({"id": r["id"] + "@" + str(pr["id"]), "cat": r["id"], "pad": pr["id"], "price": price,
					"label": content.text("ui_catalog_kit_line", {"name": content.text(r["name"]), "place": pad_place(str(pr["id"])), "price": price}),
					"enabled": can_order(str(r["id"]) + "@" + str(pr["id"]))})
		else:
			out.append({"id": r["id"], "cat": r["id"], "pad": "", "price": price,
				"label": content.text("ui_catalog_line", {"name": content.text(r["name"]), "price": price}),
				"enabled": can_order(str(r["id"]))})
	return out


## What's already ordered, shown greyed at the top of the catalog: today's
## orders (here at 6:00) and anything still waiting for room on the shelf.
func ordered_lines() -> Array:
	var out := []
	var n := 0
	for o: Dictionary in orders:
		var r := content.row("catalog", o["cat"])
		var name := content.text(r["name"])
		if str(o.get("pad", "")) != "":
			name = content.text("ui_catalog_kit_for", {"name": name, "place": pad_place(str(o["pad"]))})
		elif str(o.get("site", "")) != "":
			name = content.text("ui_catalog_ordered_to", {"name": name, "place": dest_name(str(o["site"]))})
		out.append({"id": "ordered:%d" % n, "label": content.text("ui_catalog_ordered", {"name": name}), "enabled": false})
		n += 1
	for w: Array in shelf_waiting:
		out.append({"id": "ordered:%d" % n, "label": content.text("ui_catalog_waiting", {"name": content.item_name(str(w[0])), "count": int(w[1])}), "enabled": false})
		n += 1
	return out


## Which site's crate a line would go to, or "" the station (a kit always
## goes to its pad).
func _order_site(option_id: String) -> String:
	return deliver_to if not option_id.contains("@") and s().sites.sites_found.has(deliver_to) else ""


## The carrying a line costs on top when it goes to a site's crate.
func order_fee(option_id: String) -> int:
	return tuning.integer("site_jobs.site_fee") if _order_site(option_id) != "" else 0


## What a line costs, carrying and all.
func order_cost(option_id: String) -> int:
	return int(content.row("catalog", option_id.get_slice("@", 0))["price"]) + order_fee(option_id)


func can_order(option_id: String) -> bool:
	return money.can_afford(order_cost(option_id))


## Orders one catalog line ("id" or "kit_id@pad"). Returns "" or the text id why not.
func order(option_id: String) -> String:
	var parts := option_id.split("@")
	var cat_id := parts[0]
	if not content.has("catalog", cat_id):
		return "msg_cant_afford"
	var r := content.row("catalog", cat_id)
	var pad := parts[1] if parts.size() > 1 else ""
	if r["kind"] == "kit" and (pad == "" or not content.has("facilities", r["facility"]) or (pad_rows().filter(func(x: Dictionary) -> bool: return x["id"] == pad and x["facility"] == r["facility"])).is_empty() or pad_state(pad) != "" or not pad_shown(pad)):
		return "msg_pad_ordered"
	var site := _order_site(option_id)
	if not money.spend(today(), "catalog", order_cost(option_id)):
		return "msg_cant_afford"
	orders.append({"cat": cat_id, "pad": pad, "site": site})
	if pad != "":
		pads[pad] = {"state": "ordered", "done": 0, "clean": tuning.num("upkeep.clean_full")}
	changed.emit()
	return ""


func _deliver() -> void:
	var shelf: Inventory = s().structures.shelves["ranger_station"]
	var got_supply := false
	var waiting := shelf_waiting.duplicate(true)
	shelf_waiting = []
	for o: Dictionary in orders:
		var r := content.row("catalog", o["cat"])
		if r["kind"] == "kit":
			pads[o["pad"]] = {"state": "kit", "done": 0, "clean": tuning.num("upkeep.clean_full")}
			morning_lines.append(content.text("msg_kit_arrived", {"thing": content.text("facility_" + str(r["facility"])).to_lower(), "place": pad_place(str(o["pad"]))}))
			changed.emit()
		elif str(o.get("site", "")) != "":
			# Site Jobs Rework: to the crate by the site's notice post.
			var site := str(o["site"])
			crate(site).add(str(r["item"]), int(r["count"]))
			var line := content.text("msg_crate_arrived", {"place": dest_name(site)})
			if not morning_lines.has(line):
				morning_lines.append(line)
		else:
			waiting.append([r["item"], int(r["count"])])
	orders = []
	for w: Array in waiting:
		var left := shelf.add(str(w[0]), int(w[1]))
		if left < int(w[1]):
			got_supply = true
		if left > 0:
			shelf_waiting.append([w[0], left])
	if got_supply:
		shelf.to_front(waiting.map(func(w: Array) -> String: return str(w[0])))   # new things first (#260)
		morning_lines.append(content.text("msg_order_arrived"))


# --- small placed things ------------------------------------------------------------

func _thing_row(id: String) -> Dictionary:
	return content.row("placeables", id)


func thing_for_item(item: String) -> String:
	for r: Dictionary in content.rows("placeables"):
		if r["item"] == item:
			return r["id"]
	return ""


## "" if a small thing can go on tile t, or the text id saying why not.
func place_problem(t: Vector2i) -> String:
	if not world.in_bounds(t) or world.is_solid(t) or things.has(t) or litter.has(t):
		return "msg_place_bad_spot"
	if world.object_at(t) != "" and not s().land.cleared.has(t) and not s().land.chopped.has(t):
		return "msg_place_bad_spot"
	if s().signs.placed.has(t) or diggings.has(t):
		return "msg_place_bad_spot"
	var g := world.ground_at(t)
	if g in ["trail", "boards", "shallows", "deep_water", "rock", "dug_earth"]:
		return "msg_place_bad_spot"
	for r: Dictionary in pad_rows():
		if pad_rect(r["id"]).grow(0).has_point(t) and pad_shown(r["id"]):
			return "msg_place_bad_spot"
	if not s().map.is_revealed(t):
		return "msg_place_thing_unseen"
	if not _near_trail(t, tuning.integer("placement.trail_distance_tiles")):
		return "msg_place_thing_far"
	return ""


func _near_trail(t: Vector2i, r: int) -> bool:
	var grounds: Array = tuning.value("visitors.walk_grounds")
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if grounds.has(world.ground_at(t + Vector2i(dx, dy))):
				return true
	return false


func put_thing(t: Vector2i, id: String) -> bool:
	if place_problem(t) != "":
		return false
	things[t] = {"id": id, "trash": 0, "lit": 0, "tipped": false}
	if bool(_thing_row(id).get("solid", false)):
		world.set_blocked(t, true)
	changed.emit()
	return true


func pick_up_thing(t: Vector2i) -> String:
	if not things.has(t):
		return ""
	var id: String = things[t]["id"]
	things.erase(t)
	world.set_blocked(t, false)
	for st: Dictionary in office.staff:
		(st["assigned"] as Array).erase("can:" + _tkey(t))
	changed.emit()
	return id


func things_with(effect: String) -> Array:
	var out := []
	for t: Vector2i in things:
		if _thing_row(things[t]["id"])["effect"] == effect:
			out.append(t)
	return out


func fire_ring_lit_near(p: Vector2, r: float) -> bool:
	for t: Vector2i in things_with("fire"):
		if int(things[t]["lit"]) > 0 and (Vector2(t) + Vector2(0.5, 0.5)).distance_to(p) <= r:
			return true
	return false


# --- mess ---------------------------------------------------------------------------

func _in_area(place: String, p: Vector2) -> bool:
	return place_spot(place).distance_to(p) <= tuning.num("upkeep.mess_area_tiles")


## Which place a tile belongs to, for mess and badgers: the nearest within its area.
func place_of(p: Vector2) -> String:
	var best := ""
	var best_d := tuning.num("upkeep.mess_area_tiles")
	for place: String in place_ids():
		if place != "gate" and not site_ready(place):
			continue
		var d := place_spot(place).distance_to(p)
		if d <= best_d:
			best_d = d
			best = place
	return best


func bath_state(pad_id: String) -> String:
	var c := float((pads.get(pad_id, {}) as Dictionary).get("clean", tuning.num("upkeep.clean_full")))
	if c < tuning.num("upkeep.filthy_below"):
		return "filthy"
	if c < tuning.num("upkeep.grubby_below"):
		return "grubby"
	if c >= tuning.num("upkeep.spotless_from"):
		return "spotless"
	return "clean"


## How messy a place is, from 0 to 1: litter about, grubby or filthy
## bathrooms, and full or tipped trash cans.
func mess(place: String) -> float:
	var m := 0.0
	for t: Vector2i in litter:
		if place_of(Vector2(t)) == place:
			m += tuning.num("upkeep.mess_per_litter")
	for pad: String in built_pads("bathroom", place):
		var st := bath_state(pad)
		if st == "filthy":
			m += tuning.num("upkeep.mess_filthy")
		elif st == "grubby":
			m += tuning.num("upkeep.mess_grubby")
	for t: Vector2i in things_with("trash"):
		if place_of(Vector2(t)) == place and (int(things[t]["trash"]) >= tuning.integer("upkeep.can_capacity") or bool(things[t]["tipped"])):
			m += tuning.num("upkeep.mess_full_can")
	return clampf(m, 0.0, 1.0)


func messy(place: String) -> bool:
	return mess(place) >= tuning.num("upkeep.messy_at")


# --- appeal, reach and arrivals ----------------------------------------------------

# --- parties ----------------------------------------------------------------------------

# --- the simulation ------------------------------------------------------------------


## Scatters litter round a point, for a job that asks it picked up.
func scatter_litter(at: Vector2, n: int, r: float, seed_value: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_value
	var put := 0
	for attempt in n * tuning.integer("upkeep.litter_tries"):
		if put >= n:
			break
		var c := Vector2i(at + Vector2(g.randf_range(-r, r), g.randf_range(-r, r)))
		if litter.has(c) or things.has(c) or world.is_solid(c) or Vector2(c).distance_to(at) > r or not litter_reachable(c):
			continue
		if world.ground_at(c) in ["shallows", "deep_water", "rock"]:
			continue
		litter[c] = g.randi() % tuning.integer("upkeep.litter_looks")
		put += 1
	changed.emit()


## Whether a tile is too near a building's door for litter: X there opens
## the door, so the litter could never be picked up (tracker #78).
func near_door(t: Vector2i) -> bool:
	var g: GameSession = _s.get_ref() if _s != null else null
	var r := tuning.num("upkeep.litter_door_clear_tiles")
	for st: Dictionary in world.meta.get("structures", []):
		var door := Vector2(float(st["door"][0]) + 0.5, float(st["door"][1]) + 1.0)
		if (Vector2(t) + Vector2(0.5, 0.5)).distance_to(door) <= r:
			return true
		if g != null:
			var side := g.side_door_tile(str(st["id"]))
			if side.x >= 0 and (Vector2(t) + Vector2(0.5, 0.5)).distance_to(Vector2(float(side.x) + 0.5, float(side.y) + 1.0)) <= r:
				return true
	return false


## Whether litter may lie on a tile: clear of the doors, and of the road to
## town, where reaching for it walks the ranger out of the park (tracker #221).
func litter_reachable(t: Vector2i) -> bool:
	return not near_door(t) and (Vector2(t) + Vector2(0.5, 0.5)).distance_to(_gate_mid()) >= tuning.num("upkeep.litter_gate_clear_tiles")


func _gate_mid() -> Vector2:
	var g: Array = world.meta["gate"]
	return Vector2(float(g[0]) + 0.5, float(g[1]) + 0.5)


## Litter lying within r tiles of a point.
func litter_near(at: Vector2, r: float) -> int:
	var n := 0
	for t: Vector2i in litter:
		if Vector2(t).distance_to(at) <= r:
			n += 1
	return n


## The litter within r tiles of a point is picked up.
func pick_up_round(at: Vector2, r: float) -> void:
	for t: Vector2i in litter.keys():
		if Vector2(t).distance_to(at) <= r:
			litter.erase(t)
			_check_clean(place_of(Vector2(t)))


## Whether the cans at a place are full enough to want emptying: any can at
## or above the share of its capacity (anything in it, when no share is given), or tipped.
func cans_need_emptying(place: String, share: float = 0.0) -> bool:
	for t: Vector2i in things_with("trash"):
		if place_of(Vector2(t)) != place:
			continue
		var full := float(things[t]["trash"])
		if bool(things[t]["tipped"]) or (full > 0.0 and full >= share * tuning.num("upkeep.can_capacity")):
			return true
	return false


func _drop_litter_near(t: Vector2i) -> bool:
	var near := tuning.integer("upkeep.litter_drop_tiles")
	# What is dropped by the gate blows a little way in.
	var clear := tuning.num("upkeep.litter_gate_clear_tiles") + near
	if (Vector2(t) + Vector2(0.5, 0.5)).distance_to(_gate_mid()) < clear:
		t = Vector2i(ceili(_gate_mid().x + clear), t.y)
	for attempt in tuning.integer("upkeep.litter_tries"):
		var c := t + Vector2i(rng.randi_range(-near, near), rng.randi_range(-near, near))
		if litter.has(c) or things.has(c) or world.is_solid(c) or not litter_reachable(c):
			continue
		if world.ground_at(c) in ["shallows", "deep_water", "rock"]:
			continue
		litter[c] = rng.randi() % tuning.integer("upkeep.litter_looks")
		changed.emit()
		return true
	return false


# --- the turn of the day ------------------------------------------------------------

## Called first thing on a new day, before the weather moves on: finishes
## yesterday out of sight (the clock has already moved on) and runs the night.
func on_new_day() -> void:
	var day := visitors.sim_day
	if day < today():
		visitors.finish_day()
		_night(day)


## Called once the new day's weather is in: the morning's work and arrivals.
func start_day() -> void:
	visitors.begin_day()
	_seed_rng()
	_in_morning = true
	_morning()
	_in_morning = false


func _night(day: int) -> void:
	visitors.night(day)
	_night_upkeep(day)
	_night_badgers()
	office._write_cards(day)
	events = []
	raid_today = {}
	for t: Vector2i in things_with("fire"):
		things[t]["lit"] = 0
	money.trim(day, tuning.integer("money.ledger_keep_days"))


func _night_upkeep(_day: int) -> void:
	var baths := built_pads("bathroom")
	if not baths.is_empty():
		week["bath_days"] = int(week["bath_days"]) + 1
	var any_dirty := false
	for pad: String in baths:
		var st := bath_state(pad)
		if st == "filthy":
			week["filthy"][pad] = int((week["filthy"] as Dictionary).get(pad, 0)) + 1
		else:
			(week["filthy"] as Dictionary).erase(pad)
		if st == "filthy" or st == "grubby":
			any_dirty = true
	if any_dirty:
		week["dirty_days"] = int(week["dirty_days"]) + 1


func _night_badgers() -> void:
	var active := false
	for b: Dictionary in badgers:
		if int(b["away_until"]) <= today():
			active = true
	if active:
		week["badger_nights"] = int(week["badger_nights"]) + 1
	for place: String in place_ids():
		if place != "gate" and not site_ready(place):
			continue
		if messy(place):
			mess_nights[place] = int(mess_nights.get(place, 0)) + 1
		else:
			mess_nights.erase(place)
			_badger_leaves(place)
	for place: String in mess_nights:
		if int(mess_nights[place]) < tuning.integer("badgers.mess_nights"):
			continue
		if badger_at(place) >= 0 or badgers.size() >= tuning.integer("badgers.most"):
			continue
		if rng.randf() < tuning.num("badgers.chance"):
			send_badger(place)


func badger_at(place: String) -> int:
	for i in badgers.size():
		if badgers[i]["place"] == place:
			return i
	return -1


func send_badger(place: String) -> bool:
	if badger_at(place) >= 0 or badgers.size() >= tuning.integer("badgers.most"):
		return false
	var c := place_spot(place)
	var spot := Vector2i(-1, -1)
	var near := tuning.integer("badgers.roam_tiles")
	for attempt in tuning.integer("badgers.spot_tries"):
		var t := Vector2i(floori(c.x) + rng.randi_range(-near, near), floori(c.y) + rng.randi_range(-near, near))
		if not world.is_solid(t) and world.ground_at(t) in ["grass", "tall_grass", "forest_floor", "trail"] and not things.has(t):
			spot = t
			break
	if spot.x < 0:
		return false
	badgers.append({"place": place, "tile": spot, "away_until": -1, "nap": ""})
	changed.emit()
	return true


func _badger_leaves(place: String) -> void:
	var i := badger_at(place)
	if i >= 0:
		badgers.remove_at(i)
		changed.emit()


func _badger_napping(pad: String) -> bool:
	for b: Dictionary in badgers:
		if str(b.get("nap", "")) == pad and int(b["away_until"]) <= today():
			return true
	return false


## Each badger at home gets up to one bit of mischief a day.
func _badger_mischief() -> void:
	for b: Dictionary in badgers:
		if int(b["away_until"]) > today():
			continue
		b["nap"] = ""
		var place: String = b["place"]
		# Phase 5b: a deal with the badgers keeps the peace there.
		if s().creatures.badger_peace(place):
			continue
		var options := []
		var cans := things_with("trash").filter(func(t: Vector2i) -> bool: return place_of(Vector2(t)) == place and int(things[t]["trash"]) > 0 and not bool(things[t]["tipped"]))
		if not cans.is_empty():
			options.append("tip_can")
		var baths := built_pads("bathroom", place)
		if not baths.is_empty():
			options.append("nap_bathroom")
		if not built_pads("picnic_area", place).is_empty():
			options.append("raid_picnic")
		var dig := _dig_spot(place)
		if dig.x >= 0:
			options.append("dig_trail")
		if options.is_empty():
			continue
		var total := 0.0
		for o: String in options:
			total += float(content.row("badger_mischief", o)["weight"])
		var pick := rng.randf() * total
		var what: String = options[-1]
		for o: String in options:
			pick -= float(content.row("badger_mischief", o)["weight"])
			if pick <= 0.0:
				what = o
				break
		do_mischief(b, what)


func do_mischief(b: Dictionary, what: String) -> bool:
	var place: String = b["place"]
	var row := content.row("badger_mischief", what)
	match what:
		"tip_can":
			var cans := things_with("trash").filter(func(t: Vector2i) -> bool: return place_of(Vector2(t)) == place and not bool(things[t]["tipped"]))
			if cans.is_empty():
				return false
			var t: Vector2i = cans[0]
			things[t]["trash"] = 0
			things[t]["tipped"] = true
			for i in int(row["litter"]):
				_drop_litter_near(t)
		"nap_bathroom":
			var baths := built_pads("bathroom", place)
			if baths.is_empty():
				return false
			b["nap"] = baths[0]
		"raid_picnic":
			if built_pads("picnic_area", place).is_empty():
				return false
			raid_today[place] = true
		"dig_trail":
			var t := _dig_spot(place)
			if t.x < 0:
				return false
			diggings[t] = world.ground_at(t) if world.baked_ground_at(t) != world.ground_at(t) else ""
			world.set_ground(t, "dug_earth")
			net.mark_dirty()
			s().land_changed_at(t)
	events.append({"type": "badger", "place": place})
	s().creatures.on_mischief(place)
	changed.emit()
	return true


func _dig_spot(place: String) -> Vector2i:
	var n := place_node(place)
	if n.x < 0:
		return n
	var near := tuning.integer("badgers.roam_tiles")
	for attempt in tuning.integer("badgers.dig_tries"):
		var t := n + Vector2i(rng.randi_range(-near, near), rng.randi_range(-near, near))
		if world.ground_at(t) == "trail" and not world.is_solid(t) and not s().signs.placed.has(t) and not diggings.has(t):
			return t
	return Vector2i(-1, -1)


## Fills in a badger's hole: the trail is as it was.
func fill_digging(t: Vector2i) -> bool:
	if not diggings.has(t):
		return false
	var was: String = diggings[t]
	diggings.erase(t)
	world.set_ground(t, was)
	net.mark_dirty()
	s().land_changed_at(t)
	changed.emit()
	return true


func badger_near(p: Vector2, r: float) -> int:
	for i in badgers.size():
		var b: Dictionary = badgers[i]
		if int(b["away_until"]) > today():
			continue
		var bp := Vector2(b["tile"]) + Vector2(0.5, 0.5)
		if str(b.get("nap", "")) != "":
			bp = pad_center(b["nap"])
		if bp.distance_to(p) <= r:
			return i
	return -1


func shoo(i: int) -> void:
	var b: Dictionary = badgers[i]
	b["away_until"] = today() + 1
	b["nap"] = ""
	changed.emit()


## Clearing up a place sends its badger off for good.
func _check_clean(place: String) -> void:
	if place != "" and not messy(place):
		_badger_leaves(place)
		mess_nights.erase(place)


func clean_bathroom(pad: String) -> void:
	pads[pad]["clean"] = tuning.num("upkeep.clean_full")
	_check_clean(pad_row(pad)["site"])
	changed.emit()


func empty_can(t: Vector2i) -> void:
	things[t]["trash"] = 0
	things[t]["tipped"] = false
	_check_clean(place_of(Vector2(t)))
	changed.emit()


## Picks up one piece of litter. Returns the lost belonging found in it, or "".
func pick_litter(t: Vector2i) -> String:
	if not litter.has(t):
		return ""
	litter.erase(t)
	var found := ""
	if rng.randf() < tuning.num("upkeep.belonging_chance"):
		found = content.text("belonging_%d" % (rng.randi_range(1, tuning.integer("upkeep.belongings"))))
		office.add_note(content.text("note_belonging", {"thing": found}), "found")
	_check_clean(place_of(Vector2(t)))
	changed.emit()
	return found


# --- the morning ------------------------------------------------------------------

func _morning() -> void:
	morning_lines = []
	_deliver()
	var wd := week_day()
	if wd == tuning.integer("money.week_days"):
		money.earn(today(), "budget", tuning.integer("money.weekly_budget"))
		morning_lines.append(content.text("msg_budget", {"n": tuning.integer("money.weekly_budget")}))
		office._pay_wages()
		office._weekly_report()
		office._refresh_board()
	_offer_in_season()
	office._check_praise()
	office._check_grumbles()
	office._staff_work()
	_badger_mischief()
	visitors.plan_day()
	if not office.unread_cards().is_empty():
		morning_lines.append(content.text("msg_cards_waiting"))
	changed.emit()


# --- the box, the board and the Chief ----------------------------------------------

## On the 1st of its season, every year until it's built, the Chief offers a
## seasonal facility (0.9.6: the Gate Meadow Campground in summer).
func _offer_in_season() -> void:
	var c := s().clock
	if c.day != 1:
		return
	for r: Dictionary in pad_rows():
		var f: Dictionary = content.row("facilities", r["facility"])
		if f.has("offered_season") and int(f["offered_season"]) == c.season and not offered.has(str(r["id"])) and pad_state(str(r["id"])) == "":
			offered[str(r["id"])] = true
			office._send_letter(content.text("chief_offer_" + str(r["facility"])))


# --- what the ranger reads -----------------------------------------------------------

# --- Site Jobs Rework (0.11.3): supplies sent to a site -----------------------------

## A site's supply crate, made empty the first time it's asked for.
func crate(site: String) -> Inventory:
	if not crates.has(site):
		crates[site] = Inventory.new(content, tuning.integer("site_jobs.crate_slots"))
	return crates[site]


func _crates_to_dict() -> Dictionary:
	var out := {}
	for site: String in crates:
		if not (crates[site] as Inventory).is_empty():
			out[site] = (crates[site] as Inventory).to_array()
	return out


## The sites an order can go to: every site found, in the table's order.
func crate_sites() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in content.rows("sites"):
		if s().sites.sites_found.has(str(r["id"])):
			out.append(str(r["id"]))
	return out


func dest_name(site: String) -> String:
	if site == "" or not content.has("sites", site):
		return content.text("ui_place_station")
	return content.text(str(content.row("sites", site)["name"]))


## The list of places an order can go: the station first.
func dest_options() -> Array:
	var out := [{"id": "station", "label": dest_name(""), "enabled": true}]
	for site: String in crate_sites():
		out.append({"id": site, "label": dest_name(site), "enabled": true})
	return out


## Where a site's crate stands: the open tile nearest its notice post.
func crate_pos(site: String) -> Vector2:
	var g := s()
	var base := g.sites.site_pos(site)
	var pts: Dictionary = g.world.meta.get("trail_job_points", {})
	if pts.has("notice_" + site):
		var v: Array = pts["notice_" + site]
		base = Vector2(float(v[0]) + 0.5, float(v[1]) + 0.5)
	var bt := Vector2i(floori(base.x), floori(base.y))
	for r in range(1, tuning.integer("sites.crate_reach_tiles") + 1):
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, -1)]:
			var t := bt + d * r
			if not g.world.is_solid(t) and not g.vehicles.is_water(t):
				return Vector2(t) + Vector2(0.5, 0.5)
	return base


## The crates (not empty) within reach of a point: {site: Inventory}.
func crates_near(p: Vector2, reach: float) -> Dictionary:
	var out := {}
	for site: String in crates:
		if not (crates[site] as Inventory).is_empty() and crate_pos(site).distance_to(p) <= reach:
			out[site] = crates[site]
	return out


## Something placed, built, dropped or moved: the park view redraws.
func mark_changed() -> void:
	changed.emit()


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## A line to be told when the ranger next wakes.
func add_morning_line(line: String) -> void:
	morning_lines.append(line)


## The lines waiting for the morning, taken (they are told once).
func take_morning_lines() -> PackedStringArray:
	var out := morning_lines
	morning_lines = []
	return out


## Something happened in the park today (for the Gazette and the guests).
func add_event(e: Dictionary) -> void:
	events.append(e)


## A line for the ranger, shown as a message.
func say(text: String) -> void:
	note.emit(text)


## One of this week's counts, for the Chief's report.
func set_week(key: String, value: Variant) -> void:
	week[key] = value


## The ranger has met a troll badger.
func badger_met() -> void:
	met_badger = true


## Firewood on a fire ring: it burns that much longer.
func feed_fire_ring(t: Vector2i, minutes: int) -> void:
	things[t]["lit"] = int(things[t]["lit"]) + minutes


## The rent sign flips: the ranger runs the campground, or it is let.
func toggle_rent_mode() -> void:
	rent_mode = "ranger" if rent_mode == "rent" else "rent"


## Where catalog orders are sent: "" the station's shelf, or a found site.
func set_deliver_to(where: String) -> void:
	deliver_to = where
