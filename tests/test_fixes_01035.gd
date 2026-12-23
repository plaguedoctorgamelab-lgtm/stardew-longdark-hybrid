extends RefCounted
## 0.10.35 (tracker #147): someone with a sign says everything at once, most
## important first (a favor, something odd, news), and then the sign is down.


func _session() -> GameSession:
	var s := TestCase.new_session()
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_147.json"))
	s.from_dict(TestCase.upgraded(rep["save"]))
	s.debug.set_time(12 * 60)
	s.visit.enter_town()
	return s


## A favor to ask comes first of all.
func test_favor_first(t: TestCase) -> void:
	var s := _session()
	s.town.friendship["gus"] = s.tuning.integer("friendship.points_per_heart") * 2
	t.check(s.favors.ask_offer("gus") != "", "Gus has a favor to ask at 2 hearts")
	t.equal(s.talking.sign_of("gus"), "need", "the \"!\" shows")
	var said := [""]
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: said[0] = str(d.get("text", "")))
	s.talking._talk_to("gus")
	var lead := s.content.text("te_favor_lead")
	var at: int = said[0].find(lead)
	t.check(at >= 0, "the favor is asked")
	t.check(said[0].find("Old Cabin") < 0 or said[0].find("Old Cabin") > at, "before any news")
	t.check(s.talking.favor_offer != "", "the favor's choice follows")
