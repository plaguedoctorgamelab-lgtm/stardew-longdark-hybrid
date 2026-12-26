class_name Convo
extends RefCounted
## Dialog Rework Spec (0.10.27), the parts Town Talk keeps (D9): what a
## conversation shows, and when.
##   They speak first: a right-click never opens a menu.
##   The row: Town Talk's four at most, a favor or job action first and
##     highlighted. Answers come back to the row.
##   Replies: two answers, the light one first and highlighted.
##   One real chat a day; later talks get a short "again" line.
##   Balloons: wave answers float over heads, out in the world, and never
##     need a press.

const ROW_SLOTS := 4     # Town Talk Spec: the row never grows past four

var _s: WeakRef
var person: String = ""            # who the ranger is talking to, or ""
var used: Dictionary = {}          # this conversation's used-up choices
var last_line: String = ""         # what they last said, shown over the row
var counter: String = ""           # 0.10.36: the shop whose counter this talk is at, or ""
var shown: Array = []             # the row last shown, each choice with what it does (not saved)
var balloons: Array = []           # [{who, text, born, life}] (born: seconds of play)
var _clock: float = 0.0            # seconds of play, for balloons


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


func _fill(text: String, p: String = "") -> String:
	var g := s()
	return g.content.fill(text.replace("{ranger}", g.talking._call(p if p != "" else person)))


func tune(key: String) -> Variant:
	return s().tuning.value("dialog." + key)


# --- the conversation ------------------------------------------------------------------

func begin(p: String) -> void:
	person = p
	used = {}
	last_line = ""


func end() -> void:
	person = ""
	counter = ""
	used = {}
	shown = []
	s().ledger.end_talk()


func active() -> bool:
	return person != ""


# --- the row -----------------------------------------------------------------------------

## The row (Town Talk Spec): up to four choices, always in this order; a
## choice that doesn't apply doesn't show.
##   1. The favor step, highlighted.
##   2. One place choice: Shop at their counter, Research with Agnes, or
##      Esme's reading.
##   3. Give… (never highlighted).
##   4. Bye, highlighted when there's no favor step.
func row(p: String) -> Array:
	var g := s()
	var out := []
	var fav := favor_action(p)
	if not fav.is_empty():
		fav["default"] = true
		out.append(fav)
	# Closing time: Shop leaves the row once the shop is shut.
	if counter != "" and g.shops.keeper(counter) == p and g.town.is_open(counter):
		out.append({"id": "shop", "label": _t("ts_shop")})
	elif g.town.marked(p, "archivist"):
		out.append({"id": "research", "label": _t("ts_research")})
	elif g.town.marked(p, "fortune_teller") and g.fortune.open_now() and not g.place.in_town_room() and not g.fortune.read_today():
		out.append({"id": "reading", "label": _t("tt_reading")})
	if not g.talking.gift_options(p).is_empty():
		out.append({"id": "give", "label": _t("ts_give")})
	out.append({"id": "bye", "label": _t("dr_bye"), "default": fav.is_empty()})
	out = out.slice(0, ROW_SLOTS)
	# O4b b3: each choice is an action its owner carries out.
	for c: Dictionary in out:
		c["do"] = [do_of(str(c["id"]))]
	shown = out
	return out


## A choice in the row last shown, or {}.
func shown_choice(id: String) -> Dictionary:
	for c: Dictionary in shown:
		if str(c["id"]) == id:
			return c
	return {}


## What a choice does, as an action (O3a's language, O4b b3): the one
## place a choice's id becomes what its owner carries out. {} for none.
func do_of(id: String) -> Dictionary:
	var head := id.get_slice(":", 0)
	var arg := id.substr(head.length() + 1)
	match head:
		"", "bye":
			return {"kind": "talk_bye"}
		"shop":
			return {"kind": "talk_shop", "place": counter}
		"give":
			return {"kind": "talk_give"} if arg == "" else {"kind": "talk_hand", "item": arg, "thank": true}
		"claim":
			return {"kind": "talk_hand", "item": arg, "claim": true, "thank": true}
		"meet":
			return {"kind": "talk_meet", "favor": arg}
		"fask":
			return {"kind": "talk_ask", "topic": arg}
		"skillbook":
			return {"kind": "talk_skillbook", "book": arg}
		"research", "reading", "errand", "report":
			return {"kind": "talk_" + head}
	return {}


## The one thing that moves a favor or job on with this person, or {}.
## Handing over an item comes first.
func favor_action(p: String) -> Dictionary:
	var g := s()
	if not g.content.has("townsfolk", p):
		return {}
	for o: Dictionary in g.talking.favor_lines(p):
		return {"id": str(o["id"]), "label": str(o["label"]), "favor": true}
	for o: Dictionary in g.talking.favor_menu_lines(p):
		return {"id": str(o["id"]), "label": str(o["label"]), "favor": true}
	if not report_step(p).is_empty():
		return {"id": "report", "label": _t("dr_report"), "favor": true}
	# A company favor's appointment, here and now: the scene.
	var fav := g.ledger.meeting_now_with(p)
	if fav != "":
		for i in (g.jobs.def(fav)["steps"] as Array).size():
			if str(g.jobs.def(fav)["steps"][i]["kind"]) == "spend":
				return {"id": "meet:" + fav, "label": g.jobs.step_label(fav, i).get_slice(" (", 0), "favor": true}
	for o: Dictionary in g.quill.skill_menu_lines(p):
		return {"id": str(o["id"]), "label": str(o["label"]), "favor": true}
	# Hester's story errands: the book handed over.
	if g.quill.errand_due(p):
		return {"id": "errand", "label": _t("tt_errand_" + ("returned" if g.town.marked(p, "archivist") else "friend"), {"name": _first(p)}), "favor": true}
	return {}


## An asking-around favor ready to report: a talk step with this person, no
## topic, open now. {key, i} or {}.
func report_step(p: String) -> Dictionary:
	var g := s()
	for k: String in g.jobs.order:
		if not g.jobs.is_active(k) or str(g.jobs.def(k)["type"]) != "townsfolk":
			continue
		var steps: Array = g.jobs.def(k)["steps"]
		for i in steps.size():
			var stp: Dictionary = steps[i]
			if str(stp["kind"]) != "talk_to" or str(stp.get("person", "")) != p or stp.has("topic"):
				continue
			if bool(g.jobs.step_checks.check(k, i)["done"]) or (not g.jobs._earlier_done(k, i) and not g.jobs._any_order_ok(g.jobs.def(k), i)):
				continue
			return {"key": k, "i": i}
	return {}


# --- Ask about ---------------------------------------------------------------------------


# --- again lines ---------------------------------------------------------------------------

## A short "again" line in their voice, fitting the hour, weather and place.
func again_line(p: String) -> String:
	var g := s()
	var fit := []
	for r: Dictionary in g.content.rows("again_lines"):
		if str(r["person"]) != p or not _fits(r):
			continue
		fit.append(r)
	if fit.is_empty():
		return _fill(_t("dr_again_any"), p)
	return _fill(_said(g.ledger.pick_line(fit)), p)


## A line picked is a line said: noted in the one memory; its text.
func _said(r: Dictionary) -> String:
	s().ledger.note_said("line:" + str(r["id"]))
	return str(r["text"])


## Conditions a line can carry: time (morning, afternoon, evening), weather
## (rain, snow, fog, storm, clear), season, where (indoors, outdoors).
func _fits(r: Dictionary) -> bool:
	var g := s()
	if r.has("time") and g.town.day_part(g.clock.minute) != str(r["time"]):
		return false
	if r.has("weather") and not g.current_weather().begins_with(str(r["weather"])):
		return false
	if r.has("season") and g.clock.season_name().to_lower() != str(r["season"]):
		return false
	if r.has("where"):
		var inside := g.place.in_town_room()
		if (str(r["where"]) == "indoors") != inside:
			return false
	return true


# --- replies ---------------------------------------------------------------------------------

## A chat reply's two answers, the light one first and highlighted. Nothing
## that commits the ranger (romance) is ever the default.
static func reply_options(replies: Array) -> Array:
	var opts := []
	var def := 0
	for i in replies.size():
		if bool((replies[i] as Dictionary).get("default", false)):
			def = i
	if replies.size() > def and str((replies[def] as Dictionary).get("sets", "")) == "romancing":
		for i in replies.size():
			if str((replies[i] as Dictionary).get("sets", "")) != "romancing":
				def = i
				break
	var order := [def]
	for i in replies.size():
		if i != def:
			order.append(i)
	for i: int in order.slice(0, 2):
		var a: Dictionary = replies[i]
		opts.append({"id": str(a["label"]), "label": "\"" + str(a["label"]) + "\"", "default": i == def})
	return opts


# --- Spend time -----------------------------------------------------------------------------

## Two ways to respond in a beat: the one this person warms to most first
## and highlighted, and one the beat chooses (spend_time beats).
func spend_options(p: String, beat: int) -> Array:
	var g := s()
	var r: Dictionary = g.content.row("spend_time", p) if g.content.has("spend_time", p) else {}
	var pair: Array = []
	var beats: Array = r.get("beats", [])
	if not beats.is_empty():
		pair = beats[beat % beats.size()]
	if pair.size() < 2:
		var likes: Array = r.get("likes", ["listen"])
		var other := Talking.RESPONSES.filter(func(x: String) -> bool: return not likes.has(x))
		pair = [likes[0] if not likes.is_empty() else "listen", other[beat % other.size()] if not other.is_empty() else "ask"]
	return [{"id": str(pair[0]), "label": _t("st_resp_" + str(pair[0])), "default": true}, {"id": str(pair[1]), "label": _t("st_resp_" + str(pair[1]))}]


# --- invitations --------------------------------------------------------------------------------


# --- gifts ---------------------------------------------------------------------------------------


# --- balloons ---------------------------------------------------------------------------------

## A quick line floats over someone's head and fades. Cut to the length.
func balloon(who: String, text: String) -> void:
	if who == "" or text == "":
		return
	text = text.strip_edges()
	var most := int(tune("balloon_chars"))
	if text.length() > most:
		text = text.substr(0, most - 1).strip_edges() + "…"
	balloons = balloons.filter(func(b: Dictionary) -> bool: return str(b["who"]) != who)
	var life := float(tune("balloon_seconds")) + float(tune("balloon_per_word")) * float(text.split(" ").size())
	balloons.append({"who": who, "text": text, "born": _clock, "life": life})


## A line from balloon_lines (kind: wave, hello, call, later, busy).
func balloon_line(p: String, kind: String) -> String:
	var g := s()
	var fit := []
	for r: Dictionary in g.content.rows("balloon_lines"):
		if str(r["person"]) == p and str(r["kind"]) == kind and _fits(r):
			fit.append(r)
	if fit.is_empty():
		var k := "dr_balloon_" + kind
		return _fill(_t(k, {"name": _first(p)}), p) if g.content.has("text", k) else ""
	return _fill(_said(g.ledger.pick_line(fit)), p)


## Balloons showing now: [{who, text, age, life}].
func shown_balloons() -> Array:
	var out := []
	for b: Dictionary in balloons:
		out.append({"who": b["who"], "text": b["text"], "age": _clock - float(b["born"]), "life": b["life"]})
	return out


# --- each frame ------------------------------------------------------------------------------

func update(delta: float) -> void:
	_clock += delta
	balloons = balloons.filter(func(b: Dictionary) -> bool: return _clock - float(b["born"]) < float(b["life"]))


# --- saving ------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {}


func from_dict(_d: Dictionary) -> void:
	end()
	balloons = []


func new_game() -> void:
	end()
	balloons = []


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## What they last said, shown over the row.
func set_last_line(text: String) -> void:
	last_line = text


## The shop whose counter this talk is at, or "".
func set_counter(place: String) -> void:
	counter = place
