class_name Sites
extends RefCounted
## Sites, the places to open (O3c piece c1, from GameSession): finding them,
## their steps, trail joins and signs, opening them, and the Site Jobs
## Rework's crates and short travel list.

signal trail_joined(site_id: String)   # a trail being built met another, or reached a place ("" if none)

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var sites_found: Dictionary = {}       # site id -> true
var sites_open: Dictionary = {}        # site id -> true
var site_overrides: Dictionary = {}    # "site:step" -> bool, debug only
var _reach_cache: Dictionary = {}   # "station" -> the tiles trail joins to the station, until the land changes


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


func site_for_structure(structure_id: String) -> String:
	for r: Dictionary in content.rows("sites"):
		if r["structure"] == structure_id:
			return r["id"]
	return ""


func site_pos(site_id: String) -> Vector2:
	return world.landmark_pos(content.row("sites", site_id)["landmark"])


## Where a site is entered: its building's door, or its spot if it has none.
func site_door(site_id: String) -> Vector2:
	var r := content.row("sites", site_id)
	if str(r["structure"]) != "":
		return g.door_front(r["structure"])
	return Vector2(float(r["spot"][0]) + 0.5, float(r["spot"][1]) + 0.5)


func _look_for_sites() -> void:
	if g.place.in_building():
		return
	var r := tuning.num("sites.find_radius_tiles")
	for row: Dictionary in content.rows("sites"):
		var id: String = row["id"]
		# Near its landmark or its door: the pond's landmark is mid-water, out
		# of reach from any shore (tracker #26).
		if sites_found.has(id):
			continue
		if g.place.park_pos().distance_to(site_pos(id)) <= r or g.place.park_pos().distance_to(site_door(id)) <= r:
			sites_found[id] = true
			g.jobs.mark_dirty()


## Whether a step of opening a site is done.
func site_step_done(site_id: String, step: String) -> bool:
	var key := site_id + ":" + step
	if site_overrides.has(key):
		return bool(site_overrides[key])
	var row := content.row("sites", site_id)
	match step:
		"find":
			return sites_found.has(site_id)
		"map":
			return g.map.is_landmark_mapped(row["landmark"])
		"reach":
			# Islands are reached by canoe or over the ice: no trail to join.
			if str(row.get("reach", "trail")) == "water":
				return sites_found.has(site_id)
			return site_reached(site_id)
		"repair":
			# Region Development Spec: a new site's own pieces built first.
			for sp: Variant in row.get("repair_spots", []):
				if not g.jobs.spots_done.has(str(sp)):
					return false
			return str(row["structure"]) == "" or g.structures.is_open(row["structure"])
		"sign":
			return site_signed(site_id)
		"settle":
			if row.has("settle"):
				return g.far.site_settled(site_id)
			return not bool(row.get("magic", false))
		"waits":
			# Its own work beyond the five steps, or a job it can't go ahead of.
			return g.conditions.test(str(row.get("waits", "")))
	return false


## True when the first five steps are done and the site can be declared open.
func site_ready(site_id: String) -> bool:
	for step in GameSession.SITE_STEPS:
		if not site_step_done(site_id, step):
			return false
	# One already open stays so: a wait only holds back the opening.
	return sites_open.has(site_id) or site_step_done(site_id, "waits")


## Whether unbroken trail, cleared of obstacles, joins the site's door to the
## station's door. A trail may ford water: a short wade through shallows
## between trail on both banks counts, a walk along a stream does not.
func site_reached(site_id: String, home: Dictionary = _home_reach()) -> bool:
	# One search from the station answers for every site. It walks the whole
	# trail, so it is kept until the land changes: the hints and "?" marks
	# ask several times a second.
	var grounds: Array = tuning.value("sites.reach_grounds")
	var start := Vector2i(site_door(site_id))
	if str(content.row("sites", site_id)["structure"]) == "":
		# A site with no building (the outlook, the pond) is reached when the
		# station's trail comes within a few tiles of its spot: its trail ends
		# at the post or cairn, not on the spot itself.
		var r := tuning.integer("sites.spot_reach_tiles")
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := start + Vector2i(dx, dy)
				if Vector2(t).distance_to(Vector2(start)) <= r and home.has(t):
					return true
		return false
	if world.is_solid(start) or not grounds.has(world.ground_at(start)):
		return false
	return home.has(start)


## Makes a change to the land's trails, and says so when they connect (Mark,
## 29 Dec): a place now joined to the park's trails by name, or the tiles
## `made` closing the way between two stretches. Returns whether they did.
func around(change: Callable, made: Array) -> bool:
	var was := _home_reach()
	change.call()
	var said := false
	for r: Dictionary in content.rows("sites"):
		var id := str(r["id"])
		if str(r.get("reach", "trail")) == "water" or not (sites_found.has(id) or g.map.is_landmark_mapped(str(r["landmark"]))):
			continue
		if site_reached(id) and not site_reached(id, was):
			said = true
			g.tell(content.text("msg_trail_joined_place", {"place": content.text(r["name"])}))
			trail_joined.emit(id)
	if not said and _closed_a_gap(made, was):
		said = true
		g.tell(content.text("msg_trail_joined"))
		trail_joined.emit("")
	return said


## Whether new tiles of trail lie between stretches that nothing else joins
## near by. A stretch of a tile or two is no trail yet, and all that could be
## walked to from home already (`was`) is one stretch: closing a loop is no news.
func _closed_a_gap(made: Array, was: Dictionary) -> bool:
	if made.is_empty():
		return false
	var box := Rect2i(made[0], Vector2i.ONE)
	for t: Vector2i in made:
		box = box.expand(t).expand(t + Vector2i.ONE)
	box = box.grow(tuning.integer("trail.join_look_tiles"))
	var least := tuning.integer("trail.join_least_tiles")
	var seen := {}
	for t: Vector2i in made:
		seen[t] = true
	var others := 0
	var home := 0
	for t: Vector2i in made:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if _stretch(t + d, seen, box) >= least:
				if was.has(t + d):
					home = 1
				else:
					others += 1
	return others + home > 1


## How many tiles of trail there are from a tile on, wading shallows, inside a
## box and off the tiles already `seen` (it adds its own).
func _stretch(from: Vector2i, seen: Dictionary, box: Rect2i) -> int:
	var queue: Array[Vector2i] = [from]
	var head := 0
	var n := 0
	while head < queue.size():
		var t := queue[head]
		head += 1
		if seen.has(t) or not box.has_point(t) or world.is_solid(t):
			continue
		var on_trail := _is_track(t)
		if not on_trail and world.ground_at(t) != "shallows":
			continue
		seen[t] = true
		n += int(on_trail)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			queue.append(t + d)
	return n


## The tiles trail joins to the station's door. South of the lake the trails
## start at the river landing, and no trail comes down to them from the rest of
## the park, so once that region is open its landing counts as joined (0.11.91).
## So does the landing on the swamp's dry side, a second start (0.11.94).
func _home_reach() -> Dictionary:
	if not _reach_cache.has("station"):
		var home := _trail_reach_from(Vector2i(g.door_front("ranger_station")))
		for by_water: Array in [["skull_lake_south", "south_landing"], ["river_and_swamp", "swamp_landing"]]:
			if g.regions.is_open(by_water[0]):
				for v: Array in world.meta[by_water[1]]:
					home.merge(_trail_reach_from(Vector2i(int(v[0]), int(v[1]))))
		_reach_cache["station"] = home
	return _reach_cache["station"]


## The open sites a job, a visitor or trail travel can send the ranger to: not
## one in a region still shut (an older game may have opened it before it moved).
func open_in_reach() -> Array[String]:
	var out: Array[String] = []
	for id: String in sites_open:
		if not g.regions.site_shut(id):
			out.append(id)
	return out


## The gap still to dig between the station's trail and a site's: {a, b},
## on an old trail its next gap (then what is left at either end), else the
## first on the way with the least to dig (_track_gap), else the nearest pair
## of tiles, a on trail joined to the station and b on the site's own trail
## (or its door), both in tiles. {} when the site is joined.
## Kept until the land changes, like the search behind it (tracker #2).
func trail_gap(site_id: String) -> Dictionary:
	if site_reached(site_id):
		return {}
	var key := "gap:" + site_id
	if _reach_cache.has(key):
		return _reach_cache[key]
	var home := _home_reach()
	# An old trail leads there: its first gap not yet dug, from this end.
	var along := home   # the trail to dig on from: the old one, once its gaps are dug
	var old_trail := false
	for old: Array in (world.meta.get("site_trails", {}).get(site_id, {}) as Dictionary).get("gaps", []):
		var near_end := _onto_track(Vector2i(int(old[0][0]), int(old[0][1])))
		var far_end := _onto_track(Vector2i(int(old[1][0]), int(old[1][1])))
		if not home.has(far_end) and not trail_joins(near_end, far_end, tuning.integer("sites.old_gap_margin_tiles")):
			_reach_cache[key] = {"a": near_end, "b": far_end}
			return _reach_cache[key]
		old_trail = true
		if not home.has(far_end):   # brush on the way: that's for clearing, not digging
			along = _trail_reach_from(far_end)
	# The rest of the way, an old trail's own start included: it may stop
	# short of the trail it leaves.
	var own := _track_gap(site_id, home)
	if own.has("found"):
		own.erase("found")
		if own.has("block"):
			_reach_cache["block:" + site_id] = own["block"]
			own.erase("block")
		_reach_cache[key] = own
		return own
	var door := Vector2i(site_door(site_id))
	var theirs := _trail_reach_from(door)
	if theirs.is_empty():
		theirs = {door: 0}
	var a := Vector2i(g.door_front("ranger_station"))
	var best := INF
	for t: Vector2i in along:
		var d := Vector2(t).distance_squared_to(Vector2(door))
		if d < best:
			best = d
			a = t
	if old_trail and sqrt(best) <= tuning.num("sites.spot_reach_tiles"):
		_reach_cache[key] = {}
		return {}
	var b := door
	best = INF
	for t: Vector2i in theirs:
		var d := Vector2(t).distance_squared_to(Vector2(a))
		if d < best:
			best = d
			b = t
	var gap := {"a": a, "b": b}
	_reach_cache[key] = gap
	return gap


## What still cuts a site off once its digging is done: the first tile of brush,
## trunk or rock on its way, from the park's side. (-1, -1) when it's joined, or
## there is digging to do first (0.11.92: the flags just vanished).
func trail_block(site_id: String) -> Vector2i:
	if site_reached(site_id) or not trail_gap(site_id).is_empty():
		return Vector2i(-1, -1)
	return _reach_cache.get("block:" + site_id, Vector2i(-1, -1))


## The first gap on the way to a site that needs the least digging, following
## the pieces of track there are (M3 piece 1: the Kiln Track stops three tiles
## short of the fire road, and again by the kiln). Brush on a track is for
## clearing, not digging, so it is looked through. {"found", "a", "b"};
## {"found"} when there is nothing to dig, and {} when no way over dry
## land with only a few tiles to dig is there.
func _track_gap(site_id: String, home: Dictionary) -> Dictionary:
	var ring := _track_ends(site_id)
	var from := {}   # tile -> the tile it was reached from, nearer the site
	for t: Vector2i in ring:
		from[t] = t
	for _n in tuning.integer("sites.track_dig_most") + 1:
		# Along the track costs nothing; off it, each tile is one to dig.
		var next := {}   # tile to dig -> the tile it was reached from
		var head := 0
		while head < ring.size():
			var t := ring[head]
			head += 1
			if home.has(t):
				return _first_gap(t, from)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := t + d
				if from.has(n) or (world.is_solid(n) and g.land.obstacle_at(n).is_empty()):
					continue
				if _is_track(n):
					from[n] = t
					ring.append(n)
				elif not next.has(n) and world.ground_at(n) != "shallows":
					next[n] = t
		ring = []
		for n: Vector2i in next:
			if not from.has(n):
				from[n] = next[n]
				ring.append(n)
	return {}


## The tile itself if it's trail, else the first trail tile beside it: an old
## trail's end can be laid a step off its trail, where no digging would join it.
func _onto_track(t: Vector2i) -> Vector2i:
	if _is_track(t):
		return t
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if _is_track(t + Vector2i(dx, dy)):
				return t + Vector2i(dx, dy)
	return t


func _is_track(t: Vector2i) -> bool:
	return (tuning.value("sites.reach_grounds") as Array).has(g.travel.trail_ground_at(t))


## Where a trail to a site may end: its door, or for a site with no building
## any trail near enough its spot (as site_reached asks).
func _track_ends(site_id: String) -> Array[Vector2i]:
	var door := Vector2i(site_door(site_id))
	var out: Array[Vector2i] = []
	if str(content.row("sites", site_id)["structure"]) == "":
		var r := tuning.integer("sites.spot_reach_tiles")
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := door + Vector2i(dx, dy)
				if Vector2(t).distance_to(Vector2(door)) <= r and _is_track(t):
					out.append(t)
	if out.is_empty():
		out.append(door)
	return out


## From a tile of the park's trails back to the site: the last tile of trail
## before the first stretch to dig, and the first after it.
func _first_gap(at: Vector2i, from: Dictionary) -> Dictionary:
	var a := at
	var t := at
	while from[t] != t:
		t = from[t]
		if _is_track(t):
			if absi(a.x - t.x) + absi(a.y - t.y) > 1:
				return {"found": true, "a": a, "b": t}
			a = t
	if a != t:
		return {"found": true, "a": a, "b": t}
	# Nothing to dig: the first thing on the way to clear, if any.
	t = at
	while true:
		if not g.land.obstacle_at(t).is_empty():
			return {"found": true, "block": t}
		if from[t] == t:
			break
		t = from[t]
	return {"found": true}


## Whether trail joins tile b to tile a, searching only near the two (for a
## gap a job asks to dig). margin is how far either side of the line to look.
func trail_joins(a: Vector2i, b: Vector2i, margin: int) -> bool:
	var key := "join:%d,%d:%d,%d" % [a.x, a.y, b.x, b.y]
	if _reach_cache.has(key):
		return bool(_reach_cache[key])
	var grounds: Array = tuning.value("sites.reach_grounds")
	var box := Rect2i(Vector2i(mini(a.x, b.x), mini(a.y, b.y)), Vector2i(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1)).grow(margin)
	var ok := false
	if grounds.has(g.travel.trail_ground_at(a)) and not world.is_solid(a):
		var seen := {a: true}
		var queue: Array[Vector2i] = [a]
		var head := 0
		while head < queue.size() and not ok:
			var t := queue[head]
			head += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := t + d
				if seen.has(n) or not box.has_point(n) or world.is_solid(n):
					continue
				var gnd := g.travel.trail_ground_at(n)
				if not grounds.has(gnd) and gnd != "shallows":
					continue
				seen[n] = true
				if n == b:
					ok = true
					break
				queue.append(n)
	_reach_cache[key] = ok
	return ok


## Whether trail from near one point comes within r tiles of another: the
## same test a site uses for being joined.
func trail_reach_near(from: Vector2, to: Vector2, r: int) -> bool:
	var start := Vector2i(-1, -1)
	var grounds: Array = tuning.value("sites.reach_grounds")
	var f := Vector2i(from)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var t := f + Vector2i(dx, dy)
			if start.x < 0 and grounds.has(world.ground_at(t)) and not world.is_solid(t):
				start = t
	if start.x < 0:
		return false
	var key := "from:%d,%d" % [start.x, start.y]
	if not _reach_cache.has(key):
		_reach_cache[key] = _trail_reach_from(start)
	var reach: Dictionary = _reach_cache[key]
	var tt := Vector2i(to)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var t := tt + Vector2i(dx, dy)
			if reach.has(t) and Vector2(t).distance_to(Vector2(tt)) <= r:
				return true
	return false


## Every tile joined to a by trail, boardwalk and short fords: {tile: run}.
func _trail_reach_from(a: Vector2i) -> Dictionary:
	var grounds: Array = tuning.value("sites.reach_grounds")
	var ford_max := tuning.integer("sites.ford_max_tiles")
	if world.is_solid(a) or not grounds.has(g.travel.trail_ground_at(a)):
		return {}
	var best := {a: 0}   # tile -> fewest shallows waded in a row to get there
	var queue: Array = [[a, 0]]
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var t: Vector2i = queue[head][0]
		var run: int = queue[head][1]
		head += 1
		for d in dirs:
			var n := t + d
			if world.is_solid(n):
				continue
			var gnd := g.travel.trail_ground_at(n)
			var r := 0
			if gnd == "shallows":
				r = run + 1
				if r > ford_max:
					continue
			elif not grounds.has(gnd):
				continue
			if not best.has(n) or int(best[n]) > r:
				best[n] = r
				queue.append([n, r])
		var over := g.vehicles.ferry_over(t)
		if over.x >= 0 and not best.has(over):
			best[over] = 0
			queue.append([over, 0])
	return best


## Whether a sign naming the site stands on trail near it.
func site_signed(site_id: String) -> bool:
	var landmark: String = content.row("sites", site_id)["landmark"]
	var r := tuning.num("sites.sign_distance_tiles")
	for t: Vector2i in g.signs.placed:
		if str(g.signs.placed[t]["place"]) == landmark and site_pos(site_id).distance_to(Vector2(t)) <= r:
			return true
	return false


func open_site(site_id: String) -> bool:
	if not site_ready(site_id):
		return false
	sites_open[site_id] = true
	g.talking.town_news.on_event("site_open:" + site_id, {"site": site_id})
	g.talking.give_card(site_id)
	g.pastimes.moment("site_opened", {"place": content.text(str(content.row("sites", site_id)["name"]))})
	g.map.mark_landmark(content.row("sites", site_id)["landmark"])
	g.jobs.update()
	return true


func site_lines() -> PackedStringArray:
	var out := PackedStringArray([content.text("site_list_title")])
	if sites_found.is_empty():
		out.append(content.text("site_none"))
		return out
	for row: Dictionary in content.rows("sites"):
		var id: String = row["id"]
		if not sites_found.has(id):
			continue
		var name := content.text(row["name"])
		if sites_open.has(id):
			out.append(content.text("site_open", {"name": name}))
			continue
		var parts: PackedStringArray = []
		for step in GameSession.SITE_STEPS:
			var label := content.text("site_step_" + step)
			if step == "repair" and str(row["structure"]) == "":
				label = content.text("site_step_repair_none")
			parts.append(content.text("site_step_done", {"name": label}) if site_step_done(id, step) else label)
		out.append(content.text("site_line", {"name": name, "steps": ", ".join(parts)}))
	return out


## A site opens by itself once all its work is done: there's no separate
## "declare it open" step any more.
func _auto_open_sites() -> void:
	if g.jobs == null:
		return
	for id: String in sites_found.keys():
		if sites_open.has(id) or not content.has("sites", id) or not site_ready(id):
			continue
		if open_site(id):
			g.tell(content.text("sj_site_opened", {"name": content.text(str(content.row("sites", id)["name"]))}))


## A supply crate in reach hands the ranger what a building's next repair
## step needs, when the pack alone falls short.
func _crate_to_pack_for(sid: String) -> void:
	var near := g.park.crates_near(g.place.park_pos(), tuning.num("site_jobs.crate_reach_tiles"))
	if near.is_empty() or g.structures.choose_step(sid, g.backpack) != "":
		return
	for st: Dictionary in g.structures.row(sid)["repair_steps"]:
		if g.structures.step_done(sid, str(st["id"])):
			continue
		var mats: Dictionary = g.structures.step_materials(sid, str(st["id"]))
		var ok := true
		for it: String in mats:
			var n := g.backpack.count(it)
			for inv: Inventory in near.values():
				n += inv.count(it)
			if n < int(mats[it]):
				ok = false
		if not ok:
			continue
		for it: String in mats:
			var short := int(mats[it]) - g.backpack.count(it)
			for inv: Inventory in near.values():
				if short <= 0:
					break
				var k := mini(short, inv.count(it))
				if k <= 0:
					continue
				var moved := k - g.backpack.add(it, k)
				inv.remove(it, moved)
				short -= moved
		return


## The station always; every opened site in the region the ranger is in; and in
## each other region the first site opened there (Mark's region rules).
func _travel_short_list(opts: Array) -> Array:
	var here := g.regions.region_at(g.place.park_pos())
	var first := {}   # region -> the first site opened there
	for id: String in sites_open:
		var region := g.regions.region_at(site_door(id))
		if not first.has(region):
			first[region] = id
	return opts.filter(func(o: Dictionary) -> bool:
		var id := str(o["id"])
		if id == "ranger_station":
			return true
		var region := g.regions.region_at(site_door(id))
		return region == here or first[region] == id)


## #173: picking up a lot of litter in a few days brings the Chief's note
## about the trail crew, once.
func _note_litter_picked() -> void:
	var day := g.clock.absolute_day()
	var log: Dictionary = g.facts.value("litter_days", {})
	log[str(day)] = int(log.get(str(day), 0)) + 1
	var days := tuning.integer("site_jobs.crew_nudge_days")
	var n := 0
	for k: String in log.keys():
		if int(k) <= day - days:
			log.erase(k)
		else:
			n += int(log[k])
	g.facts.put("litter_days", log)
	if bool(g.facts.value("crew_nudged", false)) or n < tuning.integer("site_jobs.crew_nudge_litter"):
		return
	for st: Dictionary in g.park.office.staff:
		if str(st["role"]) == "trail_crew":
			return
	g.facts.put("crew_nudged", true)
	g.show_note(content.text("msg_crew_nudge"))


## The trail crew's repair (each morning): one ordinary repair at a site whose
## crate holds what it needs, a building's step or a piece to build. Returns
## the place's name, or "".
func crew_repair() -> String:
	for site: String in g.park.crates.keys():
		var crate: Inventory = g.park.crates[site]
		if crate.is_empty() or not content.has("sites", site):
			continue
		var row := content.row("sites", site)
		var name := content.text(str(row["name"]))
		var sid := str(row.get("structure", ""))
		if sid != "" and not g.structures.is_open(sid):
			for st: Dictionary in g.structures.row(sid)["repair_steps"]:
				var step := str(st["id"])
				if g.structures.step_done(sid, step) or int(g.structures.progress[sid][step]) > 0:
					continue
				var mats: Dictionary = g.structures.step_materials(sid, step)
				if crate.has_all(mats):
					crate.remove_all(mats)
					g.structures.debug_complete_step(sid, step)
					g.jobs.mark_dirty()
					return name
		for sp: Variant in row.get("repair_spots", []):
			var id := str(sp)
			var r := g.jobs.spot_row(id)
			if r.is_empty() or not g.jobs.spot_open(id) or str(r.get("action", "")) != "hammer":
				continue
			var needs: Dictionary = r.get("needs", {})
			if needs.is_empty() or not crate.has_all(needs):
				continue
			crate.remove_all(needs)
			g.jobs.mark_spot_done(id)
			return name
	return ""


## How many of an item the ranger has anywhere: the pack, every building's
## chests, shelves and boxes, the supply crates and the vehicles' storage.
## (The railcar's plan counts the pieces got, wherever they're kept.)
func owned_anywhere(item: String) -> int:
	var n := g.backpack.count(item)
	var seen := {}
	for group: Dictionary in [g.structures.chests, g.structures.shelves, g.crafting.bench_boxes, g.park.crates]:
		for k: Variant in group:
			var inv: Inventory = group[k]
			if inv != null and not seen.has(inv):
				seen[inv] = true
				n += inv.count(item)
	for vk: String in ["cart", "canoe", "railcar"]:
		n += g.regions.storage_of(vk).count(item)
	for h: Home in [g.home] + g.shelter_homes.values():
		for id: String in h.trunks:
			n += (h.trunks[id] as Inventory).count(item)
	return n


## No site found.
func new_game() -> void:
	sites_found = {}
	sites_open = {}
	site_overrides = {}


## The sites found and opened, from a save's sites block.
func from_dict(sd: Dictionary) -> void:
	sites_found = {}
	sites_open = {}
	site_overrides = {}
	for id: String in sd["found"]:
		sites_found[id] = true
	for id: String in sd["open"]:
		sites_open[id] = true


## The land changed: the trail reach is worked out again when next asked.
func reach_changed() -> void:
	_reach_cache.clear()


# --- answers to what the game asks (O3c piece c2, from GameSession) --------

func _cf_open_site(_q: Dictionary, yes: bool) -> void:
	var site := g.hands.take_pending_site()
	if yes:
		open_site(site)
	else:
		g.enter_building(content.row("sites", site)["structure"])


## The sites found and opened, for a save.
func to_dict() -> Dictionary:
	return {"found": sites_found.keys(), "open": sites_open.keys()}


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var cf := g.confirms
	cf.add("open_site", "sites", _cf_open_site)
