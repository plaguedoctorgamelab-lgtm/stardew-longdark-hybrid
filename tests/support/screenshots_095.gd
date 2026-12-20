extends SceneTree
## 0.9.5 and 0.9.6: Dot's grocery on Main Street, inside it with Dot behind
## the counter, the wood shop on the town hall's street, the big summer
## campground (summer and closed for winter), and the Pack sheet with the
## expedition pack. Saved to user://screenshots/s095_*.
## Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_095.gd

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
	var path := "user://screenshots/s095_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_095.json"
	s.debug.sites_open_start(4242)
	s.set_ranger_name("Robin")
	main._begin()
	s.crafting.recipes_new.clear()
	s.pet.choose("dog")
	s.pet.offered = true
	main.dialog.visible = false
	s.clock.season = 1
	s.clock.day = 3
	s.debug.set_time(11 * 60)
	# Town: the grocery on Main Street.
	s.visit.enter_town()
	s.town_pos = Vector2(81.5, 30.5)
	s.facing = GameSession.FACING_UP
	main._on_location_changed(s.location)
	await _shot("1_grocery")
	# Inside, Dot at the counter.
	s.visit.enter_town_room("grocery")
	main._on_location_changed(s.location)
	await _shot("2_inside")
	s.visit.leave_town_room()
	# The wood shop on the town hall's street.
	s.town_pos = Vector2(66.5, 47.5)
	main._on_location_changed(s.location)
	await _shot("3_wood_shop")
	s.visit.leave_town()
	# The big summer campground at the gate.
	s.debug.build("gate_campground_big")
	s.outdoor_pos = s.park.pad_center("gate_campground_big") + Vector2(0, 5)
	main._on_location_changed(s.location)
	main.world_view.park_view.refresh()
	await _shot("4_campground")
	s.clock.season = 3
	s.clock.day = 10
	s.finds._apply_seasons()
	main.world_view.redraw_land()
	main.world_view.park_view.refresh()
	await _shot("5_campground_winter")
	s.clock.season = 1
	s.finds._apply_seasons()
	main.world_view.redraw_land()
	# The Pack sheet with the expedition pack.
	s.crafting.buy_pack("frame")
	s.crafting.buy_pack("expedition")
	s.backpack.add("flour", 4)
	s.backpack.add("eggs", 6)
	s.backpack.add("pancakes", 2)
	main.inventory_screen.open(null, "")
	await _shot("6_pack")
	quit(0)
