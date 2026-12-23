extends SceneTree
## 0.10.23 screenshots: visitors at the gate standing apart (#134), Mark's
## pond with the stray dock taken down (#131), the build question (#131),
## and a long message on its plate (#129). Saved to user://screenshots/s_0123_*.
## Run: godot --path . -s tests/support/screenshots_0123.gd

var main: Node


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_0123_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _load(n: int) -> GameSession:
	var s: GameSession = main.session
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(d)
	main.show_place()
	main.dialog.visible = false
	return s


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_0123.json"
	s.set_ranger_name("Eve")
	main._begin()
	main.dialog.visible = false
	# 1. The gate in Mark's save, with two more families stopping there.
	s = _load(134)
	var fam: Dictionary = {}
	for p: Dictionary in s.park.visitors.parties:
		if str(p["state"]) == "dwell":
			fam = p
	for k in 2:
		var p2 := fam.duplicate(true)
		p2["id"] = 900 + k
		p2["look"] = 77 + k
		s.park.visitors.parties.append(p2)
	TestCase.put(s, Vector2(8.5, 1443.5))
	await _shot("1_gate")
	# 2. Mark's pond: the dock that went up by mistake is gone.
	s = _load(131)
	await _shot("2_pond_no_dock")
	# 3. With the dock's job given, X asks before building.
	s.jobs.add("piece_pond_dock", "test")
	s.backpack.add("planks", 6)
	if not s.backpack.has("hammer"):
		s.backpack.add("hammer", 1)
	TestCase.put(s, s.jobs.spot_pos("pond_dock") + Vector2(0, 1))
	main.show_place()
	s.hands.interact()
	await _shot("3_build_question")
	s.answer_confirm(false)
	main.dialog.visible = false
	# 4. A long message, all on its plate.
	main.hud._put_message("A dock for Kettle Pond went up before any job asked for it, so it's been taken down. Your 6 planks and 6 nails are back in your pack.")
	await _shot("4_long_message")
	quit(0)
