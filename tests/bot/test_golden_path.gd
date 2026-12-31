extends RefCounted
## Player Bot Spec, Stage 4: the golden path, on demand only
## (python tools/run_tests.py golden). One seed by default; set
## SR_GOLDEN_SEEDS=3 for three, SR_GOLDEN_FIRST for another first seed, SR_GOLDEN_GOALS to stop early,
## SR_GOLDEN_WAY=canoe to go down the river to Skull Lake South's first place and stop there,
## SR_GOLDEN_YEAR=1 to play on to the end of the first winter (2: and on into the second year, till every goal is reached),
## SR_GOLDEN_FROM=<a checkpoint save> to go on from there.

const ON_DEMAND := "golden"


func _seeds() -> Array[int]:
	var n := int(OS.get_environment("SR_GOLDEN_SEEDS")) if OS.get_environment("SR_GOLDEN_SEEDS") != "" else 1
	var out: Array[int] = []
	var first := int(OS.get_environment("SR_GOLDEN_FIRST")) if OS.get_environment("SR_GOLDEN_FIRST") != "" else 2026
	for i in n:
		out.append(first + i)
	return out


func test_golden_path(t: TestCase) -> void:
	var goals := int(OS.get_environment("SR_GOLDEN_GOALS")) if OS.get_environment("SR_GOLDEN_GOALS") != "" else GoldenPath.GOALS.size()
	for sd: int in _seeds():
		var from := OS.get_environment("SR_GOLDEN_FROM")
		var g := GoldenPath.new(sd, "steady") if from == "" else GoldenPath.from_save(from, sd)
		g.by_canoe = OS.get_environment("SR_GOLDEN_WAY") == "canoe"
		if g.by_canoe:
			g.stop_site = "patrol_hut"
		g.years = int(OS.get_environment("SR_GOLDEN_YEAR"))
		g.max_days = maxi(g.max_days, 112 * g.years)
		var reached := g.run(goals)
		var path := g.write_log()
		print("        seed %d: reached %d of %d goals; log %s" % [sd, reached, goals, path])
		if not g.bot.ok():
			print("        stopped: %s" % g.bot.failed)
		if g.by_canoe:
			t.check(g.s.sites.sites_found.has("patrol_hut"), "seed %d goes down the river to the south's first place (%s)" % [sd, g.bot.failed])
		elif g.years > 0:
			t.check(g.s.clock.year > 1, "seed %d plays to the end of winter (%s)" % [sd, g.bot.failed])
		else:
			t.equal(reached, goals, "seed %d reaches every goal (%s)" % [sd, g.bot.failed])
		t.equal(g.bot.d.debug_calls.size(), 0, "no debug call after the start (%s)" % [g.bot.d.debug_calls])
		for gid: String in g.checkpoints:
			t.check(bool(g.checkpoints[gid]["same"]), "the %s checkpoint loads back the same" % gid)
		t.equal(g.pack_problems.size(), 0, "the morning pack check stays clean (%s)" % [g.pack_problems])
