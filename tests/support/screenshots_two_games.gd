extends SceneTree
## One Game Spec (#189): both sides of the gate and a busy spot in each, by
## day, night, rain and in autumn, with the pet along; the town's sign on
## walking in; the park's map with Humdrum on it. Saved to
## user://screenshots/two_<place>_<when>.png. Not an automated test.
## Run: godot --path . -s tests/support/screenshots_two_games.gd

const WHENS := [["day", 11 * 60, "clear", 0], ["night", 21 * 60 + 30, "clear", 0], ["rain", 14 * 60, "rain", 0], ["autumn", 11 * 60, "clear", 2]]


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: quit(2))
	_run(load("res://scenes/main.tscn").instantiate())


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://screenshots/two_%s.png" % name)


func _run(main: Node) -> void:
	root.add_child(main)
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_two.json"
	s.set_ranger_name("Robin")
	s.new_game()
	TestCase.old_opening(s)
	main._begin()
	s.town_open = true
	s.pet.choose("dog")
	s.pet.along = true
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	# The first time in: the mayor's welcome, then the sign.
	s.visit.enter_town()
	for f in 20:
		await process_frame
	await _shot("first_arrival")
	main.dialog.answer(true)
	for f in 90:
		await process_frame
	await _shot("first_arrival_after")
	s.visit.leave_town()
	for f in 5:
		await process_frame
	s.region_banner.new_game()
	for f in 5:
		await process_frame
	s.visit.enter_town()
	for f in 60:
		await process_frame
	await _shot("sign")
	main.map_screen.open()
	await process_frame
	await _shot("map_town")
	main.map_screen.switch_maps()
	await process_frame
	await _shot("map_park")
	main.map_screen.close()
	var gate := Vector2(s.park.gate_node()) + Vector2(3, 0.5)
	var spots := {"park_gate": gate, "park_station": s.door_front("ranger_station") + Vector2(0, 3),
		"town_gate": {"map": Place.TOWN, "pos": Vector2(84, 31)}, "town_square": {"map": Place.TOWN, "pos": Vector2(35, 33)},
		"town_green": {"map": Place.TOWN, "pos": Vector2(60, 36)}}
	for w: Array in WHENS:
		s.clock.season = int(w[3])
		s.debug.set_time(int(w[1]))
		s.debug.force_weather(str(w[2]))
		for k: String in spots:
			TestCase.put(s, spots[k])
			s.town.place_everyone()
			main.world_view.reset_chunks()
			for f in 24:
				await process_frame
			main.dialog.visible = false
			await _shot("%s_%s" % [k, w[0]])
	quit(0)
