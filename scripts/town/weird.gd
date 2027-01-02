class_name Weird
extends RefCounted
## The Oddities owner (O4c c2, D11), outside talk. Talking and Favors spec,
## stage 5: the weird. Humdrum is quietly strange and nobody there thinks so. Nothing is frightening; nothing is fully
## explained; nothing is missable for good. Every specific oddity, strange
## side and mystery is a spoiler row (table spoiler_talk), never shown in
## status emails, sample sheets or debug screens.
##   Small oddities (D11): each witnessed by the ranger at its place, at its
##     times and weathers, at most one a day in town; townsfolk never say
##     them. Each becomes a topic. (Strange sides, the townsfolk's own odd
##     lines, are off: their rows wait in spoiler_talk.)
##   Town mysteries: pieces gathered from asking, telling, the Gazette, the
##     Hour, favors and the park; when the key pieces are held, a final
##     moment resolves it.
##   Big stories (Strange addition): one shape, seen in the park. Their rows
##     are table spoiler_stories; where each stands is a fact
##     ("story:<id>:<step>", the day the step was done).

var _s: WeakRef
var seen: Dictionary = {}         # oddity id -> day first seen
var seen_on: Dictionary = {}      # oddity id -> day last seen (once a day)
var pieces: Dictionary = {}       # piece id -> day found
var started: Dictionary = {}      # mystery -> day it began
var solved: Dictionary = {}       # mystery -> day it resolved
var town_seen: Array = [-1, 0]   # [day, how many odd things seen in town that day] (D11)
var gazette_odd: Dictionary = {}  # odd Gazette item id -> week printed
var calls: Dictionary = {}        # odd call id -> week heard
var long_night: int = -1          # the year the four minutes were last seen
var vane_day: int = -1            # the last foggy morning the weathervane pointed
var rng := RandomNumberGenerator.new()
var _wait: float = 0.0
var _glimpsed: Dictionary = {}    # story -> seconds its glimpse still shows (not saved)


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref() as GameSession


func _day() -> int:
	return s().clock.absolute_day()


func _rows(kind: String) -> Array:
	return s().content.rows("spoiler_talk").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == kind)


func _row(id: String) -> Dictionary:
	return s().content.row("spoiler_talk", id) if s().content.has("spoiler_talk", id) else {}


func _fill(t: String) -> String:
	return s().content.fill(t)


# --- small oddities -------------------------------------------------------------------

## Each second in town: any oddity whose moment it is, where the ranger is.
func update(delta: float) -> void:
	var g := s()
	_wait -= delta
	if _wait > 0.0 or g.talking.ui_busy or g.pending_confirm != "":
		return
	_wait = 1.0
	for r: Dictionary in _rows("oddity"):
		var where := str(r.get("where", ""))
		if where in ["board", "mailbox", "home_cards", "intro"]:
			continue
		if _now(r) and _here(where):
			witness(str(r["id"]))
			return
	_long_night()
	_vane_points()


## Whether an oddity's moment is now: time, weather, day, season, chance.
func _now(r: Dictionary) -> bool:
	var g := s()
	var id := str(r["id"])
	if int(seen_on.get(id, -1)) == _day():
		return false
	var m := g.clock.minute
	if r.has("from") and (m < int(r["from"]) or m >= int(r["to"])):
		return false
	if r.has("weather") and not (r["weather"] as Array).has(g.current_weather()):
		return false
	if r.has("dry") and g.current_weather() in ["rain", "storm", "snow", "blizzard"]:
		return false
	if r.has("weekday") and g.clock.weekday() != int(r["weekday"]):
		return false
	if bool(r.get("first_snow", false)) and not g.town.first_snow_today():
		return false
	if r.has("needs") and not _needs(str(r["needs"])):
		return false
	if r.has("chance"):
		rng.seed = hash([g.seed_value, id, _day()])
		if rng.randf() >= float(r["chance"]):
			return false
	return true


func _needs(n: String) -> bool:
	var g := s()
	if n.begins_with("mystery:"):
		return started.has(n.substr(8)) and not solved.has(n.substr(8))
	if n.begins_with("cards:"):
		return g.talking.cards_sent >= int(n.substr(6))
	if n.begins_with("hester:"):
		return g.quill.needs(n.substr(7))
	if n == "kindness":
		return g.ledger.thanks_due.size() > 0 or g.talking.town_news.week_deeds.size() > 0
	return true


## Whether the ranger is where an oddity can be seen.
func _here(where: String) -> bool:
	var g := s()
	if not g.place.in_town():
		# Hester and Books: the station porch.
		if where == "porch":
			return g.place.building() == "" and g.place.park_pos().distance_to(g.door_front("ranger_station")) <= 3.0
		return where == "park_storm" and g.current_weather() == "storm"
	if where.begins_with("room:"):
		return g.place.town_room() == where.substr(5)
	if where.begins_with("cat"):
		var shops: Array = g.tuning.value("weird.cat_shops")
		return g.place.in_town_room() and g.place.town_room() == str(shops[g.clock.weekday() % shops.size()])
	if g.place.in_town_room():
		return false
	if where == "town":
		return true
	if where.begins_with("near:"):
		var p := where.substr(5)
		return g.town.places.has(p) and g.place.street_pos().distance_to(Vector2(g.town.places[p]) + Vector2(0.5, 0.5)) <= g.tuning.num("weird.near_tiles")
	return false


## Seeing an oddity: what the ranger notices, said plainly; it becomes a
## topic, and may be a piece of a mystery. D11: only the ranger sees it,
## where it is, and in town at most tuning weird.town_per_day a day.
## Returns whether it was seen.
func witness(id: String) -> bool:
	var g := s()
	var r := _row(id)
	if r.is_empty():
		return false
	var in_town := not str(r.get("where", "")) in ["porch", "park_storm"]
	if in_town:
		if int(town_seen[0]) != _day():
			town_seen = [_day(), 0]
		if int(town_seen[1]) >= g.tuning.integer("weird.town_per_day"):
			return false
		town_seen[1] = int(town_seen[1]) + 1
	seen_on[id] = _day()
	var first := not seen.has(id)
	if first:
		seen[id] = _day()
	g.tell(_fill(str(r["text"])))
	if r.has("topic"):
		g.talking.add_topic(str(r["topic"]))
	# M0 fix 6: an odd thing seen may begin a mystery.
	for st: Dictionary in _rows("start"):
		if str(st.get("odd", "")) == id:
			start(str(st["mystery"]))
	_piece_from("odd", {"odd": id})
	return true


## Special moments: the town board, the mailbox, a home with postcards, and
## Esme knowing the ranger's name.
func on_board() -> void:
	_try_special("board")


func on_mailbox() -> void:
	_try_special("mailbox")


func on_enter_room(place: String) -> void:
	if not s().talking.cards_in(place).is_empty():
		_try_special("home_cards")


func on_intro(person: String) -> void:
	if s().town.marked(person, "knows_name"):
		_try_special("intro")


func _try_special(where: String) -> void:
	for r: Dictionary in _rows("oddity"):
		if str(r.get("where", "")) == where and _now(r) and not (bool(r.get("once", false)) and seen.has(str(r["id"]))):
			witness(str(r["id"]))
			return


## Whether an oddity is showing now (its picture is drawn), seen or not.
func showing(id: String) -> bool:
	var r := _row(id)
	if r.is_empty():
		return false
	var was: Variant = seen_on.get(id, null)
	seen_on.erase(id)
	var on := _now(r)
	if was != null:
		seen_on[id] = was
	return on


## The "odd:" condition head (D3): an oddity showing now.
func register_conditions(c: Conditions) -> void:
	c.register("odd", "weird", func(a: String) -> bool: return showing(a))
	c.register("story", "weird", func(a: String) -> bool:
		var id := a.get_slice(":", 0)
		var what := a.get_slice(":", 1)
		if what == "due":
			return _story_due(s().content.row("spoiler_stories", id))
		if what != "open":
			return story_day(id, what) >= 0
		var r := s().content.row("spoiler_stories", id)
		return _story_open(r) if story_day(id, "hint") >= 0 else _may_start(r))


# --- the big stories (Strange addition) ---------------------------------------------------
# A row: season (when it goes on, D3), from (when it may start), at (its place, tiles), badge, and a part for
# each step: near (tiles), when (D3), after (days since the step before), line
# (what the ranger sees, never explained), offset. The glimpse has things,
# shown for secs once seen; the favor its job, what is said and its last wait;
# things (sprite, when) stand there; after is what comes of it, every year. The picture is a row of spoiler_first_scenes, when story:<id>; the
# town's hint a spoiler_dialogue line, when story:<id>:open and
# not:story:<id>:glimpse.

## The steps, in order. The badge comes with the picture.
const STORY_STEPS: Array[String] = ["hint", "glimpse", "favor", "picture"]


## The day a story's step was done, or -1.
func story_day(id: String, step: String) -> int:
	return int(s().facts.value("story:%s:%s" % [id, step], -1))


## The step a story is waiting at, or "" when it's over.
func story_step(id: String) -> String:
	for k in STORY_STEPS:
		if story_day(id, k) < 0:
			return k
	return ""


## Whether it's the story's season. Out of it, it waits where it was left.
func _story_open(r: Dictionary) -> bool:
	return s().conditions.test(str(r["season"]))


func _story_spot(r: Dictionary, part: Dictionary) -> Vector2:
	var off: Array = part.get("offset", [0, 0])
	return Vector2(float(r["at"][0]) + float(off[0]), float(r["at"][1]) + float(off[1]))


## Each second in the park: a story's next step, where the ranger is.
func update_park(delta: float) -> void:
	var g := s()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	for id: String in _glimpsed.keys():
		_glimpsed[id] = float(_glimpsed[id]) - _wait
		if float(_glimpsed[id]) <= 0.0:
			_glimpsed.erase(id)
			g.far.mark_changed()
	if g.talking.ui_busy or g.pending_confirm != "" or g.place.in_building():
		return
	for r: Dictionary in g.content.rows("spoiler_stories"):
		if _story_moves(r):
			return


## Takes a story one step on if its moment is now. Returns whether it did.
func _story_moves(r: Dictionary) -> bool:
	var g := s()
	var id := str(r["id"])
	var k := story_step(id)
	if k == "":
		return false
	var part: Dictionary = r[k]
	# A favor done is done, in any season and anywhere.
	if k == "favor" and g.jobs.known.has(str(part["job"])):
		if not g.jobs.is_done(str(part["job"])):
			return _story_waits(r, part.get("wait", {}))
		_story_done(id, k)
		_story_moves(r)   # its picture may be due at once, and comes before the job's card
		return true
	if not _story_open(r) or not _story_ready(id, k, part):
		return false
	if g.place.park_pos().distance_to(_story_spot(r, part)) > float(part["near"]):
		return false
	if part.has("line"):
		g.tell(_fill(g.content.text(str(part["line"]))))
	if k == "favor":
		g.jobs.add(str(part["job"]), "asked")
		_story_says(part.get("says", {}))
		return true
	if k == "glimpse":
		_glimpsed[id] = float(part.get("secs", 0.0))
	_story_done(id, k)
	if k == "picture":
		g.first.magical_first("story:" + id)
	return true


func _story_done(id: String, step: String) -> void:
	s().facts.put("story:%s:%s" % [id, step], _day())
	s().far.mark_changed()   # the park's view draws it again


## Whether a step's time has come: days enough since the one before, its own
## condition, and for a start, a day of its own after the First Days.
func _story_ready(id: String, step: String, part: Dictionary) -> bool:
	var g := s()
	var i := STORY_STEPS.find(step)
	if i == 0:
		if not _may_start(g.content.row("spoiler_stories", id)):
			return false
		for r: Dictionary in g.content.rows("spoiler_stories"):
			if story_day(str(r["id"]), step) == _day():
				return false
	elif not _story_due(g.content.row("spoiler_stories", id)):
		return false
	return g.conditions.test(str(part.get("when", "")))


## Whether enough days have gone by for a story's next step.
func _story_due(r: Dictionary) -> bool:
	var i := STORY_STEPS.find(story_step(str(r["id"])))
	return i <= 0 or _day() - story_day(str(r["id"]), STORY_STEPS[i - 1]) >= int(r[STORY_STEPS[i]].get("after", 0))


## The favor's last step is being there at the right time: its fact.
func _story_waits(r: Dictionary, w: Dictionary) -> bool:
	var g := s()
	if w.is_empty() or g.facts.has(str(w["fact"])) or not _story_open(r) or not g.conditions.test(str(w["when"])) \
			or g.place.park_pos().distance_to(_story_spot(r, w)) > float(w["near"]):
		return false
	g.facts.put(str(w["fact"]), 1)
	g.jobs.update(true)
	return g.jobs.is_done(str(r["favor"]["job"])) and _story_moves(r)


func _story_says(line: Dictionary) -> void:
	if not line.is_empty():
		s().speak({"person": str(line["person"]), "name": s().content.text(str(line["name"])), "text": s().content.text(str(line["text"])), "mood": "neutral"})


## A step of a job was done: if it's a story's favor, someone has a word.
func on_job_step(key: String, i: int) -> void:
	for r: Dictionary in s().content.rows("spoiler_stories"):
		var says: Array = r["favor"].get("steps", [])
		if str(r["favor"]["job"]) == key and i < says.size():
			_story_says(says[i])


## Where a story is, for the map.
func story_pos(id: String) -> Vector2:
	return _story_spot(s().content.row("spoiler_stories", id), {})


## A story that's over: once each of its seasons, something goes from the
## pantry in the night and something is left. Nobody says a word.
func morning() -> void:
	var g := s()
	_glimpsed.clear()
	for r: Dictionary in g.content.rows("spoiler_stories"):
		var id := str(r["id"])
		if not r.has("after") or story_day(id, "picture") < 0 or story_day(id, "picture") >= _day() or not _story_open(r):
			continue
		if g.facts.has("story_left:%s:new" % id) or int(g.facts.value("story_left:%s:year" % id, -1)) == g.clock.year or not g.food.pantry().remove(str(r["after"]["takes"]), 1):
			continue
		g.facts.put("story_left:%s:year" % id, g.clock.year)
		g.facts.put("story_left:%s:new" % id, true)


## The ranger opens the pantry: what was left there, if it's new. Returns
## whether there was anything.
func look_in_pantry() -> bool:
	var g := s()
	for r: Dictionary in g.content.rows("spoiler_stories"):
		var key := "story_left:%s:" % str(r["id"])
		# With no room in the pack it's found another time.
		if not g.facts.has(key + "new") or g.backpack.add(str(r["after"]["gives"]), 1) > 0:
			continue
		g.facts.erase(key + "new")
		var lines: Array = r["after"]["lines"]
		g.show_note(g.content.text(str(lines[(g.facts.add(key + "n") - 1) % lines.size()])))
		return true
	return false


## A story starts only once the opening and the First Days are over.
func _may_start(r: Dictionary) -> bool:
	return not s().first.cap_on() and s().conditions.test("start_done") and s().conditions.test(str(r["from"]))


## What the stories have standing in the park now, as the far sites' props.
func park_props() -> Array:
	var g := s()
	var out := []
	for r: Dictionary in g.content.rows("spoiler_stories"):
		if not _story_open(r):
			continue
		var id := str(r["id"])
		for th: Dictionary in r.get("things", []):
			if g.conditions.test(str(th.get("when", ""))):
				out.append(_story_prop(r, th))
		var gl: Dictionary = r["glimpse"]
		if gl.has("things") and (_glimpsed.has(id) or (story_step(id) == "glimpse" and _story_ready(id, "glimpse", gl))):
			for th: Dictionary in gl["things"]:
				out.append(_story_prop(r, th))
	return out


## What of a story shines in the dark, for the screen: [where, how far, how
## bright]. A thing's `glow` is [tiles, strength].
func glows() -> Array:
	var g := s()
	var out := []
	for r: Dictionary in g.content.rows("spoiler_stories"):
		for th: Dictionary in r.get("things", []):
			if th.has("glow") and _story_open(r) and g.conditions.test(str(th.get("when", ""))):
				out.append([_story_spot(r, th) - Vector2(0, float(th["glow"][0]) / 2.0), float(th["glow"][0]), float(th["glow"][1])])
	return out


func _story_prop(r: Dictionary, p: Dictionary) -> Dictionary:
	var d := {"sprite": str(p["sprite"]), "pos": _story_spot(r, p), "frames": int(p.get("frames", 1)), "fps": float(p.get("fps", 1.0)), "site": "story:" + str(r["id"])}
	if p.has("sheet"):
		d["sheet"] = p["sheet"]
	return d


## [[badge, earned, kept secret until then]].
func story_badges() -> Array:
	return s().content.rows("spoiler_stories").map(func(r: Dictionary) -> Array: return [str(r["badge"]), story_day(str(r["id"]), "picture") >= 0, true])


## The town's details showing now: [{id, sprite, foot}].
func town_details() -> Array:
	var g := s()
	var out := []
	for r: Dictionary in g.content.rows("town_details"):
		if not r.has("place") or not g.town.places.has(str(r["place"])) or not g.conditions.test(str(r["when"])):
			continue
		var off: Array = r["offset"]
		out.append({"id": str(r["id"]), "sprite": str(r["sprite"]), "foot": Vector2(g.town.places[str(r["place"])]) + Vector2(0.5 + float(off[0]), 1.0 + float(off[1]))})
	return out


## The details in a room now: [{id, sprite, pos}].
func room_details(place: String) -> Array:
	var g := s()
	var out := []
	for r: Dictionary in g.content.rows("town_details"):
		if not r.has("room"):
			continue
		var room := str(r["room"])
		if room == "cat":
			var shops: Array = g.tuning.value("weird.cat_shops")
			room = str(shops[g.clock.weekday() % shops.size()])
		if room != place or not g.conditions.test(str(r["when"])):
			continue
		out.append({"id": str(r["id"]), "sprite": str(r["sprite"]), "pos": Vector2(r["pos"][0], r["pos"][1])})
	return out


# --- the mysteries -----------------------------------------------------------------------

## A piece found through some channel, if one matches: its line, said in
## the ranger's notebook voice, or "".
func _piece_from(source: String, args: Dictionary) -> String:
	var g := s()
	for r: Dictionary in _rows("piece"):
		var id := str(r["id"])
		if pieces.has(id):
			continue
		var src: Dictionary = r["source"]
		if str(src["kind"]) != source:
			continue
		var m := str(r["mystery"])
		if bool(r.get("needs_start", true)) and not started.has(m) and not bool(r.get("starts", false)):
			continue
		var ok := true
		for k: String in src:
			if k == "kind":
				continue
			if k == "depth":
				ok = ok and int(args.get("depth", 0)) >= int(src["depth"])
			else:
				ok = ok and str(args.get(k, "")) == str(src[k])
		if not ok:
			continue
		pieces[id] = _day()
		if bool(r.get("starts", false)) and not started.has(m):
			start(m)
		var line := g.content.text("wd_piece", {"line": str(r["note"])})
		g.tell(line)
		_check_click(m)
		return ""
	return ""


func start(m: String) -> void:
	if started.has(m):
		return
	started[m] = _day()
	s().talking.add_topic("odd_mystery_" + m)


## Whether every key piece of a mystery is held.
func clicked(m: String) -> bool:
	for r: Dictionary in _rows("piece"):
		if str(r["mystery"]) == m and bool(r.get("key", false)) and not pieces.has(str(r["id"])):
			return false
	return started.has(m)


func _check_click(m: String) -> void:
	if clicked(m) and not solved.has(m):
		s().tell(s().content.text("wd_clicked", {"name": s().talking.topic_name("odd_mystery_" + m)}))


## The pieces held for a mystery, in the ranger's own words.
func notes_for(m: String) -> Array:
	var out := []
	for r: Dictionary in _rows("piece"):
		if str(r["mystery"]) == m and pieces.has(str(r["id"])):
			out.append(str(r["note"]))
	return out


## A favor's talk step done (O4a a2, T2): a mystery piece it gives, if one
## does. Not an Ask about: nothing is counted or held back.
func on_favor_talk(person: String, topic: String) -> void:
	_piece_from("ask", {"person": person, "topic": topic})


## M0 fix 6: a mystery piece said as someone's "!" opening line, once its
## mystery has begun: {id, text} of the first one ready for them, or {}.
## A piece may want a few hearts first. (Gus's was held back for days after
## he was asked; since O4c c2, T15, it isn't.)
func opener_for(person: String) -> Dictionary:
	var g := s()
	for r: Dictionary in _rows("piece"):
		var src: Dictionary = r["source"]
		var id := str(r["id"])
		var m := str(r["mystery"])
		if str(src["kind"]) != "opener" or str(src.get("person", "")) != person or pieces.has(id):
			continue
		if not started.has(m) or solved.has(m):
			continue
		if src.has("hearts") and g.town.hearts(person) < int(src["hearts"]):
			continue
		return {"id": id, "text": _fill(str(r.get("said", r["note"])))}
	return {}


## The opening line has been said: the piece is the ranger's.
func opener_told(id: String) -> void:
	var r := _row(id)
	if r.is_empty() or pieces.has(id):
		return
	pieces[id] = _day()
	s().tell(s().content.text("wd_piece", {"line": str(r["note"])}))
	_check_click(str(r["mystery"]))


## A favor taken or a step done may start a mystery or be a piece.
func on_favor(id: String) -> void:
	_piece_from("favor", {"favor": id})


## A favor finished: the weathervane home, the letter delivered.
func on_favor_done(id: String) -> void:
	var g := s()
	var fin := _row("final_" + id)
	if fin.is_empty():
		return
	var m := str(fin["mystery"])
	solved[m] = _day()
	g.tell(_fill(str(fin["text"])))
	if fin.has("gives"):
		g.structures.keep(str(fin["gives"]))
	if fin.has("opens"):
		g.jobs.add(str(fin["opens"]), "asked")
	g.pastimes.moment("talk", {"friend": g.shops.first_name(str(fin.get("person", g.town.who("mayor"))))})


## An Esme reading while a mystery waits on one.
func on_reading() -> void:
	_piece_from("reading", {})


func on_found(item: String) -> void:
	_piece_from("find", {"item": item})


## The Long Night: midnight on winter 25, in the square. It happens every
## year; with the key pieces held, it resolves the mystery.
func _long_night() -> void:
	var g := s()
	if g.clock.season_name() != "winter" or g.clock.day != g.tuning.integer("weird.long_night_day") or long_night == g.clock.year:
		return
	if g.clock.minute < g.tuning.integer("weird.long_night_from") or g.place.in_town_room() or not _here("near:square_green"):
		return
	long_night = g.clock.year
	var m := str(g.tuning.value("weird.long_night_mystery"))
	var fin := _row("final_long_night")
	g.show_note(_fill(str(fin["text"])))
	if clicked(m) and not solved.has(m):
		solved[m] = _day()
		g.tell(_fill(str(fin["solved"])))
	g.pastimes.moment("talk", {"friend": g.shops.first_name(g.town.who("archivist"))})


## After the weathervane is home: on foggy mornings it points toward the
## nearest oddity not yet seen. Nobody remarks on it.
func _vane_points() -> void:
	var g := s()
	var m := str(g.tuning.value("weird.vane_mystery"))
	if not solved.has(m) or vane_day == _day() or g.current_weather() != "fog" or g.clock.minute > 600 or not _here("near:bandstand_front"):
		return
	vane_day = _day()
	for r: Dictionary in _rows("oddity"):
		if not seen.has(str(r["id"])) and r.has("hint"):
			g.tell(_fill(g.content.text("wd_vane", {"toward": str(r["hint"])})))
			return


# --- the Gazette and the Hour ------------------------------------------------------------

## One odd item for this week's Gazette (about every other issue), or "".
## A mystery's piece is printed when its mystery has begun.
func odd_gazette(week: int) -> String:
	var g := s()
	rng.seed = hash([g.seed_value, week, "gzodd"])
	for r: Dictionary in _rows("gazette"):
		var n := str(r.get("needs", ""))
		if n != "" and _needs(n) and not gazette_odd.has(str(r["id"])):
			gazette_odd[str(r["id"])] = week
			_piece_from("gazette", {"item": str(r["id"])})
			return str(r["text"])
	if rng.randf() >= g.tuning.num("weird.gazette_chance"):
		return ""
	var pool := _rows("gazette").filter(func(r: Dictionary) -> bool: return str(r.get("needs", "")) == "" and not gazette_odd.has(str(r["id"])) and (not r.has("after") or seen.has(str(r["after"]))))
	if pool.is_empty():
		return ""
	var pick: Dictionary = pool[rng.randi() % pool.size()]
	gazette_odd[str(pick["id"])] = week
	return str(pick["text"])


## One odd call on this week's Hour (about one show in three), or "".
func odd_call(week: int) -> String:
	var g := s()
	if calls.values().has(week):
		return ""
	rng.seed = hash([g.seed_value, week, "call"])
	if rng.randf() >= g.tuning.num("weird.call_chance"):
		return ""
	var pool := _rows("call")
	if pool.is_empty():
		return ""
	var r: Dictionary = pool[rng.randi() % pool.size()]
	calls[str(r["id"])] = week
	var text := str(r["text"])
	if r.has("at_tower") and g.place.building() == "static_tower":
		text = str(r["at_tower"])
	_piece_from("hour", {"call": str(r["id"])})
	return _fill(text)


# --- saving --------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"seen": seen.duplicate(), "seen_on": seen_on.duplicate(), "pieces": pieces.duplicate(),
		"started": started.duplicate(), "solved": solved.duplicate(), "town_seen": town_seen.duplicate(),
		"gazette_odd": gazette_odd.duplicate(), "calls": calls.duplicate(), "long_night": long_night, "vane_day": vane_day}


func from_dict(d: Dictionary) -> void:
	for f in ["seen", "seen_on", "pieces", "started", "solved", "gazette_odd", "calls"]:
		var m := {}
		for k: String in d[f]:
			m[k] = int(d[f][k])
		set(f, m)
	var ts: Array = d["town_seen"]
	town_seen = [int(ts[0]), int(ts[1])]
	_glimpsed = {}
	long_night = int(d["long_night"])
	vane_day = int(d["vane_day"])


func new_game() -> void:
	_glimpsed = {}
	seen = {}
	seen_on = {}
	pieces = {}
	started = {}
	solved = {}
	gazette_odd = {}
	calls = {}
	town_seen = [-1, 0]
	long_night = -1
	vane_day = -1
