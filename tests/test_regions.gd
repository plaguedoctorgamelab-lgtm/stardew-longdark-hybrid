extends RefCounted
## 0.10.48, the Region Development Spec's phase one: Stage 0 (the six regions,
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
		t.equal(s.region_banner.region_at(Vector2(p)), "lantern_meadows", "%s is in Lantern Meadows" % id)
		t.check(_walk(s, home, p, 220), "%s can be walked to from the station" % id)


func test_six_regions_in_order(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.regions.region_ids(), ["lantern_meadows", "hollowpine_woods", "northern_line", "skull_lake_north", "skull_lake_south", "river_and_swamp"], "the six regions")
	t.check(s.regions.is_open("lantern_meadows"), "Lantern Meadows is open from the start")
	t.check(not s.regions.is_open("hollowpine_woods"), "the Hollowpine Woods wait for the Old Fire Road")
	t.equal(s.region_banner.region_at(s.world.landmark_pos("dusk_river_landing")), "skull_lake_north", "the landing is in Skull Lake North")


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
	for d in 3:
		t.check(not s.far.site_settled("bird_blind"), "%d days in the log: not full yet" % d)
		s.regions.hide_day = -1
		s.clock.minute = 600
		s.regions.interact(s.place.park_pos(), 1.2)
	t.equal(s.far.fact("bird_log"), 3, "three days in the log")
	t.check(s.far.site_settled("bird_blind"), "the log full: the site's settled")


## A game from before 0.11.66, when the log took five days: with three or four
## already in it, the next visit to the hide finishes it.
func test_an_old_bird_log_finishes_at_the_next_visit(t: TestCase) -> void:
	for had: int in [3, 4]:
		var s := TestCase.new_session()
		s.visit.leave_town()
		TestCase.put(s, s.jobs.spot_pos("bird_blind_hide") + Vector2(0, 1))
		s.jobs.spots_done["bird_blind_hide"] = true
		s.sites.sites_found["bird_blind"] = true
		s.map.mark_landmark("bird_blind")
		for d in had:
			s.far.count("bird_log")
		s.clock.minute = 600
		s.regions.interact(s.place.park_pos(), 1.2)
		t.check(s.far.site_settled("bird_blind"), "%d days from an older game: the log is full" % had)
		t.equal(s.far.fact("bird_log_full"), 1, "and full once")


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
	# Acceptance 6 of the Polish Pass: a wrong stone only sounds wrong; the
	# right ones stay rung.
	s.regions._strike(s.regions.stone_with_pitch(3))
	t.equal(s.regions.hum_next, 0, "out of order: nothing rung")
	s.regions._strike(s.regions.stone_with_pitch(0))
	s.regions._strike(s.regions.stone_with_pitch(1))
	s.regions._strike(s.regions.stone_with_pitch(4))
	t.equal(str(msgs[-1]), s.content.text("rg_hum_wrong", {"note": s.content.text("rg_hum_note_4")}), "a wrong one sounds wrong")
	t.equal(s.regions.hum_next, 2, "the right ones stay rung")
	s.regions._strike(s.regions.stone_with_pitch(0))
	t.equal(s.regions.hum_next, 2, "one already rung changes nothing")
	for p in [2, 3, 4]:
		s.regions._strike(s.regions.stone_with_pitch(p))
	t.check(s.far.fact("hum_tuned") > 0, "lowest to highest: tuned")
	t.check(s.far.site_settled("hum_stones"), "the Hum Stones are settled")
	# The tune found: one press plays it, once a night.
	s.clock.start_next_day()
	s.clock.minute = 1380
	s.debug.force_weather("rain")
	s.regions._strike(2)
	t.equal(str(msgs[-1]), s.content.text("rg_hum_played"), "the whole chord")
	s.regions._strike(1)
	t.equal(str(msgs[-1]), s.content.text("rg_hum_rest"), "not twice in a night")
	s.clock.start_next_day()
	s.clock.minute = 1380
	s.debug.force_weather("rain")
	s.regions._strike(1)
	t.equal(str(msgs[-1]), s.content.text("rg_hum_played"), "the next rainy night, again")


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
	t.check(not s.regions.is_open("hollowpine_woods"), "the four sites alone don't open Hollowpine")
	t.check(s.jobs.spot_shown("fire_road_key"), "the flat stone by the woodpile")
	s.jobs.work_spot("fire_road_key")
	t.check(s.backpack.has("gate_key"), "the key was under it")
	s.jobs.work_spot("fire_road_gate")
	t.check(s.jobs.spots_done.has("fire_road_gate"), "the gate unlocked")
	t.check(not s.backpack.has("gate_key"), "the key stays in the padlock")
	t.check(s.regions.is_open("hollowpine_woods"), "the player opened it: Hollowpine is open at once")
	for p: Array in s.world.meta["trail_job_points"]["fire_road_first"]:
		s.land.cleared[Vector2i(int(p[0]), int(p[1]))] = true
	s.jobs.update(true)
	t.check(s.jobs.is_done("rg_fire_road"), "the first stretch cleared: done")
	t.check(s.regions.is_open("hollowpine_woods"), "and the Hollowpine Woods are open")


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
	t.check(not s.jobs.known.has("mend_bridge"), "the kiln done: still not, the Northern Line is closed")
	s.jobs.spots_done["rail_gate"] = true
	s.jobs.refresh_spots()
	s.jobs.update(true)
	t.check(s.regions.is_open("northern_line"), "the Rail Gate opened the Northern Line")
	t.check(s.jobs.known.has("mend_bridge"), "and the Chief sends the bridge job")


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
			TestCase.put(s, s.jobs.pages.step_pos(job, i))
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


# --- Mark's region rules, 23 Dec 2026 (docs/Park in Spring Spec.md, part 5a) ---------------------

## Acceptance 1: the player never reads "area" for a part of the park.
func test_the_player_reads_region_never_area(t: TestCase) -> void:
	var s := TestCase.new_session()
	var re := RegEx.create_from_string("(?i)\\bareas?\\b")
	var fine := RegEx.create_from_string("(?i)picnic areas?")
	for r: Dictionary in s.content.rows("text"):
		var line := fine.sub(str(r["text"]), "", true)
		t.check(re.search(line) == null, "%s: %s" % [r["id"], r["text"]])


## Acceptance 2: the first three open one after another; none of the last
## three waits for another of them.
func test_what_opens_each_region(t: TestCase) -> void:
	var s := TestCase.new_session()
	var last: Array[String] = ["skull_lake_north", "skull_lake_south", "river_and_swamp"]
	for id in last:
		for other in last:
			t.check(not str(s.regions.region_row(id)["opens_when"]).contains(other), "%s doesn't need %s" % [id, other])
	t.equal(s.regions.opened.keys(), ["lantern_meadows"], "a new game: only Lantern Meadows")
	for step: Array in [["fire_road_gate", "hollowpine_woods"], ["rail_gate", "northern_line"]]:
		s.jobs.spots_done[step[0]] = true
		s.jobs.refresh_spots()
		t.check(s.regions.is_open(step[1]), "%s opens %s" % step)
	t.equal(s.regions.opened.size(), 3, "and nothing else")
	t.check(s.surveys.hint_known("dusk_river_landing"), "the Northern Line hints at a site beyond it, in a region still closed")
	s.jobs.add("mend_bridge", "given")
	s.jobs.debug_finish("mend_bridge")
	s.jobs.spots_done["bridge_mend"] = true
	s.jobs.refresh_spots()
	t.check(s.regions.is_open("skull_lake_north"), "the bridge mended: Skull Lake North")


func _finish(s: GameSession, job: String) -> void:
	if not s.jobs.known.has(job):
		s.jobs.add(job, "given")
	s.jobs.debug_finish(job)


## What the map shows of places not yet mapped: [circles, real spots].
func _shown(s: GameSession) -> Array:
	var circles := MapScreen.hints(s).map(func(h: Dictionary) -> String: return str(h["id"]))
	circles.sort()
	var spots := s.map.sighted.keys()
	spots.sort()
	return [circles, spots]


## Acceptance 3 and 4: each site shows what comes next, and nothing else.
func test_each_site_leads_to_the_next(t: TestCase) -> void:
	for row: Array in [
			["fd_survey", ["scenic_outlook", "test_cabin"], [], []],
			["open_outlook", [], ["picnic_terraces", "trout_pool"], []],
			["open_cabin", ["kettle_pond"], [], ["Water?"]],
			["open_pond", ["bird_blind"], [], ["Something in the reeds?"]],
			["open_bird_blind", ["static_tower"], [], ["Something tall?"]],
			["open_tower", [], ["broken_bridge", "logging_camp"], []],
			["open_trout_pool", ["hum_stones"], [], ["A ring of something?"]],
			["open_picnic_terraces", ["fire_road_gate"], [], ["A chained gate?"]]]:
		var s := TestCase.new_session()
		if not s.jobs.known.has(row[0]):
			s.jobs.add(row[0], "given")
		s.rumors.clear()
		s.map.sighted.clear()
		s.jobs.debug_finish(row[0])
		t.equal(_shown(s), [row[1], row[2]], "%s shows" % row[0])
		for h: Dictionary in MapScreen.hints(s):
			if not (row[3] as Array).is_empty():
				t.check((row[3] as Array).has(h["text"]), "%s: a vague name, not %s" % [row[0], h["text"]])
			var at := s.world.landmark_pos(str(h["id"]))
			t.check(float(h["radius"]) <= 16.0 and (h["center"] as Vector2).distance_to(at) < float(h["radius"]), "%s: a small circle that holds it" % h["id"])


## Acceptance 5: a barrier says why it's shut, stands in the way, and goes.
func test_a_closed_border_says_why(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	for row: Array in [["fire_road_gate", Vector2(0, 1.0)], ["line_tree", Vector2(0, 1.0)], ["high_water", Vector2(-1.2, 2.0)]]:
		var id: String = row[0]
		TestCase.put(s, s.jobs.spot_pos(id) + (row[1] as Vector2))
		t.check(s.guide.x_hint() != "" and s.guide.x_hint() != s.content.text("hint_x_pick"), "the X tag is for %s: %s" % [id, s.guide.x_hint()])
		t.check(s.world.is_solid(s.jobs.spot_tile(id)), "%s is solid" % id)
		said.clear()
		s.hands.interact()
		t.check(said.has(s.content.text(str(s.jobs.spot_row(id)["shut"]))), "X at %s says why: %s" % [id, said])
	var gap := s.jobs.spot_pos("washed_bridge")
	t.equal(s.regions.shut_line(gap + Vector2(-1.2, 0), 1.2), s.content.text("rg_shut_bridge"), "and the washed-out bridge")
	var north := Vector2i(740, 838)
	t.check(s.world.is_solid(s.jobs.spot_tile("line_tree")), "the fallen tree is in the way")
	s.jobs.spots_done["rail_gate"] = true
	s.jobs.refresh_spots()
	t.check(not s.world.is_solid(s.jobs.spot_tile("line_tree")), "the Northern Line open: the tree is gone")
	t.check(_walk(s, Vector2i(740, 847), north, 40), "and the old way is clear")
	t.equal(s.regions.shut_line(gap + Vector2(-1.2, 0), 1.2), "", "the bridge has nothing more to say")
	t.check(s.world.is_solid(s.jobs.spot_tile("high_water")), "the high water stays")
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.check(not s2.world.is_solid(s2.jobs.spot_tile("line_tree")), "still clear after a load")
	var s3 := TestCase.new_session()
	s3.from_dict(JSON.parse_string(JSON.stringify(TestCase.new_session().to_dict())))
	t.check(s3.world.is_solid(s3.jobs.spot_tile("line_tree")), "and shut after a load where it was shut")


## Acceptance 10: the station, this region's opened sites, and the first site
## opened in each other opened region.
func test_the_fast_travel_list(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	s.sites.sites_open = {}
	s.regions.opened["hollowpine_woods"] = 0   # a place in a shut region isn't offered
	for id: String in ["trout_pool", "cedar_knob", "bird_blind", "charcoal_kiln"]:
		s.sites.sites_open[id] = true
	s.sites.sites_found["hum_stones"] = true
	s.rumors["kettle_pond"] = true
	s.jobs.travel_open["kettle_pond"] = true
	var ids := func() -> Array:
		var opts := s.travel.travel_places().keys().map(func(id: String) -> Dictionary: return {"id": id})
		return s.sites._travel_short_list(opts).map(func(o: Dictionary) -> String: return str(o["id"]))
	TestCase.put(s, s.door_front("ranger_station") + Vector2(0, 1))
	t.equal(ids.call(), ["ranger_station", "trout_pool", "cedar_knob", "bird_blind"], "in the meadows: both of its sites, and the first one opened in Hollowpine")
	TestCase.put(s, s.sites.site_door("star_tarn"))
	t.equal(ids.call(), ["ranger_station", "trout_pool", "cedar_knob", "charcoal_kiln"], "in the woods: both of its sites, and the first one opened in the meadows")


## Someone in town talks of a place in a closed region: nothing on the map
## until it opens.
func test_no_hint_in_a_closed_region(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.rumors["charcoal_kiln"] = true
	t.check(not s.surveys.hint_known("charcoal_kiln"), "a rumor of the woods stays off the map")
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.refresh_spots()
	t.check(s.surveys.hint_known("charcoal_kiln"), "and shows once Hollowpine is open")


## Acceptance 5 and 7: with a hammer and everything the bridge takes, X says
## why it's shut and mends nothing while the Northern Line is closed. Mended
## early, it would use the irons the railcar needs, and the line could never open.
func test_the_bridge_cannot_be_mended_early(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	s.debug.set_time(10 * 60)
	for it: String in ["planks", "nails", "bridge_irons"]:
		s.backpack.add(it, 12)
	TestCase.put(s, s.world.spawn("bridge"))
	var gap := s.jobs.spot_pos("bridge_mend")
	for d: Vector2 in [Vector2(-1, 0), Vector2(-1.5, 0), Vector2(-2, 0)]:
		if not s.world.is_solid(Vector2i(gap + d)):
			TestCase.put(s, gap + d)
			break
	t.check(s.backpack.has("hammer"), "a hammer in the pack")
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.hands.interact()
	t.check(said.has(s.content.text("rg_shut_bridge")), "X says why: %s" % [said])
	t.check(not s.jobs.spots_done.has("bridge_mend") and s.backpack.has("bridge_irons"), "nothing mended, the irons kept")
	s.jobs.spots_done["rail_gate"] = true
	s.jobs.refresh_spots()
	s.hands.interact()
	t.check(s.jobs.spots_done.has("bridge_mend"), "the Northern Line open: X mends it")
	t.check(s.regions.is_open("skull_lake_north"), "and Skull Lake North opens")


## The irons can always be had again: whichever of the bridge and the railcar
## took the first ones, the kiln burns more for the other.
func test_there_are_irons_for_the_bridge_and_the_railcar(t: TestCase) -> void:
	for first: String in ["bridge_mend", "halt_railcar"]:
		var s := TestCase.new_session()
		_start_done(s)
		_finish(s, "open_charcoal_kiln")
		s.jobs.spots_done[first] = true
		s.jobs.update(true)
		t.check(s.jobs.known.has("kiln_burn"), "%s took the irons: the kiln burns more" % first)


## A picture asked for by name, with no fallback, is there (the region sign
## lost its picture to a rename).
func test_the_pictures_the_screens_name_exist(t: TestCase) -> void:
	var re := RegEx.create_from_string("Art\\.texture\\(\"([a-z0-9_]+)\"\\)")
	for path: String in ["res://scripts/game/main.gd", "res://scripts/ui/map_screen.gd"]:
		var src := FileAccess.get_file_as_string(path)
		for m in re.search_all(src):
			var pic := m.get_string(1)
			t.check(Art.has_picture(pic) or src.contains("has_picture(\"%s\")" % pic), "%s: %s" % [path.get_file(), pic])


## The high water has its post, and drift and reeds in it, until the way opens.
func test_the_high_water_is_marked(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in ["high_water_post", "high_water_drift", "high_water_reeds"]:
		t.check(Art.has_picture(s.jobs.spot_sprite(id)), "%s has its picture" % id)
		t.check(s.jobs.spot_shown(id), "%s shows while the way is shut" % id)
		t.equal(s.world.ground_at(Vector2i(s.jobs.spot_pos(id))), "deep_water", "%s stands in the water" % id)


# --- the Polish Pass (M2 piece 8) ------------------------------------------------------

## Acceptance 10: a short list, and "more" for the rest.
func test_travel_shows_the_nearest_and_more(t: TestCase) -> void:
	var s := TestCase.new_session()
	var opts := []
	for i in 9:
		opts.append({"id": "place_%d" % i, "minutes": 10 + i})
	opts.append({"id": "ranger_station", "minutes": 99})
	var ids := func(l: Array) -> Array: return l.map(func(o: Dictionary) -> String: return str(o["id"]))
	var got := s.travel.in_pages(opts)
	t.equal(ids.call(got[0]), ["ranger_station", "place_0", "place_1", "place_2", "place_3"], "the station, then the 4 nearest")
	t.equal(ids.call(got[1]), ["place_4", "place_5", "place_6", "place_7", "place_8"], "the rest behind more")
	t.equal(got.size(), 2, "and that's all")
	for i in range(9, 14):
		opts.append({"id": "place_%d" % i, "minutes": 10 + i})
	t.equal(s.travel.in_pages(opts).map(func(p: Array) -> int: return p.size()), [5, 5, 5], "never more on a page than fit")
	t.equal(s.travel.in_pages(opts.slice(0, 3)).size(), 1, "a few places: no more")
	t.equal(s.travel.in_pages([]), [[]], "none: an empty page")
