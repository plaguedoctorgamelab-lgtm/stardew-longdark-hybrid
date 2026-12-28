class_name JobTemplates
extends RefCounted
## Where the template jobs and favors fit in the park and the town now, and a
## visitor's card as one (split from jobs.gd, M3 piece 1). A part of the Jobs
## owner: session.jobs.templates. It keeps nothing.

var _s: WeakRef
var g: GameSession:
	get:
		return _s.get_ref() as GameSession
var j: Jobs:
	get:
		return g.jobs


func _init(session: GameSession) -> void:
	_s = weakref(session)


func _t(id: String, args: Dictionary = {}) -> String:
	return g.content.text(id, args)


## Where a template fits in the park now: a list of blanks, one per place.
func candidates(tid: String) -> Array:
	var r: Dictionary = j._tpl[tid]
	var out := []
	var check_id := str(r["check"])
	var open_places: Array = ["gate"]
	for id: String in g.sites.open_in_reach():
		open_places.append(id)
	match check_id:
		"bath_grubby":
			for pad: String in g.park.built_pads("bathroom"):
				if g.park.bath_state(pad) in ["grubby", "filthy"]:
					var pl := str(g.park.pad_row(pad).get("place", g.park.place_of(g.park.pad_center(pad))))
					out.append(_blanks(pl, {"pad": pad}))
		"cans_full":
			for pl: String in open_places:
				if g.park.cans_need_emptying(pl, g.tuning.num("jobs.cans_full_share")):
					out.append(_blanks(pl, {}))
		"litter_near":
			for pl: String in open_places:
				var n := g.park.litter_near(g.park.place_spot(pl), g.tuning.num("jobs.litter_near_tiles"))
				if n >= g.tuning.integer("jobs.litter_template_min"):
					out.append(_blanks(pl, {"count": n}))
		"few_cans":
			for pl: String in open_places:
				if pl == "gate":
					continue
				var cans := 0
				for t: Vector2i in g.park.things:
					if str(g.park.things[t]["id"]) == "trash_can" and g.park.place_of(Vector2(t)) == pl:
						cans += 1
				if cans < 2 and g.park.visitors.visits_week(pl) > 0:
					out.append(_blanks(pl, {"count": 2 - cans}))
		"no_bench":
			for pl: String in open_places:
				if pl == "gate":
					continue
				var has := false
				for t: Vector2i in g.park.things:
					if str(g.park.things[t]["id"]) == "bench" and g.park.place_of(Vector2(t)) == pl:
						has = true
				if not has:
					out.append(_blanks(pl, {}))
		"gate_wood_low":
			if g.gate_camp.built() and g.gate_camp.wood <= g.tuning.integer("gate_camp.wood_low"):
				out.append(_blanks("gate", {}))
		"gate_ash":
			if g.gate_camp.built() and g.gate_camp.ash:
				out.append(_blanks("gate", {}))
		"low_firewood":
			for b in j._open_buildings():
				if g.structures.chests.has(b) and (g.structures.chests[b] as Inventory).count("firewood") < g.tuning.integer("jobs.restock_below"):
					var bl := _blanks("", {"structure": b, "building": _t(g.content.row("structures", b)["name"])})
					bl["_at"] = b
					out.append(bl)
		"badger_at":
			for b: Dictionary in g.park.badgers:
				if int(b["away_until"]) <= g.clock.absolute_day():
					out.append(_blanks(str(b["place"]), {}))
		"diggings":
			var seen := {}
			for t: Vector2i in g.park.diggings:
				var pl := g.park.place_of(Vector2(t))
				if pl != "" and not seen.has(pl):
					seen[pl] = true
					out.append(_blanks(pl, {}))
		"name_sign_gone":
			for id: String in g.sites.open_in_reach():
				if not g.sites.site_signed(id):
					out.append(_blanks(id, {}))
		"tree_down", "junction_no_pointer":
			pass   # needs storms that drop trees, and named junctions: not yet in the game
		# Townsfolk Favors (Phase 4, 4a step 7): one per person someone met.
		"forage_wish", "hot_dish":
			var season := g.clock.season_name()
			for id: String in _met_people():
				for it: String in _likes(id):
					if not g.content.has("items", it):
						continue
					var ok := false
					if check_id == "forage_wish":
						ok = g.content.has("forage", it) and (g.content.row("forage", it)["seasons"] as Array).has(season) and str(g.content.row("items", it)["kind"]) != "magic"
					else:
						ok = str(g.content.row("items", it)["kind"]) == "food" and g.content.has("recipes", it)
					if ok:
						out.append(_person_blanks(id, {"item": it, "item_name": g.content.item_name(it).to_lower(), "count": g.tuning.integer("jobs.wish_count")}))
						break
		"parcel":
			for id: String in _met_people():
				if not g.town.marked(id, "mayor"):
					out.append(_person_blanks(id, {}))
		"lost_thing":
			var things := ["lost_mitten", "lost_keys", "lost_locket", "lost_glasses"]
			for id: String in _met_people():
				# Someone who just had a lost thing found doesn't lose another
				# for a season (tracker #65: Marge's keys again).
				var prev := "tpl:%s:%s" % [tid, id]
				if j.known.has(prev) and bool(j.known[prev].get("finished", false)) and g.clock.absolute_day() - int(j.known[prev]["fin_day"]) < g.clock.days_per_season():
					continue
				# Tracker #168: two people never lose the same kind of thing
				# at once, so two sets of keys can't be mixed up.
				var start := absi(hash(id)) % things.size()
				var it := ""
				for n in things.size():
					var cand: String = things[(start + n) % things.size()]
					if not g.favors.thing_out(cand, "tpl:%s:%s" % [tid, id]):
						it = cand
						break
				if it == "":
					continue
				out.append(_person_blanks(id, {"item": it, "item_name": g.content.item_name(it).to_lower(), "at": "trail"}))
		"shop_hand":
			for pl: Dictionary in g.content.rows("town_places"):
				var keepers := g.shops.keepers_of(str(pl["id"]))
				var keeper := str(keepers[0]) if not keepers.is_empty() else ""
				if str(pl["kind"]) == "shop" and keeper != "" and g.town.met.has(keeper) and g.shops.has_room(str(pl["id"])):
					var b := _person_blanks(keeper, {"place": str(pl["id"]), "shop_name": str(pl["name"])})
					b["_at"] = str(pl["id"])
					out.append(b)
	return out


func _met_people() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in g.content.rows("townsfolk"):
		if g.town.met.has(str(r["id"])):
			out.append(str(r["id"]))
	return out


## The things a person loves and likes, plain items only.
func _likes(person: String) -> Array[String]:
	var out: Array[String] = []
	var c := g.content
	if not c.has("gift_tastes", person):
		return out
	var r := c.row("gift_tastes", person)
	for it: String in (r.get("love", []) as Array) + (r.get("like", []) as Array):
		if not it.begins_with("group:"):
			out.append(it)
	return out


func _person_blanks(person: String, extra: Dictionary) -> Dictionary:
	var b := {"person": person, "person_name": g.shops.first_name(person), "_giver": str(g.content.row("townsfolk", person)["name"]), "_at": person}
	b.merge(extra, true)
	return b


func _blanks(place: String, extra: Dictionary) -> Dictionary:
	var b := {"site": g.park.place_name(place) if place != "" else "", "site_id": place, "_at": place}
	b.merge(extra, true)
	return b


## A suggestion card that asks for something: its template, filled. {} if
## the card's ask has none.
func card_template(card: Dictionary) -> Dictionary:
	var ev := str(card.get("event", ""))
	var map := {"want_bench": "v_bench", "want_picnic": "v_picnic", "bathroom_filthy": "v_bathroom", "lost_home": "v_sign", "no_trash_can": "v_cans"}
	if not map.has(ev) or not j._tpl.has(map[ev]):
		return {}
	var place := str(card.get("place", "gate"))
	var b := _blanks(place, {"card": str(card["text"])})
	if map[ev] == "v_bathroom":
		var pads := g.park.built_pads("bathroom", place)
		if pads.is_empty():
			return {}
		b["pad"] = pads[0]
	if map[ev] == "v_cans":
		b["count"] = 2
	b["_at"] = place + ":" + str(card.get("day", 0))
	b["_giver"] = _t("jt_giver_card", {"who": str(card.get("who", _t("jt_giver_visitors")))})
	return {"tid": map[ev], "blanks": b}
