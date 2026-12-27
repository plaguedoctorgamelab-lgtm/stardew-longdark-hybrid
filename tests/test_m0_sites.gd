extends RefCounted
## M0 step 6, the Phase 6 group (Mark's decision, 18 Dec 2026): every site
## can be found and opened. One park, every blocking spot cleared (the gates,
## the bridge's gap: their own jobs are tested where they're built), summer's
## low water. From the station door the ranger can walk (chopping and
## clearing what's in the way) to every site's door; the islands are reached
## over winter's ice. At each site, standing at its door finds it; then its
## steps are done as the ranger does them: X maps it, trail is dug from the
## station along the walk, its building is repaired, a sign goes up. Settling
## a magic site is its creature's or its own job (test_m0_creatures, and the
## 6b, region and Hollowpine tests); here it is marked done. Then it's
## declared open.

const W := 1472


func _free_near(s: GameSession, at: Vector2) -> Vector2:
	for r in range(0, 4):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var tt := Vector2i(at) + Vector2i(dx, dy)
				if not s.world.is_solid(tt):
					return Vector2(tt) + Vector2(0.5, 0.5)
	return at


## A walk from the station door over everything the ranger can stand on or
## clear (trail_only: only over ground that is or can be made trail, by the
## shovel or a boardwalk): the parent of each tile reached (-1: not reached).
func _walks(s: GameSession, trail_only: bool = false) -> PackedInt32Array:
	# What already counts as trail (the railway too), and what can be made so.
	var can: Array = (s.tuning.value("sites.reach_grounds") as Array).duplicate()
	can.append_array(s.tuning.value("trail.diggable"))
	can.append_array(s.tuning.value("trail.boardwalk_on"))
	var from := PackedInt32Array()
	from.resize(W * W)
	from.fill(-1)
	var a := Vector2i(s.door_front("ranger_station"))
	from[a.y * W + a.x] = a.y * W + a.x
	var q := PackedInt32Array([a.y * W + a.x])
	var head := 0
	while head < q.size():
		var i := q[head]
		head += 1
		var t := Vector2i(i % W, i / W)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var u := t + d
			if u.x < 0 or u.y < 0 or u.x >= W or u.y >= W or from[u.y * W + u.x] >= 0:
				continue
			if s.world.is_solid(u) and s.land.obstacle_at(u).is_empty():
				continue
			if trail_only and not can.has(s.travel.trail_ground_at(u)):
				continue
			from[u.y * W + u.x] = i
			q.append(u.y * W + u.x)
	return from


## The tile nearest a site's door that the walk reached, or (-1, -1).
func _reached_near(from: PackedInt32Array, p: Vector2i) -> Vector2i:
	for r in range(0, 4):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var u := p + Vector2i(dx, dy)
				if u.x >= 0 and u.y >= 0 and u.x < W and u.y < W and from[u.y * W + u.x] >= 0:
					return u
	return Vector2i(-1, -1)


## The post or cairn a landmark is mapped at (X at it), near a point.
func _post_of(s: GameSession, landmark: String, at: Vector2) -> Vector2:
	for dy in range(-16, 17):
		for dx in range(-16, 17):
			var o := s.world.interactive_near(at + Vector2(dx, dy), 0.8)
			if not o.is_empty() and str(o["interact"]) == "landmark:" + landmark:
				return Vector2(o["pos"])
	return Vector2.INF


func _ready_park(s: GameSession, season: String) -> void:
	s.debug.far_bank("bridge")
	s.debug.far_bank(season)
	for id: String in s.jobs.spot_ids():
		if bool(s.jobs.spot_row(id).get("blocks", false)):
			s.jobs.spots_done[id] = true
	s.jobs.spots_done["ford_set"] = true   # the way over the south's creek (M3 piece 4)
	s.vehicles.apply_bridge()
	s.jobs.sync_blocks()


func test_every_site_can_be_found_and_opened(t: TestCase) -> void:
	var s := TestCase.new_session()
	_ready_park(s, "summer")
	var walk := _walks(s)
	var from := _walks(s, true)
	var opened := 0
	var land := []
	var late := []
	for r: Dictionary in s.content.rows("sites"):
		var id := str(r["id"])
		if str(r.get("reach", "trail")) == "water":
			continue
		if s.regions.region_at(s.sites.site_door(id)) == "river_and_swamp":
			# Shut until M3 piece 5 gives it a way in: then this goes, and its places are walked to like the rest.
			t.check(_reached_near(walk, Vector2i(s.sites.site_door(id))).x < 0, "%s: no way in yet" % id)
			continue
		land.append(id)
		t.check(_reached_near(walk, Vector2i(s.sites.site_door(id))).x >= 0, "%s: walked to from the station" % id)
		var near := _reached_near(from, Vector2i(s.sites.site_door(id)))
		t.check(near.x >= 0, "%s: trail can be laid to it from the station" % id)
		if near.x < 0:
			continue
		# Dig the walk back to the station as trail.
		var i := near.y * W + near.x
		while from[i] != i:
			var tt := Vector2i(i % W, i / W)
			if not s.land.obstacle_at(tt).is_empty():
				s.debug.clear_obstacle(tt)
			var g := s.world.ground_at(tt)
			if not (s.tuning.value("sites.reach_grounds") as Array).has(g):
				if (s.tuning.value("trail.boardwalk_on") as Array).has(g):
					s.land._set_boardwalk(tt, true)
				else:
					s.debug.dig(tt)
			i = from[i]
	for id: String in land:
		var r := s.content.row("sites", id)
		TestCase.put(s, _free_near(s, s.sites.site_door(id)))
		s.sites._look_for_sites()
		t.check(s.sites.sites_found.has(id), "%s: found at its door" % id)
		s.clock.set_minute(12 * 60)
		if not s.map.is_landmark_mapped(str(r["landmark"])):
			s.hands.interact()
		if not s.map.is_landmark_mapped(str(r["landmark"])):
			TestCase.put(s, _free_near(s, s.sites.site_pos(id)))
			s.hands.interact()
		if not s.map.is_landmark_mapped(str(r["landmark"])):
			var post := _post_of(s, str(r["landmark"]), s.sites.site_door(id))
			if post != Vector2.INF:
				TestCase.put(s, _free_near(s, post + Vector2(0, 1)))
				s.hands.interact()
		t.check(s.sites.site_step_done(id, "map"), "%s: mapped with X" % id)
		t.check(s.sites.site_step_done(id, "reach"), "%s: joined to the station by trail" % id)
		for sp: Variant in r.get("repair_spots", []):
			s.jobs.spots_done[str(sp)] = true
		if str(r["structure"]) != "":
			s.debug.repair_all(str(r["structure"]), true)
		t.check(s.sites.site_step_done(id, "repair"), "%s: repaired" % id)
		t.check(s.debug.sign_near(s.sites.site_door(id), str(r["landmark"])), "%s: a sign goes up" % id)
		t.check(s.sites.site_step_done(id, "sign"), "%s: signed" % id)
		if not s.sites.site_step_done(id, "settle"):
			s.debug.site_step(id, "settle", true)
		# The lookout wants its aerial up, the cutting its rock cleared, and a region's last place its job,
		# which comes once the rest are open (M3 piece 1).
		if not s.sites.site_step_done(id, "waits"):
			t.check(not s.sites.open_site(id), "%s: waits for its own work" % id)
			s.jobs.spots_done["cedar_radio"] = true
			for v: Array in s.world.meta["trail_job_points"]["cutting_rockfall"]:
				s.debug.clear_obstacle(Vector2i(int(v[0]), int(v[1])))
			s.jobs.update(true)
			late.append(id)
			continue
		if s.sites.open_site(id):
			opened += 1
		t.check(s.sites.sites_open.has(id), "%s: declared open" % id)
	for id: String in late:
		if not s.jobs.known.has("open_" + id):
			s.jobs.add("open_" + id, "given")
		if s.sites.open_site(id):
			opened += 1
		t.check(s.sites.sites_open.has(id), "%s: declared open, its work done" % id)
	print("    %d land sites found and opened" % opened)
	t.equal(opened, land.size(), "every land site opened")


func test_every_island_is_found_over_the_ice(t: TestCase) -> void:
	var s := TestCase.new_session()
	_ready_park(s, "freeze")
	s.clock.day = 20
	s.finds._apply_seasons()
	var from := _walks(s)
	var n := 0
	for r: Dictionary in s.content.rows("sites"):
		var id := str(r["id"])
		if str(r.get("reach", "trail")) != "water":
			continue
		n += 1
		var near := _reached_near(from, Vector2i(s.sites.site_door(id)))
		t.check(near.x >= 0, "%s: walked to over the ice" % id)
		TestCase.put(s, Vector2(near) + Vector2(0.5, 0.5))
		s.sites._look_for_sites()
		t.check(s.sites.sites_found.has(id), "%s: found" % id)
		t.check(s.sites.site_step_done(id, "reach"), "%s: an island counts as reached once found" % id)
	t.check(n > 0, "the islands are in the table")
