extends RefCounted
## The spring story on the big story shape (docs/Strange Addition Spec.md,
## section 4). What it is, is a spoiler: its rows are in the spoiler tables.

const ID := "kid_astronauts"
const JOB := "cj_kid_astronauts"


func _be(s: GameSession, day: int, minute: int, off: Vector2 = Vector2(0, 2), season: int = 0, year: int = 1) -> void:
	s.clock.set_date(day, season, year)
	s.clock.set_minute(minute)
	s.weather.force_now(minute, "clear")
	TestCase.put(s, {"map": Place.PARK, "pos": _at(s) + off})
	s.jobs.update(true)
	for i in 3:
		s.weird.update_park(1.1)
	s.jobs.update(true)


func _at(s: GameSession) -> Vector2:
	var at: Array = s.content.row("spoiler_stories", ID)["at"]
	return Vector2(float(at[0]), float(at[1]))


func _session() -> GameSession:
	var s := TestCase.new_session()
	s.jobs.known["station_shipshape"]["finished"] = true
	return s


func _shown(s: GameSession) -> Array:
	return s.weird.park_props().map(func(p: Dictionary) -> String: return p["sprite"])


func _to_the_favor(s: GameSession) -> void:
	_be(s, 8, 600)
	_be(s, 9, 1100)
	_be(s, 10, 600)


## X on one of the favor's two halves.
func _half(s: GameSession, spot: String, items: Dictionary) -> String:
	for it: String in items:
		s.backpack.add(it, int(items[it]))
	var said := s.jobs.work_spot(spot)
	s.jobs.update(true)
	return said


## The whole of it, as a player does it, with what grows at each step.
func test_from_hint_to_picture(t: TestCase) -> void:
	for first: String in ["kids_machine", "kids_magic"]:
		var s := _session()
		var spoke := []
		s.townsperson_spoke.connect(func(d: Dictionary) -> void: spoke.append(str(d["person"])))
		_be(s, 7, 600)
		t.equal(_shown(s), [], "nothing before the second week")
		_be(s, 8, 600)
		t.check("obj_small_prints" in _shown(s), "the hint is there to see")
		_be(s, 9, 1100)
		t.check(s.facts.has("story:%s:glimpse" % ID) and "kid_bo" in _shown(s), "glimpsed")
		for i in 6:
			s.weird.update_park(1.1)
		t.check(not "kid_bo" in _shown(s) and "obj_portal_box" in _shown(s), "gone, but not what they left")
		_be(s, 10, 600)
		t.check(s.jobs.is_active(JOB) and "kid_bo" in _shown(s), "back the next day, and asking")
		t.equal(spoke, ["kid_clover"], "one asks")
		t.equal(s.jobs.work_spot("kids_magic"), "", "nothing without what it takes")
		var items := {"kids_machine": {"nails": 4, "rope": 1}, "kids_magic": {"moonflower": 1}}
		t.check(_half(s, first, items[first]) != "", "the first half")
		t.equal("obj_portal_half" in _shown(s), first == "kids_machine", "it grows")
		var second := "kids_magic" if first == "kids_machine" else "kids_machine"
		t.check(_half(s, second, items[second]) != "", "and the other, in either order")
		t.equal(s.backpack.count("nails") + s.backpack.count("rope") + s.backpack.count("moonflower"), 0, "used")
		t.check("obj_portal_still" in _shown(s), "whole, and quiet by day")
		t.equal(spoke.size(), 3, "each of the three has spoken")
		_be(s, 10, 1000)
		t.check(s.jobs.is_active(JOB) and s.first.take_scene().is_empty(), "it waits for dark")
		t.check(s.weird.glows().is_empty(), "dull by day")
		s.clock.set_minute(1230)
		t.equal(s.weird.glows().size(), 1, "and shining at night")
		s.weird.update_park(1.1)
		t.check(s.facts.has("first_scene:" + ID), "the picture is due the moment the job is done, before its card")
		t.check(s.jobs.is_done(JOB) and "obj_portal_lit" in _shown(s), "lit after dark")
		t.equal(str(s.first.take_scene().get("picture", "")), "vig_kid_astronauts", "the picture")
		t.check(not "kid_bo" in _shown(s), "and they're through")
		t.check(s.year.badges().any(func(b: Array) -> bool: return b[0] == "spring_story" and b[1]), "the badge")


## Either glowing thing does, and only one is used.
func test_either_glowing_thing(t: TestCase) -> void:
	for it: String in ["glowcap", "moonflower"]:
		var s := _session()
		_to_the_favor(s)
		t.check(_half(s, "kids_magic", {it: 1}) != "", it)
	var s := _session()
	_to_the_favor(s)
	_half(s, "kids_magic", {"glowcap": 1, "moonflower": 1})
	t.equal(s.backpack.count("glowcap") + s.backpack.count("moonflower"), 1, "one is kept")


## What comes after, each spring once, and never from an empty pantry.
func test_what_comes_after(t: TestCase) -> void:
	var s := _session()
	s.home.pantry.clear()
	for k: String in Weird.STORY_STEPS:
		s.facts.put("story:%s:%s" % [ID, k], 10)
	s.clock.set_date(10, 0, 1)
	s.home.pantry.add("tin_of_beans", 2)
	s.weird.morning()
	t.equal(s.home.pantry.count("tin_of_beans"), 2, "not the same day")
	s.home.pantry.clear()
	s.facts.put("story:%s:picture" % ID, 8)
	s.weird.morning()
	t.check(not s.weird.look_in_pantry(), "nothing to take, nothing left")
	s.home.pantry.add("tin_of_beans", 3)
	var notes := []
	s.note_read.connect(func(n: String) -> void: notes.append(n))
	for year in [1, 2]:
		s.clock.set_date(12, 0, year)
		s.weird.morning()
		s.weird.morning()
		t.equal(s.home.pantry.count("tin_of_beans"), 3 - year, "one tin a spring")
		t.check(s.weird.look_in_pantry() and not s.weird.look_in_pantry(), "found once")
		t.equal(s.backpack.count("kids_drawing"), year, "something left for it")
		s.clock.set_date(12, 1, year)
		s.weird.morning()
		t.equal(s.home.pantry.count("tin_of_beans"), 3 - year, "only in spring")
	t.equal([notes.size(), notes[0] == notes[1]], [2, false], "and it's not the same one")


## With no room in the pack it isn't lost: it's found another time. Nor is a
## second tin taken before the first drawing is found.
func test_nothing_left_is_lost(t: TestCase) -> void:
	var s := _session()
	s.facts.put("story:%s:picture" % ID, 8)
	s.home.pantry.clear()
	s.home.pantry.add("tin_of_beans", 3)
	s.clock.set_date(12, 0, 1)
	s.weird.morning()
	for i in s.backpack.size():
		s.backpack.add("kindling", 999)
	while s.backpack.add("planks", 99) == 0 or s.backpack.add("stones", 99) == 0:
		pass
	t.check(s.backpack.add("kids_drawing", 1) > 0, "a full pack")
	t.check(not s.weird.look_in_pantry(), "not found yet")
	s.clock.set_date(12, 0, 2)
	s.weird.morning()
	t.equal(s.home.pantry.count("tin_of_beans"), 2, "one thing at a time")
	s.backpack.clear()
	t.check(s.weird.look_in_pantry() and s.backpack.has("kids_drawing"), "then it is")


## Once begun it goes on from the first day of the next spring.
func test_the_next_spring_begins_at_once(t: TestCase) -> void:
	var s := _session()
	_to_the_favor(s)
	_half(s, "kids_machine", {"nails": 4, "rope": 1})
	_be(s, 2, 600, Vector2(0, 2), 1)
	t.equal(_shown(s), [], "nobody in summer")
	_be(s, 2, 600, Vector2(0, 2), 0, 2)
	t.check("kid_bo" in _shown(s) and "obj_portal_half" in _shown(s), "all as it was left")
	_half(s, "kids_magic", {"glowcap": 1})
	_be(s, 2, 1230, Vector2(0, 2), 0, 2)
	t.check(s.facts.has("first_scene:" + ID), "and to its end")
	s = _session()
	_be(s, 2, 600, Vector2(0, 2), 0, 2)
	t.equal(_shown(s), [], "but one never begun waits for its second week")


## A day off doesn't hold it up: a favor isn't park work.
func test_on_a_day_off(t: TestCase) -> void:
	var s := _session()
	_to_the_favor(s)
	_half(s, "kids_machine", {"nails": 4, "rope": 1})
	_half(s, "kids_magic", {"glowcap": 1})
	s.clock.set_date(14, 0, 1)
	s.wellbeing.mode = "full"
	s.wellbeing.off_day = s.clock.absolute_day()
	t.check(s.wellbeing.is_rest_day(), "a day off")
	_be(s, 14, 1230)
	t.check(s.jobs.is_done(JOB) and s.facts.has("first_scene:" + ID), "the picture that evening")


## The odd one of the twelve rocks can turn up once the story is over.
func test_the_odd_rock(t: TestCase) -> void:
	var s := _session()
	s.clock.set_date(20, 0, 1)
	var when := str(s.content.row("collections", "rock_star")["when"])
	t.check(not s.conditions.test(when), "not before")
	s.facts.put("story:%s:picture" % ID, 15)
	t.check(s.conditions.test(when), "after")
	s.facts.erase("story:%s:picture" % ID)
	s.clock.set_date(1, 0, 2)
	t.check(s.conditions.test(when), "or from year two")


## Its ground is clear: nothing stands where it stands, and a way in.
func test_its_ground(t: TestCase) -> void:
	var s := _session()
	var c := Vector2i(_at(s).floor())
	for y in range(-1, 2):
		for x in range(-3, 4):
			var q := c + Vector2i(x, y)
			t.check(not s.world.is_solid(q) and s.land.obstacle_at(q).is_empty(), "clear at %s" % q)
	for k: String in ["kids_machine", "kids_magic"]:
		t.check(s.jobs.spot_pos(k).distance_to(_at(s)) < 4.0, k + " is there")


## Everyone it shows has a picture.
func test_every_picture_is_there(t: TestCase) -> void:
	var s := _session()
	var r := s.content.row("spoiler_stories", ID)
	for th: Dictionary in (r["things"] as Array) + (r["glimpse"]["things"] as Array):
		t.check(Art.has_picture(str(th["sprite"])), str(th["sprite"]))
	for p: String in ["kid_clover", "kid_tamsin", "kid_bo"]:
		t.check(Art.has_picture("portrait_%s_neutral" % p), p)
