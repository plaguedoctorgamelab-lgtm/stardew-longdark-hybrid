class_name Town
extends RefCounted
## Humdrum, the town outside the park gate (Phase 4 Spec, 4a first pass):
## its map, its twelve people and their routines, talking, friendship and
## gifts. The town is its own area: the ranger walks into it through the
## park gate, like walking into a building but outdoors. While the ranger is
## here, the park still has them at its gate, so weather, warmth and the
## clock carry on unchanged.
##
## People are simple records (where they should be) when the ranger is not in
## town, and walk between places along the town's paths when the ranger is.
## Friendship never goes down: a disliked gift never takes anyone below a
## heart already earned.

const DAYS: Array[String] = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]

var _s: WeakRef
var content: ContentDB
var tuning: Tuning
var size: Vector2i
var ground: PackedStringArray = []
var ground_names: Dictionary = {}   # the code in `ground` -> the ground's name
var buildings: Array = []
var objects: Array = []
var places: Dictionary = {}       # place id -> Vector2i (a walkable tile)
var entry: Vector2 = Vector2.ZERO
var exit_x: float = 0.0
var _solid: Dictionary = {}       # Vector2i -> true
var _paths: Dictionary = {}       # "from|to" -> Array[Vector2i], cached

# People: id -> {"pos": Vector2, "path": Array[Vector2i], "facing": int, "goal": String}
var people: Dictionary = {}
# Friendship and talk, saved: id -> int points.
var friendship: Dictionary = {}
var met: Dictionary = {}            # id -> true
var talked_day: Dictionary = {}     # id -> absolute day last talked to
var introduced: Dictionary = {}     # id -> absolute day of their introduction (-1: before O4c)
var unknown_sources: int = 0        # friendship asked for from a source not on D12's list
var gifts_week: Dictionary = {}     # id -> [week number, gifts given that week]
var birthday_gift_year: Dictionary = {}   # id -> year a birthday gift was last given
var gifts_known: Dictionary = {}    # id -> {item: taste}: what the ranger has learned by giving
var today_line: Dictionary = {}     # id -> [absolute day, line id]: a person keeps one line a day
var _answers: Dictionary = {}       # Town Engine: answers worked out this minute (a cache, never saved)
var _asking: Dictionary = {}        # people whose answer is being worked out (loop guard)
var _version: int = 0
var last_why: Dictionary = {}      # Town Engine: the last line said and why it won (the flag key, the Why? view)


func _init(session: GameSession, path: String = "res://data/world/town.json") -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	size = Vector2i(int(d["size"][0]), int(d["size"][1]))
	for r: String in d["ground"]:
		ground.append(r)
	buildings = d["buildings"]
	objects = d["objects"]
	for k: String in d["places"]:
		places[k] = Vector2i(int(d["places"][k][0]), int(d["places"][k][1]))
	entry = Vector2(float(d["entry"][0]), float(d["entry"][1]))
	exit_x = float(d["exit_x"])
	ground_names = d["ground_art"]
	var solid_grounds: Array = d["solid_grounds"]
	for y in size.y:
		for x in size.x:
			if ground[y][x] in solid_grounds:
				_solid[Vector2i(x, y)] = true
	for b: Dictionary in buildings:
		for y in range(int(b["pos"][1]), int(b["pos"][1]) + int(b["size"][1])):
			for x in range(int(b["pos"][0]), int(b["pos"][0]) + int(b["size"][0])):
				_solid[Vector2i(x, y)] = true
	for o: Dictionary in objects:
		if bool(o["solid"]):
			_solid[Vector2i(floori(float(o["pos"][0])), floori(float(o["pos"][1])))] = true
		# A fence or wall run blocks the tiles it lists (its pieces are
		# drawn at their own spacing, not one to a tile).
		for b: Array in o.get("blocks", []):
			_solid[Vector2i(int(b[0]), int(b[1]))] = true


## The town's condition heads (D3): someone met, and hearts ("hearts:mira:3").
func register_conditions(c: Conditions) -> void:
	c.register("met", "town", func(a: String) -> bool: return met.has(a))
	c.register("hearts", "town", func(a: String) -> bool:
		var hp := a.split(":")
		return hearts(hp[0]) >= int(hp[1]))
	# The town's own idea of weather: wet is any of town.rain_weathers.
	c.register("wet", "town", func(_a: String) -> bool: return _rainy())
	c.register("weekday", "town", func(a: String) -> bool: return weekday() == a)


func session() -> GameSession:
	return _s.get_ref()


# --- the map ------------------------------------------------------------------

func in_bounds(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < size.x and t.y < size.y


## Solid: off the map, deep water, a building or a tree. The park road's end
## (east) is open, so the ranger can walk back out.
func is_solid(t: Vector2i) -> bool:
	if t.x >= size.x and t.y >= 0 and t.y < size.y:
		return false
	return not in_bounds(t) or _solid.has(t)


func ground_at(t: Vector2i) -> String:
	if not in_bounds(t):
		return "l"
	return ground[t.y][t.x]


## The same ground by name ("town_cobbles"), as its picture and its footstep have it.
func ground_name(t: Vector2i) -> String:
	return str(ground_names[ground_at(t)])


func building(id: String) -> Dictionary:
	for b: Dictionary in buildings:
		if b["id"] == id:
			return b
	return {}


## The building whose door the ranger stands at, or "".
func door_at(pos: Vector2, reach: float) -> String:
	for b: Dictionary in buildings:
		var door := Vector2(float(b["door"][0]) + 0.5, float(b["door"][1]) + 1.0)
		if door.distance_to(pos) <= reach:
			return str(b["id"])
	return ""


## The town notice board, if within reach.
func notice_board_near(pos: Vector2, reach: float) -> bool:
	for o: Dictionary in objects:
		if str(o.get("id", "")) == "notice_board" and (Vector2(float(o["pos"][0]), float(o["pos"][1])) + Vector2(0.5, 0.5)).distance_to(pos) <= reach + 0.5:
			return true
	return false


# --- days and hours -----------------------------------------------------------

## Today's day of the week, "mon" to "sun". Day 1 of every season is a Monday.
func weekday() -> String:
	return DAYS[posmod(session().clock.absolute_day(), 7)]


func _rainy() -> bool:
	return session().current_weather() in (tuning.value("town.rain_weathers") as Array)


## Whether a shop or the caravan is open at a minute of today. Town Engine
## Spec: open exactly when one of its keepers is at work in it (their one
## answer says so); Moose & Beaver, which has no keeper, never closes.
func is_open(place: String, minute: int = -1) -> bool:
	if not content.has("places", place):
		return false
	var r := content.row("places", place)
	if bool(r.get("always", false)):
		return true
	for k: String in r.get("keepers", []):
		var a := answer(k, minute)
		if str(a["place"]) == place and str(a["activity"]) == "work":
			return true
	return false


## Whether a company favor's meeting holds someone at this place now, so
## the ranger may come in although it's shut (tracker #152).
func plan_here(place: String, minute: int = -1) -> bool:
	var ledger: TownLedger = session().ledger
	if ledger == null:
		return false
	if minute < 0:
		minute = session().clock.minute
	return ledger.plan_at(minute, "", place).has("favor")


## A shop's hours on a weekday: [open, close], or [] on a day it doesn't
## open. There is no hours table. Today's come from the one answer, the same
## reader as "is it open", so a storm or a plan shows in them (O4b b1);
## another weekday's from its keepers' days.
func hours(place: String, day: String) -> Array:
	var today := day == weekday()
	var step := tuning.integer("town.hours_step")
	var first := -1
	var last := -1
	for m in range(0, tuning.integer("town.day_minutes"), step):
		if is_open(place, m) if today else Town.open_in(content, place, day, m, false):
			if first < 0:
				first = m
			last = m + step
	return [] if first < 0 else [first, last]


## Whether a shop shut now is only shut for a while: today it opens again
## later (its keeper is out, as Wren at the creek at 3 pm).
func out_for_now(place: String, minute: int = -1) -> bool:
	if minute < 0:
		minute = session().clock.minute
	if is_open(place, minute):
		return false
	var step := tuning.integer("town.hours_step")
	for m in range(minute + step, tuning.integer("town.day_minutes"), step):
		if is_open(place, m):
			return true
	return false


## The weekdays a shop doesn't open at all.
func closed_days(place: String) -> Array[String]:
	var out: Array[String] = []
	for d in DAYS:
		if hours(place, d).is_empty():
			out.append(d)
	return out


# --- the one answer: where someone is ---------------------------------------------

## Today's weekday key, or the weekday of an absolute day.
func _day_key(day: int = -1) -> String:
	return weekday() if day < 0 else DAYS[posmod(day, 7)]


## The stop a person's day has them at: [minute, place, activity], for a
## weekday ("" today) and weather (null: today's).
func routine_stop(person: String, minute: int = -1, day: String = "", rainy: Variant = null) -> Array:
	if minute < 0:
		minute = session().clock.minute
	if day == "":
		day = weekday()
	return Town.stop_in(content, person, day, minute, _rainy() if rainy == null else bool(rainy))


## The one copy of reading a person's day (O4b b1): their stop on a weekday
## at a minute, dry or wet. Static, so the content checker reads the same.
static func day_stops(c: ContentDB, person: String, day: String, wet: bool) -> Array:
	var r := c.row("routines", person)
	if wet and r.has("rain"):
		return r["rain"][day]
	return r["days"][day]


## The people table's flags (O4c c3): what is special about someone (the
## mayor, a child, who keeps the post office) is data, never a name in code.
## Static, so Town check reads the same.
static func flagged(c: ContentDB, person: String, flag: String) -> bool:
	return c.has("townsfolk", person) and (c.row("townsfolk", person).get("flags", []) as Array).has(flag)


## Who in the people table has a flag, or "".
static func flag_holder(c: ContentDB, flag: String) -> String:
	for r: Dictionary in c.rows("townsfolk"):
		if (r.get("flags", []) as Array).has(flag):
			return str(r["id"])
	return ""


## Whether a person has a flag in the people table.
func marked(person: String, flag: String) -> bool:
	return flagged(content, person, flag)


## Who has a flag in the people table, or "".
func who(flag: String) -> String:
	return flag_holder(content, flag)


static func stop_in(c: ContentDB, person: String, day: String, minute: int, wet: bool) -> Array:
	var stops := day_stops(c, person, day, wet)
	# After midnight (the day runs past 24:00) the day's last stop holds.
	var at: Array = stops[0]
	for e: Array in stops:
		if int(e[0]) <= minute:
			at = e
	return at


## Whether a place is open on a weekday at a minute by its keepers' days
## alone (no plans, waits or weather): for days other than today.
static func open_in(c: ContentDB, place: String, day: String, minute: int, wet: bool) -> bool:
	var p := c.row("places", place)
	if bool(p.get("always", false)):
		return true
	for k: String in p.get("keepers", []):
		var st := stop_in(c, k, day, minute, wet)
		if str(st[1]) == place and str(st[2]) == "work":
			return true
	return false


## Where a person is: the first rule that applies wins (Town Engine Spec):
## 1 a plan (a festival, an invitation, Spend time, a park trip, a plan
## that holds a keeper at work); 2 a wait; 3 the weather; 4 their day;
## 5 the fallback, home, if the rule gave a place they can't be.
## {place, activity, rule}. minute -1: now. Only for today.
func answer(person: String, minute: int = -1) -> Dictionary:
	var s := session()
	if minute < 0:
		minute = s.clock.minute
	var key := "%s|%d|%d|%s|%d" % [person, s.clock.absolute_day(), minute, s.current_weather(), _version]
	if _answers.has(key):
		return _answers[key]
	if _asking.has(person):
		# A loop (a keeper asking about a shop that asks about the keeper):
		# their day decides.
		var st := routine_stop(person, minute)
		return {"place": str(st[1]), "activity": str(st[2]), "rule": "day"}
	_asking[person] = true
	var out := _answer(person, minute)
	_asking.erase(person)
	if _answers.size() > 4000:
		_answers.clear()
	_answers[key] = out
	return out


func _answer(person: String, minute: int) -> Dictionary:
	var s := session()
	var st := routine_stop(person, minute)
	# 1. Plans: the festival, a booked plan, Spend time, a park trip.
	if s.festivals != null and s.festivals.on_now(minute) and content.has("townsfolk", person):
		return {"place": "festival", "activity": "festival", "rule": "plan"}
	if s.ledger != null:
		var pl := s.ledger.plan_at(minute, person)
		if not pl.is_empty():
			var held := str(pl["place"])
			var keeps: Array = content.row("places", held).get("keepers", []) if content.has("places", held) else []
			# A plan holds its place open (Town Engine Spec), but a company
			# favor's meeting after hours doesn't open the shop to everyone
			# (tracker #152: Hester's delivery at 7 pm); plan_here lets the
			# ranger in.
			var work := keeps.has(person) and not pl.has("favor")
			return {"place": held, "activity": "work" if work else "plan", "rule": "plan", "plan": str(pl["id"])}
	if s.talking != null and not s.talking.trip.is_empty() and str(s.talking.trip.get("person", "")) == person:
		return {"place": "park", "activity": "trip", "rule": "plan"}
	# Phase 5b: Wren keeps the Percolator open late on full moons.
	if s.creatures != null and s.shops.keepers_of("percolator").has(person) and s.creatures.percolator_late(minute):
		return {"place": "percolator", "activity": "work", "rule": "plan"}
	# 2. A wait: waved to (Town Talk Spec); they stay where they stand.
	if s.ledger != null and minute == s.clock.minute and s.ledger.holding(person):
		var here := str(people[person]["goal"]) if people.has(person) else str(st[1])
		return {"place": here, "activity": "wait", "rule": "wait"}
	# 3. The weather's mood; never pulls a keeper off work, never into a shut
	# building. A storm sends keepers home from their shops (or to shelter).
	var mood := _mood_answer(person, minute, st)
	if not mood.is_empty():
		return mood
	# 4. Their day.
	var out := {"place": str(st[1]), "activity": str(st[2]), "rule": "day"}
	# 5. The fallback: somewhere they can't be.
	if not may_be(person, str(out["place"]), minute, str(out["activity"])):
		report("forbidden", person, "%s at %s (%s)" % [person, out["place"], GameClock.time_of(minute)])
		return {"place": home_of(person), "activity": "home", "rule": "fallback"}
	return out


func _mood_answer(person: String, minute: int, st: Array) -> Dictionary:
	var s := session()
	for m: Dictionary in weather_moods():
		if minute < int(m.get("from", 0)) or minute >= int(m.get("to", 1440)):
			continue
		var closing := m.has("shops_close") and minute >= int(m["shops_close"])
		var places: Dictionary = m.get("places", {})
		if str(st[2]) == "work" and not closing:
			return {}
		# A storm shutting the shops sends home anyone it shuts out.
		if closing and not places.has(person) and not may_be(person, str(st[1]), minute, str(st[2])):
			return {"place": home_of(person), "activity": "home", "rule": "weather"}
		if not places.has(person):
			if closing and str(st[2]) == "work":
				return {"place": home_of(person), "activity": "home", "rule": "weather"}
			continue
		var at := str(places[person])
		# The shelter's keeper keeps it open.
		var keeps: Array = content.row("places", at).get("keepers", []) if content.has("places", at) else []
		if keeps.has(person):
			return {"place": at, "activity": "work", "rule": "weather"}
		if not may_be(person, at, minute, "out"):
			if closing and str(st[2]) == "work":
				return {"place": home_of(person), "activity": "home", "rule": "weather"}
			continue
		return {"place": at, "activity": "out", "rule": "weather"}
	return {}


## Whether a person may be at a place at a minute: never inside a shut
## building they don't live or work in; Pip never out after dusk.
func may_be(person: String, place: String, minute: int, activity: String = "") -> bool:
	if place == "festival" or place == "park":
		return not marked(person, "child") or place != "park"
	if not content.has("places", place):
		return false
	var r := content.row("places", place)
	var kind := str(r.get("kind", "outdoor"))
	if marked(person, "child") and kind != "home" and minute >= 720 and Daylight.is_night(tuning, session().clock.season_name(), minute):
		return false
	if kind == "outdoor" or kind == "sight":
		return true
	if (r.get("residents", []) as Array).has(person) or (r.get("keepers", []) as Array).has(person) or (r.get("staff", []) as Array).has(person):
		return true
	return is_open(place, minute)


## Town Talk Spec, closing time: when and where someone next works, looking
## up to a week ahead. {place, days (0 today), minute}, or {}.
func next_work(person: String) -> Dictionary:
	var now := session().clock.minute
	var today := session().clock.absolute_day()
	for off in 8:
		var stops: Array = content.row("routines", person)["days"][_day_key(today + off)] if content.has("routines", person) else []
		for e: Array in stops:
			if str(e[2]) == "work" and (off > 0 or int(e[0]) > now):
				return {"place": str(e[1]), "days": off, "minute": int(e[0])}
	return {}


func home_of(person: String) -> String:
	if person == Shops.GROCER:
		return "grocery"
	return str(content.row("townsfolk", person)["home"]) if content.has("townsfolk", person) else "square_green"


## Where a person should be at a minute of today: the one answer's place.
## A weekday or weather other than today's reads their day alone.
func routine_place(person: String, minute: int = -1, day: String = "", rainy: Variant = null) -> String:
	if day != "" or rainy != null:
		return str(routine_stop(person, minute, day, rainy)[1])
	return str(answer(person, minute)["place"])


## Anything that changes the answer (a plan booked, a wait) calls this.
func changed() -> void:
	_version += 1
	_answers.clear()


## Something that shouldn't happen, noted for the lab (the guard report).
func report(kind: String, person: String, detail: String) -> void:
	var s := session()
	if s != null and s.ledger != null:
		s.ledger.guard(kind, person, detail)


## The weather moods holding now (rain, storm, a clear summer evening, fog,
## the first snow).
func weather_moods() -> Array:
	var s := session()
	var out := []
	var w := s.current_weather()
	for m: Dictionary in content.rows("weather_moods"):
		if not (m.get("weather", []) as Array).has(w):
			continue
		if m.has("season") and str(m["season"]) != s.clock.season_name():
			continue
		if bool(m.get("first_snow", false)) and not first_snow_today():
			continue
		out.append(m)
	return out


## Whether today is the first snow of this winter.
func first_snow_today() -> bool:
	var s := session()
	return s.clock.season_name() == "winter" and s.current_weather() == "snow" and int(s.talking.first_snow.get(str(s.clock.year), -1)) == s.clock.absolute_day()


## The part of the day at a minute: morning, afternoon or evening. The one
## answer for every line and again line (O4a a2, T23), from tuning.
func day_part(minute: int) -> String:
	var m := minute % 1440
	if m < session().tuning.integer("town.afternoon_minute"):
		return "morning"
	return "afternoon" if m < session().tuning.integer("town.evening_minute") else "evening"


## Whether a person at a place is inside (not seen): at home, or in a shop
## (the keeper behind its counter). The caravan's keeper stands at its door.
func is_inside(person: String, place: String) -> bool:
	if not content.has("town_places", place):
		return false
	var r := content.row("town_places", place)
	match str(r["kind"]):
		"home":
			return true
		"shop", "caravan":
			# A shop with a room (Phase 4, step 5): everyone there is inside,
			# the keeper behind the counter.
			if content.has("town_interiors", place):
				return true
			return not session().shops.keepers_of(place).has(person) or not is_open(place)
	return false


## Who lives in a house (townsfolk whose home it is).
func residents(place: String) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in content.rows("townsfolk"):
		if str(r["home"]) == place:
			out.append(str(r["id"]))
	return out


## Whether a building's windows are lit at night (tracker #96): a shop
## while it's open, a home while someone's in, anything else always.
func lit(place: String) -> bool:
	if not content.has("town_places", place):
		return true
	# Hester and Books: Quill & Cobweb's window stays lit until midnight.
	if place == Bookshop.PLACE:
		return session().clock.minute < 1440
	match str(content.row("town_places", place).get("kind", "")):
		"shop", "caravan":
			return is_open(place)
		"home":
			return someone_home(place) != ""
	return true


## The first resident at home now, or "".
func someone_home(place: String, minute: int = -1) -> String:
	for id in residents(place):
		if routine_place(id, minute) == place:
			return id
	return ""


## Whether the ranger may go into a house now: someone who lives there is
## home, and it isn't too early or too late to knock (tuning town.visit_*).
func can_visit(place: String, minute: int = -1) -> bool:
	if not content.has("town_places", place) or str(content.row("town_places", place)["kind"]) != "home":
		return false
	if minute < 0:
		minute = session().clock.minute
	if minute < tuning.integer("town.visit_from") or minute >= tuning.integer("town.visit_until"):
		return false
	return someone_home(place, minute) != ""


## Whether a person is out where the ranger can see them: walking, or
## standing somewhere outdoors (not inside at home or a shut shop).
func shown(person: String) -> bool:
	if not people.has(person):
		return false
	var p: Dictionary = people[person]
	return not (p["path"] as Array).is_empty() or not is_inside(person, str(p["goal"]))


## Sets everyone where their routine has them now: used on entering town and
## when time jumps (sleep, debug).
func place_everyone() -> void:
	var fest := session().festivals.active
	for r: Dictionary in content.rows("townsfolk"):
		var id := str(r["id"])
		var at := routine_place(id)
		var t: Vector2i = places.get(at, places["square_green"])
		# At a festival everyone is in the square, at their spot.
		if fest != "":
			at = "festival"
			t = session().festivals.spot_of(id)
		people[id] = {"pos": Vector2(t) + Vector2(0.5, 0.5), "path": [], "facing": GameSession.FACING_UP if fest != "" else GameSession.FACING_DOWN, "goal": at}


## Walks everyone toward where their routine has them now.
func update(delta: float) -> void:
	if people.is_empty():
		place_everyone()
	# At a festival nobody walks off.
	if session().festivals.active != "":
		return
	var speed := tuning.num("town.walk_tiles_per_second") * delta
	var ledger: TownLedger = session().ledger
	for id: String in people:
		var p: Dictionary = people[id]
		# Town Talk Spec: someone waved to waits where they are. Nobody walks
		# over to the ranger.
		if ledger != null and ledger.holding(id):
			p["path"] = []
			continue
		var want := routine_place(id)
		if want != str(p["goal"]):
			p["goal"] = want
			_send(id, p, want)
		var path: Array = p["path"]
		var was: Vector2 = p["pos"]
		var left := speed
		while left > 0.0 and not path.is_empty():
			var target := Vector2(path[0]) + Vector2(0.5, 0.5)
			var d: Vector2 = target - p["pos"]
			if d.length() <= left:
				p["pos"] = target
				left -= d.length()
				path.pop_front()
			else:
				p["pos"] = (p["pos"] as Vector2) + d.normalized() * left
				left = 0.0
			if d.length() > 0.001:
				p["facing"] = _facing_of(d)
		_watch_stuck(id, p, was, delta)


## Town Engine: sends someone on their way to a place. Off-screen people
## (both ends out of the ranger's view) are simply there; on-screen people
## walk the paths. No way there: they're placed there, and it's reported.
func _send(id: String, p: Dictionary, want: String) -> void:
	var to: Vector2i = places.get(want, places["square_green"])
	var dest := Vector2(to) + Vector2(0.5, 0.5)
	p["stuck"] = 0.0
	p["retried"] = false
	if not _in_view(p["pos"]) and not _in_view(dest):
		p["pos"] = dest
		p["path"] = []
		return
	p["path"] = path_between(Vector2i(p["pos"]), to)
	if (p["path"] as Array).is_empty() and (p["pos"] as Vector2).distance_to(dest) > tuning.num("town_engine.arrive_tiles"):
		report("no_path", id, "to %s" % want)
		p["pos"] = dest


## Whether a spot is in the ranger's view: out in town and within the tuned
## distance. In a room, nobody outdoors is seen.
func _in_view(pos: Vector2) -> bool:
	var s := session()
	if not s.place.in_town() or s.place.town_room() != "":
		return false
	return pos.distance_to(s.place.street_pos()) <= tuning.num("town_engine.view_tiles")


## A walker making no progress for a few seconds tries once more, then is
## moved quietly out of view to where they were going (and it's reported).
func _watch_stuck(id: String, p: Dictionary, was: Vector2, delta: float) -> void:
	var path: Array = p["path"]
	if path.is_empty() or (p["pos"] as Vector2).distance_to(was) > 0.0001:
		p["stuck"] = 0.0
		return
	p["stuck"] = float(p.get("stuck", 0.0)) + delta
	if float(p["stuck"]) < tuning.num("town_engine.stuck_seconds"):
		return
	var want := str(p["goal"])
	var to: Vector2i = places.get(want, places["square_green"])
	if not bool(p.get("retried", false)):
		p["retried"] = true
		p["stuck"] = 0.0
		p["path"] = path_between(Vector2i(p["pos"]), to)
		return
	report("stuck", id, ContentDB.lab("lab_walking_to") % want)
	p["pos"] = Vector2(to) + Vector2(0.5, 0.5)
	p["path"] = []
	p["stuck"] = 0.0


static func _facing_of(d: Vector2) -> int:
	if absf(d.x) > absf(d.y):
		return GameSession.FACING_RIGHT if d.x > 0 else GameSession.FACING_LEFT
	return GameSession.FACING_DOWN if d.y > 0 else GameSession.FACING_UP


## The tiles from a to b along walkable ground (breadth-first), b included.
func path_between(a: Vector2i, b: Vector2i) -> Array:
	var key := "%d,%d|%d,%d" % [a.x, a.y, b.x, b.y]
	if _paths.has(key):
		return (_paths[key] as Array).duplicate()
	var out := _network_path(a, b)
	_paths[key] = out.duplicate()
	return out


## Town Engine: the path network. The walks (cobbles, paving, gravel,
## boards) cost least, grass more, and a tile beside anything solid more
## again, so people keep to the walks and clear of walls (path_network).
## Unreachable: [] (the caller places them and reports it).
func _network_path(a: Vector2i, b: Vector2i) -> Array:
	if a == b:
		return []
	var net: Dictionary = content.row("path_network", "town") if content.has("path_network", "town") else {}
	var costs: Dictionary = net.get("ground_cost", {})
	var wall := float(net.get("wall_cost", 0.0))
	var dist := {a: 0.0}
	var prev := {}
	var heap: Array = [[0.0, a]]
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not heap.is_empty():
		var top: Array = _heap_pop(heap)
		var c: Vector2i = top[1]
		if float(top[0]) > float(dist[c]):
			continue
		if c == b:
			break
		for d in dirs:
			var n := c + d
			if not in_bounds(n) or (_solid.has(n) and n != b):
				continue
			var step := float(costs.get(ground_at(n), 1.0)) + (wall if _near_solid(n) and n != b else 0.0)
			var nd := float(dist[c]) + step
			if not dist.has(n) or nd < float(dist[n]):
				dist[n] = nd
				prev[n] = c
				_heap_push(heap, [nd, n])
	if not prev.has(b):
		return []
	var out: Array = []
	var t := b
	while t != a:
		out.push_front(t)
		t = prev[t]
	return out


func _near_solid(t: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if (dx != 0 or dy != 0) and _solid.has(t + Vector2i(dx, dy)):
				return true
	return false


static func _heap_push(h: Array, e: Array) -> void:
	h.append(e)
	var i := h.size() - 1
	while i > 0:
		var up := (i - 1) >> 1
		if float(h[up][0]) <= float(h[i][0]):
			break
		var tmp: Array = h[up]
		h[up] = h[i]
		h[i] = tmp
		i = up


static func _heap_pop(h: Array) -> Array:
	var top: Array = h[0]
	var last: Array = h.pop_back()
	if not h.is_empty():
		h[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and float(h[l][0]) < float(h[m][0]):
				m = l
			if r < h.size() and float(h[r][0]) < float(h[m][0]):
				m = r
			if m == i:
				break
			var tmp: Array = h[m]
			h[m] = h[i]
			h[i] = tmp
			i = m
	return top


# --- friendship ---------------------------------------------------------------

func points(person: String) -> int:
	return int(friendship.get(person, 0))


func hearts(person: String) -> int:
	return points(person) / tuning.integer("friendship.points_per_heart")


## How near the next heart is, in words ("halfway to the next heart"), or
## "" when it's only just begun or the hearts are full (tracker #86).
func heart_progress_text(person: String) -> String:
	var per := tuning.integer("friendship.points_per_heart")
	if points(person) >= cap(person):
		return ""
	var f := float(points(person) % per) / float(per)
	if f >= 0.75:
		return content.text("town_heart_nearly")
	if f >= 0.45:
		return content.text("town_heart_halfway")
	if f >= 0.2:
		return content.text("town_heart_some")
	return ""


## The most points a person's friendship can reach now: romance candidates
## stop at 8 hearts until dating (4b), everyone else reaches 10.
func cap(person: String) -> int:
	var per := tuning.integer("friendship.points_per_heart")
	var r := content.row("townsfolk", person)
	if bool(r.get("romance", false)):
		if session().life != null and session().life.dating.has(person):
			return per * tuning.integer("romance.hearts_dating")
		return per * tuning.integer("romance.hearts_before_dating")
	return per * tuning.integer("friendship.max_hearts")


## Adds friendship. A loss never goes below the heart already earned.
## Friendship (D12): the one way it grows, from the one list. A source in
## tuning friendship.paid adds its own amount; one in friendship.carried
## brings its amount with it (a gift by taste, a favor's reward, a festival's
## or heart event's own). A first meeting pays once: the day's chat and the
## introduction, whichever comes first. Nothing else gives any. Returns what
## was added.
func befriend(person: String, source: String, n: int = 0) -> int:
	var paid: Dictionary = tuning.value("friendship.paid")
	if paid.has(source):
		n = int(paid[source])
	elif not (tuning.value("friendship.carried") as Array).has(source):
		unknown_sources += 1
		push_warning("Town: friendship from %s is not on D12's list" % source)
		return 0
	var day := session().clock.absolute_day()
	match source:
		"chat":
			if introduced.has(person) and int(introduced[person]) == day:
				return 0
		"introduction":
			if introduced.has(person):
				return 0
			introduced[person] = day
			if int(talked_day.get(person, -1)) == day:
				return 0
	var before := points(person)
	add_points(person, n)
	return points(person) - before


func add_points(person: String, n: int) -> void:
	var now := points(person)
	var floor_pts := hearts(person) * tuning.integer("friendship.points_per_heart")
	friendship[person] = clampi(now + n, floor_pts if n < 0 else 0, cap(person))


func is_birthday(person: String) -> bool:
	var b: Dictionary = content.row("townsfolk", person)["birthday"]
	var c := session().clock
	return int(b["season"]) == c.season and int(b["day"]) == c.day


# --- talking ------------------------------------------------------------------

## The one nearest-person finder (O4b b1): the person within reach of pos,
## nearest first, or "". Outdoors it looks at everyone shown; in a room
## (`room`), at who is in it. With `facing` (the wave), only someone ahead
## of the ranger, and not someone in a scene.
func person_near(pos: Vector2, reach: float, room: String = "", facing: Vector2 = Vector2.ZERO) -> String:
	var at := {}
	if room != "":
		at = session().shops.people_in(room)
	else:
		for id: String in people:
			if shown(id):
				at[id] = people[id]["pos"]
	var best := ""
	var best_d := reach
	for id: String in at:
		var d: Vector2 = (at[id] as Vector2) - pos
		if d.length() > best_d:
			continue
		if facing != Vector2.ZERO and (d.length() < 0.01 or d.normalized().dot(facing) < tuning.num("meet.wave_facing") or session().life.cast.has(id)):
			continue
		best_d = d.length()
		best = id
	return best


## What a person says now, with the friendship for talking once a day. Returns
## {"name", "text", "hearts"}.
func talk(person: String, chat: bool = true) -> Dictionary:
	var s := session()
	var day := s.clock.absolute_day()
	var first := not met.has(person)
	met[person] = true
	if int(talked_day.get(person, -1)) != day:
		talked_day[person] = day
		befriend(person, "chat")
	# Something else is said instead (thanks, news, a favor): no line of
	# theirs is picked, so none is used up unheard.
	if not chat:
		return {"name": str(content.row("townsfolk", person)["name"]), "text": "", "hearts": hearts(person), "mood": mood_of({}, first)}
	# Like Stardew: once spoken to today, a person keeps to today's line.
	var line := {}
	var kept: Array = today_line.get(person, [-1, ""])
	# At a festival everyone has a festival line.
	if s.festivals.active != "":
		kept = [-1, ""]
	if int(kept[0]) == day and not first:
		line = _line_by_id(str(kept[1]))
	if line.is_empty():
		line = choose_line(person, first)
	if not line.is_empty():
		s.ledger.note_said("line:" + str(line["id"]))
		today_line[person] = [day, str(line["id"])]
	var ans := answer(person) if content.has("routines", person) else {}
	last_why = {"line": str(line.get("id", "")), "person": person, "day": day, "time": GameClock.time_of(s.clock.minute), "weather": s.current_weather(),
		"season": s.clock.season_name(), "at": str(ans.get("place", "")), "doing": str(ans.get("activity", "")), "rule": str(ans.get("rule", "")),
		"conditions": line.keys().filter(func(k: String) -> bool: return k in ["time", "weather", "season", "event", "festival", "min_hearts", "max_hearts", "dating", "at_work", "birthday", "days", "weekday"]),
		"fallback": content.has("fallback_lines", person) and (content.row("fallback_lines", person)["lines"] as Array).has(str(line.get("id", ""))),
		"kept": int(kept[0]) == day, "spoiler": content.has("spoiler_dialogue", str(line.get("id", "")))}
	return {"name": str(content.row("townsfolk", person)["name"]), "text": content.fill(str(line.get("text", ""))), "hearts": hearts(person), "mood": mood_of(line, first)}


## The face a person makes saying a line, for their portrait: glad to meet
## the ranger and in their friendship lines, surprised at news from the
## park, otherwise as they are.
static func mood_of(line: Dictionary, first: bool) -> String:
	if line.has("mood"):
		return str(line["mood"])
	if first or line.has("birthday") or int(line.get("min_hearts", 0)) >= 2:
		return "happy"
	if line.has("event"):
		return "surprised"
	return "neutral"


## The line someone is saying today (its row), or {}.
func line_row(person: String) -> Dictionary:
	var kept: Array = today_line.get(person, [-1, ""])
	if int(kept[0]) != session().clock.absolute_day():
		return {}
	return _line_by_id(str(kept[1]))


## Whether today is their birthday and they've yet to talk today, with a line
## about it to say.
func birthday_to_say(person: String) -> bool:
	return is_birthday(person) and int(talked_day.get(person, -1)) != session().clock.absolute_day() \
			and content.rows("dialogue").any(func(r: Dictionary) -> bool: return str(r["speaker"]) == person and bool(r.get("birthday", false)) and line_fits(person, r))


## Where someone is now, in words: "Teo, at Casa Luna until 10 pm", or
## "Teo, walking to Casa Luna".
func where_until(person: String) -> String:
	var s := session()
	var name := s.shops.first_name(person)
	var at := routine_place(person)
	var pname := str(content.row("town_places", at)["name"]) if content.has("town_places", at) else at.capitalize()
	if people.has(person) and not (people[person]["path"] as Array).is_empty():
		return content.text("where_walking", {"name": name, "place": pname})
	var minute := s.clock.minute
	for m in range(minute + 10, 1440, 10):
		if routine_place(person, m) != at:
			return content.text("where_until", {"name": name, "place": pname, "time": GameClock.time_of(m)})
	return content.text("where_at", {"name": name, "place": pname})


## Every line a person could say now, best first: the first meeting, then
## lines about something done in the park, then heart lines, then the rest.
## The ledger's one picker keeps a line said from coming round too soon.
func choose_line(person: String, first: bool) -> Dictionary:
	var s := session()
	var all: Array = []
	for table in ["dialogue", "spoiler_dialogue"]:
		for r: Dictionary in content.rows(table):
			if str(r["speaker"]) == person:
				all.append(r)
	if first:
		# A first line about their shop ("Sit, sit") only in it; out in the
		# street, the one that asks the ranger round (tracker #107, #108).
		for r: Dictionary in all:
			if bool(r.get("intro", false)) and not (bool(r.get("at_work", false)) and not at_own_work(person)):
				return r
	var fit: Array = []
	for r: Dictionary in all:
		if not bool(r.get("intro", false)) and line_fits(person, r):
			fit.append(r)
	if fit.is_empty():
		return _fallback_line(person)
	# The live guard: a line naming a moment it doesn't check never plays.
	var pick: Dictionary = s.ledger.pick_line(fit, line_score)
	var bad := TownCheck.moment_errors(pick, _moods())
	if not bad.is_empty():
		report("line", person, bad[0])
		return _fallback_line(person)
	return pick


## How high a line stands: the day's own lines first (a festival, their
## birthday), then a crowd noticed,
## then something done in the park or a stage of a romance, then heart
## lines, then lines for the weather, season or hour, then the rest.
static func line_score(r: Dictionary) -> int:
	if r.has("festival") or r.has("birthday"):
		return TownLedger.DAY_SCORE
	if r.has("notice_many"):
		return 4
	if r.has("event") or r.has("park_named") or r.has("after_first_night") or r.has("when"):
		return 3
	if r.has("max_hearts") or r.has("romancing"):
		# Hester and Books: a stage of her romance comes first.
		return 3
	if r.has("dating") or r.has("min_hearts"):
		return 2
	if r.has("season") or r.has("weather") or r.has("time") or r.has("days") or r.has("weekday"):
		return 1
	return 0


## Safe small talk (fallback_lines): fits any weather, season and hour.
func _fallback_line(person: String) -> Dictionary:
	if not content.has("fallback_lines", person):
		return {}
	var rows: Array = []
	for id: Variant in content.row("fallback_lines", person)["lines"]:
		rows.append(_line_by_id(str(id)))
	return session().ledger.pick_line(rows.filter(func(r: Dictionary) -> bool: return not r.is_empty()))


func _moods() -> Dictionary:
	var out := {}
	for m: Dictionary in content.rows("weather_moods"):
		out[str(m["id"])] = m
	return out


func _line_by_id(id: String) -> Dictionary:
	for table in ["dialogue", "spoiler_dialogue"]:
		if content.has(table, id):
			return content.row(table, id)
	return {}


## Whether the ranger is with someone in the shop or office they keep or
## work in (Dot's counter is in the town hall).
func at_own_work(person: String) -> bool:
	var s := session()
	if not s.place.in_town_room():
		return false
	var room := s.place.town_room()
	var staff: Array = content.row("places", room).get("staff", []) if content.has("places", room) else []
	return s.shops.keepers_of(room).has(person) or staff.has(person)


func line_fits(person: String, r: Dictionary) -> bool:
	var s := session()
	if r.has("min_hearts") and hearts(person) < int(r["min_hearts"]):
		return false
	if r.has("when") and not s.conditions.test(str(r["when"])):   # D3
		return false
	# Hester and Books: lines for a stage of hearts, for romancing or not,
	# and her "darling" lines set aside once the patter has slipped.
	if r.has("max_hearts") and hearts(person) > int(r["max_hearts"]):
		return false
	if r.has("romancing") and bool(r["romancing"]) != s.quill.is_romancing():
		return false
	if bool(r.get("not_dating", false)) and s.life.dating.has(person):
		return false
	if bool(r.get("patter", false)) and marked(person, "bookseller") and s.quill.patter_off():
		return false
	if r.has("partner") and not s.life.dating.has(str(r["partner"])):
		return false
	# 0.10.7 (tracker #95): a line about the shop is only said in it, not
	# in a room they are only visiting.
	if bool(r.get("at_work", false)) and not at_own_work(person):
		return false
	if r.has("season") and str(r["season"]) != s.clock.season_name():
		return false
	# Their birthday, some days of the season, a day of the week (M2 piece 4).
	if bool(r.get("birthday", false)) and not is_birthday(person):
		return false
	if r.has("days") and (s.clock.day < int(r["days"][0]) or s.clock.day > int(r["days"][1])):
		return false
	if r.has("weekday") and str(r["weekday"]) != weekday():
		return false
	if r.has("weather"):
		match str(r["weather"]):
			"rain":
				if not _rainy():
					return false
			"first_snow":
				if not first_snow_today():
					return false
			"summer_evening":
				if not weather_moods().any(func(m: Dictionary) -> bool: return str(m["id"]) == "summer_evening") or day_part(s.clock.minute) != "evening":
					return false
			var w:
				if s.current_weather() != w:
					return false
	if r.has("time") and day_part(s.clock.minute) != str(r["time"]):
		return false
	# First Days: a line about the park's carved name, or its sign's moss.
	if bool(r.get("park_named", false)) and s.first.park_name == "":
		return false
	if bool(r.get("after_first_night", false)) and not (s.first.night_seen and s.first.park_name != ""):
		return false
	# Town Engine: a line about a happening needs its speaker to know of it.
	if r.has("event") and not (s.ledger.knows(person, "event:" + str(r["event"])) if s.ledger != null else park_event(str(r["event"]))):
		return false
	# Phase 4b: lines for a festival, for a sweetheart, and about having more
	# than one.
	if r.has("festival") and s.festivals.active != str(r["festival"]):
		return false
	if bool(r.get("dating", false)) and not s.life.dating.has(person):
		return false
	if bool(r.get("notice_many", false)) and s.life.dating.size() < 2:
		return false
	return true


## Whether something happened in the park that the town talks about.
func park_event(key: String) -> bool:
	var s := session()
	if key.begins_with("site:"):
		return s.sites.sites_open.has(key.substr(5))
	if key.begins_with("milestone:"):
		return s.park.office.milestones.has(key.substr(10))
	if key == "badger":
		return s.park.met_badger
	if key.begins_with("jobs:"):
		var n := 0
		for k: String in s.jobs.known:
			if s.jobs.is_done(k):
				n += 1
		return n >= int(key.substr(5))
	return false


# --- gifts --------------------------------------------------------------------

## How a person feels about an item: "love", "like", "neutral", "dislike",
## "hate", or "no" for things that can't be given (tools, kits, pages).
func taste(person: String, item: String) -> String:
	var kind := str(content.row("items", item)["kind"])
	# Hester and Books: Hester takes books as gifts (ghost stories she loves).
	if kind == "book" and content.has("gift_tastes", person) and content.row("gift_tastes", person).has("books"):
		var bt: Dictionary = content.row("gift_tastes", person)["books"]
		var book := session().pastimes.book_of_item(item)
		var genre := str(content.row("ranger_books", book).get("genre", "")) if book != "" else ""
		return str(bt.get(genre, bt.get("any", "neutral")))
	if not kind in (tuning.value("town.giftable_kinds") as Array):
		return "no"
	for level in ["hate", "dislike", "love", "like"]:
		for who in [person, "_all"]:
			if not content.has("gift_tastes", who):
				continue
			var list: Array = content.row("gift_tastes", who).get(level, [])
			if list.has(item) or list.has("group:" + kind):
				return level
	return "neutral"


## Gifts left this week (the birthday gift is extra, once a year).
func gifts_left(person: String) -> int:
	var week := session().clock.absolute_day() / 7
	var g: Array = gifts_week.get(person, [week, 0])
	var used := int(g[1]) if int(g[0]) == week else 0
	return tuning.integer("friendship.gifts_per_week") - used


## Gives one of an item from the backpack. Returns {"ok", "taste", "points",
## "reason"}: reason "no" (can't be given), "limit" (two this week already).
func give(person: String, item: String) -> Dictionary:
	var s := session()
	var t := taste(person, item)
	if t == "no":
		return {"ok": false, "reason": "no", "taste": t}
	var bday := is_birthday(person) and int(birthday_gift_year.get(person, 0)) != s.clock.year
	if not bday and gifts_left(person) <= 0:
		return {"ok": false, "reason": "limit", "taste": t}
	if not s.backpack.remove(item, 1):
		return {"ok": false, "reason": "none", "taste": t}
	var pts := int((tuning.value("friendship.gift_points") as Dictionary)[t])
	if bday:
		pts *= tuning.integer("friendship.birthday_multiplier")
		birthday_gift_year[person] = s.clock.year
	else:
		var week := s.clock.absolute_day() / 7
		var g: Array = gifts_week.get(person, [week, 0])
		gifts_week[person] = [week, (int(g[1]) if int(g[0]) == week else 0) + 1]
	met[person] = true
	if not gifts_known.has(person):
		gifts_known[person] = {}
	gifts_known[person][item] = t
	befriend(person, "gift", pts)
	return {"ok": true, "taste": t, "points": pts, "birthday": bday}


# --- the Social page and the calendar ------------------------------------------

## Everyone met, the closest friend first (tracker #186; those level stay in
## the cast's order), for the Social page: their hearts and cap, birthday,
## whether talked to today and gifts given this week.
func social_rows() -> Array:
	var s := session()
	var per := tuning.integer("friendship.points_per_heart")
	var out := []
	var cast: Array = content.rows("townsfolk")
	var order := range(cast.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var pa := points(str(cast[a]["id"]))
		var pb := points(str(cast[b]["id"]))
		return pa > pb if pa != pb else a < b)
	for i: int in order:
		var r: Dictionary = cast[i]
		var id := str(r["id"])
		if not met.has(id):
			continue
		out.append({
			"id": id,
			"name": str(r["name"]),
			"sprite": str(r.get("sprite", "")),
			"hearts": hearts(id),
			"cap": cap(id) / per,
			"birthday": r["birthday"],
			"talked": int(talked_day.get(id, -1)) == s.clock.absolute_day(),
			"gifts": tuning.integer("friendship.gifts_per_week") - gifts_left(id),
		})
	return out


## The gifts a person loves or likes (level "love" or "like"), from their
## own list: [item ids], groups left out.
func taste_list(person: String, level: String) -> Array[String]:
	var out: Array[String] = []
	if content.has("gift_tastes", person):
		for it: Variant in content.row("gift_tastes", person).get(level, []):
			if not str(it).begins_with("group:") and content.has("items", str(it)):
				out.append(str(it))
	return out


## Where a person's day has them now, by name.
func where_now(person: String) -> String:
	var place := routine_place(person)
	return str(content.row("town_places", place)["name"]) if content.has("town_places", place) else place.replace("_", " ")


## The Why? view (debug panel): the last line and why it won, and where
## everyone is by which rule. Spoiler lines show only with spoilers ticked.
func why_text(spoilers: bool) -> String:
	var s := session()
	var out: Array[String] = []
	var w := last_why
	if w.is_empty():
		out.append(ContentDB.lab("lab_no_line_yet"))
	elif bool(w.get("spoiler", false)) and not spoilers:
		out.append(ContentDB.lab("lab_last_line_spoiler"))
	else:
		out.append(ContentDB.lab("lab_last_line") % [w["line"], w["person"], w["time"], w["weather"], w["season"]])
		out.append(ContentDB.lab("lab_they_were_at") % [w["at"], w["doing"], w["rule"]])
		out.append(ContentDB.lab("lab_its_conditions") % [", ".join(w["conditions"]) if not (w["conditions"] as Array).is_empty() else "none",
			ContentDB.lab("lab_safe_fallback") if bool(w["fallback"]) else "", ContentDB.lab("lab_line_kept") if bool(w["kept"]) else ""])
	out.append("")
	out.append(ContentDB.lab("lab_where_everyone"))
	for r: Dictionary in content.rows("townsfolk"):
		var a := answer(str(r["id"]))
		out.append("  %s: %s (%s, %s)" % [r["id"], a["place"], a["activity"], a["rule"]])
	out.append("")
	out.append(ContentDB.lab("lab_guard_report") % s.ledger.guard_log.size())
	for e: Dictionary in s.ledger.guard_log.slice(-8):
		out.append("  day %d %s: %s %s %s" % [int(e["day"]), GameClock.time_of(int(e["minute"])), e["kind"], e["person"], e["detail"]])
	return "\n".join(out)


## A season's days for the calendar: [{day, birthdays: [ids], festival}].
## Birthdays show for everyone, met or not, as on a town calendar.
func calendar(season: int) -> Array:
	var out := []
	for d in range(1, session().clock.days_per_season() + 1):
		out.append({"day": d, "birthdays": [], "festival": ""})
	for r: Dictionary in content.rows("townsfolk"):
		var b: Dictionary = r["birthday"]
		if int(b["season"]) == season and int(b["day"]) <= out.size():
			(out[int(b["day"]) - 1]["birthdays"] as Array).append(str(r["id"]))
	for f: Dictionary in content.rows("festivals"):
		if int(f["season"]) == season and int(f["day"]) <= out.size():
			out[int(f["day"]) - 1]["festival"] = str(f["id"])
	# Phase 5b: full moons, and the events the ranger has heard of.
	var cr := session().creatures
	for d: Dictionary in out:
		d["moon"] = cr.is_full_moon_day(int(d["day"]))
		d["events"] = cr.events_on(season, int(d["day"]))
	return out


# --- saving -------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"friendship": friendship.duplicate(),
		"met": met.keys(),
		"talked_day": talked_day.duplicate(),
		"introduced": introduced.duplicate(),
		"gifts_week": gifts_week.duplicate(true),
		"birthday_gift_year": birthday_gift_year.duplicate(),
		"gifts_known": gifts_known.duplicate(true),
		"today_line": today_line.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	friendship = {}
	for k: String in d["friendship"]:
		friendship[k] = int(d["friendship"][k])
	met = {}
	for k: Variant in d["met"]:
		met[str(k)] = true
	talked_day = {}
	for k: String in d["talked_day"]:
		talked_day[k] = int(d["talked_day"][k])
	introduced = {}
	for k: String in d["introduced"]:
		introduced[k] = int(d["introduced"][k])
	gifts_week = {}
	for k: String in d["gifts_week"]:
		gifts_week[k] = [int(d["gifts_week"][k][0]), int(d["gifts_week"][k][1])]
	birthday_gift_year = {}
	for k: String in d["birthday_gift_year"]:
		birthday_gift_year[k] = int(d["birthday_gift_year"][k])
	gifts_known = {}
	for k: String in d["gifts_known"]:
		gifts_known[k] = {}
		for it: String in d["gifts_known"][k]:
			gifts_known[k][it] = str(d["gifts_known"][k][it])
	today_line = {}
	for k: String in d["today_line"]:
		today_line[k] = [int(d["today_line"][k][0]), str(d["today_line"][k][1])]
	people = {}


func new_game() -> void:
	friendship = {}
	met = {}
	talked_day = {}
	introduced = {}
	gifts_week = {}
	birthday_gift_year = {}
	gifts_known = {}
	today_line = {}
	people = {}


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## The ranger has met this person.
func mark_met(person: String) -> void:
	met[person] = true


## Everyone is placed again when next asked (a new day, a festival).
func clear_people() -> void:
	people = {}


## What the ranger has learned of a person's tastes by giving.
func know_gifts(person: String, known: Dictionary) -> void:
	gifts_known[person] = known


## The day the ranger last talked to a person.
func talked_on(person: String, day: int) -> void:
	talked_day[person] = day


## A person turns to face a way.
func face(person: String, facing: int) -> void:
	people[person]["facing"] = facing


## A person stands still at a place (a wave answered close by).
func stand(person: String, pos: Vector2) -> void:
	people[person]["pos"] = pos
	people[person]["path"] = []
