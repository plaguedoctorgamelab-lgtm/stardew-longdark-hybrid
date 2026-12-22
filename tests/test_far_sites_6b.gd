extends RefCounted
## Phase 6b, the far bank's sites (docs/Phase 6b Spec.md): placed on the
## land, opened by their jobs, earning once open, and the far bank's small
## things. Each wave's build adds its sites' tests here.


func _open(s: GameSession, site: String) -> void:
	s.sites.sites_found[site] = true
	s.debug.open_site(site)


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
	s.debug.far_bank("bridge")
	var landing := Vector2i(s.world.spawn("landing"))
	for id: String in _sites_in_wave(s, 1):
		var p := Vector2i(s.sites.site_door(id))
		t.check(s.world.in_bounds(p), "%s is on the map" % id)
		t.check(not s.world.is_solid(p + Vector2i(0, 1)) or not s.world.is_solid(p), "%s can be stood at" % id)
		t.check(_walk(s, landing, p + Vector2i(0, 1), 200), "%s can be walked to from the landing" % id)
	t.check(s.world.structure_placement("hollow_giant").size() > 0, "the Hollow Giant is built into the land")


func test_wave_one_jobs_come_after_the_bridge(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.update(true)
	t.check(not s.jobs.known.has("open_hollow_giant"), "not before the bridge")
	s.jobs.add("mend_bridge", "given")
	s.debug.far_bank("bridge")
	s.jobs.known["mend_bridge"]["finished"] = true
	s.jobs.update(true)
	for id: String in ["open_hollow_giant", "open_beaver_ponds"]:
		t.check(s.jobs.known.has(id), "%s reaches the clipboard once the bridge is mended" % id)


func test_a_site_found_early_waits_for_the_bridge(t: TestCase) -> void:
	# 0.10.52: found by the ford, the ice or the canoe, a far site's job waits
	# until the bridge is mended.
	var s := TestCase.new_session()
	for id: String in ["beaver_ponds", "river_landing", "birch_point"]:
		s.sites.sites_found[id] = true
	s.jobs.update(true)
	for id: String in ["open_beaver_ponds", "open_landing", "open_birch_point"]:
		t.check(not s.jobs.known.has(id), "%s: found early, but no job before the bridge" % id)
	s.jobs.add("mend_bridge", "given")
	s.debug.far_bank("bridge")
	s.jobs.known["mend_bridge"]["finished"] = true
	s.jobs.update(true)
	for id: String in ["open_beaver_ponds", "open_landing", "open_birch_point"]:
		t.check(s.jobs.known.has(id), "%s comes in once the bridge is mended" % id)


func test_the_hollow_giant_is_a_shelter(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.far_bank("bridge")
	t.check(not s.structures.is_open("hollow_giant"), "broken at first")
	s.debug.repair_all("hollow_giant", true)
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
	t.check(s.sites.sites_open.has("beaver_ponds"), "open")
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
	TestCase.put(s, Vector2(b[0]["pos"]))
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
	t.check(not s2.sites.sites_found.has("hollow_giant"), "the new sites are there, unfound")
	t.check(s2.far.lost.is_empty(), "nothing odd carried over")


# --- wave 2 (0.9.11) ----------------------------------------------------------------------------

func _set_phase(s: GameSession, ph: String) -> void:
	s.debug.far_site("", ph)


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
	s.debug.repair_all("hemlock_tower", true)
	t.check(s.enter_building("hemlock_tower"), "the tower can be climbed into")
	var layout: InteriorLayout = s.interiors["hemlock_tower"]
	t.check(not layout.find("bed").is_empty(), "a bunk to sleep in")
	t.check(not layout.find("radio_lake").is_empty(), "and the lake's radio")
	var lines := s.far.lake_forecast()
	t.check(lines.size() >= 2, "the radio gives the lake's forecast")
	s.clock.season = 3
	s.clock.day = 20
	s.finds._apply_seasons()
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
	t.check(s.conditions.test("far:bears_bathing"), "they're in the spring")
	s.clock.day = 4
	t.check(not s.conditions.test("far:bears_bathing"), "even days: visitors'")
	# Their job, step by step.
	s.sites.sites_found["left_eye_island"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_bears"), "the bears' job is up once the island's found")
	s.clock.day = 5
	TestCase.put(s, s.far.spot("left_eye_island") + Vector2(0, 3))
	_set_phase(s, "dawn")
	s.far.update(0.1)
	_set_phase(s, "day")
	s.far.update(0.1)
	s.jobs.update(true)
	t.equal(s.creatures.fact("bears_watched"), 2, "watched at two different hours")
	s.facts.put("near:bears", 3)
	s.creatures.points["bears"] = 250
	s.jobs.update(true)
	s.far._spring("")
	t.equal(s.creatures.fact("bears_learned"), 1, "worked out what they want")
	s.backpack.add("planks", 2)
	s.jobs.update(true)
	s.far._spring("")
	s.jobs.update(true)
	t.check(s.jobs.is_done("cj_bears"), "the timetable settles them")
	t.check(s.sites.site_step_done("left_eye_island", "settle"), "and the island's settle step")
	t.check(s.sites.site_step_done("left_eye_island", "reach"), "an island counts as reached once found")
	# Winter: the bears sleep, the spring is the ranger's.
	s.clock.season = 3
	s.needs.warmth = 10.0
	s.far._spring("")
	t.check(s.needs.warmth >= s.needs.max_warmth() - 0.1, "a winter soak warms right through")


func test_the_upfalls_lift_after_dark(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.far.spot("upfalls")
	TestCase.put(s, c)
	_set_phase(s, "day")
	s.far._lift()
	t.check(s.place.park_pos().distance_to(c) < 1.0, "by day it's just a waterfall")
	_set_phase(s, "night")
	s.far._lift()
	t.check(s.place.park_pos().distance_to(s.far.ledge_pos()) < 1.0, "after dark it lifts you to the ledge")
	t.check(s.backpack.has("heron_feather"), "a feather from the nest")
	t.check(s.far.site_settled("upfalls"), "the ledge settles the site")
	s.far._lift()
	t.check(s.place.park_pos().distance_to(c) < 1.5, "and floats you back down")


func test_wisp_fen_lanterns_and_lost_visitors(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.far.lantern_spots().size(), 3, "three fen pools for lanterns")
	_open(s, "wisp_fen")
	s.far.debug_lose()
	t.check(not s.far.lost.is_empty(), "a visitor is lost")
	var before := s.park.money.wallet
	TestCase.put(s, s.far._v(s.far.lost["pos"]))
	t.check(s.far.interact(s.place.park_pos(), 1.0), "X at them")
	t.check(s.far.lost.is_empty(), "found")
	t.check(s.park.money.wallet > before, "they leave a tip")
	# The wisps' lanterns.
	s.sites.sites_found["wisp_fen"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_wisps"), "the wisps' job")
	s.facts.put("wisps_watched", 1)
	s.facts.put("fed_love:wisps", 1)
	s.jobs.update(true)
	s.backpack.add("wisp_lantern", 3)
	for i in 3:
		s.far._lay_lantern(i, "wisp_lantern")
	s.jobs.update(true)
	t.equal(s.creatures.fact("wisp_lanterns"), 3, "a lantern on each pool")
	s.creatures.points["wisps"] = 250
	TestCase.put(s, s.far.spot("wisp_fen"))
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


# --- wave 3 (0.9.12) ----------------------------------------------------------------------------

## Walks a creature's job through its steps by their facts (for the steps
## that aren't under test).
func _facts(s: GameSession, pairs: Dictionary) -> void:
	for k: String in pairs:
		s.facts.put(k, int(pairs[k]))
	s.jobs.update(true)


func test_the_sprite_market_at_night(t: TestCase) -> void:
	var s := TestCase.new_session()
	_set_phase(s, "day")
	var stalls := 0
	for p: Dictionary in s.far.props_now():
		if str(p["sprite"]).begins_with("obj_sprite_stall"):
			stalls += 1
	t.equal(stalls, 0, "no stalls by day")
	_set_phase(s, "night")
	stalls = 0
	for p: Dictionary in s.far.props_now():
		if str(p["sprite"]).begins_with("obj_sprite_stall"):
			stalls += 1
	t.equal(stalls, 3, "three stalls at night")
	# Not settled: the stall-keepers take gifts but won't trade.
	s.backpack.add("bottle_cap", 1)
	s.far._stall(1, "bottle_cap")
	t.equal(s.backpack.count("bottle_cap"), 0, "a gift for the sprites")
	t.check(s.creatures.fact("fed:sprites") > 0, "counted")
	# Settled: a night shop, odd things for sprite goods.
	s.sites.sites_found["sprite_market"] = true
	s.jobs.update(true)
	_facts(s, {"sprites_visited": 1, "fed:sprites": 3, "near:sprites": 3})
	s.creatures.points["sprites"] = 250
	s.jobs.update(true)
	t.check(s.creatures.settled("sprites"), "two hearts: their trust")
	s.backpack.add("odd_sock", 2)
	s.far._stall(1, "odd_sock")
	var goods: Array = s.tuning.value("far_sites.sprite_goods")
	var got := 0
	for g: String in goods:
		got += s.backpack.count(g)
	t.equal(got, 1, "an odd sock for a sprite good")
	s.far._stall(1, "odd_sock")
	t.equal(s.backpack.count("odd_sock"), 1, "one trade a stall a night")


func test_raccoon_camp_and_its_deal(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites.sites_found["raccoon_camp"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_raccoons"), "the raccoons' job")
	s.far._mayor("")
	t.equal(s.creatures.fact("raccoons_met"), 1, "met the mayor")
	_facts(s, {"near:raccoons": 2})
	s.far.on_choice("far:deal", "leftovers")
	t.equal(s.far.deal, "leftovers", "the leftovers deal")
	t.check(s.conditions.test("far:deal:leftovers"), "the bin goes up")
	s.jobs.update(true)
	s.creatures.points["raccoons"] = 250
	s.backpack.add("apple", 3)
	s.far._bin("apple")
	t.equal(s.creatures.fact("raccoons_weeks"), 1, "a week's due")
	s.far._bin("apple")
	t.equal(s.creatures.fact("raccoons_weeks"), 1, "once a week")
	s.clock.start_next_day()
	for i in 7:
		s.clock.start_next_day()
	s.far._bin("apple")
	s.jobs.update(true)
	t.check(s.jobs.is_done("cj_raccoons"), "two weeks kept: a deal")
	t.check(not s.creatures.choice.has("raccoons"), "no stamp for the raccoons (like the badgers)")


func test_the_elves_and_their_post(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites.sites_found["elf_post"] = true
	s.jobs.update(true)
	t.check(s.jobs.is_active("cj_elves"), "the elves' job")
	_facts(s, {"elves_found": 1})
	s.far.on_choice("far:letter", "0")
	_facts(s, {"near:elves": 3})
	s.backpack.add("nails", 2)
	s.far._elf_doors("")
	t.equal(s.creatures.fact("elves_hinge"), 1, "the hinge mended with a nail")
	s.creatures.points["elves"] = 250
	s.jobs.update(true)
	s.far.on_choice("far:secret", "0")
	s.jobs.update(true)
	t.check(s.creatures.settled("elves"), "the secret kept: settled")
	# The post: from the station to the Old Cabin, by morning.
	s.debug.repair_all("test_cabin", true)
	s.backpack.add("apple", 1)
	s.far._post("test_cabin", "apple")
	t.equal(s.backpack.count("apple"), 0, "posted")
	var inv: Inventory = s.structures.chests["test_cabin"]
	var before := inv.count("apple")
	s.clock.start_next_day()
	t.equal(inv.count("apple"), before + 1, "arrived in the cabin's chest")


func test_the_ring_of_nine_shadows(t: TestCase) -> void:
	var s := TestCase.new_session()
	_open(s, "ring_of_nine")
	var stones := 0
	for p: Dictionary in s.far.props_now():
		if str(p["site"]) == "ring_of_nine":
			stones += 1
	t.equal(stones, 9, "nine stones")
	s.clock.season = 0
	s.debug.far_site("", "turning")
	TestCase.put(s, s.far.spot("ring_of_nine"))
	s.far._shadow_tick()
	t.check(s.far.shadow_target.has("pos"), "dawn on the equinox: the shadow points somewhere")
	TestCase.put(s, s.far._v(s.far.shadow_target["pos"]))
	t.check(s.far.interact(s.place.park_pos(), 1.0), "X where it points")
	t.equal(s.creatures.fact("shadow:spring_equinox"), 1, "found")
	t.check(s.backpack.has("lost_button"), "a ranger's old button")
	var r := s.far.row("ring_of_nine")
	t.check(s.far.earn_for(r, 13) > 0, "dawn tours on the turning day")
	t.equal(s.far.earn_for(r, 12), 0, "and not the day before")


func test_the_teeth_tune(t: TestCase) -> void:
	var s := TestCase.new_session()
	var tune: Array = s.tuning.value("far_sites.teeth_tune")
	t.equal(s.far.tune_stone(), -1, "quiet without an aurora")
	s.creatures.forced_aurora = s.clock.absolute_day()
	_set_phase(s, "night")
	t.check(s.far.tune_stone() >= 0, "a stone glows on an aurora night")
	s.far._tooth((int(tune[0]) + 1) % 7)
	t.equal(s.far.tune_pos, 0, "the wrong stone: start again")
	for k in tune.size() / 2:
		s.far._tooth(s.far.tune_stone())
	t.equal(s.far.tune_stone(), -1, "half the tune, then quiet till the next aurora")
	s.creatures.forced_aurora = s.clock.absolute_day() + 1
	s.clock.start_next_day()
	_set_phase(s, "night")
	for k in tune.size() - tune.size() / 2:
		s.far._tooth(s.far.tune_stone())
	t.check(s.far.site_settled("teeth"), "the whole tune: the Teeth are settled")


# --- wave 4 (0.9.14) ----------------------------------------------------------------------------

func test_wave_four_jobs_come_in_winter(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.add("mend_bridge", "given")
	s.jobs.known["mend_bridge"]["finished"] = true
	s.clock.season = 2
	s.jobs.update(true)
	t.check(not s.jobs.known.has("open_right_eye_island"), "not in autumn")
	s.clock.season = 3
	s.jobs.update(true)
	for id: String in ["right_eye_island", "nose_island"]:
		t.check(s.jobs.known.has("open_" + id), "%s's job in winter" % id)


func test_right_eye_and_its_lighthouse(t: TestCase) -> void:
	var s := TestCase.new_session()
	_set_phase(s, "night")
	var lit := false
	for p: Dictionary in s.far.props_now():
		if str(p["sprite"]) == "building_lighthouse_night" and int(p["frames"]) == 4:
			lit = true
	t.check(lit, "the light turns every night")
	t.check(not s.far.site_settled("right_eye_island"), "the logbook not read yet")
	TestCase.put(s, s.far.spot("right_eye_island") + Vector2(0, 2))
	t.check(s.far.interact(s.place.park_pos(), 1.0), "X at the lighthouse")
	t.check(s.backpack.has("lighthouse_logbook"), "the logbook")
	t.check(s.far.site_settled("right_eye_island"), "read: the site is settled")
	_open(s, "right_eye_island")
	var dps := s.clock.days_per_season()
	var r := s.far.row("right_eye_island")
	s.clock.season = 3
	s.clock.day = 20
	s.finds._apply_seasons()
	t.check(s.far.earn_for(r, 3 * dps + 19) > 0, "ice walks to the lighthouse in winter")
	t.equal(s.far.earn_for(r, dps + 5), 0, "none in summer")


func test_nose_island_says_not_yet(t: TestCase) -> void:
	var s := TestCase.new_session()
	var said: Array[String] = []
	s.message.connect(func(m: String) -> void: said.append(m))
	TestCase.put(s, s.far.spot("nose_island") + Vector2(0, 0.5))
	t.check(s.far.interact(s.place.park_pos(), 1.0), "X at the cave")
	t.check(said.has(s.content.text("far_cave_not_yet")), "the steps go down further than the lantern reaches")


func test_a_sign_can_stand_on_an_island(t: TestCase) -> void:
	var s := TestCase.new_session()
	var p := Vector2i(s.far.spot("nose_island")) + Vector2i(2, 2)
	t.check(s.signs.near_trail(p), "no trail, but a sign may stand by an island site")


func test_every_far_site_can_be_opened(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in s.far.rows().map(func(r: Dictionary) -> String: return str(r["id"])):
		if not s.content.has("sites", id):
			continue
		_open(s, id)
		t.check(s.sites.sites_open.has(id), "%s opens" % id)
	t.equal(s.content.rows("sites").filter(func(r: Dictionary) -> bool: return int(r.get("wave", 0)) > 0).size(), 15, "fifteen new sites")
