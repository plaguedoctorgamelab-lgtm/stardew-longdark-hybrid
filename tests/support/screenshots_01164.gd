extends SceneTree
## 0.11.64: Mark's region rules (docs/Park in Spring Spec.md, part 5a), as they
## look: the map with one region open and with two, the places seen from the
## Outlook, the fallen tree and the high water. Saved to
## user://screenshots/s_01164_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_01164.gd

var main: Node


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_01164_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _go(s: GameSession, at: Vector2) -> void:
	TestCase.put(s, at)
	main.world_view.reset_chunks()
	for i in 20:
		await process_frame


func _map(zoom: int, at: Vector2, name: String) -> void:
	main.map_screen.zoom_index = zoom
	main.map_screen.open_at(at)
	await _shot(name)
	main.map_screen.close()


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_01164.json"
	s.set_ranger_name("Robin")
	TestCase.old_opening(s)
	s.jobs.auto_take = true
	main._begin()
	main.dialog.visible = false
	s.visit.leave_town()
	s.debug.set_time(11 * 60)
	s.debug.force_weather("clear")
	await _go(s, s.jobs.spot_pos("line_tree") + Vector2(0, 2.0))
	await _shot("fallen_tree")
	await _go(s, s.jobs.spot_pos("high_water") + Vector2(-2.0, 2.0))
	await _shot("high_water")
	await _go(s, s.sites.site_door("outlook") + Vector2(0, 1))
	s.map.reveal_circle(Vector2(27, 1214), 40)
	s.map.reveal_circle(s.place.park_pos(), 90)
	for j: String in ["open_outlook", "open_cabin", "open_picnic_terraces"]:
		if not s.jobs.known.has(j):
			s.jobs.add(j, "given")
		s.jobs.debug_finish(j)
	while not s.jobs.take_card_to_show().is_empty():
		pass
	await _map(0, Vector2(700, 1000), "map_far")
	await _map(2, Vector2(270, 1330), "map_near")
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.refresh_spots()
	await _map(0, Vector2(700, 1000), "map_two")
	quit(0)
