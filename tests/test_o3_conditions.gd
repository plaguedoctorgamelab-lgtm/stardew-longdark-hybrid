extends RefCounted
## O3a piece a1 (docs/O3 Split GameSession Spec.md, D3): one Conditions
## reader. Each owner registers its own heads; every condition in every
## table parses.


func _heads_file() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/condition_heads.json"))


func _rules() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/content_rules.json"))


func test_one_reader_reads_the_shared_format(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.conditions
	t.check(c != null, "the session has one Conditions reader")
	t.check(c.test(""), "an empty condition holds")
	t.check(c.test("always"), "always")
	t.check(not c.test("never"), "never")
	t.check(c.test("season:spring"), "a new game is in spring")
	t.check(not c.test("not:season:spring"), "not: turns an atom round")
	t.check(c.test("never and never or always"), "and binds tighter than or")
	t.check(not c.test("always and never"), "and needs both")
	t.equal(c.problems("season:spring and job_done:station_shipshape"), [], "known heads parse")
	var p := c.problems("season:spring and frobnicate:x")
	t.equal(p.size(), 1, "an unknown head is a problem")
	t.check(p.size() == 1 and "frobnicate" in str(p[0]), "the problem names the head: %s" % [p])


func test_the_heads_list_matches_the_code(t: TestCase) -> void:
	var s := TestCase.new_session()
	var want: Array = _heads_file()["heads"].keys()
	want.sort()
	var have := s.conditions.heads()
	have.sort()
	t.equal(have, want, "tools/condition_heads.json lists exactly the registered heads")


func test_every_condition_in_every_table_parses(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rules := _rules()
	var fields := 0
	var bad: Array = []
	for table: String in rules:
		for field: String in rules[table]:
			var f: Dictionary = rules[table][field]
			var inner: Array = f.get("condition_in", [])
			if not bool(f.get("condition", false)) and inner.is_empty():
				continue
			fields += 1
			for r: Dictionary in s.content.rows(table):
				if not r.has(field):
					continue
				if bool(f.get("condition", false)):
					for p in s.conditions.problems(str(r[field])):
						bad.append("%s/%s %s: %s" % [table, r.get("id", "?"), field, p])
				var vals: Array = r[field] if r[field] is Array else [r[field]]
				for v: Variant in vals:
					if v is Dictionary:
						for k: String in inner:
							for p in s.conditions.problems(str((v as Dictionary).get(k, ""))):
								bad.append("%s/%s %s.%s: %s" % [table, r.get("id", "?"), field, k, p])
	t.equal(fields, 17, "the condition fields are marked in the rules")
	for p in s.conditions.problems(str(s.tuning.value("town.opens_when"))):
		bad.append("tuning town.opens_when: %s" % p)
	t.equal(bad, [], "every condition parses")


func test_the_old_readers_are_gone(t: TestCase) -> void:
	var gone := {
		"res://scripts/game/jobs.gd": "func cond(",
		"res://scripts/game/far_sites.gd": "func shows(",
		"res://scripts/town/talking.gd": "func _cond(",
		"res://scripts/town/weird.gd": "func detail_on(",
		"res://scripts/town/archive.gd": "func _unlocked(",
	}
	for path: String in gone:
		t.check(not FileAccess.get_file_as_string(path).contains(gone[path]), "%s has no %s" % [path.get_file(), gone[path]])


func test_moved_rows_mean_what_they_meant(t: TestCase) -> void:
	var s := TestCase.new_session()
	var c := s.conditions
	# Town details: a list of seasons or weathers is an "or".
	t.check(c.test("season:spring or season:summer"), "spring is spring or summer")
	s.clock.season = 2
	t.check(not c.test("season:spring or season:summer"), "autumn is neither")
	t.check(c.test("dry") == not (s.current_weather() in ["rain", "storm", "snow", "blizzard"]), "dry is no rain or snow")
	# Talk's landmark_known: mapped, or its site open.
	t.check(not c.test("landmark_known:kettle_pond"), "an unknown pond is not known")
	s.sites.sites_open["kettle_pond"] = true
	t.check(c.test("landmark_known:kettle_pond"), "an open site's landmark is known")
	# Agnes's research: a site open, a landmark mapped, a topic heard.
	t.check(c.test("site_open:kettle_pond"), "site_open")
	t.check(not c.test("topic:old_bridge"), "an unheard topic")
	s.talking.topics["old_bridge"] = 1
	t.check(c.test("topic:old_bridge"), "a heard topic")


## A released session is freed: the heads hold the session, so release()
## must let them go, or every game is kept and a full run runs out of
## memory (O3a a1, found by the full run).
func test_a_dropped_session_is_freed(t: TestCase) -> void:
	var w := _made_and_dropped()
	t.check(w.get_ref() == null, "a session nobody holds is freed")
	t.check(t_quiet, "a released session's conditions hold nothing")


var t_quiet := false


func _made_and_dropped() -> WeakRef:
	var s := TestCase.new_session()
	s.release()
	# A view still drawing it reads nothing, and says nothing (full run, O3a a1).
	t_quiet = not s.conditions.test("season:spring") and s.conditions.problems("") == []
	return weakref(s)
