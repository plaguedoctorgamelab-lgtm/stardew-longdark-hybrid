extends SceneTree
## 0.10.48: the Region Development Spec's phase one, as it looks: the Old Fire
## Road and its gate, the railbed and the trestle's gap, the swamp's new
## edge and the tamaracks, the four Lantern Meadows sites, the Hum Stones
## humming in the rain, and the map with its six regions.
## Saved to user://screenshots/s_regions_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_regions.gd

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
	var path := "user://screenshots/s_regions_%s.png" % name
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
	s.save_path = "user://screenshots/save_regions.json"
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
	# The Old Fire Road: its chained gate, and deadfall north of it.
	var gate: Array = s.world.meta["trail_job_points"]["fire_road_gate"]
	s.jobs.add("rg_fire_road", "given")
	await _go(s, Vector2(float(gate[0]) + 2.5, float(gate[1]) + 3.0))
	await _shot("fire_road_gate")
	var first: Array = s.world.meta["trail_job_points"]["fire_road_first"]
	await _go(s, Vector2(float(first[0][0]) + 3.0, float(first[0][1]) + 3.0))
	await _shot("fire_road_deadfall")
	# The railbed, where the fire road meets it, and at the river.
	await _go(s, Vector2(40, 750))
	await _shot("railbed_west")
	await _go(s, Vector2(852, 748))
	await _shot("railbed_river")
	# Tamarack Woods, the swamp's old east part.
	await _go(s, Vector2(740, 1300))
	await _shot("tamarack_woods")
	# The four sites, found, with their pieces built.
	for id: String in ["picnic_terraces", "trout_pool", "bird_blind", "hum_stones"]:
		s.sites.sites_found[id] = true
	s.jobs.update(true)
	await _go(s, s.regions.spot("trout_pool") + Vector2(0, 2))
	await _shot("trout_pool_found")
	for sp: String in ["terrace_walls", "terrace_tables", "anglers_dock", "bird_blind_hide"]:
		s.jobs.spots_done[sp] = true
	s.jobs.spots_changed.emit()
	for id: String in ["picnic_terraces", "trout_pool", "bird_blind"]:
		s.debug.open_site(id)
	await _go(s, s.regions.spot("picnic_terraces") + Vector2(0, 2))
	await _shot("picnic_terraces")
	await _go(s, s.regions.spot("trout_pool") + Vector2(0, 2))
	await _shot("trout_pool")
	await _go(s, s.regions.spot("bird_blind") + Vector2(0, 2))
	await _shot("bird_blind")
	# The Hum Stones: by day, then humming on a rainy night.
	await _go(s, s.regions.spot("hum_stones") + Vector2(0, 2))
	await _shot("hum_stones_day")
	s.debug.set_time(23 * 60)
	s.debug.force_weather("rain")
	s.regions.changed.emit()
	await _go(s, s.regions.spot("hum_stones") + Vector2(0, 2))
	await _shot("hum_stones_night")
	s.debug.set_time(11 * 60)
	s.debug.force_weather("clear")
	# The vehicle choice and the notice post.
	await _go(s, s.regions.notice_pos("hum_stones") + Vector2(0, 1))
	s.regions.interact(s.place.park_pos(), 1.2)
	await _shot("notice")
	main.dialog.visible = false
	# The map, all of it, with its six regions.
	s.map.reveal_all()
	for id: String in ["picnic_terraces", "trout_pool", "bird_blind", "hum_stones"]:
		s.map.mark_landmark(id)
	await _go(s, s.door_front("ranger_station"))
	main.map_screen.open()
	await _shot("map")
	quit(0)
