extends SceneTree
## 0.10.36: the Townsfolk Talk Spec, as it looks: the two signs, a favor
## card, the row, the How to talk page. Saved to user://screenshots/s_ts_*.
## Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_talk_spec.gd

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 150:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_ts_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


## Presses through every line in the box, to what follows.
func _read_all() -> void:
	var guard := 0
	while main.dialog.visible and guard < 40:
		guard += 1
		main._close_dialog(true)
		main._close_dialog(true)
		for i in 3:
			await process_frame


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_ts.json"
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_147.json"))
	s.from_dict(rep["save"])
	main._begin()
	main.dialog.visible = false
	s.debug_set_time(12 * 60)
	if s.in_town:
		s.town_changed.emit(true)
	else:
		s.enter_town()
	s.town.place_everyone()
	# Stand by Marge, who has a "!" for Settle It.
	s.town_pos = (s.town.people["marge"]["pos"] as Vector2) + Vector2(0, 1.2)
	for i in 30:
		await process_frame
	await _shot("street")
	s._talk_to("marge")
	await _shot("marge_says")
	await _read_all()
	await _shot("marge_row")
	s.cancel_talk()
	main.choice_screen.visible = false
	# Gus at 2 hearts: a favor card.
	s.town.friendship["gus"] = s.tuning.integer("friendship.points_per_heart") * 2
	s.town_pos = (s.town.people["gus"]["pos"] as Vector2) + Vector2(0, 1.2)
	s._talk_to("gus")
	await _shot("gus_card")
	await _read_all()
	await _shot("gus_yes_no")
	s.cancel_talk()
	main.choice_screen.visible = false
	main.dialog.visible = false
	main.social_screen.page = "howto"
	main.social_screen.visible = true
	main.social_screen.refresh()
	await _shot("howto")
	quit(0)
