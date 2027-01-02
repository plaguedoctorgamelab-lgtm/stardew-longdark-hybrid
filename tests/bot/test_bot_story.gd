extends RefCounted
## Strange Addition Spec, line 14: in a new game the test player follows the
## spring story to its picture by day 21. On demand, as it plays three weeks:
## python tools/run_tests.py bot_story (SR_GOLDEN_FIRST picks the seed, one a run).

const ON_DEMAND := "bot_story"
const BY_DAY := 21


func test_the_spring_story_by_day_21(t: TestCase) -> void:
	var sd := int(OS.get_environment("SR_GOLDEN_FIRST")) if OS.get_environment("SR_GOLDEN_FIRST") != "" else 2026
	var g := GoldenPath.new(sd, "steady")
	g.max_days = BY_DAY + 1
	g.story = BotStory.new(g, "kid_astronauts")
	g.run()
	g.story.follow()
	print("        seed %d: %s, hint in passing %s; log %s" % [sd, g.story.days, g.story.in_passing, g.write_log()])
	t.equal(g.bot.failed, "", "it plays on")
	t.check(g.story.over(), "seed %d: the whole story" % sd)
	t.check(int(g.story.days.get("picture", 99)) <= BY_DAY, "its picture by day %d" % BY_DAY)
	t.equal(g.bot.d.debug_calls.size(), 0, "no debug call (%s)" % [g.bot.d.debug_calls])
