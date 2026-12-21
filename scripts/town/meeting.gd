class_name Meeting
extends RefCounted
## Meeting people (Town Talk Spec).
##   The wave (F): whoever the ranger faces, up to about half a screen away,
##     answers in a balloon and waits where they are (the wait is the
##     ledger's). Someone due at work waves back and keeps walking.
##   The one sign, "!": read from their list in the ledger, never stored.
##   The welcome: Mayor Pruitt waits by the town sign the first time, and
##     gives the ranger the Who's Who.
##   First meetings: who they are, their name for the ranger, their token.

var _s: WeakRef
var call_name: Dictionary = {}     # person -> "first" or "ranger", chosen at the introduction
var tokens: Dictionary = {}        # person -> true: their welcome token was given
var welcomed: bool = false         # the mayor's welcome has happened
var whos_who: bool = false         # the Who's Who is in the notebook
var intro: Dictionary = {}         # a first meeting under way: {person, step} (not saved)
var welcome_due: String = ""       # a first meeting just ended at the name: their welcome is said next (not saved)
var ui_busy: bool = false          # set by the game each frame: a menu, talk or card is open
var waved_back: Dictionary = {}    # person -> the moment (ms) they waved back, for the picture
var last_waver: String = ""        # who answered the last wave, in a balloon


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

## F: wave. Returns what they say back, in a balloon over their head
## ("" for nothing). A wave is a hello, not a talk: no friendship, and the
## day's chat is still to come.
func wave() -> String:
	var g := s()
	if g.in_town_room():
		return _t("meet_wave_nobody")
	if g.in_town:
		var p := facing_person(g.tuning.num("meet.wave_reach_tiles"))
		if p == "":
			return _t("meet_wave_nobody")
		waved_back[p] = Time.get_ticks_msec()
		last_waver = p
		var wait := g.tuning.integer("meet.wave_wait_minutes")
		var work := _due_at_work(p, wait)
		if work != "":
			# A shop never opens late because of a wave.
			return _t("tt_on_my_way", {"place": work})
		g.ledger.wait_until(p, now() + wait)
		_face_ranger(p)
		return g.convo.balloon_line(p, "wave") if g.convo.balloon_line(p, "wave") != "" else _wave_line(p)
	if not g.is_indoors():
		return _wave_visitors()
	return ""


## F in the park: the nearest party waves back, and their visit is a little
## better. Kids wave harder. (O4b b1: the one wave, from Talking.)
func _wave_visitors() -> String:
	var g := s()
	var best := {}
	var best_d := g.tuning.num("meet.wave_reach_tiles")
	for p: Dictionary in g.park.parties:
		var d := (p["pos"] as Vector2).distance_to(g.outdoor_pos)
		if d < best_d and str(p.get("state", "")) != "gone":
			best = p
			best_d = d
	if best.is_empty():
		return _t("meet_wave_nobody")
	if not bool(best.get("waved", false)):
		best["waved"] = true
		best["mood"] = int(best["mood"]) + g.tuning.integer("talk.wave_mood")
		g.talking.note_visitor_wave()
	var kids := str(best["kind"]) in ["family", "scouts"]
	return _t("vis_wave_kids" if kids else "vis_wave", {"party": g.park.party_name(best)})


## The place they keep, if they're due to open it within `minutes`; "".
func _due_at_work(p: String, minutes: int) -> String:
	var g := s()
	var here := g.town.routine_place(p)
	for m in range(g.clock.minute + 10, mini(g.clock.minute + minutes + 1, 1440), 10):
		var at := g.town.routine_place(p, m)
		if at != here and g.content.has("town_places", at) and g.shops.keepers_of(at).has(p):
			return str(g.content.row("town_places", at).get("name", at))
	return ""


## The townsperson the ranger faces, nearest first, within reach, outdoors
## (Town's one finder, facing).
func facing_person(reach: float) -> String:
	var g := s()
	return g.town.person_near(g.town_pos, reach, "", Vector2(g.facing_vector()))


func _wave_line(p: String) -> String:
	var g := s()
	var key := "meet_wave_" + p
	if g.content.has("text", key):
		return _t(key, {"name": _first(p)})
	return _t("meet_wave_any", {"name": _first(p)})


func _face_ranger(p: String) -> void:
	var g := s()
	var d: Vector2 = g.town_pos - (g.town.people[p]["pos"] as Vector2)
	g.town.face(p, Town._facing_of(d))


func _near(p: String, tiles: float) -> bool:
	var g := s()
	return g.town.people.has(p) and (g.town.people[p]["pos"] as Vector2).distance_to(g.town_pos) <= tiles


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
	if call_name.has(p):
		return str(call_name[p]) == "first"
	return g.people.uses_first_name(p)


func on_enter_town() -> void:
	pass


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
	g.town.stand("lyle", g.town_pos + Vector2(1.2, -0.4))
	g.ledger.wait_until("lyle", now() + g.tuning.integer("meet.wave_wait_minutes"))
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


## After a first meeting's line: its next beat, as a choice for the game to
## show ({} when it's over). Beat 2 is the ranger's name (Esme already knows
## it); then their welcome token.
func next_intro() -> Dictionary:
	var g := s()
	if intro.is_empty():
		return {}
	var p := str(intro["person"])
	var r := g.content.row("introductions", p)
	if str(intro["step"]) == "name":
		intro["step"] = "token"
		if g.ranger_name != "" and p != "esme":
			return {"kind": "intro_name:" + p, "title": _t(str(r.get("ask_name", "meet_ask_name")), {"name": _first(p)}),
				"options": [{"id": "first", "label": _t("meet_name_first", {"first": g.ranger_name})}, {"id": "ranger", "label": _t("meet_name_ranger")}]}
		call_name[p] = "first" if p == "esme" and g.ranger_name != "" else "ranger"
	intro = {}
	welcome_due = p
	return {}


func answer_name(p: String, choice: String) -> void:
	call_name[p] = choice


## The end of a first meeting: their welcome token, friendship, the Who's
## Who from the mayor. Returns what they say.
func finish_meeting(p: String) -> String:
	var g := s()
	welcome_due = ""
	var r := g.content.row("introductions", p) if g.content.has("introductions", p) else {}
	var parts := PackedStringArray()
	if tokens.has(p):
		return ""
	if r.has("token"):
		tokens[p] = true
		var tk: Dictionary = r["token"]
		parts.append(_t(str(tk["text"])))
		if tk.has("item"):
			if g.backpack.add(str(tk["item"]), 1) > 0:
				(g.structures.chests["ranger_station"] as Inventory).add(str(tk["item"]), 1)
		if str(tk.get("flag", "")) == "cubby_key":
			g.favors.give_cubby_key()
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
	return {"call_name": call_name.duplicate(), "tokens": tokens.keys(), "welcomed": welcomed, "whos_who": whos_who}


## Loads. Older saves' coming-over, wave and question state is dropped; a
## thank-you still due moves to the ledger's list (legacy_thanks).
var legacy_thanks: Array = []


func from_dict(d: Dictionary) -> void:
	call_name = (d.get("call_name", {}) as Dictionary).duplicate()
	tokens = {}
	for k: Variant in d.get("tokens", []):
		tokens[str(k)] = true
	legacy_thanks = []
	var last: Dictionary = d.get("last_talk", {})
	for k: String in d.get("thanks", {}):
		if int(d["thanks"][k]) > int(last.get(k, -1)):
			legacy_thanks.append(k)
	# A save from before the welcome: the ranger has been to town already.
	welcomed = bool(d.get("welcomed", not d.is_empty()))
	whos_who = bool(d.get("whos_who", not d.is_empty()))
	intro = {}
	welcome_due = ""


func new_game() -> void:
	from_dict({})
	welcomed = false
	whos_who = false


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## No first meeting is under way.
func clear_intro() -> void:
	intro = {}


## No one's wave balloon is showing.
func clear_last_waver() -> void:
	last_waver = ""


## The game says each frame whether a menu, talk or card is open.
func set_ui_busy(busy: bool) -> void:
	ui_busy = busy
