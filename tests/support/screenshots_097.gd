extends SceneTree
## 0.9.7, patrons and oddballs: parties of Mark's patrons at the gate, an
## oddball, and the Log's badges page with "Seen in the park". Saved to
## user://screenshots/s097_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_097.gd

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
	var path := "user://screenshots/s097_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_097.json"
	s.debug.sites_open_start(4242)
	s.set_ranger_name("Robin")
	main._begin()
	s.crafting.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	main.dialog.visible = false
	s.clock.season = 1
	s.debug.set_time(11 * 60)
	s.leave_building()
	TestCase.put(s, s.door_front("ranger_station") + Vector2(8, 3))
	# Parties at the gate, standing about.
	var at := s.place.park_pos()
	var offs := [Vector2(-6, 2), Vector2(-1, 3), Vector2(4, 2), Vector2(9, 3), Vector2(2, -1)]
	var k := 0
	for kind: String in ["family", "scout_troop", "tour_group", "day_hiker", "oddball"]:
		var p := s.park.visitors.spawn(kind, 4 if kind != "oddball" and kind != "day_hiker" else 1)
		if p.is_empty():
			continue
		p["pos"] = at + offs[k]
		p["state"] = "rest"
		p["path"] = PackedVector2Array()
		k += 1
	main.show_place()
	main.world_view.park_view.refresh()
	await _shot("1_patrons")
	# The Log's badges page, some oddballs seen.
	for o: String in ["banana", "wizard", "mime"]:
		s.park.office.oddballs_seen[o] = 1
	main.book_screen.open("badges")
	for i in 4:
		await process_frame
	main.book_screen._full.scroll_vertical = 100000
	await _shot("2_seen_in_the_park")
	quit(0)
