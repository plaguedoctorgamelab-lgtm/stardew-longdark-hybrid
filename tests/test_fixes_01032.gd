extends RefCounted
## 0.10.32 (tracker #146): Bev had news, not a favor; her news was about
## herself; and nothing in the talk said what her open favor was.


func _session() -> GameSession:
	var s := TestCase.new_session()
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_146.json"))
	s.from_dict(TestCase.upgraded(rep["save"]))
	s.debug.set_time(10 * 60)
	s.visit.enter_town()
	return s


## Nobody gossips to someone about a favor done for them.
func test_no_news_about_themselves(t: TestCase) -> void:
	var s := _session()
	for i in 6:
		var line := s.talking.town_news.news_line("bev")
		t.check(not line.contains("did Bev"), "Bev never hears about her own favor (%s)" % line)


