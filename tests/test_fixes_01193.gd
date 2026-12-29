extends RefCounted
## 0.11.93: the user's play notes of 28 December, tracker #226 to #238.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _frames(n: int) -> void:
	for i in n:
		await _tree().process_frame


func _heard(s: GameSession) -> Array:
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	return said


## #226: minding a shop is being in it. Going in says so, and how far along.
func test_minding_a_shop_says_so(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	var key := "tpl:fv_shop_hand:quill_cobweb"
	s.jobs.known[key] = {"base": {}, "blanks": {"_at": "quill_cobweb", "_giver": "Hester Quill", "_note": 0, "person": "hester", "person_name": "Hester", "place": "quill_cobweb", "shop_name": "Quill & Cobweb"},
		"broken": {}, "counts": {"0": 30}, "day": 1, "fin_day": -1, "fin_season": -1, "finished": false, "given": [], "id": "fv_shop_hand", "key": key, "live": {}, "new": false, "noticed": false, "paid": false, "q": {"0": 2}, "season": 0, "source": "given", "steps_done": {}, "tpl": true, "year": 1}
	s.jobs.order.append(key)
	while s.town.weekday() == "sun":
		s.clock.day += 1
	s.clock.set_minute(11 * 60)
	s.visit.enter_town()
	var said := _heard(s)
	s.visit.enter_town_room("quill_cobweb")
	t.check(said.has(s.content.text("fv_help_here", {"person_name": "Hester", "n": 30, "of": 60})), "it says to stay, and how long is left: %s" % [said])
	for i in 3:
		s.clock.advance_step()
	t.check(bool(s.jobs.known[key]["finished"]) or bool(s.jobs.step_checks.check(key, 0)["done"]), "half an hour more finishes it")


## #227: the message plate waits while a note is up, as it does for a talk.
func test_messages_wait_for_a_note(t: TestCase) -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	_tree().root.add_child(m)
	await _frames(3)
	m.session.save_path = "user://test_saves/slot_test.json"
	m.session.new_game(11)
	m._begin()
	await _frames(5)
	m.session.first.skip_greeting()
	m.session.show_note("A note.")
	m.session.tell("A line said at the same moment.")
	await _frames(3)
	t.check(m.dialog.visible, "the note is up")
	t.check(not m.hud._msg_plate.visible, "and no message lies under it")
	m.queue_free()
	await _frames(2)


## #228: on a day off the board hangs under the arch: closed, or, with staff
## to keep the park open, the ranger off.
func test_the_day_off_board(t: TestCase) -> void:
	var s := TestCase.new_session()
	var arch := GateArch.new()
	_tree().root.add_child(arch)
	arch.setup(s)
	s.wellbeing.mode = "full"
	s.wellbeing.off_day = -1
	arch.show_closed()
	t.check(not arch._closed.visible, "a working day: no board")
	s.wellbeing.off_day = s.clock.absolute_day()
	t.check(s.wellbeing.is_day_off(), "a day off")
	arch.show_closed()
	t.check(arch._closed.visible and not arch._off.visible, "nobody to cover: closed today")
	for p: String in ["pearl", "hank"]:
		s.park.office.staff.append({"person": p, "role": "custodian", "assigned": [], "off": false, "from": 0})
	t.check(s.wellbeing.covered(), "staff to cover")
	arch.show_closed()
	t.check(arch._closed.visible and arch._off.visible, "the ranger off, the park open")
	arch.free()


## #229: custodians go round during the day, over the whole of the places
## they look after, and only when they're at work.
func test_custodians_go_round_by_day(t: TestCase) -> void:
	var s := TestCase.new_session()
	var can := Vector2i(7, 1439)
	s.park.things[can] = {"id": "trash_can", "lit": 0, "tipped": false, "trash": 0}
	var st := {"person": "pearl", "role": "custodian", "assigned": ["can:7,1439"], "off": false, "from": 0}
	s.park.office.staff.append(st)
	s.wellbeing.mode = "job"
	s.park.litter = {}
	for x in 12:
		s.park.litter[Vector2i(24 + x % 4, 1440 + x / 4)] = 0
	s.park.litter[Vector2i(752, 853)] = 0
	s.park.office.rounds(10 * 60 + 10)
	t.equal(s.park.litter.size(), 13, "not between the hours")
	s.park.office.rounds(10 * 60)
	t.equal(s.park.litter.size(), 13 - s.tuning.integer("upkeep.custodian_round_litter"), "a few pieces a round")
	st["off"] = true
	s.park.office.rounds(11 * 60)
	t.equal(s.park.litter.size(), 13 - s.tuning.integer("upkeep.custodian_round_litter"), "none when they aren't paid")
	st["off"] = false
	for h in range(11, 14):
		s.park.office.rounds(h * 60)
	t.equal(s.park.litter.keys(), [Vector2i(752, 853)], "the gate is clean by lunch, and nobody walks to the far side for one piece")


## #230: no name on the map lies over another, and every place without room
## for its name still has it for the mouse.
func test_no_names_overlap_on_the_map(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in s.regions.region_ids():
		s.regions.opened[id] = 0
	for r: Dictionary in s.content.rows("landmarks"):
		s.map.mark_landmark(str(r["id"]))
	var m := MapScreen.new()
	_tree().root.add_child(m)
	m.setup(s)
	for z in MapScreen.ZOOMS.size():
		m.open()
		m.zoom_index = z
		m._layout()
		var boxes: Array = m._taken
		t.check(not boxes.is_empty(), "some are named at zoom %d" % z)
		for i in boxes.size():
			for j in i:
				# The first few are the badges, which lie where their regions do.
				if i >= s.regions.region_ids().size() and (boxes[i] as Rect2).intersects(boxes[j]):
					t.check(false, "two names overlap at zoom %d" % z)
		t.check(m._named.size() >= s.content.rows("landmarks").size(), "and all can be asked for")
	m.free()


## #231: a place whose job waits for the region's others says so inside.
func test_the_last_place_says_what_it_waits_for(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	s.regions.opened["hollowpine_woods"] = 0
	var line := s.regions.site_waits("hollowpine_halt")
	var n := s.regions.rest_of("hollowpine_halt")
	t.check(line.contains("once %d of the others are open: %d so far" % [n[1], n[0]]), "how many are open: %s" % line)
	var said := _heard(s)
	s.debug.repair_all("hollowpine_halt", true)
	s.enter_building("hollowpine_halt")
	t.check(said.has(line), "said on going in")
	s.jobs.add("open_hollowpine_halt", "given")
	t.equal(s.regions.site_waits("hollowpine_halt"), "", "and not once its job has come")
	t.equal(s.regions.site_waits("charcoal_kiln"), "", "nor by a place that waits for nothing")


## #235: the evening page's last entries stop above its buttons.
func test_the_diary_keeps_off_its_buttons(t: TestCase) -> void:
	var s := TestCase.new_session()
	var long := "A long line about a long day, with rain in it, and a badger, and a good deal of walking up and down hills."
	for lines: Array in [[long, long], [long, long, long, long, long, long]]:
		s.pastimes.entries = [{"day": 1, "lines": ["Short."]}, {"day": 2, "lines": lines}, {"day": 3, "lines": lines}]
		var j := JournalScreen.new()
		_tree().root.add_child(j)
		j.setup(s)
		j.open_evening()
		await _frames(2)
		var low := JournalScreen.RIGHT.end.y - 16.0
		var seen := 0
		for l: Node in j._box.get_children():
			if l is Label and (l as Label).position.x >= JournalScreen.RIGHT.position.x:
				seen += 1
				t.check((l as Label).position.y + j._h(l) <= low + 1.0, "ends at %.0f, the buttons start at %.0f" % [(l as Label).position.y + j._h(l), low])
		t.check(seen > 0, "something of the last days is there")
		j.free()


## #237: a tool tried on a barrier says why it's shut, not "nothing here".
func test_a_tool_on_a_barrier_says_why(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	for id: String in ["hollowpine_woods", "northern_line", "skull_lake_north"]:
		s.regions.opened[id] = 0
	s.jobs.refresh_spots()
	var at := s.jobs.spot_pos("line_pine")
	# On the rails beside it, where no tree is near enough to chop.
	for dy in range(-2, 3):
		TestCase.put(s, at + Vector2(-1.5, dy))
		if s.land.tree_in_reach().x < 0 and s.regions.shut_line(s.place.park_pos(), 1.5) != "":
			break
	s.backpack.add("axe", 1)
	s.wellbeing.off_day = -1
	var said := _heard(s)
	s.land.clear_obstacle()
	s.land.chop()
	t.equal(said, [s.content.text("nl_line_pine"), s.content.text("nl_line_pine")], "both tools say it")


## #238: the great tree has its crown: the picture is no longer cut flat.
func test_the_great_tree_has_a_top(t: TestCase) -> void:
	for n: String in ["building_hollow_giant_broken", "building_hollow_giant_repaired"]:
		var img := Art.texture(n).get_image()
		img.decompress()
		var used := img.get_used_rect()
		var top := 0
		for x in img.get_width():
			if img.get_pixel(x, used.position.y).a > 0.5:
				top += 1
		t.check(top < 24 and used.size.y > 90, "%s: %d wide at the very top, %d tall" % [n, top, used.size.y])
