extends RefCounted
## Talking and Favors spec, stage 1: Make it work. Favors on the day off,
## nothing taken for nothing, one way to talk, parcels on Dot's counter,
## Take it or Leave it, one favor per person, found things, the station in
## reach, hearts drawn the same, and Mark's four saves mended.


func _town(s: GameSession) -> void:
	s.town_open = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true


func _choosing(s: GameSession) -> void:
	s.favors.auto_take = false
	s.jobs.auto_take = false


func _day_off(s: GameSession) -> void:
	s.wellbeing.mode = "full"
	s.wellbeing.off_day = s.clock.absolute_day()


func _at(s: GameSession, minute: int) -> void:
	while s.clock.weekday() != 1:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	s.clock.minute = minute


func _load_report(n: int) -> GameSession:
	var s := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(d)
	return s


func test_favors_work_fully_on_a_day_off(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_day_off(s)
	t.check(s.wellbeing.is_rest_day(), "a day off")
	s.favors.answer("teo_notebook", true)
	t.check(s.favors.pick_lost("teo_notebook"), "the notebook is found")
	var before := s.town.points("teo")
	s.talking.answer_talk("teo", "give:song_notebook")
	s.jobs.update(true)
	t.check(s.jobs.is_done("teo_notebook"), "handed over on a day off: the favor finishes (tracker #103)")
	t.check(s.town.points("teo") > before, "and pays its friendship")
	t.equal(s.backpack.count("song_notebook"), 0, "the notebook went to Teo")


func test_nothing_is_taken_for_nothing(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.jobs.add("lyle_parcel", "mail")
	s.backpack.add("parcel", 1)
	# A step that can't count yet: the parcel hasn't been collected.
	s.talking._hand_over("agnes", "parcel", {"key": "lyle_parcel", "i": 1, "left": 1, "keep": false})
	t.equal(s.backpack.count("parcel"), 1, "the step didn't count, so the parcel stays in the pack")
	t.check(not s.talking.talk_options("bev").any(func(o: Dictionary) -> bool: return str(o["id"]).begins_with("give:")), "Bev isn't offered Agnes's parcel")
	t.check(not s.shops.sell_options("gifts").any(func(o: Dictionary) -> bool: return str(o["id"]) == "sell:parcel"), "a favor thing is never sold")
	t.check(s.favors.item_label("parcel").contains("Agnes"), "the pack names it: %s" % s.favors.item_label("parcel"))


func test_one_way_to_talk_counts_at_the_counter(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.visit.enter_town()
	_at(s, 660)
	s.jobs.add("wren_rumor_run", "board")
	t.equal(s.shops.keeper("gifts"), "bev", "Bev keeps the gift shop")
	s.answer_list("shop:gifts", "talk")
	# Town Talk Spec: the favor's step is the first choice in her row.
	s.convo.begin("bev")
	var step := s.convo.favor_action("bev")
	t.check(str(step.get("id", "")).begins_with("fask:"), "the step tops Bev's row: " + str(step.get("id", "")))
	s.talking.answer_row("bev", str(step.get("id", "")))
	t.check(bool(s.jobs.check("wren_rumor_run", 0)["done"]), "talking to Bev through the counter's Talk stamp ticks the step (tracker #104)")


func test_parcels_wait_on_dots_counter(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.visit.enter_town()
	_at(s, 600)
	s.jobs.add("lyle_parcel", "mail")
	s.town.place_everyone()
	s.visit.enter_town_room("town_hall")
	t.equal(s.boards.parcels_waiting().size(), 1, "a parcel waits")
	# Town Engine (0.10.22): Dot keeps the grocery; Town Hall is the mayor's,
	# and Dot works its post counter on Mondays, when the grocery is shut.
	t.check(s.shops.people_in("town_hall").has("lyle"), "the mayor is in to hand it over")
	while s.backpack.room_for("planks") > 0:
		s.backpack.add("planks", 99)
	t.check(not s.boards.collect_parcel(false), "with a full pack it isn't taken")
	t.equal(s.boards.parcels_waiting().size(), 1, "and still waits")
	s.backpack.remove("planks", s.backpack.count("planks"))
	t.check(s.boards.collect_parcel(false), "picked up at the counter")
	t.equal(s.backpack.count("parcel"), 1, "in the pack")


func test_the_cubby_outside_hours(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.jobs.add("lyle_parcel", "mail")
	s.favors.cubby_key = false
	_at(s, 1200)
	t.check(not s.town.is_open("town_hall"), "the post office is shut at 8 pm")
	t.check(not s.boards.collect_parcel(true), "without the key the cubby stays locked")
	s.boards._cubby_key_from("dot")
	t.check(s.favors.cubby_key, "Dot gives the key at the first meeting")
	t.check(s.boards.collect_parcel(true), "the parcel comes out of the cubby")


func test_take_it_or_leave_it(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_choosing(s)
	s.favors.morning()
	t.equal(s.favors.notes_up(), 1, "a note goes up this morning")
	var o: Dictionary = s.favors.board[0]
	var key := s.favors.offer_key(o)
	t.check(not s.jobs.known.has(key), "nothing joins the clipboard by itself")
	t.check(s.favors.note_text(o).contains(s.content.text("fv_take_or_leave")), "the note offers Take it or Leave it")
	s.favors.leave_note(0)
	t.equal(s.favors.notes_up(), 1, "left, it stays up")
	var who := s.favors.person_of_offer(o)
	var lost := s.favors.lost.has(key)
	for i in s.tuning.integer("favors.note_days"):
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
		s.favors.morning()
	if not lost:
		t.check(not s.favors.board.any(func(b: Dictionary) -> bool: return s.favors.offer_key(b) == key), "a week on its writer takes it down")
		t.check(s.favors.note_down_line(who) != "", "and is kind about it when next talked to")
	t.check(s.favors.notes_up() >= 1, "new notes went up")
	var k2 := s.favors.offer_key(s.favors.board[0])
	s.favors.take_note(0)
	t.check(s.jobs.is_active(k2), "taken: it's on the clipboard")


func test_one_favor_per_person(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_choosing(s)
	for d in 30:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
		s.favors.morning()
		while s.favors.notes_up() > 0:
			s.favors.take_note(0)
		var per := {}
		for k: String in s.jobs.order:
			if s.jobs.is_active(k) and str(s.jobs.def(k)["type"]) == "townsfolk":
				var p := s.favors.person_of(k)
				per[p] = int(per.get(p, 0)) + 1
		for p: String in per:
			if int(per[p]) > 1:
				t.check(false, "%s has %d favors open on day %d" % [p, per[p], d])
				return
	var someone := ""
	for k: String in s.jobs.order:
		if s.jobs.is_active(k) and str(s.jobs.def(k)["type"]) == "townsfolk":
			someone = s.favors.person_of(k)
	# M0 fix 2: the month must really have had favors to take, or the test
	# proved nothing.
	t.check(someone != "", "setup: someone has a favor open after a month of taking every note")
	t.equal(s.favors.ask_offer(someone), "", "someone waiting on a favor doesn't ask another")


func test_found_before_the_favor(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	_choosing(s)
	s.favors.morning()
	var key := ""
	for k: String in s.favors.lost:
		key = k
	t.check(key != "", "a lost thing is out in the park before anyone asks: %s" % key)
	if key == "":
		return
	var item := str(s.favors.lost[key]["item"])
	t.check(s.favors.pick_lost(key), "found on the trail")
	t.check(s.favors.item_label(item).begins_with("Someone's"), "named %s" % s.favors.item_label(item))
	var owner := s.favors._offer_person_by_key(key)
	t.check(s.talking.talk_options(owner).any(func(o: Dictionary) -> bool: return str(o["id"]) == "claim:" + item), "talking to %s offers to give it back" % owner)
	s.talking.answer_talk(owner, "claim:" + item)
	s.jobs.update(true)
	t.check(s.jobs.is_done(key), "the favor joins already part-done, and finishes")


func test_the_station_board_and_the_radio(t: TestCase) -> void:
	var s := TestCase.new_session()
	_choosing(s)
	s.jobs.debug_finish("station_shipshape")
	s.jobs.update(true)
	t.check(not s.jobs.known.has("spruce_gate"), "the Chief's next job doesn't join by itself")
	var i := -1
	for j in s.jobs.offers.size():
		if str(s.jobs.offers[j].get("id", "")) == "spruce_gate":
			i = j
	t.check(i >= 0, "it's pinned on the station note board")
	t.check(s.jobs.offer_text(i).contains(s.content.text("fv_take_or_leave")), "Take it or Leave it")
	s.jobs.answer_offer(i, true)
	t.check(s.jobs.is_active("spruce_gate"), "taken: on the clipboard")


func test_the_station_is_in_reach(t: TestCase) -> void:
	var s := TestCase.new_session()
	TestCase.put(s, {"map": Home.STATION})
	var chest: Inventory = s.structures.chests[Home.STATION]
	var before := s.crafting.have("planks")
	chest.add("planks", 3)
	t.equal(s.crafting.have("planks"), before + 3, "the chest's planks count anywhere in the station, not only at the workbench")
	s.crafting._take("planks", before + 3)
	t.equal(s.crafting.have("planks"), 0, "and are used from where they sit")
	TestCase.put(s, {"map": Place.PARK})
	t.equal(s.crafting.have("planks"), s.backpack.count("planks"), "outdoors only the pack counts")


func test_hearts_read_the_same_everywhere(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var per := s.tuning.integer("friendship.points_per_heart")
	t.equal(Hearts.gain_words(s, per, "teo"), "a heart with Teo", "a heart's worth, in words")
	t.equal(Hearts.gain_words(s, per / 2, "teo"), "about half a heart with Teo", "half a heart's worth")
	s.town.friendship["nell"] = per * 2 + per / 2
	t.equal(Hearts.quarters(s, "nell"), 2, "the next heart drawn half full")
	var row := Hearts.row(s, "nell", 6)
	t.equal(row.get_child_count(), 10, "ten heart slots")
	var r := s.content.row("townsfolk", "nell")
	if bool(r.get("romance", false)):
		t.equal(s.town.cap("nell") / per, 8, "eight before dating, slots 9 and 10 locked")
	row.free()
	t.check(not s.favors.reward_words([{"kind": "friendship", "person": "teo", "n": 120}], "teo").contains("120"), "a favor's reward has no numbers")


func test_marks_saves_are_mended(t: TestCase) -> void:
	for n in [102, 103, 104, 105]:
		var s := _load_report(n)
		s.favors.auto_take = true
		for k: String in s.jobs.order.duplicate():
			if not s.jobs.is_active(k) or str(s.jobs.def(k)["type"]) != "townsfolk":
				continue
			# Every step must still be reachable: lost things out or held,
			# parcels waiting, people to hand things to.
			var steps: Array = s.jobs.def(k)["steps"]
			for i in steps.size():
				var stp: Dictionary = steps[i]
				if bool(s.jobs.check(k, i)["done"]):
					continue
				match str(stp["kind"]):
					"find_thing":
						var out := s.favors.lost.has(k) and not bool(s.favors.lost[k]["found"])
						t.check(out or s.crafting.have(str(stp["item"])) > 0 or s.favors._held_anywhere(str(stp["item"])), "#%d %s: the %s can still be found" % [n, k, stp["item"]])
					"give_to":
						var item := str(stp["item"])
						if str(s.content.row("items", item).get("kind", "")) == "favor":
							t.check(s.favors._held_anywhere(item) or s.favors.lost.has(k) or not bool(s.jobs._earlier_done(k, i)), "#%d %s: the %s for %s is somewhere" % [n, k, item, stp["person"]])
				break
	# #103: Teo's notebook and keys were taken on a day off without the
	# favors moving; now each is somewhere the ranger can get it.
	var m := _load_report(103)
	for item: String in ["song_notebook", "lost_keys"]:
		var somewhere := m.favors._held_anywhere(item)
		for k: String in m.favors.lost:
			if str(m.favors.lost[k]["item"]) == item:
				somewhere = true
		t.check(somewhere, "#103: the %s is back where it can be handed over" % item)
