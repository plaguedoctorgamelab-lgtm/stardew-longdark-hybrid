extends SceneTree
## 0.11.0, the Hollowpine Woods: the five sites, broken and mended, the Star
## Tarn by night, the gates, and inside the Halt and Cedar Knob.
## Saved to user://screenshots/s_0110_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_0110.gd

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
	var path := "user://screenshots/s_0110_%s.png" % name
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
	s.save_path = "user://screenshots/save_0110.json"
	s.set_ranger_name("Robin")
	TestCase.old_opening(s)
	s.jobs.auto_take = true
	main._begin()
	main.dialog.visible = false
	s.visit.leave_town()
	s.debug.set_time(11 * 60)
	s.debug.force_weather("clear")
	s.clock.season = 0
	s.clock.day = 5
	if not s.jobs.known.has("station_shipshape"):
		s.jobs.add("station_shipshape", "given")
	s.jobs.known["station_shipshape"]["finished"] = true
	s.jobs.add("rg_fire_road", "given")
	s.jobs.known["rg_fire_road"]["finished"] = true
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.spots_changed.emit()
	for id: String in ["charcoal_kiln", "cedar_knob", "sap_camp", "star_tarn", "hollowpine_halt"]:
		s.sites.sites_found[id] = true
	s.jobs.update(true)
	# As found.
	await _go(s, s.regions.spot("charcoal_kiln") + Vector2(0, 3))
	await _shot("kiln_broken")
	await _go(s, s.sites.site_door("cedar_knob") + Vector2(0, 3))
	await _shot("cedar_knob_broken")
	await _go(s, s.regions.spot("sap_camp") + Vector2(0, 4))
	await _shot("sap_camp_broken")
	await _go(s, s.sites.site_door("hollowpine_halt") + Vector2(0, 3))
	await _shot("halt_broken")
	# Mended.
	for sp: String in ["kiln_shore", "kiln_ash_pit", "sap_shack", "sap_maple_0", "sap_maple_1", "sap_maple_2", "sap_maple_3"]:
		s.jobs.spots_done[sp] = true
	for st: String in ["cedar_knob", "hollowpine_halt"]:
		s.debug.repair_all(st, true)
	for id: String in ["charcoal_kiln", "sap_camp"]:
		s.sites.sites_open[id] = true
	s.jobs.spots_changed.emit()
	await _go(s, s.regions.spot("charcoal_kiln") + Vector2(0, 3))
	await _shot("kiln_mended")
	await _go(s, s.sites.site_door("cedar_knob") + Vector2(0, 3))
	await _shot("cedar_knob_mended")
	s.regions.boil_day = s.clock.absolute_day()
	s.jobs.spots_changed.emit()
	await _go(s, s.regions.spot("sap_camp") + Vector2(0, 4))
	await _shot("sap_camp_boiling")
	await _go(s, s.sites.site_door("hollowpine_halt") + Vector2(0, 3))
	await _shot("halt_mended")
	await _go(s, s.jobs.spot_pos("rail_gate") + Vector2(-3, 1))
	await _shot("rail_gate")
	await _go(s, s.jobs.spot_pos("station_road_gate") + Vector2(-3, 1))
	await _shot("station_road_gate")
	# The Star Tarn by day, then a clear night.
	await _go(s, s.regions.spot("star_tarn") + Vector2(0, 3))
	await _shot("star_tarn_day")
	for d in range(1, 29):
		if not s.creatures.is_full_moon_day(d):
			s.clock.day = d
			break
	s.debug.set_time(23 * 60)
	s.debug.force_weather("clear")
	await _go(s, s.regions.spot("star_tarn") + Vector2(0, 3))
	await _shot("star_tarn_night")
	# Inside.
	s.debug.set_time(11 * 60)
	s.enter_building("hollowpine_halt")
	await _shot("halt_inside")
	s.leave_building()
	s.enter_building("cedar_knob")
	await _shot("cedar_knob_inside")
	quit(0)
