extends SceneTree
## Hester and Books screenshots: Quill & Cobweb on Main Street by day and
## night, the shop inside with Hester, her shelves, a chat, the flat, the
## Historical Society, a research folder in the Log and the Who's Who map.
## Saved to user://screenshots/s_hb_*. No spoilers.
## Run: godot --path . -s tests/support/screenshots_hb.gd

var main: Node


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_hb_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _hide_all() -> void:
	main.dialog.visible = false
	main.choice_screen.visible = false
	main.shop_sheet.visible = false
	main.book_screen.visible = false
	main.social_screen.visible = false


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_hb.json"
	s.set_ranger_name("Eve")
	main._begin()
	_hide_all()
	s.town_open = true
	s.talking.welcome.welcomed = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.clock.minute = 700
	s.visit.enter_town()
	var b := s.town.building("quill_cobweb")
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(float(b["front"][0]) + 2.5, float(b["front"][1]) + 1.5)})
	s.town.place_everyone()
	main.show_place()
	_hide_all()
	await _shot("1_main_street")
	s.clock.minute = 1290
	s.town.place_everyone()
	main.show_place()
	_hide_all()
	await _shot("2_main_street_night")
	# Inside, in the afternoon.
	s.clock.minute = 840
	s.town.place_everyone()
	s.visit.enter_town_room("quill_cobweb")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(6.5, 6.6)})
	main.show_place()
	_hide_all()
	await _shot("3_shop")
	s.park.money.wallet = 300
	main.shop_sheet.open("quill_cobweb")
	await _shot("4_shelves")
	_hide_all()
	s.pastimes.finished_books["the_lantern_house"] = s.clock.absolute_day()
	s.talking._talk_to("hester")
	s.talking.answer_talk("hester", "chat")
	await _shot("5_hester_talks")
	_hide_all()
	# The flat, in the evening.
	s.visit.leave_town_room()
	s.clock.minute = 1200
	s.town.place_everyone()
	s.visit.enter_town_room("hester_flat")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(4.5, 5.5)})
	main.show_place()
	_hide_all()
	await _shot("6_flat")
	s.visit.leave_town_room()
	# The Historical Society.
	s.clock.minute = 700
	s.town.place_everyone()
	s.visit.enter_town_room("library")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(7.5, 7.5)})
	main.show_place()
	_hide_all()
	await _shot("7_society")
	s.archive.folders["f_bandstand"] = s.clock.absolute_day()
	s.archive.folders["f_hiking_club"] = s.clock.absolute_day()
	main.book_screen.open("research")
	await _shot("8_research")
	_hide_all()
	s.talking.welcome.whos_who = true
	main.social_screen.open("whos_who")
	await _shot("9_whos_who")
	quit(0)
