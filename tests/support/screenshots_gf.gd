extends SceneTree
## Gate Campground and More Food screenshots: the corner before the kit, the
## campground in the afternoon and at night, sitting at its fire, the
## station pantry, the grocery, the Percolator Cafe & Bakery, Casa Luna and
## a campfire's recipes. Saved to user://screenshots/s_gf_*.
## Run: godot --path . -s tests/support/screenshots_gf.gd

var main: Node


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_gf_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _hide_all() -> void:
	main.dialog.visible = false
	main.choice_screen.visible = false
	main.shop_sheet.visible = false
	main.make_sheet.visible = false
	if main.get("inventory_screen") != null:
		main.inventory_screen.visible = false


func _outside(s: GameSession, at: Vector2, minute: int) -> void:
	if s.place.in_town():
		s.visit.leave_town()
	if s.place.in_building():
		TestCase.put(s, {"map": Place.PARK})
		s.room_changed()
	s.clock.minute = minute
	s.park.visitors.sim_minute = float(minute)
	TestCase.put(s, at)
	main.show_place()
	s.park.changed.emit()
	_hide_all()


func _camper(s: GameSession, kind: String, size: int) -> void:
	var p := s.park.visitors.spawn(kind, size, GateCamp.PAD, 1)
	s.gate_camp.pitch(p)
	p["state"] = "camp"
	p["legs"] = []
	p["pos"] = s.gate_camp.fire_pos()


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_gf.json"
	s.set_ranger_name("Eve")
	main._begin()
	_hide_all()
	s.clock.season = 1
	s.weather.today.assign(["clear", "clear", "clear"])
	if s.park.week.is_empty():
		s.park._reset_week()
	if s.crafting.recipes_known.is_empty():
		s.crafting._reset_recipes()
	s.home.apply()
	if s.wellbeing.today.is_empty():
		s.wellbeing.today = s.wellbeing._fresh_today()
	var gc := s.gate_camp
	var c := gc.fire_pos()
	# 1. The corner before the kit (after the Chief's first letter is put away).
	for i in 20:
		await process_frame
	_outside(s, c + Vector2(0, 3.0), 660)
	await _shot("1_corner_before")
	# 2. Built, campers in for the afternoon.
	s.park.pads[GateCamp.PAD] = {"state": "built", "done": 9, "clean": 100.0}
	_camper(s, "campers", 2)
	_camper(s, "campers", 3)
	_camper(s, "scout_troop", 4)
	gc.wood = 14
	_outside(s, c + Vector2(0, 3.0), 990)
	await _shot("2_campground_afternoon")
	# 3. Evening at the fire.
	_outside(s, c + Vector2(0.5, 3.0), 1265)
	await _shot("3_campground_night")
	# 4. Sitting at the fire.
	TestCase.put(s, c + Vector2(0, 1.2))
	s.pastimes.begin("sit_gate_fire", 60)
	await _shot("4_sitting_at_the_fire")
	s.pastimes.end(false)
	_hide_all()
	# 5. The fire's choices.
	gc.fire_menu()
	await _shot("5_fire_choices")
	_hide_all()
	# 6. The station pantry.
	s.clock.minute = 480
	s.enter_building("ranger_station")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(4.0, 7.6)})
	for it: String in ["ham_cheese_sandwich", "prep_lasagna", "rice", "potato", "onion", "eggs", "flour", "soup_tomato"]:
		s.home.pantry.add(it, 2)
	main.show_place()
	_hide_all()
	await _shot("6_station_pantry")
	s.storage_opened.emit(s.content.text("ui_pantry"), s.home.pantry)
	await _shot("7_pantry_open")
	_hide_all()
	# 8-10. Town.
	TestCase.put(s, {"map": Place.PARK})
	s.town_open = true
	s.talking.welcome.welcomed = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.park.money.wallet = 300
	s.clock.minute = 600
	s.visit.enter_town()
	s.town.place_everyone()
	s.visit.enter_town_room("grocery")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(6.5, 6.6)})
	main.show_place()
	_hide_all()
	await _shot("8_grocery")
	main.shop_sheet.open("grocery")
	await _shot("9_grocery_sheet")
	_hide_all()
	s.visit.leave_town_room()
	s.clock.minute = 420
	s.town.place_everyone()
	s.visit.enter_town_room("percolator")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(6.5, 6.6)})
	main.show_place()
	_hide_all()
	await _shot("10_bakery")
	main.shop_sheet.open("percolator")
	await _shot("11_bakery_sheet")
	_hide_all()
	s.visit.leave_town_room()
	s.clock.minute = 540
	s.clock.day += 1   # Casa Luna is shut on Mondays
	s.town.place_everyone()
	s.visit.enter_town_room("casa_luna")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(7.5, 6.6)})
	main.show_place()
	_hide_all()
	await _shot("12_casa_luna")
	main.shop_sheet.open("casa_luna")
	await _shot("13_casa_sheet")
	_hide_all()
	s.visit.leave_town_room()
	s.visit.leave_town()
	# 14. A campfire's recipes.
	s.debug.teleport("station")
	TestCase.put(s, s.place.park_pos() + Vector2(4, 3))
	s.place.turn(GameSession.FACING_RIGHT)
	s.debug.add_item("bedroll")
	s.debug.add_item("firewood", 2)
	s.camping.make_camp()
	for it: String in ["ramen_packet", "potato", "potato", "onion", "butter", "smores_kit", "turkey_club"]:
		s.backpack.add(it, 1)
	s.clock.minute = 1140
	main.show_place()
	_hide_all()
	main.make_sheet.open("fire")
	await _shot("14_campfire_recipes")
	quit(0)
