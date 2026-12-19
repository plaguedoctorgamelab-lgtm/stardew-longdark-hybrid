extends RefCounted
## O3a piece a3 (docs/O3 Split GameSession Spec.md; D3): one action language.
## What a row causes (rewards, on_add, the hidden extras' effects) is a list
## of actions {"kind": verb, ...}, done by session.actions; each owner
## registers its verbs, and every action in every table parses.


func _verbs_file() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/action_verbs.json"))


func _rules() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/content_rules.json"))


func test_one_reader_does_actions(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.actions != null, "the session has one Actions reader")
	var before := s.park.money.wallet
	s.actions.do({"kind": "money", "n": 25}, {"job": "", "card": {}})
	t.equal(s.park.money.wallet, before + 25, "an action is done")
	t.equal(s.actions.problems({"kind": "money", "n": 5}), [], "a known verb with its fields parses")
	t.check(not s.actions.problems({"kind": "frobnicate"}).is_empty(), "an unknown verb is named")
	t.check(not s.actions.problems({"kind": "money"}).is_empty(), "a missing field is named")
	t.check(not s.actions.problems({"n": 5}).is_empty(), "an action without a kind is named")


func test_the_verbs_list_matches_the_code(t: TestCase) -> void:
	var s := TestCase.new_session()
	var code := s.actions.verbs()
	code.sort()
	var listed: Array = (_verbs_file()["verbs"] as Dictionary).keys()
	listed.sort()
	t.equal(code, listed, "tools/action_verbs.json lists exactly the verbs the code registers")
	for v: String in listed:
		t.equal(s.actions.needs(v), Array(_verbs_file()["verbs"][v]["needs"]), "%s needs the fields the list says" % v)


func test_every_action_in_every_table_parses(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rules := _rules()
	var fields := 0
	var bad: Array = []
	for table: String in rules:
		for field: String in rules[table]:
			if not bool((rules[table][field] as Dictionary).get("actions", false)):
				continue
			fields += 1
			for r: Dictionary in s.content.rows(table):
				if not r.has(field):
					continue
				if not r[field] is Array:
					bad.append("%s/%s %s: not a list of actions" % [table, r.get("id", "?"), field])
					continue
				for a: Variant in r[field]:
					for p in s.actions.problems(a if a is Dictionary else {}):
						bad.append("%s/%s %s: %s" % [table, r.get("id", "?"), field, p])
	t.equal(fields, 8, "the action fields are marked in the rules")
	t.equal(bad, [], "every action parses")


func test_the_old_routines_are_gone(t: TestCase) -> void:
	var jobs := FileAccess.get_file_as_string("res://scripts/game/jobs.gd")
	t.check(not jobs.contains("func _give_more("), "the extras' effects are actions")
	var i := jobs.find("func _give(")
	var body := jobs.substr(i, jobs.find("\nfunc ", i + 1) - i) if i >= 0 else ""
	t.check(not body.contains("match "), "_give hands rewards to the actions, with no match of its own")
	t.check(not jobs.contains("on_add.has("), "on_add is a list of actions")


func test_on_add_marks_the_rumor(t: TestCase) -> void:
	var s := TestCase.new_session()
	var id := ""
	var lm := ""
	for r: Dictionary in s.content.rows("jobs"):
		for a: Dictionary in r.get("on_add", []):
			if str(a["kind"]) == "mark_rumor" and id == "":
				id = str(r["id"])
				lm = str(a["landmark"])
	t.check(id != "", "a job marks a rumor when it appears")
	s.rumors.erase(lm)
	s.jobs.add(id, "test")
	t.check(s.rumors.has(lm), "adding the job marks its rumor")


func test_a_reward_still_pays_and_says_so(t: TestCase) -> void:
	var s := TestCase.new_session()
	var card := {"kind": "done", "key": "x", "lines": [], "more": "", "unlocked": [], "map": []}
	var before := int(s.skills.xp.get("surveying", 0))
	var line := s.actions.do({"kind": "xp", "skill": "surveying", "n": 3}, {"job": "", "card": card})
	t.check(line != "", "the reward says what it gave")
	t.equal(int(s.skills.xp.get("surveying", 0)), before + 3, "and gives it")
	line = s.actions.do({"kind": "unlock", "what": "catalog"}, {"job": "", "card": card})
	t.check(s.jobs.unlocks.has("catalog"), "an unlock unlocks")
