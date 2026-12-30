extends RefCounted
## Mark's play notes of 29 December (docs/Play Notes 29 Dec Spec.md): mushroom
## patches, the pet's help and hearts, two campgrounds and a storage trunk.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _heard(s: GameSession) -> Array:
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	return said


## Whether a tree stands so close below a tile that its crown is over it.
func _hidden(s: GameSession, p: Vector2i) -> bool:
	for dy in range(1, 4):
		for dx in range(-1, 2):
			if s.world.object_at(p + Vector2i(dx, dy)).begins_with("tree"):
				return true
	return false


func _mushrooms(s: GameSession) -> Array:
	return s.forage.spots.keys().filter(func(p: Vector2i) -> bool: return s.forage.spots[p] == "mushrooms")


## A patch that is showing in autumn, with the ranger beside it.
func _at_a_patch(s: GameSession) -> Vector2i:
	s.clock.season = 2
	s.clock.day = 3
	for p: Vector2i in _mushrooms(s):
		if s.forage.forage_showing(p):
			TestCase.put(s, Vector2(p) + Vector2(0.5, 1.2))
			return p
	return Vector2i(-1, -1)


# --- A. mushrooms ---------------------------------------------------------------------------

func test_a_patch_is_picked_in_one_press(t: TestCase) -> void:
	var s := TestCase.new_session()
	var p := _at_a_patch(s)
	t.check(p.x >= 0, "a patch is up in autumn")
	var there := s.forage.count_at(p, s.clock.absolute_day())
	t.check(there >= 3 and there <= 5, "three to five in it (%d)" % there)
	var said := _heard(s)
	var had := s.backpack.count("mushrooms")
	var res := s.forage.pick_forage(p)
	t.check(res["ok"], "picked")
	var got := s.backpack.count("mushrooms") - had
	t.check(got >= there, "all of it in one press (%d)" % got)
	t.equal(said.filter(func(m: String) -> bool: return m.contains("gather")), [s.content.text("msg_picked_patch", {"n": got})], "one line says how many")
	t.check(not s.forage.forage_showing(p), "and the patch is gone")


func test_fewer_places_about_as_many_mushrooms(t: TestCase) -> void:
	var s := TestCase.new_session()
	var dps := s.clock.days_per_season()
	var before := {"places": 0, "n": 0}
	var now := {"places": 0, "n": 0}
	var row := s.content.row("forage", "mushrooms")
	for day in range(dps * 2, dps * 3):
		for p: Vector2i in _mushrooms(s):
			# As it was up to 0.11.95: six spots in ten, one mushroom each.
			if s.forage._season_roll(p, day) < 0.6 and s.forage._roll([s.forage.seed_value, "grow", p.x, p.y, day]) < float(row["chance"]):
				before["places"] += 1
				before["n"] += 1
			if s.forage.grew_on(p, day):
				now["places"] += 1
				now["n"] += s.forage.count_at(p, day)
	t.check(now["places"] < before["places"] * 0.5, "far fewer places (%d, were %d)" % [now["places"], before["places"]])
	var share := float(now["n"]) / float(before["n"])
	t.check(share > 0.8 and share < 1.25, "about as many mushrooms (%d, were %d)" % [now["n"], before["n"]])


func test_patches_are_by_trees(t: TestCase) -> void:
	var s := TestCase.new_session()
	var seen := 0
	for p: Vector2i in _mushrooms(s):
		if not s.forage.grew_on(p, s.clock.days_per_season() * 2 + 3):
			continue
		seen += 1
		var by := false
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				by = by or s.world.object_at(p + Vector2i(dx, dy)).begins_with("tree")
		t.check(by, "the patch at %s is at the foot of a tree" % p)
		t.check(not _hidden(s, p), "and no tree in front hides the one at %s" % p)
	t.check(seen > 5, "patches looked at: %d" % seen)


func test_they_come_up_one_by_one(t: TestCase) -> void:
	var s := TestCase.new_session()
	var p := _at_a_patch(s)
	var view := WorldView.new()
	_tree().root.add_child(view)
	if not view.is_inside_tree():
		await _tree().process_frame
	view.setup(s, RangerSprite.new())
	var took := [0]
	s.hand_took.connect(func() -> void: took[0] += 1)
	var had := s.backpack.count("mushrooms")
	s.forage.pick_forage(p)
	var n := s.backpack.count("mushrooms") - had
	t.check(n >= 3 and took[0] == 0, "in the pack from the press, before any has come up on screen")
	view.polish._process(0.01)
	t.equal(took[0], 1, "the first comes up at once, with its sound")
	view.polish._process(s.tuning.num("forage.patch_seconds") / n + 0.01)
	t.equal(took[0], 2, "then the next")
	for i in 60:
		view.polish._process(0.05)
	t.equal(took[0], n, "and so on, one sound each")
	t.check(view.polish._patches.is_empty(), "then nothing is left on the ground")
	view.queue_free()
	var r := RangerSprite.new()
	r.stoop(1.0)
	r.show_state(Vector2.ZERO, 0, false, 0.1)
	t.check(r.sprite.region_rect.size.y < RangerSprite.FRAME.y, "the ranger stoops over it")
	r.show_state(Vector2.ZERO, 0, true, 0.1)
	t.equal(r.sprite.region_rect.size.y, float(RangerSprite.FRAME.y), "and walking off ends it")
	r.free()


## The picture in the ground follows how many are left in it.
func test_the_picture_follows_the_count(t: TestCase) -> void:
	var s := TestCase.new_session()
	var p := _at_a_patch(s)
	var view := WorldView.new()
	_tree().root.add_child(view)
	if not view.is_inside_tree():
		await _tree().process_frame
	view.setup(s, RangerSprite.new())
	view.update_chunks(true)
	view.refresh_forage()
	var key := "f%d,%d" % [p.x, p.y]
	var today := s.clock.absolute_day()
	t.check(view.forage_sprites.has(key), "the patch is drawn")
	s.forage.patch_left[p] = [1, s.forage.grown_day(p, today)]
	view._forage_changed()
	t.equal((view.forage_sprites[key] as Sprite2D).texture, Art.texture("obj_mushroom_patch_1"), "one left, and one drawn")
	view.queue_free()


func test_rain_brings_patches_to_your_trails(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.clock.season = 0
	s.clock.day = 6
	var today := s.clock.absolute_day()
	for d in 20:
		s.forage.wet_days.erase(d)
	var by_trail := func() -> Array: return _mushrooms(s).filter(func(p: Vector2i) -> bool: return s.forage.rain_patch_on(p, today))
	for p: Vector2i in _mushrooms(s).slice(0, 40):
		s.land.dug[p + Vector2i(3, 0)] = true
	t.equal(by_trail.call().size(), 0, "none after a dry day")
	s.forage.note_wet_day(today - 1)
	var up: Array = by_trail.call()
	for p: Vector2i in _mushrooms(s).slice(40, 80):
		s.land.dug[p + Vector2i(3, 0)] = true
	t.equal(by_trail.call().size(), up.size(), "digging later that day brings no more")
	t.check(up.size() >= 10, "by the ranger's trail the morning after rain, in spring (%d)" % up.size())
	var said := _heard(s)
	TestCase.put(s, Vector2(up[0]) + Vector2(0.5, 1.5))
	s.forage._watch_rain_patches()
	s.forage._watch_rain_patches()
	t.equal(said.count(s.content.text("msg_rain_patch")), 1, "the first one met is worth a line, once")
	var winter := s.clock.days_per_season() * 3 + 4
	s.forage.note_wet_day(winter - 1)
	t.equal(_mushrooms(s).filter(func(p: Vector2i) -> bool: return s.forage.grew_on(p, winter)).size(), 0, "none in winter, wet or not")


func test_a_full_pack_leaves_the_rest(t: TestCase) -> void:
	var s := TestCase.new_session()
	var p := _at_a_patch(s)
	var today := s.clock.absolute_day()
	var there := s.forage.count_at(p, today)
	# Fill every slot, with room for one more mushroom.
	var stack := int(s.content.row("items", "mushrooms")["stack"])
	s.backpack.clear()
	s.backpack.add("mushrooms", stack - 1)
	for i in s.backpack.size():
		if (s.backpack.slots[i] as Dictionary).is_empty():
			s.backpack.slots[i] = {"item": "hammer", "count": 1}
	s.forage.pick_forage(p)
	t.equal(s.backpack.count("mushrooms"), stack, "one fits")
	t.check(s.forage.forage_showing(p), "the patch is still there")
	t.check(s.forage.count_at(p, today) >= there - 1 and s.forage.count_at(p, today) <= there, "with the rest in it")
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.equal(s2.forage.count_at(p, today), s.forage.count_at(p, today), "and it's kept in a save")


# --- B. the pet -----------------------------------------------------------------------------

func _with(kind: String, hearts: int = 0) -> GameSession:
	var s := TestCase.new_session()
	s.clock.day = 10
	s.pet.choose(kind)
	s.pet.along = true
	s.pet.points = hearts * s.tuning.integer("pet.hearts_points")
	return s


func test_help_is_told_once_then_shown(t: TestCase) -> void:
	var s := _with("dog")
	var finds: Dictionary = s.world.meta["finds"]
	var fid := str(finds.keys()[0])
	TestCase.put(s, Vector2(int(finds[fid][0]) + 1, int(finds[fid][1])))
	var said := _heard(s)
	var line := s.content.text("pet_dog_sniff", {"name": s.pet.name})
	s.pet._help()
	t.equal(said.count(line), 1, "the first time, a line")
	t.equal(s.pet.mark, "dog_sniff", "and a mark over the dog")
	s.pet._sniffed.clear()
	s.pet.mark = ""
	s.pet._help()
	t.equal(said.count(line), 1, "the next time, no line")
	t.equal(s.pet.mark, "dog_sniff", "the mark shows it")
	s.pet.update(s.tuning.num("pet.mark_seconds") + 0.1)
	t.equal(s.pet.mark, "", "and goes after a moment")
	var c := _with("cat")
	c.debug.set_time(23 * 60)
	var heard := _heard(c)
	c.pet._help()
	c.pet._sniffed.clear()
	c.pet._help()
	t.equal(heard.count(c.content.text("pet_cat_night", {"name": c.pet.name})), 1, "the cat's night eyes are told once")
	for how: String in WildlifeView.PET_MARKS:
		t.check(Art.has_picture(WildlifeView.PET_MARKS[how]), "%s has its mark" % how)


func test_hearts_bring_something(t: TestCase) -> void:
	var s := _with("dog", 4)
	t.check(not s.pet.gift_due(), "not at four hearts")
	s.pet.points = 5 * s.tuning.integer("pet.hearts_points")
	t.check(s.pet.gift_due(), "from five")
	var gifts: Array = s.tuning.value("pet.dog_gifts")
	var had := 0
	for g: String in gifts:
		had += s.backpack.count(g)
	s.pet._dog_gift()
	var has := 0
	for g: String in gifts:
		has += s.backpack.count(g)
	t.equal(has, had + 1, "the dog digs something up")
	t.check(not s.pet.gift_due(), "then not for a few days")
	var c := _with("cat", 5)
	var said := _heard(c)
	var money := c.park.money.wallet
	c.pet.morning()
	t.check(c.park.money.wallet > money, "the cat brings home a lost thing, and its owner sends a few coins")
	t.equal(said.size(), 1, "with a line: %s" % [said])
	money = c.park.money.wallet
	c.pet.morning()
	t.equal(c.park.money.wallet, money, "once in a few days")


func test_full_hearts_show_a_picture_once(t: TestCase) -> void:
	for kind: String in ["dog", "cat"]:
		var s := _with(kind, 10)
		var notes := []
		s.note_read.connect(func(m: String) -> void: notes.append(m))
		s.pet.touch()
		t.equal(notes, [s.content.text("pet_hearts_" + kind, {"name": s.pet.name})], "%s: its note at ten hearts" % kind)
		t.check(Art.has_picture(s.regions.scene_pic), "with its picture (%s)" % s.regions.scene_pic)
		s.pet.petted_day = -1
		s.pet.touch()
		t.equal(notes.size(), 1, "once")


func test_rain_fills_the_bowl(t: TestCase) -> void:
	var s := _with("dog")
	s.clock.day = 5
	var was := s.pet.points
	s.pet.morning()
	t.equal(s.pet.points, was, "nothing for an empty bowl")
	s.forage.note_wet_day(s.clock.absolute_day() - 1)
	s.pet.morning()
	t.equal(s.pet.points, was + s.tuning.integer("pet.bowl_points"), "yesterday's rain filled it")


# --- C. two campgrounds ---------------------------------------------------------------------

func _open_camp(site: String, season: int = 1) -> GameSession:
	var s := TestCase.new_session()
	s.sites.sites_found[site] = true
	s.sites.sites_open[site] = true
	s.clock.season = season
	s.clock.day = 3
	return s


## The first day from today on with campers (or none).
func _to_a_day(s: GameSession, site: String, with_campers: bool) -> bool:
	for d in range(1, s.clock.days_per_season() + 1):
		s.clock.day = d
		if (s.far.campers(site, s.clock.absolute_day()) > 0) == with_campers:
			return true
	return false


func _sprites(s: GameSession, site: String) -> Array:
	return s.far.props_now().filter(func(p: Dictionary) -> bool: return p["site"] == site).map(func(p: Dictionary) -> String: return str(p["sprite"]))


func test_opening_a_campground(t: TestCase) -> void:
	var s := TestCase.new_session()
	for site: String in ["nose_island", "birch_point"]:
		var steps: Array = s.content.row("jobs", "open_" + site)["steps"]
		var kinds := steps.map(func(st: Dictionary) -> String: return str(st["kind"]))
		var want := ["map", "repair", "sign"] if site == "nose_island" else ["map", "repair", "repair", "join_trail", "sign"]
		t.equal(kinds, want, "%s: its steps" % site)
		var spot := site + "_pitches"
		t.equal(str(steps[1]["spot"]), spot, "the pitches are cleared first")
		var c := s.content.row("sites", site)["spot"] as Array
		for r: Dictionary in s.far.row(site)["props"]:
			if not (r["at"] is Array) or not str(r["sprite"]).contains("tent") and not str(r["sprite"]).contains("fire_ring"):
				continue
			var tile := Vector2i(int(c[0]) + int(r["at"][0]), int(c[1]) + int(r["at"][1]))
			t.check(s.world.baked_ground_at(tile) in ["grass", "forest_floor"] and s.world.object_at(tile) == "", "%s stands on clear ground at %s" % [r["sprite"], tile])
			t.check(not s.world.is_solid(tile), "nothing in its way at %s" % tile)
			t.check(not _hidden(s, tile), "no tree in front hides what's at %s" % tile)
		s.jobs.add("open_" + site, "test")
		t.check(s.jobs.spot_shown(spot), "the branches are there while the job is on")
		TestCase.put(s, s.jobs.spot_pos(spot) + Vector2(0, 1))
		s.hands.work_job_spot(spot)
		t.check(s.jobs.spots_done.has(spot), "X clears them")


func test_campers_come_in_the_warm_seasons(t: TestCase) -> void:
	for site: String in ["nose_island", "birch_point"]:
		var s := _open_camp(site)
		t.check(_to_a_day(s, site, false), "%s: some days nobody comes" % site)
		t.check(not _sprites(s, site).has("obj_tent_a"), "and no tents stand")
		t.check(_to_a_day(s, site, true), "some days they do")
		s.debug.set_time(12 * 60)
		var out := _sprites(s, site)
		t.check(out.has("obj_tent_a") and out.has("obj_tent_c") and out.has("patron_camper_chair"), "tents and campers: %s" % [out])
		var camp: Dictionary = s.far.row(site)["camp"]
		var pay := s.far.earn_for(s.far.row(site), s.clock.absolute_day(), camp)
		t.check(pay >= 15 and pay <= 45, "a small sum (%d)" % pay)
		var other: Variant = s.far.row(site)["earn"]
		var beach := 0 if other == null else s.far.earn_for(s.far.row(site), s.clock.absolute_day())
		s.clock.day += 1
		var had := s.park.money.wallet
		s.far.paid_day = -1
		s.far.morning()
		t.equal(s.park.money.wallet, had + pay + beach, "paid the next morning")
		for d in range(1, s.clock.days_per_season() + 1):
			s.clock.season = 3
			s.clock.day = d
			t.equal(s.far.campers(site, s.clock.absolute_day()), 0, "nobody camps in winter")
		t.equal(TestCase.new_session().far.campers(site, 40), 0, "nor before it's open")


func test_the_fire_of_an_evening(t: TestCase) -> void:
	for site: String in ["nose_island", "birch_point"]:
		var s := _open_camp(site)
		_to_a_day(s, site, true)
		s.debug.force_weather("clear")
		s.debug.set_time(12 * 60)
		t.check(not s.far.camp_fire_lit(site), "%s: no fire at noon" % site)
		s.debug.set_time(20 * 60)
		t.check(s.far.camp_fire_lit(site) and _sprites(s, site).has("obj_fire_ring_lit"), "lit of an evening")
		TestCase.put(s, s.far.camp_fire_pos(site) + Vector2(0, 1))
		t.check(s.camping.near_lit_fire(), "it warms, and you can cook at it")
		t.check(s.pastimes.places_here().has("camp"), "and sit by it")
		t.equal(s.far.glows().size(), 1, "and it glows at night")
		var said := _heard(s)
		s.hands.interact()
		var stories := s.content.rows("campfire_lines").map(func(r: Dictionary) -> String: return str(r["text"]))
		t.check(said.size() == 1 and stories.has(said[0]), "X hears a camper's story: %s" % [said])
		s.debug.force_weather("rain")
		t.check(not s.far.camp_fire_lit(site), "not in the rain")


func test_what_was_there_stays(t: TestCase) -> void:
	var s := _open_camp("birch_point")
	s.jobs.spots_done["birch_float"] = true
	var out := _sprites(s, "birch_point")
	t.check(out.has("obj_beach_umbrella") and out.has("obj_swim_float"), "the beach and the raft in summer")
	t.check(s.far.earn_for(s.far.row("birch_point"), s.clock.absolute_day()) > 0, "and its swimmers")
	var n := _open_camp("nose_island")
	t.check(_sprites(n, "nose_island").has("building_nose_cave"), "the cave")
	t.equal(str(n.far.in_reach(n.far.spot("nose_island") + Vector2(0, 0.5), 1.2).get("what", "")), "cave", "with X at it as before")


func test_an_older_game_has_the_campgrounds(t: TestCase) -> void:
	var a := TestCase.new_session()
	a.jobs.add("open_nose_island", "given")
	a.jobs.add("open_birch_point", "given")
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	d["version"] = 12
	d["sites"]["found"] = ["nose_island", "birch_point"]
	d["sites"]["open"] = ["nose_island"]
	d["jobs"]["spots"].append("birch_float")
	for j: Dictionary in d["jobs"]["jobs"]:
		if j["key"] == "open_nose_island":
			j["finished"] = true
			j["steps_done"] = {"0": true, "1": true}
		elif j["key"] == "open_birch_point":
			j["steps_done"] = {"0": true, "1": true}
	t.check(SaveSystem.upgrade(d), "it opens")
	var s := TestCase.new_session()
	s.from_dict(d)
	t.check(s.jobs.is_done("open_nose_island") and s.sites.sites_open.has("nose_island"), "open, and the job still done")
	t.check(not s.jobs.spot_shown("nose_island_pitches"), "with nothing to clear")
	t.equal((s.jobs.known["open_nose_island"]["steps_done"] as Dictionary).size(), 3, "and every step ticked")
	var half: Dictionary = s.jobs.known["open_birch_point"]["steps_done"]
	t.check(half.has("0") and not half.has("1") and half.has("2"), "one part way keeps what it did: the raft, not the pitches (%s)" % [half])
	s.clock.season = 1
	t.check(_to_a_day(s, "nose_island", true), "and campers already come")


# --- D. the storage trunk -------------------------------------------------------------------

## In the station with a trunk set down, the ranger facing it.
func _with_trunk(item: String = "storage_trunk") -> GameSession:
	var s := TestCase.new_session()
	s.enter_building(Home.STATION)
	s.backpack.clear()
	s.backpack.add(item, 1)
	for y in range(3, 14):
		for x in range(2, 20):
			var at := Vector2(x + 0.5, y + 0.5)
			if s.interiors[Home.STATION].is_solid(Vector2i(x, y)):
				continue
			TestCase.put(s, {"map": Home.STATION, "pos": at})
			for f in 4:
				s.place.facing = f
				if s.home.place_held(item) == "":
					return s
	return s


func test_a_trunk_is_made(t: TestCase) -> void:
	var s := TestCase.new_session()
	var r := s.content.row("recipes", "storage_trunk")
	t.equal(str(r["station"]), "workbench", "at the workbench")
	t.check(s.crafting.recipes_known.has("storage_trunk"), "known from the start")


func test_a_trunk_holds_things(t: TestCase) -> void:
	var s := _with_trunk()
	t.equal(s.home.placed.size(), 1, "set down in the station")
	var opened := []
	s.storage_opened.connect(func(title: String, inv: Inventory) -> void: opened.append([title, inv]))
	s.hands.interact()
	t.equal(opened.size(), 1, "X opens it")
	if opened.size() == 1:
		t.equal(opened[0][0], s.content.text("ui_trunk"), "as a trunk")
		t.equal((opened[0][1] as Inventory).size(), 20, "with room for 20 kinds of thing")
	t.check(s.home.way_ok(), "and nothing is in the way of it")


func test_the_old_trunk_holds_things(t: TestCase) -> void:
	var s := _with_trunk("deco_trunk")
	t.equal(s.home.trunks.size(), 1, "the Old trunk holds things too")


## A trunk set down in a corner when it was only for show.
func test_a_shut_in_trunk_stops_nothing_else(t: TestCase) -> void:
	var s := _with_trunk("deco_trunk")
	var at: Array = s.home.placed[0]["pos"]
	var free := Rect2i(-1, -1, 0, 0)
	for x in range(2, 20):
		for y in range(3, 14):
			if absi(x - int(at[0])) > 4 and s.home.floor_problem(Rect2i(x, y, 1, 1)) == "":
				free = Rect2i(x, y, 1, 1)
	t.check(free.position.x >= 0, "somewhere to put a stool")
	var lay := s.home.layout()
	for d: Vector2i in [Vector2i(-1, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 1), Vector2i(1, 1)]:
		lay.furniture.append({"id": "shut_%s" % d, "kind": "decor", "pos": [int(at[0]) + d.x, int(at[1]) + d.y], "size": [1, 1], "sprite": "deco_stool"})
	t.check(not s.home.way_ok(), "the trunk is shut in")
	t.equal(s.home.way_problem(free), "", "a stool can still go elsewhere")


func test_a_full_trunk_stays_put(t: TestCase) -> void:
	var s := _with_trunk()
	var inv: Inventory = s.home.trunks.values()[0]
	inv.add("stones", 3)
	var said := _heard(s)
	s.home.use_empty_hand()
	t.equal(s.home.placed.size(), 1, "with stones in it, it stays")
	t.check(said.has(s.content.text("home_trunk_full", {"item": "storage trunk"})), "and says why: %s" % [said])
	inv.clear()
	s.home.use_empty_hand()
	t.check(s.home.placed.is_empty() and s.backpack.has("storage_trunk"), "empty, it's picked up")


func test_a_trunk_is_saved_and_counted(t: TestCase) -> void:
	var s := _with_trunk()
	(s.home.trunks.values()[0] as Inventory).add("stones", 7)
	t.equal(s.sites.owned_anywhere("stones"), 7, "counted among what the ranger owns")
	t.check(s.crafting.stores_in_reach().has(s.home.trunks.values()[0]), "and at hand for making")
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.equal(s2.sites.owned_anywhere("stones"), 7, "and kept in a save")
