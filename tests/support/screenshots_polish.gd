extends SceneTree
## The Polish Pass (M2 piece 8): the Chief's first words, the gate's arch,
## loose stones, the nights, a low bar, and trail travel with "more". Not part
## of the automated tests.
## Run: godot --path . -s tests/support/screenshots_polish.gd

var main: Node


## Trail travel with nine places joined, for its picture.
class ManyPlaces extends TrailTravel:
	func travel_options() -> Array:
		var out := []
		for i in 13:
			out.append({"id": "ranger_station" if i == 12 else "old_cabin", "label": "Walk the trail to place %d (1 h 20 min)" % i, "minutes": 30 + i})
		return out


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _shot(name: String, wait: float = 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	root.get_texture().get_image().save_png("user://screenshots/pol_%s.png" % name)


func _night(s: GameSession, w: String, name: String) -> void:
	s.debug.force_weather(w)
	main.overnight.open_night("sleep")
	main.overnight._dark = true   # no night passes, for the picture
	await _shot(name, 1.6)
	main.overnight.visible = false


func _run() -> void:
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://screenshots/save_pol.json"
	s.new_game(4242)
	main._begin()
	s.first.greet()
	await _shot("1_chief", 1.0)
	main.dialog.back()
	await _shot("2_first_job", 1.0)
	s.debug.sites_open_start(4242)
	main._begin()
	main.dialog.drop()
	s.first.park_name = "Pine Hollow"
	main.world_view.refresh_park_sign()
	s.debug.set_time(10 * 60)
	s.place.travel({"map": Place.PARK, "pos": s.visit.gate_front()}, "test")
	await _shot("3_arch", 1.5)
	s.debug.set_time(22 * 60)
	s.needs.set_values(s.needs.max_energy() * 0.3, s.needs.max_warmth())
	s.needs.add_energy(-s.needs.max_energy() * 0.22)
	await _shot("4_arch_night_low_bar")
	s.needs.refill()
	s.debug.set_time(10 * 60)
	s.place.travel({"map": Place.PARK, "pos": s.visit.gate_front() + Vector2(40, 0)}, "test")
	await _shot("5_stones", 1.5)
	await _night(s, "clear", "6_night_clear")
	await _night(s, "rain", "7_night_rain")
	await _night(s, "snow", "8_night_snow")
	s.debug.force_weather("clear")
	main.overnight.open_night("sleep")
	main.overnight._dark = true
	await _shot("9_dawn", 3.3)
	main.overnight.visible = false
	s.people._family_letter("Dear Annie,\n\nThe garden here is doing its best.")
	s.park.office.read_home_letter()
	await _shot("10_letter")
	main.dialog.drop()
	main.book_screen.open("letters")
	await _shot("11_log")
	main.book_screen.close()
	s.travel = ManyPlaces.new(s)
	main.map_screen.open(true)
	await _shot("12_travel")
	for b: Node in main.map_screen.travel_box.get_children():
		if b is Button and str(b.get_meta("place", "x")) == "":
			(b as Button).pressed.emit()
			break
	await _shot("13_travel_more")
	quit(0)
