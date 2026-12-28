extends RefCounted
## M3 piece 2: the Northern Line (docs/Northern Line Spec.md). Each test names
## the line of its "Done when" that it proves.

const FORD := Vector2i(868, 712)
const ICE := Vector2i(872, 752)


func _open(s: GameSession, ids: Array) -> void:
	for id: String in ids:
		s.regions.opened[id] = s.regions.today()


func _season(s: GameSession, season: int, day: int) -> void:
	s.clock.season = season
	s.clock.day = day
	s.finds._apply_seasons()


func _heard(s: GameSession) -> Array:
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	return said


func _rockfall(s: GameSession) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(738, 751):
		for x in range(730, 752):
			if s.world.object_at(Vector2i(x, y)) == "rockfall":
				out.append(Vector2i(x, y))
	return out


## 1: the river's ford and ice are there only once both its banks are open.
func test_the_river_is_a_border_in_every_season(t: TestCase) -> void:
	for open: Array in [[], ["skull_lake_north"], ["northern_line"]]:
		var s := TestCase.new_session()
		_open(s, open)
		_season(s, 1, 5)
		t.check(s.world.is_solid(FORD), "no ford in summer with %s open" % [open])
		_season(s, 3, 20)
		t.check(s.world.is_solid(ICE), "no ice crossing in winter with %s open" % [open])
	var s2 := TestCase.new_session()
	_open(s2, ["northern_line", "skull_lake_north"])
	_season(s2, 1, 5)
	t.check(not s2.world.is_solid(FORD), "both open: the summer ford")
	_season(s2, 3, 20)
	t.check(not s2.world.is_solid(ICE), "both open: the ice crossing")


## 1: the canoe can't land on a bank whose region isn't open, and says why.
func test_the_canoe_cannot_land_on_a_shut_bank(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	s.jobs.unlocks["canoe"] = true
	var bank := Vector2i(-1, -1)
	for x in range(850, 875):
		if s.vehicles.is_water(Vector2i(x, 700)):
			bank = Vector2i(x, 700)
			break
	t.check(bank.x > 0, "the river's west edge")
	s.vehicles.canoe_pos = Vector2(bank) + Vector2(0.5, 0.5)
	s.vehicles.board("canoe")
	s.place.turn(GameSession.FACING_LEFT)
	t.equal(s.vehicles.leave(), s.content.text("fb_shut_bank"), "it says why")
	t.equal(s.place.riding, "canoe", "still in the canoe")
	_open(s, ["northern_line"])
	s.vehicles.leave()
	t.equal(s.place.riding, "", "open: out on the bank")


## 1, 13: a ranger left behind the walls of a shut region is brought home; one
## in an open region, or by the lake with the bridge mended, stays put.
func test_nobody_is_left_in_a_shut_region(t: TestCase) -> void:
	var spot := Vector2(700.5, 744.5)
	var s := TestCase.new_session()
	s.visit.leave_town()
	TestCase.put(s, spot)
	t.equal(s.vehicles.come_down(), s.content.text("fb_river_came_back"), "brought back, with a line")
	t.equal(s.place.building(), Home.STATION, "to the station")
	var s2 := TestCase.new_session()
	s2.visit.leave_town()
	_open(s2, ["northern_line"])
	TestCase.put(s2, spot)
	t.equal(s2.vehicles.come_down(), "", "open: left where they are")
	var s3 := TestCase.new_session()
	s3.visit.leave_town()
	_open(s3, ["skull_lake_north"])
	TestCase.put(s3, s3.world.spawn("landing"))
	t.equal(s3.vehicles.come_down(), "", "the far bank, once it's open")


## Mark's answer 3: the border runs down the river.
func test_the_border_runs_down_the_river(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.regions.region_at(s.world.landmark_pos("upfalls")), "skull_lake_north", "the far bank's place is the lake's")
	for y: int in [620, 650, 700, 744, 780]:
		var west := Vector2i(840, y)
		while west.x < 900 and not s.vehicles.is_water(west):
			west.x += 1
		var east := west
		while s.vehicles.is_water(east):
			east.x += 1
		t.equal(s.regions.region_at(Vector2(west) - Vector2(1, 0)), "northern_line", "the west bank at %d" % y)
		t.equal(s.regions.region_at(Vector2(east) + Vector2(2, 0)), "skull_lake_north", "the east bank at %d" % y)


## 5: the railcar stops at the rockfall and a line says why; cleared, it runs on.
func test_the_railcar_stops_at_the_block(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	_open(s, ["hollowpine_woods", "northern_line"])
	s.jobs.spots_done["halt_railcar"] = true
	s.vehicles.place_new()
	s.vehicles.railcar_pos = Vector2(700.5, 744.5)
	s.vehicles.board("railcar")
	t.check(not _rides(s, 700, 800), "blocked")
	var said := _heard(s)
	s.place.step(Vector2(733.5, 744.5))
	s.vehicles.update()
	t.equal(said, [], "nothing said on the way")
	s.place.step(Vector2(738.5, 744.5))
	for i in 3:
		s.vehicles.update()
	t.equal(said, [s.content.text("nl_line_blocked")], "it says why, once")
	for at in _rockfall(s):
		s.land._set_cleared(at, "rockfall", true)
	t.check(_rides(s, 700, 858), "cleared: on to the river")
	t.check(_rides(s, 475, 700), "and from the gate, nothing else is across the line")


## Whether the railcar can be driven from one x to another along the line.
func _rides(s: GameSession, from: int, to: int) -> bool:
	var start := Vector2i(from, 740)
	while s.world.ground_at(start) != "railbed":
		start.y += 1
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		if at.x == to:
			return true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(at + d) and at.x >= from and not s.vehicles.blocks(at + d):
				seen[at + d] = true
				queue.append(at + d)
	return false


## The rockfall is broken up with the hammer, a few blows a rock.
func test_the_hammer_clears_the_rockfall(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	var rocks := _rockfall(s)
	t.equal(rocks.size(), 12, "twelve rocks")
	TestCase.put(s, Vector2(737.5, 744.5))
	s.place.turn(GameSession.FACING_RIGHT)
	s.place.step(Vector2(739.4, 744.5))
	t.check(not s.land.obstacle_in_reach("hammer").is_empty(), "in reach")
	if not s.backpack.has("hammer"):
		s.backpack.add("hammer", 1)
	for i in s.backpack.slots.size():
		if s.backpack.item_at(i) == "hammer":
			s.selected_slot = i
	t.equal(s.selected_item(), "hammer", "hammer in hand")
	t.equal(s.guide.use_hint(), s.content.text("hint_c_clear"), "the hint says so")
	for i in s.tuning.integer("clearing.rockfall.actions"):
		s.needs.energy = 100.0
		s.hands.use_item()
	t.equal(_rockfall(s).size() - s.land.cleared.size(), 11, "one rock gone")


## 11: each place's trail has gaps to mend, and the lookout stands.
func test_the_land_has_its_places(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in ["quarry_pool", "fire_watch"]:
		t.check((s.world.meta["site_trails"] as Dictionary).has(id), "%s has a trail" % id)
	t.check(s.structures.ids().has("fire_watch"), "the lookout is a building to mend")
	t.check(not s.structures.is_open("fire_watch"), "not mended yet")


# --- the chain (n2) and the first three places (n3) ---------------------------------------------

const FOUR: Array[String] = ["quarry_pool", "fire_watch", "ridge_cutting", "last_signal"]
const LAST := "trestle"
const BEYOND: Array[String] = ["dusk_river_landing", "moose_lick", "patrol_hut"]


## A ranger with the opening done, in the region with its gate unlocked.
func _in_region(started: bool = true) -> GameSession:
	var s := TestCase.new_session()
	if started:
		s.jobs.known["station_shipshape"]["finished"] = true
	s.visit.leave_town()
	for id: String in ["hollowpine_woods"]:
		s.regions.opened[id] = 0
	s.rumors.clear()
	s.map.sighted.clear()
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.spots_done["rail_gate"] = true
	s.jobs.refresh_spots()
	return s


func _finish(s: GameSession, job: String) -> void:
	if not s.jobs.known.has(job):
		s.jobs.add(job, "given")
	s.jobs.debug_finish(job)


func _shown(s: GameSession) -> Array:
	var circles := MapScreen.hints(s).map(func(h: Dictionary) -> String: return str(h["id"]))
	circles.sort()
	var spots := s.map.sighted.keys()
	spots.sort()
	return [circles, spots]


func _sorted(a: Array) -> Array:
	var out := a.duplicate()
	out.sort()
	return out


## 2: the gate unlocked shows the first place and one in each region beyond.
func test_the_gate_shows_the_first_place(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.rumors.clear()
	var said := _heard(s)
	s.jobs.spots_done["rail_gate"] = true
	s.jobs.refresh_spots()
	t.equal(_shown(s), [_sorted(BEYOND + (["quarry_pool"] as Array[String])), []], "the first place, one beyond in each, and no more")
	t.equal(said.count(s.content.text("rg_new_mark")), 1, "one line for the new marks, not four")
	for h: Dictionary in MapScreen.hints(s):
		t.check(str(h["text"]).ends_with("?"), "%s: a vague name" % h["id"])


## 3: each place shows what comes next, and nothing else.
func test_each_place_leads_to_the_next(t: TestCase) -> void:
	for row: Array in [["quarry_pool", ["fire_watch"], []], ["fire_watch", [], ["last_signal", "ridge_cutting"]],
			["ridge_cutting", [LAST], []], ["last_signal", ["cave_door"], []]]:
		var s := _in_region(false)
		s.rumors.clear()
		_finish(s, "open_" + str(row[0]))
		t.equal(_shown(s), [row[1], row[2]], "%s shows" % row[0])


## 4: the last place's notice says how many are open, and none of its work
## can be done early. The shut door isn't one of the four.
func test_the_last_place_waits(t: TestCase) -> void:
	var s := _in_region()
	s.sites.sites_found[LAST] = true
	for item: String in ["hammer", "hoist_chain", "long_beams", "dressed_stone", "green_lens"]:
		s.backpack.add(item, 1)
	t.equal(s.regions.rest_of(LAST), [0, 4] as Array[int], "it waits for four")
	for n in 5:
		s.jobs.update(true)
		var said: Array = []
		s.note_read.connect(func(m: String) -> void: said.append(m))
		TestCase.put(s, s.regions.notice_pos(LAST) + Vector2(0, 1))
		t.check(s.regions.interact(s.place.park_pos(), 1.2), "the notice reads")
		if n < 4:
			t.check(not s.jobs.known.has("open_trestle"), "%d open: no job yet" % n)
			t.check(str(said[0]).contains(s.content.text("rg_notice_waits", {"n": n, "of": 4})), "%d open: it says so" % n)
			t.equal(s.jobs.work_spot("trestle_deck"), "", "%d open: nothing can be built" % n)
			t.check(not s.jobs.spots_done.has("trestle_deck"), "%d open: not built" % n)
			s.sites.sites_open[FOUR[n]] = true
		else:
			t.check(s.jobs.known.has("open_trestle"), "all four: the job comes")
			s.jobs.work_spot("trestle_deck")
			t.check(s.jobs.spots_done.has("trestle_deck"), "and it can be built")
			t.check(s.regions.is_open("skull_lake_north"), "which opens the region across the river")


## 7: over the river with the bridge never mended, all 20 jobs that waited for
## it can come, and the bridge can still be mended.
func test_no_job_across_the_river_waits_for_the_bridge(t: TestCase) -> void:
	var s := TestCase.new_session()
	var moved := 0
	var south := 0   # four of them went on to the two regions beyond (0.11.86)
	for r: Dictionary in s.content.rows("jobs"):
		var when := str(r.get("appears", ""))
		var on := RegEx.create_from_string("^site_open:(\\w+)").search(when)   # its pieces, one place on from the last (piece 3)
		if when.contains("region_open:skull_lake_north") or on != null and s.regions.region_at(s.sites.site_pos(on.get_string(1))) == "skull_lake_north":
			moved += 1
		elif when.contains("region_open:skull_lake_south") or when.contains("region_open:river_and_swamp"):
			south += 1
		if not str(r["id"]) in ["mend_bridge", "kiln_burn"]:
			t.check(not when.contains("mend_bridge") and not when.contains("bridge_mend"), "%s doesn't ask for the bridge" % r["id"])
	t.check(south >= 4, "four ask for the regions beyond (%d)" % south)
	t.check(moved + south >= 20, "20 jobs ask for their region (%d)" % (moved + south))
	s.regions.opened["skull_lake_north"] = 0
	t.check(str(s.content.row("jobs", "mend_bridge")["appears"]).contains("region_open:northern_line"), "the bridge still can be mended")


## N1: the four rails take the hammer, planks and nails.
func test_the_first_place(t: TestCase) -> void:
	var s := _in_region()
	s.sites.sites_found["quarry_pool"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_active("open_quarry_pool"), "found: its job comes")
	var need: Dictionary = s.jobs.step_checks.needs("open_quarry_pool")
	t.check(int(need["planks"]) == 8 and int(need["nails"]) == 8 and need.has("hammer"), "its card lists what the rails take")
	for it: Array in [["hammer", 1], ["planks", 8], ["nails", 8]]:
		s.backpack.add(it[0], it[1])
	for n in 4:
		var id := "quarry_fence_%d" % n
		s.needs.energy = 100.0
		s.jobs.work_spot(id)
		t.check(s.jobs.spots_done.has(id), "%s mended" % id)
	t.equal(s.backpack.count("planks"), 0, "with all eight planks")


## N2: timber pulled from the fallen cab, then a part a day.
func test_the_lookout_goes_up_a_part_a_day(t: TestCase) -> void:
	var s := _in_region()
	s.sites.sites_found["fire_watch"] = true
	s.jobs.update(true)
	for n in 4:
		s.jobs.work_spot("watch_timber_%d" % n)
	t.equal(s.backpack.count("salvage_timber"), 4, "four timbers")
	for it: Array in [["hammer", 1], ["planks", 8], ["nails", 18], ["roofing", 3], ["window_glass", 2]]:
		s.backpack.add(it[0], it[1])
	TestCase.put(s, s.door_front("fire_watch"))
	for part in 3:
		var said := _heard(s)
		for i in 12:
			s.needs.energy = 100.0
			s.hands.hammer()
		var up := 0
		for st: Dictionary in s.content.row("structures", "fire_watch")["repair_steps"]:
			up += 1 if s.structures.step_done("fire_watch", st["id"]) else 0
		t.equal(up, part + 1, "day %d: one more part and no more" % (part + 1))
		if part < 2:
			t.check(said.has(s.content.text("msg_repair_tomorrow")), "it says why")
			s.clock.day += 1
	t.check(s.structures.is_open("fire_watch"), "three days: rebuilt")


## N3: the line cleared is its own work; until then the place can't open.
func test_the_heavy_work(t: TestCase) -> void:
	var s := _in_region()
	t.check(not s.regions.line_clear(), "blocked")
	for at in _rockfall(s):
		s.land._set_cleared(at, "rockfall", true)
	t.check(s.regions.line_clear(), "clear")
	s.jobs.add("open_ridge_cutting", "given")
	var steps: Array = s.jobs.def("open_ridge_cutting")["steps"]
	for i in steps.size():
		if steps[i]["kind"] == "clear":
			t.check(s.jobs.step_checks.check("open_ridge_cutting", i)["done"], "and its step is done")


## 11: the trails and the flags reach every place.
func test_every_place_can_be_joined(t: TestCase) -> void:
	var s := _in_region()
	# As a game that came by the woods: their brush cleared, their places joined.
	for k: String in ["fire_road_first", "fire_road_rest", "road_kiln_track", "cutting_rockfall"]:
		for v: Array in s.world.meta["trail_job_points"][k]:
			var ob := s.land.obstacle_at(Vector2i(int(v[0]), int(v[1])))
			if not ob.is_empty():
				s.land._set_cleared(ob["origin"], str(ob["id"]), true)
	var help: RefCounted = load("res://tests/test_hollowpine_region.gd").new()
	for site: String in (["charcoal_kiln", "hollowpine_halt"] as Array[String]) + FOUR + ([LAST] as Array[String]):
		var asked := []
		var gap: Dictionary = s.sites.trail_gap(site)
		while not gap.is_empty() and asked.size() < 8:
			t.check(not asked.has(gap), "%s: a gap once dug isn't asked for again (%s)" % [site, gap])
			asked.append(gap)
			t.check(Vector2(gap["a"]).distance_to(Vector2(gap["b"])) < 25.0, "%s: a short dig (%s)" % [site, gap])
			help._dig(s, gap["a"], gap["b"])
			gap = s.sites.trail_gap(site)
		help._clear_track(s, site)
		t.check(s.sites.site_reached(site), "%s is joined" % site)


## 13: a game from 0.11.80, already in the region, is shown its first place.
func test_an_older_game_in_the_region_is_shown_its_first_place(t: TestCase) -> void:
	var a := TestCase.new_session()
	for id: String in ["hollowpine_woods", "northern_line"]:
		a.regions.opened[id] = 3
	a.sites.sites_open["upfalls"] = true
	a.rumors.clear()
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	d["version"] = 5
	t.check(SaveSystem.upgrade(d), "upgraded")
	var s := TestCase.new_session()
	s.from_dict(SaveSystem.whole(d))
	for id: String in ["quarry_pool", "moose_lick", "patrol_hut"]:
		t.check(s.surveys.hint_known(id), "%s shows" % id)
	t.check(not s.surveys.hint_known("fire_watch"), "the next one doesn't")
	t.check(s.sites.sites_open.has("upfalls") and s.regions.is_open("northern_line"), "what it had open is open")
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v5.json"))
	var was := o.duplicate(true)
	SaveSystem.upgrade(o)
	o["version"] = was["version"]
	var home: Dictionary = o["home_life"]["shelters"]["fire_watch"]
	t.check(home["placed"].is_empty() and home["pantry"].is_empty(), "a game that never got here has the lookout, empty")
	o["home_life"]["shelters"].erase("fire_watch")
	o["home_life"]["shelters"].erase("hemlock_siding")
	o["home_life"]["shelters"].erase("south_ridge_tower")
	o["home_life"]["shelters"].erase("patrol_hut")
	t.equal(YearSim.first_difference(was, o), "", "and is otherwise unchanged")


# --- the night (n4) -------------------------------------------------------------------------------

func _signal(s: GameSession) -> void:
	s.jobs.spots_done["signal_clean"] = true
	s.sites.sites_found["last_signal"] = true
	s.map.mark_landmark("last_signal")
	TestCase.put(s, s.jobs.spot_pos("signal_clean") + Vector2(0, 1))


## 8: seven nights lit, counted wherever the ranger sleeps; one fill burns
## four, and running dry costs nothing but the wait.
func test_the_night_place_counts_its_nights(t: TestCase) -> void:
	var s := _in_region()
	_signal(s)
	var said := _heard(s)
	t.check(s.regions.interact(s.place.park_pos(), 1.2), "X at the lamp")
	t.check(said.has(s.content.text("nl_signal_no_oil")), "dry: it says what it wants")
	s.backpack.add("lamp_oil", 2)
	s.regions.interact(s.place.park_pos(), 1.2)
	t.equal(s.backpack.count("lamp_oil"), 1, "one tin")
	t.equal(s.jobs.spot_sprite("signal_clean"), "obj_signal_lit", "it's lit")
	TestCase.put(s, s.door_front("ranger_station"))
	for n in 6:
		s.clock.start_next_day()
		s.regions.morning()
	t.equal(s.far.fact("signal_nights"), 4, "four nights on a fill, from the station")
	t.equal(s.jobs.spot_sprite("signal_clean"), "obj_signal_clean", "then dry")
	t.check(not s.sites.site_step_done("last_signal", "settle"), "not yet")
	_signal(s)
	s.regions.interact(s.place.park_pos(), 1.2)
	TestCase.put(s, s.door_front("ranger_station"))
	for n in 3:
		s.clock.start_next_day()
		s.regions.morning()
	t.check(s.regions.signal_green() and s.sites.site_step_done("last_signal", "settle"), "the seventh: green")
	t.check(said.has(s.content.text("nl_signal_found")), "and a line in the morning")


## The last night seen from beside it counts at midnight, and only once.
func test_the_last_night_can_be_watched(t: TestCase) -> void:
	var s := _in_region()
	_signal(s)
	s.far.count("signal_nights", 6)
	s.far.count("signal_oil", 2)
	var said := _heard(s)
	s.clock.set_minute(1430)
	s.regions.update(0.1)
	t.check(not s.regions.signal_green(), "not before midnight")
	s.clock.set_minute(1440)
	s.regions.update(0.1)
	t.check(s.regions.signal_green() and said.has(s.content.text("nl_signal_turned")), "at midnight it turns")
	s.clock.start_next_day()
	s.regions.morning()
	t.equal(s.far.fact("signal_nights"), 7, "the morning doesn't count it again")


## 9: which nights it comes, for a line cleared in time, late, and very late.
func test_the_october_night_comes_when_it_should(t: TestCase) -> void:
	var s := _in_region()
	for row: Array in [[-1, []], [40, [76, 188]], [76, [76, 188]], [77, [90, 188]], [90, [104, 188]], [105, [118, 188]], [120, [188]]]:
		s.facts.put("line_clear_day", row[0])
		var nights: Array = []
		for d in 224:
			if s.regions.train_night(d):
				nights.append(d)
		t.equal(nights, row[1], "cleared on day %d" % row[0])


## 9: seen from beside the line, once that night, with its badge; never from
## far off, and never before midnight.
func test_the_october_event(t: TestCase) -> void:
	var s := _in_region()
	s.facts.put("line_clear_day", 40)
	s.clock.season = 2
	s.clock.day = 21
	s.place.ride("")
	s.jobs.unlocks["railcar"] = true
	var said := _heard(s)
	s.vehicles.railcar_pos = Vector2(600.5, 744.5)
	TestCase.put(s, Vector2(600.5, 747.5))
	s.clock.set_minute(1420)
	s.regions.update(0.1)
	t.check(said.has(s.content.text("nl_rails_hum")), "the rails hum first")
	t.check(s.regions.train_out().is_empty(), "nothing before midnight")
	s.clock.set_minute(1440)
	TestCase.put(s, Vector2(600.5, 770.5))
	s.regions.update(0.1)
	t.check(s.regions.train_out().is_empty(), "nothing from far off")
	TestCase.put(s, Vector2(600.5, 747.5))
	var most := 0
	for i in 200:
		s.regions.update(0.1)
		most = maxi(most, s.regions.train_out().size())
	t.equal(most, 4, "an engine, a car, a caboose and someone on it")
	t.equal(said.count(s.content.text("nl_train_seen")), 1, "seen once")
	t.check(s.regions.train_out().is_empty(), "and gone")
	t.check(s.year.badges().has(["midnight_train", true]), "its badge")
	t.check(s.world.ground_at(Vector2i(s.vehicles.railcar_pos)) == "gravel", "the railcar stood aside")
	s.clock.season = 2
	s.clock.year = 2
	for i in 200:
		s.regions.update(0.1)
	t.equal(said.count(s.content.text("nl_train_again")), 1, "again the next year")


## The shut door: X puts it on the map and reads it, and it opens nothing.
func test_the_shut_door(t: TestCase) -> void:
	var s := _in_region()
	var at := s.world.landmark_pos("cave_door")
	TestCase.put(s, at + Vector2(0, -1))
	var said := _heard(s)
	s.hands.interact()
	t.check(said.has(s.content.text("nl_cave_shut")), "its sign is read")
	t.check(s.map.is_landmark_mapped("cave_door"), "and it's on the map")
	t.check(not s.content.has("sites", "cave_door"), "it isn't a site to open")


# --- the last place (n5) ------------------------------------------------------------------------

## The last place built: the line crosses the river, on foot or by railcar,
## and the railcar stops a short way past the bank and says why. Its deck is
## there again when the game is loaded.
func test_the_railcar_crosses_the_river(t: TestCase) -> void:
	var s := _in_region()
	for at in _rockfall(s):
		s.land._set_cleared(at, "rockfall", true)
	s.place.ride("railcar")
	t.check(not _rides(s, 800, 884), "no way over at first")
	s.jobs.spots_done["trestle_deck"] = true
	s.jobs.refresh_spots()
	s.vehicles.update()
	t.check(s.regions.is_open("skull_lake_north"), "the far bank opens")
	s.place.ride("railcar")
	t.check(_rides(s, 800, 888), "the rails go over")
	t.check(not _rides(s, 884, 900), "and stop at the tree")
	TestCase.put(s, Vector2(889.5, 743.5))
	s.place.ride("railcar")
	var said := _heard(s)
	s.vehicles.update()
	t.equal(said, [s.content.text("nl_line_pine")], "a line says why, once")
	s.vehicles.update()
	t.equal(said.size(), 1, "once")
	var s2 := TestCase.new_session()
	s2.from_dict(SaveSystem.whole(JSON.parse_string(JSON.stringify(s.to_dict()))))
	s2.vehicles.update()
	s2.place.ride("railcar")
	t.check(_rides(s2, 800, 888), "there again after a load")
	t.check(not s2.vehicles.bridge_mended(), "and the bridge is still to mend")


## 12: X at the river says why, by its season, while the bank across it is
## shut, and nothing once it's open.
func test_the_river_says_why(t: TestCase) -> void:
	var s := _in_region()
	TestCase.put(s, Vector2(863.5, 750.5))
	while not s.vehicles.is_water(s.place.park_tile() + Vector2i(1, 0)):
		TestCase.put(s, s.place.park_pos() + Vector2(1, 0))
	s.place.turn(GameSession.FACING_RIGHT)
	t.equal(s.regions.shut_water(), s.content.text("nl_river_shut"), "the river")
	var said := _heard(s)
	# Something to pick on the bank comes before the river, so take it first.
	for n in 5:
		if s.guide.x_hint() == s.content.text("hint_x_look"):
			break
		s.hands.interact()
	t.equal(s.interacts.run({"pos": s.place.park_pos(), "reach": s.tuning.num("world.interact_reach_tiles"), "at_door": false}), "shut_water", "X at the bank")
	t.check(said.has(s.content.text("nl_river_shut")), "reads it (%s)" % [said])
	s.clock.season = 3
	t.equal(s.regions.shut_water(), s.content.text("nl_ice_thin"), "its ice")
	s.regions.opened["skull_lake_north"] = 0
	t.equal(s.regions.shut_water(), "", "nothing once it's open")


## An older game can have left its ranger on the far bank before it opens.
func test_nobody_is_left_over_the_river(t: TestCase) -> void:
	var s := _in_region()
	TestCase.put(s, Vector2(900.5, 760.5))
	t.check(s.vehicles.come_down() != "", "it says so")
	t.equal(s.place.building(), "ranger_station", "home at the station")
	s.visit.leave_town()
	s.regions.opened["skull_lake_north"] = 0
	TestCase.put(s, Vector2(900.5, 760.5))
	t.equal(s.vehicles.come_down(), "", "not once it's open")


## The canoe goes under what's built over the river.
func test_the_canoe_goes_under_the_crossing(t: TestCase) -> void:
	var s := _in_region()
	s.jobs.spots_done["trestle_deck"] = true
	s.jobs.refresh_spots()
	s.vehicles.apply_bridge()
	s.place.ride("canoe")
	for y in range(740, 750):
		t.check(not s.vehicles.blocks(Vector2i(871, y)), "row %d" % y)
	s.place.ride("")


## The signal's nights have their flag on the map, and a dry lamp filled
## after midnight still gets that night.
func test_the_signal_is_flagged(t: TestCase) -> void:
	var s := _in_region()
	s.jobs.spots_done["signal_clean"] = true
	s.jobs.add("open_last_signal", "given")
	var steps: Array = s.jobs.def("open_last_signal")["steps"]
	for i in steps.size():
		if str(steps[i]["kind"]) == "keep":
			t.check(s.jobs.pages.step_pos("open_last_signal", i).distance_to(s.regions.spot("last_signal")) < 6.0, "flagged")
	TestCase.put(s, s.regions.spot("last_signal"))
	s.clock.set_minute(1445)
	s.regions.update(0.1)
	s.far.count("signal_oil", 4)
	s.regions.update(0.1)
	t.equal(s.far.fact("signal_nights"), 1, "the night counts")


## Play note, 28 Dec 2026: "no idea how to connect to trail". The step says to
## dig between the flags, and once that's dug, what still blocks the way.
func test_joining_a_trail_says_how(t: TestCase) -> void:
	var s := _in_region()
	var k := "open_quarry_pool"
	s.jobs.add(k, "given")
	var i := 0
	while str(s.jobs.def(k)["steps"][i]["kind"]) != "join_trail":
		i += 1
	t.equal(s.jobs.pages.join_help(k, i), s.content.text("jt_join_map_first"), "not mapped yet: map it first")
	s.map.mark_landmark("quarry_pool")
	s.sites.sites_found["quarry_pool"] = true
	for f in 4:
		s.jobs.spots_done["quarry_fence_%d" % f] = true
	var help: RefCounted = load("res://tests/test_hollowpine_region.gd").new()
	var gap: Dictionary = s.sites.trail_gap("quarry_pool")
	t.check(not gap.is_empty(), "there is digging to do")
	t.check(s.jobs.pages.join_help(k, i).contains("two red flags"), "it says how: " + s.jobs.pages.join_help(k, i))
	t.equal(s.sites.trail_block("quarry_pool"), Vector2i(-1, -1), "digging comes first")
	while not gap.is_empty():
		help._dig(s, gap["a"], gap["b"])
		gap = s.sites.trail_gap("quarry_pool")
	# All dug, and brush far along the way still cuts it off.
	var cleared := 0
	while not s.sites.site_reached("quarry_pool") and cleared < 200:
		var at: Vector2i = s.sites.trail_block("quarry_pool")
		var ob := s.land.obstacle_at(at)
		t.check(not ob.is_empty(), "something to clear at %s" % at)
		if ob.is_empty():
			break
		if cleared == 0:
			t.check(s.jobs.pages.join_help(k, i).contains(s.content.text("obstacle_" + str(ob["id"]))), "it names it: " + s.jobs.pages.join_help(k, i))
			t.equal(Vector2i(s.jobs.pages.step_pos(k, i)), at, "Show on map goes there")
			t.check(s.jobs.pages.dig_gaps().has({"a": at, "b": at}), "a red flag on the map")
			var mark: Array = s.jobs.pages.map_marks().filter(func(m: Dictionary) -> bool: return m["key"] == k)
			t.check(mark.size() == 1 and bool(mark[0]["red_flags"]), "and no other flag over it")
			t.check(s.jobs.pages.clear_marks().any(func(m: Dictionary) -> bool: return Vector2i(m["pos"]).distance_to(at) < 3.0), "an arrow over it")
		s.land._set_cleared(ob["origin"], str(ob["id"]), true)
		cleared += 1
	t.check(cleared > 0, "brush was in the way")
	t.check(s.sites.site_reached("quarry_pool"), "clearing what it names joins it (%d)" % cleared)
	t.equal(s.jobs.pages.join_help(k, i), "", "nothing more to say")
