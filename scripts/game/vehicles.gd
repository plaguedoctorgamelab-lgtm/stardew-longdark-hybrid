class_name Vehicles
extends RefCounted
## Phase 6a (Phase 6 Spec, sections 1 to 3): the far bank's ways and
## seasons.
##
## - The canoe, built at Dusk River Landing, or by the old bridge before that
##   is open. It goes on any open water from
##   spring to autumn: fast downstream on the river, slow upstream, and not
##   upstream at all in the spring melt.
## - The cart, found broken at the Old Logging Camp and mended. It drives
##   only on cart trail: the old logging road, and any trail the ranger
##   widens with the shovel. Three times walking speed.
## - Troll Badger Bridge's toll box: a snack a day for the badgers below.
## - Seasons change the land: the melt floods the fords for the first week
##   of spring (from the second year: the first is the ranger's first week); summer's low water opens a ford on the river; Skull Lake
##   freezes from the 7th of winter and the river's ice crossing from the
##   14th; the high trails are snowed in all winter.

var _s: WeakRef
var content: ContentDB
var tuning: Tuning
var canoe_pos: Vector2 = Vector2.INF # where the canoe waits, on the water
var cart_pos: Vector2 = Vector2.INF  # where the cart is parked
var railcar_pos: Vector2 = Vector2.INF  # Site Jobs Rework: where the railcar stands on the rails
var widened: Dictionary = {}         # tiles the ranger widened to cart trail
var toll_day: int = -1               # the day the toll was last paid
var grumbled_day: int = -1
var _laid: Dictionary = {}         # crossings laid on this save's land
const WATER := ["deep_water", "shallows", "lake"]
const SPANS := 3                  # the footbridge at the south end of the river (M3 piece 4); the boards over the swamp are as many
var _over_water: Dictionary = {}    # their tiles that were water: a canoe goes under
var _at_block: bool = false          # stopped at what blocks the line, and told so
var _baked_cart: Dictionary = {}
var _line: Array = []              # the railway's pieces, west to east (world.json's rail_line)
var _pushed: float = 0.0           # which way it was last pushed
var _roll: float = 0.0             # how fast the railcar rolls, in tiles a second: east is more than 0
var _flow: PackedVector2Array = PackedVector2Array()


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	for v: Array in session.world.meta.get("cart_trail", []):
		_baked_cart[Vector2i(int(v[0]), int(v[1]))] = true
	_line = session.world.meta["rail_line"]
	for v: Array in session.world.meta.get("river_flow", []):
		_flow.append(Vector2(float(v[0]), float(v[1])))


func s() -> GameSession:
	return _s.get_ref()


func _point(name: String) -> Vector2:
	var pts: Dictionary = s().world.meta.get("trail_job_points", {})
	if not pts.has(name):
		return Vector2.INF
	var v: Array = pts[name]
	return Vector2(float(v[0]) + 0.5, float(v[1]) + 0.5)


func has_canoe() -> bool:
	return s().jobs.unlocks.has("canoe")


func has_cart() -> bool:
	return s().jobs.unlocks.has("cart")


## Site Jobs Rework (0.11.3): Hollowpine Halt's railcar, built from four pieces.
func has_railcar() -> bool:
	return s().jobs.unlocks.has("railcar") or s().jobs.spots_done.has("halt_railcar")


## Whether the track lies on a tile (it is two tiles tall; the gravel either
## side of it is no part of the way).
func is_rail(t: Vector2i) -> bool:
	return s().world.ground_at(t) == "railbed"


# --- the railway (the railway rework, 0.11.93) ------------------------------------------

## The row the middle of the track is at, at x, in tiles: level, but for its
## curves, one smooth S each. Past either end, or over the river, the nearest.
func rail_y(x: float) -> float:
	var y := float(_line[0][2])
	for p: Array in _line:
		if x < float(p[0]):
			break
		y = lerpf(float(p[2]), float(p[3]), smoothstep(float(p[0]), float(p[1]), x))
	return y


## How steep the line is at x: rows down for each tile east.
func rail_slope(x: float) -> float:
	return rail_y(x + 0.5) - rail_y(x - 0.5)


## A spot on the middle of the track, as near x as the railcar can stand.
func on_the_rails(x: float) -> Vector2:
	var half := tuning.num("railway.car_half_tiles")
	var at := clampf(x, float(_line[0][0]) + half, float(_line[-1][1]) - half)
	return Vector2(at, rail_y(at))


## Whether the track is there and clear at x: both its rails.
func rail_open(x: float) -> bool:
	if x < float(_line[0][0]) or x >= float(_line[-1][1]):
		return false
	for side: float in [-tuning.num("railway.rail_out_tiles"), tuning.num("railway.rail_out_tiles")]:
		var t := Vector2i(floori(x), floori(rail_y(x) + side))
		if not is_rail(t) or s().world.is_solid(t):
			return false
	return true


## Whether the track is open from the railcar's middle to its bumper, with
## its middle at x and going one way. All of that half counts: a car from an
## older game can stand with a shut gate under it.
func _way_clear(x: float, way: float) -> bool:
	var half := tuning.num("railway.car_half_tiles")
	var probe := tuning.num("railway.probe_tiles")
	var out := 0.0
	while out < half:
		if not rail_open(x + way * out):
			return false
		out += probe
	return rail_open(x + way * half)


## The railcar for real_delta seconds, pushed left or right (or not: it rolls
## to a stop). Returns where it is now: always on the middle of the track.
func roll(push: float, delta: float) -> Vector2:
	var way := signf(push) if absf(push) >= tuning.num("railway.push_least") else 0.0
	_pushed = way if way != 0.0 else _pushed
	var full := speed(Vector2.RIGHT)
	_roll = move_toward(_roll, way * full, full / tuning.num("railway.seconds_to_full") * delta)
	var x := s().place.park_pos().x
	var left := absf(_roll) * delta
	var half := tuning.num("railway.car_half_tiles")
	var grain := tuning.num("railway.probe_tiles")
	while left > 0.0:
		var by := signf(_roll) * minf(left, grain)
		if not _way_clear(x + by, signf(_roll)):
			grain /= 2.0      # right up to it, then stop
			if grain > tuning.num("railway.stop_within_tiles"):
				continue
			_roll = 0.0
			break
		x += by
		left -= absf(by)
	return Vector2(x, rail_y(x))


func rolling() -> float:
	return _roll


## What stops the railcar just past its front, going one way: a line that
## says why, or "" with the way clear.
func why_stopped(way: float) -> String:
	var from := s().place.park_pos().x
	var out := 0.0
	while out < tuning.num("railway.car_half_tiles") + tuning.num("railway.look_ahead_tiles"):
		out += tuning.num("railway.probe_tiles")
		if not rail_open(from + way * out):
			return _why_shut(from + way * out)
	return ""


func _why_shut(x: float) -> String:
	var g := s()
	if x < float(_line[0][0]) or x >= float(_line[-1][1]):
		return content.text("rw_line_end")
	for side: float in [-tuning.num("railway.rail_out_tiles"), tuning.num("railway.rail_out_tiles")]:
		var t := Vector2i(floori(x), floori(rail_y(x) + side))
		if not g.land.obstacle_at(t).is_empty():
			return content.text("nl_line_blocked")
		var shut := g.jobs.shut_at(t)
		if shut != "":
			return content.text(shut)
		if not is_rail(t):
			for v: Array in g.world.meta["crossing_gap"]:
				if Vector2i(int(v[0]), int(v[1])) == t:
					return content.text("rw_track_cut")
			return content.text("rw_no_bridge")
	return content.text("rw_in_the_way")


# --- the land's seasons ---------------------------------------------------------------

## What the season does to the land today.
func land_state() -> Dictionary:
	var c := s().clock
	var t: Dictionary = tuning.value("far_bank.seasons")
	# The river is a border: its ford and its ice join the Northern Line to
	# Skull Lake North, so neither is there until both are open.
	var river := s().regions.is_open("northern_line") and s().regions.is_open("skull_lake_north")
	return {
		# The first spring is the ranger's first week: no melt to cut them off.
		"melt": c.year >= 2 and c.season == 0 and c.day <= int(t["melt_days"]),
		"low_water": c.season == 1 and river,
		"frozen": c.season == 3 and c.day >= int(t["freeze_day"]),
		"ice_crossing": river and c.season == 3 and c.day >= int(t["ice_crossing_day"]),
		"snowed": c.season == 3,
	}


## Sets the land for today. Returns whether anything changed.
func apply_land() -> bool:
	return s().world.set_land_season(land_state())


## The high trails close for the winter: a ranger who slept above the snow
## comes down to the station, or they'd be shut in till spring. So does one
## who had crossed the river into a region not yet open: its gate is locked,
## and the way over has gone. Returns the line to say, or "" when nothing
## holds them.
func come_down() -> String:
	var at := s().place.park_pos()
	var line := _home_by_river()
	if line != "":
		return line
	# The river itself is nobody's walls: a ranger in the canoe stays in it.
	if not s().place.in_town() and s().place.riding != "canoe" and (s().regions.is_shut(at) or s().regions.over_the_river(at)):
		s().rest._put_in_bed(Home.STATION)
		return content.text("sk_south_shut" if s().regions.region_at(at) == "skull_lake_south" else "fb_river_came_back")
	if not _shut_in_by_snow():
		return ""
	s().rest._put_in_bed(Home.STATION)
	return content.text("fb_snow_came_down")


## Until the lake's side is open, or the last span joins it to the swamp, the canoe is the only way in or out of the
## country south of it. Whoever would be left there without it (it's put away
## for the winter, or on the other side) comes home with it; and one left down
## there with its ranger back up here is brought up to them (0.11.91).
func _home_by_river() -> String:
	var g := s()
	if not has_canoe() or g.regions.is_open("skull_lake_north") or g.jobs.spots_done.has("span_2") or not g.regions.is_open("skull_lake_south"):
		return ""
	var south := not g.place.in_town() and g.regions.region_strict(g.place.park_pos()) == "skull_lake_south"
	var canoe_south := canoe_pos != Vector2.INF and canoe_pos.y > g.jobs.spot_pos("river_boom").y
	if g.place.riding == "canoe" or south == canoe_south and (not south or canoe_season()):
		return ""
	canoe_pos = Vector2.INF
	place_new()
	if not south:
		return content.text("ss_canoe_back")
	g.rest._put_in_bed(Home.STATION)
	return content.text("ss_home_by_river")


## Whether the ranger's ground is a small pocket with snowed-in trail at its
## edge and no way to the rest of the park.
func _shut_in_by_snow() -> bool:
	var g := s()
	if not bool(land_state()["snowed"]) or g.place.in_town():
		return false
	var from := g.place.park_tile()
	if g.place.in_building():
		if not g.structures.ids().has(g.place.building()):
			return false
		from = Vector2i(g.door_front(g.place.building()))
	var most := tuning.integer("far_bank.snow_pocket_tiles")
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var head := 0
	var snow := false
	while head < queue.size():
		var t := queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := t + d
			if seen.has(n):
				continue
			if g.world.is_solid(n):
				snow = snow or g.world.ground_at(n) == "trail_snowed"
				continue
			seen[n] = true
			queue.append(n)
		if queue.size() > most:
			return false
	return snow


# --- Troll Badger Bridge ------------------------------------------------------------------

func bridge_mended() -> bool:
	return s().jobs.spots_done.has("bridge_mend")


## The crossings built on this save: the mended bridge's boards and the
## trestle's deck, laid over the water, and the rails through the trail that
## had buried them.
func apply_bridge() -> void:
	_lay_crossing("bridge_mend", "bridge_gap")
	_lay_crossing("trestle_deck", "trestle_gap")
	_lay_crossing("level_crossing", "crossing_gap")
	_lay_crossing("ford_set", "ford_gap")
	for i in SPANS:
		_lay_crossing("span_%d" % i, "span_gap_%d" % i)
		_lay_crossing("board_%d" % i, "board_gap_%d" % i)
	_lay_crossing("lick_deck", "lick_gap")
	if s().regions.is_open("river_and_swamp"):
		_lay_gap("low_water")
	if not _laid.has("ferry") and s().jobs.spots_done.has("ferry_raft"):
		_laid["ferry"] = true   # the trails join over the water now
		s().sites.reach_changed()


func _lay_crossing(spot_id: String, gap: String) -> void:
	if s().jobs.spots_done.has(spot_id):
		_lay_gap(gap)


func _lay_gap(gap: String) -> void:
	var g := s()
	if _laid.has(gap):
		return
	_laid[gap] = true
	for v: Array in g.world.meta.get(gap, []):
		var t := Vector2i(int(v[0]), int(v[1]))
		if g.world._raw_ground(t) in WATER:
			_over_water[t] = true
		g.world.set_ground(t, str(v[2]) if v.size() > 2 else "boards")
		g.map.touch(t)
		g.land_changed_at(t)


func toll_box_pos() -> Vector2:
	return _point("toll_box") if bridge_mended() else Vector2.INF


## X at the toll box: the first snack in the pack goes in, once a day.
func pay_toll() -> String:
	var g := s()
	if toll_day == g.clock.absolute_day():
		return content.text("fb_toll_paid_already")
	for i in g.backpack.slots.size():
		var item := g.backpack.item_at(i)
		if item == "":
			continue
		var kind := str(content.row("items", item).get("kind", ""))
		if kind == "food" or item in (tuning.value("far_bank.toll_trash") as Array):
			g.backpack.remove(item, 1)
			toll_day = g.clock.absolute_day()
			g.creatures.add_points("troll_badgers", tuning.integer("far_bank.toll_points"))
			return content.text("fb_toll_paid", {"item": content.item_name(item).to_lower()})
	return content.text("fb_toll_nothing")


## Crossing without paying: a badger clears its throat, once a day.
func _check_toll() -> void:
	var g := s()
	if not bridge_mended() or g.place.in_town() or g.place.in_building():
		return
	var day := g.clock.absolute_day()
	if toll_day == day or grumbled_day == day:
		return
	var box: Array = g.world.meta.get("far_bank_box", [])
	if box.is_empty() or g.place.park_pos().x < float(box[0]) + 24.0:
		return
	if g.place.park_pos().distance_to(_point("toll_box")) < 12.0:
		grumbled_day = day
		g.tell(content.text("fb_toll_grumble"))


# --- the cable ferry (M3 piece 3) -----------------------------------------------------------

## Its two banks, north then south, or none until its deck is built.
func ferry_ends() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if s().jobs.spots_done.has("ferry_raft"):
		for v: Array in s().world.meta["ferry_landings"]:
			out.append(Vector2(float(v[0]) + 0.5, float(v[1]) + 0.5))
	return out


## The bank within reach (0 north, 1 south), or -1.
func ferry_bank(pos: Vector2, reach: float) -> int:
	var ends := ferry_ends()
	for i in ends.size():
		if pos.distance_to(ends[i]) <= reach + s().jobs.spot_slack():
			return i
	return -1


## Pulls the raft over to the other bank, the ranger on it.
func cross_ferry(from: int) -> String:
	s().place.travel({"map": Place.PARK, "pos": ferry_ends()[1 - from]}, "ferry")
	s().pass_minutes(tuning.integer("skull_lake_north.ferry_minutes"))
	return content.text("sk_ferry_over")


## The bank a trail goes on from, for a trail tile at the ferry: how the
## walks that follow the trails get over. (-1, -1) for any other tile.
func ferry_over(t: Vector2i) -> Vector2i:
	var ends := ferry_ends()
	for i in ends.size():
		if Vector2i(ends[i]) == t:
			return Vector2i(ends[1 - i])
	return Vector2i(-1, -1)


# --- heavy loads -----------------------------------------------------------------------------

## Whether the railcar stands close enough to a place to load or unload.
func railcar_near(pos: Vector2) -> bool:
	return has_railcar() and railcar_pos != Vector2.INF and railcar_pos.distance_to(pos) <= tuning.num("skull_lake_north.load_reach_tiles")


## Why a spot worked by rail can't be yet, or "": the railcar isn't
## alongside, or has no room for what the spot gives.
func rail_refusal(id: String, gives: Dictionary) -> String:
	if not railcar_near(s().jobs.spot_pos(id)) or not railcar_near(s().place.park_pos()):
		return content.text("sk_too_heavy")
	for it: String in gives:
		if s().regions.railcar_bed.room_for(it) < int(gives[it]):
			return content.text("sk_no_room")
	return ""


# --- cart trail ----------------------------------------------------------------------------

func is_cart_trail(t: Vector2i) -> bool:
	return _baked_cart.has(t) or widened.has(t)


## What a trail tile is drawn as: a pair of wheel ruts down the middle of the
## cart trail where it runs straight a few tiles, and plain trail elsewhere
## (on a slant the ruts would break into scraps).
func rut_ground(t: Vector2i) -> String:
	var g := _rut_way(t)
	if g == "trail":
		return g
	var way := Vector2i.RIGHT if g == "cart_trail_across" else Vector2i.DOWN
	var least := tuning.integer("look.rut_least_tiles")
	var n := 1
	for side: Vector2i in [way, -way]:
		var u := t + side
		while n < least and _rut_way(u) == g:
			n += 1
			u += side
	return g if n >= least else "trail"


## The ruts tile t would have as the middle of the road, or "trail".
func _rut_way(t: Vector2i) -> String:
	if not is_cart_trail(t):
		return "trail"
	var up := _cart_run(t, Vector2i.UP)
	var down := _cart_run(t, Vector2i.DOWN)
	var left := _cart_run(t, Vector2i.LEFT)
	var right := _cart_run(t, Vector2i.RIGHT)
	if up + down <= left + right:
		return "cart_trail_across" if up - down in [0, 1] else "trail"
	return "cart_trail" if left - right in [0, 1] else "trail"


## How many cart trail tiles run on from t one way, up to a few.
func _cart_run(t: Vector2i, way: Vector2i) -> int:
	var n := 0
	while n < tuning.integer("look.rut_reach_tiles") and is_cart_trail(t + way * (n + 1)):
		n += 1
	return n


## The shovel on trail: widens it to cart trail, the faced tile and one
## either side of it. Returns the tiles made cart trail.
func widen(t: Vector2i, facing: Vector2i) -> Array[Vector2i]:
	var g := s()
	var out: Array[Vector2i] = []
	var side := Vector2i(facing.y, facing.x)
	for d: Vector2i in [Vector2i.ZERO, side, -side]:
		var u := t + d
		if is_cart_trail(u):
			continue
		var ground := g.world.ground_at(u)
		if ground != "trail" and ground != "boards":
			if not g.land.can_dig(u):
				continue
			g.land._set_dug(u, true)
		widened[u] = true
		out.append(u)
		g.map.touch(u)
		g.land_changed_at(u)
	return out


# --- getting in and out ------------------------------------------------------------------

func is_water(t: Vector2i) -> bool:
	return s().world.ground_at(t) in WATER


func canoe_season() -> bool:
	return s().clock.season != 3


## The vehicle within reach, "canoe" or "cart", or "".
func in_reach(pos: Vector2, reach: float) -> String:
	if s().place.riding != "":
		return ""
	if has_canoe() and canoe_pos != Vector2.INF and pos.distance_to(canoe_pos) <= reach + 0.8:
		return "canoe"
	if has_cart() and cart_pos != Vector2.INF and pos.distance_to(cart_pos) <= reach + 0.8:
		return "cart"
	# It's three tiles long: beside any of it will do.
	if has_railcar() and railcar_pos != Vector2.INF and pos.distance_to(Vector2(clampf(pos.x, railcar_pos.x - 1.0, railcar_pos.x + 1.0), railcar_pos.y)) <= reach + 0.8:
		return "railcar"
	return ""


func board(kind: String) -> String:
	var g := s()
	if kind == "canoe":
		if not canoe_season():
			return content.text("fb_canoe_winter")
		g.place.travel({"map": Place.PARK, "pos": canoe_pos, "riding": kind}, kind)
		g.facts.put("first_canoe", true)
		return content.text("fb_canoe_in")
	if kind == "cart":
		g.place.travel({"map": Place.PARK, "pos": cart_pos, "riding": kind}, kind)
		g.facts.put("first_cart", true)
		return content.text("fb_cart_in")
	if kind == "railcar":
		_roll = 0.0
		railcar_pos = on_the_rails(railcar_pos.x)
		g.place.travel({"map": Place.PARK, "pos": railcar_pos, "riding": kind}, kind)
		return content.text("fb_railcar_in")
	return ""


## Steps out onto the nearest open ground beside the ranger. The vehicle
## stays where it is.
func leave() -> String:
	var g := s()
	var here := g.place.park_pos()
	var t := g.place.park_tile()
	var best := Vector2.INF
	# Off the railcar it's down beside the track, not along it.
	var order: Array[Vector2i] = [Vector2i(0, 1) if g.place.riding == "railcar" else g.facing_vector()]
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		order.append(d)
	for k in 2:
		for d: Vector2i in order:
			var u := t + d * (k + 1)
			if not g.world.is_solid(u) and not is_water(u):
				best = Vector2(u) + Vector2(0.5, 0.5)
				break
		if best != Vector2.INF:
			break
	if best == Vector2.INF:
		return content.text("fb_no_room_out")
	if g.place.riding == "canoe" and (g.regions.is_shut(best) or g.regions.over_the_river(best)):
		return content.text("fb_shut_bank")
	var was := g.place.riding
	if was == "canoe":
		canoe_pos = here
	elif was == "railcar":
		railcar_pos = here
		_roll = 0.0
	else:
		cart_pos = here
	g.place.travel({"map": Place.PARK, "pos": best, "riding": ""}, was)
	return content.text("fb_" + was + "_out")


## The railcar stands aside for the ghost train: down off the rails, on the
## gravel beside them. Getting on sets it back.
func off_the_line() -> void:
	if not has_railcar() or railcar_pos == Vector2.INF or s().regions.region_at(railcar_pos) != "northern_line":
		return
	for dy in tuning.integer("northern_line.aside_tiles"):
		var t := Vector2i(railcar_pos.floor()) + Vector2i(0, dy)
		if s().world.ground_at(t) == "gravel":
			railcar_pos = Vector2(t) + Vector2(0.5, 0.5)
			return


## What the vehicle can't go through.
func blocks(t: Vector2i) -> bool:
	var g := s()
	if g.place.riding == "canoe":
		return g.world.is_blocked(t) or not is_water(t) and not _over_water.has(t)
	if g.place.riding == "cart":
		return g.world.is_solid(t) or not is_cart_trail(t)
	if g.place.riding == "railcar":
		return not is_rail(t)
	return g.world.is_solid(t)


## The river's flow where the ranger is: a unit vector, or zero away from it.
func flow_at(pos: Vector2) -> Vector2:
	var best := -1
	var bd := tuning.num("far_bank.canoe_current_reach")
	for i in _flow.size() - 1:
		var d := pos.distance_to(_flow[i])
		if d < bd:
			bd = d
			best = i
	if best < 0 or not is_water(Vector2i(floori(pos.x), floori(pos.y))):
		return Vector2.ZERO
	return (_flow[best + 1] - _flow[best]).normalized()


## Tiles a second in the vehicle, going in direction dir.
func speed(dir: Vector2) -> float:
	var g := s()
	var walk := tuning.num("movement.trail_speed_tiles")
	if g.place.riding == "cart" or g.place.riding == "railcar":
		var greased := g.place.riding == "railcar" and g.sites.sites_open.has("handcar_shed")
		return walk * tuning.num("far_bank.cart_speed") * (tuning.num("skull_lake_north.greased_speed") if greased else 1.0)
	var sp := walk * tuning.num("far_bank.canoe_speed")
	var f := flow_at(g.place.park_pos())
	if f == Vector2.ZERO:
		return sp
	var along := dir.normalized().dot(f)
	var melt := bool(land_state()["melt"])
	if along > 0.3:
		return sp * tuning.num("far_bank.canoe_downstream") * (tuning.num("far_bank.melt_downstream") if melt else 1.0)
	if along < -0.3:
		return 0.0 if melt else sp * tuning.num("far_bank.canoe_upstream")
	return sp


## Once a vehicle is unlocked it waits at its place.
func place_new() -> void:
	if has_canoe() and canoe_pos == Vector2.INF:
		canoe_pos = _point("canoe_put_in")
		if not s().sites.sites_open.has("river_landing"):   # built by the old bridge, on the near bank
			var near: Array = tuning.value("far_bank.canoe_near_put_in")
			canoe_pos = Vector2(float(near[0]) + 0.5, float(near[1]) + 0.5)
	if has_cart() and cart_pos == Vector2.INF:
		cart_pos = _point("cart")
	if has_railcar() and railcar_pos == Vector2.INF:
		railcar_pos = on_the_rails(_point("railcar").x)


## Each frame.
func update() -> void:
	place_new()
	apply_bridge()
	_check_toll()
	var g := s()
	# Indoors, in town, asleep elsewhere or carried home by a rescue: the
	# vehicle stays where it was left.
	if g.place.riding != "" and (g.place.in_building() or g.place.in_town() or blocks(g.place.park_tile())):
		g.place.ride("")
	# The vehicle goes where the ranger drives it.
	if g.place.riding == "canoe":
		canoe_pos = g.place.park_pos()
	elif g.place.riding == "cart":
		cart_pos = g.place.park_pos()
	elif g.place.riding == "railcar":
		railcar_pos = g.place.park_pos()
	_check_line()
	# The canoe is put away for winter: off the water with you.
	if g.place.riding == "canoe" and not canoe_season():
		g.tell(leave())


## The railcar has come up to what stops it: say why, once each time.
func _check_line() -> void:
	var g := s()
	var why := ""
	if g.place.riding == "railcar" and _roll == 0.0 and _pushed != 0.0:
		why = why_stopped(_pushed)
	if why != "" and not _at_block:
		g.tell(why)
	if why != "":
		_at_block = true
	elif g.place.riding != "railcar" or why_stopped(_pushed) == "":
		_at_block = false


# --- saving -------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var w := []
	for t: Vector2i in widened:
		w.append([t.x, t.y])
	return {
		"canoe": [canoe_pos.x, canoe_pos.y] if canoe_pos != Vector2.INF else [],
		"cart": [cart_pos.x, cart_pos.y] if cart_pos != Vector2.INF else [],
		"railcar": [railcar_pos.x, railcar_pos.y] if railcar_pos != Vector2.INF else [],
		"widened": w, "toll_day": toll_day,
	}


func from_dict(d: Dictionary) -> void:
	var c: Array = d["canoe"]
	canoe_pos = Vector2(float(c[0]), float(c[1])) if c.size() == 2 else Vector2.INF
	var k: Array = d["cart"]
	cart_pos = Vector2(float(k[0]), float(k[1])) if k.size() == 2 else Vector2.INF
	var rc: Array = d["railcar"]
	railcar_pos = Vector2(float(rc[0]), float(rc[1])) if rc.size() == 2 else Vector2.INF
	widened = {}
	for v: Array in d["widened"]:
		widened[Vector2i(int(v[0]), int(v[1]))] = true
	toll_day = int(d["toll_day"])
	grumbled_day = -1
	_roll = 0.0
	_pushed = 0.0
	_laid = {}
	_over_water = {}


func new_game() -> void:
	canoe_pos = Vector2.INF
	cart_pos = Vector2.INF
	railcar_pos = Vector2.INF
	widened = {}
	toll_day = -1
	grumbled_day = -1
	_roll = 0.0
	_pushed = 0.0
	_laid = {}
	_over_water = {}
