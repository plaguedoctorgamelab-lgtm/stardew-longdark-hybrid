extends SceneTree
## Lab probe for tracker #141/#143 (a townsperson's favor sign, but the favor
## is never asked): loads a report's save, walks up to someone in town and
## talks the way a player would (X on each line, the highlighted choice on
## each row), printing every line and row. Not part of the automated tests.
## Run: godot --headless --path . -s tests/support/probe_favor_talk.gd -- <report> <person> <room> <hh>

var main: Node
var s: GameSession


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var report := args[0] if args.size() > 0 else "143"
	var person := args[1] if args.size() > 1 else "hester"
	var room := args[2] if args.size() > 2 else "quill_cobweb"
	var hour := float(args[3]) if args.size() > 3 else 15.0
	await _frames(5)
	s = main.session
	s.save_path = "user://probe_favor.json"
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tracker_data/reports/%s.json" % report))
	s.set_ranger_name("Robin")
	main._begin()
	main.dialog.visible = false
	s.from_dict(rep["save"])
	s.debug.set_time(int(hour * 60))
	print("plans: ", s.ledger.plans, "  ask: ", s.favors.ask_offer(person))
	s.note_read.connect(func(t: String) -> void: print("NOTE ", t.left(300)))
	print("sign_of: ", s.talking.sign_of(person), "  ask_offer: '", s.favors.ask_offer(person))
	s.choice_requested.connect(func(k: String, t: String, o: Array) -> void: print("ROW  ", k, " | ", t, " | ", o))
	s.townsperson_spoke.connect(func(t: Dictionary) -> void: print("SAYS ", t.get("text", "")))
	s.confirm_requested.connect(func(k: String, t: String) -> void: print("CONFIRM ", k, " | ", t))
	s.message.connect(func(t: String) -> void: print("MSG  ", t))
	for pass_n in 2:
		print("\n=== talk ", pass_n + 1)
		if room != "":
			s.visit.enter_town()
			s.visit.enter_town_room(room)
		else:
			s.visit.enter_town()
		await _frames(5)
		s.talking._talk_to(person)
		await _frames(5)
		var guard := 0
		while main.menu_open() and guard < 30:
			guard += 1
			if main.dialog.visible:
				main.dialog.answer(true)
				main.dialog.answer(true)
			elif main.choice_screen.visible:
				var ids: Array = main.choice_screen._ids
				var pick := ""
				for o: Dictionary in main.choice_screen._options if "_options" in main.choice_screen else []:
					if bool(o.get("default", false)):
						pick = str(o["id"])
				if pick == "" and not ids.is_empty():
					pick = str(ids[0])
				if pick == "ask" or pick == "bye":
					print("PICK (ending) ", pick)
					main.choice_screen._pick("bye" if ids.has("bye") else "")
					if main.choice_screen.visible:
						main.choice_screen.close()
				else:
					print("PICK ", pick)
					main.choice_screen._pick(pick)
			await _frames(3)
		print("jobs now: ", s.jobs.order.filter(func(k: String) -> bool: return s.jobs.is_active(k)))
		print("sign_of after: ", s.talking.sign_of(person))
		print("plans ", s.ledger.plans, " min ", s.clock.minute, " inside ", s.place.town_room(), " room? ", s.place.in_town_room())
		print("meet_now ", s.ledger.meet_now("hester_delivery"), " open_favor_of ", s.favors.open_favor_of(person), " action ", s.convo.favor_action(person))
	quit(0)
