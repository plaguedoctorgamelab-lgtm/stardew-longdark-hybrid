extends SceneTree
## 0.10.49: the Picnic Terraces with their job flags (tracker #158), from
## Mark's own save. Saved to user://screenshots/s_01049_*. Not part of the
## automated tests.
## Run: godot --path . -s tests/support/screenshots_01049.gd

var main: Node


func _initialize() -> void:
	create_timer(180.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_01049_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_01049.json"
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/158.json"))
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.from_dict(rep["save"])
	s.debug.set_time(14 * 60)
	s.debug.force_weather("clear")
	TestCase.put(s, s.jobs.spot_pos("terrace_walls") + Vector2(-1.0, 2.0))
	main.world_view.reset_chunks()
	main.world_view.refresh_job_spots()
	await _shot("terrace_flags")
	quit(0)
