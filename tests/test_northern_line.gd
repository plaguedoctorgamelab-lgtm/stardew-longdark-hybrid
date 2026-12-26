extends RefCounted
## M3 piece 2: the Northern Line (docs/Northern Line Spec.md). Each test names
## the line of its "Done when" that it proves.

const FORD := Vector2i(868, 712)
const ICE := Vector2i(872, 752)


func _open(s: GameSession, ids: Array) -> void:
	for id: String in ids:
		s.regions.opened[id] = s.regions.today()


func _season(s: GameSession, season: int, day: int) -> void:
	s.clock.season = season
	s.clock.day = day
	s.finds._apply_seasons()


func _heard(s: GameSession) -> Array:
	var said := []
	s.message.connect(func(m: String) -> void: said.append(m))
	return said


func _rockfall(s: GameSession) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(738, 751):
		for x in range(730, 752):
			if s.world.object_at(Vector2i(x, y)) == "rockfall":
				out.append(Vector2i(x, y))
	return out


## 1: the river's ford and ice are there only once both its banks are open.
func test_the_river_is_a_border_in_every_season(t: TestCase) -> void:
	for open: Array in [[], ["skull_lake_north"], ["northern_line"]]:
		var s := TestCase.new_session()
		_open(s, open)
		_season(s, 1, 5)
		t.check(s.world.is_solid(FORD), "no ford in summer with %s open" % [open])
		_season(s, 3, 20)
		t.check(s.world.is_solid(ICE), "no ice crossing in winter with %s open" % [open])
	var s2 := TestCase.new_session()
	_open(s2, ["northern_line", "skull_lake_north"])
	_season(s2, 1, 5)
	t.check(not s2.world.is_solid(FORD), "both open: the summer ford")
	_season(s2, 3, 20)
	t.check(not s2.world.is_solid(ICE), "both open: the ice crossing")


## 1: the canoe can't land on a bank whose region isn't open, and says why.
func test_the_canoe_cannot_land_on_a_shut_bank(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	s.jobs.unlocks["canoe"] = true
	var bank := Vector2i(-1, -1)
	for x in range(850, 875):
		if s.vehicles.is_water(Vector2i(x, 700)):
			bank = Vector2i(x, 700)
			break
	t.check(bank.x > 0, "the river's west edge")
	s.vehicles.canoe_pos = Vector2(bank) + Vector2(0.5, 0.5)
	s.vehicles.board("canoe")
	s.place.turn(GameSession.FACING_LEFT)
	t.equal(s.vehicles.leave(), s.content.text("fb_shut_bank"), "it says why")
	t.equal(s.place.riding, "canoe", "still in the canoe")
	_open(s, ["northern_line"])
	s.vehicles.leave()
	t.equal(s.place.riding, "", "open: out on the bank")


## 1, 13: a ranger left behind the walls of a shut region is brought home; one
## in an open region, or by the lake with the bridge mended, stays put.
func test_nobody_is_left_in_a_shut_region(t: TestCase) -> void:
	var spot := Vector2(700.5, 744.5)
	var s := TestCase.new_session()
	s.visit.leave_town()
	TestCase.put(s, spot)
	t.equal(s.vehicles.come_down(), s.content.text("fb_river_came_back"), "brought back, with a line")
	t.equal(s.place.building(), Home.STATION, "to the station")
	var s2 := TestCase.new_session()
	s2.visit.leave_town()
	_open(s2, ["northern_line"])
	TestCase.put(s2, spot)
	t.equal(s2.vehicles.come_down(), "", "open: left where they are")
	var s3 := TestCase.new_session()
	s3.visit.leave_town()
	TestCase.put(s3, s3.world.spawn("landing"))
	t.equal(s3.vehicles.come_down(), "", "the far bank has no walls")


## Mark's answer 3: the border runs down the river.
func test_the_border_runs_down_the_river(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.equal(s.regions.region_at(s.world.landmark_pos("upfalls")), "skull_lake_north", "the far bank's place is the lake's")
	for y: int in [620, 650, 700, 744, 780]:
		var west := Vector2i(840, y)
		while west.x < 900 and not s.vehicles.is_water(west):
			west.x += 1
		var east := west
		while s.vehicles.is_water(east):
			east.x += 1
		t.equal(s.regions.region_at(Vector2(west) - Vector2(1, 0)), "northern_line", "the west bank at %d" % y)
		t.equal(s.regions.region_at(Vector2(east) + Vector2(2, 0)), "skull_lake_north", "the east bank at %d" % y)


## 5: the railcar stops at the rockfall and a line says why; cleared, it runs on.
func test_the_railcar_stops_at_the_block(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	_open(s, ["hollowpine_woods", "northern_line"])
	s.jobs.spots_done["halt_railcar"] = true
	s.vehicles.place_new()
	s.vehicles.railcar_pos = Vector2(700.5, 744.5)
	s.vehicles.board("railcar")
	t.check(not _rides(s, 700, 800), "blocked")
	var said := _heard(s)
	s.place.step(Vector2(733.5, 744.5))
	s.vehicles.update()
	t.equal(said, [], "nothing said on the way")
	s.place.step(Vector2(738.5, 744.5))
	for i in 3:
		s.vehicles.update()
	t.equal(said, [s.content.text("nl_line_blocked")], "it says why, once")
	for at in _rockfall(s):
		s.land._set_cleared(at, "rockfall", true)
	t.check(_rides(s, 700, 858), "cleared: on to the river")


## Whether the railcar can be driven from one x to another along the line.
func _rides(s: GameSession, from: int, to: int) -> bool:
	var seen := {Vector2i(from, 744): true}
	var queue: Array[Vector2i] = [Vector2i(from, 744)]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		if at.x == to:
			return true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(at + d) and at.x >= from and not s.vehicles.blocks(at + d):
				seen[at + d] = true
				queue.append(at + d)
	return false


## The rockfall is broken up with the hammer, a few blows a rock.
func test_the_hammer_clears_the_rockfall(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	var rocks := _rockfall(s)
	t.equal(rocks.size(), 12, "twelve rocks")
	TestCase.put(s, Vector2(737.5, 744.5))
	s.place.turn(GameSession.FACING_RIGHT)
	s.place.step(Vector2(739.4, 744.5))
	t.check(not s.land.obstacle_in_reach("hammer").is_empty(), "in reach")
	if not s.backpack.has("hammer"):
		s.backpack.add("hammer", 1)
	for i in s.backpack.slots.size():
		if s.backpack.item_at(i) == "hammer":
			s.selected_slot = i
	t.equal(s.selected_item(), "hammer", "hammer in hand")
	t.equal(s.guide.use_hint(), s.content.text("hint_c_clear"), "the hint says so")
	for i in s.tuning.integer("clearing.rockfall.actions"):
		s.needs.energy = 100.0
		s.hands.use_item()
	t.equal(_rockfall(s).size() - s.land.cleared.size(), 11, "one rock gone")


## 11: each place's trail has gaps to mend, and the lookout stands.
func test_the_land_has_its_places(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in ["quarry_pool", "fire_watch"]:
		t.check((s.world.meta["site_trails"] as Dictionary).has(id), "%s has a trail" % id)
	t.check(s.structures.ids().has("fire_watch"), "the lookout is a building to mend")
	t.check(not s.structures.is_open("fire_watch"), "not mended yet")
