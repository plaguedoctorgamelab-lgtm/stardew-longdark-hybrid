class_name BotStory
extends RefCounted
## The test player follows a big story (Strange Addition Spec, line 14). It
## goes on with its jobs until the story's hint comes up by itself, then does
## what the hint, the clipboard and the light say, as a player would.

const LOOK_FROM := 13     # no hint in passing by this day: it goes and looks
## The afternoon before an evening thing is kept free: a job can take all day,
## and the walk there two or three hours.
const SET_OFF := 12 * 60

var g: GoldenPath
var s: GameSession
var bot: Bot
var id := ""
var row: Dictionary
var days := {}            # step -> day it was done (1 is the first)
var in_passing := true    # the hint came without going to look for it
var _tried := {}


func _init(path: GoldenPath, story: String) -> void:
	g = path
	s = path.s
	bot = path.bot
	id = story
	row = s.content.row("spoiler_stories", id)


func over() -> bool:
	return s.weird.story_step(id) == ""


func _at() -> Vector2:
	return s.weird.story_pos(id)


## Once a day for each thing it tries.
func _once(what: String) -> bool:
	var today := s.clock.absolute_day()
	if int(_tried.get(what, -1)) == today:
		return false
	_tried[what] = today
	return true


## Does the story's next thing if it's the time for it. Returns whether the
## day was spent on it (or some of it).
func follow() -> bool:
	for k: String in Weird.STORY_STEPS:
		if s.weird.story_day(id, k) >= 0 and not days.has(k):
			days[k] = s.weird.story_day(id, k) + 1
			bot.act("STORY %s on day %d" % [k, days[k]])
	var m := s.clock.minute
	var evening := m >= SET_OFF and m < 20 * 60
	match s.weird.story_step(id):
		"hint":
			if s.clock.absolute_day() + 1 < LOOK_FROM or not _once("hint"):
				return false
			in_passing = false
			return bot.go("park", _at(), 4.0, "a look round")
		"glimpse":
			if not evening or not s.conditions.test("dry") or not _once("glimpse"):
				return false
			return _wait_there("glimpse", 20 * 60 + 30)
		"favor":
			return _favor()
		"picture":
			return m >= SET_OFF and _once("picture") and _wait_there("picture", 22 * 60)
	return false


func _wait_there(step: String, until: int) -> bool:
	if not bot.go("park", _at() + Vector2(0, 2), 2.0, "the clearing"):
		return false
	while bot.ok() and s.clock.minute < until and s.weird.story_day(id, step) < 0:
		bot.idle(1.0)
		bot.d.close_all()
	return true


func _favor() -> bool:
	var key := str(row["favor"]["job"])
	if not s.jobs.known.has(key):
		if s.clock.minute > 15 * 60 or not _once("ask"):
			return false
		bot.go("park", _at() + Vector2(0, 2), 2.0, "back to the clearing")
		for i in 8:
			bot.idle(1.0)
			bot.d.close_all()
		return true
	var i := s.jobs.pages.next_step(key)
	if i < 0:
		return false
	var stp: Dictionary = s.jobs.def(key)["steps"][i]
	if str(stp["kind"]) == "wait_at":
		return s.clock.minute >= SET_OFF and _once("night") and _wait_there("favor", 22 * 60)
	var any: Dictionary = s.jobs.spot_row(str(stp["spot"])).get("needs_any", {})
	if not any.is_empty() and not any.keys().any(func(it: String) -> bool: return s.backpack.has(it)):
		return s.clock.minute >= SET_OFF and _once("glow") and _pick_a_flower()
	if s.clock.minute > 16 * 60 or not _once("step%d" % i):
		return false
	g.steps.work(key, i)
	return true


## After dark: the nearest open moonflower.
func _pick_a_flower() -> bool:
	var near := s.wildlife.flowers.duplicate()
	var from := bot.pos()
	near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return from.distance_squared_to(Vector2(a)) < from.distance_squared_to(Vector2(b)))
	for f: Vector2i in near.slice(0, 3):
		var p := Vector2(f) + Vector2(0.5, 0.5)
		if not bot.try_go_near("park", p, "a flower"):
			continue
		if s.clock.minute < 20 * 60 + 30:
			bot.wait_until(20 * 60 + 30)
		bot.hold_nothing()
		g.steps.face(p)
		bot.x("a moonflower")
		if s.backpack.has("moonflower"):
			return true
	return true
