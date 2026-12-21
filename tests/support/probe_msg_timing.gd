extends SceneTree
## Lab probe for tracker #138/#142 (messages slow, arriving after the moment):
## plays a day-one run and a town visit the way a player would, frame by
## frame at a fixed 60 fps, and prints a timeline of every message and job
## toast: when the game said it, and when (and where) the player saw it.
## Not part of the automated tests. Run:
##   godot --headless --fixed-fps 60 --path . -s tests/support/probe_msg_timing.gd

var main: Node
var s: GameSession
var t := 0.0                 # real seconds since play began
var held := 0.0              # how long the open box or row has been read
var said: Array = []         # [{t, game, where, kind, text}]
var events: Array = []       # printed timeline lines


func _initialize() -> void:
	create_timer(600.0).timeout.connect(func() -> void: quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func _where() -> String:
	if s.in_town:
		return "town:" + (s.town_inside if s.town_inside != "" else "street")
	return s.location if s.location != "" else "park"


func _game() -> String:
	return s.clock.time_text()


func _log(kind: String, text: String) -> void:
	var line := "%6.1fs  %-8s %-22s %-10s %s" % [t, _game(), _where(), kind, text.replace("\n", " ").substr(0, 90)]
	events.append(line)
	print(line)


func _frames(seconds: float, close_dialogs_after: float = -1.0) -> void:
	var n := int(seconds * 60.0)

	for i in n:
		await process_frame
		t += 1.0 / 60.0
		_watch()
		# A player reading: each dialog box stays up a while, then X.
		if close_dialogs_after >= 0.0 and (main.dialog.visible or main.choice_screen.visible):
			held += 1.0 / 60.0
			if held >= close_dialogs_after:
				held = 0.0
				if main.dialog.visible:
					main._close_dialog(true)
					main._close_dialog(true)
				else:
					# The reply row: take the first answer, as a player would.
					# A goodbye if there is one, else the first answer.
					var ids: Array = main.choice_screen._ids
					var pick := ""
					for id: String in ids:
						if id in ["bye", "leave", "no", "done", "goodbye"]:
							pick = id
					if pick == "" and not ids.is_empty():
						pick = ids[0]
					if pick != "":
						_log("pick", "row %s: %s -> %s" % [main.choice_screen.kind, ids, pick])
						main.choice_screen._pick(pick)
					else:
						main.choice_screen.close()
		else:
			held = 0.0


var _was_menu := false


func _watch() -> void:
	# 0.10.28: both the plate and the toasts show what their feed has up.
	for pair in [["msg", main.hud.feed], ["toast", main.job_note.feed]]:
		var kind: String = pair[0]
		var f: MessageFeed = pair[1]
		if (kind == "msg" and main.hud.talk_up) or (kind == "toast" and main.job_note.talk_up):
			continue
		for e2: Dictionary in f.shown:
			var txt: String = e2["text"]
			for e: Dictionary in said:
				if e["kind"] == ("message" if kind == "msg" else "toast") and e["text"] == txt and not e.has("seen"):
					e["seen"] = t
					var moved: String = " (said in %s)" % e["where"] if e["where"] != _where() else ""
					_log("SEEN " + kind, "+%.1fs%s  %s" % [t - float(e["t"]), moved, txt])
					break
	var m: bool = main.menu_open()
	if m != _was_menu:
		_was_menu = m
		_log("menu", "OPEN (dialog=%s) jobs+world stop" % main.dialog.visible if m else "closed")


func _run() -> void:
	for i in 5:
		await process_frame
	s = main.session
	s.save_path = "user://probe_msg_timing.json"
	s.message.connect(func(text: String) -> void:
		said.append({"t": t, "where": _where(), "kind": "message", "text": text})
		_log("said msg", text))
	s.jobs.toast.connect(func(_i: String, _c: Color, text: String, _snd: String) -> void:
		said.append({"t": t, "where": _where(), "kind": "toast", "text": text})
		_log("said tst", text))
	s.location_changed.connect(func(l: String) -> void: _log("moved", "location -> " + (l if l != "" else "park")))
	s.town_changed.connect(func(_b: bool) -> void: _log("moved", "town -> " + _where()))
	s.set_ranger_name("Robin")
	main._begin()

	_log("STEP", "A: day one opening, reading each box for 3 s")
	await _frames(40.0, 3.0)

	_log("STEP", "B: a quick burst, as when a job step finishes indoors")
	for line in ["Step one done", "Step two done", "Job finished: +25 gold"]:
		s.jobs.toast.emit("mark_tick", Color.WHITE, line, "")
	for line in ["A letter from the Chief is on the station's note board.", "You feel rested.", "The kettle is warm."]:
		s.message.emit(line)
	await _frames(3.0)
	_log("STEP", "   ...the player walks out of the station 3 s later")
	if s.is_indoors():
		s.leave_building()
	await _frames(25.0, 3.0)

	_log("STEP", "C: into town at 2 pm; the mayor's welcome; each box/row read 3 s")
	s.debug.set_time(14 * 60)
	if not s.town_open:
		s.visit.open_town()
	s.visit.enter_town()
	await _frames(1.0)
	var guard := 0
	while main.menu_open() and guard < 120:
		guard += 1
		await _frames(0.5, 3.0)
	await _frames(4.0, 3.0)
	_log("STEP", "D: into the bookshop; chat with Hester, 4 s a box/row")
	s.visit.enter_town_room(Bookshop.PLACE)
	await _frames(1.0)
	s.talking._chat("hester")
	await _frames(1.0)
	guard = 0
	while main.menu_open() and guard < 120:
		guard += 1
		await _frames(0.5, 4.0)
	_log("STEP", "   ...talk over; out of the shop, out of town, into the station")
	await _frames(1.0)
	s.visit.leave_town_room()
	await _frames(2.0, 3.0)
	s.visit.leave_town()
	await _frames(3.0, 3.0)
	s.enter_building("ranger_station")
	await _frames(30.0, 3.0)

	_log("STEP", "E: seven lines at once (the HUD queue holds four)")
	for i in 7:
		s.message.emit("Burst line %d" % (i + 1))
	await _frames(45.0)

	_log("STEP", "F: standing on Main Street, 5 pm to dusk, 3 real minutes")
	s.leave_building()
	s.visit.enter_town()
	s.debug.set_time(17 * 60)
	await _frames(180.0, 3.0)
	var n_said := 0
	for e: Dictionary in said:
		if float(e["t"]) >= t - 180.0:
			n_said += 1
	_log("STEP", "   F said %d lines in 180 s; the HUD can show about %d (one per 4-14 s)" % [n_said, int(180.0 / 6.0)])

	print("\n=== TIMELINE ===")
	for e in events:
		print(e)
	print("\n=== NEVER SEEN ===")
	for e: Dictionary in said:
		if not e.has("seen"):
			print("%6.1fs %s %s: %s" % [float(e["t"]), e["where"], e["kind"], str(e["text"]).substr(0, 80)])
	var lags: Array = []
	for e: Dictionary in said:
		if e.has("seen"):
			lags.append(float(e["seen"]) - float(e["t"]))
	lags.sort()
	if not lags.is_empty():
		print("\nseen %d of %d; lag median %.1fs, worst %.1fs" % [lags.size(), said.size(), lags[lags.size() / 2], lags[-1]])
	quit(0)
