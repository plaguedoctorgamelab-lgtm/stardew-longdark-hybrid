extends SceneTree
## 0.11.92: how to join a trail, on the clipboard, the note and the map.
## APPDATA=<empty folder> godot --path . -s tests/support/screenshots_01192.gd


func _initialize() -> void:
	_run.call_deferred()


func _shot(n: String) -> void:
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png("user://screenshots/%s.png" % n)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	main.session.new_game()
	main._begin()
	for i in 20:
		await process_frame
	var s: GameSession = main.session
	main.hud.feed.shown.clear()
	main.hud.feed.waiting.clear()
	s.first.skip_greeting()
	s.visit.leave_town()
	s.regions.opened["hollowpine_woods"] = 0
	s.jobs.spots_done["fire_road_gate"] = true
	s.jobs.spots_done["rail_gate"] = true
	s.jobs.refresh_spots()
	var k := "open_quarry_pool"
	s.jobs.add(k, "given")
	s.map.mark_landmark("quarry_pool")
	s.sites.sites_found["quarry_pool"] = true
	for i in 4:
		s.jobs.spots_done["quarry_fence_%d" % i] = true
	s.jobs.toggle_pin(k)
	TestCase.put(s, Vector2(505.5, 734.5))
	await _shot("join_note")
	for part in ["dig", "clear"]:
		if part == "clear":
			var help: RefCounted = load("res://tests/test_hollowpine_region.gd").new()
			var gap: Dictionary = s.sites.trail_gap("quarry_pool")
			while not gap.is_empty():
				help._dig(s, gap["a"], gap["b"])
				gap = s.sites.trail_gap("quarry_pool")
			var at: Vector2i = s.sites.trail_block("quarry_pool")
			TestCase.put(s, Vector2(at) + Vector2(3.5, 0.5))
			await _shot("join_block_world")
		main.clipboard.open(k)
		for i in 5:
			await process_frame
		for n: Node in main.clipboard.find_children("*", "ScrollContainer", true, false):
			(n as ScrollContainer).scroll_vertical = 9999
		await _shot("join_clipboard_" + part)
		main.clipboard._show_on_map()
		await _shot("join_map_" + part)
		Input.action_press("cancel")
		for i in 3:
			await process_frame
		Input.action_release("cancel")
		if main.map_screen.visible:
			main.map_screen.close()
	quit()
