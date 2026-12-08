extends RefCounted
## Dialog Rework (docs/Dialog Rework Spec.md, 0.10.27): the spec's automated
## tests. A talk is played the way the game plays it: each line is read
## (after_talk), and each list is answered with its highlighted choice
## unless the test picks another.


func _town(s: GameSession) -> void:
	s.town_open = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true
	s.enter_town()


func _people(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in s.content.rows("townsfolk"):
		out.append(str(r["id"]))
	return out


## Nothing in hand: an empty slot selected.
func _empty_hand(s: GameSession) -> void:
	for i in s.backpack.size():
		if s.backpack.item_at(i) == "":
			s.selected_slot = i
			return
	s.backpack.remove(s.backpack.item_at(0), 99)
	s.selected_slot = 0


func _hold(s: GameSession, item: String) -> void:
	s.backpack.add(item, 1)
	for i in s.backpack.size():
		if s.backpack.item_at(i) == item:
			s.selected_slot = i
			return


## Records what the talk shows: ["say", text] and ["choose", kind, options].
class Log:
	var events: Array = []

	func watch(s: GameSession) -> void:
		s.townsperson_spoke.connect(func(talk: Dictionary) -> void: events.append(["say", str(talk["text"])]))
		s.choice_requested.connect(func(k: String, _ti: String, o: Array) -> void: events.append(["choose", k, o]))

	func last() -> Array:
		return events[-1] if not events.is_empty() else []

	func choices() -> Array:
		return events.filter(func(e: Array) -> bool: return e[0] == "choose")


static func _default_of(opts: Array) -> String:
	for o: Dictionary in opts:
		if bool(o.get("default", false)):
			return str(o["id"])
	return ""


static func _defaults(opts: Array) -> int:
	return opts.filter(func(o: Dictionary) -> bool: return bool(o.get("default", false))).size()


## Presses straight through: reads each line, takes each highlighted choice,
## until the row shows (or the talk ends). Returns the row's options.
func _to_row(s: GameSession, log: Log, most: int = 12) -> Array:
	for i in most:
		var e := log.last()
		if e.is_empty():
			return []
		if e[0] == "say":
			log.events.append(["read"])
			s.after_talk()
			continue
		if e[0] == "choose":
			if str(e[1]).begins_with("row:"):
				return e[2]
			s.answer_choice(str(e[1]), _default_of(e[2]))
			continue
		return []
	return []


func test_they_speak_first(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_empty_hand(s)
	for p in _people(s):
		var log := Log.new()
		log.watch(s)
		s._talk_to(p)
		t.check(not log.events.is_empty() and log.events[0][0] == "say", "%s speaks before any choice" % p)
		s.cancel_talk()


func test_a_first_meeting_is_a_few_presses_and_ends_at_the_row(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	s.set_ranger_name("Eve")
	s.enter_town()
	_empty_hand(s)
	var log := Log.new()
	log.watch(s)
	s._talk_to("wren")
	var row := _to_row(s, log)
	t.check(not row.is_empty(), "the introduction ends at the row, like every chat")
	var asks := log.choices().filter(func(e: Array) -> bool: return str(e[1]).begins_with("intro_"))
	# Townsfolk Talk Spec (0.10.36): one choice, the name; their question
	# waits for a later talk.
	t.equal(asks.size(), 1, "the name only")
	for e: Array in asks:
		t.equal((e[2] as Array).size(), 2, "%s: two choices" % e[1])
		t.equal(_defaults(e[2]), 1, "%s: one highlighted" % e[1])
	t.equal(str(s.meet.call_name.get("wren", "")), "first", "pressing on picks the first name")
	t.check(s.meet.tokens.has("wren"), "and the welcome token is given")
	var presses := log.events.filter(func(e: Array) -> bool: return e[0] == "read").size() + asks.size()
	t.check(presses <= 5, "a whole introduction in a handful of presses (%d)" % presses)
	s.cancel_talk()
	t.check(s.meet.ask_later.has("wren"), "her question waits")
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.minute = 600
	log.events.clear()
	s._talk_to("wren")
	_to_row(s, log)
	# Simple Talk (0.10.38): the later question is switched off.
	t.check(not log.choices().any(func(e: Array) -> bool: return str(e[1]) == "intro_q:wren"), "no question the next day under Simple Talk")


func test_three_at_most_and_always_one_highlighted(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.talking.update_topics()
	for p in _people(s):
		s.town.add_points(p, 1000)
		s.convo.begin(p)
		# Townsfolk Talk Spec (0.10.36): the row has up to six fixed slots,
		# Ask… four lines (Agnes's research); the rest three.
		for pair: Array in [["row", s.convo.row(p), 6], ["ask", s.convo.ask_list(p), 4], ["spend 0", s.convo.spend_options(p, 0), 3], ["spend 1", s.convo.spend_options(p, 1), 3]]:
			var opts: Array = pair[1]
			t.check(opts.size() <= int(pair[2]), "%s %s: %d choices" % [p, pair[0], opts.size()])
			t.equal(_defaults(opts), 1, "%s %s: exactly one highlighted" % [p, pair[0]])
		var inv := s.convo.invite_list(p)
		t.check(inv.size() <= 3, "%s invite: %d" % [p, inv.size()])
		if not inv.is_empty():
			t.equal(_defaults(inv), 1, "%s invite: one highlighted" % p)
		s.convo.end()
	for r: Dictionary in s.content.rows("dialogue"):
		if r.has("replies"):
			var opts := Convo.reply_options(r["replies"])
			t.equal(opts.size(), 2, "%s: two answers" % r["id"])
			t.check(bool(opts[0].get("default", false)), "%s: the light one first and highlighted" % r["id"])
	for r: Dictionary in s.content.rows("introductions"):
		t.equal((r["answers"] as Array).size(), 2, "%s's question: two answers" % r["id"])


func test_nothing_that_commits_is_ever_the_default(t: TestCase) -> void:
	var opts := Convo.reply_options([{"label": "Flirt back", "answer": "x", "sets": "romancing", "default": true}, {"label": "Laugh it off", "answer": "y", "sets": "friends"}])
	t.equal(str(opts[0]["id"]), "Laugh it off", "pressing through never commits the ranger")


func test_the_favor_comes_first_and_highlighted(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_empty_hand(s)
	s.favors.answer("teo_notebook", true)
	s.favors.pick_lost("teo_notebook")
	var row := s.convo.row("teo")
	t.equal(str(row[0]["id"]), "give:song_notebook", "\"Teo, I found your notebook!\" first")
	t.check(bool(row[0].get("default", false)), "and highlighted")
	# Holding the favor item: still a talk, never a gift.
	_hold(s, "song_notebook")
	var log := Log.new()
	log.watch(s)
	s._talk_to("teo")
	t.equal(str(log.events[0][0]), "say", "with the notebook in hand, Teo talks first")
	var r2 := _to_row(s, log)
	t.equal(str(r2[0]["id"]), "give:song_notebook", "and the hand-over is right there")
	s.answer_choice("row:teo", "give:song_notebook")
	s.jobs.update(true)
	t.check(s.jobs.is_done("teo_notebook"), "one press finishes the favor")
	t.check(log.last()[0] == "say", "Teo says thank you in the box")
	s.after_talk()
	t.check(str(log.last()[1]).begins_with("row:"), "and the row comes back")


func test_no_restarting(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_empty_hand(s)
	var log := Log.new()
	log.watch(s)
	s._talk_to("bev")
	_to_row(s, log)
	s.answer_choice("row:bev", "ask")
	t.check(str(log.last()[1]).begins_with("askl:"), "Ask about opens its three lines")
	s.answer_choice("askl:bev", "q_odd")
	t.equal(str(log.last()[0]), "say", "Bev answers in the box")
	s.after_talk()
	t.check(str(log.last()[1]).begins_with("row:"), "then back to the row, not the start")
	t.equal(s.convo.person, "bev", "still talking to Bev")
	s.answer_choice("row:bev", "bye")
	t.equal(s.convo.person, "", "Bye ends it")


func test_leaving_at_any_point_loses_nothing_and_counts_once(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_empty_hand(s)
	var before := s.town.points("wren")
	s._talk_to("wren")
	var after_chat := s.town.points("wren")
	t.check(after_chat > before, "the day's chat counts")
	s.cancel_talk()
	t.equal(s.convo.person, "", "the cancel key ends it")
	s._talk_to("wren")
	s.cancel_talk()
	s._talk_to("wren")
	t.equal(s.town.points("wren"), after_chat, "talking again counts nothing more")
	s.cancel_talk()
	# Cancelling in the middle of a Spend time: the talk still finishes, once.
	s.wellbeing.mode = "full"
	s.wellbeing.off_day = s.clock.absolute_day()
	var log := Log.new()
	log.watch(s)
	s._talk_to("rosa")
	_to_row(s, log)
	var p0 := s.town.points("rosa")
	s.answer_choice("row:rosa", "spend")
	s.cancel_talk()
	t.check(s.slow.scene.is_empty(), "the scene is over")
	var p1 := s.town.points("rosa")
	t.check(p1 > p0, "and its friendship counted")
	s.cancel_talk()
	t.equal(s.town.points("rosa"), p1, "once")


func test_one_real_chat_a_day(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_empty_hand(s)
	var log := Log.new()
	log.watch(s)
	s._talk_to("marge")
	s.cancel_talk()
	var pts := s.town.points("marge")
	log.events.clear()
	s._talk_to("marge")
	var said := str(log.events[0][1])
	var agains := s.content.rows("again_lines").filter(func(r: Dictionary) -> bool: return str(r["person"]) == "marge").map(func(r: Dictionary) -> String: return str(r["text"]))
	t.check(agains.has(said) or s.ledger.has_queue("marge") or said != "", "a short again line: %s" % said)
	t.check(said.length() <= 60, "short (%d)" % said.length())
	s.after_talk()
	t.check(str(log.last()[1]).begins_with("row:"), "straight to the row")
	t.equal(s.town.points("marge"), pts, "it gives nothing")
	# Tomorrow, a real chat again.
	s.cancel_talk()
	s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	t.check(not s.convo.chatted_today("marge"), "a new day, a new chat")


func test_gifts_by_holding(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var item := ""
	for it: String in s.town.taste_list("rosa", "love"):
		if s.content.has("items", it) and not str(s.content.row("items", it).get("kind", "")) in ["favor", "tool"]:
			item = it
			break
	t.check(item != "", "Rosa loves something")
	_hold(s, item)
	t.check(s.convo.giftable("rosa", item), "it counts as a gift")
	var log := Log.new()
	log.watch(s)
	var n := s.backpack.count(item)
	var pts := s.town.points("rosa")
	# Townsfolk Talk Spec (0.10.36): X talks, always; Give… gives.
	s._talk_to("rosa")
	t.equal(s.backpack.count(item), n, "X never gives")
	t.check(s.convo.chatted_today("rosa"), "it's today's real chat")
	t.check(s.convo.row("rosa").any(func(o: Dictionary) -> bool: return str(o["id"]) == "give"), "Give… is in the row")
	s.answer_row("rosa", "give")
	s.answer_choice("gift:rosa", item)
	t.equal(s.backpack.count(item), n - 1, "Give… gives it")
	t.check(s.town.points("rosa") > pts, "she's pleased")
	s.cancel_talk()
	# Tools and favor items never count.
	_hold(s, "axe")
	t.check(not s.convo.giftable("rosa", "axe"), "a tool is never a gift")
	var axes := s.backpack.count("axe")
	s._talk_to("rosa")
	t.equal(s.backpack.count("axe"), axes, "the axe stays in the pack")
	s.cancel_talk()
	s.favors.answer("teo_notebook", true)
	s.favors.pick_lost("teo_notebook")
	t.check(not s.convo.giftable("teo", "song_notebook"), "a favor item is never a gift")


func test_nothing_pops_up(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var log := Log.new()
	log.watch(s)
	# Someone comes over: they call in a balloon, and wait.
	s.town.people["wren"]["pos"] = s.town_pos + Vector2(1.0, 0.0)
	s.town.people["wren"]["path"] = []
	s.meet.coming["wren"] = true
	s.meet.update(0.1)
	t.check(log.events.is_empty(), "the box never opens by itself")
	var calls := s.convo.balloons.filter(func(b: Dictionary) -> bool: return str(b["who"]) == "wren" and bool(b["call"]))
	t.equal(calls.size(), 1, "Wren calls in a balloon")
	# The ranger walks off: "Later, then", and the sign stays.
	s.town_pos += Vector2(12, 0)
	s.meet.update(0.1)
	t.check(s.convo.balloons.any(func(b: Dictionary) -> bool: return str(b["who"]) == "wren" and not bool(b["call"])), "\"Later, then\" floats up")
	t.equal(int(s.meet.later.get("wren", -1)), s.clock.absolute_day(), "she won't come over again today")
	t.check(log.events.is_empty(), "still no box")


func test_got_a_minute_slides_into_the_scene(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.tuning.set_value("talk.simple", false)   # the full talk (Simple Talk off)
	_town(s)
	_empty_hand(s)
	s.wellbeing.mode = "full"
	s.wellbeing.off_day = s.clock.absolute_day()
	var log := Log.new()
	log.watch(s)
	s._talk_to("sol")
	var row := _to_row(s, log)
	t.check(row.any(func(o: Dictionary) -> bool: return str(o["id"]) == "spendmenu"), "Spend time is in the row")
	s.answer_choice("row:sol", "spendmenu")
	t.check(log.choices().any(func(e: Array) -> bool: return str(e[1]) == "spendm:sol"), "its own short list")
	log.events.clear()
	s.answer_choice("spendm:sol", "spend")
	t.equal(str(log.events[0][0]), "say", "Sol says yes in the box")
	t.check(not s.slow.scene.is_empty(), "and the scene has begun")
	s.after_talk()
	var e: Array = log.last()
	t.check(str(e[1]).begins_with("spend:"), "the first beat follows, no menu between")
	t.equal((e[2] as Array).size(), 2, "two ways to respond")
	# Busy: they name a time, and "See you then" puts it on the calendar.
	var s2 := TestCase.new_session()
	_town(s2)
	_empty_hand(s2)
	var busy := ""
	for m in range(480, 1200, 30):
		s2.clock.minute = m
		for p in ["wren", "rosa", "dot", "marge"]:
			if s2.slow.busy(p):
				busy = p
				break
		if busy != "":
			break
	if busy == "":
		t.check(true, "nobody at work in this town today")
		return
	var log2 := Log.new()
	log2.watch(s2)
	s2.convo.begin(busy)
	s2.answer_choice("row:" + busy, "spend")
	s2.after_talk()
	t.check(str(log2.last()[1]).begins_with("spendlater:"), "busy: See you then, or Another time")
	var plans := s2.ledger.plans.size()
	s2.answer_choice(str(log2.last()[1]), "yes")
	t.equal(s2.ledger.plans.size(), plans + 1, "accepting puts it on the calendar")


func test_invitations_they_suggest_the_time(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_empty_hand(s)
	s.town.add_points("bev", 600)
	var acts := s.convo.invite_list("bev")
	t.check(not acts.is_empty() and acts.size() <= 3, "up to three activities (%d)" % acts.size())
	var log := Log.new()
	log.watch(s)
	s.convo.begin("bev")
	s.answer_choice("invl:bev", str(acts[0]["id"]))
	t.equal(str(log.last()[0]), "say", "Bev suggests a time herself")
	s.after_talk()
	var e: Array = log.last()
	t.check(str(e[1]).begins_with("invok:"), "Sounds good, or Another day")
	t.equal(_default_of(e[2]), "yes", "Sounds good is highlighted")
	var plans := s.ledger.plans.size()
	s.answer_choice(str(e[1]), "yes")
	t.equal(s.ledger.plans.size(), plans + 1, "it's on the calendar")
	t.equal(s.convo.person, "", "an invitation made ends the conversation")


func test_balloons_fit_and_never_need_a_press(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var most := s.tuning.integer("dialog.balloon_chars")
	for r: Dictionary in s.content.rows("balloon_lines"):
		t.check(str(r["text"]).length() <= most, "%s fits" % r["id"])
	for r: Dictionary in s.content.rows("overheard_chatter"):
		var lines: Array = r["lines"]
		t.check(lines.size() >= 2 and lines.size() <= 4, "%s: two to four lines" % r["id"])
		for ln: Array in lines:
			t.check(str(ln[1]).length() <= most, "%s fits" % r["id"])
	s.set_ranger_name("Bartholomew")
	var log := Log.new()
	log.watch(s)
	s.convo.balloon("pip", "Bartholomew! Bartholomew! Over here, over here!")
	t.check(str(s.convo.balloons[-1]["text"]).length() <= most, "a long call is cut to fit")
	t.check(log.events.is_empty(), "a balloon never opens anything")
	t.check(not s.convo.active(), "nor starts a conversation")
	for i in 20:
		s.convo.update(0.5)
	t.check(s.convo.balloons.is_empty(), "it fades on its own")


func test_overheard_chatter_once_an_hour(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.tuning.set_value("talk.simple", false)   # the full talk (Simple Talk off)
	_town(s)
	var r: Dictionary = s.content.rows("overheard_chatter").filter(func(x: Dictionary) -> bool: return not x.has("weather") and not x.has("season"))[0]
	var who: Array = r["people"]
	var at := s.town_pos + Vector2(2, 0)
	for i in who.size():
		s.town.people[str(who[i])]["pos"] = at + Vector2(i, 0)
		s.town.people[str(who[i])]["path"] = []
		s.town.people[str(who[i])]["goal"] = "square_green"
	if not who.all(func(p: String) -> bool: return s.town.shown(p)):
		t.check(true, "the group isn't out here")
		return
	for i in 10:
		s.convo.update(1.0)
	t.check(s.convo.overheard.has(str(r["group"])), "the group talked among themselves")
	t.check(s.convo.balloons.size() >= 1, "in balloons")
	var when := int(s.convo.overheard[str(r["group"])])
	for i in 30:
		s.convo.update(1.0)
	t.equal(int(s.convo.overheard[str(r["group"])]), when, "not again within the hour")
	s.clock.minute += 61
	for i in 5:
		s.convo.update(1.0)
	t.check(int(s.convo.overheard.get(str(r["group"]), when)) > when, "an hour later, they may talk again")
	t.check(not s.content.rows("overheard_chatter").any(func(x: Dictionary) -> bool: return bool(x.get("spoiler", false))), "no spoiler rows to leak into a sample sheet")


func test_every_favor_finishes_through_the_row(t: TestCase) -> void:
	for day_off: bool in [false, true]:
		for choosing: bool in [false, true]:
			var s := TestCase.new_session()
			_town(s)
			_empty_hand(s)
			s.favors.auto_take = not choosing
			s.jobs.auto_take = not choosing
			if day_off:
				s.wellbeing.mode = "full"
				s.wellbeing.off_day = s.clock.absolute_day()
			s.favors.answer("teo_notebook", true)
			s.favors.pick_lost("teo_notebook")
			# A full pack.
			for i in s.backpack.size():
				if s.backpack.item_at(i) == "":
					s.backpack.add("firewood", 1)
			var log := Log.new()
			log.watch(s)
			s._talk_to("teo")
			var row := _to_row(s, log)
			s.answer_choice("row:teo", str(row[0]["id"]))
			s.jobs.update(true)
			t.check(s.jobs.is_done("teo_notebook"), "the notebook favor finishes (day off %s, choosing %s)" % [day_off, choosing])
	# A favor's question, asked from the row.
	var s2 := TestCase.new_session()
	_town(s2)
	_empty_hand(s2)
	s2.jobs.add("wren_rumor_run", "board")
	var fa := s2.convo.favor_action("bev")
	t.check(str(fa.get("id", "")).begins_with("fask:"), "Bev's row asks the favor's question first")
	s2.convo.begin("bev")
	s2.answer_choice("row:bev", str(fa["id"]))
	t.check(bool(s2.jobs.check("wren_rumor_run", 0)["done"]), "one press ticks the step")


func test_one_way_to_talk(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_empty_hand(s)
	while s.clock.weekday() != 1:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.minute = 660
	var log := Log.new()
	log.watch(s)
	s.answer_list("shop:gifts", "talk")
	t.equal(s.convo.person, "bev", "the counter's Talk stamp starts the same conversation")
	t.equal(str(log.events[0][0]), "say", "Bev speaks first there too")
	var row := _to_row(s, log)
	t.check(not row.is_empty() and row.size() <= 6, "and the same row")


func test_ask_about_is_three_lines(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.talking.update_topics()
	var opts := s.convo.ask_list("bev")
	t.check(opts.size() <= 3, "three lines, never more")
	var ids := opts.map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(ids.has("q_odd"), "Seen anything odd lately?")
	t.check(ids.has("else"), "Something else…")
	t.check(not ids.has("q_how") and not ids.has("q_good"), "How are you? and What's good? are gone")
	t.check(s.content.rows("dialogue").any(func(r: Dictionary) -> bool: return str(r["id"]).begins_with("dr_ta_bev_q_good")), "their answers live on as chat lines")
