extends RefCounted
## World: chunks load and unload as the ranger moves; walking times to the
## four landmarks are within 10% of target. (Baking twice gives identical
## chunks is checked by tools/run_tests.py, since baking is a Python tool.)

var _tree: SceneTree


func _scene_tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_chunks_load_and_unload(t: TestCase) -> void:
	var s := TestCase.new_session()
	var view := WorldView.new()
	_scene_tree().root.add_child(view)
	var r := RangerSprite.new()
	view.setup(s, r)
	view.update_chunks(true)
	var first := view.loaded.keys().duplicate()
	t.check(first.size() > 0 and first.size() <= 9, "a few chunks loaded at the station (%d)" % first.size())
	t.check(view.loaded.has(s.world.chunk_of(s.place.park_tile())), "the ranger's chunk is loaded")
	s.debug.teleport("cabin")
	view.update_chunks(true)
	var second := view.loaded.keys()
	t.check(second.size() <= 9, "still only a few chunks loaded (%d)" % second.size())
	for c: Vector2i in first:
		t.check(not view.loaded.has(c), "chunk %s near the station was unloaded" % c)
	t.check(view.loaded.has(s.world.chunk_of(s.place.park_tile())), "the cabin's chunk is loaded")
	t.check(view.ground_layer.get_cell_source_id(s.place.park_tile()) >= 0, "ground drawn under the ranger")
	t.check(view.ground_layer.get_cell_source_id(s.world.r1(5, 230)) < 0, "ground near the station no longer drawn")
	# Gradual loading while walking: work is spread over frames.
	s.debug.teleport("station")
	view.update_chunks(true)
	TestCase.put(s, s.place.park_pos() + Vector2(40, 0))
	view.update_chunks(false)
	t.check(view.is_busy(), "new chunks are placed over several frames")
	var frames := 1
	while view.is_busy() and frames < 1000:
		view.update_chunks(false)
		frames += 1
	t.check(frames > 1 and not view.is_busy(), "all placed after %d frames" % frames)
	t.check(view.loaded.has(s.world.chunk_of(s.place.park_tile())), "the new chunk is in place")
	view.queue_free()


func test_data_cache_is_trimmed(t: TestCase) -> void:
	var s := TestCase.new_session()
	for x in range(5, 380, 8):
		s.world.ground_at(s.world.r1(x, 100))
	var keep := s.world.chunk_of(s.world.r1(0, 100))
	s.world.trim_cache(keep, 1)
	for c: Vector2i in s.world.cached_chunks():
		t.check(absi(c.x - keep.x) <= 1, "far chunk %s dropped from memory" % c)


## Walks the ranger along a trail route with the real movement code, in clear
## weather, and returns the game minutes it takes.
func _walk_route(s: GameSession, route_name: String) -> float:
	var pts := s.world.route(route_name)
	TestCase.put(s, pts[0])
	var dt := 1.0 / 60.0
	var seconds := 0.0
	var i := 1
	var guard := 0
	while i < pts.size() and guard < 200000:
		guard += 1
		var to := pts[i] - s.place.park_pos()
		if to.length() < 0.15:
			i += 1
			continue
		var step := s.speed_tiles_per_second() * dt
		if step >= to.length():
			# Arrive exactly, counting only the fraction of the frame used.
			seconds += dt * to.length() / step
			TestCase.put(s, pts[i])
			i += 1
			continue
		s.move(to, dt)
		seconds += dt
	var real_per_step := s.tuning.num("time.real_seconds_per_step")
	return seconds / real_per_step * s.tuning.num("time.minutes_per_step")


func test_walking_times(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	s.debug.drain(false, false)
	var targets: Dictionary = s.world.meta["route_targets_minutes"]
	for route: String in ["forest_edge", "fork", "outlook", "cabin"]:
		var minutes := _walk_route(s, route)
		var target := float(targets[route])
		print("        walk to %-12s %5.1f game minutes (target %d)" % [route, minutes, target])
		t.near(minutes, target, target * 0.10, "walking time to %s" % route)


func test_routes_reach_their_landmarks(t: TestCase) -> void:
	var s := TestCase.new_session()
	var cabin := s.world.route("cabin")
	t.check(cabin[cabin.size() - 1].distance_to(s.door_front("test_cabin")) < 2.0, "cabin route ends at the cabin door")
	var outlook := s.world.route("outlook")
	t.check(outlook[outlook.size() - 1].distance_to(s.world.landmark_pos("scenic_outlook")) < 2.0, "outlook route ends at the outlook")
	var edge := s.world.route("forest_edge")
	var end := edge[edge.size() - 1]
	t.check(s.world.ground_at(Vector2i(floori(end.x) + 2, floori(end.y))) == "forest_floor" or s.world.ground_at(Vector2i(floori(end.x) + 3, floori(end.y))) == "forest_floor", "forest edge route ends where the trees begin")


func test_ford_is_shallow_and_pool_is_deep(t: TestCase) -> void:
	var s := TestCase.new_session()
	var fork := s.world.route("fork")
	var crossed_shallows := false
	for p in fork:
		var g := s.world.ground_at(Vector2i(floori(p.x), floori(p.y)))
		t.check(g != "deep_water", "the trail never crosses deep water")
		if g == "shallows":
			crossed_shallows = true
	t.check(crossed_shallows, "the trail fords the stream through shallows")
	t.equal(s.world.ground_at(s.world.r1(221, 62)), "deep_water", "the pool north of the ford is deep")


## Art Request 03: each ground mixes its four versions and scatters small
## details, trees show two versions, and a tile always looks the same.
func test_ground_and_tree_variety(t: TestCase) -> void:
	var s := TestCase.new_session()
	var view := WorldView.new()
	_scene_tree().root.add_child(view)
	view.setup(s, RangerSprite.new())
	view.update_chunks(true)
	var seen := {}
	var details := 0
	var on_objects := 0
	var trees := {}
	for c: Vector2i in view.loaded:
		for y in s.world.chunk_size:
			for x in s.world.chunk_size:
				var tile := c * s.world.chunk_size + Vector2i(x, y)
				if s.world.ground_at(tile) == "grass":
					var v := view.ground_layer.get_cell_atlas_coords(tile).x
					seen[v] = int(seen.get(v, 0)) + 1
				if view.detail_layer.get_cell_source_id(tile) >= 0:
					details += 1
					if s.world.object_at(tile) != "":
						on_objects += 1
				var kind := s.world.object_at(tile)
				if kind.begins_with("tree_") and not s.land.chopped.has(tile):
					trees[view.object_layer.get_cell_source_id(tile)] = true
	var versions := (s.content.row("art_variety", "ground_grass")["pictures"] as Array).size()
	t.equal(seen.size(), versions, "all %d grass versions are used" % versions)
	t.check(int(seen.get(0, 0)) > int(seen.get(1, 0)), "the plain grass is the most common")
	t.check(details > 0, "small details are scattered (%d)" % details)
	t.equal(on_objects, 0, "never under an object")
	t.check(trees.size() >= 2, "trees show more than one version (%d)" % trees.size())
	var a := Vector2i(17, 1300)
	t.equal(WorldView.tile_roll(a, 0), WorldView.tile_roll(a, 0), "a tile always rolls the same")
	view.queue_free()


func test_things_cast_shadows(t: TestCase) -> void:
	var s := TestCase.new_session()
	var view := WorldView.new()
	_scene_tree().root.add_child(view)
	var ranger := RangerSprite.new()
	view.setup(s, ranger)
	view.update_chunks(true)
	var trees := 0
	var shaded := 0
	for c: Vector2i in view.loaded:
		for y in s.world.chunk_size:
			for x in s.world.chunk_size:
				var tile := c * s.world.chunk_size + Vector2i(x, y)
				if s.world.object_at(tile).begins_with("tree_") and not s.land.chopped.has(tile) and not s.land.cleared.has(tile):
					trees += 1
					if view.shadow_layer.get_cell_source_id(tile) >= 0:
						shaded += 1
	t.check(trees > 0, "there are trees nearby (%d)" % trees)
	t.equal(shaded, trees, "every standing tree has a shadow")
	t.check(ranger.has_node("Shadow"), "the ranger has a shadow")
	for id: String in view.building_sprites:
		t.check((view.building_sprites[id] as Node).has_node("Shadow"), "%s has a shadow" % id)
	view.queue_free()
	ranger.queue_free()


## Mark, 23 December 2026: the maples, birches and aspens are green in spring
## and summer, and turn when autumn comes.
func test_the_trees_turn_in_autumn(t: TestCase) -> void:
	var s := TestCase.new_session()
	var view := WorldView.new()
	_scene_tree().root.add_child(view)
	view.setup(s, RangerSprite.new())
	s.visit.leave_town()
	# The nearest oak wood to the station.
	var home := Vector2i(s.door_front("ranger_station"))
	var oak := Vector2i.ZERO
	for r in range(4, 200, 4):
		for d: Vector2i in [Vector2i(r, 0), Vector2i(r, r), Vector2i(0, r), Vector2i(-r, r), Vector2i(-r, 0), Vector2i(-r, -r), Vector2i(0, -r), Vector2i(r, -r)]:
			if oak == Vector2i.ZERO and s.world.object_at(home + d) == "tree_oak":
				oak = home + d
	TestCase.put(s, Vector2(oak) + Vector2(0.5, 1.5))
	view.update_chunks(true)
	var turning: Array = (s.content.row("art_variety", "obj_tree_oak")["green"] as Dictionary).keys()
	t.equal(turning.size(), 6, "two maples, two birches and two aspens turn")
	var seen := {}
	for season in [0, 1, 2, 0]:
		s.clock.season = season
		view.update_chunks(true)
		var green := 0
		var turned := 0
		for c: Vector2i in view.loaded:
			for y in s.world.chunk_size:
				for x in s.world.chunk_size:
					var tile := c * s.world.chunk_size + Vector2i(x, y)
					var id := view.object_layer.get_cell_source_id(tile)
					if id < 0:
						continue
					var pic := (view.object_layer.tile_set.get_source(id) as TileSetAtlasSource).texture.resource_path.get_file().get_basename()
					green += int(pic.ends_with("_green"))
					turned += int(turning.has(pic))
		seen[season] = [green, turned]
		if season < 2:
			t.check(green > 0 and turned == 0, "season %d: %d green, %d turned" % [season, green, turned])
		else:
			t.check(green == 0 and turned > 0, "season %d: %d green, %d turned" % [season, green, turned])
	view.queue_free()


## The cart trail's ruts: one pair down the middle, running with the road.
func test_the_cart_trail_has_one_pair_of_ruts(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.vehicles._baked_cart.clear()
	for along in 20:
		for side in 3:
			s.vehicles.widened[Vector2i(100 + side, 200 + along)] = true
			s.vehicles.widened[Vector2i(200 + along, 100 + side)] = true
	t.equal(s.vehicles.rut_ground(Vector2i(101, 210)), "cart_trail", "a road running north and south")
	t.equal(s.vehicles.rut_ground(Vector2i(210, 101)), "cart_trail_across", "a road running east and west")
	for edge: Vector2i in [Vector2i(100, 210), Vector2i(102, 210), Vector2i(210, 100), Vector2i(210, 102), Vector2i(50, 50)]:
		t.equal(s.vehicles.rut_ground(edge), "trail", "plain trail at %s" % edge)
