extends SceneTree
## The Town Talk Spec, as it looks: the "!" sign, a favor card, the row,
## Give…, the grocery's clerk, a company favor's card, the How to talk
## page. Saved to user://screenshots/s_ts_*.
## Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_talk_spec.gd

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String) -> void:
	for i in 150:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/s_ts_%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


## Presses through every line in the box, to what follows.
func _read_all() -> void:
	var guard := 0
	while main.dialog.visible and guard < 40:
		guard += 1
		main.dialog.answer(true)
		main.dialog.answer(true)
		for i in 3:
			await process_frame


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_ts.json"
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_147.json"))
	s.from_dict(rep["save"])
	main._begin()
	main.dialog.visible = false
	s.debug.set_time(12 * 60)
	if s.place.in_town():
		s.room_changed()
	else:
		s.visit.enter_town()
	s.town.place_everyone()
	# Gus at 2 hearts has a favor to ask: his "!" on the street.
	s.town.friendship["gus"] = s.tuning.integer("friendship.points_per_heart") * 2
	TestCase.put(s, {"map": Place.TOWN, "pos": (s.town.people["gus"]["pos"] as Vector2) + Vector2(2, 1.2)})
	for i in 30:
		await process_frame
	await _shot("street")
	# Marge, doing her favor (Settle It): its step tops the row.
	TestCase.put(s, {"map": Place.TOWN, "pos": (s.town.people["marge"]["pos"] as Vector2) + Vector2(0, 1.2)})
	s.talking._talk_to("marge")
	await _shot("marge_says")
	await _read_all()
	await _shot("marge_row")
	s.talking.cancel_talk()
	main.choice_screen.visible = false
	# Gus: the favor card.
	TestCase.put(s, {"map": Place.TOWN, "pos": (s.town.people["gus"]["pos"] as Vector2) + Vector2(0, 1.2)})
	s.talking._talk_to("gus")
	await _shot("gus_card")
	await _read_all()
	await _shot("gus_yes_no")
	s.talking.cancel_talk()
	main.choice_screen.visible = false
	main.dialog.visible = false
	# Give…: "Never mind" first and highlighted.
	s.backpack.add("berries", 2)
	TestCase.put(s, {"map": Place.TOWN, "pos": (s.town.people["rosa"]["pos"] as Vector2) + Vector2(0, 1.2)})
	s.convo.begin("rosa")
	s.talking.answer_row("rosa", "give")
	await _shot("give")
	s.talking.cancel_talk()
	main.choice_screen.visible = false
	main.dialog.visible = false
	# A company favor's card names its time and place.
	s.town.friendship["teo"] = s.tuning.integer("friendship.points_per_heart") * 4
	TestCase.put(s, {"map": Place.TOWN, "pos": (s.town.people["teo"]["pos"] as Vector2) + Vector2(0, 1.2)})
	s.convo.begin("teo")
	s.talking.favor_offer = "teo_first_listener"
	s.talking.offer_favor()
	await _shot("teo_card")
	s.talking.cancel_talk()
	main.choice_screen.visible = false
	main.dialog.visible = false
	# The grocery's own clerk, back behind her counter.
	s.debug.set_time(10 * 60)
	s.visit.enter_town_room("grocery")
	for i in 30:
		await process_frame
	s.talking._talk_to(Shops.GROCER)
	await _shot("grocer")
	main.choice_screen.visible = false
	s.visit.leave_town_room()
	main.social_screen.page = "howto"
	main.social_screen.visible = true
	main.social_screen.refresh()
	await _shot("howto")
	quit(0)
