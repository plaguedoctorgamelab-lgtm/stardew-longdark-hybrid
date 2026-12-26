extends RefCounted
## O4a piece a3 (O4 One Conversation Pipeline Spec): the talk bugs Mark has
## seen. #200 Hester's delivery favor never started; #177 its evening scene
## was in the shut bookshop, not her flat; #181 Agnes still talks about the
## library (it is the Historical Society now).


## Report #143's save on a Thursday (Mark's #200 day) at 10:00, in town,
## with Hester's delivery favor taken.
func _taken(t: TestCase) -> GameSession:
	var s := TestCase.new_session()
	s.from_dict(TestCase.upgraded(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_143.json"))))
	while s.town.weekday() != "thu":
		s.debug.skip_day()
	s.weather.today = ["clear", "clear", "clear"] as Array[String]
	s.debug.set_time(10 * 60)
	if not s.place.in_town():
		s.visit.enter_town()
	s.favors.answer("hester_delivery", true)
	t.check(s.jobs.is_active("hester_delivery"), "the favor is on the clipboard")
	return s


## Walks up to Quill & Cobweb's door at the meeting's time and presses X,
## as a player does.
func _at_the_door(s: GameSession) -> void:
	var pl := s.ledger.appointment("hester_delivery")
	s.debug.set_time(int(pl["at"]))
	if s.place.in_town_room():
		s.visit.leave_town_room()
	s.town.place_everyone()
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.places[Bookshop.PLACE]) + Vector2(0.5, 0.5)})
	s.hands.interact()


## #177: the meeting is in her flat, over the shop, as her other evenings
## are (spend_time's place for her), not in the shut shop.
func test_delivery_meets_in_her_flat(t: TestCase) -> void:
	var s := _taken(t)
	var pl := s.ledger.appointment("hester_delivery")
	t.equal(str(pl.get("place", "")), Bookshop.FLAT, "the appointment is in her flat")
	t.check(s.jobs.step_label("hester_delivery", 0).contains(str(s.content.row("town_places", Bookshop.FLAT)["name"])), "the clipboard says where: " + s.jobs.step_label("hester_delivery", 0))


## #200: at the time, X at the shop's door takes the ranger up to her; she
## is there, the favor's step is in her row, and it plays the scene and
## finishes the favor.
func test_delivery_can_be_done(t: TestCase) -> void:
	var s := _taken(t)
	_at_the_door(s)
	t.equal(s.place.town_room(), Bookshop.FLAT, "X at the door at the meeting's time: up to the flat")
	t.check(s.shops.people_in(s.place.town_room()).has("hester"), "Hester is in the room (%s)" % [s.shops.people_in(s.place.town_room()).keys()])
	t.check(s.ledger.meet_now("hester_delivery"), "the meeting is now and here")
	var a := s.convo.favor_action("hester")
	t.equal(str(a.get("id", "")), "meet:hester_delivery", "her row offers the favor's step")
	t.check(s.talking.at_best("hester"), "at her best setting, so the scene goes deeper")
	s.convo.begin("hester")
	s.talking.answer_row("hester", "meet:hester_delivery")
	var guard := 0
	while not s.talking.scene.is_empty() and guard < 20:
		s.talking.skip()
		guard += 1
	t.check(s.jobs.is_done("hester_delivery") or bool(s.jobs.step_checks.check("hester_delivery", 0)["done"]), "the favor's step is done")


## #200's cause: a keeper held in their own shut shop by a favor's meeting
## was left out of the room (only an open shop's keeper stood anywhere).
func test_a_keeper_held_after_hours_is_in_the_room(t: TestCase) -> void:
	var s := _taken(t)
	s.ledger.drop(s.ledger.appointment("hester_delivery"))
	var pl := s.ledger.book("hester", "favor:test", s.clock.absolute_day(), Bookshop.PLACE, 1140)
	pl["favor"] = "test"
	s.debug.set_time(1170)
	s.town.place_everyone()
	t.check(not s.town.is_open(Bookshop.PLACE), "the shop is shut")
	t.check(s.town.plan_here(Bookshop.PLACE), "a meeting holds her there")
	t.check(s.shops.people_in(Bookshop.PLACE).has("hester"), "she is in the room to meet")


## #181: nothing Agnes (or anyone) says aloud calls the Historical Society a
## library: her talk lines, everyone's, and the card she gives on meeting.
func test_nobody_says_library(t: TestCase) -> void:
	var s := TestCase.new_session()
	var bad: Array[String] = []
	for table in ["dialogue", "spoiler_dialogue"]:
		for r: Dictionary in s.content.rows(table):
			if str(r.get("text", "")).to_lower().contains("library"):
				bad.append(str(r["id"]))
	for id in ["intro_tk_agnes", "intro_tkt_agnes"]:
		if s.content.text(id).to_lower().contains("library"):
			bad.append(id)
	t.check(bad.is_empty(), "no spoken line says library: %s" % [bad])


## #181, Mark 21 Dec: the lab rewords the rest too: the town map's label,
## heart-scene narration and the present-day notes and hints. Old things
## (1958 paper stock, a book written years ago) keep the word.
func test_the_rest_says_historical_society(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.content.text("map_library"), "Historical Society", "the town map's label")
	var bad: Array[String] = []
	for r: Dictionary in s.content.rows("spoiler_heart_events"):
		if JSON.stringify(r.get("steps", [])).to_lower().contains("library"):
			bad.append(str(r["id"]))
	for id in ["fvnote_lyle_parcel"]:
		if s.content.text(id).to_lower().contains("library"):
			bad.append(id)
	for r: Dictionary in s.content.rows("spoiler_talk"):
		if str(r.get("hint", "")).to_lower().contains("library"):
			bad.append(str(r["id"]))
	t.check(bad.is_empty(), "no scene, note or hint says library: %s" % [bad])
