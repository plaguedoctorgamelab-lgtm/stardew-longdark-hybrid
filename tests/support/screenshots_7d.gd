extends SceneTree
## Phase 7d: Moose & Beaver, for the build email. Saved to
## user://screenshots/s7d_*. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_7d.gd

var main: Node
var s: GameSession


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 10:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s7d_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _run() -> void:
	for i in 5:
		await process_frame
	main.title_screen.visible = false
	s = main.session
	s.save_path = "user://screenshots/save_7d.json"
	s.debug.sites_open_start(7272)
	s.set_ranger_name("Robin")
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 1)
	main._begin()
	s.pet.offered = true
	s.park.office.letters.clear()
	main.dialog.visible = false
	main.choice_screen.visible = false
	s.pending_confirm = ""
	s.town_open = true
	s.park.money.wallet = 500
	s.weather.today.assign(["clear", "clear", "clear"])
	# Outside, by day and at night.
	s.debug.set_time(12 * 60)
	s.visit.enter_town()
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(80.5, 47.5)})
	s.place.turn(GameSession.FACING_UP)
	await _shot("1_outside_day")
	s.debug.set_time(22 * 60 + 30)
	await _shot("2_outside_night")
	# Inside by day: Lorraine at the counter, Gus and others by the window.
	s.debug.set_time(12 * 60)
	s.visit.enter_town_room("moose_beaver")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(10.5, 5.5)})
	s.place.turn(GameSession.FACING_UP)
	await _shot("3_inside_day")
	main.shop_sheet.open("moose_beaver")
	await _shot("4_menu")
	main.shop_sheet.visible = false
	s.shops.buy("moose_beaver", "here", "poutine")
	await _shot("5_poutine_and_a_gift")
	# Night: Desmond, and the usual.
	s.debug.set_time(23 * 60)
	s.clock.season = 3
	s.structures.changed.emit("moose_beaver")
	s.visit.leave_town_room()
	s.visit.enter_town_room("moose_beaver")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(10.5, 5.5)})
	await _shot("6_inside_winter_night")
	for n in 3:
		s.mb.late_nights[100 + n] = true
	s.mb.late_orders["poutine"] = 3
	s.talking._talk_to(MooseBeaver.NIGHT)
	await _shot("7_the_usual")
	main.choice_screen.visible = false
	s.talking._talk_to(MooseBeaver.DAY)
	await _shot("8_lorraine")
	main.dialog.visible = false
	# The booth at night.
	s.pastimes.begin("sit_while", 60)
	for i in 60:
		await process_frame
	await _shot("9_booth_vignette")
	s.pastimes.active = {}
	main.vignette.visible = false
	# The collector's shelf at the station, with a year's gifts on it.
	for id: String in ["gift_spring_1", "gift_spring_3", "gift_summer_1", "gift_summer_2", "gift_summer_3", "gift_summer_4", "gift_autumn_2", "gift_winter_1", "gift_winter_3"]:
		s.mb.gifts[id] = 1
	s.visit.leave_town_room()
	s.visit.leave_town()
	s.debug.set_time(14 * 60)
	s.enter_building(Home.STATION)
	s.backpack.add("gift_shelf", 1)
	s.backpack.add("mb_mug", 1)
	s.place.turn(GameSession.FACING_UP)
	for it: String in ["gift_shelf", "mb_mug"]:
		var done := false
		for y in range(4, 9):
			for x in range(2, 20):
				if done:
					break
				TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(x + 0.5, y + 0.5)})
				if s.home.place_held(it) == "":
					done = true
					print("placed ", it, " at ", x, ",", y)
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(5.5, 7.5)})
	s.structures.changed.emit("ranger_station")
	main.dialog.visible = false
	await _shot("10_gift_shelf")
	quit(0)
