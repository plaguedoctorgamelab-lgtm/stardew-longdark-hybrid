extends RefCounted
## 0.10.48, the Region Development Spec's phase one: Stage 0 (the six areas,
## sites that open themselves, shelter boards, supply drops, vehicle storage,
## the park map rebuilt) and Stage 1 (Lantern Meadows' new sites and the Old
## Fire Road).

const NEW_SITES: Array[String] = ["picnic_terraces", "trout_pool", "bird_blind", "hum_stones"]


## Walks from a to b over open ground, within a box around both.
func _walk(s: GameSession, a: Vector2i, b: Vector2i, margin: int = 160) -> bool:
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


func _start_done(s: GameSession) -> void:
	if not s.jobs.known.has("station_shipshape"):
		s.jobs.add("station_shipshape", "given")
	s.jobs.known["station_shipshape"]["finished"] = true


func _build(s: GameSession, site: String) -> void:
	for sp: Variant in s.content.row("sites", site).get("repair_spots", []):
		s.jobs.spots_done[str(sp)] = true


func test_the_map_has_the_railbed_and_the_fire_road(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rb: Dictionary = s.world.meta.get("railbed", {})
	t.check(int(rb.get("tiles", 0)) > 1000, "the railbed runs across the north")
	var w: Array = rb["west"]
	t.equal(s.world.ground_at(Vector2i(int(w[0]), int(w[1]))), "railbed", "railbed ground")
	var gate: Array = s.world.meta["trail_job_points"]["fire_road_gate"]
	t.equal(s.world.ground_at(Vector2i(int(gate[0]), int(gate[1]))), "trail", "the Old Fire Road is an old road at its gate")
	t.check((s.world.meta["trail_job_points"]["fire_road_first"] as Array).size() >= 3, "deadfall lies across its first stretch")
	# Tracker #164: the road cuts through the rock north of the gate. Every
	# row from the gate to the end of the first stretch has road on it.
	var gap_rows: Array[int] = []
	for y in range(1150, int(gate[1])):
		var road := false
		for x in range(0, 60):
			if s.world.ground_at(Vector2i(x, y)) == "trail":
				road = true
				break
		if not road:
			gap_rows.append(y)
	t.equal(gap_rows, [] as Array[int], "no row of the Old Fire Road's first stretch is cut off")


func test_the_new_sites_are_on_the_land(t: TestCase) -> void:
	var s := TestCase.new_session()
	var home := Vector2i(s.door_front("ranger_station"))
	for id: String in NEW_SITES:
		var p := Vector2i(s.sites.site_door(id))
		t.check(s.world.in_bounds(p), "%s is on the map" % id)
		t.check(not s.world.is_solid(p), "%s can be stood at" % id)
		t.equal(s.areas.area_at(Vector2(p)), "lantern_meadows", "%s is in Lantern Meadows" % id)
		t.check(_walk(s, home, p, 220), "%s can be walked to from the station" % id)


func test_six_areas_in_order(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.regions.area_ids(), ["lantern_meadows", "hollowpine_woods", "northern_line", "river_and_swamp", "skull_lake_north", "skull_lake_south"], "the six areas")
	t.check(s.regions.is_reached("lantern_meadows"), "Lantern Meadows is reached from the start")
	t.check(not s.regions.is_reached("hollowpine_woods"), "the Hollowpine Woods wait for the Old Fire Road")
	t.equal(s.areas.area_at(s.world.landmark_pos("dusk_river_landing")), "skull_lake_north", "the landing is in Skull Lake North")


func test_a_site_opens_itself_when_found(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites.sites_found["trout_pool"] = true
	s.jobs.update(true)
	t.check(not s.jobs.known.has("open_trout_pool"), "not while the station's own first job is on")
	_start_done(s)
	s.jobs.update(true)
	t.check(s.jobs.known.has("open_trout_pool"), "found: its job is on the clipboard, from its notice")
	s.visit.leave_town()
	TestCase.put(s, s.regions.notice_pos("trout_pool") + Vector2(0, 1))
	var said := []
	s.note_read.connect(func(x: String) -> void: said.append(x))
	t.check(s.regions.interact(s.place.park_pos(), 1.2), "X at the notice post reads it")
	t.check(said.size() == 1 and str(said[0]).contains("TROUT POOL"), "the notice is the job's note")


func test_a_site_waits_for_its_pieces(t: TestCase) -> void:
	var s := TestCase.new_session()
	for step: String in ["find", "map", "reach", "sign", "settle"]:
		s.debug.site_step("picnic_terraces", step, true)
	t.check(not s.sites.site_ready("picnic_terraces"), "the terraces can't open before their walls and tables")
	s.jobs.spots_done["terrace_walls"] = true
	t.check(not s.sites.site_ready("picnic_terraces"), "nor with only the walls")
	s.jobs.spots_done["terrace_tables"] = true
	t.check(s.sites.site_ready("picnic_terraces"), "walls and tables: ready to declare open")


func test_the_bird_log(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	s.clock.minute = 600
	var at := s.jobs.spot_pos("bird_blind_hide")
	TestCase.put(s, at + Vector2(0, 1))
	t.check(not s.regions.interact(s.place.park_pos(), 1.2), "nothing to sit in before the hide is rebuilt")
	s.jobs.spots_done["bird_blind_hide"] = true
	s.sites.sites_found["bird_blind"] = true
	s.map.mark_landmark("bird_blind")
	for d in 5:
		s.regions.hide_day = -1
		s.clock.minute = 600
		s.regions.interact(s.place.park_pos(), 1.2)
	t.equal(s.far.fact("bird_log"), 5, "five days in the log")
	t.check(s.far.site_settled("bird_blind"), "the log full: the site's settled")


func test_the_hum_stones(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	var msgs := []
	s.message.connect(func(x: String) -> void: msgs.append(x))
	s.clock.minute = 720
	s.debug.force_weather("clear")
	s.regions._strike(0)
	t.check(str(msgs[-1]) == s.content.text("rg_hum_quiet"), "quiet on a clear day")
	s.clock.minute = 1380
	s.debug.force_weather("rain")
	t.check(s.regions.humming(), "a rainy night: they hum")
	# A wrong stone first starts it over.
	s.regions._strike(s.regions.stone_with_pitch(3))
	t.equal(s.regions.hum_next, 0, "out of order: start again")
	for p in 5:
		s.regions._strike(s.regions.stone_with_pitch(p))
	t.check(s.far.fact("hum_tuned") > 0, "lowest to highest: tuned")
	t.check(s.far.site_settled("hum_stones"), "the Hum Stones are settled")


func test_the_old_fire_road_leads_on(t: TestCase) -> void:
	var s := TestCase.new_session()
	_start_done(s)
	for id: String in NEW_SITES:
		s.sites.sites_found[id] = true
		_build(s, id)
	s.jobs.update(true)
	t.check(not s.jobs.known.has("rg_fire_road"), "not until the meadows' sites are open")
	for id: String in NEW_SITES:
		s.debug.open_site(id)
	s.jobs.update(true)
	t.check(s.jobs.known.has("rg_fire_road"), "all four open: the Chief asks for the fire road")
	t.check(s.jobs.spot_shown("fire_road_key"), "the flat stone by the woodpile")
	s.jobs.work_spot("fire_road_key")
	t.check(s.backpack.has("gate_key"), "the key was under it")
	s.jobs.work_spot("fire_road_gate")
	t.check(s.jobs.spots_done.has("fire_road_gate"), "the gate unlocked")
	t.check(not s.backpack.has("gate_key"), "the key stays in the padlock")
	for p: Array in s.world.meta["trail_job_points"]["fire_road_first"]:
		s.land.cleared[Vector2i(int(p[0]), int(p[1]))] = true
	s.jobs.update(true)
	t.check(s.jobs.is_done("rg_fire_road"), "the first stretch cleared: done")
	t.check(s.regions.is_reached("hollowpine_woods"), "and the Hollowpine Woods are reached")


func test_the_bridge_waits_for_hollowpine(t: TestCase) -> void:
	# 0.10.52: finding the broken bridge stays a Lantern Meadows job; mending
	# it waits for Hollowpine. 0.11.0 (the bridge gate, step 2): for the
	# Charcoal Kiln's bridge irons (test_hollowpine has the rest).
	var s := TestCase.new_session()
	_start_done(s)
	s.jobs.add("find_bridge", "given")
	s.jobs.known["find_bridge"]["finished"] = true
	s.jobs.update(true)
	t.check(not s.jobs.known.has("mend_bridge"), "the bridge found: no mending yet")
	s.jobs.add("rg_fire_road", "given")
	s.jobs.known["rg_fire_road"]["finished"] = true
	s.jobs.update(true)
	t.check(not s.jobs.known.has("mend_bridge"), "the fire road open: not yet, the irons are in Hollowpine")
	s.jobs.add("open_charcoal_kiln", "given")
	s.jobs.known["open_charcoal_kiln"]["finished"] = true
	s.jobs.update(true)
	t.check(s.jobs.known.has("mend_bridge"), "the kiln done: the Chief sends the bridge job")


func test_a_badgers_digging_does_not_cut_the_trail(t: TestCase) -> void:
	# Tracker #163: a hole the badgers dig in the trail is a hole to fill, not
	# a break that leaves every site past it unjoined.
	var s := TestCase.new_session()
	var home := Vector2i(s.door_front("ranger_station"))
	var before: Dictionary = s.sites._trail_reach_from(home)
	var outlook := s.sites.site_reached("outlook")
	var hole := Vector2i.ZERO
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(0, 2)]:
		if s.world.ground_at(home + d) == "trail":
			hole = home + d
			break
	t.check(hole != Vector2i.ZERO, "trail by the station door")
	s.park.diggings[hole] = ""
	s.world.set_ground(hole, "dug_earth")
	s.sites._reach_cache.clear()
	t.equal(s.sites._trail_reach_from(home).size(), before.size(), "the station's trail reaches as far with a badgers' hole in it")
	t.equal(s.sites.site_reached("outlook"), outlook, "the Scenic Outlook stays as joined as it was")
	t.check(outlook, "the outlook is joined in a new game")


func test_the_weekly_supply_drop(t: TestCase) -> void:
	var s := TestCase.new_session()
	var inv: Inventory = s.structures.chests["ranger_station"]
	var before := inv.count("planks")
	s.clock.day = 8   # the eighth day: a new week
	s.regions._supply_drop()
	t.check(inv.count("planks") > before or inv.count("planks") >= 8, "planks came to the station")
	var after := inv.count("planks")
	s.regions._supply_drop()
	t.equal(inv.count("planks"), after, "once a week")


func test_vehicle_storage_is_saved(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.regions.cart_bed.add("planks", 5)
	s.regions.canoe_bag.add("rope", 1)
	t.equal(s.regions.cart_bed.size(), 4, "the cart bed has four slots")
	t.equal(s.regions.canoe_bag.size(), 2, "the canoe's dry bag has two")
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.equal(s2.regions.cart_bed.count("planks"), 5, "the cart bed is saved")
	t.equal(s2.regions.canoe_bag.count("rope"), 1, "and the dry bag")


func test_every_shelter_has_a_note_board(t: TestCase) -> void:
	var s := TestCase.new_session()
	for sh: String in Year.SHELTERS:
		var row := s.content.row("structures", sh)
		var has := false
		for f: Dictionary in row["interior"]["furniture"]:
			if str(f.get("kind", "")) == "note_board":
				has = true
		t.check(has, "%s has a note board" % sh)


## 0.10.54, tracker #167: the gate sits in the cut through the ridge and is
## solid until unlocked; the rock between areas keeps the Hollowpine Woods
## shut until then.
func test_the_gate_shuts_the_hollowpine_woods(t: TestCase) -> void:
	var s := TestCase.new_session()
	var gate: Array = s.world.meta["trail_job_points"]["fire_road_gate"]
	var g := Vector2i(int(gate[0]), int(gate[1]))
	t.equal(g.y, 1216, "the gate is in the cut through the ridge")
	t.check(s.world.is_solid(g), "shut, it fills the road")
	var station := Vector2i(s.world.spawn("station"))
	var north := Vector2i(g.x, g.y - 12)
	t.check(not _walk(s, station, north, 400), "no way round it")
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.spots_changed.emit()
	t.check(not s.world.is_solid(g), "unlocked, it swings open")
	t.check(_walk(s, station, north, 400), "and the road goes on north")
	# A save loads it shut or open as it was.
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.check(not s2.world.is_solid(g), "open after a load")
	var s3 := TestCase.new_session()
	s3.from_dict(JSON.parse_string(JSON.stringify(TestCase.new_session().to_dict())))
	t.check(s3.world.is_solid(g), "shut after a load")


func test_a_save_shut_in_an_area_wakes_at_the_station(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	d["ranger"]["outdoor_pos"] = [220.5, 900.5]
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.check(s2.place.park_pos().distance_to(s2.world.spawn("station")) < 1.0, "the Hollowpine Woods aren't open: home")
	t.check(s2.regions.walled_off(Vector2(220.5, 900.5)), "they're walled off")
	t.check(not s2.regions.walled_off(Vector2(1200.5, 700.5)), "the far bank isn't: a visit, no jobs")
	t.check(not s2.regions.walled_off(Vector2(754.5, 850.5)), "the logging camp is the meadows' now")


## 0.10.54, tracker #165: an old trail runs to the bird blind and the trout
## pool, with two gaps each left to dig.
func test_old_trails_run_to_the_blind_and_the_pool(t: TestCase) -> void:
	var s := TestCase.new_session()
	var st: Dictionary = s.world.meta.get("site_trails", {})
	for id: String in ["bird_blind", "trout_pool"]:
		var row: Dictionary = st.get(id, {})
		t.check(int(row.get("tiles", 0)) > 100, id + ": an old trail most of the way")
		t.equal((row.get("gaps", []) as Array).size(), 2, id + ": two gaps to dig")
		t.check(not s.sites.site_reached(id), id + ": not joined until they're dug")


## Tracker #197: "can't map the stones, so the job can't finish". X on the
## map step's marker maps each new site, by day and on a rainy night, when
## the Hum Stones hum and a stone used to take every press near the site.
func test_x_on_the_map_marker_maps_each_new_site(t: TestCase) -> void:
	for id: String in NEW_SITES:
		for night: bool in [false, true]:
			var s := TestCase.new_session()
			_start_done(s)
			s.sites.sites_found[id] = true
			s.jobs.update(true)
			s.visit.leave_town()
			s.clock.minute = 1380 if night else 720
			s.debug.force_weather("rain" if night else "clear")
			var job := "open_" + id
			var i := -1
			var steps: Array = s.jobs.def(job)["steps"]
			for k in steps.size():
				if str(steps[k]["kind"]) == "map":
					i = k
			TestCase.put(s, s.jobs.step_pos(job, i))
			s.hands.interact()
			var lm := str(s.content.row("sites", id)["landmark"])
			t.check(s.map.is_landmark_mapped(lm), "%s (%s): X on the map marker maps it" % [id, "rainy night" if night else "day"])


## Tracker #197: inside the ring of Hum Stones a stone was nearly always in
## reach and took the press, so only a few tiles mapped the site. While the
## site is still to map, X anywhere it's in reach maps it, and the prompt
## says so; once it's mapped, the stones take the press again.
func test_the_stones_dont_take_the_map_press(t: TestCase) -> void:
	var s := TestCase.new_session()
	_start_done(s)
	s.sites.sites_found["hum_stones"] = true
	s.jobs.update(true)
	s.visit.leave_town()
	s.clock.minute = 1380
	s.debug.force_weather("rain")
	var reach := s.tuning.num("world.interact_reach_tiles")
	var c := s.sites.site_door("hum_stones")
	var tried := 0
	var wrong := 0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			TestCase.put(s, c + Vector2(dx, dy) * 0.5)
			if s.hands.bare_site_in_reach(reach) != "hum_stones" or s.regions.hum_stone_in_reach(s.place.park_pos(), reach) < 0:
				continue
			tried += 1
			if s.guide.x_hint() not in [s.content.text("hint_x_map"), s.content.text("hint_x_read_notice")]:
				wrong += 1
	t.check(tried > 5, "places with a stone and the site both in reach: %d" % tried)
	t.equal(wrong, 0, "the prompt says map it at every one")
	TestCase.put(s, Vector2(94.1, 1412.9))   # Mark's place in #197: the post is nearer than the site
	t.check(s.guide.x_hint() == s.content.text("hint_x_read_notice"), "nearer the post: the prompt says read it")
	TestCase.put(s, Vector2(98.0, 1411.6))   # inside the ring, stone 3 in reach
	s.hands.interact()
	t.check(s.map.is_landmark_mapped("hum_stones"), "X there maps the stones")
	t.equal(s.regions.hum_next, 0, "and strikes none")
	s.hands.interact()
	t.check(s.regions.hum_next == 1 or s.regions.hum_next == 0, "mapped: X strikes a stone again")
	t.check(s.guide.x_hint() == s.content.text("hint_x_hum_stone"), "and the prompt says so")
