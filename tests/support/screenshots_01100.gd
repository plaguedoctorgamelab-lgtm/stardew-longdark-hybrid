extends SceneTree
## Pictures of the fixes from days 4 to 21 of the playthrough (1 Jan 2027).
## Run: godot --path . -s tests/support/screenshots_01100.gd

var main: Node


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String, wait: float = 0.5) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/n100_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_01100.json"
	s.debug.sites_open_start(4242)
	main._begin()
	s.debug.set_time(10 * 60)
	s.place.go({"map": "park", "pos": Vector2(32.5, 1440.5)}) if s.place.has_method("go") else TestCase.put(s, Vector2(32.5, 1440.5))
	await _shot("first", 1.0)
	for i in 6:
		if main.dialog.visible:
			main.dialog.back()
	s.first.on = false
	for i in 20:
		if main.dialog.visible:
			main.dialog.back()
		await create_timer(0.3).timeout
	s.hands.interact()
	main.hud.show_toast("item_planks", "Pine resin candle")
	await _shot("fork", 4.5)
	main.hud.show_toast("item_planks", "A very long name for a thing to make")
	await _shot("toast_long", 4.0)
	s.surveys.survey_steps_left = s.surveys._survey_total_steps()
	s.surveys.begin_share()
	s.surveys.survey_changed.emit(true, 0.0)
	await _shot("survey_a", 1.0)
	await _shot("survey_b", 3.0)
	s.surveys.stop()
	s.surveys.survey_changed.emit(false, 1.0)
	s.weather.today = ["fog", "fog", "fog"]
	await _shot("fog", 1.0)
	s.enter_building("ranger_station")
	s.park.office.letters.append({"day": 0, "text": s.content.text("chief_report", {"visitors": 12, "income_coins": "40", "spending_coins": "10", "lines": "Entrance: 40", "mood": "happy", "card": "none", "line": "Good week."}), "read": false})
	s.park.office.letters.append({"day": 0, "text": "Dear you,\nHow is the forest?\n\n" + s.content.text("family_sign"), "read": false})
	s.boards.read_note_board()
	await _shot("board_1")
	for i in 4:
		if main.dialog.visible:
			main.dialog.answer(true)
			await _shot("board_%d" % (i + 2), 0.3)
	s.pending_confirm = ""
	while main.dialog.visible:
		main.dialog.answer(false)
	main.choice_screen.visible = false
	s.show_note(s.content.text("fd_lesson_join"))
	await _shot("lesson_join", 0.3)
	main.dialog.answer(true)
	s.show_note(s.content.text("fd_lesson_question"))
	await _shot("lesson_question", 0.3)
	main.dialog.answer(true)
	s.backpack.add("firewood", 7)
	main.open_tab("crafting")
	await _shot("make")
	main.open_tab("backpack")
	await _shot("pack")
	main.open_tab("jobs")
	await _shot("jobs")
	quit()
