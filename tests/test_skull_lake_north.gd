extends RefCounted
## M3 piece 3: Skull Lake North (docs/Skull Lake North Spec.md). Each test
## names the line of its "Done when" that it proves.

const MAIN: Array[String] = ["river_landing", "beaver_ponds", "hollow_giant", "hemlock_siding", "hemlock_tower", "handcar_shed"]
const LAST := "cable_ferry"
const LOADS: Array[String] = ["load_rails", "load_wheels", "load_jack"]
const PIECES: Array[String] = ["ferry_winch", "cable_drum", "ferry_timbers", "iron_runners"]


func _heard(s: GameSession) -> Array:
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	return said


func _in_region() -> GameSession:
	var s := TestCase.new_session()
	s.jobs.known["station_shipshape"]["finished"] = true
	s.visit.leave_town()
	s.rumors.clear()
	s.map.sighted.clear()
	for id: String in ["hollowpine_woods", "northern_line", "skull_lake_north"]:
		s.regions.opened[id] = 0
	s.jobs.refresh_spots()
	s.jobs.update(true)
	return s


func _job(site: String) -> String:
	return "open_landing" if site == "river_landing" else "open_" + site


func _finish(s: GameSession, job: String) -> void:
	if not s.jobs.known.has(job):
		s.jobs.add(job, "given")
	s.jobs.debug_finish(job)


func _open_six(s: GameSession) -> void:
	for id: String in MAIN:
		s.sites.sites_open[id] = true
	s.sites.sites_found[LAST] = true
	s.jobs.update(true)


func _railcar(s: GameSession, near_spot: String) -> void:
	s.jobs.unlocks["railcar"] = true
	s.vehicles.railcar_pos = s.jobs.spot_pos(near_spot) + Vector2(0, 3)
	TestCase.put(s, s.jobs.spot_pos(near_spot) + Vector2(0, 1))


func _region_jobs(s: GameSession) -> Array:
	return s.jobs.known.keys().filter(func(k: String) -> bool:
		if not s.jobs.is_active(k):
			return false
		var when := str(s.content.row("jobs", k).get("appears", "")) if s.content.has("jobs", k) else ""
		return when.contains("skull_lake_north") or MAIN.has(k.trim_prefix("open_")) or k == "open_landing")


## 1: by the bridge or by rail, one place shows and at most two jobs come.
func test_the_region_opens_on_one_place(t: TestCase) -> void:
	for spot: String in ["bridge_mend", "trestle_deck"]:
		var s := TestCase.new_session()
		s.jobs.known["station_shipshape"]["finished"] = true
		s.rumors.clear()
		s.map.sighted.clear()
		s.jobs.spots_done[spot] = true
		s.jobs.refresh_spots()
		s.jobs.update(true)
		t.check(s.regions.is_open("skull_lake_north"), "%s opens it" % spot)
		var here := s.rumors.keys().filter(func(id: String) -> bool: return s.regions.region_at(s.world.landmark_pos(id)) == "skull_lake_north")
		t.equal(here, ["dusk_river_landing"], "%s: one place shows" % spot)
		t.check(_region_jobs(s).size() <= 2, "%s: at most two jobs: %s" % [spot, _region_jobs(s)])


## 2: each place opened shows what the chain says, and nothing else.
func test_each_place_leads_to_the_next(t: TestCase) -> void:
	for row: Array in [["river_landing", ["beaver_ponds"], []], ["beaver_ponds", ["hollow_giant"], []],
			["hollow_giant", ["elf_post", "hemlock_siding"], []], ["hemlock_siding", ["hemlock_tower", "ring_of_nine"], []],
			["hemlock_tower", [], ["handcar_shed", "left_eye_island", "nose_island", "right_eye_island"]],
			["handcar_shed", ["cable_ferry"], []], ["cable_ferry", ["birch_point"], []],
			["ring_of_nine", ["upfalls"], []], ["birch_point", ["teeth"], []]]:
		var s := _in_region()
		s.rumors.clear()
		var before := s.map.sighted.keys()
		_finish(s, _job(row[0]))
		var seen := s.map.sighted.keys().filter(func(id: String) -> bool: return not before.has(id))
		seen.sort()
		var rumored := s.rumors.keys().filter(func(id: String) -> bool: return not seen.has(id) and id != str(s.content.row("sites", row[0])["landmark"]))
		rumored.sort()
		t.equal([rumored, seen], [row[1], row[2]], "%s shows" % row[0])


## 2: no more than two of the main way's jobs are on the clipboard at once.
func test_the_main_way_is_one_place_after_another(t: TestCase) -> void:
	var s := _in_region()
	for id: String in MAIN:
		var main := _region_jobs(s).filter(func(k: String) -> bool: return MAIN.has(k.trim_prefix("open_")) or k == "open_landing")
		t.equal(main, [_job(id)], "only %s's" % id)
		_finish(s, _job(id))
		s.jobs.update(true)


## 3: nothing strange has to be touched: no job on the main way asks for a
## strange place, or for anything settled.
func test_the_main_way_needs_nothing_strange(t: TestCase) -> void:
	var s := _in_region()
	for id: String in MAIN + ([LAST] as Array[String]):
		t.check(not bool(s.content.row("sites", id)["magic"]) or id == "hollow_giant", "%s is plain" % id)
		for stp: Dictionary in s.content.row("jobs", _job(id))["steps"]:
			t.check(str(stp["kind"]) in ["find", "map", "repair", "clean", "furnish", "join_trail", "sign"], "%s: %s" % [id, stp["kind"]])
		_finish(s, _job(id))
		s.sites.sites_open[id] = true
	for r: Dictionary in s.content.rows("sites"):
		if bool(r["magic"]) and str(r["id"]) != "hollow_giant":
			t.check(not s.sites.sites_open.has(r["id"]), "%s not opened" % r["id"])


## 4: the notice counts, and nothing can be built early.
func test_the_last_place_waits_for_six(t: TestCase) -> void:
	var s := _in_region()
	s.sites.sites_found[LAST] = true
	for item: String in PIECES + (["hammer"] as Array[String]):
		s.backpack.add(item, 1)
	t.equal(s.regions.rest_of(LAST), [0, 6] as Array[int], "it waits for six")
	for n in 6:
		s.jobs.update(true)
		var said: Array = []
		s.note_read.connect(func(m: String) -> void: said.append(m))
		TestCase.put(s, s.regions.notice_pos(LAST) + Vector2(0, 1))
		t.check(s.regions.interact(s.place.park_pos(), 1.2), "the notice reads")
		t.check(str(said[0]).contains(s.content.text("rg_notice_waits", {"n": n, "of": 6})), "%d open: it says so" % n)
		t.equal(s.jobs.work_spot("ferry_rig"), "", "%d open: nothing can be built" % n)
		t.check(not s.jobs.known.has("open_cable_ferry"), "%d open: no job" % n)
		s.sites.sites_open[MAIN[n]] = true
	s.jobs.update(true)
	t.check(s.jobs.known.has("open_cable_ferry"), "all six: the job comes")
	t.check(s.jobs.work_spot("ferry_rig") != "", "and it's rigged")
	var far := _in_region()
	_finish(far, "open_handcar_shed")
	for id: String in MAIN:
		far.sites.sites_open[id] = true
	far.jobs.update(true)
	t.check(far.jobs.known.has("open_cable_ferry"), "six open and the map showing it: the job comes before you walk there")


## Whether the railcar can be driven from one x to another along the line.
func _rides(s: GameSession, from: int, to: int, rows: Vector2i) -> bool:
	s.jobs.unlocks["railcar"] = true
	s.place.riding = "railcar"
	var start := Vector2i(from, rows.x)
	while s.world.ground_at(start) != "railbed" and start.y < rows.y:
		start.y += 1
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var reached := false
	while not queue.is_empty() and not reached:
		var at: Vector2i = queue.pop_back()
		reached = at.x == to
		for d: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT]:
			if not seen.has(at + d) and not s.vehicles.blocks(at + d):
				seen[at + d] = true
				queue.append(at + d)
	s.place.riding = ""
	return reached


## 5: the crossing mended, the railcar runs from the trestle to the base and
## on to the end; the pines are gone once the base is repaired.
func test_the_line_runs_to_the_end(t: TestCase) -> void:
	var s := _in_region()
	for v: Array in s.world.meta["trail_job_points"]["cutting_rockfall"]:
		s.land.cleared[Vector2i(int(v[0]), int(v[1]))] = true
	s.jobs.spots_done["trestle_deck"] = true
	s.jobs.spots_done["trestle_rail"] = true
	s.jobs.refresh_spots()
	s.vehicles.apply_bridge()
	t.check(not _rides(s, 884, 1000, Vector2i(738, 752)), "the pines are across it")
	t.equal(s.jobs.spot_shown("siding_crate"), false, "no crate yet")
	var spoke := [0]
	s.jobs.spots_changed.connect(func() -> void: spoke[0] += 1)
	_hammer(s, "hemlock_siding")
	t.check(spoke[0] > 0, "the world is told to draw again: the pines and the crate")
	t.check(_rides(s, 884, 1008, Vector2i(738, 752)), "the base mended: the pines are gone")
	t.check(not _rides(s, 884, 1090, Vector2i(738, 752)), "but the trail still cuts the line")
	s.jobs.spots_done["level_crossing"] = true
	s.vehicles.apply_bridge()
	t.check(_rides(s, 884, 1090, Vector2i(738, 752)), "the crossing mended: to the base")
	t.check(_rides(s, 1090, 1444, Vector2i(695, 705)), "and on to the end")
	t.check(s.world.ground_at(Vector2i(1012, 720)) in ["trail", "gravel"], "the trail still goes over")


## A building mended as a player mends it, by the hammer.
func _hammer(s: GameSession, id: String) -> void:
	for it: Array in [["hammer", 1], ["planks", 20], ["nails", 20], ["roofing", 8]]:
		s.backpack.add(it[0], it[1])
	for n in 60:
		s.structures.repair_action(id, s.backpack)


## 5: once the end of the line is open, the railcar runs faster.
func test_the_railcar_gets_its_grease(t: TestCase) -> void:
	var s := _in_region()
	s.place.riding = "railcar"
	var was := s.vehicles.speed(Vector2.RIGHT)
	s.sites.sites_open["handcar_shed"] = true
	t.near(s.vehicles.speed(Vector2.RIGHT), was * s.tuning.num("skull_lake_north.greased_speed"), 0.001, "a third faster")
	s.place.riding = "cart"
	t.near(s.vehicles.speed(Vector2.RIGHT), was, 0.001, "the cart isn't")


## 6: a heavy load goes on the railcar and nowhere else.
func test_a_heavy_load_needs_the_railcar(t: TestCase) -> void:
	var s := _in_region()
	_finish(s, "open_hemlock_tower")
	t.check(s.jobs.is_active("open_handcar_shed"), "the job comes with the place")
	var said := _heard(s)
	for id: String in LOADS:
		TestCase.put(s, s.jobs.spot_pos(id) + Vector2(0, 1))
		t.equal(s.jobs.spot_in_reach("x", s.place.park_pos(), 1.2), id, "%s can be stood at" % id)
		t.equal(s.jobs.work_spot(id), "", "%s: no railcar" % id)
		t.equal(said.back(), s.content.text("sk_too_heavy"), "%s: it says so" % id)
		_railcar(s, id)
		t.check(s.jobs.work_spot(id) != "", "%s: loaded" % id)
		t.equal(s.regions.railcar_bed.count(id), 1, "%s is on the flatbed" % id)
		t.equal(s.backpack.count(id), 0, "%s isn't in the pack" % id)
	var bed := s.regions.railcar_bed
	var i := 0
	while bed.item_at(i) != "load_jack":
		i += 1
	s.hands.take_from_store(bed, i)
	t.equal(said.back(), s.content.text("sk_heavy_stays"), "it can't be taken off")
	t.check(not bed.move_to_slot(i, s.backpack, 0) and not s.ground.trash_slot(bed, i) and not s.ground.drop_slot(bed, i), "nor dragged, binned or dropped")
	t.equal(bed.count("load_jack"), 1, "it's still there")
	for chest: String in s.structures.chests:
		t.equal((s.structures.chests[chest] as Inventory).room_for("load_jack"), 0, "%s's chest won't take it" % chest)
	t.equal(s.jobs.work_spot("shed_unload"), "", "it's unloaded only alongside")
	_railcar(s, "shed_unload")
	s.vehicles.railcar_pos = s.jobs.spot_pos("shed_unload") + Vector2(0, -4)
	t.check(s.jobs.work_spot("shed_unload") != "", "at the shed: unloaded")
	for id: String in LOADS:
		t.equal(bed.count(id), 0, "%s used" % id)


## 6: a full flatbed says so, and the load stays where it is.
func test_a_full_flatbed(t: TestCase) -> void:
	var s := _in_region()
	_finish(s, "open_hemlock_tower")
	_railcar(s, "load_rails")
	for i in s.regions.railcar_bed.size():
		s.regions.railcar_bed.slots[i] = {"item": "hammer", "count": 1}
	var said := _heard(s)
	t.equal(s.jobs.work_spot("load_rails"), "", "no room")
	t.equal(said.back(), s.content.text("sk_no_room"), "it says so")
	t.check(not s.jobs.spots_done.has("load_rails"), "the rails are still there")


## 6: a load on the flatbed is still there after loading the game.
func test_a_load_is_saved(t: TestCase) -> void:
	var a := _in_region()
	_finish(a, "open_hemlock_tower")
	_railcar(a, "load_rails")
	a.jobs.work_spot("load_rails")
	var s := TestCase.new_session()
	s.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	t.equal(s.regions.railcar_bed.count("load_rails"), 1, "still there")


## 7: the base is a home: a bed, a stove, two chests, and the ranger's own
## furniture, all kept by a save.
func test_the_base_is_a_home(t: TestCase) -> void:
	var a := _in_region()
	_finish(a, "open_hollow_giant")
	a.sites.sites_found["hemlock_siding"] = true
	a.jobs.update(true)
	t.check(a.jobs.is_active("open_hemlock_siding"), "its job comes")
	a.debug.repair_all("hemlock_siding", true)
	t.check(a.jobs.work_spot("siding_crate") != "", "the crate opens")
	t.check(a.enter_building("hemlock_siding"), "in you go")
	var layout: InteriorLayout = a.interiors["hemlock_siding"]
	for kind: String in ["bed", "stove", "chest", "note_board"]:
		t.check(not layout.find(kind).is_empty(), "it has a %s" % kind)
	t.check(a.structures.chests.has("hemlock_siding_freight"), "and the store")
	var home: Home = a.shelter_homes["hemlock_siding"]
	var step := -1
	var steps: Array = a.content.row("jobs", "open_hemlock_siding")["steps"]
	for i in steps.size():
		if str(steps[i]["kind"]) == "furnish":
			step = i
	for n in 3:
		t.check(not bool(a.jobs.step_checks.check("open_hemlock_siding", step)["done"]), "%d pieces: not yet" % n)
		home.placed.append({"id": "placed_%d" % n, "item": "deco_stool", "pos": [3 + n, 4]})
	a.jobs.update(true)
	t.check(bool(a.jobs.step_checks.check("open_hemlock_siding", step)["done"]), "three: a home")
	(a.structures.chests["hemlock_siding_freight"] as Inventory).add("planks", 5)
	var s := TestCase.new_session()
	s.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	t.equal((s.shelter_homes["hemlock_siding"].placed as Array).size(), 3, "the furniture is still there")
	t.equal((s.structures.chests["hemlock_siding_freight"] as Inventory).count("planks"), 5, "and the store")
	t.check(s.structures.is_open("hemlock_siding"), "and the house")


## 7: the furniture from the crate can be put down in it by hand.
func test_the_crate_furnishes_the_base(t: TestCase) -> void:
	var s := _in_region()
	s.debug.repair_all("hemlock_siding", true)
	s.jobs.work_spot("siding_crate")
	s.enter_building("hemlock_siding")
	var home: Home = s.shelter_homes["hemlock_siding"]
	for item: String in ["deco_table_lamp", "deco_stool", "interior_rug_round"]:
		t.equal(s.backpack.count(item), 1, "%s from the crate" % item)
		for i in s.backpack.slots.size():
			if s.backpack.item_at(i) == item:
				s.selected_slot = i
		var before := home.placed.size()
		for y in range(4, 8):
			for x in range(3, 9):
				if home.placed.size() == before:
					s.place._pos = Vector2(x + 0.5, y + 0.5)
					s.hands.use_item()
		t.equal(home.placed.size(), before + 1, "%s put down" % item)


## 8: the ferry crosses in every season, and brings the south shore near.
func test_the_ferry_crosses_in_every_season(t: TestCase) -> void:
	var s := _in_region()
	t.check(s.vehicles.ferry_ends().is_empty(), "none till it's built")
	_open_six(s)
	for id: String in PIECES:
		s.backpack.add(id, 1)
	s.backpack.add("planks", 8)
	s.backpack.add("nails", 8)
	t.check(s.jobs.work_spot("ferry_rig") != "" and s.jobs.work_spot("ferry_raft") != "", "built")
	var ends := s.vehicles.ferry_ends()
	for season in 4:
		s.clock.season = season
		s.clock.day = 20
		s.finds._apply_seasons()
		TestCase.put(s, ends[0])
		var was := s.clock.minute
		s.hands.interact()
		t.check(s.place.park_pos().distance_to(ends[1]) < 1.5, "season %d: over" % season)
		t.equal(s.clock.minute - was, s.tuning.integer("skull_lake_north.ferry_minutes"), "in ten minutes")
		t.check(not s.world.is_solid(s.place.park_tile()), "on dry land")
		s.hands.interact()
		t.check(s.place.park_pos().distance_to(ends[0]) < 1.5, "season %d: and back" % season)


## 8 and 11: with the trails mended, every place on the main way is joined to
## the first; the far shore was 1,156 tiles off and is under 300.
func test_every_place_is_joined(t: TestCase) -> void:
	var s := _in_region()
	for id: String in ["birch_point", "hemlock_tower", "cable_ferry"]:
		for gp: Array in s.world.meta["site_trails"][id]["gaps"]:
			_join(s, Vector2i(int(gp[0][0]), int(gp[0][1])), Vector2i(int(gp[1][0]), int(gp[1][1])))
	var from := Vector2i(s.world.landmark_pos("dusk_river_landing"))
	var apart := _steps_to(s, from, "birch_point")
	t.check(apart < 0 or apart > 800, "without the ferry it's a long way (%d)" % apart)
	s.sites._reach_cache["station"] = {}
	s.jobs.spots_done["ferry_raft"] = true
	s.vehicles.apply_bridge()
	t.check(s.sites._reach_cache.is_empty(), "what the trails join is worked out again")
	var near := _steps_to(s, from, "birch_point")
	t.check(near > 0 and near < 300, "with it, under 300 (%d)" % near)
	for id: String in ["hemlock_siding", "hemlock_tower", "handcar_shed", "teeth"]:
		t.check(_steps_to(s, from, id) > 0, "%s is joined" % id)


func _join(s: GameSession, a: Vector2i, b: Vector2i) -> void:
	for i in 60:
		var p := Vector2(a).lerp(Vector2(b), i / 59.0)
		for y in range(-2, 3):
			for x in range(-2, 3):   # wide enough to go round a tree
				s.world.set_ground(Vector2i(p) + Vector2i(x, y), "trail")


## Steps from a place's trail to a landmark's, by the game's own walk. Brush
## on the way counts as cleared.
func _steps_to(s: GameSession, from: Vector2i, id: String) -> int:
	for v: Array in s.world.meta["trail_job_points"]["road_lakeshore"]:
		s.world.set_cleared(Vector2i(int(v[0]), int(v[1])), true)
	var start := from
	var grounds: Array = s.tuning.value("sites.reach_grounds")
	for r in range(0, 14):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var n := from + Vector2i(x, y)
				if start == from and grounds.has(s.world.ground_at(n)) and not s.world.is_solid(n):
					start = n
	var steps: Dictionary = s.travel._trail_steps_from(start)
	var at := Vector2i(s.world.landmark_pos(id))
	var best := -1
	for y in range(-8, 9):
		for x in range(-8, 9):
			var n: int = steps.get(at + Vector2i(x, y), -1)
			if n >= 0 and (best < 0 or n < best):
				best = n
	return best


## 9: Skull Lake South is shut: X at the jam says why, and the canoe can't
## land there. (On foot and over the ice: tools/check_area_walls.py.)
func test_the_south_is_shut(t: TestCase) -> void:
	var s := _in_region()
	TestCase.put(s, Vector2(1204.5, 1042.2))
	var said := _heard(s)
	s.hands.interact()
	t.check(said.has(s.content.text("sk_creek_jam")), "the jam says why: %s" % [said])
	for x in range(1200, 1210):
		t.check(s.world.is_blocked(Vector2i(x, 1044)) or s.world.is_solid(Vector2i(x, 1044)), "no way through at %d" % x)
	s.clock.season = 1
	t.check(s.regions.is_shut(Vector2(960, 1100)), "its bank is shut to a canoe")


## 10: no step on the main way asks for a season, and no spot does.
func test_the_main_way_works_in_every_season(t: TestCase) -> void:
	var s := _in_region()
	for season in 4:
		s.clock.season = season
		s.clock.day = 20
		s.finds._apply_seasons()
		for id: String in MAIN + ([LAST] as Array[String]):
			var jr := s.content.row("jobs", _job(id))
			t.equal(str(jr["season"]), "until_done", "%s never lapses" % id)
			for stp: Dictionary in jr["steps"]:
				for spot: Variant in (stp.get("spots", []) as Array) + ([stp["spot"]] if stp.has("spot") else []):
					t.check(not str(s.jobs.spot_row(str(spot)).get("shows", "")).contains("season"), "%s in any season" % spot)
					var at := s.jobs.spot_pos(str(spot))
					var stand := false
					for d: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 2), Vector2.ZERO]:
						stand = stand or not s.world.is_solid(Vector2i((at + d).floor()))
					t.check(stand, "season %d: %s can be stood at" % [season, spot])


## 12: a game from before, already here: what it opened is open, its jobs
## stay, the map shows what the chain shows, and it has the ferry's pieces.
func test_a_game_from_before_goes_on(t: TestCase) -> void:
	var a := _in_region()
	for id: String in ["river_landing", "hemlock_tower"]:
		_finish(a, _job(id))
		a.sites.sites_open[id] = true
	a.jobs.add("open_ring_of_nine", "given")
	a.rumors.clear()
	a.map.sighted.clear()
	for id: String in PIECES:
		a.backpack.remove(id, a.backpack.count(id))
		for c: String in a.structures.chests:
			var inv: Inventory = a.structures.chests[c]
			inv.remove(id, inv.count(id))
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	d["version"] = 6
	d["home_life"]["shelters"].erase("hemlock_siding")
	t.check(SaveSystem.upgrade(d), "upgraded")
	var s := TestCase.new_session()
	s.from_dict(SaveSystem.whole(d))
	t.check(s.sites.sites_open.has("river_landing") and s.sites.sites_open.has("hemlock_tower"), "what was open is open")
	t.check(s.jobs.is_active("open_ring_of_nine"), "a job it had is still there")
	t.check(s.rumors.has("beaver_ponds") and s.map.sighted.has("handcar_shed"), "the map shows what comes next")
	t.check(not s.rumors.has("hollow_giant"), "and no more")
	for id: String in ["ferry_winch", "cable_drum"]:
		t.equal(s.sites.owned_anywhere(id), 1, "%s earned already" % id)
	for id: String in ["ferry_timbers", "iron_runners"]:
		t.equal(s.sites.owned_anywhere(id), 0, "%s not yet" % id)


## 9: a game left in the far south wakes at the station, and hears why.
func test_a_ranger_in_the_south_comes_back(t: TestCase) -> void:
	var s := _in_region()
	TestCase.put(s, Vector2(1000.5, 1100.5))
	t.equal(s.vehicles.come_down(), s.content.text("sk_south_shut"), "it says so")
	t.equal(s.regions.region_at(s.place.park_pos()), "lantern_meadows", "back at the station")


## 12: a game that never got here is unchanged but for the empty house.
func test_a_game_not_here_is_unchanged(t: TestCase) -> void:
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v6.json"))
	var was := o.duplicate(true)
	t.check(SaveSystem.upgrade(o), "upgraded")
	o["version"] = was["version"]
	t.check((o["home_life"]["shelters"]["hemlock_siding"]["placed"] as Array).is_empty(), "the house, empty")
	o["home_life"]["shelters"].erase("hemlock_siding")
	o["home_life"]["shelters"].erase("south_ridge_tower")
	o["home_life"]["shelters"].erase("patrol_hut")
	t.equal(YearSim.first_difference(was, o), "", "and nothing else")
