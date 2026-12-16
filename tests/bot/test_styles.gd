extends RefCounted
## Player Bot Spec, Stage 5: the three play styles, on demand only
## (python tools/run_tests.py styles). Each writes its own playthrough log
## in tests/reports/ for the next review round to quote.

const ON_DEMAND := "styles"
const STYLES: Array[String] = ["steady", "short_evenings", "easy_days"]


func test_play_styles(t: TestCase) -> void:
	var goals := int(OS.get_environment("SR_GOLDEN_GOALS")) if OS.get_environment("SR_GOLDEN_GOALS") != "" else GoldenPath.GOALS.size()
	var seed_v := 2026
	for style: String in STYLES:
		var g := GoldenPath.new(seed_v, style)
		var reached := g.run(goals)
		var path := g.write_log()
		print("        %s: reached %d of %d goals in %d game days, %d sessions; log %s" % [style, reached, goals, g.s.clock.absolute_day(), g.sessions + 1, path])
		if not g.bot.ok():
			print("        stopped: %s" % g.bot.failed)
		t.check(FileAccess.file_exists(path), "%s writes its log" % style)
		t.equal(reached, goals, "%s reaches every goal (%s)" % [style, g.bot.failed])
		t.equal(g.bot.d.debug_calls.size(), 0, "%s makes no debug call" % style)
		if style == "short_evenings" and g.s.clock.absolute_day() >= 3:
			t.check(g.sessions * 3 + 4 >= g.s.clock.absolute_day(), "short evenings quits and continues at least every 3 days (%d sessions in %d days)" % [g.sessions, g.s.clock.absolute_day()])
