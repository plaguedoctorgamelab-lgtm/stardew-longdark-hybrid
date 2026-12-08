extends RefCounted
## 0.10.35 (tracker #147): someone with a sign says everything at once, most
## important first (a favor, something odd, news), and then the sign is down.


func _session() -> GameSession:
	var s := TestCase.new_session()
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_147.json"))
	s.from_dict(rep["save"])
	s.debug_set_time(12 * 60)
	s.enter_town()
	return s


## One talk hears it all: the sign is down afterwards, odd before news.
func test_one_talk_says_it_all(t: TestCase) -> void:
	var s := _session()
	s.tuning.set_value("talk.simple", false)   # the full talk (Simple Talk off)
	var said := [""]
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: said[0] = str(d.get("text", "")))
	for p: String in ["pip", "wren", "hester", "dot", "gus"]:
		t.check(s.meet.sign_of(p) != "", p + " has a sign")
		s._talk_to(p)
		s.cancel_talk()
		t.equal(s.meet.sign_of(p), "", p + "'s sign is down after one talk")
	t.check(not said[0].contains("{"), "no raw placeholders")
	s._talk_to("pip")
	s.cancel_talk()


## Odd before news, in the sign and in the talk.
func test_odd_comes_before_news(t: TestCase) -> void:
	var s := _session()
	s.tuning.set_value("talk.simple", false)   # the full talk (Simple Talk off)
	t.equal(s.meet.sign_reason("pip"), "odd", "Pip's sign is for the odd thing, not the news")
	var said := [""]
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: said[0] = str(d.get("text", "")))
	s._talk_to("pip")
	var odd_at: int = said[0].find("SUN BENCH")
	var news_at: int = said[0].find("You opened")
	t.check(odd_at >= 0 and news_at > odd_at, "the bench first, then the news: " + said[0])


## A favor to ask comes first of all.
func test_favor_first(t: TestCase) -> void:
	var s := _session()
	s.town.friendship["gus"] = s.tuning.integer("friendship.points_per_heart") * 2
	t.check(s.favors.ask_offer("gus") != "", "Gus has a favor to ask at 2 hearts")
	t.equal(s.meet.sign_of("gus"), "need", "the \"!\" shows")
	var said := [""]
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: said[0] = str(d.get("text", "")))
	s._talk_to("gus")
	var lead := s.content.text("te_favor_lead")
	var at: int = said[0].find(lead)
	t.check(at >= 0, "the favor is asked")
	t.check(said[0].find("Old Cabin") < 0 or said[0].find("Old Cabin") > at, "before any news")
	t.check(s.favor_offer != "", "the favor's choice follows")
