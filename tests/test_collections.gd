extends RefCounted
## The collecting page with rocks (docs/Strange Addition Spec.md, section 2,
## lines 5 to 8).

const HOME := "lantern_meadows"


func _rocks(s: GameSession) -> Array:
	return s.wildlife.entries("rock")


## A real tile where a look of this way and ground counts for the rock.
func _tile(s: GameSession, r: Dictionary) -> Vector2i:
	for t: Vector2i in s.forage.spots:
		for w: Dictionary in r["where"] if s.forage.spots[t] == "stones" else []:
			if str(w["way"]) == "stones" and s.wildlife.belongs(r, "stones", t):
				return t
	for y in range(560, 1470, 3):
		for x in range(2, 1470, 3):
			for w: Dictionary in r["where"]:
				if str(w["way"]) == "dig" and s.wildlife.belongs(r, "dig", Vector2i(x, y)):
					return Vector2i(x, y)
	return Vector2i(-1, -1)


func _way(s: GameSession, r: Dictionary, t: Vector2i) -> String:
	for w: Dictionary in r["where"]:
		if s.wildlife.belongs(r, str(w["way"]), t):
			return str(w["way"])
	return ""


func _find(s: GameSession, id: String) -> void:
	s.wildlife.keep_found(id)


## 8: twelve, and four from the first meadow alone.
func test_twelve_and_four_in_the_first_meadow(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rs := _rocks(s)
	t.equal(rs.size(), 12, "twelve rocks")
	var home := rs.filter(func(r: Dictionary) -> bool:
		return s.conditions.test(str(r.get("when", ""))) and ((r.get("regions", []) as Array).is_empty() or HOME in r["regions"]))
	t.equal(home.size(), 4, "four in Lantern Meadows")
	for r: Dictionary in rs:
		for art: String in ["rock_", "rock_small_"]:
			t.check(Art.has_picture(art + str(r["id"]).trim_prefix("rock_")), "%s is drawn" % r["id"])


## 5: every rock has real ground to be looked for in.
func test_every_rock_has_its_ground(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.day = 200
	for r: Dictionary in _rocks(s):
		var at := _tile(s, r)
		t.check(at.x >= 0, "%s can be found somewhere" % r["id"])


## 5: found once, and fills its shape.
func test_a_rock_is_found_once(t: TestCase) -> void:
	var s := TestCase.new_session()
	var r: Dictionary = _rocks(s)[0]
	var at := _tile(s, r)
	var slots := s.backpack.to_dict()
	t.equal(s.wildlife.level_of(str(r["id"])), "", "a grey shape")
	for i in 60:
		s.wildlife.turn_up(_way(s, r, at), at)
	t.equal(s.wildlife.level_of(str(r["id"])), "found", "its shape is filled")
	t.equal(s.backpack.to_dict(), slots, "the pack is as it was")
	t.equal(s.wildlife.count_known(), 0, "the animals' guide and the Chief's letters don't count it")
	var day: Dictionary = s.wildlife.found[r["id"]].duplicate()
	s.clock.day += 3
	for i in 30:
		s.wildlife.turn_up(_way(s, r, at), at)
	t.equal(s.wildlife.found[r["id"]], day, "and it is found once")


## 5a: the worst luck there is, on every seed, with a save between each try.
func test_sure_after_the_set_number(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.day = 200
	var sure := s.tuning.integer("rocks.sure_after")
	t.equal(sure, 12, "Mark's number")
	for r: Dictionary in _rocks(s):
		var id := str(r["id"])
		var at := _tile(s, r)
		for luck in [0.0, s.tuning.num("rocks.chance")]:
			s.tuning.data["rocks"]["chance"] = luck
			for seed_n in (1 if luck == 0.0 else 5):
				s.seed_value = 100 + seed_n
				s.wildlife.new_game()
				var n := 0
				while s.wildlife.level_of(id) == "" and n < 50:
					s.wildlife.turn_up(_way(s, r, at), at)
					n += 1
					s.wildlife.from_dict(JSON.parse_string(JSON.stringify(s.wildlife.to_dict())))
				if luck == 0.0:
					t.equal(n, sure, "%s with no luck at all" % id)
				else:
					t.check(n <= sure, "%s, seed %d: %d tries" % [id, seed_n, n])


## Looking in the wrong ground is no try.
func test_the_wrong_ground_is_no_try(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in _rocks(s):
		if not (r.get("regions", []) as Array).is_empty() and not HOME in r["regions"]:
			for i in 30:
				s.wildlife.turn_up("dig", s.place.park_tile())
				s.wildlife.turn_up("stones", s.place.park_tile())
			t.check(not s.wildlife.tries.has(r["id"]), "%s isn't looked for at home" % r["id"])


## 5 and 6: the real shovel, with a full pack.
func test_digging_with_a_full_pack(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.backpack.add("shovel", 1)
	for i in 60:
		s.backpack.add("planks", 99)
	t.check(s.backpack.add("apple", 1) > 0, "the pack is full")
	s.tuning.data["rocks"]["sure_after"] = 1
	var at := Vector2i(-1, -1)
	for r: Dictionary in _rocks(s):
		for w: Dictionary in r["where"]:
			if at.x < 0 and str(w["way"]) == "dig" and HOME in r.get("regions", []):
				for y in range(1200, 1460):
					for x in range(10, 380):
						var q := Vector2i(x, y)
						if at.x < 0 and s.wildlife.belongs(r, "dig", q) and s.land.can_dig(q) and not s.world.is_solid(q - Vector2i(0, 1)) and s.forage.magic_at(q) == "":
							at = q
	TestCase.put(s, {"map": Place.PARK, "pos": Vector2(at) + Vector2(0.5, -0.5)})
	s.place.turn(GameSession.FACING_DOWN)
	t.check(bool(s.land.dig()["ok"]), "dug")
	t.check(not s.wildlife.found.is_empty(), "and a rock is kept")


## 5: stones picked up, and a boulder broken.
func test_picking_stones_is_looking(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.tuning.data["rocks"]["sure_after"] = 1
	var at := Vector2i(-1, -1)
	for q: Vector2i in s.forage.spots:
		if s.forage.spots[q] == "stones" and s.forage.forage_showing(q) and s.regions.region_at(Vector2(q)) == HOME:
			at = q
			break
	TestCase.put(s, {"map": Place.PARK, "pos": Vector2(at) + Vector2(0.5, 0.5)})
	t.check(bool(s.forage.pick_forage(at)["ok"]), "picked")
	t.check(not s.wildlife.found.is_empty(), "a rock among the stones")


func test_breaking_a_boulder_is_looking(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.tuning.data["rocks"]["sure_after"] = 1
	s.backpack.add("hammer", 1)
	var at := Vector2i(-1, -1)
	for y in range(640, 900):
		for x in range(600, 880):
			if at.x < 0 and s.world.object_at(Vector2i(x, y)) == "rockfall":
				at = Vector2i(x, y)
	TestCase.put(s, {"map": Place.PARK, "pos": Vector2(at) + Vector2(-0.5, 0.5)})
	s.place.turn(GameSession.FACING_RIGHT)
	for i in 20:
		if bool(s.land.clear_obstacle().get("cleared", false)):
			break
	t.check(not s.wildlife.found.is_empty(), "a rock in the boulder")


## 7: the shelf comes with the first rock, and holds every later one.
func test_the_shelf_at_the_station(t: TestCase) -> void:
	var s := TestCase.new_session()
	var home: Home = s.home
	var shelves := func() -> Array:
		return (home.inside_row()["decor"] as Array).filter(func(d: Dictionary) -> bool: return d.has("holds"))
	t.equal(shelves.call().size(), 0, "no rocks, no shelf")
	_find(s, str(_rocks(s)[2]["id"]))
	t.equal(shelves.call().size(), 1, "the shelf is up")
	t.equal(shelves.call()[0]["holds"].size(), 1, "with the rock")
	_find(s, str(_rocks(s)[5]["id"]))
	t.equal(shelves.call()[0]["holds"].size(), 2, "and the next beside it")
	# A picture hung there before keeps its place.
	var was: Array = shelves.call()[0]["pos"]
	home.placed.append({"id": "p1", "item": _wall_piece(s), "pos": [was[0], was[1]]})
	var now: Array = shelves.call()[0]["pos"]
	t.check(now != was, "the shelf finds a clear piece of wall")
	t.equal(home.wall_problem(Rect2i(int(now[0]), int(now[1]), 2, 2)), "home_cant_place", "which nothing else can take")


func _wall_piece(s: GameSession) -> String:
	for r: Dictionary in s.content.rows("furniture"):
		if str(r["place"]) == "wall":
			return str(r["id"])
	return ""


## 8: all twelve, and the badge.
func test_the_badge(t: TestCase) -> void:
	var s := TestCase.new_session()
	var earned := func() -> bool: return bool(s.year.badges().filter(func(b: Array) -> bool: return b[0] == "rocks")[0][1])
	var rs := _rocks(s)
	var gold := s.park.money.wallet
	for i in rs.size():
		t.check(not earned.call(), "not at %d" % i)
		_find(s, str(rs[i]["id"]))
	t.check(earned.call(), "at twelve")
	t.equal(s.park.money.wallet, gold, "no gold")
	t.check(Art.has_picture("badge_rocks"), "drawn")


## The page: grey shapes with a hint, then the name, the place and a line.
func test_the_page(t: TestCase) -> void:
	var s := TestCase.new_session()
	var g := GuideScreen.new()
	g.setup(s)
	g.open("rock")
	t.equal(g.entries().size(), 12, "twelve shapes")
	var r: Dictionary = g.entries()[0]
	t.check(not _words(g).contains(s.content.text(str(r["name"]))), "its name is kept")
	t.check(_words(g).contains(s.content.text(str(r["hint"]))), "a hint")
	_find(s, str(r["id"]))
	g.refresh()
	for w: String in [str(r["name"]), str(r["line"])]:
		t.check(_words(g).contains(s.content.text(w)), "%s is there" % w)
	for i in g.pages().size():
		g.turn(1)
	t.equal(g.page, "rock", "the pages turn all the way round")
	g.free()


func _words(n: Node) -> String:
	var out := ""
	if n is Label or n is Button:
		out += str(n.get("text")) + "\n"
	for c in n.get_children():
		out += _words(c)
	return out


## Older games have an empty page, and a rock the game no longer has is dropped.
func test_saves(t: TestCase) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v14.json"))
	t.check(SaveSystem.upgrade(d), "upgraded")
	t.equal([d["wildlife"]["found"], d["wildlife"]["tries"]], [{}, {}], "nothing found yet")
	var s := TestCase.new_session()
	var data := s.to_dict()
	data["wildlife"]["found"]["rock_gone"] = {"day": 1, "region": "", "near": "", "n": 0}
	data["wildlife"]["tries"]["rock_gone"] = 3
	SaveSystem.drop_unknown(data, s.content)
	t.check(not data["wildlife"]["found"].has("rock_gone") and not data["wildlife"]["tries"].has("rock_gone"), "one the game no longer has is dropped")


# --- what the review found ----------------------------------------------------------------------

## The shelf keeps its order through a save (JSON sorts the ids).
func test_the_shelf_keeps_its_order(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in ["rock_slate", "rock_granite", "rock_mica", "rock_agate"]:
		_find(s, id)
	var shelf := func() -> Array:
		return (s.home.inside_row()["decor"] as Array).filter(func(d: Dictionary) -> bool: return d.has("holds"))[0]["holds"]
	var was: Array = shelf.call()
	t.equal(was[0], "rock_small_slate", "the first found stands first")
	s.wildlife.from_dict(JSON.parse_string(JSON.stringify(s.wildlife.to_dict())))
	t.equal(shelf.call(), was, "the same after a load")


## One action is one look, however many stones come up with it.
func test_one_action_is_one_look(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.tuning.data["rocks"]["chance"] = 0.0
	var at := Vector2i(-1, -1)
	for q: Vector2i in s.forage.spots:
		if s.forage.spots[q] == "stones" and s.forage.forage_showing(q) and s.wildlife.belongs(s.content.row("collections", "rock_granite"), "stones", q):
			at = q
			break
	s.forage.add_spot(at, "stones")
	s.forage.add_spot(at + Vector2i(1, 0), "stones")
	TestCase.put(s, {"map": Place.PARK, "pos": Vector2(at) + Vector2(0.9, 0.5)})
	t.check(s.forage.forage_showing(at + Vector2i(1, 0)), "two heaps of stones")
	var res := s.forage.pick_at(at)
	t.check(int((res.get("items", {}) as Dictionary).get("stones", 0)) >= 2, "both picked: %s" % [res])
	t.equal(s.wildlife.tries.get("rock_granite", 0), 1, "one look")


## The water's edge is still the water's edge when it freezes.
func test_a_frozen_shore_counts(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in ["rock_agate", "rock_quartz"]:
		for w: Dictionary in s.content.row("collections", id)["where"]:
			t.check("ice" in w["beside"], "%s by the ice" % id)


## The table says only what the game can look for.
func test_the_table_names_real_ground(t: TestCase) -> void:
	var s := TestCase.new_session()
	var grounds := {"ice": true}
	for y in range(545, 1472, 3):
		for x in range(0, 1472, 3):
			grounds[s.world.ground_at(Vector2i(x, y))] = true
	for r: Dictionary in _rocks(s):
		for w: Dictionary in r["where"]:
			t.check(w["way"] in ["stones", "dig", "boulder"], "%s: %s" % [r["id"], w["way"]])
			for g: String in (w.get("grounds", []) as Array) + (w.get("beside", []) as Array):
				t.check(grounds.has(g), "%s: %s" % [r["id"], g])
	for page: String in s.wildlife.collected_pages():
		t.check(s.content.has("text", "msg_%s_found" % page) and s.content.has("text", "badge_tip_%ss" % page), "%s has its words" % page)
