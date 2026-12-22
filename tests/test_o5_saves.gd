extends RefCounted
## O5 pieces s2 to s4 (D5): the old saves let go, loading reads plainly, and
## ids are checked. Nothing in the game's code patches a save from an older
## build; a save from before version 3 is refused in plain words.


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + sub))
	return out


## The functions and names that only served old saves are gone.
func test_no_old_save_code_is_left(t: TestCase) -> void:
	const GONE: Array[String] = ["legacy_", "_settle_placed", "var rearranged", "home.rearranged", "const LAYOUT", "func embed", "_clear_trees_off_trail",
		"_repair_knowledge", "_repair_pending", "_lost_stale", "_prune_lost", "_collected_but_lost", "walled_off", "jt_away_title",
		"func catch_up", "func repair()", "func take_down_unasked", "_convert_older", "_v1_to_v2", "_stores_to_facts"]
	for path in _scripts("res://scripts"):
		var src := FileAccess.get_file_as_string(path)
		for name in GONE:
			t.check(not src.contains(name), "%s still has %s" % [path, name])


## Nor does a comment say that something is there for an old save. Only the
## save system speaks of them: it refuses them.
func test_no_comment_speaks_of_old_saves(t: TestCase) -> void:
	var re := RegEx.create_from_string("(?i)\\b(old|older|earlier) (saves?|builds?|slot)\\b|\\bsaves? from before|kept by older")
	for path in _scripts("res://scripts"):
		if path.ends_with("save/save_system.gd"):
			continue
		var n := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			n += 1
			t.check(re.search(line) == null, "%s:%d: %s" % [path, n, line.strip_edges()])


## The words only an old save could bring up are gone too.
func test_no_words_for_old_saves(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in ["rg_walled_back", "home_rearranged", "jt_away_title", "jt_away_line"]:
		t.check(not s.content.has("text", id), "no text row %s" % id)


## A save from before version 3 is refused in plain words, never a crash,
## and its file is left alone.
func test_an_older_save_is_refused_clearly(t: TestCase) -> void:
	var path := "user://test_saves/o5_old.json"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	for v: int in [1, 2]:
		var was := JSON.stringify({"version": v, "seed": 7, "clock": {"day": 3, "season": 0, "year": 1, "minute": 600}, "pos": [30.5, 1440.5], "backpack": []})
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(was)
		f.close()
		var s := TestCase.new_session()
		s.save_path = path
		t.equal(s.load_game(), "msg_save_old", "version %d is refused" % v)
		t.check(s.content.text("msg_save_old").contains("Start a new game"), "and it says what to do: %s" % s.content.text("msg_save_old"))
		t.equal(FileAccess.get_file_as_string(path), was, "the old file is untouched")


## The playtest start is a real new game with the First Days opening done,
## the way a player's game is, not the opening from before it.
func test_the_playtest_start_has_the_first_days_done(t: TestCase) -> void:
	var s := TestCase.new_first_days_session()
	s.debug.sites_open_start(4242)
	t.check(s.first.on, "First Days is on")
	for k: String in FirstDays.CHAIN:
		t.check(s.jobs.is_done(k), "%s is done" % k)
	t.check(not s.jobs.known.has("station_shipshape"), "and the old first job is not there")
	t.check(s.first.night_seen, "the first night's picture doesn't come up later")


# --- s3: loading reads plainly -----------------------------------------------------

const O5_PATH := "user://test_saves/o5_part.json"


func _write(d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(O5_PATH.get_base_dir())
	var f := FileAccess.open(O5_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


func _fixture() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v3.json"))


## A save without a part it must have is refused with that part named. The
## game under way and the file are left as they were.
func test_a_save_missing_a_part_is_refused_and_named(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.save_path = O5_PATH
	var was := JSON.stringify(s.to_dict())
	var parts: Array = []
	var whole := _fixture()
	for block: String in whole:
		if block == "version":
			continue
		parts.append(block)
		if block != "facts":
			for key: String in whole[block]:
				parts.append(block + "." + key)
	parts.append_array(["park.money.wallet", "talking.meet.welcomed", "talking.slow.trip", "wellbeing.today.steps", "park.week.visitors"])
	t.check(parts.size() > 250, "%d parts tried" % parts.size())
	var like := s.to_dict()
	for part: String in parts:
		var d := whole.duplicate(true)
		var bits := part.split(".")
		var at: Dictionary = d
		for i in bits.size() - 1:
			at = at[bits[i]]
		at.erase(bits[-1])
		t.equal(SaveSystem.missing_part(d, like), part, "%s is missed" % part)
	for part: String in ["clock", "park.money.wallet"]:
		var d := whole.duplicate(true)
		var at: Dictionary = d["park"]["money"] if part != "clock" else d
		at.erase(part.get_slice(".", part.count(".")))
		_write(d)
		var before := FileAccess.get_file_as_string(O5_PATH)
		t.equal(s.load_game(), "msg_save_missing", "no %s: refused" % part)
		t.check(s.content.text("msg_save_missing", {"part": s.load_missing}).contains(part), "and the words name it: %s" % s.load_missing)
		t.equal(JSON.stringify(s.to_dict()), was, "the game under way is untouched")
		t.equal(FileAccess.get_file_as_string(O5_PATH), before, "and so is the file")
	_write(whole)
	t.equal(s.load_game(), "", "the whole one loads")


## Saved whole numbers come back whole and decimals stay decimals, wherever
## they are; the save handed in isn't changed.
func test_whole_numbers_come_back_whole(t: TestCase) -> void:
	var d: Dictionary = JSON.parse_string('{"a": 3, "b": [1, 2.5, {"c": -1}], "d": "4", "e": true, "f": null}')
	var w: Dictionary = SaveSystem.whole(d)
	t.equal(var_to_str(w), var_to_str({"a": 3, "b": [1, 2.5, {"c": -1}], "d": "4", "e": true, "f": null}), "each as it was")
	t.equal(typeof(d["a"]), TYPE_FLOAT, "the save itself is not changed")
	var s := TestCase.new_session()
	s.facts.add("near:bears", 3)
	s.jobs.draws_today["x"] = 2
	s.park.week["mood_sum"] = 1.5
	s.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.equal(typeof(s.facts.value("near:bears")), TYPE_INT, "a fact's count")
	t.equal(typeof(s.jobs.draws_today["x"]), TYPE_INT, "a job's")
	t.equal(s.park.week["mood_sum"], 1.5, "a mood keeps its half")


## A new game begun over one under way is the same as one begun fresh: each
## owner sets its own starting values.
func test_a_new_game_over_a_played_one_starts_clean(t: TestCase) -> void:
	var fresh := TestCase.new_first_days_session(6)
	var used := TestCase.new_first_days_session(9)
	used.from_dict(_fixture())
	used.debug.repair_all("hollow_giant", true)
	used.structures.light_stove("test_cabin", 60)
	used.new_game(6)
	t.equal(YearSim.first_difference(JSON.parse_string(JSON.stringify(fresh.to_dict())), JSON.parse_string(JSON.stringify(used.to_dict()))), "", "nothing of the played game is left")
