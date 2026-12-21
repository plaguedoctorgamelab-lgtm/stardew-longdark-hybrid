extends RefCounted
## O4c piece c3: no character names in code. What is special about someone
## is a flag in the people table (townsfolk.flags), read through Town.who and
## Town.marked; the town's three flag stores (talking.flags, the heart
## events' flags, festivals.done) are facts.


func _scripts(dir: String, out: Array) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		if d != "debug":   # the F1 panel, as check_rules leaves it out
			_scripts(dir.path_join(d), out)


## Names in code reads 0 (the scan in check_rules.py, here too).
func test_no_script_names_a_townsperson(t: TestCase) -> void:
	var s := TestCase.new_session()
	var files: Array = []
	_scripts("res://scripts", files)
	var named: Array[String] = []
	for f: String in files:
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for i in lines.size():
			var code := lines[i].get_slice("#", 0)
			for id: String in s.content.ids("townsfolk"):
				if code.contains("\"%s\"" % id):
					named.append("%s:%d" % [f.get_file(), i + 1])
	t.equal(named, [] as Array[String], "no script names a townsperson")


## Every flag the code asks about is held by someone in the people table.
func test_every_flag_asked_is_held(t: TestCase) -> void:
	var s := TestCase.new_session()
	var files: Array = []
	_scripts("res://scripts", files)
	var asked := {}
	var re := RegEx.create_from_string("(?:who|marked\\([^,()]+(?:\\([^)]*\\))?|flagged\\(c, [^,]+|flag_holder\\(c)(?:, |\\()\"(\\w+)\"\\)")
	for f: String in files:
		for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(f)):
			asked[m.get_string(1)] = f.get_file()
	t.check(asked.size() >= 15, "the code asks about the people table's flags (%d)" % asked.size())
	for flag: String in asked:
		t.check(s.town.who(flag) != "", "%s (asked in %s) is held by someone" % [flag, asked[flag]])


## The flags say what the old names said.
func test_the_flags_stand_for_what_the_names_did(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.town.who("mayor"), "lyle", "the mayor")
	t.equal(s.town.who("bookseller"), s.shops.keeper(Bookshop.PLACE), "the bookseller keeps the bookshop")
	t.equal(s.town.who("postmaster"), "dot", "the postmaster, who works the post office counter")
	t.check(s.town.marked("pip", "child") and not s.town.marked("wren", "child"), "Pip is the child")
	t.equal(s.shops.first_name("lyle"), str(s.content.row("townsfolk", "lyle")["name"]), "the mayor goes by his full name")
	t.check(not s.town.may_be("pip", "park", 9 * 60), "a child is never on a trip in the park")


## The town's three flag stores are facts now.
func test_town_flags_are_facts(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(not "flags" in s.talking and not "flags" in s.life and not "done" in s.festivals, "no store of their own")
	s.talking.set_flag("tip_tt")
	s.life.set_flag("archive")
	t.check(s.facts.has(Talking.FLAG + "tip_tt") and s.talking.has_flag("tip_tt"), "a talk flag is a fact")
	t.check(s.facts.has(HeartEvents.FLAG + "archive") and s.life.has_flag("archive"), "a heart event's flag is a fact")
	t.check(s.conditions.test("heart_flag:archive"), "and the condition reads it")
	var d := s.to_dict()
	t.check(not (d["talking"] as Dictionary).has("flags") and not (d["life"] as Dictionary).has("flags") and not (d["festivals"] as Dictionary).has("done"), "saved with the facts, not in their blocks")


## An older save's three stores come into Facts, every flag kept.
func test_old_town_stores_load(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d := s.to_dict()
	d["talking"]["flags"] = ["tip_tt", "gz:renamed"]
	d["life"]["flags"] = ["archive", "hester_key"]
	d["festivals"]["done"] = {"midsummer:1:gave": "berries", "samhain:1:sweets0": true}
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	for k: String in ["tip_tt", "gz:renamed"]:
		t.check(s2.talking.has_flag(k), "talk flag %s kept" % k)
	for k: String in ["archive", "hester_key"]:
		t.check(s2.life.has_flag(k), "heart flag %s kept" % k)
	t.equal(s2.facts.value(Festivals.DONE + "midsummer:1:gave"), "berries", "a festival's choice kept")
	t.check(s2.facts.has(Festivals.DONE + "samhain:1:sweets0"), "and what was done")
