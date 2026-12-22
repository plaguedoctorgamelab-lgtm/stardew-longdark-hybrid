extends SceneTree
## F9's report box: a shot of the box, then a real send to a tracker.
## Set the address in user://tracker_address.txt first (a test tracker).
## Saved to user://screenshots/s_report_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_report.gd

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_report_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_report.json"
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.debug.set_time(16 * 60)
	if not s.place.in_building():
		s.enter_building("ranger_station")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(9.5, 7.5)})
	main.show_place()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var ev := InputEventAction.new()
	ev.action = "report_bug"
	ev.pressed = true
	main._unhandled_input(ev)
	var box: ReportBox = main.report_box
	box._title.text = "Test from the F9 harness"
	box._notes.text = "the cart should be by the landing"
	await _shot("1_box")
	print("menu_open while box shows: ", main.menu_open())
	var said := [""]
	box.finished.connect(func(t: String) -> void: said[0] = t)
	box._send()
	while said[0] == "":
		await process_frame
	print("result: ", said[0])
	await _shot("2_after")
	quit(0)
