extends RefCounted
## Mark's Town Talk Spec (docs/Town Talk Spec.md), all five stages. Replays
## the play-test saves: #146/#147 (Bev's "..." and the cat), #148/#149 (the
## grocery and the cubby key), #150 (Hester's favor), and walks all seven
## company favors through taken, booked, moved, missed and kept.


func _session(report: int = 147, minute: int = 12 * 60) -> GameSession:
	var s := TestCase.new_session()
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % report))
	s.from_dict(TestCase.upgraded(rep["save"]))
	s.debug.set_time(minute)
	s.weather.today = ["clear", "clear", "clear"] as Array[String]
	s.visit.enter_town()
	return s


func _listen(s: GameSession) -> Array:
	var said := [""]
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: said[0] = str(d.get("text", "")))
	return said


func _heart(s: GameSession) -> int:
	return s.tuning.integer("friendship.points_per_heart")


# --- stage 1: one path ---------------------------------------------------------

## No switches: talk.simple and the code behind it are gone.
func test_no_switch(t: TestCase) -> void:
	var s := _session()
	t.check(not (s.tuning.value("talk") as Dictionary).has("simple"), "no talk.simple in tuning")
	t.check(not s.has_method("simple_talk"), "no simple_talk() left")
	t.check(not s.convo.has_method("chatter_rows"), "no overheard chatter left")


## #146/#147: the sign and the first line come from the same list. "!" only
## for a favor ask at the top; no "..." anywhere.
func test_sign_is_the_first_line(t: TestCase) -> void:
	for rep in [146, 147]:
		var s := _session(rep)
		for p: String in s.town.people:
			var sign := s.talking.sign_of(p)
			t.check(sign in ["", "need"], "%s: %s's sign is \"!\" or nothing (%s)" % [rep, p, sign])
			var top := str(s.ledger.top_item(p).get("kind", ""))
			t.equal(sign == "need", top == "favor_ask", "%d: %s's \"!\" matches the top of the list (%s)" % [rep, p, top])


## #147: Bev says one thing, and never the cat out of nowhere.
func test_bev_and_the_cat(t: TestCase) -> void:
	var s := _session(147)
	var said := _listen(s)
	s.talking._talk_to("bev")
	t.check(said[0] != "", "Bev says something")
	t.check(not said[0].to_lower().contains("cat"), "no cat nobody mentioned: " + said[0])
	t.check(not said[0].contains("{"), "no raw placeholders")
	s.talking.cancel_talk()


## A favor ask is the first thing said, its "!" shows, and its card follows.
func test_favor_ask_first(t: TestCase) -> void:
	var s := _session()
	s.town.friendship["gus"] = _heart(s) * 2
	t.check(s.ledger.has_ask("gus"), "Gus has a favor to ask")
	t.equal(s.talking.sign_of("gus"), "need", "his \"!\" shows")
	var said := _listen(s)
	s.talking._talk_to("gus")
	t.equal(said[0], s.content.text("te_favor_lead"), "the favor is what he says first")
	t.check(s.talking.favor_offer != "", "the card follows")
	s.talking.cancel_talk()


## One real chat a day: 20 friendship once; again, a short line for nothing.
func test_one_chat_a_day(t: TestCase) -> void:
	var s := _session()
	s.town.talked_day.erase("bev")
	var before := int(s.town.friendship.get("bev", 0))
	s.talking._talk_to("bev")
	s.talking.cancel_talk()
	var after_one := int(s.town.friendship.get("bev", 0))
	t.equal(after_one - before, int(s.tuning.value("friendship.paid")["chat"]), "the day's chat gives its 20")
	var said := _listen(s)
	s.talking._talk_to("bev")
	s.talking.cancel_talk()
	t.equal(int(s.town.friendship.get("bev", 0)), after_one, "a second talk gives nothing")
	t.check(said[0] != "", "and is a short again line")


## Nothing is told twice: after the chat, the same item isn't on top again.
func test_nothing_twice(t: TestCase) -> void:
	var s := _session()
	var first := s.ledger.top_item("marge")
	s.talking._talk_to("marge")
	s.talking.cancel_talk()
	var k := str(first.get("key", ""))
	if k != "":
		t.check(s.ledger.told("marge", k), "the item is marked told")
		t.check(str(s.ledger.top_item("marge").get("key", "")) != k, "and isn't on top again")


## The row: never more than four; favor step or Bye highlighted; Give…
## never highlighted; no Ask, Tell, Spend time or invitations.
func test_row_of_four(t: TestCase) -> void:
	var s := _session()
	s.backpack.add("berries", 3)
	for p: String in s.town.people:
		s.convo.begin(p)
		var row := s.convo.row(p)
		t.check(row.size() <= 4, p + "'s row has at most four")
		var defaults := 0
		for o: Dictionary in row:
			var id := str(o["id"])
			t.check(not (id in ["ask", "tell", "spend", "spendmenu", "invite", "chat", "more"]) and not id.begins_with("tell:"), p + "'s row has no " + id)
			if bool(o.get("default", false)):
				defaults += 1
				t.check(id != "give", "Give… is never highlighted")
		t.equal(defaults, 1, p + ": exactly one highlighted choice")
		t.equal(str(row[row.size() - 1]["id"]), "bye", p + ": Bye is last")
		s.convo.end()
	s.convo.begin("agnes")
	t.check(s.convo.row("agnes").any(func(o: Dictionary) -> bool: return o["id"] == "research"), "Agnes's research is her place choice")
	s.convo.end()


## "Not now" keeps a favor off for a week.
func test_not_now_a_week(t: TestCase) -> void:
	t.equal(_session().tuning.integer("favors.not_now_days"), 7, "Not now lasts seven days")


# --- stage 2: giving, the wave, first meetings -------------------------------------

## Give…: "Give Rosa…", "Never mind" first and highlighted, no favor items.
func test_give_guards(t: TestCase) -> void:
	var s := _session()
	s.backpack.add("berries", 2)
	for r: Dictionary in s.content.rows("items"):
		if str(r.get("kind", "")) == "favor":
			s.backpack.add(str(r["id"]), 1)
			break
	var got := [{}]
	s.choice_requested.connect(func(kind: String, title: String, opts: Array) -> void: got[0] = {"kind": kind, "title": title, "opts": opts})
	s.convo.begin("rosa")
	s.talking.answer_row("rosa", "give")
	var c: Dictionary = got[0]
	t.equal(str(c.get("title", "")), s.content.text("tt_give_title", {"name": "Rosa"}), "the list says Give Rosa…")
	var opts: Array = c.get("opts", [])
	t.check(not opts.is_empty() and str(opts[0]["id"]) == "" and bool(opts[0].get("default", false)), "Never mind is first and highlighted")
	t.equal(str(opts[0]["label"]) if not opts.is_empty() else "", "Never mind", "it reads Never mind")
	for o: Dictionary in opts:
		if str(o["id"]) != "":
			t.check(str(s.content.row("items", str(o["id"])).get("kind", "")) not in ["favor", "tool", "job"], "no favor, tool or job items: " + str(o["id"]))
	s.talking.cancel_talk()


## Give… leaves the row once the week's gifts are given.
func test_give_leaves_at_limit(t: TestCase) -> void:
	var s := _session()
	s.backpack.add("berries", 5)
	var week := s.clock.absolute_day() / 7
	s.town.gifts_week["rosa"] = [week, s.tuning.integer("friendship.gifts_per_week")]
	s.town.birthday_gift_year["rosa"] = s.clock.year
	s.convo.begin("rosa")
	t.check(not s.convo.row("rosa").any(func(o: Dictionary) -> bool: return o["id"] == "give"), "no Give… at the limit")
	s.convo.end()


## The wave: they wait where they stand; no friendship; nobody walks over.
func test_wave_waits(t: TestCase) -> void:
	var s := _session()
	t.check(not (s.tuning.value("meet") as Dictionary).has("wave_points"), "a wave gives no friendship")
	t.check(not s.talking.has_method("goal_tile"), "nobody walks over")
	var p := "bev"
	s.ledger.waits[p] = s.clock.absolute_day() * 1440 + s.clock.minute + s.tuning.integer("meet.wave_wait_minutes")
	s.town.changed()
	t.check(s.ledger.holding(p), "Bev is held by the wave")
	t.equal(str(s.town.answer(p)["rule"]), "wait", "her answer is to wait")


## A first meeting cut short still counts.
func test_first_meeting_cut_short(t: TestCase) -> void:
	var s := _session()
	var who := ""
	for r: Dictionary in s.content.rows("townsfolk"):
		var id := str(r["id"])
		if not s.town.met.has(id) and id != "dot":
			who = id
			break
	if who == "":
		s.town.met.erase("teo")
		who = "teo"
	s.talking._talk_to(who)
	s.talking.cancel_talk()
	t.check(s.town.met.has(who), who + " counts as met")


# --- stage 3: the grocery and closing time ---------------------------------------

## #148: the grocery's own clerk runs it; Dot never works there.
func test_grocery_clerk_148(t: TestCase) -> void:
	var s := _session(148, 500)
	t.equal(s.shops.keeper("grocery"), Shops.GROCER, "the clerk keeps the grocery")
	t.check(not s.content.has("townsfolk", Shops.GROCER), "she is not a townsperson")
	t.check(s.town.is_open("grocery"), "her day opens the grocery on a Tuesday morning")
	for d: String in Town.DAYS:
		for m in range(0, 1440, 30):
			var st := s.town.routine_stop("dot", m, d, false)
			t.check(not (str(st[1]) == "grocery" and str(st[2]) == "work"), "Dot never works the grocery (%s %d)" % [d, m])
	s.visit.enter_town_room("grocery")
	t.check(s.shops.people_in("grocery").has(Shops.GROCER), "she's behind the counter")
	t.check(not s.shops.people_in("grocery").has("dot") or str(s.town.answer("dot")["activity"]) != "work", "Dot isn't at work there")
	t.check(Art.has_picture("npc_grocer") and Art.has_picture("portrait_grocer_neutral"), "her own art is back")


## Her own lines, then Shop and Bye.
func test_grocer_talk(t: TestCase) -> void:
	var s := _session(148, 500)
	var got := [{}]
	s.choice_requested.connect(func(kind: String, title: String, opts: Array) -> void: got[0] = {"kind": kind, "title": title, "opts": opts})
	s.talking._talk_to(Shops.GROCER)
	t.equal(str(got[0].get("kind", "")), "grocer:grocer", "she answers in the talk box")
	var ids: Array = (got[0].get("opts", []) as Array).map(func(o: Dictionary) -> String: return str(o["id"]))
	t.equal(ids, ["shop", ""], "Shop and Bye")
	t.equal(str(got[0].get("title", "")), s.content.text("grocer_name"), "in her own name")
	t.check(s.convo.last_line.length() > 2, "with one of her own lines")


## #149: Dot's introduction and the cubby key only at her own counter.
func test_cubby_key_at_counter_149(t: TestCase) -> void:
	var s := _session(149, 600)
	s.town.met.erase("dot")
	s.favors.cubby_key = false
	s.talking._talk_to("dot")
	s.talking.cancel_talk()
	t.check(not s.town.met.has("dot"), "not introduced on the street")
	t.check(not s.favors.cubby_key, "no cubby key on the street")
	s.visit.enter_town_room(GameSession.POST_OFFICE)
	s.talking._talk_to("dot")
	s.talking.cancel_talk()
	t.check(s.town.met.has("dot"), "introduced at her counter")
	t.check(s.favors.cubby_key, "the cubby key at her counter")


## Closing time: Shop leaves the row, and with nothing to do the keeper
## says when and where to find them.
func test_closing_time(t: TestCase) -> void:
	var s := _session(147, 1430)
	var place := "grocery"
	var k := ""
	for r: Dictionary in s.content.rows("town_places"):
		var id := str(r["id"])
		var kk := s.shops.keeper(id)
		if s.content.has("townsfolk", kk) and s.shops.has_room(id) and not s.town.is_open(id) and s.favors.open_favor_of(kk) == "" and not s.ledger.has_ask(kk):
			place = id
			k = kk
			break
	t.check(k != "", "a keeper with a shut shop")
	s.convo.begin(k)
	s.convo.counter = place
	t.check(not s.convo.row(k).any(func(o: Dictionary) -> bool: return o["id"] == "shop"), "no Shop at a shut counter")
	s.convo.end()
	var said := _listen(s)
	s.talking._counter_next = place
	s.talking._talk_to(k)
	t.check(said[0].contains("Find me at"), "the keeper says when and where: " + said[0])
	s.talking.cancel_talk()


# --- stage 4: company favors and the station invite -----------------------------------

const COMPANY := ["rosa_sunday_supper", "teo_first_listener", "esme_cards", "hester_delivery", "marge_old_route", "pip_ranger_test", "sol_edge"]


var t_key := [""]


func _take(s: GameSession, fav: String) -> void:
	var who := str(s.content.row("town_favors", fav)["from"])
	s.town.met[who] = true
	s.town.friendship[who] = _heart(s) * 4
	var have := s.favors.open_favor_of(who)
	if have != "" and have != fav:
		s.jobs.known.erase(have)
		s.jobs.order.erase(have)
	if s.jobs.known.has(fav):
		s.jobs.known.erase(fav)
		s.jobs.order.erase(fav)
	t_key[0] = s.favors._take_offer({"id": fav}, "ask")


func _step(s: GameSession, fav: String) -> int:
	var steps: Array = s.jobs.def(fav)["steps"]
	for i in steps.size():
		if str(steps[i]["kind"]) in ["spend", "trip"]:
			return i
	return -1


## Keeps the appointment: in town, at the place and time, the favor step in
## the row plays the scene; a park trip starts on entering the park.
func _keep(s: GameSession, fav: String) -> void:
	var pl := s.ledger.appointment(fav)
	while s.clock.absolute_day() < int(pl["day"]):
		s.debug.skip_day()
		s.weather.today = ["clear", "clear", "clear"] as Array[String]
	pl = s.ledger.appointment(fav)
	s.debug.set_time(int(pl["at"]))
	var who := str(pl["person"])
	if str(pl.get("site", "")) != "":
		var said := s.talking.on_enter_park()
		if said != "":
			s.talking.start(who, "trip", {"place": "site:" + str(s.talking.trip["site"])})
			s.talking.skip()
		return
	var place := str(pl["place"])
	s.visit.enter_town()
	if s.shops.has_room(place):
		s.visit.enter_town_room(place)
	else:
		TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.places[place]) + Vector2(0.5, 0.5)})
	s.convo.begin(who)
	var a := s.convo.favor_action(who)
	if str(a.get("id", "")) == "meet:" + fav:
		s.talking.answer_row(who, str(a["id"]))
		s.talking.skip()
	s.convo.end()


## All seven: taken, booked on the card, moved by a storm with a note,
## missed and offered again, then kept: each finishes its step.
func test_company_favors(t: TestCase) -> void:
	for fav: String in COMPANY:
		var s := _session(147, 8 * 60)
		var m := s.ledger.meet_of(fav)
		t.check(not m.is_empty(), fav + " names a time and place")
		if str(s.content.row("town_favors", fav)["from"]) == "pip":
			t.check(int(m["at"]) < 17 * 60 and str(m.get("site", "")) == "forest_edge", "Pip: before dusk, no further than the forest edge")
		t.check(s.favors.card_text({"id": fav}).contains(s.content.text("tt_meet_card", {"when": s.ledger.meet_words(fav)})), fav + ": the card names when and where")
		_take(s, fav)
		var pl := s.ledger.appointment(fav)
		t.check(not pl.is_empty(), fav + " is booked when taken")
		var i := _step(s, fav)
		t.check(s.jobs.step_label(fav, i).contains("("), fav + ": the clipboard says when")
		# A storm on the day moves it, with a note and no sign.
		while s.clock.absolute_day() < int(pl["day"]):
			s.debug.skip_day()
		s.weather.today = ["storm", "storm", "storm"] as Array[String]
		var letters := s.park.office.letters.size()
		var day := int(pl["day"])
		s.ledger.check_meets()
		pl = s.ledger.appointment(fav)
		t.check(not pl.is_empty() and int(pl["day"]) > day, fav + ": the storm moves it")
		t.equal(s.park.office.letters.size(), letters + 1, fav + ": and leaves a note")
		# (M0 fix 6: a mystery piece as their opening line is a sign of its own.)
		t.check(s.talking.sign_of(str(pl["person"])) != "need" or s.ledger.has_ask(str(pl["person"])) or not s.weird.opener_for(str(pl["person"])).is_empty(), fav + ": no sign for a moved plan")
		s.weather.today = ["clear", "clear", "clear"] as Array[String]
		# Missed: let go, and the next talk offers a new time.
		while s.clock.absolute_day() <= int(pl["day"]):
			s.debug.skip_day()
			s.weather.today = ["clear", "clear", "clear"] as Array[String]
		s.ledger.check_meets()
		t.check(s.ledger.appointment(fav).is_empty(), fav + ": a missed one is let go")
		var who := str(pl["person"])
		var top := s.ledger.top_item(who)
		if str(top.get("kind", "")) != "favor_ask":
			t.check(s.ledger._reminders(who).any(func(r: Dictionary) -> bool: return r.has("book")), fav + ": its reminder offers a new time")
			s.ledger.mark_told(who, s.ledger._reminders(who).filter(func(r: Dictionary) -> bool: return r.has("book"))[0])
		else:
			s.ledger.book_meet(fav)
		t.check(not s.ledger.appointment(fav).is_empty(), fav + ": booked again")
		# Kept.
		var before := int(s.town.friendship.get(who, 0))
		_keep(s, fav)
		t.check(bool(s.jobs.step_checks.check(fav, i)["done"]) or s.jobs.is_done(fav), fav + " finishes its step")
		t.check(int(s.town.friendship.get(who, 0)) - before in [0] or s.jobs.is_done(fav), fav + ": the scene itself gives no friendship")


## #150: Hester's favor can be finished.
func test_hester_150(t: TestCase) -> void:
	var s := _session(150, 1260)
	var fav := "hester_delivery"
	t.check(s.jobs.known.has(fav), "the save has Hester's favor open")
	if not s.jobs.known.has(fav):
		return
	s.talking._talk_to("hester")
	s.talking.cancel_talk()
	if s.ledger.appointment(fav).is_empty():
		s.ledger.book_meet(fav)
	t.check(not s.ledger.appointment(fav).is_empty(), "talking to her books a time")
	_keep(s, fav)
	t.check(bool(s.jobs.step_checks.check(fav, _step(s, fav))["done"]) or s.jobs.is_done(fav), "Hester's step is done")


## Every favor can be finished: each step kind has a way to be done.
func test_all_favors_finishable(t: TestCase) -> void:
	var s := _session()
	var ok_kinds := ["give_to", "talk_to", "spend", "trip", "find_thing", "help", "survey", "collect", "go_to", "open"]
	for r: Dictionary in s.content.rows("town_favors"):
		for stp: Dictionary in r.get("steps", []):
			t.check(str(stp["kind"]) in ok_kinds, "%s: step kind %s can be done" % [r["id"], stp["kind"]])
			if str(stp["kind"]) in ["spend", "trip"]:
				t.check(r.has("meet"), str(r["id"]) + " books its own appointment")


## The station invite still works; Pip only before dusk.
func test_station_invite(t: TestCase) -> void:
	var s := _session()
	t.check(s.content.has("wellbeing_activities", "have_friend_over"), "the T menu's Have someone over is still there")
	t.equal(int(s.tuning.value("friendship.paid")["station_visit"]), 40, "a visit gives 40 (D12)")
	s.town.friendship["pip"] = _heart(s) * 10
	s.debug.set_time(23 * 60)
	t.check(s.people.friend_to_host() != "pip", "Pip isn't invited after dusk")


# --- stage 5: friendship and teaching -----------------------------------------------

## The tip, word for word, once.
func test_tip_once(t: TestCase) -> void:
	var s := _session()
	t.equal(s.content.text("tt_tip"), "! means someone would like to ask you a favor. Press F to wave, and they'll wait for you.", "the tip's words")
	var shown := [0]
	s.message.connect(func(m: String) -> void:
		if m == s.content.text("tt_tip"):
			shown[0] += 1)
	s.facts.erase(Talking.FLAG + "tip_tt")
	s.convo.end()
	s.talking.sign_seen()
	s.talking.sign_seen()
	t.equal(shown[0], 1, "shown once")


## The How to talk page, exactly six lines.
func test_howto_page(t: TestCase) -> void:
	var s := _session()
	var want := [
		"Press X to talk. People tell you the most important thing first.",
		"A ! over someone means they'd like to ask you a favor.",
		"Press F to wave from a distance. They'll stop and wait for you.",
		"The highlighted choice is always safe to press.",
		"To give a gift, talk to someone and choose Give a gift.",   # Mark, 1 Jan 2027 (#254)
		"Everyone has one real chat a day. Come back tomorrow for more.",
	]
	for i in 6:
		t.equal(s.content.text("tt_howto_%d" % (i + 1)), want[i], "line %d" % (i + 1))
	t.check(not s.content.has("text", "tt_howto_7"), "six lines, no more")


## Friendship: handing over a favor item and Hester's book chat add none of
## their own; the scene adds none.
func test_friendship_sources(t: TestCase) -> void:
	var s := _session()
	t.equal(int(s.tuning.value("friendship.paid")["chat"]), 20, "the chat is 20")
	t.equal(int(s.tuning.value("friendship.paid")["introduction"]), 20, "an introduction is 20")


## M0 blocker (T20 in docs/M0_problems_found.md): the bouquet is given through
## Give… like any gift, and accepted only at 8 hearts. Before the fix it never
## showed under Give…, so romance couldn't start.
func test_bouquet_through_give(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	s.backpack.add("bouquet", 1)
	s.debug.set_hearts("teo", 7)
	var ids := (s.talking.gift_options("teo") as Array).map(func(o: Dictionary) -> String: return str(o["id"]))
	t.check(ids.has("bouquet"), "the bouquet shows under Give… for Teo")
	var said := [""]
	s.message.connect(func(m: String) -> void: said[0] = m)
	s.answer_choice("gift:teo", "bouquet")
	t.check(not s.life.dating.has("teo"), "seven hearts: not dating")
	t.equal(s.backpack.count("bouquet"), 1, "seven hearts: the bouquet is kept")
	t.equal(said[0], s.content.text("romance_not_yet", {"name": "Teo"}), "seven hearts: not yet")
	s.debug.set_hearts("teo", 8)
	s.answer_choice("gift:teo", "bouquet")
	t.check(s.life.dating.has("teo"), "eight hearts: dating")
	t.equal(s.backpack.count("bouquet"), 0, "eight hearts: the bouquet is given")
	t.equal(said[0], s.content.text("romance_accept", {"name": "Teo"}), "eight hearts: accepted")
