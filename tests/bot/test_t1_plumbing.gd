extends RefCounted
## Player Bot Spec, Stage 1 (TESTING_PLAN T1 items 1, 4, 5, 6): the events
## log, F9 reports carrying it, failure dumps that load, known failures that
## name a tracker item. The python side (an error line fails the run) is
## checked by tools/run_tests.py itself before every run.


func test_events_log_records_what_happens(t: TestCase) -> void:
	var g := GoldenPath.new(4101, "steady")
	g.run(1)
	var kinds := {}
	for e: Dictionary in g.s.events:
		kinds[str(e["kind"])] = true
		t.check(e.has("t") and str(e["t"]).begins_with("d"), "every event has a game time (%s)" % e)
	for k: String in ["travel", "step_done", "job_done", "day", "save", "talk", "sleep", "answer"]:
		t.check(kinds.has(k), "the log has a '%s' event (has %s)" % [k, kinds.keys()])
	t.check(g.s.events.size() <= GameSession.EVENTS_MAX, "the log keeps at most %d" % GameSession.EVENTS_MAX)


func test_events_log_is_capped(t: TestCase) -> void:
	var s := TestCase.new_first_days_session(4102)
	for i in GameSession.EVENTS_MAX + 50:
		s.log_event("test", str(i))
	t.equal(s.events.size(), GameSession.EVENTS_MAX, "the log drops the oldest past its cap")
	t.equal(str(s.events[-1]["detail"]), str(GameSession.EVENTS_MAX + 49), "the newest is kept")


func test_f9_report_carries_the_events(t: TestCase) -> void:
	var s := TestCase.new_first_days_session(4103)
	s.log_event("test", "planted")
	var st := ReportBox.state_of(s, "test")
	t.check(st.has("events"), "the F9 state has the events log")
	var found := false
	for e: Dictionary in st.get("events", []):
		found = found or str(e["detail"]) == "planted"
	t.check(found, "the planted event is in the report")


func test_failure_dump_is_written_and_loads(t: TestCase) -> void:
	var s := TestCase.new_first_days_session(4104)
	var b := Bot.new(s, 4104, "plumbing_dump")
	b.start()
	b.fail("planted failure")
	for f: String in ["save.json", "events.json", "actions.txt", "path.json", "repro.txt"]:
		t.check(FileAccess.file_exists(b.dump_dir + "/" + f), "the dump has %s" % f)
	var repro := FileAccess.get_file_as_string(b.dump_dir + "/repro.txt")
	t.check(repro.contains("planted failure") and repro.contains("seed: 4104"), "repro.txt says why and the seed")
	var g2 := TestCase.new_first_days_session(1)
	var msg := DebugPanel.load_test_failure(g2)
	t.check(msg.begins_with("Loaded"), "F1's Load test failure loads the newest dump (%s)" % msg)
	t.equal(g2.clock.minute, s.clock.minute, "the loaded save is the failure's moment")


func test_known_failures_name_a_tracker_item(t: TestCase) -> void:
	var raw := FileAccess.get_file_as_string("res://tests/known_failures.json")
	var list: Variant = JSON.parse_string(raw)
	t.check(list is Array, "tests/known_failures.json is a list")
	if list is Array:
		for e: Variant in list:
			t.check(e is Dictionary and str(e.get("test", "")) != "" and str(e.get("tracker_id", "")) != "", "each known failure names its test and a tracker item (%s)" % [e])
