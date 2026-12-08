class_name Meeting
extends RefCounted
## Talking and Favors spec, stage 2: meeting people. Nobody is ever chased.
##   The wave (F): whoever the ranger faces, up to about half a screen
##     away, stops, turns, answers in character and waits a while.
##   People come to you: someone with something to say shows a sign over
##     their head (news, a favor to ask, a thank-you, something odd) and,
##     if the ranger is near and not busy, walks over and says their name.
##     They never interrupt a menu, a talk, a card or an arrival.
##   Friends wave first; close friends call the ranger's name and come over.
##   The welcome: Mayor Pruitt waits by the town sign the first time, and
##     gives the ranger the Who's Who.
##   Introductions: every first meeting asks the ranger's name, one small
##     question in character, and most people give a welcome token.

var _s: WeakRef
var waits: Dictionary = {}         # person -> absolute minute they wait until
var coming: Dictionary = {}        # person -> true: walking over to the ranger
var came: Dictionary = {}          # person -> day they last came over (or waved, if the ranger was busy)
var later: Dictionary = {}         # person -> day the ranger said "Later!"
var waved_first: Dictionary = {}   # person -> day a friend waved first
var call_name: Dictionary = {}     # person -> "first" or "ranger", chosen at the introduction
var answers: Dictionary = {}       # person -> the introduction answer, remembered
var tokens: Dictionary = {}        # person -> true: their welcome token was given
var thanks: Dictionary = {}        # person -> day a favor of theirs finished: a thank-you
var last_talk: Dictionary = {}     # person -> absolute minute last talked to
var welcomed: bool = false         # the mayor's welcome has happened
var whos_who: bool = false         # the Who's Who is in the notebook
var intro: Dictionary = {}         # an introduction under way: {person, step}
var ui_busy: bool = false          # set by the game each frame: a menu, talk or card is open
var waved_back: Dictionary = {}    # person -> the moment (ms) they waved back, for the picture
var _since_arrival: float = 0.0    # seconds since walking into town
var _busy_for: float = 0.0         # seconds the ranger has looked busy (hurrying, laden)
var last_waver: String = ""        # who answered the last wave (Dialog Rework: in a balloon)
var arrived: Dictionary = {}       # person -> true: came over and is waiting for the ranger


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref() as GameSession


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


func now() -> int:
	return s().clock.absolute_day() * 1440 + s().clock.minute


func _first(person: String) -> String:
	return s().shops.first_name(person)


# --- the wave ----------------------------------------------------------------------

## F: wave. Returns what happened, said as a message ("" for nothing).
func wave() -> String:
	var g := s()
	if g.in_town_room():
		return _t("meet_wave_nobody")
	if g.in_town:
		# Someone who came over and is waiting: "Later!"
		for p: String in waits:
			if _near(p, 2.0) and int(waits[p]) > now():
				waits.erase(p)
				coming.erase(p)
				later[p] = g.clock.absolute_day()
				return _t("meet_later", {"name": _first(p)})
		var p := facing_person(g.tuning.num("meet.wave_reach_tiles"))
		if p == "":
			return _t("meet_wave_nobody")
		waits[p] = now() + g.tuning.integer("meet.wave_wait_minutes")
		waved_back[p] = Time.get_ticks_msec()
		# Pip sprints over.
		if p == "pip":
			coming[p] = true
		_face_ranger(p)
		last_waver = p
		return g.convo.balloon_line(p, "wave") if g.convo.balloon_line(p, "wave") != "" else _wave_line(p)
	if not g.is_indoors():
		return g.talking.wave_visitors() if g.talking != null else _t("meet_wave_nobody")
	return ""


## The townsperson the ranger faces, nearest first, within reach, outdoors.
func facing_person(reach: float) -> String:
	var g := s()
	var dir := Vector2(g.facing_vector())
	var best := ""
	var best_d := reach
	for p: String in g.town.people:
		if not g.town.shown(p) or g.life.cast.has(p):
			continue
		var d: Vector2 = (g.town.people[p]["pos"] as Vector2) - g.town_pos
		if d.length() > best_d or d.length() < 0.01:
			continue
		if d.normalized().dot(dir) < 0.3:
			continue
		best = p
		best_d = d.length()
	return best


func _wave_line(p: String) -> String:
	var g := s()
	var key := "meet_wave_" + p
	if g.content.has("text", key):
		return _t(key, {"name": _first(p)})
	return _t("meet_wave_any", {"name": _first(p)})


func _face_ranger(p: String) -> void:
	var g := s()
	var d: Vector2 = g.town_pos - (g.town.people[p]["pos"] as Vector2)
	g.town.people[p]["facing"] = Town._facing_of(d)


func _near(p: String, tiles: float) -> bool:
	var g := s()
	return g.town.people.has(p) and (g.town.people[p]["pos"] as Vector2).distance_to(g.town_pos) <= tiles


## Whether someone is standing still for the ranger now.
func holding(p: String) -> bool:
	return int(waits.get(p, -1)) > now() and not coming.has(p)


# --- signs, and people coming to you -----------------------------------------------

## The sign over someone's head: "basket" (a favor to ask), "bubble" (news),
## "heart" (a thank-you), "question" (something odd), or "".
func sign_of(p: String) -> String:
	var g := s()
	if not g.town.met.has(p):
		return ""
	# Town Engine: the sign is the top of their queue, in its order: a plan
	# to move or a thank-you, a favor to ask, news, something odd.
	if g.ledger != null and not g.ledger.moving(p).is_empty():
		return "heart"
	if thanks.has(p) and int(thanks[p]) > int(last_talk.get(p, -1)):
		return "heart"
	if g.favors.ask_offer(p) != "":
		return "basket"
	# 0.10.35 (#147): the sign shows the most important thing they have,
	# something odd before news; one piece of news a day (0.10.33).
	var told := g.talking != null and g.talking.told_news_today(p)
	if g.talking != null and g.talking.has_odd(p):
		return "question"
	if g.talking != null and g.talking.has_news(p) and not told:
		return "bubble"
	# Something still waiting in their queue from last time.
	if g.ledger != null and g.ledger.has_queue(p):
		var kind := str((g.ledger.queue[p] as Array)[0]["kind"])
		if kind == "news" and told:
			return ""
		return str({"plan": "heart", "thanks": "heart", "favor": "basket", "news": "bubble", "odd": "question"}.get(kind, ""))
	return ""


## A favor of theirs finished away from them: they'll want to say thank you.
func on_favor_done(p: String) -> void:
	thanks[p] = now()


## Talked to: signs for news and thanks come down.
func on_talk(p: String) -> void:
	last_talk[p] = now()


## Each frame in town: people come over, friends wave first, waits end.
func update(delta: float) -> void:
	var g := s()
	if not g.in_town or g.in_town_room() or g.festivals.active != "":
		return
	_since_arrival += delta
	var free := 0
	for i in g.backpack.size():
		if g.backpack.item_at(i) == "":
			free += 1
	var laden := free <= g.tuning.integer("meet.busy_free_slots")
	if g.moving and not g.walking_slow and laden:
		_busy_for += delta
	elif not g.moving or g.walking_slow:
		_busy_for = 0.0
	# Arrivals: someone walking over reaches the ranger and says their name.
	for p: String in coming.keys():
		if _near(p, 1.6):
			coming.erase(p)
			waits[p] = now() + g.tuning.integer("meet.wave_wait_minutes")
			_face_ranger(p)
			# Dialog Rework: they call in a balloon and wait. The box opens
			# only on the ranger's right-click.
			arrived[p] = true
			g.convo.balloon(p, _call(p) + "!", true)
	# Walked off from someone who came over: "Later, then", and the sign
	# stays up the rest of the day.
	for p: String in arrived.keys():
		if g.convo.person == p:
			arrived.erase(p)
			continue
		if not _near(p, g.tuning.num("dialog.walk_off_tiles")):
			arrived.erase(p)
			waits.erase(p)
			later[p] = g.clock.absolute_day()
			g.convo.balloon(p, g.convo.balloon_line(p, "later"))
	if ui_busy or _since_arrival < g.tuning.num("meet.arrival_quiet_seconds"):
		return
	var day := g.clock.absolute_day()
	var reach := g.tuning.num("meet.come_reach_tiles")
	for p: String in g.town.people:
		if not g.town.shown(p) or coming.has(p) or holding(p) or g.life.cast.has(p):
			continue
		if not _near(p, reach):
			continue
		var close := g.town.hearts(p) >= g.tuning.integer("meet.close_friend_hearts")
		var friend := g.town.hearts(p) >= g.tuning.integer("people.friend_hearts")
		var sign := sign_of(p)
		if int(came.get(p, -1)) == day or int(later.get(p, -1)) == day:
			continue
		if sign == "" and not close:
			# Friends wave first as the ranger passes.
			if friend and int(waved_first.get(p, -1)) != day:
				waved_first[p] = day
				g.convo.balloon(p, g.convo.balloon_line(p, "hello"))
			continue
		came[p] = day
		if _busy_for > g.tuning.num("meet.busy_seconds"):
			g.convo.balloon(p, g.convo.balloon_line(p, "busy"))
			continue
		coming[p] = true
		return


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
	if call_name.has(p):
		return str(call_name[p]) == "first"
	return g.people.uses_first_name(p)


## Where someone is walking to: the ranger, while they're coming over.
func goal_tile(p: String) -> Vector2i:
	var g := s()
	if coming.has(p):
		return Vector2i(floori(g.town_pos.x), floori(g.town_pos.y))
	return Vector2i(-1, -1)


func on_enter_town() -> void:
	_since_arrival = 0.0
	coming.clear()
	arrived.clear()


# --- the welcome and introductions ---------------------------------------------------

## The first walk into Humdrum: the mayor is waiting by the town sign.
## Returns true if the welcome starts now.
func maybe_welcome() -> bool:
	var g := s()
	if welcomed or not g.town_open:
		return false
	welcomed = true
	if not g.town.people.has("lyle"):
		g.town.place_everyone()
	g.town.people["lyle"]["pos"] = g.town_pos + Vector2(1.2, -0.4)
	g.town.people["lyle"]["path"] = []
	waits["lyle"] = now() + g.tuning.integer("meet.wave_wait_minutes")
	_face_ranger("lyle")
	return true


## The text of someone's introduction, if this is the first meeting.
func intro_line(p: String) -> String:
	var g := s()
	if p == "lyle" and not g.town.met.has("lyle"):
		return _t("meet_welcome_lyle")
	return ""


## After a first meeting's line: the steps of the introduction. Starts it.
func start_intro(p: String) -> void:
	if not s().content.has("introductions", p):
		return
	intro = {"person": p, "step": "name"}


## The next step of an introduction under way, as a choice for the game
## to show; {} when it's over.
func next_intro() -> Dictionary:
	var g := s()
	if intro.is_empty():
		return {}
	var p := str(intro["person"])
	var r := g.content.row("introductions", p)
	if str(intro["step"]) == "name":
		intro["step"] = "question"
		if g.ranger_name != "" and p != "esme":
			return {"kind": "intro_name:" + p, "title": _t(str(r.get("ask_name", "meet_ask_name")), {"name": _first(p)}),
				"options": [{"id": "first", "label": _t("meet_name_first", {"first": g.ranger_name})}, {"id": "ranger", "label": _t("meet_name_ranger")}]}
		if p == "esme" and g.ranger_name != "":
			call_name[p] = "first"
	if str(intro["step"]) == "question":
		intro["step"] = "answer"
		var opts := []
		for a: Dictionary in r["answers"]:
			opts.append({"id": str(a["id"]), "label": _t(str(a["label"]))})
		return {"kind": "intro_q:" + p, "title": _t(str(r["question"])), "options": opts}
	return {}


func answer_name(p: String, choice: String) -> void:
	call_name[p] = choice


## Their question answered: they remember it, say something back, and give
## their welcome token. Returns what they say.
func answer_question(p: String, answer: String) -> String:
	var g := s()
	intro = {}
	answers[p] = answer
	var r := g.content.row("introductions", p)
	var parts := PackedStringArray()
	for a: Dictionary in r["answers"]:
		if str(a["id"]) == answer:
			parts.append(_t(str(a["reply"]), {"ranger": _call(p)}))
	if r.has("token") and not tokens.has(p):
		tokens[p] = true
		var tk: Dictionary = r["token"]
		parts.append(_t(str(tk["text"])))
		if tk.has("item"):
			if g.backpack.add(str(tk["item"]), 1) > 0:
				(g.structures.chests["ranger_station"] as Inventory).add(str(tk["item"]), 1)
		if str(tk.get("flag", "")) == "cubby_key":
			g.favors.cubby_key = true
	g.town.add_points(p, g.tuning.integer("meet.intro_points"))
	if p == "lyle" and not whos_who:
		whos_who = true
		parts.append(_t("meet_whos_who_given"))
	return "\n\n".join(parts)


# --- the Who's Who ---------------------------------------------------------------------

## Each resident's frame: {id, name, met, face, where, token}.
func whos_who_rows() -> Array:
	var g := s()
	var out := []
	for r: Dictionary in g.content.rows("townsfolk"):
		var id := str(r["id"])
		var met := g.town.met.has(id)
		var tok := ""
		var icon := ""
		if tokens.has(id) and g.content.has("introductions", id) and g.content.row("introductions", id).has("token"):
			tok = _t(str(g.content.row("introductions", id)["token"]["name"]))
			icon = str(g.content.row("introductions", id)["token"].get("icon", ""))
		out.append({"id": id, "name": str(r["name"]) if met else "", "met": met, "sprite": str(r.get("sprite", "")),
			"where": g.town.where_until(id) if met else "", "token": tok, "token_icon": icon})
	return out


# --- saving -------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"call_name": call_name.duplicate(), "answers": answers.duplicate(), "tokens": tokens.keys(), "thanks": thanks.duplicate(), "last_talk": last_talk.duplicate(),
		"welcomed": welcomed, "whos_who": whos_who, "came": came.duplicate(), "later": later.duplicate(), "waved_first": waved_first.duplicate()}


func from_dict(d: Dictionary) -> void:
	call_name = (d.get("call_name", {}) as Dictionary).duplicate()
	answers = (d.get("answers", {}) as Dictionary).duplicate()
	tokens = {}
	for k: Variant in d.get("tokens", []):
		tokens[str(k)] = true
	thanks = {}
	for k: String in d.get("thanks", {}):
		thanks[k] = int(d["thanks"][k])
	for f in ["came", "later", "waved_first", "last_talk"]:
		var m := {}
		for k: String in d.get(f, {}):
			m[k] = int(d[f][k])
		set(f, m)
	# A save from before the welcome: the ranger has been to town already.
	welcomed = bool(d.get("welcomed", not d.is_empty()))
	whos_who = bool(d.get("whos_who", not d.is_empty()))
	waits = {}
	coming = {}
	arrived = {}
	intro = {}


func new_game() -> void:
	from_dict({})
	welcomed = false
	whos_who = false
