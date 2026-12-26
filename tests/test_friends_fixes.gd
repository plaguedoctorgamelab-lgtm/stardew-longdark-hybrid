extends RefCounted
## The friends' 0.11.78.1: three faults the test player found on 26 Dec, fixed
## for the frozen build. The same tests as main's test_hollowpine_region.gd.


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


func _clear(s: GameSession, points: Array) -> void:
	for v: Vector2i in s.jobs._clear_targets({"points": points})["tiles"]:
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
	for site: String in ["charcoal_kiln", "cedar_knob", "sap_camp", "star_tarn", "hollowpine_halt"]:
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
