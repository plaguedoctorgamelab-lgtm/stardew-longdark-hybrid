extends RefCounted
## Phase 4, 4a step 7: Townsfolk Favors.


func _town(s: GameSession) -> void:
	s.town_open = true
	for r: Dictionary in s.content.rows("townsfolk"):
		s.town.met[str(r["id"])] = true


func _fill(s: GameSession, item: String, n: int) -> void:
	s.backpack.add(item, n)


func _hand(s: GameSession, person: String, item: String) -> void:
	var want := s.jobs.pages.wants(person, item)
	s.talking._hand_over(person, item, want)


func test_each_favor_is_well_made(t: TestCase) -> void:
	var s := TestCase.new_session()
	var per := {}
	var live := s.content.rows("town_favors").filter(func(r: Dictionary) -> bool: return not bool(r.get("retired", false)))
	for r: Dictionary in live:
		per[str(r["from"])] = int(per.get(str(r["from"]), 0)) + 1
		t.check(str(r["offer"]) in ["board", "ask", "mail"], "%s comes by board, asking or mail" % r["id"])
	t.equal(live.size(), 29, "29 hand-written favors (26 reworked in Talking and Favors stage 4, Hester's two in 0.10.19, Marge's rope in 0.11.61)")
	for r: Dictionary in s.content.rows("townsfolk"):
		t.equal(int(per.get(str(r["id"]), 0)), 3 if str(r["id"]) == "marge" else 2, "two from %s (Marge three)" % r["id"])


func test_the_board_hands_out_its_notes(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	# Talking and Favors: the board fills a note or so a day, to four.
	s.favors.auto_take = false
	for i in 6:
		s.favors.morning()
	t.check(s.favors.notes_up() >= 3, "notes are pinned up: %d" % s.favors.notes_up())
	var text := s.favors.read_board()
	t.check(text.length() > 0, "reading the board: %s" % text)
	t.equal(s.favors.notes_up(), 0, "the notes are taken down")
	var tpl := 0
	var hand := 0
	for k: String in s.jobs.order:
		if s.jobs.is_active(k) and str(s.jobs.def(k)["type"]) == "townsfolk":
			if bool(s.jobs.known[k]["tpl"]):
				tpl += 1
			else:
				hand += 1
	t.check(tpl + hand >= 3, "the notes become favors: %d" % (tpl + hand))
	t.check(hand >= 1, "hand-written ones first")


func test_steps_count_in_order(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.jobs.add("wren_rumor_run", "board")
	s.jobs.event("talk", {"person": "wren", "topic": "old_bridge"})
	t.check(not bool(s.jobs.step_checks.check("wren_rumor_run", 2)["done"]), "telling Wren before asking Bev counts for nothing")
	s.jobs.event("talk", {"person": "bev", "topic": "old_bridge"})
	s.jobs.event("talk", {"person": "agnes", "topic": "old_bridge"})
	s.jobs.event("talk", {"person": "marge", "topic": "old_bridge"})
	s.jobs.event("talk", {"person": "wren", "topic": "old_bridge"})
	s.jobs.update(true)
	t.check(s.jobs.is_done("wren_rumor_run"), "Bev, Agnes and Marge, then Wren: done")


func test_asking_and_not_now(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	t.equal(s.favors.ask_offer("teo"), "teo_notebook", "Teo asks about his notebook")
	s.favors.answer("teo_notebook", false)
	t.equal(s.favors.ask_offer("teo"), "", "not now: he doesn't ask again this week")
	# Nothing from the board is taken meanwhile (one favor per person).
	s.favors.auto_take = false
	for i in 7:
		s.clock.start_next_day(s.tuning.integer("time.day_start_minute"))
	t.equal(s.favors.ask_offer("teo"), "teo_notebook", "a week on he asks again")
	s.favors.answer("teo_notebook", true)
	t.check(s.jobs.is_active("teo_notebook"), "yes: it's on the clipboard")
	var b: Dictionary = s.jobs.known["teo_notebook"]["blanks"]
	t.check(b.has("lost_x"), "the notebook is out on the trail")
	var tile := Vector2i(int(b["lost_x"]), int(b["lost_y"]))
	t.equal(s.favors.lost_at(tile), "teo_notebook", "lying where it fell, glinting (Talking and Favors)")
	t.check(s.jobs.pages.step_pos("teo_notebook", 0) != Vector2.INF, "with a mark near it on the map")
	t.check(s.favors.pick_lost("teo_notebook"), "picked up like a rock")
	s.jobs.update(true)
	t.check(bool(s.jobs.step_checks.check("teo_notebook", 0)["done"]), "found")
	_hand(s, "teo", "song_notebook")
	s.jobs.update(true)
	t.check(s.jobs.is_done("teo_notebook"), "and given back: done")


func test_the_parcel_and_the_mailbox(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.jobs.add("lyle_bunting", "board")
	s.visit.enter_town()
	s.visit.enter_town_room("town_hall")
	t.equal(s.boards.parcels_waiting().size(), 1, "the bunting waits on Dot's counter")
	t.check(s.boards.collect_parcel(false), "and is picked up there")
	t.equal(s.backpack.count("bunting"), 1, "the post office hands it over")
	s.visit.leave_town_room()
	_hand(s, "lyle", "bunting")
	s.jobs.update(true)
	t.check(s.jobs.is_done("lyle_bunting"), "brought to the mayor: done")


## M0 blocker (Mark's play test, 18 Dec): with a parcel favor and the
## bunting both waiting at the post office, one pickup ticked both collect
## steps; the bunting never reached the pack, nothing waited at Dot's counter
## any more (so X there got the mayor), and the favor could never finish.
func test_two_parcels_at_the_post_office_are_each_handed_over(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var pk := s.jobs.draw("fv_parcel", s.jobs.templates.candidates("fv_parcel")[0])
	t.check(pk != "", "a parcel favor is taken")
	s.jobs.add("lyle_bunting", "board")
	s.visit.enter_town()
	s.visit.enter_town_room("town_hall")
	t.equal(s.boards.parcels_waiting().size(), 2, "two things wait on the counter")
	t.check(s.boards.collect_parcel(false), "the first is picked up")
	t.equal(s.boards.parcels_waiting().size(), 1, "and the other still waits")
	t.check(s.boards.collect_parcel(false), "the second is picked up too")
	t.equal(s.backpack.count("bunting"), 1, "the bunting is in the pack")
	t.equal(s.backpack.count("parcel"), 1, "and so is the parcel")
	s.visit.leave_town_room()
	_hand(s, "lyle", "bunting")
	s.jobs.update(true)
	t.check(s.jobs.is_done("lyle_bunting"), "the bunting favor finishes")


func test_helping_at_a_shop(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.jobs.add("gus_hand", "asked")
	for i in 6:
		s.jobs.event("help", {"place": "carpentry", "n": 10})
	s.jobs.update(true)
	t.check(s.jobs.is_done("gus_hand"), "an hour at the carpentry: done")


func test_agnes_only_copies_the_page(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.jobs.add("agnes_archive", "asked")
	_fill(s, "journal_page_one", 1)
	_hand(s, "agnes", "journal_page_one")
	s.jobs.update(true)
	t.check(s.jobs.is_done("agnes_archive"), "shown to Agnes: done")
	t.equal(s.backpack.count("journal_page_one"), 1, "and the page comes back")


func test_favors_save_and_load(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.favors.morning()
	s.favors.answer("teo_notebook", false)
	var s2 := TestCase.new_session()
	s2.from_dict(s.to_dict())
	t.equal(s2.favors.notes_up(), s.favors.notes_up(), "the board's notes are saved")
	t.check(s2.favors.declined.has("teo_notebook"), "and who was told not now")


## Tracker #168/#169: Marge's keys favor was done, but her found keys were
## still remembered, so the keys found for Wren were offered to Marge
## ("Marge, are these yours?", and nothing happened) and Wren's note stayed
## up. A finished favor's found thing is forgotten now.
func _report(n: int) -> GameSession:
	var s := TestCase.new_session()
	s.from_dict(TestCase.upgraded(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))))
	return s


## Marge's favor is played through; then Wren loses keys too, and the ranger
## finds them before taking the favor.
func test_a_finished_favors_found_thing_is_forgotten(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var offers := {}
	for who: String in ["marge", "wren"]:
		for b: Dictionary in s.jobs.templates.candidates("fv_lost_thing"):
			if str(b["person"]) == who and str(b["item"]) == "lost_keys":
				offers[who] = b
	t.equal(offers.keys(), ["marge", "wren"], "both can lose their keys")
	var hers := s.jobs.draw("fv_lost_thing", offers["marge"])
	s.favors.put_out_lost(hers)
	t.check(s.favors.thing_out("lost_keys"), "Marge's keys are out")
	t.check(s.favors.pick_lost(hers), "and are found")
	_hand(s, "marge", "lost_keys")
	s.jobs.update(true)
	t.check(s.jobs.is_done(hers), "she has them back: done")
	t.check(not s.favors.lost.has(hers) and not s.favors.thing_out("lost_keys"), "and they are forgotten at once")
	var note := {"tpl": "fv_lost_thing", "blanks": offers["wren"], "up": s.clock.absolute_day()}
	s.favors.board.append(note)
	s.favors._put_out_for(note)
	t.check(s.favors.pick_lost(s.favors.offer_key(note)), "Wren's keys are found")
	t.equal(str(s.favors.owner_of("lost_keys").get("owner", "")), "wren", "they're Wren's keys")
	t.equal(s.favors.claim("marge", "lost_keys"), "", "Marge doesn't claim them")
	t.check(s.favors.claim("wren", "lost_keys") != "", "Wren does")
	t.check(not s.jobs.pages.wants("wren", "lost_keys").is_empty(), "and her favor wants them handed over")


func test_two_people_never_lose_the_same_thing(t: TestCase) -> void:
	var s := _report(168)
	for b: Dictionary in s.jobs.templates.candidates("fv_lost_thing"):
		if str(b.get("person", "")) != "wren":
			t.check(str(b.get("item", "")) != "lost_keys", "%s isn't offered as losing keys while Wren's are out" % b.get("person", ""))
