extends RefCounted
## 0.10.32 (tracker #146): Bev had news, not a favor; her news was about
## herself; and nothing in the talk said what her open favor was.


func _session() -> GameSession:
	var s := TestCase.new_session()
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_report_146.json"))
	s.from_dict(rep["save"])
	s.debug_set_time(10 * 60)
	s.enter_town()
	return s


## Nobody gossips to someone about a favor done for them.
func test_no_news_about_themselves(t: TestCase) -> void:
	var s := _session()
	for i in 6:
		var line := s.talking.news_line("bev")
		t.check(not line.contains("did Bev"), "Bev never hears about her own favor (%s)" % line)


## Doing Bev's favor, she reminds you what it was, once a day.
func test_open_favor_reminder(t: TestCase) -> void:
	var s := _session()
	t.equal(s.favors.open_favor_of("bev"), "bev_settle_it", "Settle It is open")
	var said: Array[String] = []
	s.townsperson_spoke.connect(func(d: Dictionary) -> void: said.append(str(d.get("text", ""))))
	s._talk_to("bev")
	t.check(said.size() > 0 and said[-1].contains("Settle It") and said[-1].contains("flood"), "the reminder, in her words: " + (said[-1] if said.size() > 0 else ""))
	s.cancel_talk()
	s._talk_to("bev")
	t.check(not said[-1].contains("Any luck"), "only once a day")
