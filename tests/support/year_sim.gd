class_name YearSim
extends RefCounted
## The year-one simulation (M0 step 5; TESTING_PLAN.md T8). Every M1
## overhaul must pass it (Mark, 17 Dec).
##
## A new game, as a player starts one, runs a whole year on the real clock:
## each ten-minute step through GameSession.process(), each night through
## the real sleep (which saves). The ranger stays at the station; the park,
## the town, the weather, the festivals and the calendar run around them.
## At every step and every night it checks what must always hold, and at
## the end of each season it round-trips the save. It returns the problems
## found, each with the day and time, and a short record of the year.

const SAVE := "user://test_saves/year_one.json"

var s: GameSession
var problems: Array[String] = []
var record := {}
var _said_today := {}
var _last_abs := -1


func _init(seed_value: int = 2026, mode: String = "job") -> void:
	s = GameSession.new()
	s.save_path = SAVE
	s.new_game(seed_value)
	s.first.after_greeting()   # the Chief's first words, read
	s.set_ranger_name("Sim")
	s.wellbeing.sign_in(mode, 6, 0)
	# Indoors at the station, as a player waiting out the year would be (out
	# in the cold all day, the ranger collapses by design).
	if not s.enter_building("ranger_station"):
		problems.append("the ranger can't go into the station on day one")
	s.message.connect(_on_message)
	record = {"days": 0, "festivals": [], "auroras": [], "events": [], "weather": {}, "round_trips": 0, "lines": 0, "repeats": 0}
	_last_abs = _abs_minute()


func _when() -> String:
	return "%s %d %s" % [s.clock.season_name(), s.clock.day, GameClock.time_of(s.clock.minute)]


func _problem(text: String) -> void:
	if problems.size() < 80:
		problems.append("%s: %s" % [_when(), text])


func _abs_minute() -> int:
	return s.clock.absolute_day() * 1440 + s.clock.minute


func _on_message(text: String) -> void:
	# The same line twice in one day is a repeat the feed should have held
	# back (TESTING_PLAN T8, "no duplicate within one day").
	if text.strip_edges() == "":
		_problem("an empty line was said")
		return
	_said_today[text] = int(_said_today.get(text, 0)) + 1
	record["lines"] = int(record.get("lines", 0)) + 1


## Runs `days` days (a year by default). Returns the problems found.
func run(days: int = -1, sleep_at: int = 1320) -> Array[String]:
	if days < 0:
		days = 4 * s.clock.days_per_season()
	var per_step := s.tuning.num("time.real_seconds_per_step")
	var started := Time.get_ticks_msec()
	for d in days:
		var day_before := s.clock.absolute_day()
		var festival := str(s.festivals.today().get("id", ""))
		var festival_on := false
		# M0 step 6 (Mark, 18 Dec): aurora nights and calendar events.
		var aurora_day := s.creatures.aurora_on(day_before)
		var aurora_seen := false
		for r: Dictionary in s.content.rows("calendar_events"):
			if r.has("season") and s.creatures._event_today(str(r["id"])):
				(record["events"] as Array).append("%s:%s" % [r["id"], s.clock.season_name()])
		_said_today = {}
		while s.clock.minute < sleep_at and not s.clock.is_day_over():
			s.process(per_step)
			_check_step()
			if festival != "" and s.festivals.on_now():
				festival_on = true
			if s.creatures.aurora_now():
				aurora_seen = true
		if aurora_day:
			if aurora_seen:
				(record["auroras"] as Array).append(s.clock.season_name())
			else:
				_problem("an aurora night (day %d) never showed after dusk" % day_before)
		elif aurora_seen:
			_problem("an aurora showed on day %d, not an aurora night" % day_before)
		if festival != "":
			if festival_on:
				(record["festivals"] as Array).append(festival)
			else:
				_problem("%s was today but never on" % festival)
		for line: String in _said_today:
			if int(_said_today[line]) > 1:
				record["repeats"] = int(record["repeats"]) + 1
		var season_before := s.clock.season
		s.rest.sleep()
		_check_night(day_before)
		record["days"] = int(record["days"]) + 1
		if s.clock.season != season_before:
			_round_trip("the end of " + s.clock.season_name_of(season_before))
	record["seconds"] = snappedf((Time.get_ticks_msec() - started) / 1000.0, 0.1)
	record["problems"] = problems.size()
	record["wallet"] = s.park.money.wallet
	return problems


func _check_step() -> void:
	var now := _abs_minute()
	# The clock only moves forward, one step at a time.
	if now != _last_abs + s.clock.step_minutes():
		_problem("the clock went from %d to %d" % [_last_abs, now])
	_last_abs = now
	# The town: shops open only with their keeper in; everyone where they
	# may be, drawn where their answer says (TownCheck, every ten minutes).
	TownCheck._check_moment(s, problems)
	if problems.size() > 80:
		problems.resize(80)
	# Weather: a known kind, and one the season has odds for.
	var w := s.current_weather()
	if not s.content.has("weather_types", w):
		_problem("unknown weather '%s'" % w)
	elif not s.weather._allowed(w, s.clock.season_name(), s.clock.day):
		# Snow on a shoulder day (late autumn, early spring) is allowed: a
		# late flurry, tracker #33.
		_problem("%s weather in %s" % [w, s.clock.season_name()])
	record["weather"][w] = int(record["weather"].get(w, 0)) + 1
	# Money and needs are numbers a player can see.
	if s.park.money.wallet < 0:
		_problem("the wallet is %d" % s.park.money.wallet)
	for v: float in [s.needs.energy, s.needs.warmth]:
		if is_nan(v) or is_inf(v):
			_problem("a need is not a number")


func _check_night(day_before: int) -> void:
	if s.clock.absolute_day() != day_before + 1:
		_problem("sleep moved the calendar from day %d to %d" % [day_before, s.clock.absolute_day()])
	if s.clock.minute != s.tuning.integer("time.day_start_minute"):
		_problem("the morning starts at %s" % GameClock.time_of(s.clock.minute))
	_last_abs = _abs_minute()
	# The night's save is on disk and whole.
	if not SaveSystem.exists(SAVE):
		_problem("no save after sleeping")


## The save round trip (TESTING_PLAN T7): to_dict, JSON, from_dict into a
## fresh session, to_dict again; the two must hold the same values. (A
## number may come back as 1.0 for 1: JSON has one kind of number, and every
## reader converts it, so that is not a difference.)
func _round_trip(at: String) -> void:
	var d := YearSim.round_trip_difference(s)
	if d != "":
		_problem("the save changed on a round trip at %s: %s" % [at, d])
	record["round_trips"] = int(record["round_trips"]) + 1


## "" when a session's save comes back the same through JSON and a fresh
## session, or the first place it differs.
static func round_trip_difference(g: GameSession) -> String:
	var one: Variant = JSON.parse_string(JSON.stringify(g.to_dict()))
	var again := GameSession.new()
	again.save_path = g.save_path
	again.from_dict(one)
	for e: Dictionary in again.events:
		if e["kind"] == "dropped":
			return "loading let go of " + str(e["detail"])
	var two: Variant = JSON.parse_string(JSON.stringify(again.to_dict()))
	return first_difference(one, two)


## Where two saves first differ, as a key path: "park.orders[2].site".
static func first_difference(a: Variant, b: Variant, path: String = "") -> String:
	if typeof(a) != typeof(b):
		return "%s (%s vs %s)" % [path, type_string(typeof(a)), type_string(typeof(b))]
	if a is Dictionary:
		var keys: Array = (a as Dictionary).keys()
		for k: Variant in (b as Dictionary).keys():
			if not keys.has(k):
				keys.append(k)
		keys.sort()
		for k: Variant in keys:
			if not (a as Dictionary).has(k) or not (b as Dictionary).has(k):
				return "%s.%s (only in %s)" % [path, k, "the first" if (a as Dictionary).has(k) else "the second"]
			var d := first_difference(a[k], b[k], "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	if a is Array:
		if (a as Array).size() != (b as Array).size():
			return "%s (%d vs %d entries)" % [path, (a as Array).size(), (b as Array).size()]
		for i in (a as Array).size():
			var d := first_difference(a[i], b[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	return "" if a == b else "%s (%s vs %s)" % [path, str(a).left(40), str(b).left(40)]
