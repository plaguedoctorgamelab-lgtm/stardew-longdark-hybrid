extends RefCounted
## The friends' build (docs/Friends' Spring Spec.md, M2 piece 9): no lab keys,
## an F9 report that lands in Downloads as one file, and a list of parks.

const DIR := "user://test_saves/friends/"


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _frames(n: int) -> void:
	for i in n:
		await _tree().process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)


func _clear() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + f)


func _main() -> Node:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	_tree().root.add_child(m)
	await _frames(3)
	return m


func _planks(m: Node) -> Array:
	return m.title_screen.buttons.get_children().filter(func(b: Node) -> bool: return not b.is_queued_for_deletion()).map(func(b: Node) -> String: return (b as Button).text)


# --- 1: no lab keys ------------------------------------------------------------------

func test_a_friends_build_has_no_lab_keys(t: TestCase) -> void:
	for friends: bool in [false, true]:
		DebugTools.friends = friends
		var m := await _main()
		var s: GameSession = m.session
		t.equal(_planks(m).has(s.content.text("ui_playtest_start")), not friends, "Playtest start (friends: %s)" % friends)
		s.save_path = DIR + "keys.json"
		s.new_game(11)
		m._begin()
		await _frames(3)
		await _key(KEY_F1)
		t.equal(m.debug_panel.visible, not friends, "F1 (friends: %s)" % friends)
		m.debug_panel.visible = false
		await _key(KEY_F9)
		t.check(m.report_box.visible, "F9 opens the report (friends: %s)" % friends)
		m.report_box.close()
		m.queue_free()
		await _frames(3)
	DebugTools.friends = false


# --- 2 and 4: the report file -----------------------------------------------------------

func test_a_friends_report_is_one_file(t: TestCase) -> void:
	_clear()
	DebugTools.friends = true
	var s := TestCase.new_session()
	var box := ReportBox.new()
	_tree().root.add_child(box)
	box.setup(s)
	box.folder = ProjectSettings.globalize_path(DIR)
	var said: Array[String] = []
	box.finished.connect(func(m: String) -> void: said.append(m))
	box._shot = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	box._title.text = "The gate ate my hat"
	box._notes.text = "I had it a minute ago"
	box._send()
	t.equal(box._http.get_http_client_status(), HTTPClient.STATUS_DISCONNECTED, "nothing goes over the network")
	t.check(not box._sending, "and nothing is waited for")
	var files := DirAccess.get_files_at(DIR)
	t.equal(files.size(), 1, "one file: %s" % [files])
	if files.size() == 1:
		t.check(files[0].begins_with("Strange Ranger report ") and files[0].ends_with(".zip"), "its name: %s" % files[0])
		t.check(said.size() == 1 and said[0].contains(files[0]), "and the game says so: %s" % [said])
		var z := ZIPReader.new()
		t.equal(z.open(DIR + files[0]), OK, "it opens")
		var names := z.get_files()
		for n: String in ["shot.png", "report.json", "log.txt"]:
			t.check(names.has(n), "it has " + n)
		var d: Variant = JSON.parse_string(z.read_file("report.json").get_string_from_utf8())
		t.check(d is Dictionary and d["title"] == "The gate ate my hat" and d["notes"] == "I had it a minute ago", "what happened, and the notes")
		var st: Dictionary = d["state"] if d is Dictionary else {}
		t.check(st.has("save") and st.has("events"), "the save and the last events")
		var log := z.read_file("log.txt").get_string_from_utf8()
		t.check(log.contains("--- "), "the log is in it")
		for part: String in [JSON.stringify(d), log]:
			for home: String in [ProjectSettings.globalize_path("user://").trim_suffix("/"), OS.get_environment("USERPROFILE").replace("\\", "/")]:
				t.check(home == "" or not part.replace("\\\\", "/").replace("\\", "/").to_lower().contains(home.to_lower()), "no folder from this computer")
		z.close()
	box.free()
	DebugTools.friends = false
	_clear()


## Downloads that can't be written: the game's own folder takes it, and with
## nowhere at all the box stays open with what was typed.
func test_a_report_with_nowhere_to_go(t: TestCase) -> void:
	t.check(not ReportBox._zip("user://no/such/folder/x.zip", {"a.txt": PackedByteArray([1])}), "no folder, no report")
	DebugTools.friends = true
	var s := TestCase.new_session()
	var box := ReportBox.new()
	_tree().root.add_child(box)
	box.setup(s)
	box.folder = "Z:/no/such/folder"
	var line := box._save_for_friend("x", "", {}, PackedByteArray())
	var spare := ProjectSettings.globalize_path(ReportBox.REPORT_DIR)
	t.check(line.contains(spare), "it says where it went: %s" % line)
	for f in DirAccess.get_files_at(spare):
		if f.begins_with("Strange Ranger report "):
			DirAccess.remove_absolute(spare.path_join(f))
	box.free()
	DebugTools.friends = false


func test_a_report_holds_no_folder_from_the_computer(t: TestCase) -> void:
	var home := "C:/Users/Some Friend"
	var log := "ERROR: at C:/Users/Some Friend/AppData/x.gd\nC:\\Users\\Some Friend\\Desktop\\game.exe\nc:/users/some friend/y\n{\"p\": \"C:\\\\Users\\\\Some Friend\\\\z\"}"
	var clean := ReportBox.without_folders(log, [home])
	t.check(not clean.to_lower().contains("some friend"), "no home folder: %s" % clean)
	t.check(clean.contains("x.gd") and clean.contains("game.exe"), "the rest is kept")
	var s := TestCase.new_session()
	var st := JSON.stringify(ReportBox.state_of(s, "0"))
	var user := ProjectSettings.globalize_path("user://").trim_suffix("/")
	t.check(not st.contains(user), "nor does the state")


# --- 7: a list of parks --------------------------------------------------------------------

func _park(file: String, name: String, day: int) -> void:
	var f := FileAccess.open(DIR + file, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 4, "clock": {"day": day, "season": 0, "year": 1, "minute": 600}, "first_days": {"park_name": name}}))
	f.close()


func test_the_parks_on_this_computer(t: TestCase) -> void:
	_clear()
	t.equal(SaveSystem.parks(DIR).size(), 0, "none yet")
	_park("park_a.json", "Pine Hollow", 5)
	OS.delay_msec(1100)   # the files' times are whole seconds
	_park("park_b.json", "Fern Gully", 9)
	var got := SaveSystem.parks(DIR)
	t.equal(got.map(func(p: Dictionary) -> String: return p["name"]), ["Fern Gully", "Pine Hollow"], "the last played first")
	t.equal(int(got[0]["clock"].get("day", 0)), 9, "with its day")
	t.equal(SaveSystem.latest(DIR), DIR + "park_b.json", "the title's park is still the last one")
	_clear()


func test_continue_lists_the_parks_when_there_are_two(t: TestCase) -> void:
	_clear()
	var m := await _main()
	m.saves_dir = DIR
	for p: Array in [["park_a.json", 21], ["park_b.json", 22]]:
		var s := TestCase.new_session(p[1])
		s.first.park_name = "Pine Hollow" if p[1] == 21 else "Fern Gully"
		SaveSystem.write(DIR + p[0], s.to_dict())
		OS.delay_msec(1100)
	m._continue()
	await _frames(2)
	t.check(not m.started and m.title_screen.visible, "nothing opens yet")
	var rows := _planks(m)
	t.equal(rows.size(), 3, "two parks and Back: %s" % [rows])
	t.check(rows.size() == 3 and str(rows[0]).contains("Fern Gully") and str(rows[1]).contains("Pine Hollow"), "the last played first: %s" % [rows])
	(m.title_screen.buttons.get_children().back() as Button).pressed.emit()
	await _frames(2)
	t.check(_planks(m).has(m.session.content.text("ui_continue")), "Back brings the menu back")
	m._continue()
	await _frames(2)
	await _key(KEY_ESCAPE)
	t.check(_planks(m).has(m.session.content.text("ui_continue")), "so does Esc")
	m._continue()
	await _frames(2)
	for b: Button in m.title_screen.buttons.get_children():
		if b.text.contains("Pine Hollow"):
			b.pressed.emit()
			break
	await _frames(2)
	t.check(m.started and m.session.first.park_name == "Pine Hollow", "the older park opens")
	t.equal(m.session.save_path, DIR + "park_a.json", "and saves to its own file")
	m.queue_free()
	await _frames(3)
	_clear()


func test_continue_with_one_park_opens_it(t: TestCase) -> void:
	_clear()
	var m := await _main()
	m.saves_dir = DIR
	SaveSystem.write(DIR + "park_a.json", TestCase.new_session(21).to_dict())
	m._continue()
	await _frames(2)
	t.check(m.started, "one park opens at once")
	m.queue_free()
	await _frames(3)
	_clear()


## A park that won't open says why, and the others stay in reach.
func test_a_park_that_wont_open_says_so(t: TestCase) -> void:
	_clear()
	var m := await _main()
	m.saves_dir = DIR
	SaveSystem.write(DIR + "park_a.json", TestCase.new_session(21).to_dict())
	OS.delay_msec(1100)
	_park("park_b.json", "Fern Gully", 9)   # most of its parts missing
	m._continue()
	await _frames(2)
	(m.title_screen.buttons.get_child(0) as Button).pressed.emit()
	await _frames(2)
	t.check(not m.started and m.title_note.text != "", "the title says why: %s" % m.title_note.text)
	t.equal(_planks(m).size(), 3, "and the list is still there")
	m.queue_free()
	await _frames(3)
	_clear()


## Going from one park to another leaves nothing of the first behind.
func test_a_park_opened_after_another_is_itself(t: TestCase) -> void:
	_clear()
	var a := TestCase.new_session(21)
	a.debug.money(500)
	a.backpack.add("planks", 3)
	a.log_event("test", "in the first park")
	SaveSystem.write(DIR + "park_a.json", a.to_dict())
	SaveSystem.write(DIR + "park_b.json", TestCase.new_session(22).to_dict())
	var fresh := GameSession.new()
	fresh.save_path = DIR + "park_b.json"
	t.equal(fresh.load_game(), "", "the second park opens")
	var after := GameSession.new()
	for p: String in ["park_a.json", "park_b.json"]:
		after.save_path = DIR + p
		t.equal(after.load_game(), "", p + " opens")
	var one: Dictionary = fresh.to_dict()
	var two: Dictionary = after.to_dict()
	for k: String in one:
		t.check(JSON.stringify(one[k]) == JSON.stringify(two[k]), "%s is the second park's own" % k)
	_clear()


# --- 5: small jobs the Player Bot left undone, done by hand ----------------------------------

## Stands on each open tile beside a spot in turn and presses X.
func _x_beside(s: GameSession, spot: String) -> bool:
	var at := Vector2i(s.jobs.spot_pos(spot).floor())
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		if not s.place.walkable(Place.PARK, Vector2(at + d) + Vector2(0.5, 0.5)):
			continue
		TestCase.put(s, Vector2(at + d) + Vector2(0.5, 0.5))
		s.hands.interact()
		if s.jobs.spots_done.has(spot):
			return true
	return false


func test_small_jobs_of_a_first_spring_can_be_done(t: TestCase) -> void:
	for pair: Array in [["cabin_chimney", "chimney_nest"], ["tiny_doormat", "tiny_doormat"], ["the_sign_in_ford", "ford_sign"]]:
		var s := TestCase.new_session()
		s.debug.sites_open_start(4242)
		s.jobs.add(pair[0], "test")
		t.check(_x_beside(s, pair[1]), "%s: X beside it does it" % pair[0])


func test_the_tower_radio_takes_its_valve(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.sites_open_start(4242)
	s.jobs.add("tower_radio", "test")
	s.backpack.add("radio_valve", 1)
	var lay: InteriorLayout = s.interiors["static_tower"]
	for f: Dictionary in lay.furniture:
		if f["kind"] == "radio":
			var r := lay.furniture_rect(f)
			TestCase.put(s, {"map": "static_tower", "pos": Vector2(r.position.x + r.size.x / 2.0, r.end.y + 0.5)})
			s.hands.interact()
	s.jobs.update(true)
	t.check(s.jobs.is_done("tower_radio"), "X at the radio fits the valve")


func test_the_old_bridge_can_be_mapped(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.add("find_bridge", "test")
	s.map.sighted["broken_bridge"] = true
	# At the gap, where the map's mark is. Its post stands 15 tiles back.
	TestCase.put(s, s.world.landmark_pos("broken_bridge") + Vector2(-0.5, 0.0))
	var hint := s.guide.x_hint()
	var said: Array[String] = []
	s.message.connect(func(m: String) -> void: said.append(m))
	s.hands.interact()
	t.check(s.map.is_landmark_mapped("broken_bridge"), "X at the gap maps it (the hint: %s)" % hint)
	s.jobs.update(true)
	t.check(s.jobs.is_done("find_bridge"), "and the job is done")
	t.check(said.has(s.content.text("rg_shut_bridge")), "and it says why the bridge is shut: %s" % [said])


## 0.11.78: a computer that has never saved has no saves folder. Continue
## finds nothing there, and the log stays clean (the error scan in
## tools/run_tests.py fails this test if a line is logged).
func test_no_saves_folder_yet_is_quiet(t: TestCase) -> void:
	var dir := "user://test_saves/never_made/"
	t.check(not DirAccess.dir_exists_absolute(dir), "the folder isn't there")
	t.equal(SaveSystem.latest(dir), "", "nothing to continue")
	t.equal(SaveSystem.parks(dir).size(), 0, "and no parks to list")
