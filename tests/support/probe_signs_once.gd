extends SceneTree
## Lab probe for tracker #147 (0.10.35): talking to someone with a sign says
## everything at once, and the sign comes down. Not part of the automated tests.
## Run: godot --headless --path . -s tests/support/probe_signs_once.gd -- <report>
func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var s: GameSession = main.session
	s.save_path = "user://probe_signs_once.json"
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	var args := OS.get_cmdline_user_args()
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/%s.json" % (args[0] if args.size() > 0 else "147")))
	s.from_dict(rep["save"])
	s.debug.set_time(12 * 60)
	s.visit.enter_town()
	s.townsperson_spoke.connect(func(t: Dictionary) -> void: print("SAYS ", str(t.get("text", "")).replace("\n\n", " // ")))
	for p: String in ["pip", "gus", "wren", "marge", "nell", "hester", "dot"]:
		print("\n== ", p, " sign=", s.talking.sign_of(p))
		s.talking._talk_to(p)
		await process_frame
		s.talking.cancel_talk()
		print("   after: sign='", s.talking.sign_of(p), "'")
		s.talking._talk_to(p)
		s.talking.cancel_talk()
		print("   again: sign='", s.talking.sign_of(p), "'")
	quit(0)
