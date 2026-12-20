extends SceneTree
## 0.9.8, tracker fixes: the station's wide doorway, the square's planters.
## Saved to user://screenshots/s098_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_098.gd

var main: Node


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	if main.world_view != null and main.world_view.visible:
		main.world_view.update_chunks(true)
	for i in 8:
		await process_frame
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s098_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_098.json"
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.debug.set_time(11 * 60)
	if not s.is_indoors():
		s.enter_building("ranger_station")
	s.interior_pos = Vector2(9.5, 7.5)
	main._on_location_changed(s.location)
	await _shot("1_doorway")
	s.leave_building()
	s.town_open = true
	s.visit.enter_town()
	s.town_pos = Vector2(30.5, 23.5)
	main._on_location_changed(s.location)
	await _shot("2_square")
	quit(0)
