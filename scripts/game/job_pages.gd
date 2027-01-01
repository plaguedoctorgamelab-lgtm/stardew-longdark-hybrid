class_name JobPages
extends RefCounted
## What the screens, the map and the town read of the jobs: the tabs, the next
## step, where it is, the marks in the world, and what a favor waits for (split
## from jobs.gd, M3 piece 1). A part of the Jobs owner: session.jobs.pages. It
## changes nothing and keeps nothing.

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


## The things favors collect at a place now (a parcel at the post office):
## each collect step there whose turn has come.
func collect_here(place: String) -> Array[String]:
	var out: Array[String] = []
	for w: Dictionary in collect_waiting(place):
		out.append(str(w["item"]))
	return out


## The same, with each thing's favor: [{key, item}].
func collect_waiting(place: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: String in j.order:
		if not j.is_active(k) or str(j.def(k)["type"]) != "townsfolk":
			continue
		var d := j.def(k)
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) != "collect" or str(stp["place"]) != place or not j._earlier_done(k, i):
				continue
			if not bool(j.step_checks.check(k, i)["done"]):
				out.append({"key": k, "item": str(stp["item"])})
	return out


## The give-to step of an active favor that wants this item from the ranger
## for this person now: {key, i, left, keep}, or {}.
func wants(person: String, item: String) -> Dictionary:
	for k: String in j.order:
		if not j.is_active(k):
			continue
		var d := j.def(k)
		if str(d["type"]) != "townsfolk":
			continue
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) != "give_to" or str(stp["person"]) != person or str(stp["item"]) != item:
				continue
			if bool(j.step_checks.check(k, i)["done"]) or not j._earlier_done(k, i):
				continue
			var left := int(stp["n"]) - int(j.known[k]["counts"].get(str(i), 0))
			return {"key": k, "i": i, "left": left, "keep": bool(d.get("keep_items", false))}
	return {}


## The tab a job is on: "current", "noticed" or "done".
func tab_of(k: String) -> String:
	var st: Dictionary = j.known[k]
	if bool(st["finished"]):
		return "done"
	var started := not (st["steps_done"] as Dictionary).is_empty() or not (st.get("live", {}) as Dictionary).is_empty()
	if bool(st["noticed"]) and not started and j.pinned != k:
		return "noticed"
	return "current"


## The jobs on a tab, in the page's order: grouped by type; within a type
## pinned first, then most progress, then newest. Done: newest first.
func list(tab: String) -> Array[String]:
	var keys: Array[String] = []
	for k: String in j.order:
		if tab_of(k) == tab:
			keys.append(k)
	if tab == "done":
		keys.sort_custom(func(a: String, b: String) -> bool: return int(j.known[a]["fin_day"]) > int(j.known[b]["fin_day"]))
		return keys
	var idx := {}
	for i in j.order.size():
		idx[j.order[i]] = i
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ta := j.TYPE_ORDER.find(j.def(a)["type"])
		var tb := j.TYPE_ORDER.find(j.def(b)["type"])
		if ta != tb:
			return ta < tb
		if (a == j.pinned) != (b == j.pinned):
			return a == j.pinned
		var pa := progress(a)
		var pb := progress(b)
		if pa != pb:
			return pa > pb
		return int(idx[a]) > int(idx[b]))
	return keys


## Steps done out of steps, as a share.
func progress(k: String) -> float:
	var d := j.def(k)
	var n := (d["steps"] as Array).size()
	return float(steps_done_count(k)) / float(maxi(1, n))


func steps_done_count(k: String) -> int:
	if j.is_done(k):
		return (j.def(k)["steps"] as Array).size()
	var d := j.def(k)
	var n := 0
	for i in (d["steps"] as Array).size():
		if bool(j.step_checks.check(k, i)["done"]):
			n += 1
	return n


## The first step not done, or -1.
func next_step(k: String) -> int:
	if j.is_done(k):
		return -1
	var d := j.def(k)
	for i in (d["steps"] as Array).size():
		if not bool(j.step_checks.check(k, i)["done"]):
			return i
	return -1


## The job the pinned note shows: pinned, else the one last worked on.
func shown_job() -> String:
	if j.pinned != "" and j.is_active(j.pinned):
		return j.pinned
	if j.working != "" and j.is_active(j.working):
		return j.working
	return ""


func active_count() -> int:
	var n := 0
	for k: String in j.order:
		if j.is_active(k):
			n += 1
	return n


## The job a step links to, or "" (a step another job would complete).
## "link" may list several jobs along the way (the tower's trail needs Stake
## Trail East, then West, then the pond trail): the first still to do is
## named, so a finished one never leaves the step pointing at it (tracker
## #34). With all of them done, nothing is named and the gap still to dig
## is marked instead.
func link_of(k: String, i: int) -> String:
	var stp: Dictionary = j.def(k)["steps"][i]
	if bool(j.step_checks.check(k, i)["done"]):
		return ""
	var links: Variant = stp.get("link", [])
	if links is String:
		links = [links]
	for l: String in links:
		if j.known.has(l) and not j.is_done(l):
			return l
	return ""


## Where a job's next step happens, in tiles, or Vector2.INF. A place not yet
## found is never given away: those steps have no spot.
## Where "Show on map" should look for a step: its place, or for a place
## not found yet the rumor's circle (tracker #22: these showed nothing).
func map_pos(k: String, i: int) -> Vector2:
	var p := step_pos(k, i)
	if p != Vector2.INF or i < 0:
		return p
	var stp: Dictionary = j.def(k)["steps"][i]
	var lm := str(stp.get("landmark", ""))
	if stp.has("site"):
		lm = str(g.content.row("sites", stp["site"])["landmark"])
	if lm == "":
		return Vector2.INF
	for h: Dictionary in MapScreen.hints(g):
		if str(h.get("id", "")) == lm:
			return h["center"]
	return Vector2.INF


func step_pos(k: String, i: int) -> Vector2:
	if i < 0:
		return Vector2.INF
	var stp: Dictionary = j.def(k)["steps"][i]
	if Creatures.STEP_KINDS.has(str(stp["kind"])):
		return g.creatures.step_pos(stp)
	match str(stp["kind"]):
		"pack":
			return g.door_front("ranger_station")
		"find":
			return Vector2.INF
		"map", "open", "sign", "join_trail":
			if stp.has("site"):
				if not g.sites.sites_found.has(str(stp["site"])):
					return Vector2.INF
				if str(stp["kind"]) == "join_trail":
					var gp := g.sites.trail_gap(str(stp["site"]))
					if not gp.is_empty():
						return Vector2(gp["b"]) + Vector2(0.5, 0.5)
					var block := g.sites.trail_block(str(stp["site"]))
					if block.x >= 0:
						return Vector2(block) + Vector2(0.5, 0.5)
				return g.sites.site_door(str(stp["site"]))
			if stp.has("landmark"):
				return g.world.landmark_pos(str(stp["landmark"])) if j.seen_landmarks.has(str(stp["landmark"])) else Vector2.INF
			if stp.has("point"):
				return j._point(str(stp["point"]), 0)
			if stp.has("at"):
				return j._where(k, str(stp["at"]))
		"repair":
			if stp.has("spot"):
				return j.spot_pos(str(stp["spot"]))
			return g.door_front(str(stp["structure"]))
		"settle":
			if str(stp["site"]) == "trailhead":
				return g.far.hikers_pos()
			if g.content.row("sites", str(stp["site"])).get("region", "") == "river_and_swamp":
				return g.sites.site_door(str(stp["site"]))
		"follow":
			return g.regions.light_pos() if g.regions.lights_out() else g.sites.site_door(str(stp["site"]))
		"watch", "furnish":
			return g.door_front(str(stp["structure"]))
		"dig":
			if stp.has("gap"):
				var gp := j.gap(str(stp["gap"]))
				if not gp.is_empty():
					return Vector2(float(gp["a"][0]) + 0.5, float(gp["a"][1]) + 0.5)
		"clear":
			var tg := j.step_checks._clear_targets(stp)
			for sp: String in tg["spots"]:
				if not j.spots_done.has(sp):
					return j.spot_pos(sp)
			for t: Vector2i in tg["tiles"]:
				if not g.land.obstacle_at(t).is_empty():
					return Vector2(t) + Vector2(0.5, 0.5)
		"clean":
			if stp.has("spots"):
				for sp: String in stp["spots"]:
					if not j.spots_done.has(sp):
						return j.spot_pos(sp)
			elif str(stp.get("bathroom", "")) not in ["", "all"]:
				return g.park.pad_center(str(stp["bathroom"]))
		"place", "pick_up", "go_to", "survey":
			if str(stp.get("at", "")) == "open_buildings":
				return Vector2.INF
			return j._where(k, str(stp["at"]))
		"deliver":
			if stp.has("spot"):
				return j.spot_pos(str(stp["spot"]))
			if str(stp["chest"]).begins_with("ranger_station"):
				return g.door_front("ranger_station")
			if str(stp["chest"]) != "open_buildings":
				return g.door_front(building_of(str(stp["chest"])))
		"empty", "shoo":
			return g.park.place_spot(str(stp["place"]))
		"stock_woodpile":
			return g.gate_camp.piece_pos("woodpile")
		"clear_ash":
			return g.gate_camp.fire_pos()
		"talk_to":
			if stp.has("person"):
				return Vector2.INF
			if str(stp["party"]) == "lost":
				return j._where(k, "lost")
			return j._where(k, "scout_camp")
		"find_thing":
			var b: Dictionary = j.known[k].get("blanks", {}) if j.known.has(k) else {}
			if b.has("lost_cx"):
				return Vector2(float(b["lost_cx"]), float(b["lost_cy"]))
			if stp.has("at") and not str(stp["at"]).contains("{"):
				return j._where(k, str(stp["at"]))
			return Vector2.INF
		"light":
			return Vector2.INF
		"meet":
			return g.park.place_spot("gate")
	return Vector2.INF


## The dig gaps of every active job, for the map's red flags: [{a, b}].
func dig_gaps() -> Array:
	var out := []
	for k: String in j.order:
		if not j.is_active(k):
			continue
		var d := j.def(k)
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) == "dig" and stp.has("gap") and not bool(j.step_checks.check(k, i)["done"]):
				var gp := j.gap(str(stp["gap"]))
				if not gp.is_empty():
					out.append({"a": Vector2i(int(gp["a"][0]), int(gp["a"][1])), "b": Vector2i(int(gp["b"][0]), int(gp["b"][1]))})
			elif str(stp["kind"]) == "join_trail" and stp.has("site") and not stp.has("from_site") and not bool(j.step_checks.check(k, i)["done"]) and g.map.is_landmark_mapped(str(g.content.row("sites", stp["site"])["landmark"])):
				var gp := g.sites.trail_gap(str(stp["site"]))
				if link_of(k, i) != "":
					continue
				var block := g.sites.trail_block(str(stp["site"]))
				if not gp.is_empty():
					out.append(gp)
				elif block.x >= 0:
					out.append({"a": block, "b": block})
	return out


## How to join a place to the trails, for the step that asks it: map it, dig
## between the flags, or clear what's still in the way. "" for any other step.
## brief: the few words the note on screen has room for.
func join_help(k: String, i: int, brief: bool = false) -> String:
	var stp: Dictionary = j.def(k)["steps"][i]
	if str(stp["kind"]) != "join_trail" or not stp.has("site") or stp.has("from_site") or stp.has("from_point"):
		return ""
	if bool(j.step_checks.check(k, i)["done"]) or link_of(k, i) != "":
		return ""
	var site := str(stp["site"])
	var tail := "_brief" if brief else ""
	if not g.map.is_landmark_mapped(str(g.content.row("sites", site)["landmark"])):
		return _t("jt_join_map_first")
	var gp := g.sites.trail_gap(site)
	if not gp.is_empty():
		var d: Vector2i = (gp["b"] as Vector2i) - (gp["a"] as Vector2i)
		return _t("jt_join_dig" + tail, {"n": maxi(1, absi(d.x) + absi(d.y) - 1)})
	var ob := g.land.obstacle_at(g.sites.trail_block(site))
	if ob.is_empty():
		return ""
	var row := g.content.row("obstacles", ob["id"])
	return _t("jt_join_clear" + tail, {"what": _t(row["name"]), "tool": g.content.item_name(str(row["tool"])).to_lower()})


## Whether a job's next step is a trail with a gap to dig.
func trail_to_dig() -> bool:
	for k: String in j.order:
		if not j.is_active(k):
			continue
		var i := next_step(k)
		if i >= 0 and not join_help(k, i) in ["", _t("jt_join_map_first")] and not g.sites.trail_gap(str(j.def(k)["steps"][i]["site"])).is_empty():
			return true
	return false


## Where and how the next step is done, in words that stay on the job's page
## (the beginner playthrough, #245 to #273): the words on joining a trail, the
## step's own ("how"), how far a place to map is, or how a sign is made and
## put up. Brief, for the pinned note, it is a few words.
func step_help(k: String, i: int, brief: bool = false) -> String:
	if i < 0:
		return ""
	var joined := join_help(k, i, brief)
	if joined != "":
		return joined
	var stp: Dictionary = j.def(k)["steps"][i]
	var tail := "_brief" if brief else ""
	if stp.has("how"):
		return _t(str(stp["how"]) + tail)
	if not stp.has("site"):
		return ""
	match str(stp["kind"]):
		"map":
			return _way_help(step_pos(k, i), tail)
		"sign":
			if g.backpack.has("trail_sign"):
				return _t("jt_how_sign" + tail)
			var made: Dictionary = g.content.row("recipes", "trail_sign")["inputs"]
			return _t("jt_how_sign_make" + tail, {"n": int(made["planks"])})
	return ""


## About how long a walk it is to a place, and which way: from the ranger in
## the park, or from the station door.
func _way_help(to: Vector2, tail: String) -> String:
	if to == Vector2.INF:
		return ""
	var from := g.door_front("ranger_station") if g.place.in_building() or g.place.in_town() else g.place.park_pos()
	var away := to - from
	var minutes := away.length() * g.tuning.num("jobs.way_winds") * g.travel.travel_minutes_per_tile()
	var hours := roundi(minutes / GameClock.HOUR)
	var said := {"n": hours, "dir": _t(Signs.direction_word(away))}
	return _t("jt_how_far" + tail, said) if hours > 1 else _t("jt_how_near" + tail, said)


## What active jobs still want cleared, for the marks over them in the world
## (tracker #26: the burn's brush was hard to tell from its bushes).
## [{pos: tiles, top middle of the thing}]
func clear_marks() -> Array:
	var out := []
	var seen := {}
	for k: String in j.order:
		if not j.is_active(k):
			continue
		var d := j.def(k)
		# The next step's spot to fix (the cart, the boathouse): an arrow
		# over it too, so it can be found on the ground (tracker #80).
		var ni := next_step(k)
		if ni >= 0:
			var ns: Dictionary = d["steps"][ni]
			var sid := str(ns.get("spot", ""))
			if str(ns["kind"]) == "repair" and sid != "" and not j.spots_done.has(sid) and j.spot_shown(sid) and not seen.has(sid):
				seen[sid] = true
				var sp0 := j.spot_pos(sid)
				if sp0 != Vector2.INF and str(j.spot_row(sid)["where"]) == "outdoor":
					out.append({"pos": sp0 - Vector2(0, 0.5)})
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) == "join_trail" and i == ni and stp.has("site") and not stp.has("from_site") and not stp.has("from_point") and link_of(k, i) == "":
				var block := g.land.obstacle_at(g.sites.trail_block(str(stp["site"])))
				if not block.is_empty() and not seen.has(block["origin"]):
					seen[block["origin"]] = true
					out.append({"pos": Vector2(block["origin"]) + Vector2(0.5, 0.0)})
			if str(stp["kind"]) != "clear" or bool(j.step_checks.check(k, i)["done"]):
				continue
			var tg := j.step_checks._clear_targets(stp)
			for t: Vector2i in tg["tiles"]:
				var ob := g.land.obstacle_at(t)
				if ob.is_empty() or seen.has(ob["origin"]):
					continue
				var o: Vector2i = ob["origin"]
				seen[o] = true
				var w := float(g.world.object_type(g.world.object_at(o))["size"][0])
				out.append({"pos": Vector2(o.x + w / 2.0, o.y)})
			for sp: String in tg["spots"]:
				if j.spots_done.has(sp):
					continue
				var p := j.spot_pos(sp)
				if p != Vector2.INF:
					out.append({"pos": p - Vector2(0, 0.5)})
	return out


## The map's markers: one per active job with a known next step:
## [{pos, color, pinned, name, step}].
func map_marks() -> Array:
	var out := []
	var shown := shown_job()
	for k: String in j.order:
		if not j.is_active(k):
			continue
		var i := next_step(k)
		var p := step_pos(k, i)
		if p == Vector2.INF:
			continue
		# A step that wants something put down within r shows its circle
		# (tracker #55: which marker? the map didn't say).
		var stp: Dictionary = j.def(k)["steps"][i]
		var r := float(stp.get("r", 0)) if str(stp["kind"]) in ["sign", "place"] and not stp.has("site") else 0.0
		# Survey spots can be done in any order: each one not yet surveyed is
		# flagged, with how near is near enough (tracker #137).
		if str(stp["kind"]) == "survey":
			var steps: Array = j.def(k)["steps"]
			for other in steps.size():
				var sj: Dictionary = steps[other]
				if str(sj["kind"]) != "survey" or bool(j.step_checks.check(k, other)["done"]):
					continue
				var pj := step_pos(k, other)
				if pj != Vector2.INF:
					out.append({"pos": pj, "color": j.type_color(j.def(k)["type"]), "pinned": k == shown, "name": j.def(k)["name"], "step": j.step_label(k, other), "key": k, "r": float(sj.get("r", 0))})
			continue
		out.append({"pos": p, "color": j.type_color(j.def(k)["type"]), "pinned": k == shown, "name": j.def(k)["name"], "step": j.step_label(k, i), "key": k, "r": r,
			# Red flags already show where to dig or clear: one of its own would cover them.
			"red_flags": str(stp["kind"]) == "join_trail" and not join_help(k, i) in ["", _t("jt_join_map_first")]})
	return out


## What a sign, cairn or park thing about to go down at t will do for the
## jobs, as lines to say (tracker #61: a sign that didn't count said
## nothing). `thing` is the item for signs and markers, the placeable id
## for park things.
func placed_feedback(t: Vector2i, thing: String, place_id: String = "") -> Array[String]:
	var out: Array[String] = []
	var p := Vector2(t) + Vector2(0.5, 0.5)
	for k: String in j.order:
		if not j.is_active(k):
			continue
		var i := next_step(k)
		if i < 0:
			continue
		var stp: Dictionary = j.def(k)["steps"][i]
		var kind := str(stp["kind"])
		var is_sign := kind == "sign" and thing == "trail_sign" and not stp.has("site")
		if not is_sign and not (kind == "place" and str(stp.get("thing", "")) == thing):
			continue
		var at := j._where(k, str(stp["at"]))
		if at == Vector2.INF:
			continue
		var r := float(stp["r"])
		var d := p.distance_to(at)
		var name := str(j.def(k)["name"])
		if d > r + 0.5:
			if d <= r * g.tuning.num("jobs.place_near_times") + g.tuning.num("jobs.place_near_more_tiles"):
				out.append(_t("msg_job_place_far", {"job": name, "n": ceili(d - r)}))
			continue
		if is_sign:
			var places: Array = stp.get("places", [])
			if not places.has("any") and not places.has(place_id):
				var names := PackedStringArray()
				for pl in places:
					names.append(g.signs.place_name(str(pl)))
				out.append(_t("msg_job_sign_wrong", {"job": name, "places": ", ".join(names)}))
				continue
		out.append(_t("msg_job_place_counts", {"job": name}))
	return out


func any_new(tab: String) -> bool:
	for k: String in list(tab):
		if bool(j.known[k]["new"]):
			return true
	return false


## The building a chest stands in: its own name, or the one whose furniture
## keeps it (the hut's locker, M3 piece 4).
func building_of(store: String) -> String:
	for id: String in g.interiors:
		for f: Dictionary in (g.interiors[id] as InteriorLayout).furniture:
			if str(f.get("store", "")) == store:
				return id
	return store
