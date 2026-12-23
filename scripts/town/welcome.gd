class_name Welcome
extends RefCounted
## Meeting people (Town Talk Spec; split from talking.gd, M2 four townsfolk
## t4). A part of the Talk owner: session.talking.welcome, saved in its block.
##   The wave (F): whoever the ranger faces, up to about half a screen away,
##     answers in a balloon and waits where they are (the wait is the
##     ledger's). Someone due at work waves back and keeps walking.
##   The welcome: Mayor Pruitt waits by the town sign the first time, and
##     gives the ranger the Who's Who.
##   First meetings: who they are, their name for the ranger, their token.


var _s: WeakRef
var g: GameSession:
	get:
		return _s.get_ref() as GameSession
var call_name: Dictionary = {}     # person -> "first" or "ranger", chosen at the introduction
var tokens: Dictionary = {}        # person -> true: their welcome token was given
var welcomed: bool = false         # the mayor's welcome has happened
var whos_who: bool = false         # the Who's Who is in the notebook
var intro: Dictionary = {}         # a first meeting under way: {person, step} (not saved)
var welcome_due: String = ""       # a first meeting just ended at the name: their welcome is said next (not saved)
var waved_back: Dictionary = {}    # person -> the moment (ms) they waved back, for the picture
var last_waver: String = ""        # who answered the last wave, in a balloon


func _init(session: GameSession) -> void:
	_s = weakref(session)


func now() -> int:
	return g.ledger.stamp()


## F: wave. Returns what they say back, in a balloon over their head
## ("" for nothing). A wave is a hello, not a talk: no friendship, and the
## day's chat is still to come.
func wave() -> String:
	if g.place.in_town_room():
		return g.content.text("meet_wave_nobody")
	if g.place.in_town():
		var p := facing_person(g.tuning.num("meet.wave_reach_tiles"))
		if p == "":
			return g.content.text("meet_wave_nobody")
		waved_back[p] = Time.get_ticks_msec()
		last_waver = p
		var wait := g.tuning.integer("meet.wave_wait_minutes")
		var work := _due_at_work(p, wait)
		if work != "":
			# A shop never opens late because of a wave.
			return g.content.text("tt_on_my_way", {"place": work})
		g.ledger.wait_until(p, now() + wait)
		_face_ranger(p)
		var line := g.convo.balloon_line(p, "wave")
		return line if line != "" else _wave_line(p)
	if not g.place.in_building():
		return g.talking.visitors.wave_back()
	return ""


## F: wave. A townsperson answers in a balloon and waits (or, due at work,
## keeps walking); park visitors wave back.
func wave_and_show() -> void:
	g.raised_hand()
	var said := wave()
	# Dialog Rework: a townsperson's answer floats over their head.
	if last_waver != "":
		g.convo.balloon(last_waver, said)
		clear_last_waver()
		return
	if said != "":
		g.tell(said)


## The place they keep, if they're due to open it within `minutes`; "".
func _due_at_work(p: String, minutes: int) -> String:
	var here := g.town.routine_place(p)
	var step := g.tuning.integer("town.hours_step")
	for m in range(g.clock.minute + step, mini(g.clock.minute + minutes + 1, g.tuning.integer("town.day_minutes")), step):
		var at := g.town.routine_place(p, m)
		if at != here and g.content.has("town_places", at) and g.shops.keepers_of(at).has(p):
			return str(g.content.row("town_places", at).get("name", at))
	return ""


## The townsperson the ranger faces, nearest first, within reach, outdoors
## (Town's one finder, facing).
func facing_person(reach: float) -> String:
	return g.town.person_near(g.place.street_pos(), reach, "", Vector2(g.facing_vector()))


func _wave_line(p: String) -> String:
	var key := "meet_wave_" + p
	if g.content.has("text", key):
		return g.content.text(key, {"name": g.shops.first_name(p)})
	return g.content.text("meet_wave_any", {"name": g.shops.first_name(p)})


func _face_ranger(p: String) -> void:
	var d: Vector2 = g.place.street_pos() - (g.town.people[p]["pos"] as Vector2)
	g.town.face(p, Town._facing_of(d))


## The first walk into Humdrum: the mayor is waiting by the town sign.
## Returns true if the welcome starts now.
func maybe_welcome() -> bool:
	if welcomed or not g.town_open:
		return false
	welcomed = true
	var mayor := g.town.who("mayor")
	if not g.town.people.has(mayor):
		g.town.place_everyone()
	g.town.stand(mayor, g.place.street_pos() + Vector2(1.2, -0.4))
	g.ledger.wait_until(mayor, now() + g.tuning.integer("meet.wave_wait_minutes"))
	_face_ranger(mayor)
	return true


## The text of someone's introduction, if this is the first meeting.
func intro_line(p: String) -> String:
	if g.town.marked(p, "mayor") and not g.town.met.has(p):
		return g.content.text("meet_welcome_lyle")
	return ""


## A first meeting's words, or a plain chat's: the welcome, who they are and
## where you'll usually find them; then their name for you and their welcome
## token (after_talk).
func first_words(person: String) -> Dictionary:
	var townsfolk := g.content.has("townsfolk", person)
	var first := townsfolk and not g.town.met.has(person)
	var before := g.town.hearts(person) if townsfolk else 0
	var welcome := intro_line(person)
	var talk := g.town.talk(person)
	talk["hearts_before"] = before
	if welcome != "":
		talk["text"] = welcome
	if first:
		start_intro(person)
		g.weird.on_intro(person)
		for extra: String in [_find_me(person), g.boards._cubby_key_from(person)]:
			if extra != "":
				talk["text"] = str(talk.get("text", "")) + GameSession.PARA + extra
	return talk


## "You'll usually find Bev at Gifts & Notions." for someone who keeps a
## place in town; "" for the rest.
func _find_me(p: String) -> String:
	for r: Dictionary in g.content.rows("town_places"):
		var staff: Array = g.content.row("places", str(r["id"])).get("staff", []) if g.content.has("places", str(r["id"])) else []
		if (g.shops.keepers_of(str(r["id"])).has(p) or staff.has(p)) and r.has("name"):
			var n := str(r["name"])
			n = g.content.text(n) if g.content.has("text", n) else n
			if n.begins_with("The "):
				n = "the " + n.trim_prefix("The ")
			return g.content.text("ts_find_me", {"name": g.shops.first_name(p), "place": n})
	return ""


## After a first meeting's line: the steps of the introduction. Starts it.
func start_intro(p: String) -> void:
	if not g.content.has("introductions", p):
		return
	intro = {"person": p, "step": "name"}


## After a first meeting's line: its next beat, as a choice for the game to
## show ({} when it's over). Beat 2 is the ranger's name (Esme already knows
## it); then their welcome token.
func next_intro() -> Dictionary:
	if intro.is_empty():
		return {}
	var p := str(intro["person"])
	var r := g.content.row("introductions", p)
	if str(intro["step"]) == "name":
		intro["step"] = "token"
		if g.ranger_name != "" and not g.town.marked(p, "knows_name"):
			return {"kind": "intro_name:" + p, "title": g.content.text(str(r.get("ask_name", "meet_ask_name")), {"name": g.shops.first_name(p)}),
				"options": [{"id": "first", "label": g.content.text("meet_name_first", {"first": g.ranger_name})}, {"id": "ranger", "label": g.content.text("meet_name_ranger")}]}
		call_name[p] = "first" if g.town.marked(p, "knows_name") and g.ranger_name != "" else "ranger"
	intro = {}
	welcome_due = p
	return {}


func answer_name(p: String, choice: String) -> void:
	call_name[p] = choice


## The end of a first meeting: their welcome token, friendship, the Who's
## Who from the mayor. Returns what they say.
func finish_meeting(p: String) -> String:
	welcome_due = ""
	var r := g.content.row("introductions", p) if g.content.has("introductions", p) else {}
	var parts := PackedStringArray()
	if tokens.has(p):
		return ""
	if r.has("token"):
		tokens[p] = true
		var tk: Dictionary = r["token"]
		parts.append(g.content.text(str(tk["text"])))
		if tk.has("item"):
			if g.backpack.add(str(tk["item"]), 1) > 0:
				(g.structures.chests["ranger_station"] as Inventory).add(str(tk["item"]), 1)
		if str(tk.get("flag", "")) == "cubby_key":
			g.favors.give_cubby_key()
	g.town.befriend(p, "introduction")
	if g.town.marked(p, "mayor") and not whos_who:
		whos_who = true
		parts.append(g.content.text("meet_whos_who_given"))
	return "\n\n".join(parts)


## A first meeting is under way, or its welcome is still to be said: cut
## short, it still counts.
func cut_short() -> void:
	if not intro.is_empty():
		_finish_intro_quietly(str(intro["person"]))
	elif welcome_due != "":
		_finish_intro_quietly(welcome_due)


## An introduction left halfway: the highlighted name stands, and the
## welcome token is still given (0.10.36: the question waits for later).
func _finish_intro_quietly(p: String) -> void:
	# Town Talk Spec: cut short, the meeting still counts; the name defaults
	# to "Ranger".
	if not call_name.has(p):
		answer_name(p, "ranger")
	clear_intro()
	var said := finish_meeting(p)
	if said != "":
		g.tell(said.get_slice("\n\n", said.get_slice_count("\n\n") - 1))


## No first meeting is under way.
func clear_intro() -> void:
	intro = {}


## No one's wave balloon is showing.
func clear_last_waver() -> void:
	last_waver = ""


## Each resident's frame: {id, name, met, face, where, token}.
func whos_who_rows() -> Array:
	var out := []
	for r: Dictionary in g.content.rows("townsfolk"):
		var id := str(r["id"])
		var met := g.town.met.has(id)
		var tok := ""
		var icon := ""
		if tokens.has(id) and g.content.has("introductions", id) and g.content.row("introductions", id).has("token"):
			tok = g.content.text(str(g.content.row("introductions", id)["token"]["name"]))
			icon = str(g.content.row("introductions", id)["token"].get("icon", ""))
		out.append({"id": id, "name": str(r["name"]) if met else "", "met": met, "sprite": str(r.get("sprite", "")),
			"where": g.town.where_until(id) if met else "", "token": tok, "token_icon": icon})
	return out


func to_dict() -> Dictionary:
	return {"call_name": call_name.duplicate(), "tokens": tokens.keys(), "welcomed": welcomed, "whos_who": whos_who}


func from_dict(d: Dictionary) -> void:
	new_game()
	call_name = (d["call_name"] as Dictionary).duplicate()
	for k: Variant in d["tokens"]:
		tokens[str(k)] = true
	welcomed = bool(d["welcomed"])
	whos_who = bool(d["whos_who"])


## Nobody met yet, and the welcome still to come.
func new_game() -> void:
	call_name = {}
	tokens = {}
	welcomed = false
	whos_who = false
	intro = {}
	welcome_due = ""
