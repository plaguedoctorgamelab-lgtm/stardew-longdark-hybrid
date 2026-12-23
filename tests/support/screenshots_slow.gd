extends SceneTree
## Talking and Favors stage 4, slow time, for the build email. Saved to
## user://screenshots/sst_*. No spoilers. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_slow.gd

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
	var path := "user://screenshots/sst_%s.png" % name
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
	s.save_path = "user://screenshots/save_slow.json"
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
	s.town.friendship["teo"] = 500
	s.weather.today.assign(["clear", "clear", "clear"])
	while s.clock.weekday() != 4:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.debug.set_time(21 * 60)
	s.visit.enter_town()
	s.town.place_everyone()
	# 1. Spend time with Teo on the footbridge, late.
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.places["creek_bridge"]) + Vector2(0.5, 1.5)})
	s.talking.answer_talk("teo", "spend")
	await _shot("1_spend_time")
	_clear()
	s.answer_choice("spend:teo", "share")
	await _shot("2_a_beat_deeper")
	_clear()
	s.answer_choice("spend:teo", "share")
	await _shot("3_how_it_ends")
	_clear()
	# 4. Inviting Wren.
	s.town.friendship["wren"] = 300
	s.talking.answer_talk("wren", "invite")
	await _shot("4_invite")
	_clear()
	# 5. A postcard pinned in Sol's house.
	s.talking._deliver("rosa", "pc_kettle_pond")
	s.talking._deliver("rosa", "pc_outlook")
	s.debug.set_time(11 * 60)
	s.town.place_everyone()
	s.visit.enter_town_room("casa_luna")
	TestCase.put(s, {"map": s.place.map_id(), "pos": Vector2(6.5, 6.5)})
	s.place.turn(GameSession.FACING_UP)
	await _shot("5_postcards_pinned")
	s.visit.leave_town_room()
	# 6. The Humdrum Hour, Friday evening.
	s.debug.set_time(19 * 60 + 15)
	s.hands.use_radio()
	await _shot("6_the_hour")
	quit(0)
