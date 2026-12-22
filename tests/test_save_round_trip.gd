extends RefCounted
## M0 step 5: the save round trip and old-save tests (TESTING_PLAN.md T7; D5:
## "a save-load-compare test proves nothing is lost"). The year-one
## simulation also round-trips the save at each season's end.
##
## The old-save fixture tests/fixtures/saves/v2.json is made by the Player
## Bot (tests/support/make_save_fixture.gd): a new game played to the end of
## First Days. It guards saves made today through the M1 overhauls before O5.
## At O5 the save becomes version 3, once only (D5): v3.json replaces it, and
## from then on every version keeps its fixture.

const DIR := "user://test_saves/round_trip/"
const FIXTURE := "res://tests/fixtures/saves/v%d.json"


func _world(s: GameSession) -> Dictionary:
	return {"size": Vector2i(s.world.width, s.world.height), "ring_one_offset": s.world.ring_one_offset()}


func _fresh_dir() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + f)


## Saves a session to a real file, reads it back into a fresh session, and
## returns where the two first differ ("" when nothing was lost).
func _through_a_file(s: GameSession, path: String) -> String:
	var before: Variant = JSON.parse_string(JSON.stringify(s.to_dict()))
	if not SaveSystem.write(path, s.to_dict()):
		return "the save could not be written"
	var res := SaveSystem.read(path, _world(s))
	if not res["ok"]:
		return "the save could not be read: %s" % res["error"]
	var back := GameSession.new()
	back.save_path = path
	back.from_dict(res["data"])
	var after: Variant = JSON.parse_string(JSON.stringify(back.to_dict()))
	(before as Dictionary).erase("version")
	(after as Dictionary).erase("version")
	return YearSim.first_difference(before, after)


## A game with something in most of its parts: a month of the year played
## in A full life, a site found with an order on its way to the crate,
## things in the backpack, money spent.
func _lived_in() -> GameSession:
	var sim := YearSim.new(31, "full")
	sim.run(30)
	var s := sim.s
	s.jobs.unlocks["catalog"] = true
	s.debug.money(500)
	s.sites.sites_found["charcoal_kiln"] = true
	s.park.deliver_to = "charcoal_kiln"
	s.park.order("planks")
	s.debug.add_item("planks", 3)
	return s


func test_a_lived_in_game_comes_back_the_same_from_a_file(t: TestCase) -> void:
	_fresh_dir()
	var s := _lived_in()
	t.equal(_through_a_file(s, DIR + "lived_in.json"), "", "nothing lost through a real file")
	t.equal(YearSim.round_trip_difference(s), "", "nor through JSON alone")


func test_a_new_game_comes_back_the_same(t: TestCase) -> void:
	_fresh_dir()
	for first_days: bool in [true, false]:
		var s := TestCase.new_first_days_session(5) if first_days else TestCase.new_session(5)
		t.equal(_through_a_file(s, DIR + "new.json"), "", "a new game (%s)" % ("First Days" if first_days else "older start"))


## Continue equals uninterrupted (T7): the same day played on from a save
## gives the same game as playing it without stopping. This catches state
## the save forgets.
func test_continuing_from_a_save_plays_the_same_day(t: TestCase) -> void:
	_fresh_dir()
	var a := YearSim.new(41, "full")
	a.run(10)
	var path := DIR + "fork.json"
	t.check(SaveSystem.write(path, a.s.to_dict()), "saved at the fork")
	var res := SaveSystem.read(path, _world(a.s))
	var b := YearSim.new(41, "full")
	b.s.save_path = YearSim.SAVE
	b.s.from_dict(res["data"])
	b._last_abs = b._abs_minute()
	a.run(1)
	b.run(1)
	var one: Variant = JSON.parse_string(JSON.stringify(a.s.to_dict()))
	var two: Variant = JSON.parse_string(JSON.stringify(b.s.to_dict()))
	t.equal(YearSim.first_difference(one, two), "", "a day played on from the save is the day played straight through")
	t.equal(a.problems.size() + b.problems.size(), 0, "with no problems: %s" % [(a.problems + b.problems).slice(0, 4)])


## The old-save fixture: a bot-made save from today's version loads, comes
## back the same, and plays on (a day and a night) with no problems.
func test_the_old_save_fixture_loads_and_plays_on(t: TestCase) -> void:
	var path := FIXTURE % SaveSystem.VERSION
	t.check(FileAccess.file_exists(path), "a fixture for save version %d (%s)" % [SaveSystem.VERSION, path])
	if not FileAccess.file_exists(path):
		return
	var probe := TestCase.new_session()
	var res := SaveSystem.read(path, _world(probe))
	t.check(res["ok"], "it reads: %s" % res["error"])
	if not res["ok"]:
		return
	var sim := YearSim.new(2026, "job")
	sim.s.from_dict(res["data"])
	# Where that build left the ranger, read from its own file.
	var left: Dictionary = res["data"]["ranger"]
	t.equal(sim.s.place.map_id(), Place.PARK, "in the park, as it was saved")
	t.near(sim.s.place.pos().x, float(left["outdoor_pos"][0]), 0.01, "where it was saved, across")
	t.near(sim.s.place.pos().y, float(left["outdoor_pos"][1]), 0.01, "and down")
	t.equal(sim.s.place.facing, int(left["facing"]), "and facing")
	sim.s.save_path = YearSim.SAVE
	t.equal(YearSim.round_trip_difference(sim.s), "", "it comes back the same")
	t.check(sim.s.jobs.is_done("fd_survey"), "First Days is done in it")
	sim._last_abs = sim._abs_minute()
	sim.run(2)
	t.equal(sim.problems.size(), 0, "two more days played on it with no problems: %s" % [sim.problems.slice(0, 4)])


## A broken save fails with a clear message and is never written over.
func test_bad_saves_fail_clearly(t: TestCase) -> void:
	_fresh_dir()
	var s := TestCase.new_session()
	var path := DIR + "bad.json"
	# Cut off part way, with no older save beside it.
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(s.to_dict()).left(500))
	f.close()
	var res := SaveSystem.read(path, _world(s))
	t.check(not res["ok"] and res["error"] == "msg_save_broken", "a cut-off save says it's broken: %s" % res["error"])
	t.equal(FileAccess.get_file_as_string(path).length(), 500, "and is left as it was")
	# From a newer game.
	var d := s.to_dict()
	d["version"] = SaveSystem.VERSION + 1
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	res = SaveSystem.read(path, _world(s))
	t.equal(str(res["error"]), "msg_save_too_new", "a save from a newer game says so")
	t.check(s.content.text("msg_save_too_new") != "msg_save_too_new" and s.content.text("msg_save_broken") != "msg_save_broken", "both messages have words")
	# Missing a part every save has.
	d = s.to_dict()
	d.erase("clock")
	d["version"] = SaveSystem.VERSION
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	t.equal(str(SaveSystem.read(path, _world(s))["error"]), "msg_save_broken", "a save missing its clock is broken")


## One file per park: the newest is the one Continue loads, and its park's
## name is on the title sign.
func test_the_newest_park_is_continued(t: TestCase) -> void:
	_fresh_dir()
	var a := TestCase.new_first_days_session(1)
	var b := TestCase.new_first_days_session(2)
	a.first.park_name = "Older Park"
	b.first.park_name = "Newer Park"
	SaveSystem.write(DIR + "older.json", a.to_dict())
	OS.delay_msec(1100)
	SaveSystem.write(DIR + "newer.json", b.to_dict())
	t.equal(SaveSystem.latest(DIR), DIR + "newer.json", "the newest save is found")
	t.equal(SaveSystem.peek_park(DIR + "newer.json", "?"), "Newer Park", "with its park's name")
	t.equal(SaveSystem.peek_park(DIR + "older.json", "?"), "Older Park", "and each park keeps its own")
