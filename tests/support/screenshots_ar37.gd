extends SceneTree
## Art Request 37 in the game, for the build email. Saved to
## user://screenshots/s37_*. No spoilers. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_ar37.gd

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
	var path := "user://screenshots/s37_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _clear() -> void:
	main.dialog.visible = false
	main.choice_screen.visible = false
	s.pending_confirm = ""


func _run() -> void:
	for i in 5:
		await process_frame
	main.title_screen.visible = false
	s = main.session
	s.save_path = "user://screenshots/save_ar37.json"
	s.debug.sites_open_start(7272)
	s.set_ranger_name("Robin")
	s.wellbeing.new_game("job")
	main._begin()
	s.pet.offered = true
	s.park.office.letters.clear()
	_clear()
	s.town_open = true
	s.talking.welcome.welcomed = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.weather.today.assign(["clear", "clear", "clear"])
	while s.clock.weekday() != 4:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.debug.set_time(10 * 60)
	s.visit.enter_town()
	s.town.place_everyone()
	# 1. The post office: Dot behind the counter, parcels waiting, the new furniture.
	s.jobs.add("lyle_bunting", "board")
	s.talking.give_card("kettle_pond")
	s.visit.enter_town_room("town_hall")
	s.town.place_everyone()
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(4.5, 6.5)})
	s.place.turn(GameSession.FACING_UP)
	await _shot("1_post_office")
	_clear()
	s.visit.leave_town_room()
	# 2. The town board with notes pinned, and the post box and cubby.
	s.favors.auto_take = false
	for i in 3:
		s.favors._stock_board(1)
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.places["notice_board"]) + Vector2(0.5, 2.5)})
	s.place.turn(GameSession.FACING_UP)
	await _shot("2_town_board")
	var b := s.town.building("town_hall")
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(b["front"][0], b["front"][1]) + Vector2(0.5, 2.5)})
	await _shot("3_post_box_and_cubby")
	# 4. Signs over heads, and a wave.
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.places["square_green"]) + Vector2(0.5, 1.5)})
	main.ranger.wave(3.0)
	await _shot("4_signs_and_wave")
	# 5. A Spend time picture.
	s.town.friendship["wren"] = 300
	s.debug.set_time(18 * 60 + 30)
	s.town.place_everyone()
	s.talking.answer_talk("wren", "spend")
	await _shot("5_spend_time_wren")
	_clear()
	s.talking.scene = {}
	# 6. The Humdrum Hour.
	s.debug.set_time(19 * 60 + 10)
	s.hands.use_radio()
	await _shot("6_the_hour")
	_clear()
	# 7. The Who's Who.
	s.talking.welcome.whos_who = true
	main.social_screen.visible = true
	main.social_screen.page = "whos_who"
	main.social_screen.refresh()
	await _shot("7_whos_who")
	main.social_screen.visible = false
	quit(0)
