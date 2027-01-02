extends RefCounted
## 0.11.95: Mark's directions of 29 December, and tracker #239 to #242.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _heard(s: GameSession) -> Array:
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	return said


func _right_click(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.button_mask = MOUSE_BUTTON_MASK_RIGHT
	e.pressed = true
	e.position = at
	e.global_position = at
	return e


# --- #240: the map while someone is lost --------------------------------------------------

func test_the_map_follows_the_ranger_while_someone_is_lost(t: TestCase) -> void:
	var s := TestCase.new_session()
	var m := MapScreen.new()
	_tree().root.add_child(m)
	m.setup(s)
	for who: String in ["a park party", "hikers"]:
		s.park.visitors.lost = {}
		s.far.lost = {}
		if who == "hikers":
			s.far.lost = {"pos": [1400.5, 1440.7], "day": 1, "place": "trailhead"}
		else:
			s.park.visitors.lost = {"party": 1, "center": Vector2(60, 1430), "place": "", "since": 1}
		m.open()
		m._layout()
		m.marks.hat = Vector2(-99, -99)
		m._layout()
		t.check(m.marks.hat != Vector2(-99, -99) and m.marks.hat != Vector2.INF, "%s lost: the ranger's dot is placed" % who)
	for h: Dictionary in MapScreen.hints(s):
		t.check(h.has("id"), "every circle on the map has an id: %s" % h)
	s.park.visitors.lost = {}
	s.far.lost = {}
	m.queue_free()


# --- the pet ------------------------------------------------------------------------------

func test_the_pet_stays_along(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.pet.choose("dog")
	s.pet.along = true
	s.pet.morning()
	t.check(s.pet.along, "along the next morning")
	var s2 := TestCase.new_session()
	s2.pet.from_dict(JSON.parse_string(JSON.stringify(s.pet.to_dict())))
	t.check(s2.pet.along, "along after a save is loaded")
	s2.pet.along = false
	s2.pet.from_dict(JSON.parse_string(JSON.stringify(s2.pet.to_dict())))
	t.check(not s2.pet.along, "and one told to stay home stays")


func test_only_at_its_bed_is_the_pet_sent_home(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.pet.choose("dog")
	s.pet.along = true
	s.pet.petted_day = s.clock.absolute_day()
	var far_off := Vector2(60.5, 1450.5)
	TestCase.put(s, {"map": Place.PARK, "pos": far_off})
	s.pet.pos = far_off + Vector2(0.8, 0)
	t.check(not s.guide._x_pet(s, 1.2).contains(s.pet.name), "out in the park: no telling it to stay home")
	s.pet.touch()
	t.check(s.pet.along, "a stray X leaves it along")
	s.pet.petted_day = -1
	t.equal(s.pet.touch(), "petted", "the day's pat still works out there")
	TestCase.put(s, {"map": Place.PARK, "pos": s.pet.home_spot()})
	s.pet.pos = s.pet.home_spot()
	t.equal(s.guide._x_pet(s, 1.2), s.content.text("hint_x_pet_stay", {"name": s.pet.name}), "at its bed the hint says so")
	t.equal(s.pet.touch(), "stay", "and there X sends it home")


# --- right-click on a question ------------------------------------------------------------

func test_right_click_answers_a_question(t: TestCase) -> void:
	var s := TestCase.new_session()
	var ch := ChoiceScreen.new()
	ch.setup(s)
	var box := TalkBox.new()
	box.setup(s, ch)
	_tree().root.add_child(ch)
	_tree().root.add_child(box)
	box.open("notice", "A note.")
	box._gui_input(_right_click(Vector2(20, 20)))
	t.check(not box.visible, "a right-click on the box turns it, as X does")
	var picked := []
	ch.chosen.connect(func(_k: String, id: String) -> void: picked.append(id))
	ch.open("pet", "Which?", [{"id": "one", "label": "One"}, {"id": "two", "label": "Two"}])
	for b: Button in ch._buttons:
		t.check(b.button_mask & MOUSE_BUTTON_MASK_RIGHT != 0, "a right-click works on a choice")
		t.check(b.button_mask & MOUSE_BUTTON_MASK_LEFT != 0, "and a left one still does")
	ch.open("talk:gus", "Gus", [{"id": "one", "label": "One"}, {"id": "two", "label": "Two"}])
	ch.set_highlight(1)
	ch._gui_input(_right_click(Vector2(5, 5)))
	t.equal(picked, ["two"], "beside the choices it picks the marked one, as X does")
	box.queue_free()
	ch.queue_free()


# --- #239 and #241: what a job and an upgrade say -------------------------------------------

func test_the_bridge_job_names_its_bridge(t: TestCase) -> void:
	var c := TestCase.new_session().content
	for id: String in ["jn_mend_bridge", "js_mend_bridge", "landmark_broken_bridge"]:
		t.check(c.text(id).contains("Old Bridge"), "%s names the Old Bridge: %s" % [id, c.text(id)])
	t.check(c.text("js_mend_bridge").contains("Dusk River"), "and says where it is")


func test_a_kitchen_shows(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.home.level = 1
	s.home.apply()
	var stove: Dictionary = s.home.layout().find("stove")
	t.check(not stove.is_empty(), "a woodstove at first")
	s.home.level = 2
	s.home.apply()
	var r: Dictionary = s.home.layout().find("range")
	t.equal(str(r["sprite"]), "home_kitchen_range", "the kitchen's range is the big pale one, not another black stove")
	t.check(not s.content.text("home_kitchen_desc").contains("pantry"), "the pantry was there already")


# --- a trail that connects ------------------------------------------------------------------

## A stretch of open ground beside the station's trail: a tile of trail, then
## clear ground for `n` tiles east or west.
func _open_run(s: GameSession, n: int) -> Array:
	var home := s.sites._home_reach()
	for t: Vector2i in home:
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
			var ok := true
			for i in range(1, n + 1):
				var u := t + d * i
				if home.has(u) or not s.land.can_dig(u):
					ok = false
					break
				for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, d]:
					if s.sites._is_track(u + side) or s.world.ground_at(u + side) == "shallows":
						ok = false
			if ok:
				return [t, d]
	return []


func test_a_trail_that_connects_says_so(t: TestCase) -> void:
	var s := TestCase.new_session()
	var run := _open_run(s, 9)
	t.check(not run.is_empty(), "there is open ground beside the trail")
	if run.is_empty():
		return
	var from: Vector2i = run[0]
	var d: Vector2i = run[1]
	var heard := []
	s.sites.trail_joined.connect(func(site: String) -> void: heard.append(site))
	var said := _heard(s)
	# A loose piece of trail, five to eight tiles out.
	for i in range(5, 9):
		s.sites.around(func() -> void: s.land._set_dug(from + d * i, true), [from + d * i])
	t.equal(heard, [], "a loose piece of trail joins nothing")
	for i in range(1, 4):
		s.sites.around(func() -> void: s.land._set_dug(from + d * i, true), [from + d * i])
	t.equal(heard, [], "nor does digging toward it")
	s.sites.around(func() -> void: s.land._set_dug(from + d * 4, true), [from + d * 4])
	t.equal(heard, [""], "the last tile joins the two")
	t.check(s.sites._closed_a_gap([from + d * 4], {}), "two stretches")
	t.check(not s.sites._closed_a_gap([from + d * 4], s.sites._home_reach()), "closing a loop between trails already joined is no news")
	t.equal(said, [s.content.text("msg_trail_joined")], "and it says so")
	var side := Vector2i(1, 0)
	if s.land.can_dig(from + d * 4 + side):
		s.sites.around(func() -> void: s.land._set_dug(from + d * 4 + side, true), [from + d * 4 + side])
	t.equal(heard.size(), 1, "said once: making it wider doesn't say it again")


func test_joining_a_place_names_it(t: TestCase) -> void:
	var line: RefCounted = load("res://tests/test_northern_line.gd").new()
	var help: RefCounted = load("res://tests/test_hollowpine_region.gd").new()
	var s: GameSession = line._in_region()
	var site := "quarry_pool"
	s.sites.sites_found[site] = true
	for f in 4:
		s.jobs.spots_done["quarry_fence_%d" % f] = true
	t.check(not s.sites.site_reached(site), "not joined at first")
	var heard := []
	s.sites.trail_joined.connect(func(id: String) -> void: heard.append(id))
	var said := _heard(s)
	for _n in 8:
		var gap: Dictionary = s.sites.trail_gap(site)
		if gap.is_empty():
			break
		s.sites.around(func() -> void: help._dig(s, gap["a"], gap["b"]), [])
	for _n in 200:
		var ob: Dictionary = s.land.obstacle_at(s.sites.trail_block(site))
		if ob.is_empty():
			break
		t.equal(heard.count(site), 0, "not while something is in the way")
		s.sites.around(func() -> void: s.land._set_cleared(ob["origin"], str(ob["id"]), true), [])
	t.check(s.sites.site_reached(site), "joined")
	t.equal(heard.count(site), 1, "told once, by name: %s" % [heard])
	t.check(said.has(s.content.text("msg_trail_joined_place", {"place": s.content.text(s.content.row("sites", site)["name"])})), "in words: %s" % [said])


func test_a_joined_trail_has_a_sound(t: TestCase) -> void:
	var s := TestCase.new_session()
	var n := Sounds.new()
	_tree().root.add_child(n)
	n.setup(s)
	if not n.is_inside_tree():
		await _tree().process_frame   # the tree starts after the first test does
	s.sites.trail_joined.emit("")
	t.check(n.heard.has("trail_joined"), "a chime: %s" % [n.heard])
	n.queue_free()


# --- the two places cut ---------------------------------------------------------------------

func test_the_two_cut_places_are_gone(t: TestCase) -> void:
	var s := TestCase.new_session()
	for table: String in ["sites", "far_sites", "landmarks", "topics", "research_topics"]:
		for id: String in ["upfalls", "elf_post"]:
			t.check(not s.content.has(table, id), "%s has no %s" % [table, id])
	t.check(not s.content.has("jobs", "open_upfalls") and not s.content.has("jobs", "open_elf_post"), "nor a job to open them")
	t.check(not (s.world.meta["landmarks"] as Dictionary).has("upfalls"), "nor the world")
	# What was found there is found elsewhere.
	t.equal(str(s.year.page_row(6)["where"]), "fire_watch", "the page from the ledge is in a high lookout")
	s.clock.season = 1
	s.clock.day = s.tuning.integer("year.midsummer_day")
	s.clock.set_minute(s.tuning.integer("year.heron_from") + 5)
	s.sites.sites_open["beaver_ponds"] = true
	TestCase.put(s, s.year.heron_pos() + Vector2(0, 5))
	t.check(s.year.interact(s.place.park_pos(), 1.2), "the midsummer sight is at the ponds")
	t.check(s.facts.has("heron"), "and seen")


## A game with both places open: it opens, keeps the rest, and loses no sign.
func test_an_older_game_lets_go_of_the_cut_places(t: TestCase) -> void:
	var a := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	d["version"] = 11
	(d["pet"] as Dictionary).erase("along")
	d["far"]["ledge"] = true
	d["facts"]["upfalls_ledge"] = 1
	d["sites"]["found"] = ["old_cabin", "upfalls", "elf_post"]
	d["sites"]["open"] = ["old_cabin", "upfalls"]
	d["session"]["rumors"].append_array(["upfalls", "elf_post"])
	d["map"]["landmarks"] = ["upfalls"]
	d["travel"]["visits"] = {"upfalls": 2}
	d["talking"]["topics"]["upfalls"] = 40
	d["talking"]["news"].append({"args": {"site": "upfalls"}, "day": 3, "event": "site_open:upfalls", "id": "site_open:upfalls:3:1", "instant": false})
	d["signs"]["placed"] = [[60, 1450, "trail_sign", "upfalls"], [64, 1450, "trail_sign", "old_cabin"], [68, 1450, "trail_sign", "old_cabin"]]
	d["year"]["wandered"] = {"68,1450": "elf_post"}
	d["ground"]["piles"] = [[60, 1450, [{"count": 3, "item": "planks"}]]]
	d["talking"]["circles"]["upfalls"] = [{"who": "nell", "x": 880.0, "y": 640.0, "r": 30.0}]
	d["talking"]["narrowed"]["upfalls"] = {"x": 880.0, "y": 640.0, "r": 20.0}
	d["talking"]["week_deeds"].append({"event": "site_open:upfalls", "args": {"site": "upfalls"}})
	d["archive"]["request"] = {"topic": "upfalls", "day": 1}
	d["archive"]["asked"] = ["upfalls"]
	d["wildlife"]["guide"]["deer"] = {"level": "sketch", "good": false, "count": 1, "when": {"day": true}, "where": {"upfalls": true, "elf_post": true}, "day": 2}
	d["place"]["map"] = "park"
	d["place"]["pos"] = [1011.5, 680.5]
	t.check(SaveSystem.upgrade(d), "upgraded")
	t.check(not JSON.stringify(d).contains("elf_post") and not JSON.stringify(d).contains("upfalls"), "neither is left anywhere")
	var s := TestCase.new_session()
	t.equal(SaveSystem.drop_unknown(d, s.content), [] as Array[String], "nothing unknown to drop")
	s.from_dict(SaveSystem.whole(d))
	t.equal(s.sites.sites_open.keys(), ["old_cabin"], "what else was open stays")
	t.equal(s.signs.placed.keys(), [Vector2i(64, 1450)], "the other sign stands")
	var lying := 0
	for tile: Vector2i in s.ground.piles:
		lying += (s.ground.piles[tile] as Inventory).count("trail_sign")
	t.equal(lying, 2, "and the two signs that named them lie where they stood")
	t.equal((s.ground.piles[Vector2i(60, 1450)] as Inventory).count("planks"), 3, "with what was already on the ground there")
	t.equal(s.archive.request.get("topic"), "ring_of_nine", "the folder asked for is on the stones")
	s.clock.day += 3
	t.check(s.archive.collect() != "" and s.archive.request.is_empty(), "and it's handed over")
	t.equal(s.wildlife.guide["deer"]["where"].keys(), ["hollow_giant"], "the guide says where the deer was in places that are there")
	t.check(not s.world.is_solid(Vector2i(s.place.park_pos())), "and nobody loads inside the elves' doors")
	s.clock.day -= 3
	t.check(s.talking.topics.has("ring_of_nine"), "talk of the falls is talk of the stones")
	t.equal(YearSim.round_trip_difference(s), "", "saves again")
