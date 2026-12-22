extends SceneTree
## 0.10.28: the message plate with three lines at once, and job toasts.
## Saved to user://screenshots/s_01028_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_01028.gd

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_01028_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_01028.json"
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.debug.set_time(10 * 60)
	if not s.place.in_building():
		s.enter_building("ranger_station")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(9.5, 7.5)})
	main.show_place()
	for i in 30:
		await process_frame
	s.message.emit("A letter from the Chief is on the station's note board.")
	s.message.emit("The kettle is warm.")
	s.message.emit("You feel rested.")
	s.jobs.toast.emit("mark_tick", Color.WHITE, "Step done: tidy the papers", "chime")
	s.jobs.toast.emit("mark_tick", Color.WHITE, "Step done: dust the shelf", "chime")
	for i in 40:
		await process_frame
	await _shot("1_three_lines")
	quit(0)
