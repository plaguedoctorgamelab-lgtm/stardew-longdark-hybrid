extends RefCounted
## 0.10.42: Mark's tracker items #151-#154, replayed from his saves.


func _load(n: int) -> GameSession:
	var s := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_%d.json" % n))
	s.from_dict(TestCase.upgraded(d))
	return s


## #151: going up to Hester's flat at 9:40 am doesn't say it's too late.
func test_hester_flat_not_too_late(t: TestCase) -> void:
	var s := _load(151)
	t.equal(s.clock.minute, 580, "9:40 am, as reported")
	t.check(s.town.can_visit(Bookshop.FLAT), "Hester is home and it's visiting hours")
	var line := s.visit.place_line(Bookshop.FLAT)
	t.check(not line.contains("too early"), "the flat's line isn't 'too late' (%s)" % line)


## #152: Hester's delivery meeting at 7 pm doesn't open the shop, but the
## ranger can still go in for it.
func test_meeting_does_not_open_the_shop(t: TestCase) -> void:
	var s := _load(152)
	t.equal(s.clock.minute, 1160, "7:20 pm, as reported")
	t.check(not s.town.is_open(Bookshop.PLACE), "Quill & Cobweb is shut after 7")
	t.check(s.town.plan_here(Bookshop.PLACE), "but Hester waits inside for the delivery")
	t.check(not s.visit.place_line(Bookshop.PLACE).contains(": open"), "the door doesn't say open")
	s.clock.minute = 1260
	t.check(not s.town.plan_here(Bookshop.PLACE), "after the meeting nobody waits")
	s.clock.minute = 700
	t.check(s.town.is_open(Bookshop.PLACE), "and in the day it opens as usual")


## #153: a Spend-time favor leaves no thank-you waiting for later.
func test_spend_favor_no_thanks_later(t: TestCase) -> void:
	var s := _load(152)
	s.ledger.thanks_due.erase("hester")
	s.talking._on_favor_done("hester_delivery")
	t.check(not s.ledger.thanks_due.has("hester"), "no thanks due after an evening together")


## #153: Hester's after-closing scene waits for another day after an
## evening spent with her.
func test_heart_scene_waits_after_spend(t: TestCase) -> void:
	var s := _load(153)
	s.talking.spent.erase("hester")
	s.ledger.plans.clear()
	s.visit.enter_town()
	var p: Vector2i = s.town.places["quill_cobweb"]
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(p) + Vector2(0.5, 0.5)})
	var before := s.life.due()
	s.talking.spent["hester"] = s.clock.absolute_day()
	var after := s.life.due()
	t.check(not after.begins_with("he_hester"), "no Hester scene the evening you spent with her (before: %s, after: %s)" % [before, after])


## #154: litter picked on a day off still counts for Spruce Up the Gate.
func test_day_off_litter_counts(t: TestCase) -> void:
	var s := _load(154)
	t.check(s.wellbeing.is_rest_day(), "a day off, as reported")
	t.check(s.jobs.is_active("spruce_gate"), "Spruce Up the Gate is on the clipboard")
	var at := s.jobs._where("spruce_gate", "place:gate")
	var tile := Vector2i(at)
	s.park.litter[tile] = 1
	s.park_work.pick_litter(tile)
	t.equal(int(s.jobs.known["spruce_gate"]["counts"].get("0", 0)), 1, "the pick counts")
	s.jobs.event("talk", {"person": "wren"})
	t.check(not bool(s.jobs.known["spruce_gate"].get("finished", false)), "and nothing finishes on the day off")
