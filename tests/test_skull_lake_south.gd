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


# --- the first three places (s3) --------------------------------------------------------------

func _inside() -> GameSession:
	var s := _ready_to_go(true)
	s.rumors.clear()
	s.map.sighted.clear()
	s.jobs.spots_done["creek_jam"] = true
	s.jobs.refresh_spots()
	return s


func _work(s: GameSession, id: String) -> void:
	TestCase.put(s, s.jobs.spot_pos(id) + Vector2(0, 0.6))
	s.hands.work_job_spot(id, true)


## 5: each place shows what the chain says, and no more.
func test_each_place_leads_on(t: TestCase) -> void:
	for row: Array in [["patrol_hut", ["outlet_ford"]], ["outlet_ford", ["barrens"]], ["barrens", ["jawbone_campground", "south_ridge_tower"]]]:
		var s := _inside()
		s.rumors.clear()
		s.sites.sites_found[row[0]] = true
		s.jobs.update(true)
		t.check(s.jobs.is_active("open_" + str(row[0])), "%s's job comes when it's found" % row[0])
		var before := s.rumors.keys()
		s.jobs.debug_finish("open_" + str(row[0]))
		var shown := s.rumors.keys().filter(func(id: String) -> bool: return not before.has(id))
		shown.sort()
		t.equal(shown, row[1], "%s shows" % row[0])
		t.check(s.map.sighted.is_empty(), "%s: circles, not spots" % row[0])


## The hut is mended, stocked and slept in.
func test_the_hut_is_a_home(t: TestCase) -> void:
	var s := _inside()
	s.sites.sites_found["patrol_hut"] = true
	s.jobs.update(true)
	t.check(not s.structures.is_open("patrol_hut"), "broken at first")
	s.debug.repair_all("patrol_hut", true)
	t.check(s.enter_building("patrol_hut"), "in you go")
	var layout: InteriorLayout = s.interiors["patrol_hut"]
	t.check(not layout.find("bed").is_empty(), "a bed")
	t.check(s.shelter_homes.has("patrol_hut"), "a home of its own")
	var step: Dictionary = (s.content.row("jobs", "open_patrol_hut")["steps"] as Array).filter(func(x: Dictionary) -> bool: return str(x["kind"]) == "deliver")[0]
	t.check(not bool(s.jobs.step_checks._check_deliver(step)["done"]), "the locker is empty")
	for it: String in step["items"]:
		(s.structures.chests["patrol_hut_locker"] as Inventory).add(it, int(step["items"][it]))
	t.check(bool(s.jobs.step_checks._check_deliver(step)["done"]), "stocked")


## 7: four stones gathered and set, and the creek can be crossed.
func test_the_crossing_is_set(t: TestCase) -> void:
	var s := _inside()
	s.sites.sites_found["outlet_ford"] = true
	s.jobs.update(true)
	var mid := Vector2i(1264, 1300)
	t.check(s.world.is_solid(mid), "too deep to wade")
	_work(s, "ford_set")
	t.check(not s.jobs.spots_done.has("ford_set"), "not without its stones")
	var walk := _walk(s, LANDING, {})
	for i in 4:
		t.check(_near(walk, s.jobs.spot_pos("ford_block_%d" % i)), "stone %d is on this bank" % i)
		_work(s, "ford_block_%d" % i)
	t.equal(s.backpack.count("ford_stone"), 4, "four stones")
	_work(s, "ford_set")
	s.vehicles.apply_bridge()
	t.check(s.jobs.spots_done.has("ford_set") and not s.world.is_solid(mid), "set, and crossed")
	t.check(_near(_walk(s, LANDING, {}), s.world.landmark_pos("barrens")), "and the east is reached")
	var again := TestCase.new_session()
	again.from_dict(s.to_dict())
	again.vehicles.apply_bridge()
	t.check(not again.world.is_solid(mid), "still there in the morning")


## 8: planted in any season; it looks different in each that follows, and
## gives berries in the summers after.
func test_the_planting_grows(t: TestCase) -> void:
	for season in 4:
		var s := _inside()
		s.clock.season = season
		s.sites.sites_found["barrens"] = true
		s.jobs.update(true)
		_work(s, "barrens_crate")
		t.equal(s.backpack.count("berry_start"), 5, "the starts")
		for i in 5:
			t.equal(s.jobs.spot_sprite("barrens_patch_%d" % i), "obj_burnt_patch", "burnt")
			_work(s, "barrens_patch_%d" % i)
			t.check(s.jobs.spots_done.has("barrens_patch_%d" % i), "patch %d planted, season %d" % [i, season])
		var looks := {s.jobs.spot_sprite("barrens_patch_0"): true}
		for k in range(1, 5):
			if s.clock.season == 3:
				s.clock.year += 1
			s.clock.season = (s.clock.season + 1) % 4
			looks[s.jobs.spot_sprite("barrens_patch_0")] = true
			TestCase.put(s, s.jobs.spot_pos("barrens_patch_0") + Vector2(0, 0.6))
			t.equal(s.guide.x_hint() == s.content.text("ss_verb_pick_fruit"), s.clock.season == 1, "the prompt says so")
			var had := s.backpack.count("berries")
			var picked := s.regions._pick_fruit(s.place.park_pos(), 1.0)
			t.equal(picked, s.clock.season == 1, "season %d, %d on: fruit only in summer" % [s.clock.season, k])
			if picked:
				t.equal(s.backpack.count("berries") - had, s.tuning.integer("skull_lake_south.fruit_each"), "berries")
				s.regions._pick_fruit(s.place.park_pos(), 1.0)
				t.equal(s.backpack.count("berries") - had, s.tuning.integer("skull_lake_south.fruit_each"), "once a week")
		t.equal(looks.size(), 5, "planted, then four looks: %s" % [looks.keys()])


## 12: an older game gets the hut, empty, and nothing else changes.
func test_an_older_game_gets_the_hut(t: TestCase) -> void:
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v8.json"))
	var was := o.duplicate(true)
	t.check(SaveSystem.upgrade(o), "upgraded")
	o["version"] = was["version"]
	t.check((o["home_life"]["shelters"]["patrol_hut"]["placed"] as Array).is_empty(), "the hut, empty")
	o["home_life"]["shelters"].erase("patrol_hut")
	t.equal(YearSim.first_difference(was, o), "", "and nothing else")
