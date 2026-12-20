class_name SlowTime
extends RefCounted
## Talking and Favors spec, stage 4: slow time. Quick asks get quick
## answers; time, place and friendship get the real story.
##   Spend time with: a longer talk in beats. They say something, the
##     ranger listens, asks more, shares or lightens it; each person warms
##     to some more than others, and a good talk goes a step deeper. Their
##     best setting, a day off and the first snow go deeper still. Once a
##     person a day.
##   Invitations (from 2 hearts): an activity, a place and a day; kept, it
##     plays as Spend time there with a bit extra; missed, they understand.
##   Park trips (from 6 hearts): a friend walks with the ranger on trail to
##     an open site, and the talk there goes a step deeper. Pip goes no
##     further than the forest edge and is home before dusk.
##   Postcards: each site and festival gives one; sent through Dot, it
##     arrives next morning and is pinned where they live or work.
##   The Humdrum Hour: Wren's radio show, Fridays 19:00 to 20:00, on any
##     radio, the camp radio included; call in from the tower to tell the
##     whole town at once.

const RESPONSES := ["listen", "ask", "share", "lighten"]

var _s: WeakRef
var spent: Dictionary = {}        # person -> day of their last Spend time
var scene: Dictionary = {}        # a talk under way: {person, kind, beat, depth, good, place, extra}
## Plans live in the town ledger now (Town Engine Spec); this reads them.
var plans: Array:
	get:
		return s().ledger.plans
var missed: Dictionary = {}       # person -> true: a plan they'll mention kindly
var trip: Dictionary = {}         # a park trip under way: {person, site, crumbs, day}
var outgoing: Array = []          # postcards posted, arriving tomorrow: [{person, card, day}]
var pinned: Dictionary = {}       # person -> [postcard ids], oldest first, at most 8
var in_drawer: Dictionary = {}    # person -> how many went in the drawer
var cards_sent: int = 0
var hour_heard: int = -1          # the week the ranger last heard the Hour
var hour_called: int = -1         # the week the ranger last called in
var said_missed_hour: int = -1    # the week Wren last mentioned a missed Hour
var thanked: Dictionary = {}      # "person:card" -> true: they mentioned the card
var rng := RandomNumberGenerator.new()


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref() as GameSession


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


func _first(p: String) -> String:
	return s().shops.first_name(p)


func _day() -> int:
	return s().clock.absolute_day()


func _row(p: String) -> Dictionary:
	var g := s()
	return g.content.row("spend_time", p) if g.content.has("spend_time", p) else {}


func _fill(text: String) -> String:
	return s().content.fill(text.replace("{ranger}", s().meet._call(_cur_person())))


func _cur_person() -> String:
	return str(scene.get("person", "")) if not scene.is_empty() else ""


# --- Spend time with ------------------------------------------------------------------

## Asked "Got a minute?": they're free now, or name a time and place.
## Returns a line when it doesn't start now, else "" and the talk begins.
func ask_time(person: String) -> String:
	var g := s()
	if int(spent.get(person, -1)) == _day():
		return _t("st_already", {"name": _first(person)})
	if busy(person) and not g.wellbeing.is_day_off():
		book_later(person)
		return later_line(person)
	start(person, "spend")
	return ""


## Busy: they name a time and place, in their own voice (Dialog Rework:
## the ranger says "See you then" before it goes on the calendar).
func later_line(person: String) -> String:
	return _fill_for(person, str(_row(person).get("later", _t("st_later_any"))))


## "See you then": the later talk goes on the calendar.
func book_later(person: String) -> void:
	var g := s()
	g.ledger.book(person, "later", _day(), str(_row(person).get("place", "")), g.clock.minute)


func _fill_for(person: String, text: String) -> String:
	return s().content.fill(text.replace("{ranger}", s().meet._call(person)))


## Whether someone is working and can't stop: behind their own counter.
func busy(person: String) -> bool:
	return str(s().town.answer(person)["activity"]) == "work"


## Whether the ranger and this person are at their best setting now.
func at_best(person: String) -> bool:
	var g := s()
	var r := _row(person)
	if r.is_empty():
		return false
	var place := str(r.get("place", ""))
	var m := g.clock.minute
	if m < int(r.get("after", 0)) or m >= int(r.get("before", 1440)):
		return false
	if place == "walking":
		return not g.is_indoors() or g.in_town
	if place.begins_with("site:"):
		return not trip.is_empty()
	if g.in_town_room():
		return g.town_inside == place
	if g.in_town and g.town.places.has(place):
		return g.town_pos.distance_to(Vector2(g.town.places[place]) + Vector2(0.5, 0.5)) <= g.tuning.num("slow.setting_reach_tiles")
	return false


## Starts a talk: how deep it begins from hearts, the setting and the day.
func start(person: String, kind: String, extra: Dictionary = {}) -> void:
	var g := s()
	var h := g.town.hearts(person)
	var depth := 1 + (1 if h >= 3 else 0) + (1 if h >= 6 else 0)
	if at_best(person):
		depth += 1
	if g.wellbeing.is_day_off() or g.town.first_snow_today():
		depth += 1
	if kind == "trip":
		depth += 1
	scene = {"person": person, "kind": kind, "beat": 0, "depth": mini(depth, 4), "good": 0, "extra": extra}


## The talk's current beat, for the game to show: {title, options}, or {}.
func beat() -> Dictionary:
	if scene.is_empty():
		return {}
	var p := _cur_person()
	var r := _row(p)
	var line := ""
	if int(scene["beat"]) == 0:
		var openers: Array = r.get("openers", [])
		line = _fill(str(openers[mini(int(scene["depth"]), openers.size()) - 1])) if not openers.is_empty() else ""
	else:
		line = str(scene.get("last", ""))
	var opts := []
	for resp: String in RESPONSES:
		opts.append({"id": resp, "label": _t("st_resp_" + resp)})
	return {"title": _t("st_scene_head", {"name": _first(p)}), "line": line, "options": opts}


## A response chosen. Returns the closing text once the talk is over, or ""
## while it goes on.
func respond(resp: String) -> String:
	var g := s()
	if scene.is_empty():
		return ""
	var p := _cur_person()
	var r := _row(p)
	var likes: Array = r.get("likes", [])
	var reacts: Dictionary = r.get("reacts", {})
	if likes.has(resp):
		scene["good"] = int(scene["good"]) + 1
	scene["last"] = _fill(str(reacts.get(resp, _t("st_react_any"))))
	scene["beat"] = int(scene["beat"]) + 1
	if int(scene["beat"]) < g.tuning.integer("slow.beats"):
		return ""
	return finish()


## The talk ends with something: deeper talks give more.
func finish() -> String:
	var g := s()
	var p := _cur_person()
	var kind := str(scene["kind"])
	var depth := int(scene["depth"])
	if int(scene["good"]) >= 1:
		depth = mini(depth + 1, 4)
	var r := _row(p)
	var endings: Array = r.get("endings", [])
	var parts := PackedStringArray([str(scene.get("last", ""))])
	# The weird (stage 5): a strange side hinted at, then shown, at the
	# deepest talks. Otherwise the depth's own ending.
	var odd := g.weird.strange_side(p, depth) if g.weird != null else ""
	if odd != "":
		parts.append(odd)
	elif not endings.is_empty():
		parts.append(_fill(str(endings[depth - 1])))
	var piece := g.weird.spend_piece(p, depth) if g.weird != null else ""
	if piece != "":
		parts.append(piece)
	if depth == 1 and r.has("topic"):
		g.talking.add_topic(str(r["topic"]))
	# What it's worth.
	var extra: Dictionary = scene.get("extra", {})
	# Town Talk Spec: no friendship here. A company favor's scene gives it
	# only through the favor's reward.
	g.town.met[p] = true
	g.town.talked_day[p] = _day()
	g.wellbeing.on_contact(p)
	g.wellbeing.on_talk(p)
	g.pastimes.moment("talk", {"friend": _first(p)})
	spent[p] = _day()
	# A shared meal is a proper meal.
	if bool(extra.get("meal", false)) and g.content.has("foods", str(extra.get("food", ""))):
		g.backpack.add(str(extra["food"]), 1)
		g.hands.eat(str(extra["food"]))
	g.jobs.event("spend", {"person": p, "kind": kind, "place": str(extra.get("place", ""))})
	g.pass_minutes(g.tuning.integer("slow.minutes_" + ("trip" if kind == "trip" else "spend")))
	scene = {}
	if kind == "trip":
		trip = {}
		parts.append(_t("st_trip_home", {"name": _first(p)}))
	return "\n\n".join(parts)


func skip() -> String:
	if scene.is_empty():
		return ""
	scene["beat"] = s().tuning.integer("slow.beats")
	return finish()


# --- invitations ----------------------------------------------------------------------

## The activities this person can be invited to now: [{id, label}].
func invite_options(person: String) -> Array:
	var g := s()
	var out := []
	var h := g.town.hearts(person)
	for a: Dictionary in g.content.rows("invitations"):
		if h < int(a.get("hearts", g.tuning.integer("slow.invite_hearts"))):
			continue
		if str(a["id"]) == "park_trip":
			for site: String in trip_sites(person):
				out.append({"id": "park_trip:" + site, "label": _t("inv_trip_to", {"site": _site_name(site)})})
			continue
		out.append({"id": str(a["id"]), "label": _t(str(a["name"]))})
	return out


## The open sites a friend would walk to: on their list and joined by trail.
## Pip: only the forest edge.
func trip_sites(person: String) -> Array:
	var g := s()
	var out := []
	for site: String in _row(person).get("trips", []):
		if site == "forest_edge" or g.sites.sites_open.has(site):
			out.append(site)
	return out


func _site_name(site: String) -> String:
	return _t("inv_forest_edge") if site == "forest_edge" else s().park.place_name(site)


## An invitation for a day: they say yes, or suggest a better one.
func invite(person: String, activity: String, day_offset: int) -> String:
	var g := s()
	var site := ""
	if activity.begins_with("park_trip:"):
		site = activity.substr(10)
		activity = "park_trip"
	var a := g.content.row("invitations", activity)
	var day := _day() + day_offset
	var suggested := false
	# Town Engine: only a day the plan can happen; otherwise they suggest
	# the next one that works, in their own voice.
	var why := g.ledger.why_not(person, activity, day)
	if why == "taken":
		return _t("inv_already", {"name": _first(person)})
	var why_key := ""
	if why != "":
		var nd := g.ledger.next_good_day(person, activity, day + 1)
		if nd < 0:
			return _fill(_t("te_no_day", {"name": _first(person)}))
		day = nd
		suggested = true
		why_key = "te_suggest_" + why
	g.ledger.book(person, activity, day, str(a.get("place", "")), int(a.get("at", 1080)), site)
	var when := g.content.text("day_" + Town.DAYS[posmod(day, 7)])
	if suggested:
		return _fill(_t(why_key if g.content.has("text", why_key) else "inv_suggest", {"name": _first(person), "day": when}))
	return _fill(_t("inv_yes", {"name": _first(person), "what": _t(str(a["name"])).to_lower(), "day": when, "time": GameClock.time_of(int(a.get("at", 1080)))}))


## Each morning: yesterday's missed plans are let go kindly; today's are
## mentioned.
func morning() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	for pl: Dictionary in plans.duplicate():
		if int(pl["day"]) < _day():
			g.ledger.drop(pl)
			if str(pl["activity"]) != "later" and not str(pl["activity"]).begins_with("favor:") and str(pl["state"]) == "booked":
				missed[str(pl["person"])] = true
	g.ledger.learn_events()
	g.ledger.recheck(true)
	g.ledger.check_meets()
	for pl: Dictionary in plans:
		if int(pl["day"]) == _day() and str(pl["activity"]) != "later" and not str(pl["activity"]).begins_with("favor:") and str(pl["state"]) == "booked":
			var a := g.content.row("invitations", str(pl["activity"]))
			out.append(_t("inv_reminder", {"name": _first(str(pl["person"])), "what": _t(str(a["name"])).to_lower(), "time": GameClock.time_of(int(a.get("at", 1080)))}))
	# Postcards posted yesterday arrive.
	for c: Dictionary in outgoing.duplicate():
		if int(c["day"]) < _day():
			outgoing.erase(c)
			_deliver(str(c["person"]), str(c["card"]))
	return out


## A missed plan, mentioned once with understanding.
func missed_line(person: String) -> String:
	if not missed.has(person):
		return ""
	missed.erase(person)
	var r := _row(person)
	return _fill(str(r.get("missed", _t("inv_missed_any"))))


## A plan for here and now: the ranger is at its place within its hours.
## Returns the plan, or {}.
func plan_here(person: String) -> Dictionary:
	var g := s()
	for pl: Dictionary in plans:
		if str(pl["person"]) != person or int(pl["day"]) != _day() or str(pl["state"]) != "booked":
			continue
		if str(pl["activity"]) == "later":
			if at_best(person) or not busy(person):
				return pl
			continue
		if str(pl["activity"]) == "park_trip":
			continue
		var a := g.content.row("invitations", str(pl["activity"]))
		var m := g.clock.minute
		if m >= int(a.get("at", 0)) - g.tuning.integer("slow.plan_early") and m <= int(a.get("at", 0)) + g.tuning.integer("slow.plan_late"):
			return pl
	return {}


## Keeps a plan: plays it as Spend time there, with its extra.
func keep(pl: Dictionary) -> void:
	var g := s()
	g.ledger.drop(pl)
	var a := g.content.row("invitations", str(pl["activity"])) if str(pl["activity"]) != "later" else {}
	var extra := {"place": str(pl.get("place", "")), "meal": bool(a.get("meal", false)), "food": str(a.get("food", ""))}
	start(str(pl["person"]), "invite" if not a.is_empty() else "spend", extra)
	if not a.is_empty():
		scene["depth"] = mini(int(scene["depth"]) + 1, 4)


# --- park trips ----------------------------------------------------------------------------

## A park trip starts when the ranger goes into the park on its day.
func on_enter_park() -> String:
	var g := s()
	if not trip.is_empty():
		return ""
	for pl: Dictionary in plans:
		var company := str(pl["activity"]).begins_with("favor:") and str(pl.get("site", "")) != ""
		if (str(pl["activity"]) == "park_trip" or company) and int(pl["day"]) == _day() and str(pl["state"]) == "booked":
			var p := str(pl["person"])
			if p == "pip" and g.clock.minute >= g.tuning.integer("slow.pip_home_by") - 60:
				continue
			g.ledger.drop(pl)
			trip = {"person": p, "site": str(pl["site"]), "crumbs": [], "day": _day()}
			return _t("trip_start", {"name": _first(p), "site": _site_name(str(pl["site"]))})
	return ""


## Each moment in the park on a trip: the friend follows along the trail,
## comments, and the talk starts at the site. Weather or dusk ends it.
func update_trip() -> String:
	var g := s()
	if trip.is_empty() or g.in_town or g.is_indoors():
		return ""
	var p := str(trip["person"])
	var crumbs: Array = trip["crumbs"]
	var here := g.outdoor_pos
	# Trail only: the friend keeps to the trail and waits where it ends.
	if g.on_trail() and (crumbs.is_empty() or (crumbs[-1] as Vector2).distance_to(here) > 0.6):
		crumbs.append(here)
		while crumbs.size() > 40:
			crumbs.pop_front()
	if g.current_weather() in ["storm", "blizzard"] or (p == "pip" and g.clock.minute >= g.tuning.integer("slow.pip_home_by")):
		trip = {}
		return _t("trip_weather" if p != "pip" else "trip_pip_home", {"name": _first(p)})
	if not scene.is_empty():
		return ""
	var at := target_pos()
	if at != Vector2.INF and here.distance_to(at) <= g.tuning.num("slow.trip_arrive_tiles"):
		start(p, "trip", {"place": "site:" + str(trip["site"])})
		return "TRIP_SCENE"
	return ""


## Where the trip is going.
func target_pos() -> Vector2:
	var g := s()
	var site := str(trip.get("site", ""))
	if site == "forest_edge":
		var pts := g.world.route("fork")
		return pts[pts.size() - 1] if pts.size() > 0 else Vector2.INF
	if not g.content.has("sites", site):
		return Vector2.INF
	return g.world.landmark_pos(str(g.content.row("sites", site)["landmark"]))


## Where the friend walks: a few steps behind on the trail.
func friend_pos() -> Vector2:
	if trip.is_empty():
		return Vector2.INF
	var crumbs: Array = trip["crumbs"]
	if crumbs.is_empty():
		return Vector2.INF
	return crumbs[maxi(0, crumbs.size() - 4)]


# --- postcards -----------------------------------------------------------------------------

## The postcard a site or festival gives, into the pack (or the chest).
func give_card(id: String) -> void:
	var g := s()
	var card := "pc_" + id
	if not g.content.has("items", card):
		return
	if g.backpack.add(card, 1) > 0:
		(g.structures.chests["ranger_station"] as Inventory).add(card, 1)
	g.message.emit(_t("pc_got", {"card": g.content.item_name(card)}))


## Postcards in the pack, for sending.
func cards_held() -> Array:
	var g := s()
	var out := []
	var seen := {}
	for i in g.backpack.size():
		var it := g.backpack.item_at(i)
		if it.begins_with("pc_") and not seen.has(it):
			seen[it] = true
			out.append({"id": it, "label": g.content.item_name(it)})
	return out


## Posts a card through Dot: it arrives tomorrow morning.
func post(card: String, person: String) -> String:
	var g := s()
	if not g.backpack.remove(card, 1):
		return ""
	outgoing.append({"person": person, "card": card, "day": _day()})
	cards_sent += 1
	return _t("pc_posted", {"name": _first(person)})


## A card arrives: pinned up where they live or work, worth a liked gift,
## or a loved one if it's a place they love.
func _deliver(person: String, card: String) -> void:
	var g := s()
	var list: Array = pinned.get(person, [])
	list.append(card)
	while list.size() > g.tuning.integer("slow.cards_pinned"):
		list.pop_front()
		in_drawer[person] = int(in_drawer.get(person, 0)) + 1
	pinned[person] = list
	var loved := (_row(person).get("trips", []) as Array).has(card.substr(3))
	g.town.add_points(person, g.tuning.integer("slow.card_loved" if loved else "slow.card_liked"))
	g.talking.on_event("postcard:" + person, {"card": card})


## Their own word about a card on their wall, said once.
func card_line(person: String) -> String:
	var g := s()
	for card: String in pinned.get(person, []):
		if thanked.has(person + ":" + card):
			continue
		thanked[person + ":" + card] = true
		var r := _row(person)
		return _fill(str(r.get("card", _t("pc_thanks_any"))).replace("{card}", g.content.item_name(card).to_lower()))
	return ""


## The cards pinned in a room: those of whoever lives or works there.
func cards_in(place: String) -> Array:
	var g := s()
	var out := []
	for p: String in pinned:
		var r := g.content.row("townsfolk", p)
		var works := false
		for tp: Dictionary in g.content.rows("town_places"):
			if str(tp["id"]) == place and str(tp.get("keeper", "")) == p:
				works = true
		if str(r.get("home", "")) == place or works:
			out.append_array(pinned[p])
	return out


# --- the Humdrum Hour ------------------------------------------------------------------------

func week() -> int:
	return _day() / 7


## Whether the Hour is on now: Fridays 19:00 to 20:00.
func hour_on() -> bool:
	var g := s()
	return g.clock.weekday() == g.tuning.integer("slow.hour_weekday") and g.clock.minute >= g.tuning.integer("slow.hour_from") and g.clock.minute < g.tuning.integer("slow.hour_to")


## The show as heard: Wren's opening, the week's news, the ranger's deeds,
## the weather as Marge sees it, a call-in, a song, and Wren's sign-off.
func hour_lines() -> PackedStringArray:
	var g := s()
	hour_heard = week()
	rng.seed = hash([g.seed_value, week(), "hour"])
	var out := PackedStringArray([_t("hh_open")])
	var news := 0
	for n: Dictionary in g.talking.news:
		if _day() - int(n["day"]) > 7 or news >= 2:
			continue
		var line := g.talking.hour_news(n)
		if line != "":
			out.append(line)
			news += 1
	if news == 0:
		out.append(_t("hh_no_news"))
	var weather := g.weather.tomorrow[0] if not g.weather.tomorrow.is_empty() else "clear"
	out.append(_t("hh_weather", {"line": _t("hh_marge_" + weather) if g.content.has("text", "hh_marge_" + weather) else _t("hh_marge_any")}))
	var calls := g.content.rows("humdrum_hour").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "call")
	if not calls.is_empty():
		out.append(str(calls[rng.randi() % calls.size()]["text"]))
	var odd := g.weird.odd_call(week()) if g.weird != null else ""
	if odd != "":
		out.append(odd)
	out.append(_t("hh_song"))
	out.append(_t("hh_signoff"))
	return out


## Calling in from the tower: the whole town hears the story at once.
func call_in(story: String) -> String:
	var g := s()
	hour_called = week()
	g.talking.on_event("callin:" + story, {"story": story}, true)
	for p: String in g.town.met:
		g.talking.told[story + ":" + p] = _day()
	return _t("hh_called_in", {"story": _t(str(g.content.row("stories", story)["name"])).to_lower()})


## Saturday: Wren mentions the best bits of a missed Hour.
func missed_hour_line(person: String) -> String:
	var g := s()
	if person != "wren" or g.clock.weekday() != g.tuning.integer("slow.hour_weekday") + 1:
		return ""
	if hour_heard == week() or said_missed_hour == week():
		return ""
	said_missed_hour = week()
	return _t("hh_wren_missed")


# --- saving ------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var t := trip.duplicate(true)
	if t.has("crumbs"):
		t["crumbs"] = []
	return {"spent": spent.duplicate(), "missed": missed.keys(), "trip": t, "outgoing": outgoing.duplicate(true),
		"pinned": pinned.duplicate(true), "in_drawer": in_drawer.duplicate(), "cards_sent": cards_sent, "hour_heard": hour_heard,
		"hour_called": hour_called, "said_missed_hour": said_missed_hour, "thanked": thanked.keys()}


func from_dict(d: Dictionary) -> void:
	spent = {}
	for k: String in d.get("spent", {}):
		spent[k] = int(d["spent"][k])
	missed = {}
	for k: Variant in d.get("missed", []):
		missed[str(k)] = true
	trip = (d.get("trip", {}) as Dictionary).duplicate(true)
	if not trip.is_empty():
		trip["crumbs"] = []
		trip["day"] = int(trip.get("day", -1))
	outgoing = (d.get("outgoing", []) as Array).duplicate(true)
	for c: Dictionary in outgoing:
		c["day"] = int(c["day"])
	pinned = (d.get("pinned", {}) as Dictionary).duplicate(true)
	in_drawer = {}
	for k: String in d.get("in_drawer", {}):
		in_drawer[k] = int(d["in_drawer"][k])
	cards_sent = int(d.get("cards_sent", 0))
	hour_heard = int(d.get("hour_heard", -1))
	hour_called = int(d.get("hour_called", -1))
	said_missed_hour = int(d.get("said_missed_hour", -1))
	thanked = {}
	for k: Variant in d.get("thanked", []):
		thanked[str(k)] = true
	scene = {}


func new_game() -> void:
	from_dict({})
