class_name JobSteps
extends RefCounted
## Whether a job's step is done, and what the steps still to do will need
## (split from jobs.gd, M3 piece 1). A part of the Jobs owner:
## session.jobs.step_checks. Worked out from the world; it keeps nothing.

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


## A step as it stands: {done, n, total}. n and total are given for steps
## with a count (0 and 0 otherwise).
func check(key: String, i: int) -> Dictionary:
	var st: Dictionary = j.known[key]
	var d := j.def(key)
	var stp: Dictionary = d["steps"][i]
	var kind := str(stp["kind"])
	if (st["steps_done"] as Dictionary).has(str(i)):
		return {"done": true, "n": 0, "total": 0}
	# Phase 5b: a creature job's steps go in order, and read the creatures.
	if Creatures.STEP_KINDS.has(kind):
		var cr := g.creatures.step_check(stp)
		cr["done"] = bool(cr["done"]) and j._earlier_done(key, i)
		return cr
	match kind:
		"pack":
			var need := needs(key)
			for it: String in need:
				if g.crafting.have(it) < int(need[it]):
					return {"done": _others_done(key, i), "n": 0, "total": 0}
			return {"done": true, "n": 0, "total": 0}
		"go_to":
			return _check_go_to(key, i, stp)
		"find":
			if stp.has("site"):
				return {"done": g.sites.sites_found.has(stp["site"]), "n": 0, "total": 0}
			return {"done": j.seen_landmarks.has(stp["landmark"]), "n": 0, "total": 0}
		"map":
			var lm := str(stp.get("landmark", ""))
			if stp.has("site"):
				lm = str(g.content.row("sites", stp["site"])["landmark"])
			return {"done": g.map.is_landmark_mapped(lm), "n": 0, "total": 0}
		"read":
			return {"done": g.notes_read.has(stp["note"]), "n": 0, "total": 0}
		"talk_to":
			return {"done": int(st["counts"].get(str(i), 0)) > 0, "n": 0, "total": 0}
		"clear":
			return _check_clear(stp)
		"dig":
			return _check_dig(stp)
		"join_trail":
			return {"done": joined(key, stp), "n": 0, "total": 0}
		"repair":
			if stp.has("spot"):
				# Site Jobs Rework: the railcar's step counts the pieces at hand.
				var sr := j.spot_row(str(stp["spot"]))
				if bool(sr.get("count_needs", false)) and not j.spots_done.has(stp["spot"]):
					var have := 0
					var need: Dictionary = sr.get("needs", {})
					for it: String in need:
						if g.sites.owned_anywhere(it) >= int(need[it]):
							have += 1
					return {"done": false, "n": have, "total": need.size()}
				return {"done": j.spots_done.has(stp["spot"]), "n": 0, "total": 0}
			var sid := str(stp["structure"])
			var parts := g.content.row("structures", sid)["repair_steps"] as Array
			var done := 0
			for rs: Dictionary in parts:
				if g.structures.step_done(sid, rs["id"]):
					done += 1
			return {"done": g.structures.is_open(sid), "n": done, "total": parts.size()}
		"watch":
			# M3 piece 4: a shift on watch, in one sitting.
			var done := g.sites.site_step_done(str(stp["site"]), "settle")
			return {"done": done, "n": g.regions.watch_looks(str(stp["structure"])), "total": g.tuning.integer("skull_lake_south.watch_looks")}
		"follow":
			# M3 piece 5: the lights followed to the end, a night at a time.
			var nights := g.far.fact("hummock_nights")
			return {"done": nights >= g.regions.light_nights(), "n": nights, "total": g.regions.light_nights()}
		"furnish":
			# M3 piece 3: pieces of the ranger's own put in a shelter.
			var pieces := (g.shelter_homes[str(stp["structure"])].placed as Array).size()
			return {"done": pieces >= int(stp["n"]), "n": mini(pieces, int(stp["n"])), "total": int(stp["n"])}
		"sign":
			return _check_sign(key, stp)
		"place":
			var have := _count_placed(key, stp) - int(st["base"].get(str(i), 0))
			var want := int(stp["n"])
			return {"done": have >= want, "n": clampi(have, 0, want), "total": want if want > 1 else 0}
		"deliver":
			if stp.has("spot"):
				return {"done": j.spots_done.has(stp["spot"]), "n": 0, "total": 0}
			return _check_deliver(stp)
		"clean":
			if stp.has("spots"):
				var n := 0
				for sp: String in stp["spots"]:
					if j.spots_done.has(sp):
						n += 1
				var tot := (stp["spots"] as Array).size()
				return {"done": n >= tot, "n": n, "total": tot if tot > 1 else 0}
			return _check_clean(key, i, stp)
		"empty":
			return {"done": int(st["counts"].get(str(i), 0)) > 0 and not g.park.cans_need_emptying(str(stp["place"])), "n": 0, "total": 0}
		# Gate Campground: the woodpile filled, the ash cleared.
		"stock_woodpile":
			var most := g.tuning.integer("gate_camp.wood_most")
			return {"done": g.gate_camp.wood >= most, "n": g.gate_camp.wood, "total": most}
		"clear_ash":
			return {"done": not g.gate_camp.ash, "n": 0, "total": 0}
		"pick_up":
			var n := int(st["counts"].get(str(i), 0))
			var want := int(stp["n"])
			return {"done": n >= want, "n": mini(n, want), "total": want if want > 1 else 0}
		"shoo":
			return {"done": int(st["counts"].get(str(i), 0)) > 0 or g.park.badger_at(str(stp["place"])) < 0, "n": 0, "total": 0}
		"survey":
			return {"done": int(st["counts"].get(str(i), 0)) > 0, "n": 0, "total": 0}
		"light":
			# Hollowpine Halt: one building's stove.
			if stp.has("structure"):
				return {"done": int(st["counts"].get(str(i) + ":" + str(stp["structure"]), 0)) > 0, "n": 0, "total": 0}
			var bs := j._open_buildings()
			var n := 0
			for b in bs:
				if int(st["counts"].get(str(i) + ":" + b, 0)) > 0:
					n += 1
			return {"done": n >= bs.size() and not bs.is_empty(), "n": n, "total": bs.size() if bs.size() > 1 else 0}
		"open":
			return {"done": g.sites.sites_open.has(stp["site"]), "n": 0, "total": 0}
		"settle":
			return {"done": g.sites.site_step_done(str(stp["site"]), "settle"), "n": 0, "total": 0}
		"give_to":
			var n := int(st["counts"].get(str(i), 0))
			var want := int(stp["n"])
			return {"done": n >= want, "n": mini(n, want), "total": want if want > 1 else 0}
		"collect":
			return {"done": int(st["counts"].get(str(i), 0)) > 0, "n": 0, "total": 0}
		"help":
			var m := int(st["counts"].get(str(i), 0))
			var want := int(stp["minutes"])
			return {"done": m >= want, "n": mini(m, want), "total": want}
		"find_thing":
			return {"done": int(st["counts"].get(str(i), 0)) > 0 or g.backpack.count(str(stp["item"])) > 0, "n": 0, "total": 0}
		"spend", "trip":
			return {"done": int(st["counts"].get(str(i), 0)) > 0, "n": 0, "total": 0}
		# First Days: the park named; a person met.
		"named":
			return {"done": g.first.park_name != "", "n": 0, "total": 0}
		"meet":
			return {"done": g.town.met.has(str(stp["person"])), "n": 0, "total": 0}
	return {"done": false, "n": 0, "total": 0}


func _others_done(key: String, i: int) -> bool:
	var d := j.def(key)
	for other in (d["steps"] as Array).size():
		if other == i or str(d["steps"][other]["kind"]) == "open":
			continue
		if not bool(check(key, other)["done"]):
			return false
	return true


func _check_go_to(key: String, i: int, stp: Dictionary) -> Dictionary:
	var st: Dictionary = j.known[key]
	if str(stp["at"]) == "open_buildings":
		var bs := j._open_buildings()
		var n := 0
		for b in bs:
			if int(st["counts"].get(str(i) + ":" + b, 0)) > 0:
				n += 1
			elif g.place.building() == b or (not g.place.in_building() and g.place.park_pos().distance_to(g.door_front(b)) <= float(stp["r"])):
				st["counts"][str(i) + ":" + b] = 1
				n += 1
		return {"done": n >= bs.size() and not bs.is_empty(), "n": n, "total": bs.size() if bs.size() > 1 else 0}
	if g.place.in_building():
		return {"done": false, "n": 0, "total": 0}
	var at := j._where(key, str(stp["at"]))
	if at == Vector2.INF or g.place.park_pos().distance_to(at) > float(stp["r"]):
		return {"done": false, "n": 0, "total": 0}
	if stp.has("window"):
		var w: Array = stp["window"]
		if g.clock.minute < int(w[0]) or g.clock.minute > int(w[1]):
			return {"done": false, "n": 0, "total": 0}
	if stp.has("weather") and g.current_weather() != str(stp["weather"]):
		return {"done": false, "n": 0, "total": 0}
	if bool(stp.get("fresh_day", false)) and g.clock.absolute_day() <= int(st["day"]):
		return {"done": false, "n": 0, "total": 0}
	return {"done": true, "n": 0, "total": 0}


func _clear_targets(stp: Dictionary) -> Dictionary:
	# {"tiles": [obstacle tiles to clear], "spots": [spot ids]}
	var tiles: Array[Vector2i] = []
	if stp.has("points"):
		# One named set of points, or several (trunks and the brush beside them).
		var names: Array = stp["points"] if stp["points"] is Array else [stp["points"]]
		for nm: Variant in names:
			var pts: Variant = (g.world.meta.get("trail_job_points", {}) as Dictionary).get(str(nm), [])
			if pts is Array and (pts as Array).size() > 0:
				if (pts as Array)[0] is Array:
					for p: Array in pts:
						tiles.append(Vector2i(int(p[0]), int(p[1])))
				else:
					tiles.append(Vector2i(int(pts[0]), int(pts[1])))
	if stp.has("gap_brush"):
		var gp := j.gap(str(stp["gap_brush"]))
		for p: Array in gp.get("tiles", []):
			var t := Vector2i(int(p[0]), int(p[1]))
			if g.world.object_at(t) == "brush":
				tiles.append(t)
	return {"tiles": tiles, "spots": stp.get("spots", [])}


func _check_clear(stp: Dictionary) -> Dictionary:
	var tg := _clear_targets(stp)
	var n := 0
	var tot := 0
	for t: Vector2i in tg["tiles"]:
		tot += 1
		if g.land.cleared.has(t) or g.land.obstacle_at(t).is_empty():
			n += 1
	for sp: String in tg["spots"]:
		tot += 1
		if j.spots_done.has(sp):
			n += 1
	return {"done": n >= tot, "n": n, "total": tot if tot > 1 else 0}


## A gap is dug when trail joins its two ends; its count is the tiles of its
## line that are trail.
func _check_dig(stp: Dictionary) -> Dictionary:
	if stp.has("diggings"):
		var place := str(stp["diggings"])
		for t: Vector2i in g.park.diggings:
			if g.park.place_of(Vector2(t)) == place:
				return {"done": false, "n": 0, "total": 0}
		return {"done": true, "n": 0, "total": 0}
	var gp := j.gap(str(stp["gap"]))
	if gp.is_empty():
		return {"done": false, "n": 0, "total": 0}
	var grounds: Array = g.tuning.value("sites.reach_grounds")
	var n := 0
	var tiles: Array = gp["tiles"]
	for p: Array in tiles:
		if grounds.has(g.world.ground_at(Vector2i(int(p[0]), int(p[1])))):
			n += 1
	var a := Vector2i(int(gp["a"][0]), int(gp["a"][1]))
	var b := Vector2i(int(gp["b"][0]), int(gp["b"][1]))
	var done := g.sites.trail_joins(a, b, g.tuning.integer("jobs.gap_join_tiles"))
	return {"done": done, "n": n if not done else tiles.size(), "total": tiles.size()}


## Whether a join_trail step's two ends are joined by trail.
func joined(key: String, stp: Dictionary) -> bool:
	var to := Vector2.INF
	var to_site := ""
	if stp.has("site"):
		to_site = str(stp["site"])
	elif stp.has("point"):
		to = j._point(str(stp["point"]), 0)
	if not stp.has("from_site") and not stp.has("from_point"):
		return to_site != "" and g.sites.site_reached(to_site)
	var from := Vector2.INF
	if stp.has("from_site"):
		from = g.sites.site_door(str(stp["from_site"]))
	else:
		from = j._point(str(stp["from_point"]), 0)
	if to_site != "":
		to = g.sites.site_door(to_site)
	if from == Vector2.INF or to == Vector2.INF:
		return false
	return g.sites.trail_reach_near(from, to, g.tuning.integer("sites.spot_reach_tiles"))


func _check_sign(key: String, stp: Dictionary) -> Dictionary:
	if stp.has("site"):
		return {"done": g.sites.site_signed(str(stp["site"])), "n": 0, "total": 0}
	var at := j._where(key, str(stp["at"]))
	if at == Vector2.INF:
		return {"done": false, "n": 0, "total": 0}
	var places: Array = stp.get("places", [])
	var n := 0
	for pl: String in places:
		for t: Vector2i in g.signs.placed:
			# Measured from the tile's middle, with half a tile to spare, as
			# for things put down (tracker #29).
			if str(g.signs.placed[t]["item"]) != "trail_sign" or (Vector2(t) + Vector2(0.5, 0.5)).distance_to(at) > float(stp["r"]) + 0.5:
				continue
			if pl == "any" or str(g.signs.placed[t]["place"]) == pl:
				n += 1
				break
	return {"done": n >= places.size(), "n": n, "total": places.size() if places.size() > 1 else 0}


func _count_placed(key: String, stp: Dictionary) -> int:
	var at := j._where(key, str(stp["at"]))
	if at == Vector2.INF:
		return 0
	var r := float(stp["r"])
	var thing := str(stp["thing"])
	var n := 0
	for t: Vector2i in g.park.things:
		if str(g.park.things[t]["id"]) == thing and (Vector2(t) + Vector2(0.5, 0.5)).distance_to(at) <= r + 0.5:
			n += 1
	for t: Vector2i in g.signs.placed:
		if str(g.signs.placed[t]["item"]) == thing and (Vector2(t) + Vector2(0.5, 0.5)).distance_to(at) <= r + 0.5:
			n += 1
	return n


func _check_deliver(stp: Dictionary) -> Dictionary:
	var chests: Array[String] = []
	if str(stp["chest"]) == "open_buildings":
		chests = j._open_buildings()
	else:
		chests.append(str(stp["chest"]))
	var items: Dictionary = stp["items"]
	var n := 0
	for c in chests:
		if not g.structures.chests.has(c):
			continue
		var all := true
		for it: String in items:
			if (g.structures.chests[c] as Inventory).count(it) < int(items[it]):
				all = false
		if all:
			n += 1
	return {"done": n >= chests.size() and not chests.is_empty(), "n": n, "total": chests.size() if chests.size() > 1 else 0}


func _check_clean(key: String, i: int, stp: Dictionary) -> Dictionary:
	var st: Dictionary = j.known[key]
	var pads: Array[String] = []
	if str(stp["bathroom"]) == "all":
		for p: String in g.park.built_pads("bathroom"):
			pads.append(p)
	else:
		pads.append(str(stp["bathroom"]))
	var n := 0
	for p in pads:
		if int(st["counts"].get(str(i) + ":" + p, 0)) > 0:
			n += 1
	return {"done": n >= pads.size(), "n": n, "total": pads.size() if pads.size() > 1 else 0}


## What a spot takes. Of its needs_any, one will do: what's at hand, or the
## first of them.
func spot_needs(r: Dictionary) -> Dictionary:
	var out: Dictionary = (r.get("needs", {}) as Dictionary).duplicate()
	var any: Dictionary = r.get("needs_any", {})
	if any.is_empty():
		return out
	var pick: String = any.keys()[0]
	for it: String in any:
		if g.crafting.have(it) >= int(any[it]):
			pick = it
			break
	out[pick] = int(any[pick])
	return out


## Everything the steps still to do will need, with counts: {item: count}.
## Tools once each; materials added up.
func needs(key: String) -> Dictionary:
	var d := j.def(key)
	var need := {}
	for i in (d["steps"] as Array).size():
		var stp: Dictionary = d["steps"][i]
		if str(stp["kind"]) == "pack":
			for it: String in stp.get("items", {}):
				need[it] = int(need.get(it, 0)) + int(stp["items"][it])
			continue
		if bool(check(key, i)["done"]):
			continue
		match str(stp["kind"]):
			"repair":
				if stp.has("spot"):
					var r := j.spot_row(str(stp["spot"]))
					# What comes by rail is nothing to pack.
					if bool(r.get("by_rail", false)):
						continue
					if str(r.get("action", "")) in ["axe", "hammer"]:
						need[r["action"]] = 1
					var takes := spot_needs(r)
					for it: String in takes:
						need[it] = maxi(int(need.get(it, 0)), int(takes[it]))
				else:
					var sid := str(stp["structure"])
					for rs: Dictionary in g.content.row("structures", sid)["repair_steps"]:
						if int(g.structures.progress[sid][rs["id"]]) > 0:
							continue
						for m: String in rs["materials"]:
							need[m] = int(need.get(m, 0)) + int(rs["materials"][m])
					need["hammer"] = 1
			"clean":
				# Spots that take things to put right (the quarry's rails).
				for sp: String in stp.get("spots", []):
					var r := j.spot_row(sp)
					if j.spots_done.has(sp) or (r.get("needs", {}) as Dictionary).is_empty():
						continue
					if str(r.get("action", "")) in ["axe", "hammer"]:
						need[r["action"]] = 1
					for it: String in r["needs"]:
						need[it] = int(need.get(it, 0)) + int(r["needs"][it])
			"keep":
				if stp.has("item") and not g.regions.signal_burning():
					need[stp["item"]] = 1
			"dig", "join_trail":
				need["shovel"] = 1
			"clear":
				var tg := _clear_targets(stp)
				for t: Vector2i in tg["tiles"]:
					var ob := g.land.obstacle_at(t)
					if not ob.is_empty():
						need[str(g.content.row("obstacles", ob["id"])["tool"])] = 1
				for sp: String in tg["spots"]:
					var r := j.spot_row(sp)
					if not j.spots_done.has(sp) and str(r.get("action", "")) in ["axe", "hammer"]:
						need[r["action"]] = 1
				if stp.has("tool"):
					need[stp["tool"]] = 1
			"sign":
				var c := check(key, i)
				var missing := 1
				if int(c["total"]) > 0:
					missing = int(c["total"]) - int(c["n"])
				need["trail_sign"] = int(need.get("trail_sign", 0)) + missing
				need["hammer"] = 1
			"place":
				var c := check(key, i)
				var want := int(stp["n"])
				var have := int(c["n"]) if int(c["total"]) > 0 else 0
				var item := str(stp["thing"])
				need[item] = int(need.get(item, 0)) + want - have
				if item == "cairn" or g.content.row("items", item).get("needs_tool", "") == "hammer":
					need["hammer"] = 1
			"deliver":
				if stp.has("spot"):
					for it: String in stp.get("items", {}):
						need[it] = int(need.get(it, 0)) + int(stp["items"][it])
				else:
					# Typed, so a single chest doesn't throw (found by the Player Bot:
					# the job card's "needs" stopped short at the wood box).
					var chests: Array[String] = []
					if str(stp["chest"]) == "open_buildings":
						chests = j._open_buildings()
					else:
						chests.append(str(stp["chest"]))
					for it: String in stp["items"]:
						var more := 0
						for c: String in chests:
							if g.structures.chests.has(c):
								more += maxi(0, int(stp["items"][it]) - (g.structures.chests[c] as Inventory).count(it))
						if more > 0:
							need[it] = int(need.get(it, 0)) + more
			"light":
				# One building's stove burns one of the firewood already asked for.
				if stp.has("structure"):
					need["firewood"] = maxi(1, int(need.get("firewood", 0)))
				else:
					need["firewood"] = int(need.get("firewood", 0)) + maxi(1, j._open_buildings().size())
			"survey":
				for it in ["map", "compass"]:
					need[it] = 1
	return need


## Where to get something a job needs, in a few words, or "".
func where_to_get(key: String, item: String) -> String:
	var d := j.def(key)
	for stp: Dictionary in d["steps"]:
		if str(stp.get("from_spot", "")) != "" and str(stp.get("thing", "")) == item and not j.spots_done.has(str(stp["from_spot"])):
			return _t("jt_where_spot")
	var lock := catalog_lock(item)
	if lock != "" and g.guide.where_to_get(item) == _t("where_order"):
		return _t("jt_where_locked_catalog", {"what": _t("jt_lock_" + lock)})
	return g.guide.where_to_get(item)


## The unlock a catalog item waits for, or "" when it can be ordered.
func catalog_lock(item: String) -> String:
	if not j.unlocks.has("catalog"):
		return "catalog"
	for r: Dictionary in g.content.rows("catalog"):
		if str(r.get("item", "")) == item and str(r.get("unlock", "")) != "" and not j.unlocks.has(str(r["unlock"]).trim_prefix("catalog_")) and not j.unlocks.has(str(r["unlock"])):
			return str(r["unlock"]).trim_prefix("catalog_")
	return ""
