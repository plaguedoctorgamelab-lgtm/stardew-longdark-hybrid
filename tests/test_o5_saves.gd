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
