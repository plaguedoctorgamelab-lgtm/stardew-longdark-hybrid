extends RefCounted
## 0.10.38, Simple Talk: one "!" sign for favors, one thing said a day, a
## short row. Replays the save from tracker #147 (Bev with "...", who talked
## about a cat nobody had mentioned).


func _session() -> GameSession:
	var s := TestCase.new_session()
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_147.json"))
	s.from_dict(rep["save"])
	s.debug_set_time(12 * 60)
	s.enter_town()
	return s


func _listen(s: GameSession) -> Array:
	var said := [""]
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: said[0] = str(d.get("text", "")))
	return said


## Simple Talk is on in the game's tuning.
func test_simple_is_on(t: TestCase) -> void:
	var s := _session()
	t.check(s.simple_talk(), "talk.simple is on")


## The only sign is "!", and only for a favor.
func test_only_favor_signs(t: TestCase) -> void:
	var s := _session()
	for p: String in s.town.people:
		var why := s.meet.sign_reason(p)
		t.check(why in ["", "favor_ask", "favor_step"], p + " signs only for a favor (" + why + ")")
		t.check(s.meet.sign_of(p) in ["", "need"], p + " has no \"...\"")


## Bev says one thing: no odd things (the cat), no queue of extras.
func test_bev_says_one_thing(t: TestCase) -> void:
	var s := _session()
	var said := _listen(s)
	s._talk_to("bev")
	t.check(said[0] != "", "Bev says something")
	t.check(not said[0].to_lower().contains("cat"), "no cat out of nowhere: " + said[0])
	t.check(not said[0].contains("\n\n"), "one thing, not a list: " + said[0])
	t.check(not said[0].contains("{"), "no raw placeholders")
	s.cancel_talk()


## A favor to ask is the one thing said, and its card follows.
func test_favor_is_the_line(t: TestCase) -> void:
	var s := _session()
	s.town.friendship["gus"] = s.tuning.integer("friendship.points_per_heart") * 2
	t.check(s.favors.ask_offer("gus") != "", "Gus has a favor to ask")
	t.equal(s.meet.sign_of("gus"), "need", "his \"!\" shows")
	var said := _listen(s)
	s._talk_to("gus")
	t.equal(said[0], s.content.text("te_favor_lead"), "the favor is what he says")
	t.check(s.favor_offer != "", "the card follows")
	s.cancel_talk()


## The row: favor step, Shop, Give…, Bye, and nothing else (Agnes keeps
## her research).
func test_short_row(t: TestCase) -> void:
	var s := _session()
	for p: String in ["bev", "gus", "agnes", "marge"]:
		s.convo.begin(p)
		for o: Dictionary in s.convo.row(p):
			var id := str(o["id"])
			t.check(not id in ["ask", "spendmenu"], p + "'s row has no " + id)
		s.convo.end()
	s.convo.begin("agnes")
	t.check(s.convo.row("agnes").any(func(o: Dictionary) -> bool: return o["id"] == "research"), "Agnes's research is in her row")
	s.convo.end()


## A second talk the same day is a short line and counts for nothing.
func test_second_talk(t: TestCase) -> void:
	var s := _session()
	s._talk_to("bev")
	s.cancel_talk()
	var pts := int(s.town.friendship.get("bev", 0))
	var said := _listen(s)
	s._talk_to("bev")
	t.check(said[0] != "", "a short line")
	t.equal(int(s.town.friendship.get("bev", 0)), pts, "no more friendship today")
	s.cancel_talk()


## Switched off, everything comes back (the "..." sign among it).
func test_switch_off_brings_it_back(t: TestCase) -> void:
	var s := _session()
	s.tuning.set_value("talk.simple", false)
	t.equal(s.meet.sign_reason("pip"), "odd", "Pip's odd thing signs again")
	s.tuning.set_value("talk.simple", true)
