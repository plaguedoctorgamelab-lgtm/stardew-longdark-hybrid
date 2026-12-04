extends SceneTree
## Ranger bake-off (4 Dec 2026): the ranger by the station as versions A, B
## and C through the debug switch, at midday and at night. Saved to
## user://screenshots/bakeoff_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_bakeoff.gd

var main: Node
var s: GameSession


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 10:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/bakeoff_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	main.title_screen.visible = false
	s = main.session
	s.save_path = "user://screenshots/save_bakeoff.json"
	s.set_ranger_name("Robin")
	s.wellbeing.new_game("job")
	main._begin()
	s.pet.offered = true
	s.park.letters.clear()
	main.dialog.visible = false
	main.choice_screen.visible = false
	s.pending_confirm = ""
	s.weather.today.assign(["clear", "clear", "clear"])
	s.debug_teleport("station")
	s.facing = GameSession.FACING_DOWN
	for v: String in ["A", "B", "C"]:
		DebugPanel.debug_ranger_art(s, v)
		s.debug_set_time(13 * 60)
		await _shot("%s_midday" % v)
		s.debug_set_time(22 * 60)
		await _shot("%s_night" % v)
	DebugPanel.debug_ranger_art(s, "A")
	quit(0)
