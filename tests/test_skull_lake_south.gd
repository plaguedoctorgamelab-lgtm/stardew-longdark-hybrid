extends RefCounted
## M3 piece 4: Skull Lake South (docs/Skull Lake South Spec.md). s1: the land.

const REGION := "skull_lake_south"
const PLACES: Array[String] = ["patrol_hut", "outlet_ford", "barrens", "south_ridge_tower", "trailhead", "suspension_bridge", "jawbone_campground", "raccoon_camp"]
const EAST: Array[String] = ["barrens", "south_ridge_tower", "trailhead"]
const LANDING := Vector2i(912, 1190)
const JAM_FOOT := Vector2i(1199, 1056)


## Every tile walked to from a start, south of the ridge.
func _walk(s: GameSession, from: Vector2i, deck: Dictionary) -> Dictionary:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var t := queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := t + d
			if seen.has(n) or n.y < 1044 or n.x < 860 or n.x >= 1472 or n.y >= 1472:
				continue
			if deck.has(n) or not s.world.is_solid(n):
				seen[n] = true
				queue.append(n)
	return seen


func _near(walk: Dictionary, at: Vector2) -> bool:
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if walk.has(Vector2i(at) + Vector2i(dx, dy)):
				return true
	return false


func _deck(s: GameSession) -> Dictionary:
	var out := {}
	for v: Array in s.world.meta["ford_gap"]:
		out[Vector2i(int(v[0]), int(v[1]))] = true
	return out


## 7: the creek is the way east, and only its crossing gets over it.
func test_the_creek_has_one_crossing(t: TestCase) -> void:
	var s := TestCase.new_session()
	for from: Vector2i in [LANDING, JAM_FOOT]:
		t.check(not s.world.is_solid(from), "%s is open ground" % from)
		var before := _walk(s, from, {})
		var after := _walk(s, from, _deck(s))
		for id: String in PLACES:
			t.equal(_near(before, s.world.landmark_pos(id)), not EAST.has(id), "%s from %s, no crossing" % [id, from])
			t.check(_near(after, s.world.landmark_pos(id)), "%s from %s, with it" % [id, from])


## Every place stands in the region and has an old trail with gaps to mend.
func test_every_place_has_its_trail(t: TestCase) -> void:
	var s := TestCase.new_session()
	var trails: Dictionary = s.world.meta["site_trails"]
	for id: String in PLACES:
		t.equal(s.regions.region_at(s.world.landmark_pos(id)), REGION, "%s's region" % id)
		t.check(trails.has(id) and not (trails[id]["gaps"] as Array).is_empty(), "%s has a trail to mend" % id)
		t.check(s.content.text("landmark_" + id) != "landmark_" + id, "%s has a name" % id)


## 1: until a way in is made, the region is shut.
func test_the_region_is_shut(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in PLACES:
		t.check(s.regions.is_shut(s.world.landmark_pos(id)), "%s is shut in" % id)


# --- the ways in (s2) ----------------------------------------------------------------------

const BARRIERS: Array[String] = ["creek_jam", "river_boom"]


## A ranger with the Northern Line open, and its neighbor over the river or not.
func _ready_to_go(over: bool = false) -> GameSession:
	var s := TestCase.new_session()
	s.jobs.known["station_shipshape"]["finished"] = true
	s.visit.leave_town()
	for id: String in ["hollowpine_woods", "northern_line"]:
		s.regions.opened[id] = 0
	if over:
		s.regions.opened["skull_lake_north"] = 0
	s.jobs.refresh_spots()
	return s


func _press_x_at(s: GameSession, pos: Vector2) -> Array:
	var said: Array = []
	var hear := func(m: String) -> void: said.append(m)
	s.message.connect(hear)
	TestCase.put(s, pos)
	s.hands.interact()
	s.message.disconnect(hear)
	return said


func _afloat(s: GameSession, pos: Vector2) -> void:
	s.jobs.unlocks["canoe"] = true
	s.vehicles.canoe_pos = pos
	s.vehicles.board("canoe")


## 1: both ways are shut, and each says why.
func test_each_barrier_says_why(t: TestCase) -> void:
	var s := _ready_to_go(true)
	var jam := _press_x_at(s, Vector2(1205.5, 1042.4))
	t.check(jam.has(s.content.text("sk_creek_jam")), "the log jam: %s" % [jam])
	_afloat(s, Vector2(915.5, 1042.5))
	var boom := _press_x_at(s, Vector2(915.5, 1043.4))
	t.check(boom.has(s.content.text("ss_river_boom")), "the chain of logs: %s" % [boom])
	t.equal(s.place.riding, "canoe", "still in the canoe")
	for x in range(902, 922):
		t.check(s.vehicles.blocks(Vector2i(x, 1044)), "the canoe can't pass at %d" % x)
	t.check(not s.regions.is_open(REGION), "still shut")


## 2: the pole opens either way, once, and the other clears with it.
func test_the_pole_opens_either_way(t: TestCase) -> void:
	for row: Array in [["creek_jam", Vector2(1205.5, 1042.4)], ["river_boom", Vector2(915.5, 1043.4)]]:
		var s := _ready_to_go(true)
		s.backpack.add("log_pole", 1)
		if row[0] == "river_boom":
			_afloat(s, row[1])
		_press_x_at(s, row[1])
		if not s.regions.is_open(REGION) and s.pending_confirm != "":
			s.hands.work_job_spot(row[0], true)
		t.check(s.jobs.spots_done.has(row[0]), "%s is worked" % row[0])
		t.check(s.regions.is_open(REGION), "%s opens the region" % row[0])
		t.equal(s.backpack.count("log_pole"), 0, "%s takes the pole" % row[0])
		for id: String in BARRIERS:
			t.check(not s.jobs.spot_shown(id) and not s.world.is_blocked(s.jobs.spot_tile(id)), "%s is clear" % id)


## 2: it comes from the Northern Line's heavy work; a game that had done that gets it back.
func test_the_pole_comes_from_the_heavy_work(t: TestCase) -> void:
	var s := _ready_to_go()
	if not s.jobs.known.has("open_ridge_cutting"):
		s.jobs.add("open_ridge_cutting", "given")
	s.jobs.debug_finish("open_ridge_cutting")
	t.equal(s.sites.owned_anywhere("log_pole"), 1, "the job gives it")
	s.backpack.remove("log_pole", 1)
	var again := TestCase.new_session()
	again.from_dict(s.to_dict())
	t.equal(again.sites.owned_anywhere("log_pole"), 1, "an older game finds it in the station chest")


## 3: with Skull Lake North shut, the canoe is built on the near bank, goes
## down to the first place, and can't land over the river.
func test_the_canoe_from_the_near_bank(t: TestCase) -> void:
	var s := _ready_to_go()
	s.jobs.update(true)
	t.check(s.jobs.known.has("build_canoe"), "the job comes with the Northern Line")
	t.check(s.jobs.spot_shown("canoe_build"), "there's somewhere to build it")
	var at := s.jobs.spot_pos("canoe_build")
	t.equal(s.regions.region_at(at), s.regions.region_at(Vector2(865.5, 820.5)), "on the near bank")
	t.check(not s.world.is_solid(Vector2i(at)), "on open ground")
	s.jobs.unlocks["canoe"] = true
	s.vehicles.place_new()
	t.check(s.vehicles.is_water(Vector2i(s.vehicles.canoe_pos)), "it waits on the water")
	t.check(at.distance_to(s.vehicles.canoe_pos) < 20.0, "close by")
	s.vehicles.board("canoe")
	TestCase.put(s, Vector2(892.5, 819.5))
	s.place.ride("canoe")
	t.equal(s.vehicles.leave(), s.content.text("fb_shut_bank"), "it can't land over the river")
	s.jobs.spots_done["river_boom"] = true
	s.jobs.refresh_spots()
	var walk := {Vector2i(s.vehicles.canoe_pos): true}
	var queue: Array[Vector2i] = [Vector2i(s.vehicles.canoe_pos)]
	var head := 0
	var there := false
	while head < queue.size() and not there:
		var u := queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := u + d
			if n.x < 940 and n.y > 800 and not walk.has(n) and not s.vehicles.blocks(n):   # the river, not the lake
				walk[n] = true
				queue.append(n)
				there = there or n.distance_to(LANDING) < 9.0
	t.check(there, "the water goes all the way down to the landing")
	s.sites.sites_open["river_landing"] = true
	t.equal(s.jobs.spot_pos("canoe_build"), s.jobs._point("canoe_build", 0), "once the first place over there is open, it's built there")


## 4: winter: on foot, with nothing over the river finished.
func test_the_creek_way_is_open_in_winter(t: TestCase) -> void:
	var s := _ready_to_go(true)
	s.clock.season = 3
	s.clock.day = 20
	s.finds._apply_seasons()
	s.backpack.add("log_pole", 1)
	t.check(s.vehicles.board("canoe") == s.content.text("fb_canoe_winter"), "the canoe's away")
	_press_x_at(s, Vector2(1205.5, 1042.4))
	if s.pending_confirm != "":
		s.hands.work_job_spot("creek_jam", true)
	t.check(s.regions.is_open(REGION), "the jam opens it")
