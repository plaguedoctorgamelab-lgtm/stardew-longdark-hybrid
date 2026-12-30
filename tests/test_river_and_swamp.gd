extends RefCounted
## M3 piece 5: River and Swamp (docs/River and Swamp Spec.md), its acceptance
## lines by number.

const REGION := "river_and_swamp"
const SIX: Array[String] = ["swamp_boardwalk", "trapper_shack", "moose_lick", "lick_footbridge", "peat_cutting", "lantern_hummock"]
const FIVE: Array[String] = ["swamp_boardwalk", "trapper_shack", "moose_lick", "lick_footbridge", "peat_cutting"]
const LANDING := Vector2i(892, 1001)
const GATE := Vector2(376.5, 1261.5)
const BARRIERS: Array[String] = ["high_water", "high_water_dropping"]


## A ranger with the Northern Line open and nothing past it.
func _ready_to_go() -> GameSession:
	var s := TestCase.new_session()
	s.jobs.known["station_shipshape"]["finished"] = true
	s.visit.leave_town()
	for id: String in ["hollowpine_woods", "northern_line"]:
		s.regions.opened[id] = 0
	s.jobs.refresh_spots()
	return s


## The same, with the water let down by the wheel and the morning come.
func _inside(season: int = 1) -> GameSession:
	var s := _ready_to_go()
	s.clock.season = season
	s.clock.day = 20
	s.finds._apply_seasons()
	s.rumors.clear()
	s.map.sighted.clear()
	s.jobs.spots_done["water_gate"] = true
	s.facts.put("day:water_gate", s.clock.absolute_day() - 1)
	s.regions.open_due()
	s.jobs.refresh_spots()
	s.vehicles.apply_bridge()
	s.debug.set_time(8 * 60)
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


func _work(s: GameSession, id: String) -> void:
	TestCase.put(s, s.jobs.spot_pos(id) + Vector2(0, 0.6))
	s.hands.work_job_spot(id, true)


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


func _loaded(s: GameSession) -> GameSession:
	var again := TestCase.new_session()
	again.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	return again


func _found(s: GameSession, id: String) -> void:
	s.sites.sites_found[id] = true
	s.jobs.update(true)


func _mapped(s: GameSession, id: String) -> void:
	s.map.mapped_landmarks[id] = true


func _give(s: GameSession, things: Dictionary) -> void:
	for it: String in things:
		s.backpack.add(it, int(things[it]))


func _walk(s: GameSession, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var u := queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := u + d
			if n.x >= 340 and n.x < 1000 and n.y >= 960 and n.y < 1500 and not seen.has(n) and not s.world.is_solid(n):
				seen[n] = true
				queue.append(n)
	return seen


func _near(walk: Dictionary, at: Vector2) -> bool:
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if walk.has(Vector2i(at) + Vector2i(dx, dy)):
				return true
	return false


# --- the ways in ------------------------------------------------------------------------------

## 1: shut, on foot, in any season, and it says why.
func test_the_region_is_shut(t: TestCase) -> void:
	for season in 4:
		var s := _ready_to_go()
		s.clock.season = season
		s.clock.day = 20
		s.finds._apply_seasons()
		var walk := _walk(s, Vector2i(GATE))
		for id: String in SIX:
			t.check(s.regions.is_shut(s.world.landmark_pos(id)), "%s is shut in" % id)
			t.check(not _near(walk, s.world.landmark_pos(id)), "%s can't be walked to, season %d" % [id, season])
	var g := _ready_to_go()
	t.check(_press_x_at(g, GATE).has(g.content.text("rs_shut_water_gate")), "the gate says it has no wheel")


## 1, 5: the canoe lands by the watching place once it's open, and not before.
func test_the_canoe_lands_when_open(t: TestCase) -> void:
	var s := _ready_to_go()
	_afloat(s, Vector2(895.5, 1001.5))
	t.equal(s.vehicles.leave(), s.content.text("fb_shut_bank"), "shut: stay in the canoe")
	var o := _inside()
	_afloat(o, Vector2(895.5, 1001.5))
	o.vehicles.leave()
	t.equal(o.place.riding, "", "open: ashore")
	t.equal(o.regions.region_at(o.place.park_pos()), REGION, "on this side")


## 2: the wheel turns the gate, and the region opens the next morning, once.
func test_the_wheel_takes_a_night(t: TestCase) -> void:
	var s := _ready_to_go()
	s.backpack.add("gate_wheel", 1)
	_press_x_at(s, GATE)
	if s.pending_confirm != "":
		s.hands.work_job_spot("water_gate", true)
	t.check(s.jobs.spots_done.has("water_gate"), "turned")
	t.equal(s.backpack.count("gate_wheel"), 0, "the wheel's on it")
	t.check(not s.regions.is_open(REGION), "not that day")
	t.check(s.jobs.spot_shown("high_water_dropping") and not s.jobs.spot_shown("high_water"), "it says it's dropping")
	TestCase.put(s, Vector2(376.5, 1266.5))
	s.rest.sleep()
	t.check(s.regions.is_open(REGION), "open in the morning")
	var day := int(s.regions.opened[REGION])
	s.vehicles.apply_bridge()
	for id: String in BARRIERS:
		t.check(not s.jobs.spot_shown(id), "%s is gone" % id)
	t.check(_near(_walk(s, Vector2i(GATE)), s.world.landmark_pos("swamp_boardwalk")), "and you walk in")
	s.rest.sleep()
	t.equal(int(s.regions.opened[REGION]), day, "once")
	var again := _loaded(s)
	again.vehicles.apply_bridge()
	t.check(_near(_walk(again, Vector2i(GATE)), again.world.landmark_pos("swamp_boardwalk")), "still down after a load")


## 2, 14: a job in the Northern Line gives the wheel; a game that had done it gets it.
func test_where_the_wheel_comes_from(t: TestCase) -> void:
	var s := _ready_to_go()
	if not s.jobs.known.has("open_fire_watch"):
		s.jobs.add("open_fire_watch", "given")
	s.jobs.debug_finish("open_fire_watch")
	t.equal(s.sites.owned_anywhere("gate_wheel"), 1, "the job gives it")
	s.backpack.remove("gate_wheel", 1)
	t.equal(_loaded(s).sites.owned_anywhere("gate_wheel"), 1, "an older game finds it in the station chest")
	s.jobs.spots_done["water_gate"] = true
	t.equal(_loaded(s).sites.owned_anywhere("gate_wheel"), 0, "not once it's been used")
	s.jobs.spots_done.erase("water_gate")
	s.regions.opened[REGION] = 0
	t.equal(_loaded(s).sites.owned_anywhere("gate_wheel"), 0, "nor when the region opened without it")


## 3, 14: the last place in the south opens it without the wheel.
func test_the_span_opens_it(t: TestCase) -> void:
	var s := _ready_to_go()
	s.regions.opened["skull_lake_south"] = 0
	for i in 3:
		s.jobs.spots_done["span_%d" % i] = true
	s.regions.open_due()
	t.check(s.regions.is_open(REGION), "open")
	for id: String in BARRIERS + ["water_gate"] as Array[String]:
		t.check(not s.jobs.spot_shown(id), "%s is gone" % id)
	var older := _ready_to_go()
	older.regions.opened["skull_lake_south"] = 0
	for i in 3:
		older.jobs.spots_done["span_%d" % i] = true
	t.check(_loaded(older).regions.is_open(REGION), "a game that had built it finds it open")


## 4, 13: with only the Northern Line open, the trails reach every place.
func test_the_trails_join_every_place(t: TestCase) -> void:
	var s := _inside()
	for id: String in ["board_0", "board_1", "board_2", "lick_deck"]:
		s.jobs.spots_done[id] = true
	s.vehicles.apply_bridge()
	var walk := _walk(s, Vector2i(GATE))
	for id: String in SIX + ["wisp_fen", "sprite_market"] as Array[String]:
		t.check(_near(walk, s.world.landmark_pos(id)), "%s on foot" % id)
		_dig_trail(s, id)
		t.check(s.sites.site_reached(id), "%s by trail (left: %s)" % [id, s.sites.trail_gap(id)])


# --- the chain -----------------------------------------------------------------------------------

## 6: the region's hint, then what each place shows, and no more.
func test_each_place_leads_on(t: TestCase) -> void:
	var o := _inside()
	t.check(o.rumors.has("swamp_boardwalk"), "the way in on foot hints at the boards")
	for row: Array in [["swamp_boardwalk", ["trapper_shack"]], ["trapper_shack", ["lantern_hummock", "wisp_fen"]], ["moose_lick", ["lick_footbridge"]],
			["lick_footbridge", ["peat_cutting"]], ["peat_cutting", ["sprite_market"]]]:
		var s := _inside()
		s.rumors.clear()
		_found(s, row[0])
		t.check(s.jobs.is_active("open_" + str(row[0])), "%s's job comes when it's found" % row[0])
		var before := s.rumors.keys()
		s.jobs.debug_finish("open_" + str(row[0]))
		var shown := s.rumors.keys().filter(func(id: String) -> bool: return not before.has(id))
		shown.sort()
		t.equal(shown, row[1], "%s shows" % row[0])


## Every step that happens somewhere shows where.
func test_every_step_has_its_place(t: TestCase) -> void:
	var s := _inside()
	for id: String in FIVE:
		s.sites.sites_open[id] = true
	for id: String in SIX:
		_found(s, id)
		var steps: Array = s.content.row("jobs", "open_" + id)["steps"]
		for i in steps.size():
			t.check(s.jobs.pages.step_pos("open_" + id, i) != Vector2.INF, "%s, step %d (%s)" % [id, i, steps[i]["kind"]])


## 8: three stretches of boards, each walked at a trail's speed.
func test_the_boards(t: TestCase) -> void:
	var s := _inside()
	_found(s, "swamp_boardwalk")
	_give(s, {"hammer": 1, "planks": 30, "nails": 24})
	for i in 3:
		_work(s, "board_%d" % i)
		t.check(s.jobs.spots_done.has("board_%d" % i), "stretch %d laid" % i)
		s.vehicles.apply_bridge()
		for v: Array in s.world.meta["board_gap_%d" % i]:
			var u := Vector2i(int(v[0]), int(v[1]))
			t.check(not s.world.is_solid(u), "%s is firm" % u)
			t.equal(s.tuning.num("movement.ground_speed." + s.world.ground_at(u)), s.tuning.num("movement.ground_speed.trail"), "%s at full speed" % u)
	t.check(s.sites.site_step_done("swamp_boardwalk", "repair"), "all built")


# --- the swamp bed -------------------------------------------------------------------------------

func _shack(s: GameSession) -> void:
	_found(s, "trapper_shack")
	s.debug.repair_all("trapper_shack", true)
	s.enter_building("trapper_shack")


func _pump(s: GameSession) -> void:
	for i in s.tuning.integer("river_and_swamp.pump_goes"):
		s.regions.work_pump()


## 9: wet when it's mended, dry once pumped, wet again each spring, and only then.
func test_the_spring_flood(t: TestCase) -> void:
	var s := _inside(1)
	_shack(s)
	t.check(s.regions.flooded("trapper_shack"), "wet at first")
	s.rest.request_sleep()
	t.equal(s.pending_confirm, "", "no sleeping in it")
	(s.structures.chests["trapper_shack_locker"] as Inventory).add("nails", 5)
	_pump(s)
	t.check(not s.regions.flooded("trapper_shack"), "dry")
	t.check(s.sites.site_step_done("trapper_shack", "settle"), "and settled")
	s.rest.request_sleep()
	t.equal(s.pending_confirm, "sleep", "a bed")
	s.pending_confirm = ""
	for season in [2, 3]:
		s.clock.season = season
		t.check(not s.regions.flooded("trapper_shack"), "dry in season %d" % season)
	s.clock.day = s.tuning.integer("time.days_per_season")
	s.rest.sleep()
	t.equal([s.clock.season, s.clock.day], [0, 1], "asleep there on winter's last night")
	t.check(s.needs.energy > 50.0 and s.place.building() == "trapper_shack", "wakes safe, where they slept")
	t.check(s.regions.flooded("trapper_shack"), "with the flood in")
	t.equal((s.structures.chests["trapper_shack_locker"] as Inventory).count("nails"), 5, "the locker's dry")
	t.check(s.sites.site_step_done("trapper_shack", "settle"), "the place stays settled")
	_pump(s)
	t.check(not s.regions.flooded("trapper_shack"), "dry again")
	t.check(not _loaded(s).regions.flooded("trapper_shack"), "and after a load")


## 9: X works the pump, and the prompt says so.
func test_x_at_the_pump(t: TestCase) -> void:
	var s := _inside()
	_shack(s)
	var layout: InteriorLayout = s.interiors["trapper_shack"]
	var f := layout.find("pump")
	TestCase.put(s, {"map": "trapper_shack", "pos": Vector2(float(f["pos"][0]) + 0.5, float(f["pos"][1]) + 1.4)})
	t.equal(s.guide.x_hint(), s.content.text("hint_x_pump"), "the prompt")
	var at := s.clock.minute
	s.hands.interact()
	t.equal(s.clock.minute, at + s.tuning.integer("river_and_swamp.pump_minutes"), "an hour's pumping")


# --- the dry side ------------------------------------------------------------------------------

## The seat, and what comes at dusk in any season.
func test_the_watching_place(t: TestCase) -> void:
	for season in 4:
		var s := _inside(season)
		_found(s, "moose_lick")
		_mapped(s, "moose_lick")
		_give(s, {"hammer": 1, "planks": 4, "rope": 2, "nails": 4})
		for id: String in ["lick_post_0", "lick_post_1", "lick_seat"]:
			_work(s, id)
			t.check(s.jobs.spots_done.has(id), "%s, season %d" % [id, season])
		TestCase.put(s, s.jobs.spot_pos("lick_seat") + Vector2(0, 0.8))
		s.debug.set_time(12 * 60)
		t.check(s.regions.interact(s.place.park_pos(), 1.2), "X at noon")
		t.equal(s.far.fact("moose_watched"), 0, "nobody at noon")
		s.debug.set_time(roundi(float((s.tuning.value("light.sun." + s.clock.season_name()) as Array)[1])))
		t.equal(s.guide.x_hint(), s.content.text("rs_verb_watch_lick"), "the prompt")
		t.check(s.regions.interact(s.place.park_pos(), 1.2), "X at dusk")
		t.equal(s.far.fact("moose_watched"), 1, "seen, season %d" % season)
		t.check(s.sites.site_step_done("moose_lick", "settle"), "settled")
		var there := func() -> bool: return s.regions.props().any(func(p: Dictionary) -> bool: return str(p["sprite"]) == "obj_lick_visitors")
		t.check(not there.call(), "nobody else comes before it's open")
		s.sites.sites_open["moose_lick"] = true
		t.check(there.call(), "visitors come to watch at dusk")


## 11: the crossing, and its far gate.
func test_the_crossing_and_its_gate(t: TestCase) -> void:
	for season in 4:
		var s := _inside(season)
		_found(s, "lick_footbridge")
		_give(s, {"hammer": 1, "stones": 24, "nails": 20, "planks": 10})
		t.check(not s.jobs.spot_open("lick_deck"), "no deck before its cribs")
		for id: String in ["crib_0", "crib_1", "crib_2", "lick_deck"]:
			_work(s, id)
			t.check(s.jobs.spots_done.has(id), "%s, season %d" % [id, season])
		s.jobs.refresh_spots()
		s.vehicles.apply_bridge()
		t.check(not s.world.is_solid(Vector2i(896, 1010)), "out on the deck")
		t.check(s.world.is_solid(Vector2i(899, 1010)), "as far as the gate")
		t.check(_press_x_at(s, Vector2(898.5, 1010.5)).has(s.content.text("rs_shut_lick_gate")), "it says why")
		t.check(not _walk(s, LANDING).has(Vector2i(908, 1010)), "no way round it, season %d" % season)
		s.regions.opened["skull_lake_north"] = 0
		s.jobs.refresh_spots()
		t.check(not s.world.is_solid(Vector2i(899, 1010)), "open with the far side")
		t.check(_walk(s, LANDING).has(Vector2i(908, 1010)), "and over you go")


## A hammer or X beside each thing to build or work does that one, not its
## neighbor (the test player hit the deck's spot in place of the second crib).
func test_each_spot_answers_where_it_stands(t: TestCase) -> void:
	for id: String in SIX:
		var s := _inside()
		for open: String in FIVE:
			if id == "lantern_hummock":
				s.sites.sites_open[open] = true
		_found(s, id)
		s.map.mapped_landmarks[id] = true
		for stp: Dictionary in s.content.row("jobs", "open_" + id)["steps"]:
			for sp: String in (stp.get("spots", []) as Array) + ([stp["spot"]] if stp.has("spot") else []):
				var by := str(s.jobs.spot_row(sp)["action"])
				for d: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					var at := s.jobs.spot_pos(sp) + d
					if not s.world.is_solid(Vector2i(at)):
						t.equal(s.jobs.spot_in_reach(by, at, 1.0), sp, "%s, from %s of it" % [sp, d])
				s.jobs.spots_done[sp] = true
				s.jobs.refresh_spots()


## 10: cut, stacked, dried, taken, and it burns longer in any stove.
func test_the_fuel_dries(t: TestCase) -> void:
	var s := _inside(3)
	_found(s, "peat_cutting")
	_mapped(s, "peat_cutting")
	for id: String in ["peat_cut_0", "peat_cut_1", "peat_cut_2", "peat_cut_3", "peat_stack"]:
		_work(s, id)
		t.check(s.jobs.spots_done.has(id), "%s in winter" % id)
	TestCase.put(s, s.jobs.spot_pos("peat_stack") + Vector2(0, 0.8))
	var wet := _press_x_at(s, s.place.park_pos())
	t.check(wet.has(s.content.text("rs_peat_wet")), "still wet: %s" % [wet])
	t.equal(s.backpack.count("peat"), 0, "none to burn")
	s.clock.day += 2
	_press_x_at(s, s.place.park_pos())
	var n := s.tuning.integer("river_and_swamp.peat_each")
	t.equal(s.backpack.count("peat"), n, "dry in two days")
	t.check(s.sites.site_step_done("peat_cutting", "settle"), "settled")
	_press_x_at(s, s.place.park_pos())
	t.equal(s.backpack.count("peat"), n, "once a week")
	s.structures.stove_minutes["test_cabin"] = 0
	s.backpack.add("firewood", 1)
	s.structures.feed_stove("test_cabin", s.backpack)
	var wood := int(s.structures.stove_minutes["test_cabin"])
	s.structures.stove_minutes["test_cabin"] = 0
	s.debug.repair_all("test_cabin", true)
	s.enter_building("test_cabin")
	t.check(s.hands.feed_stove("peat"), "into the stove")
	t.check(int(s.structures.stove_minutes["test_cabin"]) > wood * 2, "it burns longer than firewood")
	t.equal(s.backpack.count("peat"), n - 1, "one used")


# --- the last place ----------------------------------------------------------------------------

func _at_the_hummock(open: int) -> GameSession:
	var s := _inside()
	for i in open:
		s.sites.sites_open[FIVE[i]] = true
	_found(s, "lantern_hummock")
	return s


## 7: it waits for the five, counts them, and nothing can be done early.
func test_the_last_place_waits_for_the_five(t: TestCase) -> void:
	for n in 6:
		var s := _at_the_hummock(n)
		s.sites.sites_open["wisp_fen"] = true      # the two that moved in don't count
		s.jobs.update(true)
		t.equal(s.regions.rest_of("lantern_hummock"), [n, 5] as Array[int], "%d of 5" % n)
		t.equal(s.jobs.known.has("open_lantern_hummock"), n == 5, "its job, with %d open" % n)
		s.debug.set_time(23 * 60)
		t.equal(s.regions.lights_out(), n == 5, "the lights, with %d open" % n)
		if n < 5:
			var said: Array = []
			s.note_read.connect(func(m: String) -> void: said.append(m))
			TestCase.put(s, s.regions.notice_pos("lantern_hummock") + Vector2(0, 1))
			t.check(s.regions.interact(s.place.park_pos(), 1.2), "the notice reads")
			t.check(not said.is_empty() and str(said[0]).contains(s.content.text("rg_notice_waits", {"n": n, "of": 5})), "it says so: %s" % [said])


## 12: three nights of it, in any season and weather, one a night.
func test_following_the_lights(t: TestCase) -> void:
	for season in 4:
		var s := _at_the_hummock(5)
		s.clock.season = season
		s.finds._apply_seasons()
		s.weather.force_now(s.clock.minute, "snow" if season == 3 else "rain")
		var walk := _walk(s, Vector2i(s.world.landmark_pos("lantern_hummock")) + Vector2i(0, 2))
		for night in 3:
			s.debug.set_time(12 * 60)
			t.check(not s.regions.lights_out(), "not by day")
			s.debug.set_time(23 * 60)
			t.check(s.regions.lights_out(), "night %d, season %d" % [night, season])
			for leg in (s.regions.row("lantern_hummock")["lights"][night] as Array).size():
				var at := s.regions.light_pos()
				t.check(_near(walk, at), "the light can be walked to: %s" % at)
				TestCase.put(s, at + Vector2(0, 1))
				s.regions.update(0.1)
			t.equal(s.far.fact("hummock_nights"), night + 1, "followed to the end")
			t.check(not s.regions.lights_out(), "one a night")
			s.clock.day += 1
		t.check(s.sites.site_step_done("lantern_hummock", "settle"), "settled")
		t.check(not s.sites.sites_open.has("cave_door"), "and nothing else opens")


## Another game loaded starts its lights from the first, and they shine in the dark.
func test_the_lights_start_over_on_a_load(t: TestCase) -> void:
	var s := _at_the_hummock(5)
	s.debug.set_time(23 * 60)
	t.equal(s.regions.glows().size(), 1, "it shines")
	var first := s.regions.light_pos()
	TestCase.put(s, first + Vector2(0, 1))
	s.regions.update(0.1)
	t.check(s.regions.light_pos() != first, "it went on ahead")
	s.regions.from_dict(s.regions.to_dict())
	t.equal(s.regions.light_pos(), first, "from the start again")


## 12: no step in the region waits for a season or the weather.
func test_no_step_waits_for_a_season(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in SIX:
		var row := s.content.row("jobs", "open_" + id)
		t.equal(str(row["season"]), "until_done", "%s's job" % id)
		for stp: Dictionary in row["steps"]:
			for sp: String in (stp.get("spots", []) as Array) + ([stp["spot"]] if stp.has("spot") else []):
				for key: String in ["shows", "waits"]:
					for head: String in ["season", "weather", "dry"]:
						t.check(not str(s.jobs.spot_row(sp).get(key, "")).contains(head + ":"), "%s's %s" % [id, sp])


# --- older games --------------------------------------------------------------------------------

## 14: a version 10 game gets the swamp's bed, empty, and nothing else changes.
func test_an_older_game_gets_the_shelter(t: TestCase) -> void:
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v10.json"))
	var was := o.duplicate(true)
	t.check(SaveSystem.upgrade(o), "upgraded")
	o["version"] = was["version"]
	t.check((o["home_life"]["shelters"]["trapper_shack"]["placed"] as Array).is_empty(), "empty")
	o["home_life"]["shelters"].erase("trapper_shack")
	o["pet"].erase("along")   # version 12, with a place it cut
	TestCase.before_v13(o, was)
	was["far"].erase("ledge")
	t.equal(YearSim.first_difference(was, o), "", "and nothing else")


## The span joins the south to this side: nobody's sent home across the river.
func test_the_span_is_a_way_home(t: TestCase) -> void:
	var s := _ready_to_go()
	s.regions.opened["skull_lake_south"] = 0
	s.jobs.unlocks["canoe"] = true
	s.vehicles.canoe_pos = Vector2(909.5, 1188.5)
	for i in 3:
		s.jobs.spots_done["span_%d" % i] = true
	s.regions.open_due()
	s.clock.season = 3
	TestCase.put(s, Vector2(1000.5, 1203.5))
	t.equal(s.vehicles.come_down(), "", "you stay")
