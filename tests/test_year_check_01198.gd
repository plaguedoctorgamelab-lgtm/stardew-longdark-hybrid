extends RefCounted
## What the whole-year games turned up (M3 piece 7, 30 Dec): a notice post
## that took X from the pallet beside it, and a place the map would take you to
## but not on from.


## Given a thing to work with X near a notice post, when the ranger stands
## nearer to it than to the post, then X works it and doesn't read the notice.
func test_a_notice_never_takes_x_from_a_nearer_spot(t: TestCase) -> void:
	var s := TestCase.new_session(1)
	var reach := s.tuning.num("world.interact_reach_tiles")
	for r: Dictionary in s.content.rows("region_sites"):
		if str(r.get("job", "")) != "" and not s.jobs.is_active(str(r["job"])):
			s.jobs.add(str(r["job"]), "given")
			s.surveys.map_location(str(r["id"]))
	s.jobs.refresh_spots()
	var looked := 0
	var tried := 0
	for r: Dictionary in s.content.rows("job_spots"):
		var id := str(r["id"])
		if str(r["where"]) != "outdoor" or str(r.get("action", "")) != "x":
			continue
		for row: Dictionary in s.content.rows("region_sites"):
			var post := s.regions.notice_pos(str(row["id"]))
			var at := s.jobs.spot_pos(id)
			if at.distance_to(post) > 4.0:
				continue
			looked += 1
			for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var p := at + d
				if s.world.is_solid(Vector2i(p)) or p.distance_to(post) <= p.distance_to(at):
					continue
				TestCase.put(s, p)
				if s.jobs.spot_in_reach("x", p, reach) == id and s.hands.bare_site_in_reach(reach) == "":
					tried += 1
					t.equal(s.regions.notice_for_x(p, reach), "", "%s from %s: the notice leaves X alone" % [id, d])
	t.check(tried > 0, "some spots stand by a post (%d, stood at %d times)" % [looked, tried])
	s.release()


## Given the three loads on the railcar at the Handcar Shed, when X is pressed
## beside the pallet, then they're unloaded.
func test_the_pallet_by_the_shed_unloads_with_x(t: TestCase) -> void:
	var s := TestCase.new_session(1)
	s.jobs.unlocks["railcar"] = true
	s.jobs.add("open_handcar_shed", "given")
	for id: String in ["load_rails", "load_wheels", "load_jack"]:
		s.jobs.spots_done[id] = true
		s.regions.railcar_bed.add(id, 1)
	s.surveys.map_location("handcar_shed")
	s.jobs.refresh_spots()
	var at := s.jobs.spot_pos("shed_unload")
	t.check(s.jobs.spot_open("shed_unload"), "the pallet is there to use")
	s.vehicles.railcar_pos = at + Vector2(-4, -4)
	TestCase.put(s, at + Vector2(-1, 0))
	s.hands.interact()
	t.check(s.jobs.spots_done.has("shed_unload"), "X unloads the railcar")
	TestCase.put(s, s.regions.notice_pos("handcar_shed") + Vector2(-0.5, 0))
	t.equal(s.regions.notice_for_x(s.place.park_pos(), 1.6), "handcar_shed", "the notice still reads from beside it")
	s.release()


## Given a tapped maple nearer than the notice post, when X is pressed, then
## it's the maple's, and the hint says so.
func test_a_tapped_maple_by_the_post(t: TestCase) -> void:
	var s := TestCase.new_session(1)
	s.surveys.map_location("sap_camp")
	s.jobs.spots_done["sap_maple_0"] = true
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	TestCase.put(s, s.jobs.spot_pos("sap_maple_0") + Vector2(1, 0))
	t.equal(s.regions.notice_for_x(s.place.park_pos(), 1.6), "", "the notice leaves X alone")
	t.equal(s.guide._x_thing(), s.content.text("hint_x_maple"), "the hint is the maple's")
	s.hands.interact()
	t.check(said.size() > 0 and str(said.back()).contains("maple") or said.has(s.content.text("hw_sap_no_job")), "X is the maple's (%s)" % [said])
	s.release()


## Given a cut-off scrap of trail nearer than the trail that joins a place,
## when the map opens there, then it still goes on to the station.
func test_a_scrap_of_trail_doesnt_strand_you(t: TestCase) -> void:
	var s := TestCase.new_session(1)
	ParkHelpers.open_route(s, "cabin")
	s.sites.sites_open["old_cabin"] = true
	var door := Vector2i(s.sites.site_door("old_cabin"))
	var joined := s.travel._trail_steps_from(Vector2i(s.door_front("ranger_station")))
	var near_trail := func(p: Vector2i) -> bool:
		return [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d: Vector2i) -> bool: return s.travel.steps_at(joined, p + d) >= 0)
	# Two tiles off the trail, with the scrap two tiles further off.
	var here := Vector2i(-1, -1)
	var scrap := here
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			for away: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				var p := door + Vector2i(dx, dy)
				var q := p + away
				if here.x < 0 and Vector2(p).distance_to(door) <= 4.0 and Vector2(q).distance_to(door) <= 4.0 \
						and not s.world.is_solid(p) and not s.world.is_solid(q) and not near_trail.call(p) and not near_trail.call(q):
					here = p
					scrap = q
	t.check(here.x >= 0, "there's room for a scrap by the cabin")
	s.world.set_ground(scrap, "trail")
	TestCase.put(s, Vector2(here) + Vector2(0.5, 0.5))
	t.equal(s.travel._trail_starts()[0], scrap, "the scrap is the nearest trail")
	t.check(s.travel.travel_options().any(func(o: Dictionary) -> bool: return o["id"] == "ranger_station"), "the map still goes to the station")
	s.release()


## Given any place the map can take the ranger to, when it gets there, then the
## map can take it on from there.
func test_the_map_goes_on_from_where_it_brings_you(t: TestCase) -> void:
	var s := TestCase.new_session(1)
	for id: String in ["hollowpine_woods", "northern_line", "skull_lake_north", "skull_lake_south", "river_and_swamp"]:
		s.regions.opened[id] = 0
	var reach := s.tuning.integer("sites.spot_reach_tiles")
	var grounds: Array = s.tuning.value("sites.reach_grounds")
	for r: Dictionary in s.content.rows("sites"):
		var door := s.sites.site_door(str(r["id"]))
		if door == Vector2.INF or s.world.is_solid(Vector2i(door)):
			continue
		s.sites.sites_open[str(r["id"])] = true
		var joined := false
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var u := Vector2i(door) + Vector2i(dx, dy)
				if Vector2(u).distance_to(Vector2(Vector2i(door))) <= reach and grounds.has(s.world.ground_at(u)) and not s.world.is_solid(u):
					joined = true
		if not joined:
			continue
		TestCase.put(s, door)
		t.check(s.travel._trail_starts().size() > 0, "%s: the map goes on from its door" % r["id"])
	s.release()
