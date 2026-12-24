extends SceneTree
## Lab probe for tracker #142 (passed out in town, then the game crashed):
## stands on Main Street (or in a town room) past the end of the day, lets
## the ranger collapse the usual way, then plays on a few seconds, printing
## the state. Not part of the automated tests.
## Run: godot --headless --path . -s tests/support/probe_town_collapse.gd -- [room]

var main: Node


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var room := args[0] if args.size() > 0 else ""
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://probe_collapse.json"
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	if not s.town_open:
		s.visit.open_town()
	s.visit.enter_town()
	if room != "":
		s.visit.enter_town_room(room)
	s.debug.set_time(s.tuning.integer("time.day_end_minute") - 2)
	print("before: in_town=", s.place.in_town(), " inside='", s.place.town_room(), "' location='", s.place.building(), "'")
	s.rest.collapsed.connect(func(_t: String) -> void: print("COLLAPSED"))
	if main.choice_screen.visible:
		main.choice_screen.close()
	main.dialog.visible = false
	s.rest.collapse()
	for i in 600:
		await process_frame
		if main.dialog.visible:
			main.dialog.answer(true)
		if s.place.building() != "" and i % 60 == 0:
			print("after: in_town=", s.place.in_town(), " inside='", s.place.town_room(), "' location='", s.place.building(), "' clock ", s.clock.time_text())
	# Walk about: out of the station.
	s.leave_building()
	for i in 120:
		await process_frame
	print("walked out: in_town=", s.place.in_town(), " inside='", s.place.town_room(), "' location='", s.place.building(), "' outdoor ", s.place.park_pos(), " town_pos ", s.place.street_pos())
	quit(0)
