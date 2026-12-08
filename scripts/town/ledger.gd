class_name TownLedger
extends RefCounted
## The town ledger (Town Engine Spec): one owner for the town's changing
## facts that had no owner before, read by everything else.
##
## - Plans: an invitation, a "come by later", a park trip. A booked plan is
##   rule 1 of its person's answer (Town.answer) and holds its place's
##   keeper at work, so the place is open. Plans are checked again each
##   morning and an hour before; one that can't happen is moved to the
##   ranger's face (the person comes over with a heart, or leaves a note),
##   never dropped in silence.
## - What each person knows: facts they saw, heard on the grapevine, or were
##   told, each with when; lines may only use what their speaker knows.
## - What each person wants to tell the ranger: a short queue, one item a
##   conversation (see queue()).
## - The guard report: anything the live guard caught, for the lab.
##
## The clock, the weather, favors, hearts and the grapevine's own news stay
## with their owners; the ledger asks them and keeps no copies.

var _s: WeakRef
var plans: Array = []          # [{id, person, activity, place, day, at, end, site, state, offer_day, why}]
var next_plan: int = 1
var knowledge: Dictionary = {} # person -> {fact id -> {how: saw/heard/told, day, from, private, version}}
var events: Dictionary = {}    # fact id -> {day, minute}: when a world event happened
var told_items: Dictionary = {} # "person:item key" -> day: queue items already delivered
var guard_log: Array = []      # [{kind, person, detail, day, minute, weather, place}]
var _last_check: int = -1


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref() as GameSession


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


func _day() -> int:
	return s().clock.absolute_day()


func _first(p: String) -> String:
	return s().shops.first_name(p)


# --- the guard report ----------------------------------------------------------------------

## A disagreement the live guard caught: fixed before it was shown, and
## written down for the lab with the moment's state.
func guard(kind: String, person: String, detail: String) -> void:
	var g := s()
	var key := "%s|%s|%s|%d" % [kind, person, detail, _day()]
	for e: Dictionary in guard_log:
		if str(e.get("key", "")) == key:
			return
	guard_log.append({"key": key, "kind": kind, "person": person, "detail": detail, "day": _day(), "minute": g.clock.minute,
		"weather": g.current_weather(), "season": g.clock.season_name()})
	while guard_log.size() > 200:
		guard_log.pop_front()
	_write_report()


func _write_report() -> void:
	var f := FileAccess.open("user://guard_report.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(guard_log, " "))


# --- plans ---------------------------------------------------------------------------------

func invitation(activity: String) -> Dictionary:
	var c := s().content
	return c.row("invitations", activity) if c.has("invitations", activity) else {}


## Books a plan. Returns it.
func book(person: String, activity: String, day: int, place: String, at: int, site: String = "") -> Dictionary:
	var pl := {"id": "pl%d" % next_plan, "person": person, "activity": activity, "place": place, "day": day, "at": at,
		"end": at + s().tuning.integer("town_engine.plan_minutes"), "site": site, "state": "booked"}
	next_plan += 1
	plans.append(pl)
	s().town.changed()
	return pl


func drop(pl: Dictionary) -> void:
	plans.erase(pl)
	s().town.changed()


## A booked plan holding this person now: they are at its place from a
## little before it starts until it ends. The place's keeper is held too.
func plan_holding(person: String, minute: int) -> Dictionary:
	var g := s()
	var early := g.tuning.integer("town_engine.plan_early")
	for pl: Dictionary in plans:
		if str(pl["state"]) != "booked" or int(pl["day"]) != _day() or str(pl["place"]) == "" or str(pl["activity"]) in ["park_trip", "later"]:
			continue
		if minute < int(pl["at"]) - early or minute >= int(pl["end"]):
			continue
		if str(pl["person"]) == person or _keeps(person, str(pl["place"])):
			return pl
	return {}


func _keeps(person: String, place: String) -> bool:
	var c := s().content
	return c.has("places", place) and (c.row("places", place).get("keepers", []) as Array).has(person)


## Whether a plan can happen on a day: the place can be open and the person
## free for it, no festival takes the day, no storm shuts the place.
## "" when it can; otherwise why not: closed, busy, festival, storm, taken.
func why_not(person: String, activity: String, day: int, ignore: Dictionary = {}) -> String:
	var g := s()
	var a := invitation(activity)
	var place := str(a.get("place", ""))
	var at := int(a.get("at", 1080))
	var end := at + g.tuning.integer("town_engine.plan_minutes")
	var wd := Town.DAYS[posmod(day, 7)]
	if day < _day():
		return "past"
	# A park trip has no set hour: it starts when the ranger goes into the
	# park that day. It can't be on a day they keep (spend_time busy_days).
	if activity == "park_trip":
		for pl: Dictionary in plans:
			if pl != ignore and str(pl["person"]) == person and int(pl["day"]) == day and str(pl["state"]) == "booked":
				return "taken"
		if _festival_on(day):
			return "festival"
		var st_row: Dictionary = g.content.row("spend_time", person) if g.content.has("spend_time", person) else {}
		if (st_row.get("busy_days", []) as Array).has(wd):
			return "busy"
		if person == "pip" and day == _day() and g.clock.minute >= g.tuning.integer("slow.pip_home_by") - 60:
			return "past"
		return ""
	if day == _day() and g.clock.minute > at:
		return "past"
	for pl: Dictionary in plans:
		if pl != ignore and str(pl["person"]) == person and int(pl["day"]) == day and str(pl["state"]) == "booked":
			return "taken"
	if _festival_on(day):
		return "festival"
	# Free: not at work then (unless the place is their own workplace).
	for m in range(at, end, 30):
		var st := g.town.routine_stop(person, m, wd, false)
		if str(st[2]) == "work" and str(st[1]) != place:
			return "busy"
	if place != "" and g.content.has("places", place):
		var r := g.content.row("places", place)
		if str(r.get("kind", "")) not in ["outdoor", "sight"] and not bool(r.get("always", false)):
			var open := false
			for k: String in r.get("keepers", []):
				var ok := true
				for m in range(at, end, 30):
					var st := g.town.routine_stop(k, m, wd, false)
					if str(st[1]) != place or str(st[2]) != "work":
						ok = false
				open = open or ok
			if not open:
				return "closed"
		# Today's weather: a storm shuts the shops early.
		if day == _day() and str(r.get("kind", "")) == "shop":
			for m: Dictionary in g.town.weather_moods():
				if m.has("shops_close") and end > int(m["shops_close"]):
					return "storm"
	return ""


func _festival_on(day: int) -> bool:
	var g := s()
	var dps := g.clock.days_per_season()
	var rel := day - _day()
	var d := g.clock.day + rel
	var season := g.clock.season
	while d > dps:
		d -= dps
		season = (season + 1) % 4
	for f: Dictionary in g.content.rows("festivals"):
		if int(f["season"]) == season and int(f["day"]) == d:
			return true
	return false


## The first day from `from` (within the tuned look-ahead) the plan works.
func next_good_day(person: String, activity: String, from: int, ignore: Dictionary = {}) -> int:
	for d in range(from, from + s().tuning.integer("town_engine.reschedule_days") + 1):
		if why_not(person, activity, d, ignore) == "":
			return d
	return -1


## Each morning and an hour before: plans that can no longer happen are
## moved. The person comes to say so (a heart sign), or, with the ranger in
## the park, leaves a note at the station.
func recheck(force: bool = false) -> void:
	var g := s()
	var before := g.tuning.integer("town_engine.recheck_before")
	for pl: Dictionary in plans:
		if str(pl["state"]) != "booked" or int(pl["day"]) != _day() or str(pl["activity"]) in ["later", "park_trip"]:
			continue
		if not force and g.clock.minute < int(pl["at"]) - before - 10 and _last_check == _day():
			continue
		var why := why_not(str(pl["person"]), str(pl["activity"]), _day(), pl)
		if why == "" or why == "past":
			continue
		_move(pl, why)
	_last_check = _day()


func _move(pl: Dictionary, why: String) -> void:
	var g := s()
	var nd := next_good_day(str(pl["person"]), str(pl["activity"]), _day() + 1, pl)
	pl["state"] = "moving"
	pl["why"] = why
	pl["offer_day"] = nd
	g.town.changed()
	if not g.in_town:
		var p := str(pl["person"])
		g.people._post(_t("te_plan_note", {"name": _first(p), "line": move_line(pl)}), "te_note_sign")


## What they say about a plan that has to move, in their own voice.
func move_line(pl: Dictionary) -> String:
	var g := s()
	var p := str(pl["person"])
	var a := invitation(str(pl["activity"]))
	var what := _t(str(a.get("name", "inv_supper")))
	what = what.substr(0, 1).to_lower() + what.substr(1)
	var nd := int(pl.get("offer_day", -1))
	var key := "te_move_%s" % str(pl.get("why", "closed"))
	if not g.content.has("text", key):
		key = "te_move_closed"
	var line := _t(key, {"name": _first(p), "what": what, "place": _place_name(str(pl["place"]))})
	if nd >= 0:
		line += " " + _t("te_move_offer", {"day": day_name(nd)})
	else:
		line += " " + _t("te_move_no_day")
	return line


func _place_name(place: String) -> String:
	var c := s().content
	return str(c.row("places", place).get("name", place.replace("_", " "))) if c.has("places", place) else place.replace("_", " ")


func day_name(day: int) -> String:
	if day == _day():
		return _t("te_today")
	if day == _day() + 1:
		return _t("te_tomorrow")
	return _t("day_" + Town.DAYS[posmod(day, 7)])


## A plan of theirs waiting to be moved, or {}.
func moving(person: String) -> Dictionary:
	for pl: Dictionary in plans:
		if str(pl["person"]) == person and str(pl["state"]) == "moving":
			return pl
	return {}


## The ranger's answer to a moved plan: take the new day, or let it go.
## No friendship is lost either way.
func answer_move(person: String, yes: bool) -> String:
	var pl := moving(person)
	if pl.is_empty():
		return ""
	var nd := int(pl.get("offer_day", -1))
	if yes and nd >= 0:
		pl["day"] = nd
		pl["state"] = "booked"
		pl.erase("why")
		s().town.changed()
		return _t("te_move_yes", {"name": _first(person), "day": day_name(nd)})
	drop(pl)
	return _t("te_move_no", {"name": _first(person)})


# --- what each person knows -------------------------------------------------------------

var _repair_pending: bool = false


## Whether a person knows a fact. Park events: they hear of them over the
## grapevine's spread days (someone told directly knows at once); news: the
## grapevine's own spread. Nobody knows a thing before it happens.
func knows(person: String, fact: String) -> bool:
	var g := s()
	if _repair_pending:
		_repair_knowledge()
	if (knowledge.get(person, {}) as Dictionary).has(fact):
		return true
	if fact.begins_with("event:"):
		var key := fact.substr(6)
		if not g.town.park_event(key):
			return false
		if not events.has(key):
			events[key] = {"day": _day(), "minute": g.clock.minute}
		var delay := int((g.tuning.value("talk.spread_days") as Dictionary).get(person, 1))
		return _day() - int(events[key]["day"]) >= delay
	if fact.begins_with("news:"):
		var kind := fact.substr(5)
		for n: Dictionary in g.talking.news:
			if str(n["event"]).get_slice(":", 0) == kind and g.talking.knows(person, n):
				return true
	return false


## The ranger told them, or they were there: they know at once. Private
## things (from Spend time) never spread.
func learn(person: String, fact: String, how: String = "told", private: bool = false) -> void:
	if not knowledge.has(person):
		knowledge[person] = {}
	if not (knowledge[person] as Dictionary).has(fact):
		knowledge[person][fact] = {"how": how, "day": _day(), "private": private}


## Each morning: world events that happened since are noted with their day,
## so the grapevine carries them from today.
func learn_events() -> void:
	var g := s()
	if _repair_pending:
		_repair_knowledge()
	for f: Dictionary in g.content.rows("facts"):
		var id := str(f["id"])
		if id.begins_with("event:") and not events.has(id.substr(6)) and g.town.park_event(id.substr(6)):
			events[id.substr(6)] = {"day": _day(), "minute": g.clock.minute}


## Save repair (stage 4): a save from before the ledger. Everything that
## had already happened is treated as heard by everyone.
func _repair_knowledge() -> void:
	_repair_pending = false
	var g := s()
	for f: Dictionary in g.content.rows("facts"):
		var id := str(f["id"])
		if id.begins_with("event:") and g.town.park_event(id.substr(6)):
			events[id.substr(6)] = {"day": -9999, "minute": 0}


## Who comes first in the town's news: a big moment stays fresh a season.
func fresh_days(event_kind: String) -> int:
	var g := s()
	var big := event_kind == "site_open" or event_kind.begins_with("mystery")
	return g.tuning.integer("town_engine.big_fresh_days" if big else "town_engine.news_fresh_days")


# --- what they want to tell the ranger: one thing per conversation ------------------------

const QUEUE_ORDER := ["plan", "thanks", "favor", "odd", "news", "small"]  # 0.10.35 (#147): something odd before gossip
var queue: Dictionary = {}   # person -> [{kind, text, day}]


## Adds what someone has to tell; nothing twice.
func enqueue(person: String, items: Array) -> void:
	var q: Array = queue.get(person, [])
	for it: Dictionary in items:
		if q.any(func(o: Dictionary) -> bool: return str(o["text"]) == str(it["text"])):
			continue
		q.append({"kind": str(it["kind"]), "text": str(it["text"]), "day": _day()})
	_tidy(q)
	queue[person] = q


## Takes the top item: the one the sign promised, else the first in order.
## Once taken it is marked told, never told again.
func take(person: String, kind: String) -> Dictionary:
	var q: Array = queue.get(person, [])
	_tidy(q)
	if q.is_empty():
		return {}
	var pick: Dictionary = q[0]
	for it: Dictionary in q:
		if str(it["kind"]) == kind:
			pick = it
			break
	q.erase(pick)
	told_items["%s:%s" % [person, str(pick["text"]).md5_text()]] = _day()
	return pick


func has_queue(person: String) -> bool:
	var q: Array = queue.get(person, [])
	_tidy(q)
	return not q.is_empty()


## In order; things that waited past their fresh week leave quietly.
func _tidy(q: Array) -> void:
	var fresh := s().tuning.integer("town_engine.news_fresh_days")
	for it: Dictionary in q.duplicate():
		if _day() - int(it["day"]) > fresh:
			q.erase(it)
	q.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return QUEUE_ORDER.find(str(x["kind"])) < QUEUE_ORDER.find(str(y["kind"])))


# --- saving --------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var k := {}
	for p: String in knowledge:
		k[p] = (knowledge[p] as Dictionary).duplicate(true)
	return {"plans": plans.duplicate(true), "next_plan": next_plan, "knowledge": k, "events": events.duplicate(true),
		"told_items": told_items.duplicate(), "guard": guard_log.duplicate(true), "queue": queue.duplicate(true)}


## Loads; `legacy_plans` are Slow Time's plans from a save made before the
## ledger (Town Engine save repair, stage 4).
func from_dict(d: Dictionary, legacy_plans: Array = []) -> void:
	plans = (d.get("plans", []) as Array).duplicate(true)
	next_plan = int(d.get("next_plan", 1))
	if not d.has("plans"):
		for pl: Dictionary in legacy_plans:
			var a := invitation(str(pl.get("activity", "")))
			var at := int(a.get("at", s().clock.minute))
			plans.append({"id": "pl%d" % next_plan, "person": str(pl["person"]), "activity": str(pl["activity"]), "place": str(pl.get("place", "")),
				"day": int(pl["day"]), "at": at, "end": at + s().tuning.integer("town_engine.plan_minutes"), "site": str(pl.get("site", "")), "state": "booked"})
			next_plan += 1
	for pl: Dictionary in plans:
		pl["day"] = int(pl["day"])
		pl["at"] = int(pl.get("at", 1080))
		pl["end"] = int(pl.get("end", int(pl["at"]) + 90))
		pl["offer_day"] = int(pl.get("offer_day", -1))
	knowledge = {}
	for p: String in d.get("knowledge", {}):
		knowledge[p] = (d["knowledge"][p] as Dictionary).duplicate(true)
		for f: String in knowledge[p]:
			knowledge[p][f]["day"] = int(knowledge[p][f]["day"])
	events = (d.get("events", {}) as Dictionary).duplicate(true)
	told_items = {}
	for k: String in d.get("told_items", {}):
		told_items[k] = int(d["told_items"][k])
	guard_log = (d.get("guard", []) as Array).duplicate(true)
	queue = (d.get("queue", {}) as Dictionary).duplicate(true)
	for p: String in queue:
		for it: Dictionary in queue[p]:
			it["day"] = int(it["day"])
	_last_check = -1
	_repair_pending = not d.has("events")


func new_game() -> void:
	from_dict({"plans": [], "events": {}})
