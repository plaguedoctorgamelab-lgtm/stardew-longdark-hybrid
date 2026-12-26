extends RefCounted
## Tracker fixes from Mark's 0.9.8 play test (#72 to #80).


## The nearest tile that can be stood on, beside a point.
func _free_near(s: GameSession, at: Vector2) -> Vector2:
	for r in range(0, 4):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var tt := Vector2i(at) + Vector2i(dx, dy)
				if not s.world.is_solid(tt):
					return Vector2(tt) + Vector2(0.5, 0.5)
	return at


## #77: every site with no building maps with X at its spot or by its
## landmark (the landing's clearing is five tiles from its spot).
func test_bare_sites_map_at_spot_or_landmark(t: TestCase) -> void:
	for r: Dictionary in TestCase.new_session().content.rows("sites"):
		if str(r["structure"]) != "":
			continue
		var id := str(r["id"])
		if TestCase.new_session().hands._landmark_has_post(str(r["landmark"])):
			continue
		for where in ["spot", "landmark"]:
			var s := TestCase.new_session()
			s.debug.far_bank("bridge")
			s.clock.set_minute(12 * 60)
			if s.map.is_landmark_mapped(str(r["landmark"])):
				continue
			var at := s.sites.site_door(id) if where == "spot" else s.sites.site_pos(id)
			TestCase.put(s, _free_near(s, at))
			s.sites.sites_found[id] = true
			s.hands.interact()
			t.check(s.map.is_landmark_mapped(str(r["landmark"])), "%s maps with X by its %s" % [id, where])


func test_the_landing_is_declared_open_by_its_clearing(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.far_bank("bridge")
	for step in GameSession.SITE_STEPS:
		s.debug.site_step("river_landing", step, true)
	s.sites.sites_found["river_landing"] = true
	TestCase.put(s, _free_near(s, s.sites.site_pos("river_landing")))
	var asked: Array = []
	s.confirm_requested.connect(func(k: String, _m: String) -> void: asked.append(k))
	s.hands.interact()
	t.check(s.map.is_landmark_mapped("dusk_river_landing"), "the first X maps it")
	# Site Jobs Rework (0.11.3): no "declare it open": it opens itself.
	s.sites._auto_open_sites()
	t.check(s.sites.sites_open.has("river_landing"), "and it's open")
	t.equal(asked, [], "no question asked")


func test_lantern_night_starts_in_the_square(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.town_open = true
	s.clock.season = 0
	s.clock.day = 20
	s.clock.set_minute(1100)
	s.visit.enter_town()
	var said: Array = []
	s.message.connect(func(m: String) -> void: said.append(m))
	# Walk from the gate to the square's middle.
	var to := Vector2(35.5, 35.5)
	while s.place.street_pos().distance_to(to) > 0.5:
		TestCase.put(s, {"map": Place.TOWN, "pos": s.place.street_pos().move_toward(to, 0.5)})
		s.process(0.1)
	for i in 400:
		s.process(1.0)
		if s.festivals.active != "":
			break
	t.equal(s.festivals.active, "lantern_night", "it starts at seven in the square")
	# #79: a step out of the square asks, and staying keeps it on.
	TestCase.put(s, {"map": Place.TOWN, "pos": Vector2(47.5, 35.5)})
	s.process(0.1)
	t.equal(s.pending_confirm, "fest_leave", "a step out asks first")
	s.answer_confirm(false)
	t.equal(s.festivals.active, "lantern_night", "staying keeps it on")
	t.check(s.festivals.in_area("lantern_night", s.place.street_pos()), "back in the square")


## #80: the broken cart has an arrow over it while its job wants it fixed.
func test_the_cart_to_fix_has_an_arrow(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.far_bank("bridge")
	s.debug.open_site("logging_camp")
	s.jobs.update(true)
	if not s.jobs.is_active("fix_cart"):
		s.jobs.add("fix_cart", "test")
	for it: String in ["repair_kit", "rope", "rope"]:
		s.backpack.add(it, 1)
	s.jobs.update(true)
	var at := s.jobs.spot_pos("cart_fix")
	var marked := false
	for m: Dictionary in s.jobs.pages.clear_marks():
		if (m["pos"] as Vector2).distance_to(at) < 1.0:
			marked = true
	t.check(s.jobs.spot_shown("cart_fix"), "the broken cart is on the ground")
	t.check(marked, "with an arrow over it")


## #74: with a full backpack, a felled tree's firewood lands at your feet.
func test_firewood_with_a_full_pack_lands_on_the_ground(t: TestCase) -> void:
	var s := TestCase.new_session()
	var w := s.world
	var tree := Vector2i(-1, -1)
	for y in range(100, 200):
		for x in range(120, 200):
			var tile := w.r1(x, y)
			if tree.x < 0 and w.object_at(tile) in ["tree_pine", "tree_fir", "tree_oak"] and not w.is_solid(tile + Vector2i(-1, 0)):
				TestCase.put(s, Vector2(tile.x - 0.5, tile.y + 0.5))
				s.place.turn(GameSession.FACING_RIGHT)
				tree = tile
	s.debug.add_item("axe")
	for id: String in s.content.ids("items"):
		s.backpack.add(id, 999)
	t.equal(s.backpack.add("firewood", 1), 1, "the pack is full")
	var res := s.land.chop()
	t.check(res.get("ok", false), "the tree is felled")
	t.check(s.ground.piles.has(s.place.park_tile()), "a pile at your feet")
	t.check((s.ground.piles[s.place.park_tile()] as Inventory).count("firewood") > 0, "of firewood")


## #78: litter never lands by a door, where X opens the door instead.
func test_no_litter_by_doors(t: TestCase) -> void:
	var s := TestCase.new_session()
	var door := s.door_front("ranger_station")
	s.park.scatter_litter(door, 30, 6.0, 7)
	for i in 200:
		s.park._drop_litter_near(Vector2i(door))
	t.check(not s.park.litter.is_empty(), "litter fell round about")
	for l: Vector2i in s.park.litter:
		t.check(not s.park.near_door(l), "none by the door (%s)" % l)
