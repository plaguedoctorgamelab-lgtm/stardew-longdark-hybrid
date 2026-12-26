extends RefCounted
## O4a piece a2 (docs/O4 One Conversation Pipeline Spec.md): the half-
## overridden talk rules, each fixed so Town Talk's rule is the only one.
## T2, T13, T23, T27 in docs/M0_problems_found.md, and the doubled "the"
## Mark asked to have fixed in the O4a build (20 Dec).


func _town(s: GameSession) -> void:
	s.town_open = true
	s.talking.welcome.welcomed = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.visit.enter_town()


## T2: a favor's "talk to" step runs through Town Talk's own path. It ticks
## the step and gives what the exchange gives, without Ask about's side
## effects (asks counted toward starting a mystery, Gus holding back).
func test_a_favors_talk_step_is_not_an_ask(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.favors._take_offer({"id": "lyle_weathervane"}, "board")
	var notes: Array[String] = []
	s.message.connect(func(m: String) -> void: notes.append(m))
	var said := s.talking.favor_talk("bev", "weathervane")
	t.check(said != "", "Bev's own exchange: %s" % said)
	s.jobs.update(true)
	t.check(bool(s.jobs.step_checks.check("lyle_weathervane", 0)["done"]), "the step ticks")
	t.check(notes.any(func(m: String) -> bool: return m.contains("1 of")), "and says so on screen: %s" % [notes])
	t.check(not s.talking.has_method("ask"), "Ask about's path is gone")
	t.check(not s.weird.has_method("on_ask") and not "asked_twice" in s.weird, "asks are not counted toward mysteries")
	t.equal(s.talking.favor_talk("bev", "weathervane"), "", "a step already done is not offered again")


## T13: working out a person's list only looks; "my note came down" waits
## until it is told, however many times the list is worked out.
func test_reading_the_list_keeps_the_note_came_down(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.favors.taken_down["bev"] = {"key": "", "day": s.clock.absolute_day(), "season": ""}
	var downs := func() -> Array:
		return s.ledger.talk_list("bev").filter(func(i: Dictionary) -> bool: return str(i.get("key", "")).begins_with("down:"))
	t.equal((downs.call() as Array).size(), 1, "the note line is in Bev's list")
	t.equal((downs.call() as Array).size(), 1, "and still there when the list is worked out again")
	s.ledger.mark_told("bev", (downs.call() as Array)[0])
	t.equal((downs.call() as Array).size(), 0, "told once, it goes")


## T27: one source for who keeps a shop: the places table's keepers. The
## wave's "due at work", the shop's keeper and the postcards all read it.
func test_one_source_for_who_keeps_a_shop(t: TestCase) -> void:
	var s := TestCase.new_session()
	var old := s.content.rows("town_places").filter(func(r: Dictionary) -> bool: return r.has("keeper"))
	t.equal(old.size(), 0, "town_places names no keeper of its own: %s" % [old.map(func(r: Dictionary) -> String: return str(r["id"]))])
	for r: Dictionary in s.content.rows("places"):
		var keepers: Array = r.get("keepers", [])
		if not keepers.is_empty():
			t.equal(s.shops.keeper(str(r["id"])), str(keepers[0]), "%s: its keeper comes from places" % r["id"])
	var row := s.content.row("places", "percolator")
	var keep: Array = row["keepers"]
	row["keepers"] = ["rosa"]
	t.equal(s.shops.keeper("percolator"), "rosa", "change places and the keeper changes with it")
	row["keepers"] = keep


## T23: one "evening", in tuning. Again lines and Town's line rule agree on
## the part of the day at every hour.
func test_one_evening(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.tuning.integer("town.evening_minute") > 0 and s.tuning.integer("town.afternoon_minute") > 0, "the day's parts are in tuning")
	for m in range(360, 1440, 10):
		s.clock.minute = m
		var part := s.town.day_part(m)
		for p: String in ["morning", "afternoon", "evening"]:
			t.equal(s.convo._fits({"time": p}), p == part, "%d:%02d: an again line for %s fits only in the %s" % [m / 60, m % 60, p, part])
	t.equal(s.town.day_part(s.tuning.integer("town.evening_minute") - 10), "afternoon", "just before evening it is still afternoon")
	t.equal(s.town.day_part(s.tuning.integer("town.evening_minute")), "evening", "then evening")


## T23: the Dialog Rework parts Town Talk keeps are Town Talk's: balloons
## only for wave answers (the Town Talk Spec), and no tuning left for the
## retired ones (chatter, walking off, invitations, the gift icon).
func test_only_town_talks_balloons_and_tuning(t: TestCase) -> void:
	var s := TestCase.new_session()
	var kinds := {}
	for r: Dictionary in s.content.rows("balloon_lines"):
		kinds[str(r["kind"])] = true
	t.equal(kinds.keys(), ["wave"], "balloon lines are wave answers only")
	for k: String in ["chatter_reach_tiles", "chatter_group_tiles", "chatter_repeat_minutes", "chatter_gap_seconds",
			"walk_off_tiles", "gift_reach_tiles", "invite_soon_minutes", "never_gift"]:
		t.check(not (s.tuning.data["dialog"] as Dictionary).has(k), "dialog.%s is gone" % k)


## Mark, 20 Dec: "You map the The Hum Stones." reads "You map the Hum
## Stones.", and the same for every line that puts "the" before a name.
func test_no_doubled_the(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.content.text("msg_map_location", {"name": "The Hum Stones"}), "You map the Hum Stones.", "the map line")
	t.equal(s.content.text("msg_map_location", {"name": "Kettle Pond"}), "You map the Kettle Pond.", "a name without its own The is unchanged")
	for r: Dictionary in s.content.rows("text"):
		var tx := str(r["text"])
		if tx.contains("the {name}") and not tx.contains("{ranger") and not tx.contains("{park"):
			t.check(not s.content.text(str(r["id"]), {"name": "The Hum Stones"}).contains("the The"), "%s has no doubled the" % r["id"])
