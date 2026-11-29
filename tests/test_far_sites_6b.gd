extends RefCounted
## Phase 6b, the far bank's sites (docs/Phase 6b Spec.md): placed on the
## land, opened by their jobs, earning once open, and the far bank's small
## things. Each wave's build adds its sites' tests here.


func _open(s: GameSession, site: String) -> void:
	s.sites_found[site] = true
	s.debug_open_site(site)


## Walks from a to b over open ground, within a box around both.
func _walk(s: GameSession, a: Vector2i, b: Vector2i, margin: int = 120) -> bool:
	var lo := Vector2i(mini(a.x, b.x) - margin, mini(a.y, b.y) - margin)
	var hi := Vector2i(maxi(a.x, b.x) + margin, maxi(a.y, b.y) + margin)
	var seen := {a: true}
	var q: Array[Vector2i] = [a]
	var head := 0
	while head < q.size():
		var t := q[head]
		head += 1
		if t.distance_to(b) <= 1.5:
			return true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var u := t + d
			if seen.has(u) or u.x < lo.x or u.y < lo.y or u.x > hi.x or u.y > hi.y:
				continue
			if s.world.is_solid(u):
				continue
			seen[u] = true
			q.append(u)
	return false


func _sites_in_wave(s: GameSession, wave: int) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in s.content.rows("sites"):
		if int(r.get("wave", 0)) == wave:
			out.append(str(r["id"]))
	return out


func test_wave_one_sites_are_on_the_land(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug_far_bank("bridge")
	var landing := Vector2i(s.world.spawn("landing"))
	for id: String in _sites_in_wave(s, 1):
		var p := Vector2i(s.site_door(id))
		t.check(s.world.in_bounds(p), "%s is on the map" % id)
		t.check(not s.world.is_solid(p + Vector2i(0, 1)) or not s.world.is_solid(p), "%s can be stood at" % id)
		t.check(_walk(s, landing, p + Vector2i(0, 1), 200), "%s can be walked to from the landing" % id)
	t.check(s.world.structure_placement("hollow_giant").size() > 0, "the Hollow Giant is built into the land")


func test_wave_one_jobs_come_after_the_bridge(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.update(true)
	t.check(not s.jobs.known.has("open_hollow_giant"), "not before the bridge")
	s.jobs.add("mend_bridge", "given")
	s.debug_far_bank("bridge")
	s.jobs.known["mend_bridge"]["finished"] = true
	s.jobs.update(true)
	for id: String in ["open_hollow_giant", "open_beaver_ponds"]:
		t.check(s.jobs.known.has(id), "%s reaches the clipboard once the bridge is mended" % id)


func test_a_site_found_early_puts_its_job_up(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites_found["beaver_ponds"] = true
	s.jobs.update(true)
	t.check(s.jobs.known.has("open_beaver_ponds"), "found by wandering: the job is up")


func test_the_hollow_giant_is_a_shelter(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug_far_bank("bridge")
	t.check(not s.structures.is_open("hollow_giant"), "broken at first")
	s.debug_repair_all("hollow_giant", true)
	t.check(s.structures.is_open("hollow_giant"), "mended")
	t.check(s.enter_building("hollow_giant"), "the ranger can go in")
	var layout: InteriorLayout = s.interiors["hollow_giant"]
	t.check(not layout.find("bed").is_empty(), "there's a bed to sleep in")
	t.check(not layout.find("chest").is_empty(), "and a pantry chest")


func test_opening_a_site_and_its_earnings(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 1
	s.clock.day = 3
	var before := s.park.money.wallet
	t.equal(s.far.earn_for(s.far.row("beaver_ponds"), s.clock.absolute_day()), 0, "nothing while it's shut")
	_open(s, "beaver_ponds")
	t.check(s.sites_open.has("beaver_ponds"), "open")
	var amount := s.far.earn_for(s.far.row("beaver_ponds"), s.clock.absolute_day())
	t.check(amount > 0, "the ponds earn once open")
	s.far.paid_day = -1
	s.clock.start_next_day()
	t.check(s.park.money.wallet > before, "paid in the morning")
	# Winter: no beaver tours.
	var winter_day := 3 * s.clock.days_per_season() + 5
	t.equal(s.far.earn_for(s.far.row("beaver_ponds"), winter_day), 0, "no tours in winter")


func test_the_props_stand_and_block(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := 0
	for p: Dictionary in s.far.props_now():
		if str(p["site"]) == "beaver_ponds":
			n += 1
	t.equal(n, 3, "the dam and two lodges")
	for tile: Vector2i in s.far.solid_tiles():
		t.check(s.world.is_solid(tile), "a prop's tile is solid")
		break


func test_the_new_pieces_at_old_sites(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in ["piece_pond_dock", "piece_outlook_telescope", "piece_cabin_woodshed", "piece_tower_dial", "piece_gord_loop"]:
		t.check(s.content.has("jobs", id), "%s is a job" % id)
	for sp: String in ["pond_dock", "outlook_telescope", "cabin_woodshed", "gord_loop"]:
		t.check(s.jobs.spot_pos(sp) != Vector2.INF, "%s has its place" % sp)
	# The dock earns once built.
	s.clock.season = 1
	var r := s.far.row("piece_pond_dock")
	t.equal(s.far.earn_for(r, s.clock.absolute_day()), 0, "no dock, no fishing permits")
	s.jobs.unlocks["pond_dock"] = true
	t.check(s.far.earn_for(r, s.clock.absolute_day()) > 0, "fishing permits once it's built")
	# The telescope marks a far site on the map.
	s.jobs.unlocks["telescope"] = true
	var rumors := s.rumors.size()
	s.far._telescope()
	t.check(s.rumors.size() > rumors, "a far site marked from the outlook")


func test_the_beavers_go_in_the_guide(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 1
	s.clock.set_minute(600)
	var b: Array = s.far.beavers_out()
	t.equal(b.size(), 2, "two beavers by day")
	s.outdoor_pos = Vector2(b[0]["pos"])
	s.far.update(0.1)
	t.check(s.wildlife.level_of("beaver") != "", "sketched once seen close")


func test_far_bank_saves_and_loads(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.far.deal = "caps"
	s.far.post = {"test_cabin": ["apple"]}
	s.far.ledge_done = true
	s.far.lost = {"pos": [10.5, 10.7], "day": 3, "place": "beaver_ponds"}
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.equal(s2.far.deal, "caps", "the raccoons' deal")
	t.equal((s2.far.post["test_cabin"] as Array).size(), 1, "post on its way")
	t.check(s2.far.ledge_done, "the ledge reached")
	t.equal(str(s2.far.lost["place"]), "beaver_ponds", "a lost visitor still waiting")


func test_an_old_save_loads_with_the_sites_unfound(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d := s.to_dict()
	d.erase("far")
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.check(not s2.sites_found.has("hollow_giant"), "the new sites are there, unfound")
	t.check(s2.far.lost.is_empty(), "nothing odd carried over")


# --- wave 2 (0.9.11) ----------------------------------------------------------------------------

func _set_phase(s: GameSession, ph: String) -> void:
	s.debug_far_site("", ph)


func test_wave_two_jobs_come_in_summer(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.add("mend_bridge", "given")
	s.jobs.known["mend_bridge"]["finished"] = true
	s.clock.season = 0
	s.jobs.update(true)
	t.check(not s.jobs.known.has("open_birch_point"), "not in spring")
	s.clock.season = 1
	s.jobs.update(true)
	for id: String in _sites_in_wave(s, 2):
		t.check(s.jobs.known.has("open_" + id), "%s's job in summer" % id)


func test_hemlock_tower_and_the_lake_forecast(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug_repair_all("hemlock_tower", true)
	t.check(s.enter_building("hemlock_tower"), "the tower can be climbed into")
	var layout: InteriorLayout = s.interiors["hemlock_tower"]
	t.check(not layout.find("bed").is_empty(), "a bunk to sleep in")
	t.check(not layout.find("radio_lake").is_empty(), "and the lake's radio")
	var lines := s.far.lake_forecast()
	t.check(lines.size() >= 2, "the radio gives the lake's forecast")
	s.clock.season = 3
	s.clock.day = 20
	s._apply_seasons()
	t.check("\n".join(s.far.lake_forecast()).contains("ice"), "in deep winter: the ice is safe")


func test_birch_point_by_season(t: TestCase) -> void:
	var s := TestCase.new_session()
	_open(s, "birch_point")
	var r := s.far.row("birch_point")
	var dps := s.clock.days_per_season()
	t.check(s.far.earn_for(r, dps + 3) > 0, "summer: swimmers")
	t.equal(s.far.earn_for(r, 3), 0, "spring: nobody")
	t.check(s.far.earn_for(r, 3 * dps + 10) > 0, "winter: skaters")
	t.check(s.far.water_near("birch_point") != Vector2.INF, "open water for the raft")
	s.clock.season = 1
	var umbrellas := 0
	for p: Dictionary in s.far.props_now():
		if str(p["sprite"]) == "obj_beach_umbrella":
			umbrellas += 1
	t.equal(umbrellas, 2, "umbrellas up in summer")


func test_left_eye_and_the_bears(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 1
	s.clock.day = 3
	t.check(s.far.bears_day(), "odd days are the bears'")
	t.check(s.far.cond("bears_bathing"), "they're in the spring")
	s.clock.day = 4
	t.check(not s.far.cond("bears_bathing"), "even days: visitors'")
	# Their job, step by step.
	s.sites_found["left_eye_island"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_bears"), "the bears' job is up once the island's found")
	s.clock.day = 5
	s.outdoor_pos = s.far.spot("left_eye_island") + Vector2(0, 3)
	_set_phase(s, "dawn")
	s.far.update(0.1)
	_set_phase(s, "day")
	s.far.update(0.1)
	s.jobs.update(true)
	t.equal(s.creatures.fact("bears_watched"), 2, "watched at two different hours")
	s.creatures.facts["near:bears"] = 3
	s.creatures.points["bears"] = 250
	s.jobs.update(true)
	s.far._spring("")
	t.equal(s.creatures.fact("bears_learned"), 1, "worked out what they want")
	s.backpack.add("planks", 2)
	s.jobs.update(true)
	s.far._spring("")
	s.jobs.update(true)
	t.check(s.jobs.is_done("cj_bears"), "the timetable settles them")
	t.check(s.site_step_done("left_eye_island", "settle"), "and the island's settle step")
	t.check(s.site_step_done("left_eye_island", "reach"), "an island counts as reached once found")
	# Winter: the bears sleep, the spring is the ranger's.
	s.clock.season = 3
	s.needs.warmth = 10.0
	s.far._spring("")
	t.check(s.needs.warmth >= s.needs.max_warmth() - 0.1, "a winter soak warms right through")


func test_the_upfalls_lift_after_dark(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.far.spot("upfalls")
	s.outdoor_pos = c
	_set_phase(s, "day")
	s.far._lift()
	t.check(s.outdoor_pos.distance_to(c) < 1.0, "by day it's just a waterfall")
	_set_phase(s, "night")
	s.far._lift()
	t.check(s.outdoor_pos.distance_to(s.far.ledge_pos()) < 1.0, "after dark it lifts you to the ledge")
	t.check(s.backpack.has("heron_feather"), "a feather from the nest")
	t.check(s.far.site_settled("upfalls"), "the ledge settles the site")
	s.far._lift()
	t.check(s.outdoor_pos.distance_to(c) < 1.5, "and floats you back down")


func test_wisp_fen_lanterns_and_lost_visitors(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.far.lantern_spots().size(), 3, "three fen pools for lanterns")
	_open(s, "wisp_fen")
	s.far.debug_lose()
	t.check(not s.far.lost.is_empty(), "a visitor is lost")
	var before := s.park.money.wallet
	s.outdoor_pos = s.far._v(s.far.lost["pos"])
	t.check(s.far.interact(s.outdoor_pos, 1.0), "X at them")
	t.check(s.far.lost.is_empty(), "found")
	t.check(s.park.money.wallet > before, "they leave a tip")
	# The wisps' lanterns.
	s.sites_found["wisp_fen"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_wisps"), "the wisps' job")
	s.creatures.facts["wisps_watched"] = 1
	s.creatures.facts["fed_love:wisps"] = 1
	s.jobs.update(true)
	s.backpack.add("wisp_lantern", 3)
	for i in 3:
		s.far._lay_lantern(i, "wisp_lantern")
	s.jobs.update(true)
	t.equal(s.creatures.fact("wisp_lanterns"), 3, "a lantern on each pool")
	s.creatures.points["wisps"] = 250
	s.outdoor_pos = s.far.spot("wisp_fen")
	_set_phase(s, "dusk")
	s.far.update(0.1)
	s.jobs.update(true)
	t.check(s.jobs.is_done("cj_wisps"), "they gather at dusk: settled")
	# Settled wisps find lost visitors at night.
	s.far.debug_lose()
	_set_phase(s, "night")
	s.far._lost_tick()
	t.check(s.far.lost.is_empty(), "the wisps lead them back")


func test_wisp_lanterns_are_made(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.content.has("recipes", "wisp_lantern"), "a recipe for wisp lanterns")
