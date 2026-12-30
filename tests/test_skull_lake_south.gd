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
	for row: Array in [["patrol_hut", ["outlet_ford"]], ["outlet_ford", ["barrens"]], ["barrens", ["jawbone_campground", "south_ridge_tower"]], ["trailhead", ["raccoon_camp", "suspension_bridge"]]]:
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


# --- the lookout and the hikers (s4) ----------------------------------------------------------

## A ranger in the tower's cab, by daylight.
func _in_the_cab(season: int = 1) -> GameSession:
	var s := _inside()
	s.clock.season = season
	s.sites.sites_found["south_ridge_tower"] = true
	s.jobs.update(true)
	s.debug.repair_all("south_ridge_tower", true)
	s.debug.set_time(8 * 60)
	s.enter_building("south_ridge_tower")
	return s


func _look(s: GameSession) -> void:
	s.regions.keep_watch()


## 5: the lookout shows a real spot, with its name.
func test_the_lookout_shows_the_real_spot(t: TestCase) -> void:
	var s := _in_the_cab()
	s.jobs.debug_finish("open_south_ridge_tower")
	t.equal(s.map.sighted.keys(), ["trailhead"], "the hikers' place, by name")
	t.check(s.rumors.is_empty() or not s.rumors.has("suspension_bridge"), "and no more")


## 10: a shift is kept in any season: four looks, and the smoke called in.
func test_a_shift_on_watch(t: TestCase) -> void:
	for season in 4:
		var s := _in_the_cab(season)
		var start := s.clock.minute
		var steps: Array = s.content.row("jobs", "open_south_ridge_tower")["steps"]
		var i := steps.find_custom(func(x: Dictionary) -> bool: return x["kind"] == "watch")
		var check := func() -> Dictionary: return s.jobs.step_checks.check("open_south_ridge_tower", i)
		for n in 3:
			_look(s)
			t.equal(int(check.call()["n"]), n + 1, "look %d, season %d" % [n + 1, season])
		_look(s)
		t.equal(int(check.call()["n"]), 3, "the smoke is called in first")
		t.check(s.regions.radio("south_ridge_tower"), "the radio takes the call")
		t.check(not bool(check.call()["done"]), "not over yet")
		_look(s)
		t.check(bool(check.call()["done"]), "the shift is over, season %d" % season)
		t.equal(s.clock.minute - start, 240, "four hours")
		_look(s)
		t.equal(s.clock.minute - start, 240, "after that, a glance takes no time")


## Standing by the radio, X is the radio and not the stove along the wall.
func test_x_by_the_radio_is_the_radio(t: TestCase) -> void:
	var s := _in_the_cab()
	var lay: InteriorLayout = s.interiors["south_ridge_tower"]
	for at: Vector2 in [Vector2(8.5, 4.5), Vector2(8.2, 4.6), Vector2(8.1, 4.9)]:
		t.equal(str(lay.furniture_near(at, s.tuning.num("world.interact_reach_tiles")).get("id", "")), "radio", "from %s" % at)


## One sitting: stepping out starts it again, and it can't start in the dark.
func test_a_shift_is_one_sitting(t: TestCase) -> void:
	var s := _in_the_cab()
	_look(s)
	_look(s)
	s.leave_building()
	s.regions.update(0.1)
	s.enter_building("south_ridge_tower")
	t.equal(s.regions.watch_looks("south_ridge_tower"), 0, "stepped out: from the start")
	s.debug.set_time(23 * 60)
	_look(s)
	t.equal(s.regions.watch_looks("south_ridge_tower"), 0, "too dark to start")


## The desk works by X, and says so.
func test_the_watch_desk_works_by_x(t: TestCase) -> void:
	var s := _in_the_cab()
	var layout: InteriorLayout = s.interiors["south_ridge_tower"]
	var desk := Rect2(layout.furniture_rect(layout.find("watch")))
	TestCase.put(s, {"map": "south_ridge_tower", "pos": desk.get_center() + Vector2(0, desk.size.y / 2.0 + 0.4)})
	t.equal(s.guide.x_hint(), s.content.text("hint_x_watch"), "the prompt")
	s.hands.interact()
	t.equal(s.regions.watch_looks("south_ridge_tower"), 1, "one look")


## A ranger at the hikers' place with its register up.
func _at_the_register(season: int = 1) -> GameSession:
	var s := _inside()
	s.clock.season = season
	s.sites.sites_found["trailhead"] = true
	s.jobs.update(true)
	s.debug.set_time(9 * 60)
	s.backpack.add("hammer", 1)
	s.backpack.add("planks", 2)
	s.backpack.add("nails", 4)
	_work(s, "register_box")
	return s


func _home(s: GameSession) -> bool:
	return s.sites.site_step_done("trailhead", "settle")


## 9, 10: a late hiker found goes home, and the park is thanked, in any season.
func test_a_late_hiker_is_found(t: TestCase) -> void:
	for season in 4:
		var s := _at_the_register(season)
		t.check(s.jobs.spots_done.has("register_box"), "the register is up")
		s.far.read_register()
		t.check(s.far.hikers_late(), "somebody never signed back in, season %d" % season)
		t.check(not s.far.lost_hint().is_empty(), "a circle on the map")
		var at := s.far._v(s.far.lost["pos"])
		t.check(at.distance_to(s.far.lost_hint()["center"]) <= float(s.far.lost_hint()["radius"]), "they're inside it")
		t.check(_near(_walk(s, Vector2i(s.jobs.spot_pos("register_box")) + Vector2i(0, 2), {}), at), "and can be walked to")
		t.check(not _home(s), "not home yet")
		var had := s.park.money.wallet
		var notes := s.park.office.notes.size()
		TestCase.put(s, at)
		t.equal(s.guide.x_hint(), s.content.text("hint_x_lost"), "the prompt")
		s.hands.interact()
		t.check(_home(s) and s.far.lost.is_empty(), "home, season %d" % season)
		t.check(s.park.money.wallet > had, "a tip")
		t.equal(s.park.office.notes.size(), notes + 1, "a good word, written down")


## 9: not looked for, they're out by themselves the next day, with nothing lost.
func test_a_late_hiker_walks_out(t: TestCase) -> void:
	var s := _at_the_register()
	s.far.read_register()
	t.check(s.far.hikers_late(), "late")
	var again := TestCase.new_session()
	again.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.check(again.far.hikers_late(), "still late after a load")
	var had := s.park.money.wallet
	s.far._hikers_morning()
	t.check(s.far.hikers_late(), "not the same day")
	s.clock.day += 1
	s.far._hikers_morning()
	t.check(_home(s) and s.far.lost.is_empty(), "out by themselves")
	t.equal(s.park.money.wallet, had, "nothing lost")


## Once it's open, parties set out and sign back in; now and then one is late.
## In winter nobody sets out.
func test_hikers_come_and_go(t: TestCase) -> void:
	var s := _at_the_register()
	s.sites.sites_open["trailhead"] = true
	s.far.count("hiker_home")
	var set_out := 0
	var late := 0
	for season: int in [0, 1, 2, 3]:
		s.clock.season = season
		for d in range(1, 29):
			s.clock.day = d
			var out := s.facts.has("hikers_due")
			s.far._hikers_morning()
			if s.facts.has("hikers_due") and not out:
				set_out += 1
				t.check(season < 3, "nobody sets out in winter")
			if s.far.hikers_late() and int(s.far.lost["day"]) == s.clock.absolute_day():
				late += 1
	t.check(set_out >= 8, "parties set out: %d" % set_out)
	t.check(late >= 1 and late < set_out, "now and then one is late: %d" % late)
	t.check(s.far.fact("hikers_out") >= set_out - 1, "and they all come back: %d" % s.far.fact("hikers_out"))


# --- the last place (s5) ------------------------------------------------------------------------

const FIVE: Array[String] = ["patrol_hut", "outlet_ford", "barrens", "south_ridge_tower", "trailhead"]
const DECK_Y := 1288


## A ranger by the last place with the other five open or not, and enough to build with.
func _at_the_cables(open: int, season: int = 1) -> GameSession:
	var s := _inside()
	s.clock.season = season
	s.clock.day = 20         # in winter, with the ice in
	s.finds._apply_seasons()
	s.sites.sites_found["suspension_bridge"] = true
	for i in open:
		s.sites.sites_open[FIVE[i]] = true
	s.jobs.update(true)
	s.debug.set_time(8 * 60)
	for it: Array in [["hammer", 1], ["planks", 18], ["rope", 6], ["nails", 18]]:
		s.backpack.add(it[0], it[1])
	return s


## The farthest west a ranger can walk along the deck from its near end.
func _walk_out(s: GameSession) -> int:
	var x := 906
	while x > 870 and not s.world.is_solid(Vector2i(x - 1, DECK_Y)):
		x -= 1
	return x


## 6: until the five are open its notice counts them, and nothing can be done early.
func test_the_last_place_waits_for_the_five(t: TestCase) -> void:
	for n in 6:
		var s := _at_the_cables(n)
		s.sites.sites_open["jawbone_campground"] = true   # the two that moved in don't count
		s.jobs.update(true)
		t.equal(s.regions.rest_of("suspension_bridge"), [n, 5] as Array[int], "%d of 5" % n)
		t.equal(s.jobs.known.has("open_suspension_bridge"), n == 5, "its job, with %d open" % n)
		if n < 5:
			var said: Array = []
			s.note_read.connect(func(m: String) -> void: said.append(m))
			TestCase.put(s, s.regions.notice_pos("suspension_bridge") + Vector2(0, 1))
			t.check(s.regions.interact(s.place.park_pos(), 1.2), "the notice reads")
			t.check(str(said[0]).contains(s.content.text("rg_notice_waits", {"n": n, "of": 5})), "%d open: it says so" % n)
		_work(s, "span_0")
		t.equal(s.jobs.spots_done.has("span_0"), n == 5, "the first span, with %d open" % n)


## 10: three spans, one a day, in any season, and farther out after each.
func test_three_spans_one_a_day(t: TestCase) -> void:
	for season in 4:
		var s := _at_the_cables(5, season)
		var out := [_walk_out(s)]
		for i in 3:
			t.check(s.jobs.spot_shown("span_%d" % i), "span %d is there to build, season %d" % [i, season])
			_work(s, "span_%d" % i)
			s.vehicles.apply_bridge()
			t.check(s.jobs.spots_done.has("span_%d" % i), "span %d, season %d" % [i, season])
			out.append(_walk_out(s))
			t.check(out[i + 1] < out[i], "farther out: %s, season %d" % [out, season])
			if i < 2:
				_work(s, "span_%d" % (i + 1))
				t.check(not s.jobs.spots_done.has("span_%d" % (i + 1)), "not two in a day")
			s.clock.day += 1
		t.equal(s.backpack.count("planks") + s.backpack.count("rope") + s.backpack.count("nails"), 0, "all used")
		var again := TestCase.new_session()
		again.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		again.vehicles.apply_bridge()
		t.equal(_walk_out(again), out[3], "still there after a load")


## Its far end opens with the last span, and with it River and Swamp (M3 piece 5).
func test_the_far_end_opens_the_swamp(t: TestCase) -> void:
	for season in [1, 3]:
		var s := _at_the_cables(5, season)
		for i in 2:
			s.jobs.spots_done["span_%d" % i] = true
		s.jobs.refresh_spots()
		s.vehicles.apply_bridge()
		t.check(not s.regions.is_open("river_and_swamp"), "shut with two spans, season %d" % season)
		s.jobs.spots_done["span_2"] = true
		s.jobs.refresh_spots()
		s.vehicles.apply_bridge()
		t.check(s.regions.is_open("river_and_swamp"), "the last span opens it, season %d" % season)
		t.check(_walk_out(s) < 888, "and you walk off the far end")


## The canoe still goes down the river, under the deck.
func test_the_canoe_goes_under(t: TestCase) -> void:
	var s := _at_the_cables(5)
	for i in 3:
		s.jobs.spots_done["span_%d" % i] = true
	s.jobs.refresh_spots()
	s.vehicles.apply_bridge()
	_afloat(s, Vector2(893.5, 1284.5))
	for y in range(1284, 1293):
		t.check(not s.vehicles.blocks(Vector2i(893, y)), "clear water at %d" % y)


## Every step that happens somewhere shows where, on the clipboard's map.
func test_every_step_has_its_place(t: TestCase) -> void:
	var s := _at_the_cables(5)
	for id: String in PLACES.slice(0, 6):
		s.sites.sites_found[id] = true
	s.jobs.update(true)
	t.equal(s.jobs.pages.step_pos("open_patrol_hut", 2), s.door_front("patrol_hut"), "stocking the locker is at the hut")
	for id: String in PLACES.slice(0, 6):
		var steps: Array = s.content.row("jobs", "open_" + id)["steps"]
		for i in steps.size():
			t.check(s.jobs.pages.step_pos("open_" + id, i) != Vector2.INF, "%s, step %d (%s)" % [id, i, steps[i]["kind"]])


# --- what the review found (0.11.91) ----------------------------------------------------------

## Come down the river, with nothing open over it.
func _by_river() -> GameSession:
	var s := _ready_to_go()
	s.jobs.unlocks["canoe"] = true
	s.jobs.spots_done["river_boom"] = true
	s.jobs.refresh_spots()
	s.vehicles.canoe_pos = Vector2(909.5, 1188.5)
	return s


func _loaded(s: GameSession) -> GameSession:
	var again := TestCase.new_session()
	again.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	return again


## 3: a place reached by canoe is joined by its trail to the landing.
func test_the_landing_joins_the_trails(t: TestCase) -> void:
	var s := _by_river()
	var gap := s.sites.trail_gap("patrol_hut")
	t.check(not gap.is_empty(), "there's trail to dig")
	t.check(Vector2(gap.get("a", Vector2i.ZERO)).distance_to(LANDING) < 40.0, "it starts from the landing: %s" % [gap])
	_dig_trail(s, "patrol_hut")
	t.check(s.sites.site_reached("patrol_hut"), "joined, with nothing over the river open")
	var on_foot := _inside()
	_dig_trail(on_foot, "patrol_hut")
	t.check(on_foot.sites.site_reached("patrol_hut"), "and for who came on foot, by the creek")


func _dig_trail(s: GameSession, id: String) -> void:
	for n in 12:
		var gap := s.sites.trail_gap(id)
		if gap.is_empty():
			return
		var a := Vector2(gap["a"])
		var b := Vector2(gap["b"])
		if a.distance_to(b) > 60.0:
			return
		# Round the trees, as a ranger digs: the shortest way between the ends.
		var from := {Vector2i(b): Vector2i(b)}
		var queue: Array[Vector2i] = [Vector2i(b)]
		var head := 0
		while head < queue.size() and not from.has(Vector2i(a)):
			var u := queue[head]
			head += 1
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not from.has(u + d) and not s.world.is_solid(u + d) and Vector2(u + d).distance_to(a) < 80.0:
					from[u + d] = u
					queue.append(u + d)
		if not from.has(Vector2i(a)):
			return
		var at := Vector2i(a)
		while true:
			if s.world.ground_at(at) != "trail":
				s.land._set_dug(at, true)
			if at == Vector2i(b):
				break
			at = from[at]
		s.sites.reach_changed()


## Quitting out on the bridge, or paddling below it, leaves you where you were.
func test_a_load_leaves_you_on_the_river(t: TestCase) -> void:
	var s := _at_the_cables(5)
	for i in 3:
		s.jobs.spots_done["span_%d" % i] = true
	s.jobs.refresh_spots()
	s.vehicles.apply_bridge()
	TestCase.put(s, Vector2(890.5, 1288.5))
	t.equal(s.regions.region_at(s.place.park_pos()), REGION, "the deck is this region's")
	t.equal(_loaded(s).place.park_pos(), Vector2(890.5, 1288.5), "still out on the bridge")
	var p := _by_river()
	_afloat(p, Vector2(893.5, 1320.5))
	t.equal(p.place.riding, "canoe", "in the canoe")
	var back := _loaded(p)
	t.equal(back.place.riding, "canoe", "still in it")
	t.equal(back.place.park_pos(), Vector2(893.5, 1320.5), "and where you were")


## The canoe is the only way back with nothing over the river open: when it's
## put away, or it's over the other side, you both come home.
func test_nobody_is_stranded_in_the_south(t: TestCase) -> void:
	var s := _by_river()
	TestCase.put(s, Vector2(1000.5, 1203.5))
	t.equal(s.vehicles.come_down(), "", "in summer you stay")
	s.clock.season = 3
	t.equal(s.vehicles.come_down(), s.content.text("ss_home_by_river"), "in winter you come home")
	t.equal(s.place.building(), "ranger_station", "to the station")
	t.check(s.vehicles.canoe_pos.y < 844.0, "with the canoe: %s" % s.vehicles.canoe_pos)
	var c := _by_river()   # passed out, and woke across the river from it
	t.equal(c.vehicles.come_down(), c.content.text("ss_canoe_back"), "the canoe comes back up")
	t.check(c.vehicles.canoe_pos.y < 844.0, "by the old bridge")
	var open := _by_river()
	open.regions.opened["skull_lake_north"] = 0
	open.clock.season = 3
	TestCase.put(open, Vector2(1000.5, 1203.5))
	t.equal(open.vehicles.come_down(), "", "with the lake's side open, there's a way to walk")


## A place opened before it moved here isn't work while the region is shut.
func test_a_moved_place_waits_for_its_region(t: TestCase) -> void:
	var s := _ready_to_go(true)
	s.sites.sites_open["raccoon_camp"] = true
	t.check(not s.far._open_far_sites().has("raccoon_camp"), "nobody's lost there")
	t.check(not s.travel.travel_places().has("raccoon_camp"), "no trail travel there")
	t.check(not s.sites.open_in_reach().has("raccoon_camp"), "no jobs there")
	s.regions.opened[REGION] = 0
	t.check(s.far._open_far_sites().has("raccoon_camp"), "someone might be, once it's open")
	t.check(s.travel.travel_places().has("raccoon_camp"), "trail travel too")
	t.check(not s.content.text("far_lost_visitor", {"place": "x"}).contains("far bank"), "said without the far bank")


## No look is taken in the dark, the last ones either.
func test_no_look_after_dark(t: TestCase) -> void:
	var s := _in_the_cab()
	s.regions.keep_watch()
	t.equal(s.regions.watch_looks("south_ridge_tower"), 1, "one look by day")
	s.clock.minute = 23 * 60
	s.regions.keep_watch()
	t.equal(s.regions.watch_looks("south_ridge_tower"), 1, "not one at night")


## 4: in winter there's a way on foot over the ice to the jam, and in.
func test_the_winter_walk(t: TestCase) -> void:
	var s := _ready_to_go(true)
	s.clock.season = 3
	s.clock.day = 20
	s.finds._apply_seasons()
	var from := Vector2i(865, 820)
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var head := 0
	var at_jam := false
	while head < queue.size() and not at_jam:
		var u := queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := u + d
			if n.x >= 540 and n.y >= 560 and n.y < 1046 and not seen.has(n) and not s.world.is_solid(n):
				seen[n] = true
				queue.append(n)
				at_jam = at_jam or Vector2(n).distance_to(Vector2(1205.5, 1042.4)) < 2.0
	var east := Vector2i.ZERO
	var low := Vector2i.ZERO
	for u: Vector2i in seen:
		east = u if u.x > east.x else east
		low = u if u.y > low.y else low
	t.check(at_jam, "from the near bank to the log jam (%d tiles, east to %s, south to %s)" % [seen.size(), east, low])
	s.jobs.spots_done["creek_jam"] = true
	s.jobs.refresh_spots()
	t.check(_near(_walk(s, Vector2i(1205, 1045), {}), s.world.landmark_pos("patrol_hut")), "and on to the first place")


## 10: nothing in the six jobs waits for a season.
func test_no_step_waits_for_a_season(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in PLACES.slice(0, 6):
		var row := s.content.row("jobs", "open_" + id)
		t.check(str(row.get("season", "until_done")) == "until_done", "%s's job" % id)
		t.check(not JSON.stringify(row).contains("season:"), "%s asks for no season" % id)
		for stp: Dictionary in row["steps"]:
			for sp: String in (stp.get("spots", []) as Array) + ([stp["spot"]] if stp.has("spot") else []):
				for key: String in ["shows", "waits"]:
					t.check(not str(s.jobs.spot_row(sp).get(key, "")).contains("season:"), "%s's %s" % [id, sp])


## 11: with every gap dug, the trails alone join all six places.
func test_the_trails_join_every_place(t: TestCase) -> void:
	for s: GameSession in [_by_river(), _inside()]:
		_all_join(t, s)


func _all_join(t: TestCase, s: GameSession) -> void:
	s.jobs.spots_done["ford_set"] = true
	s.vehicles.apply_bridge()
	for id: String in PLACES.slice(0, 6):
		_dig_trail(s, id)
		t.check(s.sites.site_reached(id), "%s by trail (left to dig: %s)" % [id, s.sites.trail_gap(id)])


## 12: a canoe built before all this is still where it was, and still rides.
func test_an_older_canoe_still_works(t: TestCase) -> void:
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v8.json"))
	o["jobs"]["unlocks"].append("canoe")
	o["vehicles"]["canoe"] = [893.5, 819.5]
	o["clock"]["season"] = 1
	t.check(SaveSystem.upgrade(o), "upgraded")
	var s := TestCase.new_session()
	s.from_dict(o)
	t.equal(s.vehicles.canoe_pos, Vector2(893.5, 819.5), "where it was left")
	s.vehicles.board("canoe")
	t.equal(s.place.riding, "canoe", "and it goes")


## 12: an older game gets the hut, empty, and nothing else changes.
func test_an_older_game_gets_the_two_shelters(t: TestCase) -> void:
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v8.json"))
	var was := o.duplicate(true)
	t.check(SaveSystem.upgrade(o), "upgraded")
	o["version"] = was["version"]
	for id: String in ["patrol_hut", "south_ridge_tower"]:
		t.check((o["home_life"]["shelters"][id]["placed"] as Array).is_empty(), "%s, empty" % id)
		o["home_life"]["shelters"].erase(id)
	o["needs"].erase("fed")   # from version 10
	o["pet"].erase("along")   # version 12, with a place it cut
	TestCase.before_v13(o, was)
	was["far"].erase("ledge")
	o["home_life"]["shelters"].erase("trapper_shack")   # from version 11
	t.equal(YearSim.first_difference(was, o), "", "and nothing else")
