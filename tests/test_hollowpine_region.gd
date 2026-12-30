extends RefCounted
## M3 piece 1: Hollowpine by Mark's region rules (docs/M3 Feature Complete.md,
## "Hollowpine's region design"). Each test names the line it proves.

const FOUR: Array[String] = ["charcoal_kiln", "cedar_knob", "sap_camp", "star_tarn"]
const LAST := "hollowpine_halt"


func _start_done(s: GameSession) -> void:
	if not s.jobs.known.has("station_shipshape"):
		s.jobs.add("station_shipshape", "given")
	s.jobs.known["station_shipshape"]["finished"] = true


func _woods(started: bool = true) -> GameSession:
	var s := TestCase.new_session()
	if started:
		_start_done(s)
	s.visit.leave_town()
	s.rumors.clear()
	s.map.sighted.clear()
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.refresh_spots()
	return s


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


func _heard(s: GameSession) -> Array:
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.note_read.connect(func(m: String) -> void: said.append(m))
	return said


## The names of the woods' sites.
func _names(s: GameSession) -> Array:
	return (FOUR + ([LAST] as Array[String])).map(func(id: String) -> String: return s.content.text(str(s.content.row("sites", id)["name"])))


## Acceptance 1: the road opened, the kiln shows as a small circle, and no more.
func test_the_road_opened_shows_the_kiln(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.rumors.clear()
	t.equal(_shown(s), [[], []], "the road shut: nothing")
	var said := _heard(s)
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.refresh_spots()
	t.equal(_shown(s), [["charcoal_kiln"], []], "the road open: the kiln, and nothing else")
	t.check(said.has(s.content.text("rg_new_mark")), "and a line says there's a new mark: %s" % [said])
	var h: Dictionary = MapScreen.hints(s)[0]
	t.equal(h["text"], "Kiln?", "a vague name")


## Acceptance 2 and 3: each site shows what comes next, and nothing else.
func test_each_site_leads_to_the_next(t: TestCase) -> void:
	for row: Array in [
			["open_charcoal_kiln", ["cedar_knob"], [], "Tower?"],
			["open_cedar_knob", [], ["sap_camp", "star_tarn"], ""],
			["open_sap_camp", [LAST], [], "Station?"],
			["open_star_tarn", [LAST], [], "Station?"]]:
		var s := _woods(false)
		s.rumors.clear()
		_finish(s, row[0])
		t.equal(_shown(s), [row[1], row[2]], "%s shows" % row[0])
		for h: Dictionary in MapScreen.hints(s):
			t.equal(h["text"], row[3], "%s: a vague name" % row[0])
			var at := s.world.landmark_pos(str(h["id"]))
			t.check(float(h["radius"]) <= 16.0 and (h["center"] as Vector2).distance_to(at) < float(h["radius"]), "%s: a small circle that holds it" % h["id"])


## Acceptance 4: with fewer than four sites open the last place's job waits,
## and its notice says for what, naming nothing. With four, it comes.
func test_the_last_place_waits_for_the_other_four(t: TestCase) -> void:
	var s := _woods()
	s.sites.sites_found[LAST] = true
	s.backpack.add("hammer", 1)
	for n in FOUR.size() + 1:
		s.jobs.update(true)
		var said := _heard(s)
		TestCase.put(s, s.regions.notice_pos(LAST) + Vector2(0, 1))
		t.check(s.regions.interact(s.place.park_pos(), 1.2), "the notice reads")
		var note := str(said[0])
		if n < FOUR.size():
			t.check(not s.jobs.known.has("open_hollowpine_halt"), "%d open: no job yet" % n)
			t.check(note.contains(s.content.text("rg_notice_waits", {"n": n, "of": 4})), "%d open: the notice says what it waits for: %s" % [n, note])
			for nm: String in _names(s):
				t.check(not note.contains(nm), "%d open: it doesn't name %s" % [n, nm])
			t.equal(s.jobs.work_spot("halt_key"), "", "%d open: the key stays where it is" % n)
			t.check(not s.backpack.has("line_key"), "%d open: no key" % n)
			s.sites.sites_open[FOUR[n]] = true
		else:
			t.check(s.jobs.known.has("open_hollowpine_halt"), "all four open: the job comes")
			t.check(note.contains(s.content.text("jnote_open_hollowpine_halt")), "and the notice is the job's")
			s.jobs.work_spot("halt_key")
			t.check(s.backpack.has("line_key"), "and the key can be taken")


## Acceptance 5: each shut gate says why, naming no place not yet found.
func test_a_shut_gate_names_nothing(t: TestCase) -> void:
	var s := _woods()
	for row: Array in [["rail_gate", Vector2(-1, 0), "hw_rail_gate_shut"], ["station_road_gate", Vector2(-1.2, 0), "hw_gate_rusted"], ["station_road_gate", Vector2(1.2, 0), "hw_gate_other_side"]]:
		var said := _heard(s)
		TestCase.put(s, s.jobs.spot_pos(row[0]) + (row[1] as Vector2))
		s.hands.interact()
		t.check(said.has(s.content.text(row[2])), "X at %s says why: %s" % [row[0], said])
		t.check(not s.jobs.spots_done.has(row[0]), "%s stays shut" % row[0])
		for nm: String in _names(s) + ["Halt"]:
			t.check(not s.content.text(row[2]).contains(nm), "%s doesn't name %s" % [row[2], nm])
	s.sites.sites_open[LAST] = true
	TestCase.put(s, s.jobs.spot_pos("station_road_gate") + Vector2(-1.2, 0))
	s.hands.interact()
	t.check(s.jobs.spots_done.has("station_road_gate"), "the last place open: the bolt draws, from the woods")


## The clipboard doesn't name what the map only hints at.
func test_the_first_job_in_the_woods_names_only_the_kiln(t: TestCase) -> void:
	var s := _woods()
	for id: String in ["jn_hw_kiln_track", "jnote_hw_kiln_track", "js_hw_kiln_track"]:
		for site: String in ["cedar_knob", "sap_camp", "star_tarn", LAST]:
			var nm := s.content.text(str(s.content.row("sites", site)["name"])).trim_suffix(" Fire Tower")
			t.check(not s.content.text(id).contains(nm), "%s doesn't name %s" % [id, nm])


## A game saved by the friends' build (version 4), partway into the woods.
func _older(done: Array, halt_begun: bool) -> GameSession:
	var a := TestCase.new_session()
	_start_done(a)
	a.jobs.spots_done["fire_road_gate"] = true
	a.regions.opened["hollowpine_woods"] = 17
	for id: String in done:
		a.sites.sites_found[id] = true
		a.sites.sites_open[id] = true
		a.jobs.add("open_" + id, "given")
		a.jobs.known["open_" + id]["finished"] = true
	if halt_begun:
		a.sites.sites_found[LAST] = true
		a.jobs.add("open_hollowpine_halt", "given")
	a.rumors.clear()
	a.map.sighted.clear()
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	d["version"] = 4
	SaveSystem.upgrade(d)
	var s := TestCase.new_session()
	s.from_dict(SaveSystem.whole(d))
	return s


## Acceptance 6: an older game keeps what it found and opened, its map shows
## what its sites show now, and a last place already begun can be finished.
func test_an_older_game_keeps_its_woods(t: TestCase) -> void:
	for row: Array in [
			[[], ["charcoal_kiln"], []],
			[["charcoal_kiln"], ["cedar_knob", "charcoal_kiln"], []],
			[["charcoal_kiln", "sap_camp"], ["cedar_knob", "charcoal_kiln", LAST], []],
			[["cedar_knob"], ["charcoal_kiln"], ["sap_camp", "star_tarn"]]]:
		var s := _older(row[0], false)
		t.equal(s.sites.sites_open.keys().filter(func(id: String) -> bool: return id in FOUR), row[0], "%s: still open" % [row[0]])
		t.equal(_shown(s), [row[1], row[2]], "%s: the map" % [row[0]])
	var s := _older(["charcoal_kiln"], true)
	s.jobs.update(true)
	t.check(s.jobs.is_active("open_hollowpine_halt"), "a last place already begun: its job stays")
	s.jobs.work_spot("halt_key")
	t.check(s.backpack.has("line_key"), "its key can be taken")
	s.visit.leave_town()
	TestCase.put(s, s.jobs.spot_pos("rail_gate") + Vector2(-1, 0))
	s.jobs.work_spot("rail_gate")
	t.check(s.regions.is_open("northern_line"), "and the way on opens")


## A real game from 0.11.63, in the woods with the kiln open: the map now
## shows where to go next.
func test_a_real_older_game_in_the_woods(t: TestCase) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v3_woods_open.json"))
	var open: Array = d["sites"]["open"]
	t.check(SaveSystem.upgrade(d), "upgraded")
	var s := TestCase.new_session()
	s.from_dict(SaveSystem.whole(d))
	t.equal(s.sites.sites_open.keys(), open, "every site it had open")
	t.check(s.regions.is_open("hollowpine_woods") and s.sites.sites_open.has("charcoal_kiln"), "the woods and the kiln")
	t.check(s.surveys.hint_known("cedar_knob"), "the next place shows")
	t.check(not s.surveys.hint_known(LAST), "the last place doesn't")
	t.equal(YearSim.round_trip_difference(s), "", "and it saves again")


## A game that never reached the woods is told nothing by the upgrade.
func test_an_older_game_outside_the_woods_is_unchanged(t: TestCase) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v4.json"))
	var was: Dictionary = d.duplicate(true)
	SaveSystem.upgrade(d)
	if not (was["regions"]["opened"] as Dictionary).has("hollowpine_woods"):
		d["version"] = was["version"]
		d["home_life"]["shelters"].erase("fire_watch")   # the lookout, empty, from version 6
		d["home_life"]["shelters"].erase("hemlock_siding")   # and the second home, from version 7
		d["home_life"]["shelters"].erase("south_ridge_tower")
		d["home_life"]["shelters"].erase("patrol_hut")   # and the hut, from version 9
		d["home_life"]["shelters"].erase("trapper_shack")
		d["needs"].erase("fed")   # from version 10
		d["pet"].erase("along")   # version 12, with a place it cut
		TestCase.before_v13(d, was)
		was["far"].erase("ledge")
		t.equal(YearSim.first_difference(was, d), "", "nothing else changed")
	else:
		t.check((d["session"]["rumors"] as Array).has("charcoal_kiln") or (d["map"]["landmarks"] as Array).has("charcoal_kiln"), "the kiln shows")


## The kiln's ash pit is pressed with X and is tidied, with no firewood: the
## later burn's spot is on the same tile and took the press (found by the test
## player, 26 Dec; in the game since 0.11.3).
func test_the_ash_pit_takes_the_press(t: TestCase) -> void:
	var s := _woods()
	s.sites.sites_found["charcoal_kiln"] = true
	s.jobs.update(true)
	var pit := s.jobs.spot_pos("kiln_ash_pit")
	t.equal(s.jobs.spot_in_reach("x", pit + Vector2(0, 1), 1.2), "kiln_ash_pit", "the pit is what X reaches")
	s.jobs.work_spot("kiln_ash_pit")
	t.check(s.jobs.spots_done.has("kiln_ash_pit"), "tidied")
	t.check(not s.jobs.spot_shown("kiln_burn_load"), "the burn waits for its own job")
	s.jobs.add("kiln_burn", "given")
	t.equal(s.jobs.spot_in_reach("x", pit + Vector2(0, 1), 1.2), "kiln_burn_load", "and comes with it")


## Two spots worked the same way on the same tile are never both there from
## the start: one would take the other's press.
func test_no_two_spots_share_a_press(t: TestCase) -> void:
	var s := TestCase.new_session()
	var seen := {}
	for r: Dictionary in s.content.rows("job_spots"):
		if not r.has("pos") or str(r.get("action", "")) == "" or str(r.get("shows", "")) != "":
			continue
		var at := "%s %s %s" % [r["where"], r["pos"], r["action"]]
		t.check(not seen.has(at), "%s and %s are on one tile" % [r["id"], seen.get(at, "")])
		seen[at] = r["id"]


func _all_steps(s: GameSession, site: String) -> void:
	s.sites.sites_found[site] = true
	for step: String in GameSession.SITE_STEPS:
		s.sites.site_overrides[site + ":" + step] = true


## A place's own work is all done before it opens (review, 26 Dec): the last
## place can't be opened ahead of its job, nor the lookout ahead of its aerial.
func test_a_place_opens_only_when_its_job_lets_it(t: TestCase) -> void:
	var s := _woods()
	_all_steps(s, LAST)
	s.jobs.update(true)
	s.sites._auto_open_sites()
	t.check(not s.sites.sites_open.has(LAST), "built and signed early, the last place stays shut")
	t.equal(s.jobs.work_spot("station_road_gate"), "", "and so does the gate home")
	for id: String in FOUR:
		s.sites.sites_open[id] = true
	s.jobs.update(true)
	s.sites._auto_open_sites()
	t.check(s.sites.sites_open.has(LAST), "with the other four open, it opens")
	var s2 := _woods()
	_all_steps(s2, "cedar_knob")
	s2.sites._auto_open_sites()
	t.check(not s2.sites.sites_open.has("cedar_knob"), "no aerial: the lookout isn't open")
	s2.jobs.mark_spot_done("cedar_radio")
	s2.sites._auto_open_sites()
	t.check(s2.sites.sites_open.has("cedar_knob"), "the aerial up: it opens")
	# An older game's lookout, open without its aerial, stays open.
	var s3 := _woods()
	_all_steps(s3, "cedar_knob")
	s3.sites.sites_open["cedar_knob"] = true
	t.check(s3.sites.site_ready("cedar_knob"), "one already open keeps its visitors")


func _clear(s: GameSession, points: Array) -> void:
	for v: Vector2i in s.jobs.step_checks._clear_targets({"points": points})["tiles"]:
		var ob := s.land.obstacle_at(v)
		if not ob.is_empty():
			s.land._set_cleared(ob["origin"], str(ob["id"]), true)


## The kiln's and the lookout's flags mark the three tiles between the fire
## road and the Kiln Track, not a dig straight across the ridge and the river
## (found by the test player, 26 Dec). Dug and cleared, the kiln is joined.
func test_the_kiln_track_is_flagged_where_it_stops_short(t: TestCase) -> void:
	var s := _woods()
	_clear(s, ["fire_road_first"])
	for site: String in ["charcoal_kiln", "cedar_knob"]:
		var gap := s.sites.trail_gap(site)
		t.check(not gap.is_empty(), site + ": something to dig")
		if gap.is_empty():
			return
		var a: Vector2i = gap["a"]
		var b: Vector2i = gap["b"]
		t.check(Vector2(a).distance_to(Vector2(b)) <= 6.0 and a.x < 40, "%s: a short dig off the fire road (%s to %s)" % [site, a, b])
	# Gap by gap, along then across, as a player digs: the second is by the kiln.
	var dug := 0
	for _n in 3:
		var g: Dictionary = s.sites.trail_gap("charcoal_kiln")
		if g.is_empty():
			break
		var at: Vector2i = g["a"]
		while at != g["b"]:
			var across := Vector2i(signi(g["b"].x - at.x), 0)
			var along := Vector2i(0, signi(g["b"].y - at.y))
			# Round a rock or a tree, as a player does.
			at += along if across == Vector2i.ZERO or (along != Vector2i.ZERO and s.world.is_solid(at + across)) else across
			if not s.sites._is_track(at):
				s.land._set_dug(at, true)
				dug += 1
	t.check(dug <= 6, "only a few tiles in all (%d)" % dug)
	t.equal(s.sites.trail_gap("charcoal_kiln"), {}, "dug, with brush still on the track: nothing more to dig")
	t.check(not s.sites.site_reached("charcoal_kiln"), "but the brush keeps it apart")
	_clear(s, ["road_kiln_track"])
	t.check(s.sites.site_reached("charcoal_kiln"), "cleared, the kiln is joined to the park's trails")
	var last: Dictionary = s.sites.trail_gap("cedar_knob")
	t.check(not last.is_empty() and Vector2(last["a"]).distance_to(Vector2(last["b"])) <= 10.0, "and the lookout wants only its last steps (%s)" % [last])


## Following the flags alone, gap after gap, leaves every place in the woods
## joined once the brush is cleared: no bit is left to dig with no flag on it
## (the old trail to the fourth place stopped two tiles short of the Kiln
## Track, and one flag stood off the trail, so it never came down).
func test_the_flags_lead_all_the_way_to_every_place(t: TestCase) -> void:
	var s := _woods()
	_clear(s, ["fire_road_first", "road_kiln_track"])
	for site: String in ["charcoal_kiln", "cedar_knob", "sap_camp", "star_tarn", LAST]:
		var asked := []
		var gap: Dictionary = s.sites.trail_gap(site)
		while not gap.is_empty() and asked.size() < 8:
			t.check(not asked.has(gap), "%s: a gap once dug isn't asked for again (%s)" % [site, gap])
			asked.append(gap)
			_dig(s, gap["a"], gap["b"])
			gap = s.sites.trail_gap(site)
		t.check(gap.is_empty(), site + ": the digging ends")
		_clear_track(s, site)
		t.check(s.sites.site_reached(site), "%s: joined once the brush is gone (dug %s)" % [site, asked])


## Digs from the trail by one flag to the trail by the other, round rocks.
func _dig(s: GameSession, a: Vector2i, b: Vector2i) -> void:
	var from := {a: a}
	var queue: Array[Vector2i] = [a]
	var head := 0
	var box := Rect2i(a, Vector2i.ONE).expand(b).grow(20)
	while head < queue.size() and not from.has(b):
		var at := queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := at + d
			if not from.has(n) and box.has_point(n) and (not s.world.is_solid(n) or not s.land.obstacle_at(n).is_empty()):
				from[n] = at
				queue.append(n)
	var p := b
	while from.has(p) and p != a:
		if not s.sites._is_track(p):
			s.land._set_dug(p, true)
		p = from[p]


## Clears every bit of brush touching the track that leads to a site.
func _clear_track(s: GameSession, site: String) -> void:
	var seen := {}
	var queue: Array[Vector2i] = s.sites._track_ends(site)
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		var ob := s.land.obstacle_at(at)
		if not ob.is_empty():
			s.land._set_cleared(ob["origin"], str(ob["id"]), true)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := at + d
			if not seen.has(n) and s.sites._is_track(n):
				seen[n] = true
				queue.append(n)
