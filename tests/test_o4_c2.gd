extends RefCounted
## O4c piece c2: odd things (D11). Each is witnessed by the ranger and has a
## place condition, at most one a day in town, and townsfolk never say them.
## The Oddities owner (`weird`) keeps them, outside talk.

const PARK_PLACES := ["porch", "park_storm"]          # seen outside town
const SPECIAL := ["board", "mailbox", "home_cards", "intro"]   # seen at that moment, there


func _town(s: GameSession) -> void:
	s.town_open = true
	s.visit.enter_town()
	s.weather.today = ["clear", "clear", "clear"] as Array[String]


func _oddities(s: GameSession) -> Array:
	return s.content.rows("spoiler_talk").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "oddity")


## Rule 1: every oddity has a place condition, naming a real place.
func test_every_oddity_has_a_place(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in _oddities(s):
		var id := str(r["id"])
		var where := str(r.get("where", ""))
		t.check(where != "", id + " has a place")
		if where.begins_with("room:"):
			t.check(s.content.has("town_places", where.substr(5)), "%s: room %s is a town place" % [id, where])
		elif where.begins_with("near:"):
			t.check(s.town.places.has(where.substr(5)), "%s: %s is a spot in town" % [id, where])
		else:
			t.check(where in ["town", "cat"] + PARK_PLACES + SPECIAL, "%s: %s is a place the owner knows" % [id, where])


## Rule 2: at most one odd thing a day in town.
func test_at_most_one_a_day_in_town(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var in_town := _oddities(s).filter(func(r: Dictionary) -> bool: return not str(r["where"]) in PARK_PLACES)
	var a := str(in_town[0]["id"])
	var b := str(in_town[1]["id"])
	t.check(s.weird.witness(a), "the first odd thing of the day is seen")
	t.check(not s.weird.witness(b), "a second the same day is not")
	t.check(not s.weird.seen.has(b), "and isn't counted as seen")
	t.equal(s.tuning.integer("weird.town_per_day"), 1, "one a day, in tuning")
	s.clock.start_next_day()
	t.check(s.weird.witness(b), "the next day it can be")


## Rule 2, in play: an hour in town shows at most one.
func test_an_hour_in_town_shows_one(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	s.debug.set_time(9 * 60)
	var seen := 0
	for p: String in s.town.places:
		TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(s.town.places[p]) + Vector2(0.5, 0.5)})
		s.weird.update(1.1)
	for id: String in s.weird.seen_on:
		seen += 1 if int(s.weird.seen_on[id]) == s.clock.absolute_day() else 0
	t.check(seen <= 1, "walking every spot in town shows at most one (%d)" % seen)


## Rule 3: seen by the ranger, where it is.
func test_seen_by_the_ranger_where_it_is(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	var hall := Vector2(s.town.places["town_hall"]) + Vector2(0.5, 0.5)
	TestCase.put(s, {"map": Place.TOWN, "pos": hall + Vector2(40, 40)})
	for i in 3:
		s.weird.update(1.1)
	t.check(not s.weird.seen.has("clock"), "not from across town")
	TestCase.put(s, {"map": Place.TOWN, "pos": hall})
	s.weird.update(1.1)
	t.check(s.weird.seen.has("clock") or s.weird.seen_on.size() == 1, "seen standing there")
	var s2 := TestCase.new_session()
	s2.weather.today = ["clear", "clear", "clear"] as Array[String]
	for i in 3:
		s2.weird.update(1.1)
	for id: String in s2.weird.seen:
		t.check(str(s2.weird._row(id)["where"]) in PARK_PLACES, "out of town, nothing in town is seen: " + id)


## Rule 4: townsfolk never say them. The strange sides and Gus's later line
## are gone, and talk asks the Oddities owner for nothing odd to say.
func test_townsfolk_never_say_them(t: TestCase) -> void:
	var s := TestCase.new_session()
	for f: String in ["strange_side", "spend_piece", "has_odd", "gus_line", "on_talk"]:
		t.check(not s.weird.has_method(f), "the Oddities owner has no " + f)
	for path: String in ["res://scripts/town/talking.gd", "res://scripts/town/ledger.gd", "res://scripts/town/convo.gd", "res://scripts/town/town.gd"]:
		var src := FileAccess.get_file_as_string(path)
		for f: String in ["strange_side", "spend_piece", "has_odd", "gus_line", "weird.on_talk", "weird.witness"]:
			t.check(not src.contains(f), "%s doesn't ask for %s" % [path.get_file(), f])
	for r: Dictionary in _oddities(s):
		t.check(not r.has("person") and not r.has("said"), str(r["id"]) + ": nobody says it")


## T15: Gus's piece is no longer held back for days after he's asked.
func test_gus_piece_is_not_held(t: TestCase) -> void:
	var s := TestCase.new_session()
	_town(s)
	for r: Dictionary in s.content.rows("spoiler_talk"):
		if str(r["kind"]) == "piece":
			t.check(not (r["source"] as Dictionary).has("after_talk"), str(r["id"]) + ": not held for a later talk")
	s.weird.start("a")
	t.check(not s.weird.opener_for("gus").is_empty(), "once the mystery begins, Gus has his piece at once")
	t.check(not (s.tuning.value("weird") as Dictionary).has("gus_days"), "no waiting days in tuning")


## An older save's held Gus topics and strange sides load, and are let go.
func test_old_save_loads(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d := s.to_dict()
	d["weird"]["gus_later"] = {"weathervane": 3}
	d["weird"]["sides"] = {"gus": 2}
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.check(not (s2.to_dict()["weird"] as Dictionary).has("gus_later"), "the hold-back is let go")
	t.check(not (s2.to_dict()["weird"] as Dictionary).has("sides"), "and the sides")
