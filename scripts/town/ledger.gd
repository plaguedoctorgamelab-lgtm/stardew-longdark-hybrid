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
var events: Dictionary = {}    # fact id -> {day, minute}: when a world event happened
var said: Dictionary = {}      # O4b b2, the one memory of what was said: key -> the moment (absolute minute) it was last said.
                               # "line:<line id>" a line (the day's chat, again, balloon, fallback); "news:<news id>:<person>"
                               # news they've brought up; "item:<person>:<item key>" an item off their list, told;
                               # "asked:<person>:<topic>" a topic asked about; "told:<story>:<person>" a story told them
                               # (the Humdrum Hour's call-in); "know:<person>:<fact>" they know a fact.
var lists_built: int = 0       # how many talk lists were built (a test counts one per talk)
var _talk: Dictionary = {}     # the talk under way: {person, list}, its list built once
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


## A townsperson's invitation, kept (D12): it pays its friendship and is let go.
func keep_invite(inv: Dictionary) -> void:
	drop(inv)
	s().town.befriend(str(inv["person"]), "invitation")


## A station visit (D12, Town Talk's station invite): a plan in the ledger,
## kept as it happens, holding the guest for its minutes; it pays its
## friendship once a day.
func keep_visit(person: String, minutes: int) -> void:
	var g := s()
	for pl: Dictionary in plans:
		if str(pl["activity"]) == "station_visit" and str(pl["person"]) == person and int(pl["day"]) == _day():
			return
	var at := g.clock.minute
	var pl := book(person, "station_visit", _day(), Home.STATION, at)
	pl["end"] = at + minutes
	pl["state"] = "kept"
	g.town.befriend(person, "station_visit")


func drop(pl: Dictionary) -> void:
	plans.erase(pl)
	s().town.changed()


## The one "plan here now" check (O4b b1): today's booked plan in town
## that holds at a minute, from a little before it starts until it ends,
## for a person (theirs, or one at a place they keep) and/or a place; {}
## when none. Where people are, the shut door a meeting opens and whether
## the ranger is at a meeting all read it.
func plan_at(minute: int, person: String = "", place: String = "") -> Dictionary:
	for pl: Dictionary in plans:
		if str(pl["state"]) != "booked" or int(pl["day"]) != _day() or str(pl["place"]) == "" or str(pl["activity"]) in ["park_trip", "later"]:
			continue
		if not _held_at(minute, int(pl["at"]), int(pl["end"])):
			continue
		if place != "" and str(pl["place"]) != place:
			continue
		if person == "" or str(pl["person"]) == person or _keeps(person, str(pl["place"])):
			return pl
	return {}


## A plan's one window: from plan_early minutes before it starts until it ends.
func _held_at(minute: int, at: int, end: int) -> bool:
	return minute >= at - s().tuning.integer("town_engine.plan_early") and minute < end


func _keeps(person: String, place: String) -> bool:
	return s().shops.keepers_of(place).has(person)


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
			if pl != ignore and not is_invite(pl) and str(pl["person"]) == person and int(pl["day"]) == day and str(pl["state"]) == "booked":
				return "taken"
		if _festival_on(day):
			return "festival"
		var st_row: Dictionary = g.content.row("spend_time", person) if g.content.has("spend_time", person) else {}
		if (st_row.get("busy_days", []) as Array).has(wd):
			return "busy"
		if g.town.marked(person, "child") and day == _day() and g.clock.minute >= g.tuning.integer("slow.pip_home_by") - g.tuning.integer("slow.pip_trip_margin"):
			return "past"
		return ""
	if day == _day() and g.clock.minute > at:
		return "past"
	for pl: Dictionary in plans:
		if pl != ignore and not is_invite(pl) and str(pl["person"]) == person and int(pl["day"]) == day and str(pl["state"]) == "booked":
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
			# Open the whole time, by its keepers' days (Town reads them).
			for m in range(at, end, 30):
				if not Town.open_in(g.content, place, wd, m, false):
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
## moved, and the person leaves a note (Town Talk Spec).
func recheck(force: bool = false) -> void:
	var g := s()
	var before := g.tuning.integer("town_engine.recheck_before")
	for pl: Dictionary in plans:
		if str(pl["state"]) != "booked" or int(pl["day"]) != _day() or str(pl["activity"]) in ["later", "park_trip"] or str(pl["activity"]).begins_with("favor:") or is_invite(pl):
			continue
		if not force and g.clock.minute < int(pl["at"]) - before - 10 and _last_check == _day():
			continue
		var why := why_not(str(pl["person"]), str(pl["activity"]), _day(), pl)
		if why == "" or why == "past":
			continue
		_move(pl, why)
	_last_check = _day()


## A plan that can't happen moves to the next good day, as a company
## favor's does (O4a a1, T6: it used to wait for an answer nothing could
## give). With no good day it is let go. Either way the person leaves a
## note, and a short line says so; no sign is raised.
func _move(pl: Dictionary, why: String) -> void:
	var g := s()
	var nd := next_good_day(str(pl["person"]), str(pl["activity"]), _day() + 1, pl)
	pl["why"] = why
	pl["offer_day"] = nd
	var line := _t("te_plan_note", {"name": _first(str(pl["person"])), "line": move_line(pl)})
	pl.erase("why")
	pl.erase("offer_day")
	if nd >= 0:
		pl["day"] = nd
		g.town.changed()
	else:
		drop(pl)
	g.tell(line)
	g.people._post(line, "te_note_sign")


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


# --- what each person knows -------------------------------------------------------------

var _repair_pending: bool = false


## Whether a person knows a fact. Park events: they hear of them over the
## grapevine's spread days (someone told directly knows at once); news: the
## grapevine's own spread. Nobody knows a thing before it happens.
func knows(person: String, fact: String) -> bool:
	var g := s()
	if _repair_pending:
		_repair_knowledge()
	if was_said("know:%s:%s" % [person, fact]):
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


## The ranger told them, or they were there: they know at once. Nothing
## passes what one person knows to another, so a thing told stays theirs.
func learn(person: String, fact: String) -> void:
	if not was_said("know:%s:%s" % [person, fact]):
		note_said("know:%s:%s" % [person, fact])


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


# --- each person's list (Town Talk Spec) ---------------------------------------------------

var thanks_due: Dictionary = {}   # person -> true: a favor of theirs finished away from them


var waits: Dictionary = {}        # person -> absolute minute a wave holds them until


## Whether someone waved to is standing still for the ranger now. A plan
## beats a wait (Town.answer asks plans first).
func holding(person: String) -> bool:
	var g := s()
	return int(waits.get(person, -1)) > stamp()


## Their list, top first: [{kind, key, id?, text?}], in the order the
## tuning gives (talk.list_order; "chat" last). Built from data, here only.
func talk_list(person: String) -> Array:
	var g := s()
	var out: Array = []
	if not g.content.has("townsfolk", person) or not g.town.met.has(person):
		return out
	lists_built += 1
	for kind: String in g.tuning.value("talk.list_order") as Array:
		var it := _list_item(person, kind)
		if not it.is_empty():
			out.append(it)
	return out


## One kind of item on someone's list now, or {}.
func _list_item(person: String, kind: String) -> Dictionary:
	var g := s()
	match kind:
		"favor_ask":
			var fid := ask_id(person)
			if fid != "":
				return {"kind": "favor_ask", "key": "ask:" + fid, "id": fid}
		"piece":
			# M0 fix 6: a mystery piece said as their "!" opening line.
			var op: Dictionary = g.weird.opener_for(person) if g.weird != null else {}
			if not op.is_empty():
				return {"kind": "piece", "key": "piece:" + str(op["id"]), "piece": str(op["id"]), "text": str(op["text"])}
		"thanks":
			if thanks_due.has(person):
				return {"kind": "thanks", "key": "thanks:%d" % _day(), "text": _t("te_thanks", {"name": _first(person)})}
		"reminder":
			for r: Dictionary in _reminders(person):
				if not told(person, str(r["key"])):
					return r
		"news":
			if g.talking.has_news(person, true):
				var line := g.talking.news_line(person, true, false)
				if line != "":
					return {"kind": "news", "key": "", "text": line}
		"chat":
			return {"kind": "chat", "key": ""}
	return {}


## The top item, or {} for someone not met. In a talk, from the list built
## when it began (once per talk, O4b b2).
func top_item(person: String) -> Dictionary:
	var in_talk := str(_talk.get("person", "")) == person and s().convo.person == person
	var l: Array = _talk["list"] if in_talk else talk_list(person)
	return l[0] if not l.is_empty() else {}


## A talk begins: their list is built, once, for the whole talk.
func begin_talk(person: String) -> void:
	_talk = {"person": person, "list": talk_list(person)}


## The talk is over: the next one builds a fresh list.
func end_talk() -> void:
	_talk = {}


# --- the one memory of what was said (O4b b2) -------------------------------------------------

## Now, as one number: the absolute minute.
func stamp() -> int:
	return _day() * _day_len() + s().clock.minute


func _day_len() -> int:
	return s().tuning.integer("town.day_minutes")


## When something was last said (its stamp), or -1.
func said_at(key: String) -> int:
	return int(said.get(key, -1))


func was_said(key: String) -> bool:
	return said.has(key)


func note_said(key: String) -> void:
	said[key] = stamp()


## The one line picker, with the one "don't repeat" rule: of the rows that
## fit, those not said within talk.line_rest_days come first (all of them
## when none is fresh); the best by `score`; then the one said longest ago;
## then by id, so a test can follow it. It notes nothing: whoever says the
## line notes it (note_said "line:<id>").
func pick_line(rows: Array, score: Callable = Callable()) -> Dictionary:
	if rows.is_empty():
		return {}
	var rest := s().tuning.integer("talk.line_rest_days")
	var fresh := rows.filter(func(r: Dictionary) -> bool:
		var at := said_at("line:" + str(r["id"]))
		return at < 0 or _day() - at / _day_len() >= rest)
	var pool: Array = fresh if not fresh.is_empty() else rows
	if score.is_valid():
		var best := -1
		for r: Dictionary in pool:
			best = maxi(best, int(score.call(r)))
		pool = pool.filter(func(r: Dictionary) -> bool: return int(score.call(r)) == best)
	pool = pool.duplicate()
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ha := said_at("line:" + str(a["id"]))
		var hb := said_at("line:" + str(b["id"]))
		return ha < hb if ha != hb else str(a["id"]) < str(b["id"]))
	return pool[0]


## A save from before O4b b2: its memory stores and friends' invitations
## come into the ledger. Days become stamps at the start of that day.
func _old_memory(d: Dictionary, old: Dictionary) -> void:
	var day := _day_len()
	for k: String in d.get("told_items", {}):
		said["item:" + k] = int(d["told_items"][k]) * day
	for p: String in d.get("knowledge", {}):
		for f: String in d["knowledge"][p]:
			said["know:%s:%s" % [p, f]] = int(d["knowledge"][p][f]["day"]) * day
	var town_old: Dictionary = old.get("town", {})
	for k: String in town_old.get("heard", {}):
		said["line:" + k] = int(town_old["heard"][k]) * day
	var talk_old: Dictionary = old.get("talking", {})
	for k: Variant in talk_old.get("heard", []):
		said["news:" + str(k)] = 0
	for k: String in talk_old.get("asked", {}):
		said["asked:" + k] = int(talk_old["asked"][k]) * day
	for k: String in talk_old.get("told", {}):
		said["told:" + k] = int(talk_old["told"][k]) * day
	var people_old: Dictionary = old.get("people", {})
	for inv: Dictionary in people_old.get("invites", []):
		if bool(inv.get("done", false)):
			continue
		plans.append({"id": "pl%d" % next_plan, "person": str(inv["person"]), "activity": INVITE + str(inv["kind"]), "place": "",
			"day": int(inv["day"]), "at": 0, "end": 0, "site": "", "state": "booked", "offer_day": -1})
		next_plan += 1


# --- friends' invitations (O4b b2: one invitation system, here) --------------------------------

## A friend's invitation is a plan "invite:<kind>" with no town place: it
## holds nobody anywhere in town and is never moved by the town's checks.
const INVITE := "invite:"


static func is_invite(pl: Dictionary) -> bool:
	return str(pl["activity"]).begins_with(INVITE)


## Friends' invitations still to take up, each a plan.
func invites() -> Array:
	return plans.filter(func(pl: Dictionary) -> bool: return is_invite(pl) and str(pl["state"]) == "booked")


## A friend asks the ranger along on a day: booked as a plan.
func book_invite(person: String, kind: String, day: int, at: int) -> Dictionary:
	return book(person, INVITE + kind, day, "", at)


static func invite_kind_of(pl: Dictionary) -> String:
	return str(pl["activity"]).substr(INVITE.length())


## The favor they'd ask now (first on their list whenever there is one), or
## "". No asks before the tuned hearts; "Not now" keeps one off for a week
## (Favors.ask_offer).
func ask_id(person: String) -> String:
	var g := s()
	if not g.town.met.has(person) or g.town.hearts(person) < g.tuning.integer("talk.favor_hearts"):
		return ""
	return g.favors.ask_offer(person)


## Whether their "!" is up: a favor ask is at the top of their list (it is
## first in the order, so whenever there is one).
func has_ask(person: String) -> bool:
	return ask_id(person) != ""


## Favor reminders: the note came down, another favor waiting, and the open
## favor itself (once for each step reached).
func _reminders(person: String) -> Array:
	var g := s()
	var out: Array = []
	var down := g.favors.note_down_line(person)
	if down != "":
		out.append({"kind": "reminder", "key": "down:" + down.md5_text(), "text": down})
	var again := _meet_reminder(person)
	if not again.is_empty():
		out.append(again)
	var fav := g.favors.open_favor_of(person)
	if fav != "" and again.is_empty():
		var done := 0
		for k: String in g.jobs.order:
			if str(g.jobs.known[k]["id"]) == fav:
				done = (g.jobs.known[k].get("steps_done", {}) as Dictionary).size()
		var note := _t("fvnote_" + fav) if g.content.has("text", "fvnote_" + fav) else ""
		out.append({"kind": "reminder", "key": "remind:%s:%d" % [fav, done],
			"text": _t("fv_remind", {"name": _first(person), "favor": str(g.jobs.def(fav)["name"]), "note": note}).strip_edges()})
	var more := g.favors.another_waiting(person)
	if more != "":
		out.append({"kind": "reminder", "key": "more:" + more.md5_text(), "text": more})
	return out


## Whether an item was already told to this person (nothing is told twice).
func told(person: String, key: String) -> bool:
	return key != "" and was_said("item:%s:%s" % [person, key])


## The item has been delivered: marked in the talk history.
func mark_told(person: String, item: Dictionary) -> void:
	var key := str(item.get("key", ""))
	if key != "":
		note_said("item:%s:%s" % [person, key])
	if str(item.get("kind", "")) == "piece":
		s().weird.opener_told(str(item["piece"]))
	# M0 fix 5 (T13): the favor note is cleared only once its line is told.
	if key.begins_with("down:"):
		s().favors.note_down_told(person)
	if item.has("book"):
		book_meet(str(item["book"]))
	match str(item.get("kind", "")):
		"thanks":
			thanks_due.erase(person)
		"news":
			s().talking.news_line(person, true)   # heard now, never told twice


# --- company favors (Town Talk Spec, stage 4) -----------------------------------------------
# Seven favors need the ranger's company. Their row in town_favors carries
# "meet": {place, at, day (a weekday, optional), site (park trips)}. Taking
# the favor books an appointment, a plan "favor:<id>"; at that time and
# place the favor step in the row starts the scene. A storm moves it with a
# note; a missed one is offered again as the favor reminder.

## The meeting a company favor sets, or {}.
func meet_of(fav: String) -> Dictionary:
	var c := s().content
	return (c.row("town_favors", fav).get("meet", {}) as Dictionary) if c.has("town_favors", fav) else {}


func is_company(fav: String) -> bool:
	return not meet_of(fav).is_empty()


## The booked appointment for a company favor, or {}.
func appointment(fav: String) -> Dictionary:
	for pl: Dictionary in plans:
		if str(pl["activity"]) == "favor:" + fav and str(pl["state"]) == "booked":
			return pl
	return {}


## The next day (from today, or from `from`) a company favor can meet: the
## right weekday, no festival, not already past today's time.
func next_meet_day(fav: String, from: int = -1) -> int:
	var g := s()
	var m := meet_of(fav)
	var d0 := _day() if from < 0 else from
	for d in range(d0, d0 + 15):
		# Today still counts until half an hour after its time: turning up
		# at 7:00 pm for a 7:00 pm favor starts it now, not tomorrow
		# (tracker #157).
		if d == _day() and g.clock.minute >= int(m.get("at", 0)) + g.tuning.integer("town_engine.plan_early"):
			continue
		if m.has("day") and Town.DAYS[posmod(d, 7)] != str(m["day"]):
			continue
		if _festival_on(d):
			continue
		return d
	return d0 + 1


## Books (or rebooks) a company favor's appointment. Returns the plan.
func book_meet(fav: String, from: int = -1) -> Dictionary:
	var old := appointment(fav)
	if not old.is_empty():
		drop(old)
	var m := meet_of(fav)
	var who := str(s().content.row("town_favors", fav)["from"])
	var pl := book(who, "favor:" + fav, next_meet_day(fav, from), str(m.get("place", "")), int(m.get("at", 600)), str(m.get("site", "")))
	pl["favor"] = fav
	return pl


## "Casa Luna, Sunday at 9:00 pm": where and when, for the card and the
## clipboard.
func meet_words(fav: String, pl: Dictionary = {}) -> String:
	var m := meet_of(fav)
	if m.is_empty():
		return ""
	var day := int(pl.get("day", next_meet_day(fav)))
	var place := _t("tt_meet_gate") if m.has("site") else (_t(str(m["where"])) if m.has("where") else _place_name(str(m["place"])))
	return _t("tt_meet_when", {"place": place, "day": day_name(day), "time": GameClock.time_of(int(m.get("at", 600)))})


## Whether the ranger is at a company favor's appointment now: its day,
## within its window, and (in town) at its place.
func meet_now(fav: String) -> bool:
	var g := s()
	var pl := appointment(fav)
	if pl.is_empty() or str(plan_at(g.clock.minute, str(pl["person"]), str(pl["place"])).get("id", "")) != str(pl["id"]):
		return false
	var place := str(pl["place"])
	if g.place.in_town_room():
		return g.place.town_room() == place
	if g.place.in_town() and g.town.places.has(place):
		return g.place.street_pos().distance_to(Vector2(g.town.places[place]) + Vector2(0.5, 0.5)) <= g.tuning.num("slow.setting_reach_tiles") + 2.0
	return false


## The company favor of theirs whose town meeting is here and now, or "".
## Asked of the meetings, not of their first open favor: someone can have
## two favors open (O4a a3, #200).
func meeting_now_with(person: String) -> String:
	for pl: Dictionary in plans:
		var fav := str(pl.get("favor", ""))
		if fav != "" and str(pl["person"]) == person and str(pl.get("site", "")) == "" and s().jobs.is_active(fav) and meet_now(fav):
			return fav
	return ""


## Each check: an appointment the storm shuts is moved to the next good day,
## with a note and a short pop-up line in their voice (no sign). One whose
## time has gone by is let go: the favor reminder offers a new time.
func check_meets() -> void:
	var g := s()
	for pl: Dictionary in plans.duplicate():
		if not str(pl["activity"]).begins_with("favor:") or str(pl["state"]) != "booked":
			continue
		var fav := str(pl["activity"]).substr(6)
		var trip := str(pl.get("site", "")) != ""
		if int(pl["day"]) < _day() or (not trip and int(pl["day"]) == _day() and g.clock.minute >= int(pl["end"])):
			drop(pl)
			continue
		if int(pl["day"]) == _day() and g.current_weather() in ["storm", "blizzard"]:
			var p := str(pl["person"])
			var nd := next_meet_day(fav, _day() + 1)
			pl["day"] = nd
			g.town.changed()
			var line := _t("tt_meet_moved", {"name": _first(p), "day": day_name(nd)})
			g.tell(line)
			g.people._post(line, "te_note_sign")


## A company favor of theirs with no booked time: the reminder that offers
## one (booked when it's told).
func _meet_reminder(person: String) -> Dictionary:
	var g := s()
	var fav := g.favors.open_favor_of(person)
	if fav == "" or not is_company(fav) or not appointment(fav).is_empty() or not _meet_step_open(fav):
		return {}
	var day := next_meet_day(fav)
	var m := meet_of(fav)
	# Here at its time already: no "we missed each other", just begin.
	var at := int(m.get("at", 0))
	var now := day == _day() and not m.has("site") and _held_at(g.clock.minute, at, at + g.tuning.integer("town_engine.plan_minutes")) \
			and (not g.place.in_town_room() or g.place.town_room() == str(m.get("place", "")))
	return {"kind": "reminder", "key": "meet:%s:%d" % [fav, day], "book": fav,
		"text": _t("tt_meet_now" if now else "tt_meet_again", {"name": _first(person), "when": meet_words(fav, {"day": day})})}


## Whether the company favor's spend or trip step is the one still to do.
func _meet_step_open(fav: String) -> bool:
	var g := s()
	if not g.jobs.known.has(fav):
		return false
	var steps: Array = g.jobs.def(fav)["steps"]
	for i in steps.size():
		if str(steps[i]["kind"]) in ["spend", "trip"]:
			return not bool(g.jobs.check(fav, i)["done"])
	return false


# --- saving --------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"plans": plans.duplicate(true), "next_plan": next_plan, "events": events.duplicate(true),
		"said": said.duplicate(), "guard": guard_log.duplicate(true), "thanks_due": thanks_due.keys()}


## Loads; `legacy_plans` are Slow Time's plans from a save made before the
## ledger (Town Engine save repair, stage 4). `old` is the rest of the save,
## for a save from before O4b b2: the memory stores (town.heard, talking.heard,
## ledger.told_items) and the friends' invitations (people.invites) move in.
func from_dict(d: Dictionary, legacy_plans: Array = [], old: Dictionary = {}) -> void:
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
	events = (d.get("events", {}) as Dictionary).duplicate(true)
	said = {}
	for k: String in d.get("said", {}):
		said[k] = int(d["said"][k])
	if not d.has("said"):
		_old_memory(d, old)
	guard_log = (d.get("guard", []) as Array).duplicate(true)
	thanks_due = {}
	for p: Variant in d.get("thanks_due", []):
		thanks_due[str(p)] = true
	_last_check = -1
	_repair_pending = not d.has("events")


func new_game() -> void:
	from_dict({"plans": [], "events": {}})


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## A favor of this person's was finished away from them: thanks are due.
func owe_thanks(person: String) -> void:
	thanks_due[person] = true


## A wave holds this person until that minute.
func wait_until(person: String, minute: int) -> void:
	waits[person] = minute
