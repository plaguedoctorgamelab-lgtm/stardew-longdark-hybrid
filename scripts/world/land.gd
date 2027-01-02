class_name Land
extends RefCounted
## The land the ranger changes (O3b piece b4, from GameSession): felling trees
## and their regrowth, clearing obstacles, digging trail and laying boardwalk,
## and the save's `land` block. The baked world never changes; these are this
## save's changes on top of it.

signal tree_changed(tile: Vector2i)

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var chopped: Dictionary = {}
var cleared: Dictionary = {}            # obstacle's top-left tile -> obstacle id, cleared for good
var clearing_progress: Dictionary = {}  # obstacle's top-left tile -> actions done so far
var dug: Dictionary = {}                # tile -> true, trail dug by the ranger
var boardwalk: Dictionary = {}       # tile -> true: boardwalk the ranger laid
## Trees the axe leaves alone: the dead tree that marks the fork (tuning
## axe.keep, in the first ring's tiles), though the burn's dead trees are
## felled (tracker #31).
var _kept_tree_set: Dictionary = {}


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


func _is_choppable(t: Vector2i) -> bool:
	var trees: Array = tuning.value("axe.trees")
	return trees.has(world.object_at(t)) and not chopped.has(t) and not _kept_trees().has(t)


func _kept_trees() -> Dictionary:
	if _kept_tree_set.is_empty():
		for p: Array in tuning.value("axe.keep")["ring_one_tiles"]:
			_kept_tree_set[world.r1(int(p[0]), int(p[1]))] = true
		_kept_tree_set[Vector2i(-99999, -99999)] = true   # filled, even if there are none
	return _kept_tree_set


## The tree the axe would hit: the one in front if any, else the nearest in reach.
func tree_in_reach() -> Vector2i:
	var reach := tuning.num("axe.reach_tiles")
	var front := g.place.park_tile() + g.facing_vector()
	if _is_choppable(front) and g.place.park_pos().distance_to(Vector2(front) + Vector2(0.5, 0.5)) <= reach + 0.5:
		return front
	var best := Vector2i(-1, -1)
	var best_d := reach
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := g.place.park_tile() + Vector2i(dx, dy)
			var d := g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d <= best_d and _is_choppable(t):
				best_d = d
				best = t
	return best


func _set_chopped(t: Vector2i, day: int) -> void:
	if day < 0:
		chopped.erase(t)
		world.set_cleared(t, false)
	else:
		chopped[t] = day
		world.set_cleared(t, true)
	if not g._loading:
		tree_changed.emit(t)


func chop() -> Dictionary:
	if g.place.in_building():
		return {"ok": false}
	if g.home_life._day_off_refuses():
		return {"ok": false, "reason": "day_off"}
	if not g.backpack.has("axe"):
		g.tell(content.text("msg_chop_need_axe"))
		return {"ok": false}
	var t := tree_in_reach()
	if t.x < 0:
		_nothing_for_it("msg_no_tree")
		return {"ok": false}
	var extra := int((tuning.value("axe.firewood_extra") as Dictionary).get(world.object_at(t), 0))
	_set_chopped(t, g.clock.absolute_day())
	var n := roundi(g.skills.value("chop_firewood", tuning.num("axe.firewood"))) + extra
	var left := g.backpack.add("firewood", n)
	g.needs.spend(tuning.num("axe.energy") * g.skills.energy_for("chop"))
	g.skills.act("chop")
	g.tell(content.text("msg_chopped", {"n": n}))
	if left > 0:
		left = g.ground.to_ground("firewood", left)
	g.home_life.work_minutes(tuning.integer("axe.minutes"))
	g.rest._check_collapse()
	return {"ok": true, "tile": t, "firewood": n}


func _regrow_trees() -> void:
	var days := tuning.integer("axe.regrow_days")
	var box: Array = tuning.value("movement.ranger_box_tiles")
	var size := Vector2(float(box[0]), float(box[1]))
	for t: Vector2i in chopped.keys():
		if g.clock.absolute_day() - int(chopped[t]) < days:
			continue
		# M0 blocker (Mark's play test): never over trail the ranger dug or
		# boards laid on the stump; the stump stays a stump under them.
		if dug.has(t) or boardwalk.has(t):
			continue
		# Never grow a tree where the ranger stands or the camp is.
		var here := Rect2(g.place.park_pos() - size / 2.0, size)
		if not g.place.in_building() and here.intersects(Rect2(Vector2(t), Vector2.ONE)):
			continue
		if not g.camping.camp.is_empty() and (g.camping.camp["bed"] == t or g.camping.camp["fire"] == t):
			continue
		_set_chopped(t, -1)


func _reset_land() -> void:
	for t: Vector2i in cleared.keys():
		_set_cleared(t, "", false)
	for t: Vector2i in dug.keys():
		_set_dug(t, false)
	g.signs.clear_all()
	for t: Vector2i in boardwalk.keys():
		_set_boardwalk(t, false)
	clearing_progress = {}


func to_dict() -> Dictionary:
	return {
		"cleared": cleared.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, cleared[t]]),
		"progress": clearing_progress.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, clearing_progress[t]]),
		"dug": dug.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y]),
		"chopped": chopped.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, chopped[t]]),
		"boardwalk": boardwalk.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y]),
	}


## Every felled tree stands again and the land is as it was.
func new_game() -> void:
	_reset_land()
	for t: Vector2i in chopped.keys():
		_set_chopped(t, -1)


## The land as it was, then the save's changes to it.
func from_dict(d: Dictionary) -> void:
	new_game()
	for e: Array in d["chopped"]:
		_set_chopped(Vector2i(int(e[0]), int(e[1])), int(e[2]))
	for e: Array in d["cleared"]:
		_set_cleared(Vector2i(int(e[0]), int(e[1])), str(e[2]), true)
	for e: Array in d["progress"]:
		clearing_progress[Vector2i(int(e[0]), int(e[1]))] = int(e[2])
	for e: Array in d["dug"]:
		_set_dug(Vector2i(int(e[0]), int(e[1])), true)
	for e: Array in d["boardwalk"]:
		_set_boardwalk(Vector2i(int(e[0]), int(e[1])), true)


func _obstacle_row_for(kind: String) -> Dictionary:
	for r: Dictionary in content.rows("obstacles"):
		if r["object"] == kind:
			return r
	return {}


## The obstacle covering a tile: {"origin", "id"}, or empty.
func obstacle_at(t: Vector2i) -> Dictionary:
	for dx in range(0, 3):
		var o := t - Vector2i(dx, 0)
		var kind := world.object_at(o)
		if kind == "" or cleared.has(o):
			continue
		var row := _obstacle_row_for(kind)
		if row.is_empty():
			continue
		var size: Array = world.object_type(kind)["size"]
		if dx < int(size[0]):
			return {"origin": o, "id": row["id"]}
	return {}


## The obstacle a tool would work on: the one in front, else the nearest in
## reach. With a tool given, only obstacles that tool clears.
func obstacle_in_reach(tool: String = "") -> Dictionary:
	if g.place.in_building():
		return {}
	var reach := tuning.num("clearing.reach_tiles")
	var front := g.place.park_tile() + g.facing_vector()
	var best := {}
	var best_d := INF
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := g.place.park_tile() + Vector2i(dx, dy)
			var ob := obstacle_at(t)
			if ob.is_empty():
				continue
			if tool != "" and content.row("obstacles", ob["id"])["tool"] != tool:
				continue
			var d := g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d > reach + 0.5:
				continue
			if t == front:
				d -= 1.0
			if d < best_d:
				best_d = d
				best = ob
	return best


## A tool with nothing to work on: beside a barrier that no tool shifts, why
## it's shut (tracker #237), else the line given.
func _nothing_for_it(line: String) -> void:
	var shut := g.regions.shut_line(g.place.park_pos(), tuning.num("world.interact_reach_tiles"))
	g.tell(shut if shut != "" else content.text(line))


func _set_cleared(origin: Vector2i, id: String, on: bool) -> void:
	var kind := world.object_at(origin)
	var size: Array = world.object_type(kind).get("size", [1, 1]) if kind != "" else [1, 1]
	for dy in int(size[1]):
		for dx in int(size[0]):
			world.set_cleared(origin + Vector2i(dx, dy), on)
	if on:
		cleared[origin] = id
	else:
		cleared.erase(origin)
	clearing_progress.erase(origin)
	g.land_changed_at(origin)


## One action on the obstacle in reach. Each obstacle needs its own tool and
## takes its set number of actions, each costing time and energy.
func clear_obstacle() -> Dictionary:
	if g.home_life._day_off_refuses():
		return {"ok": false, "reason": "day_off"}
	var ob := obstacle_in_reach()
	if ob.is_empty():
		_nothing_for_it("msg_nothing_to_clear")
		return {"ok": false, "reason": "nothing"}
	var row := content.row("obstacles", ob["id"])
	var what := content.text(row["name"])
	var tool: String = row["tool"]
	if not g.backpack.has(tool):
		g.tell(content.text("msg_clear_need_tool", {"tool": content.item_name(tool).to_lower(), "what": what}))
		return {"ok": false, "reason": "no_tool"}
	var key := "clearing." + str(ob["id"])
	var origin: Vector2i = ob["origin"]
	var done := int(clearing_progress.get(origin, 0)) + 1
	# Each obstacle's experience: a cut at a fallen trunk, or clearing brush.
	var action := "trunk_chop" if ob["id"] == "fallen_trunk" else "clear_brush"
	var total := tuning.integer(key + ".actions")
	if ob["id"] == "fallen_trunk":
		total = roundi(g.skills.value("trunk_actions", total))
	total = maxi(1, total)
	g.needs.spend(tuning.num(key + ".energy") * g.skills.energy_for(action))
	var finished := done >= total
	if ob["id"] == "fallen_trunk":
		g.skills.act(action)
	if finished:
		g.sites.around(func() -> void: _set_cleared(origin, ob["id"], true), [])
		if ob["id"] != "fallen_trunk":
			g.skills.act(action)
		g.tell(content.text("msg_cleared", {"what": what}))
		var gives: Dictionary = row.get("gives", {})
		for item: String in gives:
			var over := g.backpack.add(item, int(gives[item]))
			if over > 0:
				g.ground.to_ground(item, over)
		if row.has("looks"):
			g.wildlife.turn_up(str(row["looks"]), origin)
	else:
		clearing_progress[origin] = done
		g.tell(content.text("msg_clear_progress", {"what": what, "done": done, "total": total}))
	var minutes := float(tuning.integer(key + ".minutes"))
	if ob["id"] == "brush":
		minutes = g.skills.value("brush_minutes", minutes)
	if minutes > 0.0:
		g.home_life.work_minutes(roundi(minutes))
	g.rest._check_collapse()
	return {"ok": true, "id": ob["id"], "origin": origin, "done": done, "total": total, "cleared": finished}


func can_dig(t: Vector2i) -> bool:
	if not world.in_bounds(t) or world.is_solid(t) or dug.has(t):
		return false
	if g.jobs.spot_blocks_dig(t):
		return false
	var diggable: Array = tuning.value("trail.diggable")
	if not diggable.has(world.ground_at(t)):
		return false
	if not g.camping.camp.is_empty() and (g.camping.camp["bed"] == t or g.camping.camp["fire"] == t):
		return false
	return true


func _set_dug(t: Vector2i, on: bool) -> void:
	if on:
		dug[t] = true
		world.set_ground(t, "trail")
	else:
		dug.erase(t)
		world.set_ground(t, "")
	g.map.touch(t)
	g.land_changed_at(t)


## Digs the faced tile (and more, if tuned) into trail.
func dig() -> Dictionary:
	if g.place.in_building():
		return {"ok": false}
	if g.home_life._day_off_refuses():
		return {"ok": false, "reason": "day_off"}
	if not g.backpack.has("shovel"):
		g.tell(content.text("msg_dig_need_shovel"))
		return {"ok": false, "reason": "no_tool"}
	var made: Array[Vector2i] = []
	var t := g.place.park_tile() + g.facing_vector()
	if g.park.diggings.has(t):
		g.park.fill_digging(t)
		g.tell(content.text("msg_badger_dig_filled"))
		g.home_life.work_minutes(tuning.integer("trail.minutes"))
		return {"ok": true, "tiles": [t]}
	# Something buried here comes up first.
	if g.forage.magic_at(t) != "" and g.forage.has_magic(t, g.clock.absolute_day(), g.forage.forage_ctx()):
		return g.forage.dig_up(t)
	# Phase 6a: the shovel on trail widens it to cart trail.
	if world.ground_at(t) in ["trail", "boards"] and not g.vehicles.is_cart_trail(t):
		var wide := g.vehicles.widen(t, g.facing_vector())
		if wide.is_empty():
			g.tell(content.text("msg_cant_dig"))
			return {"ok": false, "reason": "here"}
		g.needs.spend(tuning.num("trail.energy") * g.skills.value("dig_energy", 1.0) * g.skills.energy_for("dig_tile"))
		g.skills.act("dig_tile", wide.size())
		g.tell(content.text("fb_widened"))
		g.home_life.work_minutes(tuning.integer("trail.minutes"))
		g.rest._check_collapse()
		return {"ok": true, "tiles": wide}
	var ground := world.ground_at(t)
	var dug_out := func() -> void:
		for i in g.forage.dig_tiles():
			if not can_dig(t):
				break
			_set_dug(t, true)
			made.append(t)
			t += g.facing_vector()
	var joined := g.sites.around(dug_out, made)
	if made.is_empty():
		g.tell(content.text("msg_cant_dig"))
		return {"ok": false, "reason": "here"}
	g.needs.spend(tuning.num("trail.energy") * g.skills.value("dig_energy", 1.0) * g.skills.energy_for("dig_tile"))
	g.skills.act("dig_tile", made.size())
	if not joined:
		g.tell(content.text("msg_dug"))
	g.wildlife.turn_up("dig", made[0], ground)
	g.home_life.work_minutes(tuning.integer("trail.minutes"))
	g.rest._check_collapse()
	return {"ok": true, "tiles": made}


## Lays a stretch of boardwalk on the faced tile, on boggy ground or shallows.
## It counts as trail.
func lay_boardwalk() -> bool:
	if g.place.in_building() or g.home_life._day_off_refuses():
		return false
	var t := g.place.park_tile() + g.facing_vector()
	var on: Array = tuning.value("trail.boardwalk_on")
	if not world.in_bounds(t) or world.is_solid(t) or boardwalk.has(t) or not on.has(world.ground_at(t)) or g.forage.magic_at(t) != "":
		g.tell(content.text("msg_boardwalk_bad_spot"))
		return false
	if not g.backpack.remove("boardwalk", 1):
		return false
	# Shallows are waded, so boards over them join nothing that wasn't.
	var wet := world.ground_at(t) == "shallows"
	var joined := g.sites.around(func() -> void: _set_boardwalk(t, true), [] if wet else [t])
	g.needs.spend(tuning.num("trail.boardwalk_energy") * g.skills.energy_for("boardwalk"))
	g.skills.act("boardwalk")
	if not joined:
		g.tell(content.text("msg_boardwalk_laid"))
	g.home_life.work_minutes(tuning.integer("trail.boardwalk_minutes"))
	g.rest._check_collapse()
	return true


func _set_boardwalk(t: Vector2i, on: bool) -> void:
	if on:
		boardwalk[t] = true
		world.set_ground(t, "boards")
	else:
		boardwalk.erase(t)
		world.set_ground(t, "")
	g.map.touch(t)
	g.land_changed_at(t)
