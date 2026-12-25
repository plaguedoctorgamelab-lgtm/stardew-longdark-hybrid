extends SceneTree
## 0.11.73: Mark's own reports of 25 Dec opened again, each at the spot he
## sent it from. Not part of the automated tests.
## Run: godot --path . -s tests/support/screenshots_01073.gd

var main: Node


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: quit(2))
	_run()


func _shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://screenshots/mk_%s.png" % name)


func _open(n: int) -> void:
	var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/%d.json" % n))
	main.session.from_dict(r["save"])
	main._begin()
	main.session.save_path = "user://screenshots/save_mk.json"


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	_open(218)
	await _shot("218_gate", 1.5)
	for p: Dictionary in s.park.visitors.parties:
		if p["kind"] == "family" and s.park.visitors.doing(p) == "picnic":
			p["pos"] = Vector2(s.park.visitors.picnic_node("gate")) + Vector2(0.5, 0.5)
	TestCase.put(s, {"map": Place.PARK, "pos": Vector2(25.5, 1442.5)})
	await _shot("218_tables", 1.0)
	_open(222)
	await _shot("222_early", 1.5)
	for p: Dictionary in s.park.visitors.parties:
		if s.park.visitors.doing(p) == "wake":
			p["wait"] = 20.0
	await _shot("222_up", 1.0)
	_open(216)
	await _shot("216_closed", 1.5)
	_open(225)
	main.social_screen.open()
	main.social_screen._choose(s.town.who("bookseller"))
	await _shot("225_hester", 1.0)
	_open(217)
	s.first.skip_night()
	s.camping.camp = {"bed": s.place.park_tile() + Vector2i(1, 0), "fire": s.place.park_tile() + Vector2i(2, 0)}
	for w: String in ["clear", "rain", "snow"]:
		s.debug.force_weather(w)
		s.camping.camp = {"bed": s.place.park_tile() + Vector2i(1, 0), "fire": s.place.park_tile() + Vector2i(2, 0)}
		s.rest.turn_in("camp_sleep")
		main.overnight.advance(1.6)
		await _shot("217_" + w, 0.1)
		main.overnight.finish()
	quit(0)
