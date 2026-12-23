class_name Talking
extends RefCounted
## Talking and Favors spec, stage 3: talking, as much of it as Town Talk
## keeps (O4a a1, D9: the six-choice menu, Ask about's lists and Tell about
## are retired). Everything is in the person's own voice.
##   Topics: places, people, odd things and things mentioned, collected in
##     the notebook as the ranger plays.
##   A favor's talk step is asked in the talk row, and the step ticks.
##   Stories: what the ranger has done, told on the Humdrum Hour.
##   Its parts have files of their own (M2 four townsfolk t4) and are saved
##     in its block: town_news (rumors, the grapevine, the Gazette), visitors
##     (the park visitors), welcome (the wave and first meetings) and hour
##     (the Humdrum Hour).

const FLAG := "talk:"   # the town talk's flags in Facts (O4c c3)
var _s: WeakRef
var town_news: TownNews            # rumors on the map, the grapevine, the Gazette
var visitors: VisitorTalk          # park visitors: waves and questions
var welcome: Welcome               # the wave, the mayor's welcome, first meetings
var hour: HumdrumHour              # Wren's radio show
var topics: Dictionary = {}        # topic id -> day it joined the notebook
var stories: Dictionary = {}       # story id -> day earned
var first_snow: Dictionary = {}    # year -> the day of that winter's first snow


func _init(session: GameSession) -> void:
	_s = weakref(session)
	town_news = TownNews.new(session)
	visitors = VisitorTalk.new(session)
	welcome = Welcome.new(session)
	hour = HumdrumHour.new(session)


func s() -> GameSession:
	return _s.get_ref() as GameSession


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


func _first(p: String) -> String:
	return s().shops.first_name(p)


func _day() -> int:
	return s().clock.absolute_day()


func _fill(text: String) -> String:
	# 0.10.35: "Books are restless in {season}" came out raw.
	if text.contains("{season}"):
		text = text.replace("{season}", s().clock.season_name())
	return s().content.fill(text)


# --- topics ----------------------------------------------------------------------------

## Adds every topic whose condition now holds. Says so, a toast each.
func update_topics() -> void:
	var g := s()
	for r: Dictionary in g.content.rows("topics"):
		var id := str(r["id"])
		if topics.has(id) or str(r.get("cond", "")) == "" or str(r["cond"]) == "given":
			continue
		if s().conditions.test(str(r["cond"])):
			add_topic(id)


func add_topic(id: String) -> void:
	var g := s()
	if topics.has(id) or not g.content.has("topics", id):
		return
	topics[id] = _day()
	g.tell(_t("topic_new", {"name": topic_name(id)}))


func topic_name(id: String) -> String:
	return _t(str(s().content.row("topics", id)["name"]))


## The condition heads talk owns (D3: read by session.conditions).
func register_conditions(c: Conditions) -> void:
	c.register("talk", "talking", func(a: String) -> bool: return has_flag(a))
	c.register("topic", "talking", func(a: String) -> bool: return topics.has(a))
	# A topic only ever given by someone, never by itself.
	c.register("given", "talking", func(_a: String) -> bool: return false)


## The topics in the notebook, by kind, in the order they joined.
func known_topics(kind: String = "") -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in s().content.rows("topics"):
		var id := str(r["id"])
		if topics.has(id) and (kind == "" or str(r["kind"]) == kind):
			out.append(id)
	return out


# --- asking ----------------------------------------------------------------------------

## A favor's questions for this person, for the talk menu itself:
## "Ask about the missing weathervane".
func favor_menu_lines(person: String) -> Array:
	var out := []
	var seen := {}
	for e: Dictionary in _favor_asks(person):
		var tp := str(e["topic"])
		if seen.has(tp):
			continue
		seen[tp] = true
		out.append({"id": "fask:" + tp, "label": _t("talk_favor_ask", {"name": topic_name(tp)}), "favor": true})
	return out


## Favor talk steps waiting on this person: [{key, i, topic}].
func _favor_asks(person: String) -> Array:
	var g := s()
	var out := []
	for k: String in g.jobs.order:
		if not g.jobs.is_active(k) or str(g.jobs.def(k)["type"]) != "townsfolk":
			continue
		var steps: Array = g.jobs.def(k)["steps"]
		for i in steps.size():
			var stp: Dictionary = steps[i]
			if str(stp["kind"]) != "talk_to" or str(stp.get("person", "")) != person or not stp.has("topic"):
				continue
			if bool(g.jobs.check(k, i)["done"]) or (not g.jobs._earlier_done(k, i) and not g.jobs._any_order_ok(g.jobs.def(k), i)):
				continue
			out.append({"key": k, "i": i, "topic": str(stp["topic"])})
	return out


func _favor_exchange(key: String, i: int, person: String) -> Dictionary:
	var g := s()
	var id := str(g.jobs.known[key]["id"])
	for r: Dictionary in g.content.rows("topic_answers"):
		if str(r.get("favor", "")) == id and int(r.get("step", -1)) == i and str(r["person"]) == person:
			return r
	return {"text": _t("ta_favor_any", {"name": _first(person)})}


## A favor's talk step (Town Talk: a favor's own exchange in the talk row,
## O4a a2, T2): the person's line, the step ticks, and what the exchange
## gives (a topic, a rumor circle, a mystery piece). Nothing else: it is not
## an Ask about. "" when no step of theirs waits on this topic.
func favor_talk(person: String, topic: String) -> String:
	var g := s()
	for e: Dictionary in _favor_asks(person):
		if str(e["topic"]) != topic:
			continue
		var key := str(e["key"])
		var ex := _favor_exchange(key, int(e["i"]), person)
		g.weird.on_favor_talk(person, topic)
		g.jobs.event("talk", {"person": person, "topic": topic})
		g.ledger.note_said("asked:%s:%s" % [person, topic])
		_gives(person, topic, ex)
		# Dialog Rework: no counts in the talk box; the step ticks as a note.
		g.tell(_t("ask_step_ticked", {"favor": str(g.jobs.def(key)["name"]), "n": g.jobs.steps_done_count(key), "of": (g.jobs.def(key)["steps"] as Array).size()}))
		return _fill(str(ex.get("text", ""))) + ("\n\n" + _fill(str(ex["next"])) if str(ex.get("next", "")) != "" else "")
	return ""


## What an answer hands on: a new topic, a rumor circle on the map.
func _gives(person: String, topic: String, r: Dictionary) -> void:
	var g := s()
	if r.has("topic_gives"):
		add_topic(str(r["topic_gives"]))
	var lm := str(g.content.row("topics", topic).get("landmark", "")) if g.content.has("topics", topic) else ""
	if lm != "" and bool(r.get("rumor", true)) and not g.map.is_landmark_mapped(lm):
		town_news.add_circle(topic, person)


# --- stories and the morning --------------------------------------------------------------------------

## Earns every story whose condition holds now.
func update_stories() -> void:
	for r: Dictionary in s().content.rows("stories"):
		var id := str(r["id"])
		if not stories.has(id) and s().conditions.test(str(r["cond"])):
			stories[id] = _day()


## Each morning: the first snow, what the ranger has done that people talk
## about, and the paper.
func morning() -> void:
	var g := s()
	# The first snow of the winter, for the town's mood.
	if g.clock.season_name() == "winter" and g.current_weather() == "snow" and not first_snow.has(str(g.clock.year)):
		first_snow[str(g.clock.year)] = _day()
	for p: String in g.town.met:
		if g.town.hearts(p) >= g.tuning.integer("people.friend_hearts"):
			set_flag("friend")
	if not g.pastimes.finished_books.is_empty():
		set_flag("book")
	update_topics()
	update_stories()
	town_news.print_gazette()


# --- saving --------------------------------------------------------------------------------

## One block for the talk and its parts, each filling in its own.
func to_dict() -> Dictionary:
	var d := {"topics": topics.duplicate(), "stories": stories.duplicate(), "first_snow": first_snow.duplicate(),
		"meet": welcome.to_dict(), "slow": slow_to_dict()}
	d.merge(town_news.to_dict())
	d.merge(visitors.to_dict())
	return d


func from_dict(d: Dictionary) -> void:
	for f in ["topics", "stories", "first_snow"]:
		var m := {}
		for k: String in d[f]:
			m[k] = int(d[f][k])
		set(f, m)
	town_news.from_dict(d)
	visitors.from_dict(d)
	welcome.from_dict(d["meet"])
	slow_from_dict(d["slow"])


func new_game() -> void:
	topics = {}
	stories = {}
	first_snow = {}
	for part: RefCounted in [town_news, visitors, welcome]:
		part.call("new_game")
	_new_slow_time()


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## Something the ranger did that makes a story, kept as a fact (O4c c3).
func set_flag(key: String) -> void:
	s().facts.put(FLAG + key, true)


func has_flag(key: String) -> bool:
	return s().facts.has(FLAG + key)


var ui_busy: bool = false          # set by the game each frame: a menu, talk or card is open


# --- signs, and people coming to you -----------------------------------------------

## The one sign (Town Talk Spec): "need" ("!") when a favor ask is at the
## top of their list, else "". Worked out from the list every time.
func sign_of(p: String) -> String:
	var g := s()
	if g.ledger == null or not g.town.met.has(p):
		return ""
	# M0 fix 6: "!" too for a mystery piece as their opening line.
	return "need" if g.ledger.has_ask(p) or (g.weird != null and not g.weird.opener_for(p).is_empty()) else ""


## Why the sign is up: "favor_ask", or "".
func sign_reason(p: String) -> String:
	if sign_of(p) != "need":
		return ""
	return "favor_ask" if s().ledger.has_ask(p) else "piece"


## What this person calls the ranger now.
func _call(p: String) -> String:
	var g := s()
	return g.ranger_name if g.ranger_name != "" and uses_first_name(p) else "Ranger"


## Close friends always use the first name; before that, what the ranger
## chose at the introduction. Nothing chosen: as Phase 7 had it.
func uses_first_name(p: String) -> bool:
	var g := s()
	if g.town.hearts(p) >= g.tuning.integer("meet.close_friend_hearts") or g.life.dating.has(p):
		return true
	if welcome.call_name.has(p):
		return str(welcome.call_name[p]) == "first"
	return g.people.uses_first_name(p)


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## The game says each frame whether a menu, talk or card is open.
func set_ui_busy(busy: bool) -> void:
	ui_busy = busy


# === Slow time (O4b b3: folded in from slow_time.gd) ====================
## Talking and Favors spec, stage 4: slow time, as much of it as Town Talk
## keeps (O4a a1, D9: "Got a minute?" and invitations from talk are retired).
##   Spend time with: a company favor's scene, a longer talk in beats. They
##     say something, the ranger listens, asks more, shares or lightens it;
##     a good talk goes a step deeper, and their best setting deeper still.
##   Park trips: a friend walks with the ranger on trail to an open site
##     (a company favor's trip). Pip is home
##     before dusk.
##   Postcards: each site and festival gives one; sent through Dot, it
##     arrives next morning and is pinned where they live or work.

const RESPONSES := ["listen", "ask", "share", "lighten"]

var spent: Dictionary = {}        # person -> day of their last Spend time
var scene: Dictionary = {}        # a talk under way: {person, kind, beat, depth, good, place, extra}
## Plans live in the town ledger now (Town Engine Spec); this reads them.
var plans: Array:
	get:
		return s().ledger.plans
var missed: Dictionary = {}       # person -> true: a plan they'll mention kindly
var trip: Dictionary = {}         # a park trip under way: {person, site, crumbs, day}
var pinned: Dictionary = {}       # person -> [postcard ids], oldest first, at most 8
var in_drawer: Dictionary = {}    # person -> how many went in the drawer
var cards_sent: int = 0
var thanked: Dictionary = {}      # "person:card" -> true: they mentioned the card


func _row(p: String) -> Dictionary:
	var g := s()
	return g.content.row("spend_time", p) if g.content.has("spend_time", p) else {}


func _scene_fill(text: String) -> String:
	return s().content.fill(text.replace("{ranger}", s().talking._call(_cur_person())))


func _cur_person() -> String:
	return str(scene.get("person", "")) if not scene.is_empty() else ""


# --- Spend time with ------------------------------------------------------------------

## Whether the ranger and this person are at their best setting now.
func at_best(person: String) -> bool:
	var g := s()
	var r := _row(person)
	if r.is_empty():
		return false
	var place := str(r.get("place", ""))
	var m := g.clock.minute
	if m < int(r.get("after", 0)) or m >= int(r.get("before", g.tuning.integer("town.day_minutes"))):
		return false
	if place == "walking":
		return not g.place.in_building() or g.place.in_town()
	if place.begins_with("site:"):
		return not trip.is_empty()
	if g.place.in_town_room():
		return g.place.town_room() == place
	if g.place.in_town() and g.town.places.has(place):
		return g.place.street_pos().distance_to(Vector2(g.town.places[place]) + Vector2(0.5, 0.5)) <= g.tuning.num("slow.setting_reach_tiles")
	return false


## Starts a talk: how deep it begins from hearts, the setting and the day.
func start(person: String, kind: String, extra: Dictionary = {}) -> void:
	var g := s()
	var h := g.town.hearts(person)
	var depth := 1
	for at: Variant in g.tuning.value("slow.depth_hearts"):
		depth += 1 if h >= int(at) else 0
	if at_best(person):
		depth += 1
	if g.wellbeing.is_day_off() or g.town.first_snow_today():
		depth += 1
	if kind == "trip":
		depth += 1
	scene = {"person": person, "kind": kind, "beat": 0, "depth": mini(depth, g.tuning.integer("slow.depth_most")), "good": 0, "extra": extra}


## The talk's current beat, for the game to show: {title, options}, or {}.
func beat() -> Dictionary:
	if scene.is_empty():
		return {}
	var p := _cur_person()
	var r := _row(p)
	var line := ""
	if int(scene["beat"]) == 0:
		var openers: Array = r.get("openers", [])
		line = _scene_fill(str(openers[mini(int(scene["depth"]), openers.size()) - 1])) if not openers.is_empty() else ""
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
	scene["last"] = _scene_fill(str(reacts.get(resp, _t("st_react_any"))))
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
		depth = mini(depth + 1, s().tuning.integer("slow.depth_most"))
	var r := _row(p)
	var endings: Array = r.get("endings", [])
	var parts := PackedStringArray([str(scene.get("last", ""))])
	# The depth's own ending. (Strange sides are off: D11, townsfolk never
	# say odd things.)
	if not endings.is_empty():
		parts.append(_scene_fill(str(endings[depth - 1])))
	if depth == 1 and r.has("topic"):
		add_topic(str(r["topic"]))
	# What it's worth.
	var extra: Dictionary = scene.get("extra", {})
	# Town Talk Spec: no friendship here. A company favor's scene gives it
	# only through the favor's reward.
	g.town.mark_met(p)
	g.town.talked_on(p, _day())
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

func _site_name(site: String) -> String:
	return _t("inv_forest_edge") if site == "forest_edge" else s().park.place_name(site)


## Each morning: yesterday's missed plans are let go kindly; today's are
## mentioned.
func plans_morning() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	for pl: Dictionary in plans.duplicate():
		if int(pl["day"]) < _day() and not TownLedger.is_invite(pl):
			g.ledger.drop(pl)
			if str(pl["activity"]) != "later" and not str(pl["activity"]).begins_with("favor:") and str(pl["state"]) == "booked":
				missed[str(pl["person"])] = true
	g.ledger.learn_events()
	g.ledger.recheck(true)
	g.ledger.check_meets()
	for pl: Dictionary in plans:
		if int(pl["day"]) == _day() and str(pl["activity"]) != "later" and not str(pl["activity"]).begins_with("favor:") and not TownLedger.is_invite(pl) and str(pl["state"]) == "booked":
			var a := g.content.row("invitations", str(pl["activity"]))
			out.append(_t("inv_reminder", {"name": _first(str(pl["person"])), "what": _t(str(a["name"])).to_lower(), "time": GameClock.time_of(int(a["at"]))}))
	return out


## A missed plan, mentioned once with understanding.
func missed_line(person: String) -> String:
	if not missed.has(person):
		return ""
	missed.erase(person)
	var r := _row(person)
	return _scene_fill(str(r.get("missed", _t("inv_missed_any"))))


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
			if g.town.marked(p, "child") and g.clock.minute >= g.tuning.integer("slow.pip_home_by") - g.tuning.integer("slow.pip_trip_margin"):
				continue
			g.ledger.drop(pl)
			trip = {"person": p, "site": str(pl["site"]), "crumbs": [], "day": _day()}
			return _t("trip_start", {"name": _first(p), "site": _site_name(str(pl["site"]))})
	return ""


## Each moment in the park on a trip: the friend follows along the trail,
## comments, and the talk starts at the site. Weather or dusk ends it.
func update_trip() -> String:
	var g := s()
	if trip.is_empty() or g.place.in_town() or g.place.in_building():
		return ""
	var p := str(trip["person"])
	var crumbs: Array = trip["crumbs"]
	var here := g.place.park_pos()
	# Trail only: the friend keeps to the trail and waits where it ends.
	if g.on_trail() and (crumbs.is_empty() or (crumbs[-1] as Vector2).distance_to(here) > g.tuning.num("slow.crumb_tiles")):
		crumbs.append(here)
		while crumbs.size() > g.tuning.integer("slow.crumbs_kept"):
			crumbs.pop_front()
	if g.current_weather() in ["storm", "blizzard"] or (g.town.marked(p, "child") and g.clock.minute >= g.tuning.integer("slow.pip_home_by")):
		trip = {}
		return _t("trip_pip_home" if g.town.marked(p, "child") else "trip_weather", {"name": _first(p)})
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
	return crumbs[maxi(0, crumbs.size() - s().tuning.integer("slow.friend_behind"))]


# --- postcards -----------------------------------------------------------------------------

## The postcard a site or festival gives, into the pack (or the chest).
func give_card(id: String) -> void:
	var g := s()
	var card := "pc_" + id
	if not g.content.has("items", card):
		return
	if g.backpack.add(card, 1) > 0:
		(g.structures.chests["ranger_station"] as Inventory).add(card, 1)
	g.tell(_t("pc_got", {"card": g.content.item_name(card)}))


## Sending postcards is switched off and parked (D12, O4c c1): a site still
## gives its card, to keep. This pins one up where they live or work, for no
## friendship; nothing calls it until sending comes back.
func _deliver(person: String, card: String) -> void:
	var g := s()
	var list: Array = pinned.get(person, [])
	list.append(card)
	while list.size() > g.tuning.integer("slow.cards_pinned"):
		list.pop_front()
		in_drawer[person] = int(in_drawer.get(person, 0)) + 1
	pinned[person] = list
	town_news.on_event("postcard:" + person, {"card": card})


## Their own word about a card on their wall, said once.
func card_line(person: String) -> String:
	var g := s()
	for card: String in pinned.get(person, []):
		if thanked.has(person + ":" + card):
			continue
		thanked[person + ":" + card] = true
		var r := _row(person)
		return _scene_fill(str(r.get("card", _t("pc_thanks_any"))).replace("{card}", g.content.item_name(card).to_lower()))
	return ""


## The cards pinned in a room: those of whoever lives or works there.
func cards_in(place: String) -> Array:
	var g := s()
	var out := []
	for p: String in pinned:
		var r := g.content.row("townsfolk", p)
		var works := g.content.has("town_places", place) and g.shops.keepers_of(place).has(p)
		if str(r.get("home", "")) == place or works:
			out.append_array(pinned[p])
	return out


# --- saving ------------------------------------------------------------------------------------

func slow_to_dict() -> Dictionary:
	var t := trip.duplicate(true)
	if t.has("crumbs"):
		t["crumbs"] = []
	return {"spent": spent.duplicate(), "missed": missed.keys(), "trip": t,
		"pinned": pinned.duplicate(true), "in_drawer": in_drawer.duplicate(), "cards_sent": cards_sent,
		"thanked": thanked.keys()}.merged(hour.to_dict())


## No plans, trips, cards or radio calls yet.
func _new_slow_time() -> void:
	spent = {}
	missed = {}
	trip = {}
	pinned = {}
	in_drawer = {}
	cards_sent = 0
	hour.new_game()
	thanked = {}
	scene = {}


func slow_from_dict(d: Dictionary) -> void:
	spent = {}
	for k: String in d["spent"]:
		spent[k] = int(d["spent"][k])
	missed = {}
	for k: Variant in d["missed"]:
		missed[str(k)] = true
	trip = (d["trip"] as Dictionary).duplicate(true)
	pinned = (d["pinned"] as Dictionary).duplicate(true)
	in_drawer = {}
	for k: String in d["in_drawer"]:
		in_drawer[k] = int(d["in_drawer"][k])
	cards_sent = int(d["cards_sent"])
	hour.from_dict(d)
	thanked = {}
	for k: Variant in d["thanked"]:
		thanked[str(k)] = true
	scene = {}


# === The talk itself (O4b b3: moved from TownVisit) ==============================

var favor_offer: String = ""         # a favor the person just talked to would ask for


var _counter_next: String = ""     # 0.10.36: the next talk is at this shop's counter (its row has Shop)


var _reading_offer: bool = false     # talking to Esme at her caravan offers a reading


## The grocery clerk's line: one of her own that fits now, in turn.
var _grocer_talks := 0


var _spend_lead: String = ""     # "Sure, walk with me", before a Spend time's first line


var _spend_choice: Dictionary = {}   # a Spend time's beat, its choice shown once the line is read


var _spend_person: String = ""


## Town Talk Spec: every talk with a townsperson runs through this one path,
## on the street, in a shop, at a counter or in a doorway (C does the same).
##   1. At a shop counter, the talk is with the keeper.
##   2. Not met yet: the first meeting.
##   3. First talk today: the top item on their list, then the row.
##   4. Already talked today: an "again" line, then the row (a favor ask at
##      the top of their list is still asked: the "!" is always kept).
func _talk_to(person: String, _talk_only: bool = false) -> void:
	var g := s()
	var at_counter := _counter_next
	_counter_next = ""
	g.ledger.check_meets()
	g.jobs.update()
	if g.content.has("townsfolk", person):
		g.convo.begin(person)
		g.convo.set_counter(at_counter)
		# O4b b2: their list, built once for the whole talk.
		g.ledger.begin_talk(person)
	else:
		g.convo.end()
	# Town Talk Spec: Dot's introduction and the cubby key happen only at
	# her own counter; met anywhere else, she says where to find her.
	if g.town.marked(person, "postmaster") and not g.town.met.has(person) and g.place.town_room() != GameSession.POST_OFFICE:
		_say(person, g.content.text("tt_dot_at_counter"), "happy")
		return
	if not g.content.has("townsfolk", person) or not g.town.met.has(person) or MooseBeaver.is_staff(person) or person == "gord":
		_chat(person)
		return
	# Closing time: at a shut counter, a step that can be done now comes
	# first; otherwise the keeper says when and where to find them.
	if at_counter != "" and not g.town.is_open(at_counter) and g.convo.favor_action(person).is_empty() and g.ledger.top_item(person).get("kind", "") != "favor_ask":
		_say(person, closing_line(person))
		return
	_talk_today(person)


func grocer_line() -> String:
	var g := s()
	var fits: Array[String] = []
	var i := 0
	while g.content.has("text", "grocer_line_%d" % i):
		var r := g.content.row("text", "grocer_line_%d" % i)
		i += 1
		var cond := r.duplicate()
		cond.erase("at_work")
		if g.town.line_fits(Shops.GROCER, cond):
			fits.append(str(r["text"]))
	_grocer_talks += 1
	return g.content.text("grocer_greet") if fits.is_empty() else fits[_grocer_talks % fits.size()]


## A keeper after hours: "We're closed now. Find me at the grocery tomorrow
## from 8:00 am."
func closing_line(person: String) -> String:
	var g := s()
	var w := g.town.next_work(person)
	if w.is_empty():
		return g.convo.again_line(person)
	var at := GameClock.time_of(int(w["minute"]))
	var when := g.content.text("tt_when_today", {"time": at}) if int(w["days"]) == 0 		else g.content.text("tt_when_tomorrow", {"time": at}) if int(w["days"]) == 1 		else g.content.text("tt_when_day", {"day": g.content.text("day_" + Town.DAYS[posmod(g.clock.absolute_day() + int(w["days"]), Town.DAYS.size())]), "time": at})
	return g.content.text("tt_closing_where", {"place": str(g.content.row("places", str(w["place"])).get("name", w["place"])), "when": when})


## Whether the day's real talk with them has happened.
func talked_today(person: String) -> bool:
	var g := s()
	return int(g.town.talked_day.get(person, -1)) == g.clock.absolute_day()


## Town Talk Spec: the day's one thing (the top of their list), or an
## "again" line.
func _talk_today(person: String) -> void:
	var g := s()
	var item := g.ledger.top_item(person)
	var kind := str(item.get("kind", ""))
	_pending_reply = {}
	if talked_today(person) and kind != "favor_ask" and kind != "piece":
		_say(person, g.convo.again_line(person))
		return
	g.creatures.on_talk(person)
	g.year.on_talk(person)
	g.creatures.on_chat(person)
	var before := g.town.hearts(person)
	# Book talk is Hester's chat: who else read it, one more a day.
	# M0 fix 2: typed both ways (an untyped [] here stopped the talk).
	var book: Array[String] = []
	if kind == "chat" and g.town.marked(person, "bookseller"):
		book = g.quill.hester_extras()
	var chat := kind == "chat" and book.is_empty()
	var talk: Dictionary = _as_called(person, func() -> Dictionary: return g.town.talk(person, chat))   # friendship, once a day
	talk["hearts_before"] = before
	g.wellbeing.on_talk(person)
	g.jobs.event("talk", {"person": person})
	match kind:
		"favor_ask":
			favor_offer = str(item["id"])
			g.quill.on_favor_offered(person)
			talk["text"] = favor_card_lead(favor_offer)
		"chat":
			if not book.is_empty():
				talk["text"] = book[0]
			else:
				var lr := g.town.line_row(person)
				_pending_reply = lr if lr.has("replies") else {}
		_:
			talk["text"] = str(item.get("text", ""))
	g.ledger.mark_told(person, item)
	talk["person"] = person
	g.speak(talk)


## The row under the box (Dialog Rework): at most three choices.
func show_row() -> void:
	var g := s()
	var p := g.convo.person
	if p == "" or not g.content.has("townsfolk", p):
		g.convo.end()
		return
	g.ask_choice("row:" + p, str(g.content.row("townsfolk", p)["name"]), g.convo.row(p))


## The conversation ends at once (the cancel key, or walking away): nothing
## is lost and nothing counts twice.
func cancel_talk() -> void:
	var g := s()
	g.log_event("talk_closed")
	g.convo.end()
	_pending_reply = {}
	favor_offer = ""
	_reading_offer = false
	if not scene.is_empty():
		_spend_choice = {}
		skip()
		g.tell(g.content.text("dr_spend_left", {"name": g.shops.first_name(_spend_person)}))
	welcome.cut_short()


## A choice in the row: what it does is an action (O3a's language, O4b b3),
## carried out by its owner through the one Actions reader. A line an owner
## returns is what the person says to it.
func answer_row(p: String, option_id: String) -> void:
	var g := s()
	g.log_event("answer", "%s: %s" % [p, option_id])
	_do_choice(p, g.convo.shown_choice(option_id).get("do", [g.convo.do_of(option_id)]))


func _do_choice(p: String, acts: Array) -> void:
	for line: String in s().actions.do_all(acts, {"person": p}):
		if line != "":
			_say(p, line, "happy")


## Their thanks for a favor's thing handed over.
func _handed_line(p: String) -> String:
	var g := s()
	var k := "dr_handed_" + p
	return g.content.fill(g.content.text(k if g.content.has("text", k) else "dr_handed_any", {"name": g.shops.first_name(p)}).replace("{ranger}", _call(p)))


## The talk menu's own lines for favor things in the pack (stage 1).
func talk_options(person: String) -> Array:
	var g := s()
	var out := favor_lines(person)
	out.append({"id": "chat", "label": g.content.text("talk_chat")})
	return out


## Favor things to hand over to someone: "Teo, I found your keys!"
func favor_lines(person: String) -> Array:
	var g := s()
	var out := []
	if not g.content.has("townsfolk", person):
		return out
	var seen := {}
	for i in g.backpack.size():
		var item := g.backpack.item_at(i)
		if item == "" or seen.has(item):
			continue
		seen[item] = true
		# Anything an open favor asks of them, ordinary things too: Bev's
		# three stones never showed, and Give hides job things (#161).
		var want := g.jobs.wants(person, item)
		if not want.is_empty():
			out.append({"id": "give:" + item, "label": _favor_give_line(person, item)})
			continue
		var o := g.favors.owner_of(item)
		if not o.is_empty() and not bool(o.get("taken", true)) and str(o.get("owner", "")) == person:
			out.append({"id": "claim:" + item, "label": g.content.text("talk_yours", {"name": g.shops.first_name(person), "thing": _thing(item)})})
	return out


## Things in the pack someone could be given as a gift (Town Talk Spec): no
## tools, favor items or job items, and nothing once their gift limit is
## reached ([] then, so Give… leaves the row).
func gift_options(person: String) -> Array:
	var g := s()
	var out := []
	if not g.content.has("townsfolk", person):
		return out
	# Town Talk: the bouquet is given through Give… like any gift (accepted
	# only at 8 hearts); it isn't a weekly gift, so it shows past the limit.
	if g.backpack.count("bouquet") > 0:
		out.append({"id": "bouquet", "label": g.content.item_name("bouquet")})
	var bday := g.town.is_birthday(person) and int(g.town.birthday_gift_year.get(person, 0)) != g.clock.year
	if g.town.gifts_left(person) <= 0 and not bday:
		return out
	var seen := {"bouquet": true}
	for i in g.backpack.size():
		var item := g.backpack.item_at(i)
		if item == "" or seen.has(item):
			continue
		seen[item] = true
		if str(g.content.row("items", item).get("kind", "")) in ["favor", "tool", "job"] or g.town.taste(person, item) == "no":
			continue
		if _job_item(item):
			continue
		out.append({"id": item, "label": g.content.item_name(item)})
	return out


## Whether some open job or favor wants this item from anyone (it is handed
## over only through the favor step in its owner's row).
func _job_item(item: String) -> bool:
	var g := s()
	if not g.favors.owner_of(item).is_empty() or item in ["returned_book", "unread_book"]:
		return true
	for r: Dictionary in g.content.rows("townsfolk"):
		if not g.jobs.wants(str(r["id"]), item).is_empty():
			return true
	return false


## Someone's answer or reaction, shown in the talk box (no friendship for
## the talk itself).
func _say(person: String, text: String, mood: String = "neutral") -> void:
	var g := s()
	g.speak({"person": person, "name": str(g.content.row("townsfolk", person)["name"]), "text": text, "hearts": g.town.hearts(person), "mood": mood})


func _thing(item: String) -> String:
	var g := s()
	return g.content.text("fv_thing_" + item) if g.content.has("text", "fv_thing_" + item) else g.content.item_name(item).to_lower()


func _favor_give_line(person: String, item: String) -> String:
	var g := s()
	var who := g.shops.first_name(person)
	if item == "parcel":
		return g.content.text("talk_give_parcel", {"name": who})
	if item in Favors.LOST_THINGS:
		return g.content.text("talk_found_yours", {"name": who, "thing": _thing(item)})
	return g.content.text("talk_give", {"name": who, "item": g.content.item_name(item).to_lower()})


## A choice made outside the row (a favor's question, a thing handed over):
## the same actions as the row's.
func answer_talk(person: String, option_id: String) -> void:
	var g := s()
	g.log_event("answer", "%s: %s" % [person, option_id])
	if option_id == "":
		return
	var act := g.convo.do_of(option_id)
	act.erase("thank")
	_do_choice(person, [act])


## The talk's own action verbs (O4b b3): what a choice in the row does.
func register_actions(a: Actions) -> void:
	a.register("talk_bye", "talking", [], _act_bye)
	a.register("talk_reading", "talking", [], _act_reading)
	a.register("talk_meet", "talking", ["favor"], _act_meet)
	a.register("talk_report", "talking", [], _act_report)
	a.register("talk_hand", "talking", ["item"], _act_hand)
	a.register("talk_give", "talking", [], _act_give)
	a.register("talk_ask", "talking", ["topic"], _act_ask)
	a.register("talk_research", "talking", [], _act_research)


func _act_bye(_r: Dictionary, _ctx: Dictionary) -> String:
	cancel_talk()
	return ""


## Esme's reading, from her caravan's row.
func _act_reading(_r: Dictionary, _ctx: Dictionary) -> String:
	cancel_talk()
	offer_reading()
	return ""


## A company favor's appointment kept: its scene, with its vignette.
func _act_meet(r: Dictionary, ctx: Dictionary) -> String:
	var g := s()
	var p := str(ctx["person"])
	var fav := str(r["favor"])
	var pl := g.ledger.appointment(fav)
	var place := str(pl.get("place", ""))
	if not pl.is_empty():
		g.ledger.drop(pl)
	g.convo.end()
	start(p, "spend", {"place": place, "favor": fav})
	_spend_beat(p)
	return ""


## An asking-around favor reported back.
func _act_report(_r: Dictionary, ctx: Dictionary) -> String:
	var g := s()
	var p := str(ctx["person"])
	var rs := g.convo.report_step(p)
	g.jobs.event("talk", {"person": p})
	var ex := _favor_exchange(str(rs.get("key", "")), int(rs.get("i", -1)), p) if not rs.is_empty() else {}
	return _fill(str(ex.get("text", g.content.text("dr_report_any")))) if not ex.is_empty() else g.content.text("dr_report_any")


## A favor's thing handed over (claimed off the board first, if it's
## pinned there); from the row, they thank the ranger for it.
func _act_hand(r: Dictionary, ctx: Dictionary) -> String:
	var g := s()
	var p := str(ctx["person"])
	var item := str(r["item"])
	if bool(r.get("claim", false)) and g.favors.claim(p, item) == "":
		return ""
	var want := g.jobs.wants(p, item)
	if not want.is_empty():
		_hand_over(p, item, want)
	return _handed_line(p) if bool(r.get("thank", false)) else ""


## Give…: the one way a gift is given (Town Talk Spec): "Give Rosa…", with
## "Never mind" highlighted, so pressing on never gives.
func _act_give(_r: Dictionary, ctx: Dictionary) -> String:
	var g := s()
	var p := str(ctx["person"])
	var opts := gift_options(p)
	opts.push_front({"id": "", "label": g.content.text("tt_never_mind"), "default": true})
	g.ask_choice("gift:" + p, g.content.text("tt_give_title", {"name": g.shops.first_name(p)}), opts)
	return ""


## A favor's question straight from the row (tracker #112).
func _act_ask(r: Dictionary, ctx: Dictionary) -> String:
	var p := str(ctx["person"])
	_say(p, favor_talk(p, str(r["topic"])))
	return ""


## Research with Agnes.
func _act_research(_r: Dictionary, ctx: Dictionary) -> String:
	var g := s()
	var p := str(ctx["person"])
	var ro := g.archive.options()
	if not g.archive.request.is_empty():
		_say(p, g.archive.collect() if g.archive.ready() else g.content.text("hs_research_waiting"))
		return ""
	if ro.is_empty():
		_say(p, g.content.text("hs_research_none"))
		return ""
	ro.append({"id": "", "label": g.content.text("talk_bye")})
	g.ask_choice("research", g.content.text("hs_research_title"), ro)
	return ""


## What they say, in the name they use for the ranger: "Ranger" until they
## use the first name (the one place the ranger's name is swapped, O4b b3).
func _as_called(person: String, say: Callable) -> Dictionary:
	var g := s()
	var was: String = g.content.globals["ranger"]
	if g.ranger_name != "" and not uses_first_name(person):
		g.content.globals["ranger"] = "Ranger"
	var talk: Dictionary = say.call()
	g.content.globals["ranger"] = was
	return talk


## A first meeting with a townsperson, or the talk of someone who isn't one
## (Moose & Beaver's counter people and Gord have their own).
func _chat(person: String) -> void:
	var g := s()
	# 0.10.28: the jobs catch up before the talk holds the world still.
	g.jobs.update()
	if MooseBeaver.is_staff(person):
		g.mb.talk(person)
		return
	if person == "gord":
		g.creatures.talk_gord()
		return
	# The grocery's clerk: one of her own lines, then Shop and Bye.
	if person == Shops.GROCER:
		var opts := []
		if g.town.is_open("grocery"):
			opts.append({"id": "shop", "label": g.content.text("ts_shop")})
		opts.append({"id": "", "label": g.content.text("dr_bye"), "default": true})
		g.convo.set_last_line("\"" + grocer_line() + "\"")
		g.ask_choice("grocer:" + person, g.shops.first_name(person), opts)
		return
	g.creatures.on_talk(person)
	g.year.on_talk(person)
	g.creatures.on_chat(person)
	var talk: Dictionary = _as_called(person, func() -> Dictionary: return welcome.first_words(person))
	_pending_reply = {}
	g.wellbeing.on_talk(person)
	g.jobs.event("talk", {"person": person})
	talk["person"] = person
	g.speak(talk)


## Townsfolk Talk Spec (0.10.36): a favor asked in person is their lead line
## in the box; the card shows over "I'll do it" / "Not now" (offer_favor).
func favor_card_lead(_id: String) -> String:
	var g := s()
	return g.content.text("te_favor_lead")


## After someone's line is read: the next beat of a first meeting, a chat's
## two-answer reply, a favor card, or the row.
func after_talk() -> void:
	var g := s()
	if not _spend_choice.is_empty():
		var c := _spend_choice
		_spend_choice = {}
		var beat := int(scene.get("beat", 0)) if not scene.is_empty() else 0
		g.ask_choice("spend:" + _spend_person, str(c["title"]), g.convo.spend_options(_spend_person, beat))
		return
	var step := welcome.next_intro()
	if step.is_empty() and welcome.welcome_due != "":
		var wp := welcome.welcome_due
		var w := welcome.finish_meeting(wp)
		if w != "":
			_say(wp, w, "happy")
			return
	if not step.is_empty():
		var so: Array = step["options"]
		if not so.is_empty():
			(so[0] as Dictionary)["default"] = true
		g.ask_choice(str(step["kind"]), str(step["title"]), so)
		return
	if not _pending_reply.is_empty():
		var r := _pending_reply
		var p := str(r.get("speaker", ""))
		g.ask_choice("reply:" + p, str(g.content.row("townsfolk", p)["name"]), Convo.reply_options(r["replies"]))
		return
	if favor_offer != "":
		offer_favor()
		return
	if g.home_life.offer_reading():
		return
	if g.convo.active():
		show_row()


## Town Talk Spec: the first time a "!" is on screen outside a talk, the
## tip, once per save.
func sign_seen() -> void:
	var g := s()
	if has_flag("tip_tt") or g.convo.active() or ui_busy:
		return
	set_flag("tip_tt")
	g.tell(g.content.text("tt_tip"))


## A gift from the talk menu's Give…: as C with it held would.
## How the ranger's messages name a townsperson: their row's "called" if it
## has one (the mayor), else their first name.
func town_called(person: String) -> String:
	var g := s()
	var r: Dictionary = g.content.row("townsfolk", person)
	return str(r.get("called", str(r["name"]).get_slice(" ", 0)))


func give_gift(person: String, item: String) -> void:
	var g := s()
	if item == "bouquet":
		_give_bouquet(person)
		return
	var res := g.town.give(person, item)
	var who := town_called(person)
	if not res["ok"]:
		if res["reason"] in ["no", "limit"]:
			g.tell(g.content.text("town_gift_" + str(res["reason"]), {"name": who}))
		return
	g.wellbeing.on_contact(person)
	g.pastimes.moment("gift", {"friend": g.shops.first_name(person)})
	var key := "town_gift_birthday" if bool(res.get("birthday", false)) else "town_gift_" + str(res["taste"])
	_say(person, g.content.text(key, {"name": who, "item": g.content.item_name(item).to_lower()}), "happy")


## A favor finished: the town hears; if it finished away from the person,
## they'll want to say thank you.
func _on_favor_done(key: String) -> void:
	var g := s()
	if not g.jobs.known.has(key) or str(g.jobs.def(key)["type"]) != "townsfolk":
		return
	g.favors.forget_lost(key)
	var p := g.favors.person_of(key)
	if p == "":
		return
	town_news.on_event("favor_done:" + p)
	g.weird.on_favor_done(str(g.jobs.known[key]["id"]))
	var steps: Array = g.jobs.def(key)["steps"]
	# Tracker #153: Spend time and a trip end in their company, so no thanks
	# left waiting for later.
	if not steps.is_empty() and not str(steps[-1]["kind"]) in ["give_to", "talk_to", "spend", "trip"]:
		g.ledger.owe_thanks(p)


## The next beat of a Spend time, as a small choice.
func _spend_beat(person: String) -> void:
	var b := beat()
	if b.is_empty():
		return
	# What they say shows in the talk box; the four ways to answer follow
	# once it's read.
	_spend_choice = b
	_spend_person = person
	var lead := _spend_lead
	_spend_lead = ""
	_say(person, (lead + "\n\n" if lead != "" else "") + str(b["line"]), "happy")


## After someone's line is read: the favor they ask, as a yes or no.
func offer_favor() -> void:
	var g := s()
	if favor_offer == "":
		return
	var id := favor_offer
	favor_offer = ""
	var r := g.content.row("town_favors", id)
	# Dialog Rework: asked in person, the answer fills the row. Townsfolk
	# Talk Spec (0.10.36): the favor card shows over it, whole.
	if g.convo.active():
		g.convo.set_last_line(g.favors.card_text({"id": id}))
		g.ask_choice("favask:%s:%s" % [g.convo.person, id], str(g.content.row("townsfolk", g.convo.person)["name"]), [
			{"id": "yes", "label": g.content.text("dr_favor_yes"), "default": true}, {"id": "no", "label": g.content.text("dr_favor_no")}])
		return
	g.pending_confirm = "favor:" + id
	g.ask_confirm(g.pending_confirm, g.content.text("fv_ask", {"name": g.shops.first_name(str(r["from"])), "name_job": g.content.text(str(r["name"])), "note": g.content.text(str(r["note"]))}))


## Hands a favor's things to the person who asked: not a gift, and not
## counted against the week's gifts. Something only shown is handed back.
func _hand_over(person: String, item: String, want: Dictionary) -> void:
	var g := s()
	var n := mini(g.backpack.count(item), int(want["left"]))
	if n <= 0:
		return
	var keep := bool(want["keep"])
	# Only what the step really counts for leaves the pack: the count is
	# checked first, and if it doesn't move the things come back.
	var key := str(want["key"])
	var was := int((g.jobs.known[key]["counts"] as Dictionary).get(str(want["i"]), 0))
	if not keep:
		g.backpack.remove(item, n)
	g.town.mark_met(person)
	# Town Talk Spec: a hand-over gives friendship only through the favor's
	# reward (no talk points here any more); the day's chat stays theirs.
	g.jobs.event("give_to", {"person": person, "item": item, "n": n})
	if g.jobs.known.has(key) and int((g.jobs.known[key]["counts"] as Dictionary).get(str(want["i"]), 0)) == was and not g.jobs.is_done(key):
		if not keep:
			g.backpack.add(item, n)
		g.tell(g.boards._not_for_you(person, item))
		return
	var who := g.shops.first_name(person)
	var name := g.content.item_name(item).to_lower()
	if keep:
		g.tell(g.content.text("fv_shown", {"name": who, "item": name}))
	elif int(want["left"]) > n:
		g.tell(g.content.text("fv_handed_n", {"name": who, "n": n, "item": name, "have": n, "want": int(want["left"])}))
	else:
		g.tell(g.content.text("fv_handed", {"name": who, "item": name}))


## Gives something held to someone: a favor's thing, a bouquet, a book lent,
## or a gift.
## The bouquet (Phase 4b, romance): accepted only at 8 hearts. Reached from
## Give… (Town Talk) and from the held-item path.
func _give_bouquet(person: String) -> void:
	var g := s()
	var key := g.life.give_bouquet(person)
	# Hester and Books: after the longest night, Hester doesn't deflect.
	if key == "romance_accept" and g.town.marked(person, "bookseller") and g.life.has_flag("hester_ready"):
		key = "hq_bouquet_ready"
	if key != "":
		g.tell(g.content.text(key, {"name": g.shops.first_name(person)}))


## Something held, given to someone who isn't a townsperson (C on a
## townsperson talks, and a gift goes only through Give…, O4b b3): Gord is
## fed, and a job's thing is handed over.
func _give_to(person: String, item: String) -> void:
	var g := s()
	if person == "gord":
		if g.content.has("foods", item):
			g.creatures.feed("gord", item)
		return
	var want := g.jobs.wants(person, item)
	if not want.is_empty():
		_hand_over(person, item, want)


## Esme's reading is on offer (her caravan's door, or her row).
func offer_reading() -> void:
	_reading_offer = true
	s().home_life.offer_reading()


## A talk with the keeper at their counter: Shop is first in the row.
func talk_at_counter(person: String, place: String) -> void:
	_counter_next = place
	_talk_to(person)


## Esme's reading is no longer on offer (the talk ended).
func drop_reading_offer() -> void:
	_reading_offer = false


func _ch_favask(q: Dictionary, o: String) -> void:
	var g := s()
	var p := str(q["arg"]).get_slice(":", 0)
	var id := str(q["arg"]).get_slice(":", 1)
	if o == "":
		cancel_talk()
		return
	var said := g.favors.answer(id, o == "yes")
	if o == "yes":
		g.tell(g.content.text("dr_favor_taken"))
	_say(p, said.get_slice("\"", 1) if said.contains("\"") else said, "happy" if o == "yes" else "neutral")


func _ch_spend(q: Dictionary, o: String) -> void:
	var g := s()
	var p: String = q["arg"]
	var end := respond(o) if o != "" else skip()
	if end == "":
		_spend_beat(p)
	else:
		# A finished Spend time ends the conversation.
		g.convo.end()
		_say(p, end, "happy")


func _ch_research(_q: Dictionary, o: String) -> void:
	var g := s()
	if o == "" and g.convo.active():
		cancel_talk()
	if o != "":
		_say(g.town.who("archivist"), g.archive.ask(o))


func _ch_gift(q: Dictionary, o: String) -> void:
	var g := s()
	if o != "":
		give_gift(q["arg"], o)
	elif g.convo.active():
		show_row()


func _ch_intro_name(q: Dictionary, o: String) -> void:
	if o == "":
		cancel_talk()
		return
	welcome.answer_name(q["arg"], o)
	after_talk()


func _ch_reply(q: Dictionary, o: String) -> void:
	var g := s()
	var p := str(q["arg"]).get_slice(":", 0)
	var r: Dictionary = _pending_reply
	_pending_reply = {}
	if o == "":
		cancel_talk()
		return
	for a: Dictionary in r.get("replies", []):
		if str(a["label"]) == o:
			if a.has("sets"):
				g.quill.on_reply_set(p, str(a["sets"]))
			_say(p, "\"" + str(a["answer"]) + "\"")


var _pending_reply: Dictionary = {}  # a chat line's quick reply, offered once it's read


## The answers to the talk's questions (O4b b3, from TownVisit).
func register_answers() -> void:
	var g := s()
	var c := g.choices
	c.add("row", "convo", func(q: Dictionary, o: String) -> void: answer_row(q["arg"], o))
	c.add("favask", "favors", _ch_favask)
	c.add("talk", "talking", func(q: Dictionary, o: String) -> void: answer_talk(q["arg"], o))
	c.add("spend", "talking", _ch_spend)
	c.add("callin", "talking", func(_q: Dictionary, o: String) -> void:
		if o != "":
			g.tell(hour.call_in(o)))
	c.add("research", "archive", _ch_research)
	c.add("gift", "town", _ch_gift)
	c.add("intro_name", "talking", _ch_intro_name)
	c.add("reply", "quill", _ch_reply)
