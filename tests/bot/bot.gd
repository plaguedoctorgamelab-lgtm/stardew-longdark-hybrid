class_name Bot
extends RefCounted
## Player Bot Spec, Stage 2 (TESTING_PLAN T2): a player-legal bot. It only
## does what a player can do, through BotDriver: walk, X, C, hold an item,
## answer a box, eat, sleep. It finds its way with A* over the place it's in
## (the park, a building, the town street, a town room), prefers trails as a
## player would, looks after itself, and fails loudly when it gets stuck,
## writing a dump that F1's "Load test failure" opens.

const DT := 1.0 / 60.0
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const MAX_NODES := 250000

var s: GameSession
var d: BotDriver
var seed_value: int
var name := "bot"
var rng := RandomNumberGenerator.new()

## Settings.
var turbo := false          # bigger time slices once proved the same as real speed
var keep_alive := true      # eat and warm up before the bars run out
var trace := false          # print where it is as it walks (probes)
var style := "steady"
var park_name := "Bot Hollow"   # carved on the sign on day 1

## What happened.
var failed := ""            # why the run failed, or ""
var actions: Array[String] = []
var path_log: Array = []    # tiles walked, for the dump
var frames := 0
var replans := 0
var walked_tiles := 0.0
var dump_dir := ""


func _init(session: GameSession, seed_v: int = 1, bot_name: String = "bot") -> void:
	s = session
	seed_value = seed_v
	name = bot_name
	rng.seed = seed_v
	d = BotDriver.new(session)


## Setup is over: from here only verbs (debug calls are counted as a fail).
func start() -> void:
	d.started = true
	act("start seed %d style %s" % [seed_value, style])


func act(what: String) -> void:
	var line := "%s %s" % [_when(), what]
	actions.append(line)
	if actions.size() > 400:
		actions = actions.slice(-400)


func _when() -> String:
	var m := s.clock.minute
	return "d%d %02d:%02d" % [s.clock.absolute_day(), m / 60, m % 60]


func ok() -> bool:
	return failed == ""


## Time to head home: set by the runner each evening (a far walk leaves
## earlier). Solvers stop their loops once it's late.
var home_by := 22 * 60


func late() -> bool:
	# Cold out in the park counts as late: stop and go warm up.
	if s.needs.warmth < 45.0 and space() == "park":
		return true
	return bed_late()


## Bedtime, less the walk home (with a margin: night and rough ground are
## slower than the estimate). Checked every half hour of game time.
var bed_at := 23 * 60
var _home_checked := -1000


## The nearest open building with a bed: the station, or a cabin out in the
## park, as a player far out at dusk would choose.
func home() -> String:
	var best := "ranger_station"
	if space().begins_with("inside:"):
		return space().trim_prefix("inside:") if _has_bed(space().trim_prefix("inside:")) else best
	var near := nearest_open(func(id: String) -> bool: return _has_bed(id))
	return near if near != "" else best


## The open building with the shortest walk that `fits`, or "". By the walk
## there, not as the crow flies: a ridge or the river can make the nearer one
## the longer way.
func nearest_open(fits: Callable) -> String:
	var best := ""
	var best_walk := INF
	for id: String in s.structures.ids():
		if not s.structures.is_open(id) or not fits.call(id):
			continue
		if s.place.park_pos().distance_to(s.door_front(id)) >= best_walk:
			continue
		var path := plan(s.door_front(id), 1.0)
		if not path.is_empty() and path.size() < best_walk:
			best_walk = path.size()
			best = id
	return best


func _has_bed(id: String) -> bool:
	return s.interiors.has(id) and not (s.interiors[id] as InteriorLayout).find("bed").is_empty() and not s.regions.flooded(id)


func bed_late() -> bool:
	var m := s.clock.minute
	if m < 5 * 60:
		return true
	var now := s.clock.absolute_day() * 1440 + m
	if m < 15 * 60:
		home_by = bed_at
	elif now - _home_checked >= 30:
		_home_checked = now
		home_by = bed_at
		if space() == "park":
			var path := plan(s.door_front(home()), 1.0)
			home_by = bed_at - int(estimate(path) * game_minutes_per_second() * 1.5) - 30
	return m >= home_by


## Fails the run with a reason and writes the dump.
var working := false     # on a job's step, which winter's shut trails may put off
var snow_shut := false   # that step's way was shut by the snow
var night_work := false  # that step is done at night: the late start is meant
var tomorrow := false    # that step's walk was too long to begin so late in the day


var side_job := false    # on a job the main way doesn't wait for
var gave_up := ""        # why that job was left


func fail(reason: String) -> bool:
	if failed != "":
		return false
	if tomorrow and working:
		return false   # nothing is wrong: it's only late
	# A small job it has no way to do is left alone; being stuck never is.
	if side_job and not ["stuck", "replanned", "walk to", "no way"].any(func(w: String) -> bool: return reason.begins_with(w)):
		gave_up = reason
		act("leaving it: " + reason)
		return false
	failed = reason
	act("FAIL " + reason)
	write_dump()
	return false


# --- the place the ranger is in -------------------------------------------------

## "park", "inside:<id>", "town", "room:<id>"
func space() -> String:
	if s.place.in_town():
		return "room:" + s.place.town_room() if s.place.town_room() != "" else "town"
	return "inside:" + s.place.building() if s.place.in_building() else "park"


func pos() -> Vector2:
	return s.place.pos()


func tile() -> Vector2i:
	var p := pos()
	return Vector2i(floori(p.x), floori(p.y))


func _solid_fn() -> Callable:
	if s.place.in_town_room():
		return (s.shops.rooms[s.place.town_room()] as InteriorLayout).is_solid
	if s.place.in_town():
		return s.town.is_solid
	if s.place.in_building():
		return (s.interiors[s.place.building()] as InteriorLayout).is_solid
	return s.vehicles.blocks if s.place.riding != "" else s.world.is_solid


func _cost(t: Vector2i) -> float:
	if space() != "park":
		return 1.0
	var table: Dictionary = s.tuning.value("movement.ground_speed")
	return 1.0 / maxf(0.2, float(table.get(s.world.ground_at(t), 0.8)))


## Can the ranger's box stand on this tile? (Its centre, and its neighbours
## within the box: 0.6 wide fits in one tile.)
func standable(t: Vector2i, solid: Callable = Callable()) -> bool:
	if not solid.is_valid():
		solid = _solid_fn()
	return not solid.call(t)


# --- finding the way ------------------------------------------------------------

# --- the park's walkable tiles, in Godot's own grid A* (native, quick) -------

var _astar: AStarGrid2D = null
var _grid_rect := Rect2i()
var _grid_dirty := true
var _grid_wired := false


func _grid_wire() -> void:
	if _grid_wired:
		return
	_grid_wired = true
	s.land.tree_changed.connect(_grid_tile)
	s.land_changed.connect(_grid_tile)
	s.finds.land_season_changed.connect(func() -> void: _grid_dirty = true)
	s.jobs.spots_changed.connect(func() -> void: _grid_dirty = true)   # a gate opened, a tree over the line


func _grid_build() -> void:
	_grid_wire()
	_grid_rect = s.world.baked_bounds()
	if _astar == null:
		_astar = AStarGrid2D.new()
	_astar.region = _grid_rect
	_astar.cell_size = Vector2.ONE
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_astar.update()
	for y in range(_grid_rect.position.y, _grid_rect.end.y):
		for x in range(_grid_rect.position.x, _grid_rect.end.x):
			_grid_tile_set(Vector2i(x, y))
	_grid_dirty = false


func _grid_tile_set(t: Vector2i) -> void:
	if s.world.is_solid(t):
		_astar.set_point_solid(t, true)
	else:
		_astar.set_point_solid(t, false)
		var table: Dictionary = s.tuning.value("movement.ground_speed")
		_astar.set_point_weight_scale(t, 1.0 / maxf(0.2, float(table.get(s.world.ground_at(t), 0.8))))


func _grid_tile(t: Vector2i) -> void:
	if _grid_dirty or _astar == null or not _grid_rect.has_point(t):
		return
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var u := t + Vector2i(dx, dy)
			if _grid_rect.has_point(u):
				_grid_tile_set(u)


## A* over the park with AStarGrid2D: to the goal tile nearest the target
## that has a way; a few goal tiles are tried.
func _plan_park(target: Vector2, goals: Dictionary) -> Array[Vector2i]:
	if _grid_dirty:
		_grid_build()
	var from := tile()
	var out: Array[Vector2i] = []
	if not _grid_rect.has_point(from):
		return out
	# The ranger can stand in a tile the grid calls solid (a can set down
	# on their own tile): let A* start there.
	var was_solid := _astar.is_point_solid(from)
	_astar.set_point_solid(from, false)
	var order := goals.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (Vector2(a) + Vector2(0.5, 0.5)).distance_to(bot_pos_cache) < (Vector2(b) + Vector2(0.5, 0.5)).distance_to(bot_pos_cache))
	var tried := 0
	for gt: Vector2i in order:
		if not _grid_rect.has_point(gt) or _astar.is_point_solid(gt):
			continue
		tried += 1
		var ids := _astar.get_id_path(from, gt)
		if not ids.is_empty():
			for k in range(1, ids.size()):
				out.append(ids[k])
			if out.is_empty():
				out.append(from)
			break
		if tried >= 4:
			break
	_astar.set_point_solid(from, was_solid)
	return out


var bot_pos_cache := Vector2.ZERO


## A* from the ranger's tile to any tile within reach of target (never the
## target itself unless reach is 0). Returns tiles, or [] if there's no way.
func plan(target: Vector2, reach: float) -> Array[Vector2i]:
	var solid := _solid_fn()
	var from := tile()
	var goal_t := Vector2i(floori(target.x), floori(target.y))
	# The tiles that would do: standable and within reach. None: no way, at
	# once (a spot in deep water asked from too close).
	var goals := {}
	var rr := ceili(reach) + 1
	for dy in range(-rr, rr + 1):
		for dx in range(-rr, rr + 1):
			var t := goal_t + Vector2i(dx, dy)
			if (Vector2(t) + Vector2(0.5, 0.5)).distance_to(target) <= reach and not solid.call(t):
				goals[t] = true
	if reach <= 0.0:
		goals = {goal_t: true} if not solid.call(goal_t) else {}
	if goals.is_empty():
		return [] as Array[Vector2i]
	if space() == "park" and s.place.riding == "":
		bot_pos_cache = pos()
		var fast := _plan_park(target, goals)
		if fast.is_empty() and not _grid_dirty:
			# The land may have changed in a way no signal said: look again.
			_grid_dirty = true
			fast = _plan_park(target, goals)
		return fast
	var heap: Array = []   # [f, g, tile]
	var g_of := {from: 0.0}
	var prev := {}
	_push(heap, [_h(from, target), 0.0, from])
	var seen := 0
	var best_end := Vector2i(-99999, -99999)
	while not heap.is_empty():
		var top: Array = _pop(heap)
		var c: Vector2i = top[2]
		var g: float = top[1]
		if g > float(g_of.get(c, INF)) + 0.0001:
			continue
		var cp := Vector2(c) + Vector2(0.5, 0.5)
		if goals.has(c):
			best_end = c
			break
		seen += 1
		if seen > MAX_NODES:
			break
		for dv: Vector2i in DIRS:
			var n := c + dv
			if solid.call(n):
				continue
			# No cutting corners: both sides of a diagonal must be open.
			if dv.x != 0 and dv.y != 0 and (solid.call(Vector2i(c.x + dv.x, c.y)) or solid.call(Vector2i(c.x, c.y + dv.y))):
				continue
			var step := (1.4142 if dv.x != 0 and dv.y != 0 else 1.0) * _cost(n)
			var ng := g + step
			if ng < float(g_of.get(n, INF)):
				g_of[n] = ng
				prev[n] = c
				_push(heap, [ng + _h(n, target), ng, n])
	var out: Array[Vector2i] = []
	if best_end.x == -99999:
		return out
	var t := best_end
	while t != from:
		out.push_front(t)
		t = prev[t]
	if out.is_empty():
		out.append(from)
	return out


## A little greedy (x1.4): far quicker over the big map, and still close to
## the best way, as a player who knows the land would go.
func _h(t: Vector2i, target: Vector2) -> float:
	return (Vector2(t) + Vector2(0.5, 0.5)).distance_to(target) * 1.4


func _push(heap: Array, e: Array) -> void:
	heap.append(e)
	var i := heap.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if float(heap[p][0]) <= float(e[0]):
			break
		heap[i] = heap[p]
		i = p
	heap[i] = e


func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	var i := 0
	var n := heap.size()
	while true:
		var l := 2 * i + 1
		if l >= n:
			break
		var r := l + 1
		var m := l if r >= n or float(heap[l][0]) <= float(heap[r][0]) else r
		if float(heap[m][0]) >= float(last[0]):
			break
		heap[i] = heap[m]
		i = m
	heap[i] = last
	return top


## How long a planned walk should take at normal speed, in real seconds.
func estimate(path: Array[Vector2i]) -> float:
	var sp := s.tuning.num("movement.trail_speed_tiles")
	var t := 0.0
	var p := tile()
	for n: Vector2i in path:
		t += Vector2(n - p).length() * _cost(n) / sp
		p = n
	return t


## A long way: the map's trail travel, if it's quicker than walking there.
func _by_map(target: Vector2, path: Array[Vector2i], why: String) -> bool:
	if s.place.riding != "" or too_cold():
		return false
	var best := ""
	var quickest := estimate(path) * game_minutes_per_second() * 0.9
	var places := s.travel.travel_places()
	for o: Dictionary in s.travel.travel_options():
		var there: Vector2 = places[o["id"]]
		var took := float(o["minutes"]) + there.distance_to(target) * s.travel.travel_minutes_per_tile() * 1.8
		if took < quickest:
			quickest = took
			best = str(o["id"])
	if best == "" or (working and not to_bed and not night_work and s.clock.minute >= 17 * 60 and s.clock.minute + quickest > 24 * 60):
		return false
	var was := pos()
	act("the map: the trail to %s, for %s" % [best, why])
	var went := d.travel(best)
	after_frame()
	d.close_all()
	return went and space() == "park" and pos().distance_to(target) < was.distance_to(target)


# --- the verbs ------------------------------------------------------------------

## Walks to a standable tile within reach of target in the current place.
## Returns false (and fails the run) when stuck or there's no way.
func walk_to(target: Vector2, reach: float = 1.0, why: String = "") -> bool:
	if not ok():
		return false
	if pos().distance_to(target) <= reach and standable(tile()):
		return true
	var here_space := space()
	var path := plan(target, reach)
	if path.is_empty():
		if soft_routes:
			act("no way to %s (reach %.1f) %s: trying elsewhere" % [target, reach, why])
			return false
		if working and bool(s.vehicles.land_state()["snowed"]):
			snow_shut = true   # the high trails are shut for the winter: a job for spring
			act("no way to %s in the snow %s: leaving it" % [target, why])
			return false
		return fail("no way from %s %s to %s (reach %.1f) %s" % [here_space, tile(), target, reach, why])
	if here_space == "park" and path.size() > 150 and _by_map(target, path, why):
		return walk_to(target, reach, why)
	# Nobody sets off in the evening on a walk that ends after midnight.
	if working and not to_bed and not night_work and here_space == "park" and s.clock.minute >= 17 * 60 and path.size() > 40 \
			and s.clock.minute + estimate(path) * game_minutes_per_second() * 1.2 > 24 * 60:
		tomorrow = true
		act("too late to set off (%d tiles) %s: tomorrow" % [path.size(), why])
		return false
	act("walk %s -> %s (%d tiles) %s" % [tile(), path[-1], path.size(), why])
	var budget := maxf(20.0, estimate(path) * 3.0)
	var spent := 0.0
	var replan_here := 0
	var last_tile := tile()
	var still_min := 0.0
	var i := 0
	while i < path.size():
		if not ok():
			return false
		if space() != here_space:
			# Walked through a door: the place changed under us.
			act("now in %s" % space())
			return true
		var goal := Vector2(path[i]) + Vector2(0.5, 0.5)
		var to := goal - pos()
		if to.length() < 0.25:
			i += 1
			continue
		var dt := DT * (8.0 if turbo else 1.0)
		# Never step past the tile's centre (big turbo slices overshot).
		var sp := maxf(0.1, s.speed_tiles_per_second() if s.place.riding == "" else s.vehicles.speed(to.normalized()))
		dt = minf(dt, maxf(DT * 0.25, (to.length() - 0.05) / sp))
		d.step(to.normalized(), dt)
		frames += 1
		spent += dt
		after_frame()
		if here_space == "park" and too_cold():
			var was_day := s.clock.absolute_day()
			fire_stop()
			if s.clock.absolute_day() != was_day or going_in:
				return false   # slept by the fire, or a blizzard: a new plan
			last_tile = tile()
			still_min = 0.0
		if trace and frames % 20 == 0:
			print("    trace %s pos %s goal %s dt %.4f t %s still %.1f" % [_when(), pos(), goal, dt, tile(), still_min])
		# The stuck detector.
		# Game minutes stood on one tile, from the time passed (the clock
		# itself moves in 10-minute ticks).
		var now_t := tile()
		if now_t != last_tile:
			path_log.append(now_t)
			if path_log.size() > 2000:
				path_log = path_log.slice(-2000)
			walked_tiles += 1.0
			last_tile = now_t
			still_min = 0.0
		else:
			still_min += dt * game_minutes_per_second()
		if still_min >= 3.0:
			replans += 1
			replan_here += 1
			if replan_here > 20:
				return fail("replanned more than 20 times walking to %s" % target)
			var again := plan(target, reach)
			if again.is_empty():
				return fail("stuck at %s for 3 game minutes walking to %s, and no way on" % [tile(), target])
			path = again
			i = 0
			still_min = 0.0
			if replan_here > 3:
				return fail("stuck at %s for 3 game minutes walking to %s" % [tile(), target])
		if spent > budget:
			return fail("walk to %s took over 3 times the estimate (%.0f s)" % [target, spent])
		if s.rest.collapse_count > 0 and s.place.building() != "" and here_space == "park":
			return true
	return true


## Goes to a point in any place: "park", "inside:<structure>", "town" or
## "room:<shop>", through doors, the town gate and the street as a player
## would (a table of doors until O2's map registry). Then walks to target.
func go(place: String, target: Vector2, reach: float = 1.0, why: String = "") -> bool:
	for hop in 8:
		if not ok():
			return false
		var cur := space()
		if cur == place:
			return walk_to(target, reach, why)
		if cur.begins_with("inside:"):
			var lay: InteriorLayout = s.interiors[s.place.building()]
			if not _walk_onto(Vector2(lay.door_tile) + Vector2(0.5, 0.5), "out of " + s.place.building()):
				return false
		elif cur.begins_with("room:"):
			var room: InteriorLayout = s.shops.rooms[s.place.town_room()]
			if not _walk_onto(Vector2(room.door_tile) + Vector2(0.5, 0.5), "out of " + s.place.town_room()):
				return false
		elif cur == "town":
			if place.begins_with("room:"):
				var b: Dictionary = s.town.building(place.substr(5))
				var door := Vector2(float(b["door"][0]) + 0.5, float(b["door"][1]) + 1.0)
				if not walk_to(door, 0.9, "to the door of " + place.substr(5)):
					return false
				x("the door of " + place.substr(5))
				if space() == cur:
					return fail("couldn't go in to %s (%s)" % [place.substr(5), _last_message()])
			else:
				# East along the street, out through the park road's end.
				var guard := 0
				while ok() and s.place.in_town() and guard < 60 * 120:
					var to := Vector2(s.town.exit_x + 1.0, s.town.entry.y) - pos()
					if pos().distance_to(Vector2(s.town.exit_x - 1.0, s.town.entry.y)) > 1.5 and guard == 0:
						if not walk_to(Vector2(s.town.exit_x - 1.0, s.town.entry.y), 1.0, "to the park road"):
							return false
					d.step(Vector2(1, 0) if to.length() < 3.0 else to.normalized())
					frames += 1
					guard += 1
					after_frame()
				if s.place.in_town():
					return fail("couldn't walk out of town")
		elif cur == "park":
			if place == "town" or place.begins_with("room:"):
				if not walk_to(s.visit.gate_front(), 0.8, "to the town gate"):
					return false
				var guard := 0
				while ok() and not s.place.in_town() and guard < 240:
					d.step(Vector2(-1, 0))
					frames += 1
					guard += 1
					after_frame()
				# X by the gate may pick up stones lying there first: press
				# again, as a player would, then walk on through.
				for tryn in 6:
					if s.place.in_town() or not ok():
						break
					for n in 30:
						if s.place.in_town():
							break
						d.step(Vector2(-1, 0))
						frames += 1
						after_frame()
					if not s.place.in_town():
						x("the town gate")
				if not s.place.in_town():
					return fail("the town gate didn't let me through (%s)" % _last_message())
			elif place.begins_with("inside:"):
				var id := place.substr(7)
				if not walk_to(s.door_front(id), 0.9, "to the door of " + id):
					return false
				hold_nothing()
				for tryn in 4:
					x("the door of " + id)
					if space() != cur:
						break
					# Something else took the press (a creature's hint): step to the door again.
					d.step(Vector2(0, -1), DT * 2.0)
				if space() == cur:
					return fail("couldn't go in to %s (%s; waiting: '%s')" % [id, _last_message(), s.pending_confirm])
	return fail("couldn't find the way to %s" % place)


## Finds someone in town (the street or a room) and talks: reads each line,
## answers each beat with its first (highlighted) choice, then picks `pick`
## from the row if it's there, else Bye. Returns false if they can't be found.
func talk_with(person: String, pick: String = "") -> bool:
	if not s.place.in_town():
		if not go("town", s.town.entry, 1.0, "to town for " + person):
			return false
	var where := s.place.town_room()
	var p: Variant = null
	if where != "":
		var inroom: Dictionary = s.shops.people_in(where)
		if inroom.has(person):
			p = (inroom[person] as Dictionary).get("pos", null) if inroom[person] is Dictionary else inroom[person]
	elif s.town.people.has(person):
		p = s.town.people[person].get("pos", null)
	if p == null:
		return fail("couldn't see %s in town" % person)
	if not walk_to(p, 1.0, "to " + person):
		return false
	hold_nothing()
	var to := (p as Vector2) - pos()
	d.step(Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y)), 0.0001)
	x("talk to " + person)
	for n in 30:
		if not d.said.is_empty():
			d.read_line()
			continue
		if not d.pending_choice.is_empty():
			var opts: Array = d.pending_choice.get("options", [])
			var choice := str(opts[0].get("id", "")) if not opts.is_empty() else ""
			for o: Dictionary in opts:
				if bool(o.get("default", false)):
					choice = str(o["id"])
			act("answer %s: %s" % [d.pending_choice.get("kind", ""), choice])
			d.choose(choice)
			continue
		break
	var row := d.talk_row(person)
	for r: Dictionary in row:
		if pick != "" and str(r["id"]).begins_with(pick):
			act("pick %s" % r["id"])
			d.talk(person, str(r["id"]))
			for n in 10:
				if d.said.is_empty() and d.pending_choice.is_empty():
					break
				if not d.said.is_empty():
					d.read_line()
				elif not d.pending_choice.is_empty():
					var opts2: Array = d.pending_choice.get("options", [])
					d.choose(str(opts2[0].get("id", "")) if not opts2.is_empty() else "")
			break
	d.bye()
	d.close_all()
	return true


## Goes as near as it can get: within 1.1 tiles, else 2, 3.5 or 6 (a spot
## in the water or the trees is reached from its edge).
## While set, a walk with no route returns false instead of failing the run
## (searching a rumor circle: some points are in water or rock).
var soft_routes := false


## go_near, but a point with no way to it is skipped, not a failure.
func try_go_near(place: String, target: Vector2, why: String = "") -> bool:
	soft_routes = true
	var r := go_near(place, target, why)
	soft_routes = false
	return r


func go_near(place: String, target: Vector2, why: String = "") -> bool:
	var solid := _solid_fn() if space() == place else (s.world.is_solid if place == "park" else Callable())
	for r: float in [1.1, 2.0, 3.5, 6.0]:
		# The nearest reach with a standable tile in it.
		if solid.is_valid():
			var any := false
			var gt := Vector2i(floori(target.x), floori(target.y))
			var rr := ceili(r) + 1
			for dy in range(-rr, rr + 1):
				for dx in range(-rr, rr + 1):
					var t := gt + Vector2i(dx, dy)
					if not any and (Vector2(t) + Vector2(0.5, 0.5)).distance_to(target) <= r and not solid.call(t):
						any = true
			if not any:
				continue
		return go(place, target, r, why)
	return go(place, target, 6.0, why)


## Walks onto an exact tile (a door's way out).
func _walk_onto(target: Vector2, why: String) -> bool:
	var here := space()
	if not walk_to(target, 0.0, why):
		return false
	var guard := 0
	while ok() and space() == here and guard < 120:
		var to := target - pos()
		d.step(to.normalized() if to.length() > 0.05 else Vector2(0, 1))
		guard += 1
		after_frame()
	return ok()


func _last_message() -> String:
	return d.messages[-1] if not d.messages.is_empty() else "no message"


## Game minutes that pass in a real second at normal speed.
func game_minutes_per_second() -> float:
	return s.tuning.num("time.minutes_per_step") / s.tuning.num("time.real_seconds_per_step")


## Stands still for a moment (lets the world move).
func idle(seconds: float = 1.0) -> void:
	var n := int(seconds / DT)
	for k in n:
		d.step(Vector2.ZERO, DT * (8.0 if turbo else 1.0))
		frames += 1
		after_frame()


## Stand still until a game time today (or the next day if it's passed).
## When to leave where it is to be at `target` by `minute`, with an hour to spare.
func leave_for(target: Vector2, minute: int) -> int:
	var from := s.place.park_pos() if space() == "park" else s.door_front(home())
	var tiles := from.distance_to(target) * 1.5
	return clampi(minute - 60 - int(tiles * s.travel.travel_minutes_per_tile() * 1.4), 7 * 60, minute)


func wait_until(minute: int) -> void:
	act("wait until %02d:%02d" % [minute / 60, minute % 60])
	var day := s.clock.absolute_day()
	var guard := 0
	while ok() and (s.clock.absolute_day() == day and s.clock.minute < minute) and guard < 200000:
		d.step(Vector2.ZERO, DT * 8.0)
		frames += 1
		guard += 1
		after_frame()


func x(why: String = "") -> void:
	act("X " + why)
	d.x()
	after_frame()


func c(why: String = "") -> void:
	act("C " + why)
	d.c()
	after_frame()


## Hold an item (put it on the bar, press its number). False if not in pack.
func hold(item: String) -> bool:
	if s.selected_item() == item:
		return true
	var slot := d.to_bar(item)
	if slot < 0:
		return false
	d.pick_slot(slot)
	act("hold " + item)
	return s.selected_item() == item


## Hold nothing in hand (an empty bar slot), for X with empty hands.
func hold_nothing() -> void:
	for i in s.crafting.bar_slots():
		if s.backpack.item_at(i) == "":
			d.pick_slot(i)
			return


# --- after every frame: the screens and looking after itself -------------------

func after_frame() -> void:
	# The night scene and the carving card are watched and filled in.
	if d.night_due:
		act("watch the night scene")
		d.watch_night()
	if d.scene != "":
		d.watch_scene()
	if d.naming:
		var r := d.carve(park_name)
		act("carve the park's name: %s" % r)
	# A yes/no left up blocks X (interact does nothing while one waits):
	# the open-a-site and sleep ones are answered where they're asked;
	# anything else gets "no", as a player closing it would.
	if s.pending_confirm.begins_with("build_spot:"):
		act("yes to " + s.pending_confirm)
		d.confirm(true)
	if s.pending_confirm != "" and (s.pending_confirm != "sleep" or space() == "park") and not s.pending_confirm in ["open_site", "sign_place"]:
		act("no to " + s.pending_confirm)
		d.confirm(false)
	if keep_alive and space() == "park":
		_look_after()


var _ate_at := -1


func _look_after() -> void:
	var now := s.clock.absolute_day() * 1440 + s.clock.minute
	if s.needs.energy < 30.0 and now - _ate_at > 30:
		var food := best_food()
		if food != "":
			_ate_at = now
			act("eat " + food)
			d.eat(food)


# --- a fire in the cold (Mark, 27 Dec) --------------------------------------------

const BLIZZARD_AT := 60.0      # in a blizzard: go in below this
const BLIZZARD_REACH := 120.0  # minutes to a door, or it's a fire after all
var going_in := false
const FIRE_AT := 30.0          # stop on a walk below this (the first warning is at 40)
const WARM_ENOUGH := 80.0
const FIRE_WOOD := 4           # firewood to carry in the cold months
var shelter_minutes := 30.0    # a door this close is better than a fire
var fires := 0
var fire_nights: Array[int] = []
var _by_fire := false
var to_bed := false            # on the way to bed: a fire is where the night is spent
var _fire_checked := -1000


## Cold enough to stop a walk, with the means to light a fire here.
func too_cold() -> bool:
	return keep_alive and not _by_fire and s.needs.warmth < (BLIZZARD_AT if blizzard() else FIRE_AT) and s.place.riding == "" and s.camping.could_light_fire()


## A fire barely holds its own in a blizzard: a player goes in and waits.
func blizzard() -> bool:
	return s.current_weather() == "blizzard"


## Into the nearest open building till it's warm and the blizzard has passed.
func wait_indoors() -> void:
	going_in = false
	var best := nearest_open(func(id: String) -> bool: return s.interiors.has(id))
	if best == "":
		return
	act("a blizzard: into %s" % best)
	_by_fire = true   # no stops on the way in
	var lay: InteriorLayout = s.interiors[best]
	if go("inside:" + best, Vector2(lay.door_tile) + Vector2(0.5, -0.5), 2.0, "out of the blizzard"):
		var guard := 0
		while ok() and guard < 900 and (blizzard() or s.needs.warmth < 90.0) and s.clock.minute < 22 * 60:
			idle(1.0)
			guard += 1
	_by_fire = false


## Minutes to the nearest open door, INF if there's none.
func minutes_to_shelter() -> float:
	var id := nearest_open(func(q: String) -> bool: return s.interiors.has(q))
	return INF if id == "" else estimate(plan(s.door_front(id), 1.0)) * game_minutes_per_second()


## On a walk: the fire, unless a door is close. Looked at every 20 minutes.
func fire_stop() -> void:
	var now := s.clock.absolute_day() * 1440 + s.clock.minute
	if now - _fire_checked < 20:
		return
	_fire_checked = now
	if blizzard() and not to_bed and minutes_to_shelter() <= BLIZZARD_REACH:
		going_in = true
		return
	if s.needs.warmth >= 15.0 and minutes_to_shelter() <= shelter_minutes:
		return
	light_fire()


## Lays out the bedroll and lights a fire with what's in the pack, warms up,
## packs up and goes on. Late at night it sleeps there. False if it can't.
func light_fire() -> bool:
	if not s.camping.could_light_fire() or s.place.riding != "":
		return false
	var roll := s.tool_in_pack("bedroll")
	# Clear of a building's door first: X there is the door, not the bedroll.
	for id: String in s.structures.ids():
		if to_bed and s.door_front(id).distance_to(pos()) < 3.0:
			_by_fire = true
			walk_to(s.door_front(id) + Vector2(0, 6), 2.0, "clear of the door, to camp")
	_by_fire = true
	var lit := false
	for dir: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		d.step(dir, 0.0001)
		if hold(roll):
			c("light a fire (warmth %d)" % int(s.needs.warmth))
		if not s.camping.camp.is_empty():
			lit = true
			break
	if lit:
		fires += 1
		var m := s.clock.minute
		# Work that waits for the night goes on once warm: only bedtime sleeps.
		if to_bed or m >= 23 * 60 or m < 5 * 60:
			_sleep_by_fire()
		else:
			var stop_at := s.clock.absolute_day() * 1440 + m + 180
			while ok() and s.needs.warmth < WARM_ENOUGH and s.clock.absolute_day() * 1440 + s.clock.minute < stop_at:
				idle(1.0)
		if not s.camping.camp.is_empty() and hold("hammer"):
			c("pack up the camp")
	_by_fire = false
	return lit


## Too far from any bed to be in it by 1:30: the bedroll, where it stands.
func too_far_for_bed() -> bool:
	if space() != "park" or not s.camping.could_light_fire():
		return false
	var m := s.clock.minute
	return m >= 21 * 60 and m + estimate(plan(s.door_front(home()), 1.0)) * game_minutes_per_second() * 1.4 > 25 * 60 + 30


func _sleep_by_fire() -> void:
	var day := s.clock.absolute_day()
	hold_nothing()
	act("X the bedroll")
	d.x()   # not x(): after_frame says no to a question asked outdoors
	if s.pending_confirm == "camp_sleep":
		d.confirm(true)
	after_frame()
	d.close_all()
	if s.clock.absolute_day() != day:
		fire_nights.append(day)
	else:
		act("couldn't sleep by the fire: " + _last_message())


## Cuts trees near by until there are n firewood in the pack.
func cut_firewood(n: int) -> void:
	if not s.backpack.has("axe") or space() != "park":
		return
	for tries in n:
		if s.backpack.count("firewood") >= n or not ok() or late():
			return
		var at := _near_tree()
		if at.x < 0 or not go("park", Vector2(at) + Vector2(0.5, 0.5), 1.1, "a tree for firewood"):
			return
		if hold("axe"):
			var to := Vector2(at) + Vector2(0.5, 0.5) - pos()
			d.step(Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y)), 0.0001)
			c("cut firewood")


## The nearest tree the axe can cut that has somewhere to stand by it.
func _near_tree() -> Vector2i:
	var here := tile()
	for r in range(1, 25):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var t := here + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != r or not s.land._is_choppable(t):
					continue
				if not plan(Vector2(t) + Vector2(0.5, 0.5), 1.1).is_empty():
					return t
	return Vector2i(-1, -1)


## The most filling food in the pack, or "".
func best_food() -> String:
	var best := ""
	var most := -1.0
	for i in s.backpack.size():
		var it := s.backpack.item_at(i)
		if it == "" or not s.content.has("foods", it):
			continue
		var e := float(s.content.row("foods", it).get("energy", 0))
		if e > most:
			most = e
			best = it
	return best


# --- the failure dump (T1.5) -----------------------------------------------------

## user://test_failures/<name>/: the save, the events log, the path and last
## 50 actions, and repro.txt.
func write_dump() -> void:
	dump_dir = "user://test_failures/%s" % name
	DirAccess.make_dir_recursive_absolute(dump_dir)
	# Written as the game writes a save, so F1's Load test failure opens it.
	SaveSystem.write(dump_dir + "/save.json", s.to_dict())
	_write(dump_dir + "/events.json", JSON.stringify(s.events, " "))
	var tail := actions.slice(-3000)
	_write(dump_dir + "/actions.txt", "\n".join(PackedStringArray(tail)))
	_write(dump_dir + "/messages.txt", "\n".join(PackedStringArray(d.messages.slice(-30))))
	var pl: Array = []
	for t: Vector2i in path_log.slice(-300):
		pl.append([t.x, t.y])
	_write(dump_dir + "/path.json", JSON.stringify(pl))
	_write(dump_dir + "/repro.txt", "test: %s\nseed: %d\nstyle: %s\nbuild: %s\nwhen: %s\nwhere: %s %s\nwhy: %s\n" % [
		name, seed_value, style, ProjectSettings.get_setting("application/config/version", "?"), _when(), space(), tile(), failed])


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
