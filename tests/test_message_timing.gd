extends RefCounted
## 0.10.28: tracker #138 and #142, messages slow and arriving after the
## moment. The message plate and the job toasts share one feed: in order,
## prompt, held under a talk, and let go rather than shown late elsewhere.

const STEP := 1.0 / 60.0


## Plays the feed the way the HUD does: each line pushed then shown at once
## if there's room, then frames at 60 a second. Returns {text: seconds when first shown}.
func _play(f: MessageFeed, lines: Array, seconds: float, place: String = "park") -> Dictionary:
	var seen := {}
	var t := 0.0
	for l: String in lines:
		f.push(l, place, 0, 6.0)
		f.update(0.0, false, place, 0)
	for e: Dictionary in f.shown:
		seen[e["text"]] = 0.0
	while t < seconds:
		t += STEP
		f.update(STEP, false, place, 0)
		for e: Dictionary in f.shown:
			if not seen.has(e["text"]):
				seen[e["text"]] = t
	return seen


func _order(seen: Dictionary) -> Array:
	var keys := seen.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return float(seen[a]) < float(seen[b]) or (float(seen[a]) == float(seen[b]) and a < b))
	return keys


## The probe's burst: seven lines at once used to show line 7 first, lose
## lines 1 and 6, and bring line 5 up 16 s late.
func test_burst_keeps_order_and_is_prompt(t: TestCase) -> void:
	var f := MessageFeed.new()
	var lines := []
	for i in 7:
		lines.append("Line %d" % (i + 1))
	var seen := _play(f, lines, 30.0)
	t.equal(seen.size(), 7, "all seven shown")
	t.equal(_order(seen), lines, "in the order they were said")
	t.check(float(seen.get("Line 7", 99.0)) <= 6.0, "the last up within 6 s (%.1f)" % float(seen.get("Line 7", 99.0)))
	t.equal(f.shown.size() + f.waiting.size(), 0, "and all gone by 30 s")


## Up to three at once: a step, a reward and a letter all show together.
func test_three_at_once(t: TestCase) -> void:
	var f := MessageFeed.new()
	var seen := _play(f, ["A", "B", "C"], 0.1)
	t.equal(seen.size(), 3, "three lines up at once")
	t.check(float(seen["C"]) == 0.0, "the third shows at once")


## Far too many: the oldest waiting go, the newest are kept, order holds.
func test_too_many_drops_oldest_waiting(t: TestCase) -> void:
	var f := MessageFeed.new()
	var lines := []
	for i in 12:
		lines.append("L%02d" % i)
	var seen := _play(f, lines, 40.0)
	t.check(seen.has("L11"), "the newest line is shown")
	t.check(not seen.has("L03"), "an old waiting one was let go")
	var order := _order(seen)
	var sorted := order.duplicate()
	sorted.sort()
	t.equal(order, sorted, "never out of order")
	var dropped := f.history.filter(func(h: Dictionary) -> bool: return str(h["outcome"]) == "dropped: too many")
	t.check(not dropped.is_empty(), "and the log says so")


## Said in the station, still waiting when the ranger walks out: let go,
## not shown outside (#142: the Chief's letter line showed in town).
func test_waiting_line_let_go_after_moving_on(t: TestCase) -> void:
	var f := MessageFeed.new()
	for l: String in ["One", "Two", "Three", "Letter on the note board"]:
		f.push(l, "ranger_station", 0, 6.0)
		f.update(0.0, false, "ranger_station", 0)
	t.equal(f.waiting.size(), 1, "the fourth waits")
	f.update(STEP, false, "park", 0)
	t.equal(f.waiting.size(), 0, "outside, it's let go")
	t.equal(f.shown.size(), 3, "the lines already up stay to be read")
	t.equal(str(f.history[-1]["outcome"]), "dropped: moved on", "the log says why")


## A line waiting long in game time is let go too.
func test_stale_line_let_go(t: TestCase) -> void:
	var f := MessageFeed.new()
	f.most_shown = 1
	f.push("Now", "park", 0, 30.0)
	f.update(0.0, false, "park", 0)
	f.push("Later", "park", 0, 6.0)
	f.update(STEP, false, "park", 25)
	t.equal(f.waiting.size(), 0, "25 game minutes on, the waiting line goes")


## Under a talk nothing counts down and nothing new comes up; after, in order.
func test_held_under_a_talk(t: TestCase) -> void:
	var f := MessageFeed.new()
	f.push("Before", "town:quill_cobweb", 0, 5.0)
	f.update(0.0, false, "town:quill_cobweb", 0)
	for i in 600:
		f.update(STEP, true, "town:quill_cobweb", 0)
	t.equal(f.shown.size(), 1, "a line up before the talk is still there after 10 s of talk")
	f.push("Step done", "town:quill_cobweb", 0, 5.0)
	f.update(0.0, true, "town:quill_cobweb", 0)
	t.equal(f.shown.size(), 1, "a line said in the talk waits")
	f.update(STEP, false, "town:quill_cobweb", 0)
	t.equal(f.shown.size(), 2, "and shows the moment the talk ends")


## The HUD: three lines show together on the plate; a talk hides the plate
## and keeps its lines.
func test_hud_plate(t: TestCase) -> void:
	var s := TestCase.new_session()
	var hud := Hud.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	hud.setup(s, KitStyle.theme())
	s.message.emit("First line")
	s.message.emit("Second line")
	s.message.emit("Third line")
	t.equal(hud.message_label.text, "First line\nSecond line\nThird line", "all three on the plate at once")
	t.check(hud._msg_plate.visible, "the plate shows")
	hud.talk_up = true
	hud._update_messages(STEP)
	t.check(not hud._msg_plate.visible, "under a talk the plate steps aside")
	hud.talk_up = false
	hud._update_messages(STEP)
	t.check(hud._msg_plate.visible, "and comes back after with its lines")
	t.check(s.message_log.size() >= 3, "the session keeps a log for F9")
	hud.queue_free()


## A new place is checked against the jobs at once.
func test_new_place_checks_jobs(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.jobs.update(true)
	t.check(not s.jobs._dirty, "jobs up to date")
	s.enter_building("ranger_station")
	s.leave_building()
	t.check(s.jobs._dirty, "leaving a building asks for a check")
	s.jobs.update(true)
	s.visit.open_town()
	s.visit.enter_town()
	s.jobs.update(true)
	s.visit.enter_town_room(Bookshop.PLACE)
	t.check(s.jobs._dirty, "into a shop asks for a check")


## Where a line belongs.
func test_message_place(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.leave_building()
	t.equal(s.message_place(), "park", "outdoors")
	s.visit.open_town()
	s.visit.enter_town()
	t.equal(s.message_place(), "town:street", "on the street")
	s.visit.enter_town_room(Bookshop.PLACE)
	t.equal(s.message_place(), "town:" + Bookshop.PLACE, "in the bookshop")


## The plate: a line up a while before a talk was read and goes; one that
## only just came up returns after the talk.
func test_plate_read_before_talk(t: TestCase) -> void:
	var f := MessageFeed.new()
	f.read_seconds = 1.0
	f.push("Read already", "park", 0, 8.0)
	f.update(0.0, false, "park", 0)
	for i in 90:
		f.update(STEP, false, "park", 0)
	f.push("Just said", "park", 0, 8.0)
	f.update(0.0, false, "park", 0)
	f.update(STEP, true, "park", 0)
	t.equal(f.shown.size(), 1, "the line up 1.5 s counts as read")
	t.equal(str(f.shown[0]["text"]), "Just said", "the new one waits for after the talk")
