extends RefCounted
## 0.11.3, the Site Jobs Rework (docs/Site Jobs Rework Spec.md). Each test
## names the spec's acceptance line it proves.

const PIECES := {"open_cedar_knob": "cedar_decking", "open_sap_camp": "pump_lever", "open_star_tarn": "lamp_glass", "open_charcoal_kiln": "bridge_irons"}


func _start_done(s: GameSession) -> void:
	if not s.jobs.known.has("station_shipshape"):
		s.jobs.add("station_shipshape", "given")
	s.jobs.known["station_shipshape"]["finished"] = true


func _done(s: GameSession, job: String) -> void:
	if not s.jobs.known.has(job):
		s.jobs.add(job, "given")
	s.jobs.known[job]["finished"] = true


## Acceptance 1: no site job has a pack step, a separate find, or an open step.
func test_site_jobs_are_shorter(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := 0
	for r: Dictionary in s.content.rows("jobs"):
		var steps: Array = r.get("steps", [])
		var site_job := false
		var mapped := {}
		for stp: Dictionary in steps:
			if stp.has("site") and str(stp["kind"]) in ["find", "map", "sign", "settle"]:
				site_job = true
			if str(stp["kind"]) == "map" and stp.has("site"):
				mapped[str(stp["site"])] = true
		if not site_job:
			continue
		n += 1
		for stp: Dictionary in steps:
			var k := str(stp["kind"])
			t.check(k != "pack" and k != "open", "%s has no %s step" % [r["id"], k])
			if k == "find" and stp.has("site"):
				t.check(not mapped.has(str(stp["site"])), "%s: mapping finds it, no separate find" % r["id"])
	t.check(n >= 30, "every site job checked (%d)" % n)
	var halt: Array = s.content.row("jobs", "open_hollowpine_halt")["steps"]
	t.check(halt.size() <= 8, "the Halt's job is shorter (%d steps)" % halt.size())


## Acceptance 2 (and the open step gone): a site opens by itself once its
## work is done.
func test_a_site_opens_itself_when_done(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites.sites_found["outlook"] = true
	for step: String in GameSession.SITE_STEPS:
		s.debug.site_step("outlook", step, false)
	s.sites._auto_open_sites()
	t.check(not s.sites.sites_open.has("outlook"), "not while work is left")
	for step: String in GameSession.SITE_STEPS:
		s.debug.site_step("outlook", step, true)
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.sites._auto_open_sites()
	t.check(s.sites.sites_open.has("outlook"), "all done: it's open")
	t.check(said.any(func(m: String) -> bool: return m.contains("open")), "and the ranger is told")


## Acceptance 3: an order sent to a site waits in a crate by its post, and a
## repair there draws from it.
func test_supplies_go_to_the_site(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.unlocks["catalog"] = true
	s.park.money.wallet = 1000
	s.sites.sites_found["charcoal_kiln"] = true
	t.check(s.park.catalog_options().any(func(o: Dictionary) -> bool: return str(o["id"]) == "dest"), "the catalog offers a place to send it")
	t.equal(s.answer_list("catalog", "dest"), "catalog_dest", "which opens the list of places")
	t.check(s.park.dest_options().any(func(o: Dictionary) -> bool: return str(o["id"]) == "charcoal_kiln"), "a found site is on it")
	t.equal(s.answer_list("catalog_dest", "charcoal_kiln"), "catalog", "picked: back to the catalog")
	var shelf_before: int = s.structures.shelves["ranger_station"].count("planks")
	var before := s.park.money.wallet
	t.equal(s.park.order("planks"), "", "ordered")
	t.equal(before - s.park.money.wallet, 8 + s.tuning.integer("site_jobs.site_fee"), "the price and the site fee")
	for i in 5:
		s.park.order("planks")
	s.park.order("nails")
	s.park._deliver()
	t.equal(s.park.crate("charcoal_kiln").count("planks"), 6, "next morning: the planks in the kiln's crate")
	t.equal(s.structures.shelves["ranger_station"].count("planks"), shelf_before, "and not on the station's shelf")
	s.park.crate("charcoal_kiln").add("stones", 10)
	s.visit.leave_town()
	TestCase.put(s, s.jobs.spot_pos("kiln_shore") + Vector2(0, 1))
	t.equal(s.crafting.have("planks"), 6, "at the kiln, the crate's planks are at hand")
	s.jobs.work_spot("kiln_shore")
	t.check(s.jobs.spots_done.has("kiln_shore"), "the kiln shored up from the crate")
	t.equal(s.park.crate("charcoal_kiln").count("stones"), 0, "its stones used")
	s.park.deliver_to = ""
	s.park.order("planks")
	s.park._deliver()
	t.equal(s.structures.shelves["ranger_station"].count("planks"), shelf_before + 1, "the station again: to the shelf")


## Acceptance 4: each of the four sites gives a piece, and the Halt's railcar
## step counts the pieces got.
func test_each_site_gives_a_piece(t: TestCase) -> void:
	var s := TestCase.new_session()
	for job: String in PIECES:
		var got := false
		for w: Dictionary in s.content.row("jobs", job)["rewards"]:
			if str(w.get("kind", "")) == "things" and (w.get("items", {}) as Dictionary).has(PIECES[job]):
				got = true
		t.check(got, "%s gives %s" % [job, PIECES[job]])
	_start_done(s)
	s.sites.sites_found["hollowpine_halt"] = true
	s.jobs.update(true)
	t.check(s.jobs.known.has("open_hollowpine_halt"), "the Halt's job, on finding it")
	var i := -1
	var steps: Array = s.jobs.def("open_hollowpine_halt")["steps"]
	for k in steps.size():
		if str(steps[k].get("spot", "")) == "halt_railcar":
			i = k
	t.check(i >= 0, "it has the railcar step")
	var c := s.jobs.check("open_hollowpine_halt", i)
	t.equal([c["n"], c["total"]], [0, 4], "no pieces yet: 0 of 4")
	s.backpack.add("cedar_decking", 1)
	s.structures.chests["ranger_station"].add("pump_lever", 1)
	c = s.jobs.check("open_hollowpine_halt", i)
	t.equal(c["n"], 2, "one in the pack, one in the station's chest: 2 of 4")


## Acceptance 5: the kiln's iron is one set; the second burn makes another
## after two days with 6 firewood, whichever way round.
func test_the_second_burn(t: TestCase) -> void:
	for first: String in ["bridge", "railcar"]:
		var s := TestCase.new_session()
		_start_done(s)
		_done(s, "open_charcoal_kiln")
		s.jobs.update(true)
		t.check(not s.jobs.known.has("kiln_burn"), first + ": no burn while the iron isn't used")
		if first == "bridge":
			_done(s, "mend_bridge")
		else:
			s.jobs.spots_done["halt_railcar"] = true
		s.jobs.update(true)
		t.check(s.jobs.known.has("kiln_burn"), first + " first: the second burn comes")
		s.visit.leave_town()
		TestCase.put(s, s.jobs.spot_pos("kiln_burn_load") + Vector2(0, 1))
		t.equal(s.jobs.work_spot("kiln_burn_load"), "", first + ": no firewood, no burn")
		s.backpack.add("firewood", 6)
		s.jobs.work_spot("kiln_burn_load")
		t.check(s.jobs.spots_done.has("kiln_burn_load"), first + ": loaded and sealed")
		t.check(not s.jobs.spot_shown("kiln_burn_open"), first + ": not ready the same day")
		s.facts.put("day:kiln_burn_load", s.clock.absolute_day() - 2)
		t.check(s.jobs.spot_shown("kiln_burn_open"), first + ": two days on, ready to open")
		s.jobs.work_spot("kiln_burn_open")
		t.equal(s.backpack.count("bridge_irons"), 1, first + ": the second set of iron")


## Acceptance 6: the railcar rides only the line.
func test_the_railcar_rides_the_line(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not s.vehicles.has_railcar(), "no railcar before it's built")
	s.jobs.spots_done["halt_railcar"] = true
	s.vehicles.place_new()
	t.check(s.vehicles.railcar_pos != Vector2.INF, "built: it stands by the Halt")
	var rt := Vector2i(floori(s.vehicles.railcar_pos.x), floori(s.vehicles.railcar_pos.y))
	t.equal(s.world.ground_at(rt), "railbed", "on the rails")
	s.visit.leave_town()
	TestCase.put(s, s.vehicles.railcar_pos + Vector2(0, 0.6))
	t.equal(s.vehicles.in_reach(s.place.park_pos(), 1.0), "railcar", "X beside it")
	s.vehicles.board("railcar")
	t.equal(s.place.riding, "railcar", "aboard")
	t.check(not s.vehicles.blocks(rt), "the rails are open to it")
	var off := Vector2i(-1, -1)
	for r in range(3, 9):
		var u := rt + Vector2i(0, r)
		if not s.world.is_solid(u) and not s.vehicles.is_rail(u):
			off = u
			break
	t.check(off.x >= 0 and s.vehicles.blocks(off), "off the line, it can't go")


## Acceptance 7: the Halt has a platform and the railbed has gravel.
func test_platform_and_gravel(t: TestCase) -> void:
	var s := TestCase.new_session()
	var halt: Dictionary = {}
	for st: Dictionary in s.world.meta.get("structures", []):
		if str(st["id"]) == "hollowpine_halt":
			halt = st
	t.check(not halt.is_empty(), "the Halt is on the map")
	var boards := 0
	for x in range(int(halt["pos"][0]) - 3, int(halt["pos"][0]) + int(halt["size"][0]) + 3):
		for y in range(int(halt["pos"][1]) - 6, int(halt["pos"][1])):
			if s.world.ground_at(Vector2i(x, y)) == "boards":
				boards += 1
	t.check(boards >= 8, "a platform of boards between the Halt and the rails (%d tiles)" % boards)
	var e: Array = s.world.meta["railbed"]["west"]
	var gravel := 0
	for x in range(int(e[0]), int(e[0]) + 200):
		for y in range(int(e[1]) - 8, int(e[1]) + 8):
			if s.world.ground_at(Vector2i(x, y)) == "gravel":
				gravel += 1
	t.check(gravel >= 200, "gravel along the line (%d tiles in its first stretch)" % gravel)


## Acceptance 8 (#172): the station, the area's places, and one in each other area.
func test_the_travel_list(t: TestCase) -> void:
	var s := TestCase.new_session()
	var places := {"ranger_station": s.door_front("ranger_station")}
	for id: String in ["picnic_terraces", "bird_blind", "charcoal_kiln", "cedar_knob"]:
		places[id] = s.sites.site_door(id)
	var opts := []
	for id: String in places:
		opts.append({"id": id, "minutes": 10})
	s.visit.leave_town()
	TestCase.put(s, s.sites.site_door("star_tarn"))
	var ids := s.sites._travel_short_list(opts, places).map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(ids.has("ranger_station"), "the station, always")
	t.check(ids.has("charcoal_kiln") and ids.has("cedar_knob"), "every place in the woods, where the ranger is")
	var meadows := ids.filter(func(i: String) -> bool: return i in ["picnic_terraces", "bird_blind"])
	t.equal(meadows.size(), 1, "one place in the meadows")
	var home := s.door_front("ranger_station")
	var nearest := "picnic_terraces" if s.sites.site_door("picnic_terraces").distance_to(home) < s.sites.site_door("bird_blind").distance_to(home) else "bird_blind"
	t.equal(meadows[0] if meadows.size() == 1 else "", nearest, "the one nearest the station")


## Acceptance 9 (#173): a lot of litter in a few days brings the crew note, once.
func test_the_crew_note(t: TestCase) -> void:
	var s := TestCase.new_session()
	var notes := []
	s.note_read.connect(func(m: String) -> void: notes.append(m))
	for i in s.tuning.integer("site_jobs.crew_nudge_litter") - 1:
		s.sites._note_litter_picked()
	t.equal(notes.size(), 0, "not yet")
	s.sites._note_litter_picked()
	t.equal(notes.size(), 1, "now: the Chief's note")
	for i in 40:
		s.sites._note_litter_picked()
	t.equal(notes.size(), 1, "and never again")


## Acceptance 10: the hired crew does one ordinary repair from a crate.
func test_the_crew_repairs_from_a_crate(t: TestCase) -> void:
	var s := TestCase.new_session()
	_start_done(s)
	_done(s, "rg_fire_road")
	s.sites.sites_found["charcoal_kiln"] = true
	s.jobs.update(true)
	t.equal(s.sites.crew_repair(), "", "no crate, no repair")
	var c := s.park.crate("charcoal_kiln")
	c.add("planks", 6)
	c.add("nails", 4)
	c.add("stones", 10)
	t.check(s.sites.crew_repair() != "", "the crew shored up the kiln")
	t.check(s.jobs.spots_done.has("kiln_shore"), "the kiln's piece is built")
	t.check(c.is_empty(), "from the crate")
	t.check(not s.jobs.spots_done.has("kiln_ash_pit"), "the ash pit (the kiln's own task) is still the ranger's")


## Acceptance 11: crates, the destination and the railcar survive a save.
func test_saved_and_loaded(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.sites.sites_found["charcoal_kiln"] = true
	s.park.crate("charcoal_kiln").add("planks", 3)
	s.park.deliver_to = "charcoal_kiln"
	s.jobs.spots_done["halt_railcar"] = true
	s.vehicles.place_new()
	s.regions.railcar_bed.add("planks", 2)
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.equal(s2.park.crate("charcoal_kiln").count("planks"), 3, "the crate's planks")
	t.equal(s2.park.deliver_to, "charcoal_kiln", "where orders go")
	t.check(s2.vehicles.railcar_pos.distance_to(s.vehicles.railcar_pos) < 0.01, "the railcar where it stood")
	t.equal(s2.regions.railcar_bed.count("planks"), 2, "its flatbed's load")


## Acceptance 4: finishing a Hollowpine site's job hands over its piece.
func test_finishing_a_site_gives_its_piece(t: TestCase) -> void:
	var s := TestCase.new_session()
	_start_done(s)
	for job: String in ["open_cedar_knob", "open_sap_camp", "open_star_tarn"]:
		s.jobs.add(job, "test")
		s.jobs.debug_finish(job)
		t.check(s.sites.owned_anywhere(PIECES[job]) >= 1, "%s done: the ranger has the %s" % [job, PIECES[job]])


## Acceptance 9: the litter has to come within the 3 days.
func test_slow_litter_brings_no_note(t: TestCase) -> void:
	var s := TestCase.new_session()
	var notes := []
	s.note_read.connect(func(m: String) -> void: notes.append(m))
	var per_day := s.tuning.integer("site_jobs.crew_nudge_litter") / (s.tuning.integer("site_jobs.crew_nudge_days") + 1)
	for d in 10:
		for i in per_day:
			s.sites._note_litter_picked()
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	t.equal(notes.size(), 0, "%d a day for 10 days: no note" % per_day)
