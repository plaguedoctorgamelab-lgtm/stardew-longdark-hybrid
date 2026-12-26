extends RefCounted
## Player Bot Spec, Stage 2: the bot itself. It plays through verbs only,
## gets stuck loudly, is the same twice on one seed, and its fast slices
## match real speed.


## A park session past First Days' opening, standing at the station door.
func _outside(seed_v: int) -> Array:
	var s := TestCase.new_first_days_session(seed_v)
	var b := Bot.new(s, seed_v, "bot_test_%d" % seed_v)
	b.start()
	if s.place.in_building():
		b.go("park", s.door_front("ranger_station"), 1.0, "outside")
	return [s, b]


func test_walk_to_ends_on_a_standable_tile_in_reach(t: TestCase) -> void:
	var sb := _outside(5101)
	var s: GameSession = sb[0]
	var b: Bot = sb[1]
	var target := s.place.park_pos() + Vector2(14, -9)
	t.check(b.walk_to(target, 1.5, "test walk"), "the walk arrives (%s)" % b.failed)
	t.check(b.pos().distance_to(target) <= 1.5 + 0.5, "it ends within reach")
	t.check(b.standable(b.tile()), "it ends on a standable tile")
	t.equal(b.d.debug_calls.size(), 0, "no debug calls (%s)" % [b.d.debug_calls])


func test_a_planted_wall_trips_the_stuck_detector(t: TestCase) -> void:
	var sb := _outside(5102)
	var s: GameSession = sb[0]
	var b: Bot = sb[1]
	b.plan(s.place.park_pos() + Vector2(3, 0), 1.0)   # builds the park grid
	# A solid tile beside the ranger, told to the planner as open ground.
	var wall := Vector2i(-1, -1)
	var here := b.tile()
	for r in range(1, 8):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var c := here + Vector2i(dx, dy)
				if wall.x < 0 and s.world.is_solid(c) and b.standable(c + Vector2i(0, 1)):
					wall = c
	t.check(wall.x >= 0, "a wall near the station")
	if wall.x < 0:
		return
	b._astar.set_point_solid(wall, false)
	var arrived := b.walk_to(Vector2(wall) + Vector2(0.5, 0.5), 0.2, "into the wall")
	t.check(not arrived, "the walk doesn't claim to arrive")
	t.check(b.failed.begins_with("stuck") or b.failed.begins_with("no way") or b.failed.contains("took"), "the run fails with a reason (%s)" % b.failed)
	t.check(FileAccess.file_exists(b.dump_dir + "/repro.txt"), "and writes its dump")


func test_same_seed_same_story(t: TestCase) -> void:
	var a := GoldenPath.new(5103, "steady")
	a.run(1)
	var b := GoldenPath.new(5103, "steady")
	b.run(1)
	var ea: Array = a.s.events.map(func(e: Dictionary) -> String: return "%s %s %s" % [e["t"], e["kind"], e["detail"]])
	var eb: Array = b.s.events.map(func(e: Dictionary) -> String: return "%s %s %s" % [e["t"], e["kind"], e["detail"]])
	t.equal(ea.size(), eb.size(), "the same number of events")
	var first_diff := -1
	for i in mini(ea.size(), eb.size()):
		if first_diff < 0 and ea[i] != eb[i]:
			first_diff = i
	t.equal(first_diff, -1, "the same events in the same order (first difference: %s / %s)" % [ea[first_diff] if first_diff >= 0 else "", eb[first_diff] if first_diff >= 0 else ""])
	t.equal(a.bot.d.debug_calls.size(), 0, "no debug calls")


func test_turbo_matches_real_speed(t: TestCase) -> void:
	var times: Array[float] = []
	var ends: Array[Vector2i] = []
	for turbo: bool in [false, true]:
		var sb := _outside(5104)
		var s: GameSession = sb[0]
		var b: Bot = sb[1]
		b.turbo = turbo
		var r0 := b.d.real_seconds
		b.walk_to(s.place.park_pos() + Vector2(18, -6), 1.0, "turbo test")
		times.append(b.d.real_seconds - r0)
		ends.append(b.tile())
	t.check(times[0] > 1.0, "the walk takes time (%.2f s)" % times[0])
	t.check(absf(times[1] - times[0]) <= times[0] * 0.02, "turbo's time is within 2%% of real speed (%.2f vs %.2f s)" % [times[1], times[0]])
	t.equal(ends[1], ends[0], "and ends on the same tile")


func test_first_days_checkpoint_and_pack_check(t: TestCase) -> void:
	var g := GoldenPath.new(5105, "steady")
	t.equal(g.run(1), 1, "First Days is reached (%s)" % g.bot.failed)
	t.check(g.checkpoints.has("first_days") and bool(g.checkpoints["first_days"]["same"]), "its checkpoint loads back the same (%s)" % [g.checkpoints])
	t.equal(g.pack_problems.size(), 0, "no job thing in the pack twice (%s)" % [g.pack_problems])


func test_a_planted_lock_fails_as_a_stall(t: TestCase) -> void:
	var g := GoldenPath.new(5106, "steady")
	g.run(1)
	g.planted_lock = true
	g.max_days = 8
	g.run(2)
	t.check(g.bot.failed.begins_with("stall"), "nothing doable for 3 mornings is a stall (%s)" % g.bot.failed)


func test_an_unknown_step_kind_fails_and_names_it(t: TestCase) -> void:
	var g := GoldenPath.new(5107, "steady")
	g.run(1)
	var k := g._next_job()
	t.check(k != "", "a job is on the clipboard after First Days")
	if k == "":
		return
	var stp: Dictionary = g.s.jobs.def(k)["steps"][g.s.jobs.pages.next_step(k)]
	var was := str(stp["kind"])
	stp["kind"] = "planted_mystery"
	var got := g._next_job()
	stp["kind"] = was
	t.equal(got, "", "no job is picked")
	t.check(g.bot.failed.contains("planted_mystery"), "the run fails naming the step kind (%s)" % g.bot.failed)
