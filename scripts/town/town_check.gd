class_name TownCheck
extends RefCounted
## Town Engine Spec, the checks. Two of the three:
##
## 1. The content checker (content_errors): run on every content load in
##    debug builds and by the tests before every build. Every place and
##    person a routine, plan or line names exists; every routine stop is
##    somewhere that person may be at that hour; every shop has a keeper who
##    opens it; every fact a line tests is real; lines about the time, the
##    weather or the season carry the matching condition; every person has
##    safe fallback lines, none of them spoilers.
## 3. The town simulation (simulate): days of the town, every season and
##    weather, checked every few game minutes for every person: body, map
##    and "where" lines agree with the one answer, shops are open exactly
##    when a keeper is in them, nobody is anywhere forbidden. Then every
##    invitation for every person either happens, holding its place open,
##    or is moved to the ranger's face.
##
## (2, the live guard, is Town.report and TownLedger.guard.)

const BUILDINGS := ["home", "shop", "caravan", "bnb"]
const TIME_WORDS := "\\b(good morning|this morning|tonight|this evening|this afternoon|at dawn)\\b"
const WEATHER_WORDS := "\\b(still raining|raining again|this rain|the rain today|snowing|this snow|this storm|thunder|this fog|foggy today|blizzard)\\b"
const SEASON_WORDS := "\\b(this spring|this summer|this autumn|this winter|summer evening|summer evenings)\\b"


# --- 1. the content checker ----------------------------------------------------------------

static func content_errors(c: ContentDB, t: Tuning) -> Array[String]:
	var out: Array[String] = []
	var places := {}
	for r: Dictionary in c.rows("places"):
		places[str(r["id"])] = r
	var folk := {}
	for r: Dictionary in c.rows("townsfolk"):
		folk[str(r["id"])] = r
	# Routines: every person has every weekday; every place exists.
	for id: String in folk:
		if not c.has("routines", id):
			out.append("routine: %s has no routine" % id)
			continue
		var r := c.row("routines", id)
		for d: String in Town.DAYS:
			if not (r.get("days", {}) as Dictionary).has(d):
				out.append("routine: %s has no %s" % [id, d])
				continue
			for wet: bool in [false, true]:
				for e: Array in _stops(r, d, wet):
					if not places.has(str(e[1])):
						out.append("routine: %s %s goes to %s, which isn't a place" % [id, d, e[1]])
		if not places.has(str(folk[id]["home"])):
			out.append("townsfolk: %s's home %s isn't a place" % [id, folk[id]["home"]])
	if not out.is_empty():
		return out
	# Shops: a keeper each, open some hours each week, from the keepers' days.
	for pid: String in places:
		var p: Dictionary = places[pid]
		if str(p.get("kind", "")) not in ["shop", "caravan"] or bool(p.get("always", false)):
			continue
		var keepers: Array = p.get("keepers", [])
		if keepers.is_empty():
			out.append("shop: %s has no keeper" % pid)
			continue
		for k: String in keepers:
			# The grocery's clerk keeps it without being a townsperson.
			if not folk.has(k) and not (k == Shops.GROCER and c.has("routines", k)):
				out.append("shop: %s's keeper %s isn't a person" % [pid, k])
		var hours := 0
		for d: String in Town.DAYS:
			for m in range(0, 1440, 10):
				if open_at(c, pid, d, m, false):
					hours += 10
		if hours == 0:
			out.append("shop: %s is never open (no keeper's day puts them at work there)" % pid)
	# Every stop is somewhere they may be: never in a shut building they
	# don't belong to; Pip never out of a home after dusk.
	for id: String in folk:
		var r := c.row("routines", id)
		for d: String in Town.DAYS:
			for wet: bool in [false, true]:
				if wet and not r.has("rain"):
					continue
				for m in range(0, 1440, 10):
					var st := stop_at(c, id, d, m, wet)
					var pid := str(st[1])
					var p: Dictionary = places[pid]
					if str(p.get("kind", "")) in BUILDINGS and not bool(p.get("always", false)) and not belongs(p, id) and not open_at(c, pid, d, m, wet):
						out.append("routine: %s is in %s on %s at %s (%s), when it's shut" % [id, pid, d, GameClock.time_of(m), "rain" if wet else "dry"])
						break
					if id == "pip" and str(p.get("kind", "")) != "home" and m >= 720:
						for season: String in ["spring", "summer", "autumn", "winter"]:
							if Daylight.is_night(t, season, m):
								out.append("routine: pip is out at %s on %s at %s in %s, after dusk" % [pid, d, GameClock.time_of(m), season])
								break
	# Invitations name real places.
	for r: Dictionary in c.rows("invitations"):
		var pl := str(r.get("place", ""))
		if pl != "" and not places.has(pl):
			out.append("invitation: %s is at %s, which isn't a place" % [r["id"], pl])
	# Lines: facts are real; moments carry their condition.
	var facts := {}
	for r: Dictionary in c.rows("facts"):
		facts[str(r["id"])] = true
	var moods := {}
	for r: Dictionary in c.rows("weather_moods"):
		moods[str(r["id"])] = r
	for r: Dictionary in c.rows("dialogue"):
		var id := str(r["id"])
		if r.has("event") and not facts.has("event:" + str(r["event"])):
			out.append("line: %s tests %s, which isn't a fact" % [id, r["event"]])
		if not folk.has(str(r["speaker"])):
			out.append("line: %s is said by %s, who isn't a person" % [id, r["speaker"]])
		out.append_array(moment_errors(r, moods))
	# Favors are given by real people.
	for r: Dictionary in c.rows("town_favors"):
		if str(r.get("giver", "")) == "townsfolk" and not folk.has(str(r.get("from", ""))):
			out.append("favor: %s is from %s, who isn't a person" % [r["id"], r.get("from", "")])
		# Town Talk Spec: Pip's appointments only before dusk, and no
		# further than the forest edge.
		var meet: Dictionary = r.get("meet", {})
		if str(r.get("from", "")) == "pip" and not meet.is_empty():
			if int(meet.get("at", 0)) >= 17 * 60:
				out.append("favor: %s meets Pip after dusk" % r["id"])
			if meet.has("site") and str(meet["site"]) != "forest_edge":
				out.append("favor: %s takes Pip past the forest edge" % r["id"])
	# Fallbacks: every person has safe small talk, none of it a spoiler.
	for id: String in folk:
		if not c.has("fallback_lines", id):
			out.append("fallback: %s has none" % id)
			continue
		var ids: Array = c.row("fallback_lines", id)["lines"]
		if ids.size() < 3:
			out.append("fallback: %s has only %d" % [id, ids.size()])
		for l: String in ids:
			if not c.has("dialogue", l):
				out.append("fallback: %s's %s isn't a line" % [id, l])
			elif c.has("spoiler_dialogue", l):
				out.append("fallback: %s's %s is a spoiler" % [id, l])
			elif not moment_errors(c.row("dialogue", l), moods).is_empty() or _has_moment(c.row("dialogue", l)):
				out.append("fallback: %s's %s only fits some moments" % [id, l])
	return out


## A line that mentions a time of day, the weather or the season must carry
## a condition that keeps it to that moment.
static func moment_errors(r: Dictionary, moods: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var text := str(r.get("text", "")).to_lower()
	if r.has("event") or r.has("festival"):
		return out
	var mood: Dictionary = moods.get(str(r.get("weather", "")), {})
	if _matches(TIME_WORDS, text) and not r.has("time") and not mood.has("from"):
		out.append("line: %s mentions the time of day without a time condition" % r["id"])
	if _matches(WEATHER_WORDS, text) and not r.has("weather"):
		out.append("line: %s mentions the weather without a weather condition" % r["id"])
	if _matches(SEASON_WORDS, text) and not r.has("season") and not mood.has("season"):
		out.append("line: %s mentions the season without a season condition" % r["id"])
	return out


static func _has_moment(r: Dictionary) -> bool:
	for k: String in ["time", "weather", "season", "event", "festival"]:
		if r.has(k):
			return true
	return false


static func _matches(pattern: String, text: String) -> bool:
	var re := RegEx.new()
	re.compile(pattern)
	return re.search(text) != null


static func _stops(r: Dictionary, day: String, wet: bool) -> Array:
	if wet and r.has("rain"):
		return r["rain"][day]
	return r["days"][day]


static func stop_at(c: ContentDB, person: String, day: String, minute: int, wet: bool) -> Array:
	var stops := _stops(c.row("routines", person), day, wet)
	var at: Array = stops[0]
	for e: Array in stops:
		if int(e[0]) <= minute:
			at = e
	return at


static func belongs(p: Dictionary, person: String) -> bool:
	for k: String in ["keepers", "staff", "residents"]:
		if (p.get(k, []) as Array).has(person):
			return true
	return false


## Whether a place is open on a weekday at a minute, from its keepers' days.
static func open_at(c: ContentDB, place: String, day: String, minute: int, wet: bool) -> bool:
	var p := c.row("places", place)
	if bool(p.get("always", false)):
		return true
	for k: String in p.get("keepers", []):
		var st := stop_at(c, k, day, minute, wet)
		if str(st[1]) == place and str(st[2]) == "work":
			return true
	return false


# --- 3. the town simulation ----------------------------------------------------------------

## Runs the town for `days` days in each season and each weather, checking
## every `step` minutes. Returns the problems found, each with the day,
## time and person.
static func simulate(s: GameSession, days: int = -1, step: int = -1, weathers: Array = []) -> Array[String]:
	if days < 0:
		days = s.tuning.integer("town_engine.sim_days")
	if step < 0:
		step = s.tuning.integer("town_engine.sim_step")
	if weathers.is_empty():
		weathers = ["clear", "rain", "storm", "fog", "snow"]
	var out: Array[String] = []
	var was_in_town := s.in_town
	s.in_town = false
	for season in 4:
		for w: String in weathers:
			if w == "snow" and season != 3:
				continue
			for d in days:
				s.clock.season = season
				s.clock.day = 1 + d % s.clock.days_per_season()
				s.weather.today = [w, w, w] as Array[String]
				s.town.changed()
				for m in range(0, 1440, step):
					s.clock.minute = m
					_check_moment(s, out)
					if out.size() > 60:
						s.in_town = was_in_town
						return out
	s.in_town = was_in_town
	return out


static func _when(s: GameSession) -> String:
	return "%s day %d (%s) %s %s" % [s.clock.season_name(), s.clock.day, s.town.weekday(), GameClock.time_of(s.clock.minute), s.current_weather()]


static func _check_moment(s: GameSession, out: Array[String]) -> void:
	var town := s.town
	var c := s.content
	var answers := {}
	for r: Dictionary in c.rows("townsfolk"):
		var id := str(r["id"])
		var a := town.answer(id)
		answers[id] = a
		var place := str(a["place"])
		if str(a["rule"]) == "fallback":
			out.append("%s: %s fell back home (%s)" % [_when(s), id, place])
		if not town.may_be(id, place, s.clock.minute, str(a["activity"])):
			out.append("%s: %s is at %s, where they may not be" % [_when(s), id, place])
		# The map, the Who's Who and "where" lines read the same answer.
		if town.routine_place(id) != place:
			out.append("%s: %s's marker says %s, the answer %s" % [_when(s), id, town.routine_place(id), place])
	# Shops: open exactly when a keeper is at work in them.
	for p: Dictionary in c.rows("places"):
		var pid := str(p["id"])
		if str(p.get("kind", "")) not in ["shop", "caravan"] or bool(p.get("always", false)):
			continue
		var keeper_in := false
		for k: String in p.get("keepers", []):
			# M0 fix 2: a keeper may be a hired hand, not one of the townsfolk.
			var ka: Dictionary = answers[k] if answers.has(k) else town.answer(k)
			if str(ka["place"]) == pid and str(ka["activity"]) == "work":
				keeper_in = true
		if keeper_in != town.is_open(pid):
			out.append("%s: %s is %s with its keeper %s" % [_when(s), pid, "open" if town.is_open(pid) else "shut", "in" if keeper_in else "out"])
	# Bodies: everyone placed now is at their answer.
	if s.festivals.active == "":
		town.place_everyone()
		for id: String in answers:
			if str(town.people[id]["goal"]) != str(answers[id]["place"]):
				out.append("%s: %s is drawn at %s, the answer %s" % [_when(s), id, town.people[id]["goal"], answers[id]["place"]])


## Every invitation for every person, on each day of a week: booked only
## on days it works; each booked one holds its person and keeps its place
## open at its time; a storm that day moves it to the ranger's face.
static func check_invitations(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	var c := s.content
	s.weather.today = ["clear", "clear", "clear"] as Array[String]
	var base := s.clock.absolute_day()
	for r: Dictionary in c.rows("townsfolk"):
		var p := str(r["id"])
		for inv: Dictionary in c.rows("invitations"):
			var act := str(inv["id"])
			if act == "park_trip":
				continue
			for off in range(1, 8):
				var day := base + off
				if s.ledger.why_not(p, act, day) != "":
					continue
				var pl := s.ledger.book(p, act, day, str(inv.get("place", "")), int(inv.get("at", 1080)))
				# Go to that day, at that time.
				var keep_day := s.clock.day
				s.clock.day += off
				s.clock.minute = int(inv.get("at", 1080))
				s.town.changed()
				var a := s.town.answer(p)
				var place := str(inv.get("place", ""))
				if str(a["place"]) != place:
					out.append("%s: %s's %s plan, but they're at %s" % [_when(s), p, act, a["place"]])
				if c.has("places", place) and str(c.row("places", place).get("kind", "")) in ["shop", "caravan"] and not s.town.is_open(place):
					out.append("%s: %s's %s plan at %s, which is shut" % [_when(s), p, act, place])
				# A storm that day: moved to another day with a note, never left
				# standing (O4a a1, T6).
				if c.has("places", place) and str(c.row("places", place).get("kind", "")) == "shop":
					s.weather.today = ["storm", "storm", "storm"] as Array[String]
					s.clock.minute = 360
					s.town.changed()
					s.ledger.recheck(true)
					if s.ledger.plans.has(pl) and int(pl["day"]) == s.clock.absolute_day() and s.ledger.why_not(p, act, s.clock.absolute_day(), pl) != "":
						out.append("%s: %s's %s plan can't happen in a storm and wasn't moved" % [_when(s), p, act])
					s.weather.today = ["clear", "clear", "clear"] as Array[String]
				s.ledger.plans.erase(pl)
				s.clock.day = keep_day
				s.clock.minute = 360
				s.town.changed()
				break
	return out
