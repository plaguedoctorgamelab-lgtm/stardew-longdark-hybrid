extends SceneTree
## 0.9.4, names: the sign-in sheet after New Game, an area's banner, and the
## map with the three areas' emblems. Saved to user://screenshots/s094_*.
## Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_094.gd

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
	var path := "user://screenshots/s094_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_094.json"
	# New Game: the sign-in sheet, a name half typed.
	main._start_new()
	main.sign_in.line.text = "Robin"
	main.sign_in.line.caret_column = 5
	await _shot("1_sign_in")
	main.sign_in._on_submit("Robin")
	s.debug.sites_open_start(4242)
	s.set_ranger_name("Robin")
	s.crafting.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	main.dialog.visible = false
	s.debug.set_time(11 * 60)
	# Walking into the Hollowpine Woods: its banner.
	s.leave_building()
	s.outdoor_pos = s.door_front("ranger_station")
	s.areas.update()
	s.outdoor_pos = s.world.landmark_pos("static_tower") + Vector2(-3, 4)
	main._on_location_changed(s.location)
	for i in 3:
		await process_frame
	await create_timer(1.0).timeout
	await _shot("2_banner")
	# The map, with the areas' emblems.
	s.debug.reveal_map()
	main.map_screen.open()
	await _shot("3_map")
	quit(0)
