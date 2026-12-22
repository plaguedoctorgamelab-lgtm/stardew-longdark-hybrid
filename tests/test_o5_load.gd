extends RefCounted
## O5 piece s1 (D5): the version 3 save, cut once. Each owner saves its own
## block under its own name, one list says the order they load in, and
## nothing is announced or changed outside an owner until every block is in.

const FIXTURE := "res://tests/fixtures/saves/v3.json"


func _fixture() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))


## Everything the game holds after a load: what it would save, and the parts
## worked out from that (solid tiles, rooms, limits).
func _all(s: GameSession) -> Dictionary:
	var blocked: Array = (s.world.get("_blocked") as Dictionary).keys().map(func(t: Vector2i) -> String: return str(t))
	blocked.sort()
	var rooms := {}
	for id: String in s.interiors:
		var lay: InteriorLayout = s.interiors[id]
		rooms[id] = [str(lay.size), lay.hidden.keys(), lay.furniture.map(func(f: Dictionary) -> String: return "%s %s" % [f["id"], f["pos"]])]
	return JSON.parse_string(JSON.stringify({"save": s.to_dict(), "blocked": blocked, "rooms": rooms,
		"energy": s.needs.max_energy(), "slots": s.backpack.size(), "here": str(s.place.here())}))


## Every signal of the session and of what it owns, told to `heard` by name.
func _listen(s: GameSession, heard: Callable) -> int:
	var owners := {"session": s, "money": s.park.money}
	for p: Dictionary in s.get_property_list():
		var v: Variant = s.get(p["name"])
		if v is RefCounted and not v is Resource:
			owners[p["name"]] = v
	var n := 0
	for o: String in owners:
		for sg: Dictionary in (owners[o] as Object).get_signal_list():
			var argc := (sg["args"] as Array).size()
			var tell := heard.bind("%s.%s" % [o, sg["name"]])
			(owners[o] as Object).connect(sg["name"], tell.unbind(argc) if argc > 0 else tell)
			n += 1
	return n


func test_each_owner_has_its_own_block(t: TestCase) -> void:
	var s := TestCase.new_session()
	var d := s.to_dict()
	var want: Array = ["session"] + GameSession.LOAD_ORDER.keys()
	want.sort()
	var got := d.keys()
	got.sort()
	t.equal(got, want, "the session's own block, and one for each owner in the load order")
	for key: String in GameSession.LOAD_ORDER:
		var owner: Object = s.get(GameSession.LOAD_ORDER[key])
		t.check(owner != null and owner.has_method("to_dict") and owner.has_method("from_dict"), "%s saves and loads itself" % key)
	for part: String in ["place", "facts", "land", "signs", "crafting", "skills", "forage", "jobs"]:
		t.check(d.has(part), "%s has a block" % part)
	t.check((d["talking"] as Dictionary).has("meet") and (d["talking"] as Dictionary).has("slow"), "meeting people and slow time are in the talk's block")
	for old: String in ["ranger", "living", "jobs2", "meet", "slow", "chopped", "piles", "bench_boxes", "visits"]:
		t.check(not d.has(old), "version 2's %s is gone" % old)


## The place is one block: which map, where on it, which way, and in what.
func test_the_place_is_one_block(t: TestCase) -> void:
	var s := TestCase.new_session()
	TestCase.put(s, {"map": Home.STATION})
	var keys: Array = (s.to_dict()["place"] as Dictionary).keys()
	keys.sort()
	t.equal(keys, ["facing", "map", "pos", "riding"], "nothing else about where the ranger is")
	t.check(not (s.to_dict()["vehicles"] as Dictionary).has("riding"), "the vehicles don't keep it too")


func test_no_signal_is_sent_during_a_load(t: TestCase) -> void:
	var s := TestCase.new_session()
	var during := {}
	var after := {}
	var n := _listen(s, func(what: String) -> void:
		var into := during if s._loading else after
		into[what] = int(into.get(what, 0)) + 1)
	t.check(n > 40, "listening to %d signals" % n)
	s.from_dict(_fixture())
	t.equal(during, {}, "nothing is announced while the save loads")
	for sg: String in ["backpack.changed", "map.changed", "jobs.spots_changed", "structures.changed", "camping.camp_changed", "ground.piles_changed", "session.clothes_changed"]:
		t.equal(int(after.get(sg, 0)), 1, "%s is told once, after it" % sg)


func test_loading_twice_gives_the_same_state(t: TestCase) -> void:
	var d := _fixture()
	var s := TestCase.new_session()
	s.from_dict(d.duplicate(true))
	var once := _all(s)
	s.from_dict(d.duplicate(true))
	t.equal(YearSim.first_difference(once, _all(s)), "", "the same save loaded again changes nothing")
	var other := TestCase.new_session(4)
	other.debug.repair_all("hollow_giant", true)
	other.debug.add_item("planks", 5)
	other.from_dict(d.duplicate(true))
	t.equal(YearSim.first_difference(once, _all(other)), "", "and a game already under way becomes the saved one")
	d.erase("version")
	t.equal(YearSim.first_difference(d, once["save"]), "", "which is what the file says")


## What only mended old saves is gone from the load, not moved.
func test_nothing_mends_old_saves_on_load(t: TestCase) -> void:
	var gone := {"scripts/game/year.gd": "func catch_up", "scripts/town/favors.gd": "func repair", "scripts/game/jobs.gd": "func take_down_unasked"}
	for path: String in gone:
		t.check(not FileAccess.get_file_as_string("res://" + path).contains(str(gone[path])), "%s has no %s" % [path, gone[path]])


## A save from before version 3 is refused in plain words, and left alone.
func test_an_older_save_is_refused_clearly(t: TestCase) -> void:
	var path := "user://test_saves/o5_old.json"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var was := FileAccess.get_file_as_string("res://tests/fixtures/saves/v2.json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(was)
	f.close()
	var s := TestCase.new_session()
	s.save_path = path
	t.equal(s.load_game(), "msg_save_old", "refused")
	t.check(s.content.text("msg_save_old").contains("Start a new game"), "and it says what to do: %s" % s.content.text("msg_save_old"))
	t.equal(FileAccess.get_file_as_string(path), was, "the old file is untouched")


## Found while moving year.catch_up: "First canoe trip" and "First drive on
## cart trail" were only ever given by loading a save. Now by the trip.
func test_the_first_trip_earns_its_badge(t: TestCase) -> void:
	for kind: String in ["canoe", "cart"]:
		var s := TestCase.new_session()
		s.visit.leave_town()
		s.jobs.unlocks[kind] = true
		s.vehicles.place_new()
		var badge := func() -> bool:
			for b: Array in s.year.badges():
				if b[0] == "first_" + kind:
					return b[1]
			return false
		t.check(not badge.call(), "having the %s isn't a trip" % kind)
		s.vehicles.board(kind)
		t.equal(s.place.riding, kind, "aboard the %s" % kind)
		t.check(badge.call(), "the first trip in the %s counts, with no reload" % kind)


## What a map view shows: every tile of its layers, and the signs on it.
func _drawn(view: WorldView) -> Dictionary:
	var out := {}
	for name: String in ["ground_layer", "edge_layer", "detail_layer", "shadow_layer", "object_layer"]:
		var layer: TileMapLayer = view.get(name)
		for t: Vector2i in layer.get_used_cells():
			if view.loaded.has(view.session.world.chunk_of(t)):
				out["%s %s" % [name, t]] = "%d %s" % [layer.get_cell_source_id(t), layer.get_cell_atlas_coords(t)]
	for t: Vector2i in view._placed_sprites:
		out["sign %s" % t] = true
	return out


## The title shows the station with the new game's land behind it: once the
## save is loaded, that ground is drawn again as the save has it.
func test_the_land_already_drawn_is_drawn_again(t: TestCase) -> void:
	var a := TestCase.new_session()
	var at := a.place.park_tile()
	var tree := Vector2i(-1, -1)
	for dy in range(-12, 13):
		for dx in range(-12, 13):
			var u := at + Vector2i(dx, dy)
			if (a.tuning.value("axe.trees") as Array).has(a.world.object_at(u)):
				tree = u
	t.check(tree.x >= 0, "a tree by the station")
	a.land._set_chopped(tree, 3)
	a.land._set_dug(at + Vector2i(3, 4), true)
	a.signs.placed[at + Vector2i(4, 4)] = {"item": "trail_sign", "place": "ranger_station"}
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	var root := (Engine.get_main_loop() as SceneTree).root
	var s := TestCase.new_session()
	var view := WorldView.new()
	root.add_child(view)
	view.setup(s, RangerSprite.new())
	view.update_chunks(true)
	var before := _drawn(view)
	s.from_dict(d)
	view.update_chunks(true)
	var fresh := WorldView.new()
	root.add_child(fresh)
	fresh.setup(s, RangerSprite.new())
	fresh.update_chunks(true)
	var want := _drawn(fresh)
	var got := _drawn(view)
	var wrong := want.keys().filter(func(k: String) -> bool: return got.get(k) != want[k]) + got.keys().filter(func(k: String) -> bool: return not want.has(k))
	t.check(want.size() > 1000 and before != want, "the save's land looks different (%d tiles)" % want.size())
	t.equal(wrong.size(), 0, "every tile as the save has it: %s" % [wrong.slice(0, 5)])
	view.queue_free()
	fresh.queue_free()
