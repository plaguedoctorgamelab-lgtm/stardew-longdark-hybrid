class_name Signs
extends RefCounted
## Signs, trail markers, cairns and the park sign (O3c piece c1, from
## GameSession): putting them up and taking them down, what a sign names and
## which way it points.

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var placed: Dictionary = {}             # tile -> {"item": id, "place": id}, signs and markers put up
var _pending_place: Vector2i = Vector2i(-1, -1)
var _pending_item: String = ""


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## Places a sign can name: the station, every site found and every place
## the ranger has mapped. The nearest come first.
func sign_places() -> Array:
	var out := [{"id": "ranger_station", "label": content.text("ui_place_station")}]
	var found := {}
	for r: Dictionary in content.rows("sites"):
		if g.sites.sites_found.has(r["id"]):
			found[r["landmark"]] = true
	var rest := []
	for r: Dictionary in content.rows("landmarks"):
		if g.map.is_landmark_mapped(r["id"]) or found.has(r["id"]):
			rest.append({"id": r["id"], "label": content.text(r["name"]), "d": g.place.park_pos().distance_to(world.landmark_pos(r["id"]))})
	rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	for e: Dictionary in rest:
		out.append({"id": e["id"], "label": e["label"]})
	# #180: a place a sign standing nearby already names is not offered again.
	var signed := _signed_near(g.place.park_tile())
	out = out.filter(func(e: Dictionary) -> bool: return not signed.has(str(e["id"])))
	# Each with the way it lies from here (tracker #54).
	var t := g.place.park_tile()
	for e: Dictionary in out:
		e["label"] = content.text("ui_sign_option", {"place": e["label"], "dir": content.text(sign_direction(t, str(e["id"])))})
	return out


## The places named by signs standing within signs.same_place_tiles of t.
func _signed_near(t: Vector2i) -> Dictionary:
	var out := {}
	var r := tuning.num("signs.same_place_tiles")
	for p: Vector2i in placed:
		if str(placed[p]["item"]) == "trail_sign" and Vector2(p).distance_to(Vector2(t)) <= r:
			out[str(placed[p]["place"])] = true
	return out


## The sign question, saying first where the ranger is (tracker #54).
func sign_where_title() -> String:
	var here := ""
	var best := INF
	var station := content.text("ui_place_station")
	for pl: String in ["ranger_station"] + Array(content.ids("landmarks")):
		if pl != "ranger_station" and not g.map.is_landmark_mapped(pl):
			continue
		var d := g.place.park_pos().distance_to(place_pos(pl))
		if d < best:
			best = d
			here = station if pl == "ranger_station" else place_name(pl)
	if here == "":
		return content.text("ui_sign_where")
	return content.text("ui_sign_here", {"place": here, "n": roundi(best)}) + " " + content.text("ui_sign_where")


## On a trail or boardwalk, or right beside one (tuned), where a sign belongs.
func near_trail(t: Vector2i) -> bool:
	var r := tuning.integer("signs.beside_trail_tiles")
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if (tuning.value("sites.reach_grounds") as Array).has(world.ground_at(t + Vector2i(dx, dy))):
				return true
	return g.far != null and g.far.sign_ok(t)


func place_name(place_id: String) -> String:
	if place_id == "ranger_station":
		return content.text("ui_place_station")
	return content.text(content.row("landmarks", place_id)["name"])


func place_pos(place_id: String) -> Vector2:
	if place_id == "ranger_station":
		return g.door_front("ranger_station")
	return world.landmark_pos(place_id)


## "" if the item can go on tile t, or the text id saying why not.
func place_problem(t: Vector2i, item: String) -> String:
	var row := content.row("items", item)
	var tool := str(row.get("needs_tool", "hammer"))
	if tool != "" and not g.backpack.has(tool):
		return "msg_place_need_hammer"
	if not world.in_bounds(t) or world.is_solid(t) or placed.has(t):
		return "msg_place_bad_spot"
	if world.object_at(t) != "" and not g.land.cleared.has(t) and not g.land.chopped.has(t):
		return "msg_place_bad_spot"
	if not g.camping.camp.is_empty() and (g.camping.camp["bed"] == t or g.camping.camp["fire"] == t):
		return "msg_place_bad_spot"
	var gnd := world.ground_at(t)
	if row.get("on", "open") == "trail" and not near_trail(t):
		return "msg_sign_need_trail"
	if gnd in ["shallows", "deep_water", "rock", "boards"]:
		return "msg_place_bad_spot"
	return ""


## The tiles to try putting something on, best first: the faced tile, then
## the tiles either side of it, then either side of the ranger (tracker #17:
## one exact tile was too fussy).
func place_tiles() -> Array[Vector2i]:
	var f := g.facing_vector()
	var side := Vector2i(f.y, f.x)
	var me := g.place.park_tile()
	return [me + f, me + f + side, me + f - side, me + side, me - side]


## The first tile that takes the held sign or marker, or (-1, -1); why is
## the reason the faced tile would not do.
func _place_tile(item: String) -> Dictionary:
	var why := ""
	for t: Vector2i in place_tiles():
		var w := place_problem(t, item)
		if w == "":
			return {"tile": t, "why": ""}
		if why == "":
			why = w
	return {"tile": Vector2i(-1, -1), "why": why}


## Starts putting up the held sign or marker on the faced tile (or one
## beside it). A sign asks which place it should name first.
func begin_place() -> bool:
	if g.place.in_building() or g.home_life._day_off_refuses():
		return false
	var item := g.selected_item()
	var pick := _place_tile(item)
	var t: Vector2i = pick["tile"]
	if t.x < 0:
		g.tell(content.text(str(pick["why"])))
		return false
	if content.row("items", item).get("names_place", false):
		var places := sign_places()
		if places.is_empty():
			g.tell(content.text("msg_sign_all_here"))
			return false
		_pending_place = t
		_pending_item = item
		g.pending_confirm = "sign_place"
		g.ask_choice("sign_place", sign_where_title(), places)
		return true
	return put_up(t, item, "")


func _ch_sign_place(_q: Dictionary, o: String) -> void:
	if o != "" and _pending_place.x >= 0:
		put_up(_pending_place, _pending_item, o)
	_pending_place = Vector2i(-1, -1)
	_pending_item = ""


func put_up(t: Vector2i, item: String, place_id: String) -> bool:
	var why := place_problem(t, item)
	if why != "" or not g.backpack.remove(item, 1):
		g.tell(content.text(why if why != "" else "msg_place_bad_spot"))
		return false
	var said := g.jobs.pages.placed_feedback(t, item, place_id)
	placed[t] = {"item": item, "place": place_id}
	var is_sign := item == "trail_sign"
	g.needs.spend(tuning.num("signs.put_up_energy") * (g.skills.energy_for("sign") if is_sign else 1.0))
	g.land_changed_at(t)
	g.map.touch(t)
	if place_id != "":
		g.tell(content.text("msg_sign_up", {"place": place_name(place_id)}))
		# Say plainly whether it counts towards opening a site.
		for r: Dictionary in content.rows("sites"):
			if r["landmark"] == place_id and not g.sites.sites_open.has(r["id"]):
				var ok := g.sites.site_signed(r["id"])
				g.tell(content.text("msg_sign_counts" if ok else "msg_sign_too_far", {"name": content.text(r["name"]), "n": tuning.integer("sites.sign_distance_tiles")}))
	elif item == "cairn":
		g.tell(content.text("msg_cairn_up"))
	elif item == "park_sign":
		g.tell(content.text("fd_sign_up"))
	else:
		g.tell(content.text("msg_marker_up"))
	for line in said:
		g.tell(line)
	if is_sign:
		g.skills.act("sign")
	g.home_life.work_minutes(tuning.integer("signs.put_up_minutes"))
	g.rest._check_collapse()
	return true


## A sign or marker in reach: the one in front, else the nearest.
func placed_in_reach() -> Vector2i:
	if g.place.in_building():
		return Vector2i(-1, -1)
	var front := g.place.park_tile() + g.facing_vector()
	if placed.has(front):
		return front
	var best := Vector2i(-1, -1)
	var best_d := tuning.num("signs.reach_tiles") + 0.5
	for t: Vector2i in placed:
		var d := g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5))
		if d <= best_d:
			best_d = d
			best = t
	return best


## Which way a sign at t points to its place, as a text id.
func sign_direction(t: Vector2i, place_id: String) -> String:
	var v := place_pos(place_id) - (Vector2(t) + Vector2(0.5, 0.5))
	if v.length() < 3.0:
		return "dir_here"
	return direction_word(v)


## The compass word for a way to go, as a text id.
static func direction_word(v: Vector2) -> String:
	return ["dir_e", "dir_se", "dir_s", "dir_sw", "dir_w", "dir_nw", "dir_n", "dir_ne"][posmod(int(round(v.angle() / (PI / 4.0))), 8)]


func read_placed(t: Vector2i) -> String:
	var p: Dictionary = placed[t]
	var text := content.text("msg_marker_reads")
	if str(p["place"]) != "":
		text = content.text("msg_sign_reads", {"place": place_name(p["place"]), "dir": content.text(sign_direction(t, p["place"]))})
	g.tell(text)
	return text


func take_down(t: Vector2i) -> bool:
	if not placed.has(t):
		return false
	var item: String = placed[t]["item"]
	if g.backpack.room_for(item) < 1:
		g.tell(content.text("msg_backpack_full"))
		return false
	placed.erase(t)
	g.backpack.add(item, 1)
	g.needs.spend(tuning.num("signs.take_down_energy"))
	g.land_changed_at(t)
	g.map.touch(t)
	g.tell(content.text("msg_taken_down", {"item": content.item_name(item).to_lower()}))
	g.home_life.work_minutes(tuning.integer("signs.take_down_minutes"))
	return true


## Whether the map shows a placed sign, marker or cairn. A cairn shows only
## once the ground it stands on is revealed.
func map_shows_placed(t: Vector2i) -> bool:
	if not placed.has(t):
		return false
	var row := content.row("items", placed[t]["item"])
	return not bool(row.get("map_when_revealed", false)) or g.map.is_revealed(t)


## A trail marker within reach counts as trail for the map marker at night.
func near_marker() -> bool:
	if g.place.in_building():
		return false
	var r := tuning.num("signs.marker_radius_tiles")
	for t: Vector2i in placed:
		if placed[t]["item"] == "trail_marker" and g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r:
			return true
	return false


## Every sign and marker comes down (a new land, before a load).
func clear_all() -> void:
	for t: Vector2i in placed.keys():
		placed.erase(t)
		g.land_changed_at(t)


func to_dict() -> Dictionary:
	return {"placed": placed.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, placed[t]["item"], placed[t]["place"]])}


## No signs up.
func new_game() -> void:
	clear_all()


## The signs and markers from a save, in place of any standing now.
func from_dict(d: Dictionary) -> void:
	clear_all()
	for e: Array in d["placed"]:
		var t := Vector2i(int(e[0]), int(e[1]))
		placed[t] = {"item": str(e[2]), "place": str(e[3])}
		g.land_changed_at(t)


## A sign at t now names another place (the Year's wandering signs).
func repoint(t: Vector2i, place_id: String) -> void:
	placed[t]["place"] = place_id


## A sign stamped by the ranger: it will not wander.
func stamp(t: Vector2i) -> void:
	placed[t]["stamped"] = true


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var c := g.choices
	c.add("sign_place", "signs", _ch_sign_place)
