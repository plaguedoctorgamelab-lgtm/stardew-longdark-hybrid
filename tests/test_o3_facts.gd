extends RefCounted
## O3a piece a2 (docs/O3 Split GameSession Spec.md; D3): one Facts store.
## jobs.flags, year.flags and creatures.facts moved into session.facts, saved
## in its own block; a save from 0.11.22 loads with every flag kept.

const FIXTURE := "res://tests/fixtures/saves/v2.json"
const DIR := "user://test_saves/o3_facts/"


func _world(s: GameSession) -> Dictionary:
	return {"size": Vector2i(s.world.width, s.world.height), "ring_one_offset": s.world.ring_one_offset()}


func test_one_store_keeps_small_facts(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.facts != null, "the session has one Facts store")
	t.check(not s.facts.has("heron"), "nothing known yet")
	s.facts.put("heron", true)
	t.check(s.facts.has("heron") and s.facts.value("heron") == true, "a fact is kept")
	t.equal(s.facts.value("nobody", 7), 7, "an unknown fact gives the fallback")
	t.equal(s.facts.add("gord_met"), 1, "a count starts at one")
	t.equal(s.facts.add("gord_met", 2), 3, "and goes up")
	t.equal(s.facts.count("never_counted"), 0, "a count never made is 0")
	s.facts.erase("heron")
	t.check(not s.facts.has("heron"), "a fact can be let go")


func test_the_old_stores_are_gone(t: TestCase) -> void:
	var gone := {
		"res://scripts/game/jobs.gd": "var flags",
		"res://scripts/game/year.gd": "var flags",
		"res://scripts/living/creatures.gd": "var facts",
	}
	for path: String in gone:
		t.check(not FileAccess.get_file_as_string(path).contains("\n" + str(gone[path])), "%s has no %s" % [path, gone[path]])


## The systems read and write the one store.
func test_the_systems_use_the_store(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.facts.put("gord_met", 2)
	t.equal(s.creatures.fact("gord_met"), 2, "creatures read their counts from Facts")
	s.facts.put("rain_day", s.clock.absolute_day())
	t.check(s.conditions.test("rain_recent"), "the jobs read rain_day from Facts")
	s.facts.put("first_canoe", true)
	var ticked := false
	for row: Array in s.year.badges():
		if row[0] == "first_canoe":
			ticked = bool(row[1])
	t.check(ticked, "the year reads its firsts from Facts")


func test_facts_save_in_their_own_block(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.facts.put("heron", true)
	s.facts.put("bigfoot", 40)
	s.facts.add("near:bears", 3)
	var d := s.to_dict()
	t.check(d.has("facts"), "the save has a facts block")
	t.check(not (d["jobs2"] as Dictionary).has("flags"), "jobs save no flags of their own")
	t.check(not (d["year"] as Dictionary).has("flags"), "the year saves no flags of its own")
	t.check(not (d["creatures"] as Dictionary).has("facts"), "creatures save no facts of their own")
	var back := GameSession.new()
	back.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.check(back.facts.value("heron") == true, "a flag comes back")
	t.check(typeof(back.facts.value("bigfoot")) == TYPE_INT and int(back.facts.value("bigfoot")) == 40, "a day comes back whole")
	t.equal(back.facts.count("near:bears"), 3, "a count comes back")


## A save from 0.11.22 (its three stores) loads with every flag kept.
func test_an_old_save_keeps_every_flag(t: TestCase) -> void:
	var probe := TestCase.new_session()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var old_jobs: Dictionary = (d["jobs2"] as Dictionary).get("flags", {}).duplicate(true)
	t.check(not old_jobs.is_empty(), "the fixture carries job flags")
	t.check(not d.has("facts"), "the fixture is from before Facts")
	(d["year"] as Dictionary)["flags"] = {"heron": true, "bigfoot": 12.0}
	(d["creatures"] as Dictionary)["facts"] = {"gord_met": 2.0}
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR + "old.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	var res := SaveSystem.read(path, _world(probe))
	t.check(bool(res["ok"]), "the old save reads")
	var s := GameSession.new()
	s.from_dict(res["data"])
	for k: String in old_jobs:
		t.check(s.facts.has(k), "job flag %s kept" % k)
	t.check(s.facts.value("heron") == true, "a year flag kept")
	t.equal(int(s.facts.value("bigfoot")), 12, "a year day kept")
	t.equal(s.creatures.fact("gord_met"), 2, "a creature count kept")
