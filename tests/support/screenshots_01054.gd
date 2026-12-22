extends SceneTree
## 0.10.54 (#165, #166, #167): the gate shut in the cut through the rocks,
## the rock wall between the areas, and the old trails to the Bird Blind and
## the Trout Pool with their gaps.
## Saved to user://screenshots/s_01054_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_01054.gd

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
	var path := "user://screenshots/s_01054_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _go(s: GameSession, at: Vector2) -> void:
	TestCase.put(s, at)
	main.world_view.reset_chunks()
	for i in 20:
		await process_frame


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_01054.json"
	s.set_ranger_name("Robin")
	TestCase.old_opening(s)
	s.jobs.auto_take = true
	main._begin()
	main.dialog.visible = false
	s.visit.leave_town()
	s.debug.set_time(11 * 60)
	s.debug.force_weather("clear")
	if not s.jobs.known.has("station_shipshape"):
		s.jobs.add("station_shipshape", "given")
	s.jobs.known["station_shipshape"]["finished"] = true
	var gate: Array = s.world.meta["trail_job_points"]["fire_road_gate"]
	s.jobs.add("rg_fire_road", "given")
	await _go(s, Vector2(float(gate[0]) + 0.5, float(gate[1]) + 3.0))
	await _shot("gate_shut")
	# The wall between the meadows and River and Swamp, by Kettle Pond.
	await _go(s, Vector2(430.5, 1150.5))
	await _shot("wall_by_pond")
	# The old trails and their gaps.
	var st: Dictionary = s.world.meta["site_trails"]
	var g: Array = st["bird_blind"]["gaps"][0]
	await _go(s, Vector2(float(g[0][0]) - 4.0, float(g[0][1]) + 4.0))
	await _shot("blind_trail_gap")
	g = st["trout_pool"]["gaps"][1]
	await _go(s, Vector2(float(g[0][0]) + 0.5, float(g[0][1]) - 2.0))
	await _shot("pool_trail_gap")
	# Unlocked: the gate stands open on the road north.
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.spots_changed.emit()
	await _go(s, Vector2(float(gate[0]) + 0.5, float(gate[1]) + 3.0))
	await _shot("gate_open")
	quit(0)
