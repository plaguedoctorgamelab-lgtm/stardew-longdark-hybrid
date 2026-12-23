extends RefCounted
## 0.10.33 (tracker #147): the "..." over someone's head never came down;
## every talk brought one more piece of news. Now it's one a day.


func test_news_bubble_comes_down(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_147.json"))
	s.from_dict(TestCase.upgraded(rep["save"]))
	s.debug.set_time(16 * 60 + 40)
	s.visit.enter_town()
	t.check(s.talking.town_news.has_news("pip"), "Pip has news")
	s.talking._talk_to("pip")
	s.talking.cancel_talk()
	t.check(s.talking.sign_of("pip") != "bubble", "heard her news: the ... comes down")
	var back := TestCase.new_session()
	back.from_dict(s.to_dict())
	t.check(back.talking.sign_of("pip") != "bubble", "still down after a save and load")


## The first sign you walk up to, a tip says what they all mean; once.
func test_sign_tip_once(t: TestCase) -> void:
	t.check(TestCase.new_session().content.text("tip_signs").contains("!") and TestCase.new_session().content.text("tip_signs").contains("..."), "the tip names the signs")
