extends RefCounted
## Player Bot Spec, Stage 4: the golden path, on demand only
## (python tools/run_tests.py golden). One seed by default; set
## SR_GOLDEN_SEEDS=3 for three, SR_GOLDEN_FIRST for another first seed, SR_GOLDEN_GOALS to stop early,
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
		var reached := g.run(goals)
		var path := g.write_log()
		print("        seed %d: reached %d of %d goals; log %s" % [sd, reached, goals, path])
		if not g.bot.ok():
			print("        stopped: %s" % g.bot.failed)
		t.equal(reached, goals, "seed %d reaches every goal (%s)" % [sd, g.bot.failed])
		t.equal(g.bot.d.debug_calls.size(), 0, "no debug call after the start (%s)" % [g.bot.d.debug_calls])
		for gid: String in g.checkpoints:
			t.check(bool(g.checkpoints[gid]["same"]), "the %s checkpoint loads back the same" % gid)
		t.equal(g.pack_problems.size(), 0, "the morning pack check stays clean (%s)" % [g.pack_problems])
