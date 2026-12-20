extends SceneTree
## 0.9.3, the split station: the station from outside with its living wing
## and the kiosk moved east, the room inside (both halves), and the room with
## the kitchen and the bigger office. Saved to user://screenshots/s093_*.
## Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_093.gd

var main: Node


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	if main.world_view != null:
		main.world_view.update_chunks(true)
	for i in 8:
		await process_frame
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s093_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_093.json"
	s.debug.sites_open_start(4242)
	main._begin()
	s.crafting.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	main.dialog.visible = false
	s.debug.set_time(11 * 60)
	s.clock.season = 1
	s.clock.day = 5
	s.finds._apply_seasons()
	# Outside: the living wing on the left, the kiosk east of the mailbox.
	s.leave_building()
	s.outdoor_pos = s.door_front("ranger_station") + Vector2(2, 2.5)
	s.facing = GameSession.FACING_UP
	main._on_location_changed(s.location)
	await _shot("1_outside")
	# Inside, both halves.
	s.enter_building("ranger_station", "main")
	s.interior_pos = Vector2(9.5, 7.5)
	main._on_location_changed(s.location)
	await _shot("2_inside")
	# Night: the nightstand's lamp.
	s.debug.set_time(21 * 60)
	main._on_location_changed(s.location)
	await _shot("3_night")
	s.debug.set_time(11 * 60)
	# The kitchen and the bigger office.
	s.park.money.earn(0, "shots", 20000)
	s.backpack.add("planks", 300)
	s.backpack.add("window_glass", 10)
	s.backpack.add("roofing", 20)
	for u: String in ["shipshape", "kitchen", "second_room"]:
		if not s.home.has(u):
			s.home.order(u)
			s.debug.finish_upgrade()
	main._on_location_changed(s.location)
	await _shot("4_upgraded")
	s.leave_building()
	s.outdoor_pos = s.door_front("ranger_station") + Vector2(2, 2.5)
	main._on_location_changed(s.location)
	main.world_view.refresh_buildings()
	await _shot("5_outside_upgraded")
	quit(0)
