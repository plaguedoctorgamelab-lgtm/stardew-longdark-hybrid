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
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v%d.json" % SaveSystem.VERSION))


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
	parts.append_array(["park.money.wallet", "talking.meet.welcomed", "talking.slow.trip", "wellbeing.today.steps", "park.week.visitors", "park.week.mood_sum", "home_life.shelters.test_cabin"])
	t.check(parts.size() > 250, "%d parts tried" % parts.size())
	# Continue asks a session that has had no new game: it must miss as much.
	var unbegun := GameSession.new().to_dict()
	var like := s.to_dict()
	for part: String in parts:
		var d := whole.duplicate(true)
		var bits := part.split(".")
		var at: Dictionary = d
		for i in bits.size() - 1:
			at = at[bits[i]]
		at.erase(bits[-1])
		t.equal(SaveSystem.missing_part(d, like), part, "%s is missed" % part)
		t.equal(SaveSystem.missing_part(d, unbegun), part, "%s is missed by Continue" % part)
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


# --- s4: ids checked, and the numbered steps ----------------------------------------

## The sample saves: the kept one of this version, and those sent with reports.
func _samples() -> Dictionary:
	var out := {"now": _fixture()}
	for f in DirAccess.get_files_at("res://tests/fixtures/"):
		if f.ends_with(".json"):
			var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/" + f))
			var d: Dictionary = raw.get("save", raw)
			if d.has("session"):
				out[f] = TestCase.upgraded(d)
	return out


func _dropped(s: GameSession) -> Array:
	return s.events.filter(func(e: Dictionary) -> bool: return e["kind"] == "dropped").map(func(e: Dictionary) -> String: return e["detail"])


## Things the content no longer has are gone after the load, the rest is
## kept, the log names each, and the game runs on.
func test_ids_the_game_no_longer_has_are_dropped_and_logged(t: TestCase) -> void:
	var a := TestCase.new_session()
	a.town_open = true
	a.jobs.add("clear_old_road", "test")
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	var slots: Array = d["backpack"]["slots"]
	slots[0] = {"item": "stones", "count": 2}
	var kept: Variant = slots[0]
	slots[1] = {"item": "gone_item", "count": 4}
	d["structures"]["chests"]["ranger_station"][2] = {"item": "gone_item", "count": 1}
	d["structures"]["chests"]["gone_hut"] = []
	d["structures"]["progress"]["gone_hut"] = {"roof": 1}
	var job: Dictionary = (d["jobs"]["jobs"][-1] as Dictionary).duplicate(true)
	job["id"] = "gone_job"
	job["key"] = "gone_job"
	d["jobs"]["jobs"].append(job)
	d["jobs"]["pinned"] = "gone_job"
	d["town"]["friendship"]["gone_person"] = 40
	d["town"]["met"].append("gone_person")
	d["wardrobe"]["worn"]["hat"] = "gone_hat"
	d["quill"]["stock"].append("gone_book")
	var s := TestCase.new_session()
	s.from_dict(d)
	t.equal(s.backpack.slots[1], {}, "the item is gone, its slot empty")
	t.equal(str(s.backpack.slots[0]["item"]), str(kept["item"]), "what lay beside it is where it was")
	t.check(not s.jobs.known.has("gone_job") and s.jobs.known.has("clear_old_road"), "the job is gone, the others stay")
	t.equal(s.jobs.pinned, "", "and it isn't pinned")
	t.check(not s.structures.progress.has("gone_hut") and not s.structures.chests.has("gone_hut"), "the building is gone")
	t.check(not s.town.friendship.has("gone_person") and not s.town.met.has("gone_person"), "the person is gone")
	t.check(not s.wardrobe.worn.values().has("gone_hat"), "the hat is gone")
	t.check(not s.quill.stock.has("gone_book"), "the book is gone")
	var log := "\n".join(PackedStringArray(_dropped(s)))
	for id: String in ["gone_item", "gone_job", "gone_hut", "gone_person", "gone_hat", "gone_book"]:
		t.check(log.contains(id), "the log names %s" % id)
	for i in 30:
		s.process(1.0)
	s.jobs.update(true)
	s.debug.skip_day()
	t.equal(YearSim.round_trip_difference(s), "", "the game runs on and saves")


## The people the park hires and those who visit are checked too: one gone
## from the tables is let go, and the park's day runs without them (review
## of O5).
func test_staff_and_visitors_the_game_no_longer_has(t: TestCase) -> void:
	var a := TestCase.new_session()
	a.park.visitors.spawn("day_hiker", 2)
	a.park.visitors.spawn("day_hiker", 3)
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	t.equal((d["park"]["parties"] as Array).size(), 2, "two parties in the park")
	d["park"]["parties"][0]["kind"] = "gone_visitor"
	d["park"]["lost"] = {"party": d["park"]["parties"][0]["id"], "center": [30.0, 1440.0], "place": "gate", "since": 0}
	d["park"]["schedule"].append({"minute": 700, "kind": "gone_visitor", "size": 2, "home": "", "nights": 0})
	var real := str(a.content.rows("staff_people")[0]["id"])
	var role := str(a.content.rows("staff_people")[0]["suits"])
	d["park"]["staff"] = [{"person": "gone_helper", "role": role, "assigned": [], "off": false, "from": 0},
		{"person": real, "role": role, "assigned": [], "off": false, "from": 0}]
	d["park"]["board"] = ["gone_helper"]
	d["park"]["mess_nights"]["gone_site"] = 2
	var s := TestCase.new_session()
	s.from_dict(d)
	t.equal(s.park.visitors.parties.size(), 1, "the party is gone, the other stays")
	t.check(s.park.visitors.lost.is_empty(), "nobody looks for a party that is gone")
	t.equal(s.park.office.staff.map(func(st: Dictionary) -> String: return str(st["person"])), [real], "the helper is gone, the other stays")
	t.equal(s.park.office.board, [], "and off the board")
	var log := "\n".join(PackedStringArray(_dropped(s)))
	for id: String in ["gone_visitor", "gone_helper", "gone_site"]:
		t.check(log.contains(id), "the log names %s" % id)
	s.debug.skip_day()
	t.equal(YearSim.round_trip_difference(s), "", "the park runs on and saves")


## The check may never take what the game still has.
func test_nothing_known_is_dropped(t: TestCase) -> void:
	var c := TestCase.new_session().content
	var n := 0
	for f: String in _samples():
		n += 1
		t.equal(SaveSystem.drop_unknown(SaveSystem.whole(_samples()[f]), c), [], "%s keeps everything" % f)
	t.check(n > 30, "%d saves read" % n)
	# Names that are in no table but are the game's own.
	var s := TestCase.new_session()
	s.ledger.book("bev", "walk", 3, "", 600, "forest_edge")
	s.park.visitors.spawn("campers", 2, "cabin", 1)
	s.travel.visits["bridge"] = 1
	t.equal(SaveSystem.drop_unknown(SaveSystem.whole(JSON.parse_string(JSON.stringify(s.to_dict()))), c), [], "nor a plan at the forest's edge, the cabin's guests or the bridge")


## Every place in the table is a place a save has.
func test_the_id_table_names_real_places(t: TestCase) -> void:
	var d := TestCase.new_session().to_dict()
	for r: Array in SaveSystem.ID_PLACES:
		var bits := str(r[1]).split(".")
		t.check(SaveSystem.ID_KINDS.has(r[0]), "%s is a kind" % r[0])
		t.check(d.has(bits[0]) and (d[bits[0]] as Dictionary).has(bits[1]), "%s is in a save" % r[1])
	for kind: String in SaveSystem.ID_KINDS:
		for table: String in SaveSystem.ID_KINDS[kind]:
			t.check(not TestCase.new_session().content.rows(table).is_empty(), "%s is a table" % table)


## The pattern for the next change to the save (D5). Here a made-up next
## version renames the clock's minute; a real one adds its step to SaveSystem.steps
## the same way and keeps this version's fixture.
func test_a_numbered_step_upgrades_the_fixture(t: TestCase) -> void:
	var step := func(d: Dictionary) -> void:
		d["clock"]["minutes"] = d["clock"]["minute"]
		d["clock"].erase("minute")
	var now := SaveSystem.VERSION
	var was := _fixture()
	var d := _fixture()
	t.check(SaveSystem.upgrade(d, now + 1, {now: step}), "this version goes through the step")
	t.equal(int(d["version"]), now + 1, "and is the next")
	t.equal(d["clock"]["minutes"], was["clock"]["minute"], "with the minute under its new name")
	t.check(not d["clock"].has("minute"), "and not the old")
	d["clock"]["minute"] = d["clock"]["minutes"]
	d["clock"].erase("minutes")
	d["version"] = was["version"]
	t.equal(YearSim.first_difference(was, d), "", "and nothing else changed")
	var five := _fixture()
	var seen: Array[int] = []
	t.check(SaveSystem.upgrade(five, now + 2, {now + 1: func(_d: Dictionary) -> void: seen.append(2), now: func(_d: Dictionary) -> void: seen.append(1)}), "two steps")
	t.equal(seen, [1, 2] as Array[int], "each in turn")
	t.check(not SaveSystem.upgrade(_fixture(), now + 2, {now: step}), "a missing step is refused, not skipped")


## Every version since the fresh start still opens: it has its step up and a
## sample save, which loads.
func test_every_version_since_the_fresh_start_opens(t: TestCase) -> void:
	for v in range(SaveSystem.FIRST_VERSION, SaveSystem.VERSION + 1):
		t.check(v == SaveSystem.VERSION or SaveSystem.steps().has(v), "a step from version %d" % v)
		var path := "res://tests/fixtures/saves/v%d.json" % v
		var like := TestCase.new_session().to_dict()
		t.equal(str(SaveSystem.read(path, like)["error"]), "", "the version %d sample opens" % v)


## Park in Spring Spec, acceptance 11: a game from 0.11.63 keeps every region
## and site it had open. Two real saves: the bridge mended before Hollowpine,
## and Hollowpine open with the bridge job on the clipboard.
func test_a_game_from_before_the_regions_keeps_what_it_opened(t: TestCase) -> void:
	for row: Array in [
			["v3_bridge_mended", ["lantern_meadows", "skull_lake_north"], ["old_cabin", "outlook", "kettle_pond", "static_tower", "river_landing", "logging_camp"]],
			["v3_woods_open", ["lantern_meadows", "hollowpine_woods"], ["old_cabin", "outlook", "kettle_pond", "static_tower", "picnic_terraces", "trout_pool", "bird_blind", "hum_stones", "charcoal_kiln"]]]:
		var s := TestCase.new_session()
		DirAccess.make_dir_recursive_absolute(O5_PATH.get_base_dir())
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/fixtures/saves/%s.json" % row[0]), ProjectSettings.globalize_path(O5_PATH))
		s.save_path = O5_PATH
		t.equal(s.load_game(), "", "%s opens" % row[0])
		var open := s.regions.opened.keys()
		open.sort()
		var want: Array = (row[1] as Array).duplicate()
		want.sort()
		t.equal(open, want, "%s: the regions it had" % row[0])
		t.equal(s.sites.sites_open.keys(), row[2], "%s: the sites it had" % row[0])
		t.check(s.surveys.hint_known("bird_blind") and s.map.sighted.has("trout_pool"), "%s: what its sites show now" % row[0])
		t.check(s.jobs.known.has("mend_bridge"), "%s: the bridge job stays" % row[0])
		t.equal(YearSim.round_trip_difference(s), "", "%s: saves again" % row[0])
		s.debug.skip_day()
		t.equal(s.regions.opened.size(), want.size(), "%s: nothing opens by itself" % row[0])


## A bridge mended at the spot before its job came in counts as open, and a
## game past the Rail Gate gets the hint the Northern Line gives.
func test_the_step_reads_the_bridge_and_the_rail_gate(t: TestCase) -> void:
	for spot: String in ["bridge_mend", "rail_gate"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v3.json"))
		(d["jobs"]["spots"] as Array).append(spot)
		t.check(SaveSystem.upgrade(d), "upgraded")
		var s := TestCase.new_session()
		s.from_dict(d)
		t.equal(s.regions.is_open("skull_lake_north"), spot == "bridge_mend", "%s: Skull Lake North" % spot)
		# Over the bridge it's the region's first place, shown since version 7.
		t.check(s.surveys.hint_known("dusk_river_landing"), "%s: the hint beyond" % spot)
		if spot == "bridge_mend":
			s.jobs.add("mend_bridge", "given")
			s.jobs.update(true)
			t.check(s.jobs.is_done("mend_bridge"), "its job, when it comes, is done")


## A damaged save from an older version names its missing part, before the
## upgrade steps read from it (26 Dec: the step to version 5 fell over).
func test_a_damaged_older_save_names_its_part(t: TestCase) -> void:
	var path := "user://test_saves/o5_damaged_old.json"
	DirAccess.make_dir_recursive_absolute("user://test_saves")
	for part: String in SaveSystem.STEP_PARTS:
		var d: Dictionary = JSON.parse_string(JSON.stringify(TestCase.new_session().to_dict()))
		d["version"] = 4
		d.erase(part)
		var f := FileAccess.open(path, FileAccess.WRITE)   # as it is: write() would stamp today's version
		f.store_string(JSON.stringify(d))
		f.close()
		var got := SaveSystem.read(path)
		t.equal([got["ok"], got["error"], got["missing"]], [false, "msg_save_missing", part], part + ": named")
	DirAccess.remove_absolute(path)
