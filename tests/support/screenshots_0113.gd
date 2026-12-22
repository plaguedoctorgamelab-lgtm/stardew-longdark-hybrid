extends SceneTree
## 0.11.3, the Site Jobs Rework with Mark's Art Request 45: the Halt with its
## platform and the gravel either side of the rails, the railcar in pieces and
## built, a supply crate, and the railcar out on the line.
## Saved to user://screenshots/s_0113_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_0113.gd

var main: Node


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_0113_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _go(s: GameSession, at: Vector2) -> void:
	TestCase.put(s, at)
	main.world_view.reset_chunks()
	for i in 20:
		await process_frame
	main.choice_screen.visible = false


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_0113.json"
	s.set_ranger_name("Robin")
	TestCase.old_opening(s)
	main._begin()
	main.dialog.visible = false
	s.visit.leave_town()
	s.debug.set_time(11 * 60)
	s.debug.force_weather("clear")
	s.clock.season = 1
	s.clock.day = 5
	if not s.jobs.known.has("station_shipshape"):
		s.jobs.add("station_shipshape", "given")
	s.jobs.known["station_shipshape"]["finished"] = true
	s.jobs.add("rg_fire_road", "given")
	s.jobs.known["rg_fire_road"]["finished"] = true
	s.jobs.spots_done["fire_road_gate"] = true
	for id: String in ["charcoal_kiln", "cedar_knob", "sap_camp", "star_tarn", "hollowpine_halt"]:
		s.sites.sites_found[id] = true
	s.jobs.update(true)
	s.jobs.spots_changed.emit()
	var car := s.jobs.spot_pos("halt_railcar")
	await _go(s, car + Vector2(-1, 3))
	await _shot("halt_railcar_frame")
	s.debug.repair_all("hollowpine_halt", true)
	s.jobs.spots_done["halt_railcar"] = true
	s.jobs.spots_changed.emit()
	s.vehicles.place_new()
	s.park.crate("hollowpine_halt").add("planks", 6)
	await _go(s, car + Vector2(-1, 3))
	await _shot("halt_railcar_built")
	await _go(s, s.park.crate_pos("hollowpine_halt") + Vector2(0, 1))
	await _shot("supply_crate")
	TestCase.put(s, s.vehicles.railcar_pos)
	s.vehicles.board("railcar")
	TestCase.put(s, car + Vector2(40, 0))
	while not s.vehicles.is_rail(s.place.park_tile()):
		TestCase.put(s, s.place.park_pos() + Vector2(0, 1))
	s.vehicles.update()
	await _go(s, s.place.park_pos())
	await _shot("railcar_on_the_line")
	quit(0)
