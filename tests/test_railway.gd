extends RefCounted
## The railway rework (docs/Railway Rework Spec.md): the numbers are its
## acceptance lines.


func _open_line() -> GameSession:
	var s := TestCase.new_session()
	s.visit.leave_town()
	for id: String in ["hollowpine_woods", "northern_line", "skull_lake_north"]:
		s.regions.opened[id] = 0
	for sp: String in ["halt_railcar", "rail_gate", "trestle_deck", "trestle_rail", "level_crossing"]:
		s.jobs.spots_done[sp] = true
	for v: Array in s.world.meta["trail_job_points"]["cutting_rockfall"]:
		s.land._set_cleared(Vector2i(int(v[0]), int(v[1])), "rockfall", true)
	s.debug.repair_all("hemlock_siding", true)
	s.jobs.refresh_spots()
	s.vehicles.place_new()
	s.vehicles.apply_bridge()
	return s


func _heard(s: GameSession) -> Array:
	var said: Array = []
	s.message.connect(func(m: String) -> void: said.append(m))
	return said


## 1: each piece ends where the next begins, over the river too, with track
## under both rails all the way.
func test_the_rails_never_break(t: TestCase) -> void:
	var s := _open_line()
	var line: Array = s.world.meta["rail_line"]
	for i in line.size() - 1:
		t.equal(int(line[i + 1][2]), int(line[i][3]), "level where piece %d meets the next" % i)
		if int(line[i][1]) != int(line[i + 1][0]):
			t.equal([int(line[i][1]), int(line[i + 1][0])], [861, 883], "only the bridge between them")
	var x := float(line[0][0])
	var broken: Array[float] = []
	while x < float(line[-1][1]):
		if not s.vehicles.rail_open(x):
			broken.append(x)
		x += 0.5
	t.equal(broken, [] as Array[float], "track under both rails")


## 2 and 3: whatever is pressed it keeps to the middle of the rails, gathers
## speed, and rolls to a stop.
func test_it_keeps_to_the_rails(t: TestCase) -> void:
	var s := _open_line()
	s.vehicles.railcar_pos = s.vehicles.on_the_rails(940.0)
	s.vehicles.board("railcar")
	s.move(Vector2.UP, 0.1)
	t.equal(s.place.park_pos().x, 940.0, "up moves nothing")
	s.move(Vector2.RIGHT, 0.1)
	var slow := s.vehicles.rolling()
	var worst := 0.0
	var rows := {}
	for i in 40:
		s.move(Vector2(1, [-1, 0, 1][i % 3]).normalized(), 0.1)
		worst = maxf(worst, absf(s.place.park_pos().y - s.vehicles.rail_y(s.place.park_pos().x)))
		rows[floori(s.place.park_pos().y)] = true
	t.check(worst < 0.001, "never off the middle")
	t.check(rows.size() > 2, "round a curve")
	t.check(s.vehicles.rolling() > slow * 3.0, "it gathered speed")
	t.near(s.vehicles.rolling(), s.vehicles.speed(Vector2.RIGHT), 0.01, "to its full")
	var let_go := s.place.park_pos().x
	s.move(Vector2.ZERO, 0.1)
	t.check(s.vehicles.rolling() > 0.0 and s.moving, "let go: it rolls on")
	for i in 20:
		s.move(Vector2.ZERO, 0.1)
	t.equal(s.vehicles.rolling(), 0.0, "to a stop")
	t.check(s.place.park_pos().x > let_go and not s.moving, "a little further on")


## 4: it stops before a shut gate, a track worn away, a river with no bridge
## and the end of the line, and says why, once each.
func test_it_stops_and_says_why(t: TestCase) -> void:
	for row: Array in [["rail_gate", 440.0, 480.0, "hw_rail_gate_shut"], ["trestle_deck", 850.0, 870.0, "rw_no_bridge"], ["level_crossing", 1000.0, 1012.0, "rw_track_cut"], ["", 1440.0, 1450.0, "rw_line_end"], ["", 30.0, 10.0, "rw_line_end"]]:
		var s := TestCase.new_session() if row[0] != "" else _open_line()
		s.visit.leave_town()
		if row[0] == "level_crossing":
			s = _open_line()
			s.jobs.spots_done.erase("level_crossing")
			for v: Array in s.world.meta["crossing_gap"]:
				s.world.set_ground(Vector2i(int(v[0]), int(v[1])), "trail")
		s.jobs.spots_done["halt_railcar"] = true
		var said := _heard(s)
		t.check(not TestCase.drives(s, row[1], row[2]), "%s: it stops" % row[3])
		for i in 3:
			s.move(Vector2(signf(row[2] - row[1]), 0), 0.1)
			s.vehicles.update()
		t.equal(said.count(s.content.text(row[3])), 1, "%s, once (%s, at %.1f)" % [row[3], said, s.place.park_pos().x])


## 5: with everything open, from one end to the other and back.
func test_end_to_end(t: TestCase) -> void:
	var s := _open_line()
	t.check(TestCase.drives(s, 23, 1445), "there")
	t.check(TestCase.drives(s, 1445, 23), "and back")


## Getting off puts the ranger beside the track, not along it.
func test_off_beside_the_track(t: TestCase) -> void:
	var s := _open_line()
	s.vehicles.railcar_pos = s.vehicles.on_the_rails(610.0)
	s.vehicles.board("railcar")
	s.vehicles.leave()
	t.check(s.place.park_pos().y > s.vehicles.railcar_pos.y + 0.9, "below it")
	t.equal(s.vehicles.in_reach(s.place.park_pos(), 1.0), "railcar", "and it can be got on again")


## 7: a real game from 0.11.92, with trails and signs by the old line.
func test_a_game_from_before_keeps_what_it_had(t: TestCase) -> void:
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v9_by_the_line.json"))
	was["vehicles"]["railcar"] = [600.5, 747.5]
	was["place"]["map"] = "park"
	was["place"]["riding"] = "railcar"
	was["camping"]["camp"] = {"bed": [610, 743], "fire": [611, 743], "fire_minutes": 0, "ember": false}
	was["land"]["dug"].append_array([[640, 750], [640, 749], [641, 744]])
	var s := TestCase.new_session()
	s.from_dict(SaveSystem.whole(TestCase.upgraded(was.duplicate(true))))
	var v := s.vehicles
	t.near(v.railcar_pos.y, v.rail_y(v.railcar_pos.x), 0.001, "the railcar on the rails")
	t.equal(s.place.pos(), v.railcar_pos, "with the ranger on it")
	t.equal(s.signs.placed.size(), (was["signs"]["placed"] as Array).size(), "every sign is there")
	t.equal(s.park.things.size(), (was["park"]["things"] as Dictionary).size(), "everything put up is there")
	for at: Vector2i in s.signs.placed:
		t.check(not s.world.is_solid(at) and not v.is_rail(at), "the sign at %s stands clear" % at)
	t.check(not v.is_rail(Vector2i(s.camping.camp["bed"])), "the camp is off the track")
	t.equal(s.world.ground_at(Vector2i(641, 744)), "railbed", "no trail dug through the track")


## 7: nobody is left in the rock where the old line went through it, signs set
## close together all stay, each on clear ground, and a railcar left against
## the gate is still stopped by it.
func test_a_game_from_before_by_the_gate(t: TestCase) -> void:
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v9_by_the_line.json"))
	was["place"]["riding"] = ""
	var signs: Array = []
	var benches := {}
	for x: int in [41, 44, 300, 610]:
		for y in range(741, 748):
			signs.append([x, y, "trail_sign", ""])
			benches["%d,%d" % [x + 1, y]] = {"id": "bench", "lit": 0, "tipped": false, "trash": 0}
	was["signs"]["placed"] = signs
	was["park"]["things"] = benches
	was["ground"]["piles"] = [[469, 740, [{"item": "planks", "count": 3}]]]
	for at: Array in [[469, 740], [470, 740], [742, 744], [738, 745]]:
		was["place"]["pos"] = [at[0] + 0.5, at[1] + 0.5]
		var up := TestCase.upgraded(was.duplicate(true))
		var s := TestCase.new_session()
		s.from_dict(SaveSystem.whole(up))
		t.check(not s.world.is_solid(s.place.park_tile()), "standing at %s: not in rock" % [at])
		if at[0] != 469:
			continue
		t.equal(s.signs.placed.size(), signs.size(), "every sign")
		t.equal(s.park.things.size(), benches.size(), "every bench")
		var taken := {}
		for u: Vector2i in s.signs.placed.keys() + s.park.things.keys() + s.ground.piles.keys():
			t.check(not taken.has(u), "%s has one thing on it" % u)
			taken[u] = true
			t.check(not s.vehicles.is_rail(u) and str(s.world.ground_at(u)) != "rock", "%s is clear ground" % u)
	was["regions"]["opened"].erase("northern_line")
	was["jobs"]["spots"].erase("rail_gate")
	was["vehicles"]["railcar"] = [468.7, 740.5]
	was["place"]["pos"] = [460.5, 746.5]
	var s := TestCase.new_session()
	s.from_dict(SaveSystem.whole(TestCase.upgraded(was)))
	t.check(s.world.is_solid(Vector2i(469, 743)), "the gate is shut")
	s.vehicles.board("railcar")
	for i in 10:
		s.move(Vector2.RIGHT, 0.1)
		s.vehicles.update()
	t.check(s.place.park_pos().x < 469.0, "it doesn't go through")
	for i in 10:
		s.move(Vector2.LEFT, 0.1)
	t.check(s.place.park_pos().x < 467.0, "and it backs away")


## 7: a trail dug as far as the old bed is carried on to the new one.
func test_a_trail_to_the_line_still_meets_it(t: TestCase) -> void:
	var meta := TestCase.new_session().world.meta
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v9.json"))
	var from := int(meta["rail_was"]["from"])
	var rows: Array = meta["rail_was"]["rows"]
	var ends: Array = []
	for x: int in [300, 610, 720, 940, 1140, 1300]:
		var r: Array = rows[x - from]
		for y: int in [int(r[0]) - 1, int(r[1]) + 1]:
			ends.append([x, y])
			was["land"]["dug"].append([x, y])
	var s := TestCase.new_session()
	s.from_dict(SaveSystem.whole(TestCase.upgraded(was)))
	for e: Array in ends:
		var at := Vector2i(int(e[0]), int(e[1]))
		var way := 1 if float(at.y) < s.vehicles.rail_y(at.x) else -1
		var gap := ""
		while not s.vehicles.is_rail(at):
			if not s.world.ground_at(at) in ["trail", "gravel", "boards"]:
				gap = "%s at %s" % [s.world.ground_at(at), at]
			at.y += way
		t.equal(gap, "", "from %s to the rails" % [e])


## The pictures of the track are there, and the railcar's four looks.
func test_the_pictures(t: TestCase) -> void:
	for id: String in ["track_straight", "track_straight_alt_1", "track_straight_alt_2", "track_overgrown", "track_overgrown_alt_1", "track_curve", "track_bridge", "track_end"]:
		t.check(Art.has_picture(id), id)
	t.equal(Art.texture("vehicle_railcar").get_width(), 192, "four looks of 48")
