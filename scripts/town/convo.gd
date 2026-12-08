class_name Convo
extends RefCounted
## Dialog Rework Spec (0.10.27): how a conversation plays. Everything the
## Talking and Favors Spec built stays underneath (topics, favors, hearts,
## Spend time, the grapevine); this decides what shows, and when.
##   They speak first: a right-click never opens a menu.
##   The row: at most three choices. A favor or job action first and
##     highlighted; Ask about…; one situational choice (Tell, Got a minute?,
##     Invite…) or Bye. Answers come back to the row.
##   Ask about: three lines, never more: the best topic, "Seen anything odd
##     lately?" and "Something else…" (the notebook's Topics page).
##   Replies: two answers, the light one first and highlighted.
##   One real chat a day; later talks get a short "again" line.
##   Balloons: wave answers, passing hellos, calls and overheard chatter
##     float over heads, out in the world, and never need a press.

const MAX_CHOICES := 3   # a list in the talk box: three at most
const ROW_SLOTS := 6     # 0.10.36: the row's slots (Townsfolk Talk Spec)

var _s: WeakRef
var person: String = ""            # who the ranger is talking to, or ""
var chatted: Dictionary = {}       # person -> the day of their real chat
var used: Dictionary = {}          # this conversation's used-up choices: "spend", "tell"
var last_line: String = ""         # what they last said, shown over the row
var counter: String = ""           # 0.10.36: the shop whose counter this talk is at, or ""
var balloons: Array = []           # [{who, text, born, life, call}] (born: seconds of play)
var overheard: Dictionary = {}     # group id -> absolute minute it last played
var _chatter: Array = []           # lines still to float: [{who, text, at}]
var _clock: float = 0.0            # seconds of play, for balloons
var _chatter_wait: float = 0.0
var _invite: Dictionary = {}       # an invitation they've suggested: {activity, offset}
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


func _now() -> int:
	return _day() * 1440 + s().clock.minute


func _fill(text: String, p: String = "") -> String:
	var g := s()
	return g.content.fill(text.replace("{ranger}", g.meet._call(p if p != "" else person)))


func tune(key: String) -> Variant:
	return s().tuning.value("dialog." + key)


# --- the conversation ------------------------------------------------------------------

func begin(p: String) -> void:
	person = p
	used = {}
	last_line = ""
	_invite = {}


func end() -> void:
	person = ""
	counter = ""
	used = {}
	_invite = {}


func active() -> bool:
	return person != ""


## Whether today's real chat with someone has happened.
func chatted_today(p: String) -> bool:
	return int(chatted.get(p, -1)) == _day()


func mark_chatted(p: String) -> void:
	chatted[p] = _day()


# --- the row -----------------------------------------------------------------------------

## Townsfolk Talk Spec (0.10.36): the row under the box, the same slots in
## the same order every time; an empty slot doesn't show:
##   the favor step (highlighted), named as on the clipboard; Shop, at their
##   counter; Ask…; Give… (carrying something they'd take); Spend time
##   (once a day; Invite and Tell are inside it); Bye.
func row(p: String) -> Array:
	var g := s()
	var out := []
	var fav := favor_action(p)
	if not fav.is_empty():
		fav["default"] = true
		out.append(fav)
	if counter != "" and g.shops.keeper(counter) == p:
		out.append({"id": "shop", "label": _t("ts_shop"), "default": fav.is_empty()})
	# Simple Talk (0.10.38): favor step, Shop, Give…, Bye (Agnes keeps her
	# research).
	if g.simple_talk():
		if p == "agnes":
			out.append({"id": "research", "label": _t("ts_research")})
		if not g.gift_options(p).is_empty():
			out.append({"id": "give", "label": _t("ts_give")})
		out.append({"id": "bye", "label": _t("dr_bye")})
		return _one_default(out, ROW_SLOTS)
	out.append({"id": "ask", "label": _t("ts_ask")})
	if not g.gift_options(p).is_empty():
		out.append({"id": "give", "label": _t("ts_give")})
	if not spend_menu(p).is_empty():
		out.append({"id": "spendmenu", "label": _t("ts_spend")})
	out.append({"id": "bye", "label": _t("dr_bye")})
	return _one_default(out, ROW_SLOTS)


## What Spend time offers: walk together, make a plan, tell them about
## something, Agnes's research. [] when nothing.
func spend_menu(p: String) -> Array:
	var g := s()
	var out := []
	if not used.has("spend") and int(g.slow.spent.get(p, -1)) != _day():
		out.append({"id": "spend", "label": _t("ts_walk")})
	if g.town.hearts(p) >= g.tuning.integer("slow.invite_hearts") and off_work_soon(p) and not invite_list(p).is_empty():
		out.append({"id": "invite", "label": _t("ts_plan")})
	var st := fresh_story(p) if not used.has("tell") else ""
	if st != "":
		out.append({"id": "tell:" + st, "label": _t("dr_tell", {"name": _first(p), "story": _story_name(st)})})
	if not out.is_empty():
		out.append({"id": "", "label": _t("ts_back")})
	return _one_default(out, ROW_SLOTS)


## Exactly one highlighted: the one marked, else the first.
static func _one_default(opts: Array, cap: int = MAX_CHOICES) -> Array:
	var found := false
	for o: Dictionary in opts:
		if bool(o.get("default", false)) and not found:
			found = true
		else:
			o.erase("default")
	if not found and not opts.is_empty():
		(opts[0] as Dictionary)["default"] = true
	return opts.slice(0, cap)


## The one thing that moves a favor or job on with this person, or {}.
## Handing over an item comes first.
func favor_action(p: String) -> Dictionary:
	var g := s()
	if not g.content.has("townsfolk", p):
		return {}
	for o: Dictionary in g.favor_lines(p):
		return {"id": str(o["id"]), "label": str(o["label"]), "favor": true}
	for o: Dictionary in g.talking.favor_menu_lines(p):
		return {"id": str(o["id"]), "label": str(o["label"]), "favor": true}
	if not report_step(p).is_empty():
		return {"id": "report", "label": _t("dr_report"), "favor": true}
	for o: Dictionary in g.quill.skill_menu_lines(p):
		return {"id": str(o["id"]), "label": str(o["label"]), "favor": true}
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
			if bool(g.jobs.check(k, i)["done"]) or (not g.jobs._earlier_done(k, i) and not g.jobs._any_order_ok(g.jobs.def(k), i)):
				continue
			return {"key": k, "i": i}
	return {}


## The single best situational choice, by the row_choices priorities, or {}.
func situational(p: String) -> Dictionary:
	var g := s()
	var rows := g.content.rows("row_choices").duplicate()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["priority"]) < int(b["priority"]))
	for r: Dictionary in rows:
		var id := str(r["id"])
		match id:
			"tell":
				if used.has("tell"):
					continue
				var st := fresh_story(p)
				if st != "":
					return {"id": "tell:" + st, "label": _t("dr_tell", {"name": _first(p), "story": _story_name(st)})}
			"spend":
				if used.has("spend") or int(g.slow.spent.get(p, -1)) == _day():
					continue
				return {"id": "spend", "label": _t("dr_spend")}
			"invite":
				if g.town.hearts(p) < g.tuning.integer("slow.invite_hearts") or not off_work_soon(p):
					continue
				if invite_list(p).is_empty():
					continue
				return {"id": "invite", "label": _t("dr_invite")}
			"research_ready":
				if p == "agnes" and not g.archive.request.is_empty() and g.archive.ready():
					return {"id": "research", "label": _t("hs_research")}
			"research":
				if p == "agnes" and g.archive.request.is_empty() and not g.archive.options().is_empty():
					return {"id": "research", "label": _t("hs_research")}
	return {}


## The freshest story this person cares about that they haven't been told.
func fresh_story(p: String) -> String:
	var g := s()
	g.talking.update_stories()
	var best := ""
	var best_day := -1
	for r: Dictionary in g.content.rows("stories"):
		var id := str(r["id"])
		if not g.talking.stories.has(id) or g.talking.told.has(id + ":" + p):
			continue
		if not (r.get("cares", []) as Array).has(p):
			continue
		if int(g.talking.stories[id]) > best_day:
			best_day = int(g.talking.stories[id])
			best = id
	return best


func _story_name(id: String) -> String:
	var r := s().content.row("stories", id)
	var n := _t(str(r["name"]))
	return n.substr(0, 1).to_lower() + n.substr(1) if n.length() > 1 else n


## Off work, or nearly: not behind their counter, or done within the hour.
func off_work_soon(p: String) -> bool:
	var g := s()
	if g.wellbeing.is_day_off() or not g.slow.busy(p):
		return true
	var soon := g.clock.minute + int(tune("invite_soon_minutes"))
	return str(g.town.answer(p, mini(soon, 1439))["activity"]) != "work"


# --- Ask about ---------------------------------------------------------------------------

## Three lines, never more: the best topic now, "Seen anything odd lately?",
## "Something else…".
func ask_list(p: String) -> Array:
	var g := s()
	g.talking.update_topics()
	var out := []
	var best := best_topic(p)
	if best != "":
		var favor := _is_favor_topic(p, best)
		out.append({"id": best, "label": _t("dr_ask_topic", {"topic": g.talking.topic_name(best)}), "favor": favor, "default": true})
	out.append({"id": "q_odd", "label": _t("dr_ask_odd")})
	# 0.10.36: Agnes's research lives in Ask….
	if p == "agnes" and ((not g.archive.request.is_empty() and g.archive.ready()) or (g.archive.request.is_empty() and not g.archive.options().is_empty())):
		out.append({"id": "research", "label": _t("ts_research")})
	out.append({"id": "else", "label": _t("dr_ask_else")})
	return _one_default(out, 4)


func _is_favor_topic(p: String, topic: String) -> bool:
	for e: Dictionary in s().talking._favor_asks(p):
		if str(e["topic"]) == topic:
			return true
	return false


## A waiting favor topic; else the topic they have most to say about that
## the ranger hasn't asked them yet; else the newest they have anything on.
func best_topic(p: String) -> String:
	var g := s()
	var tk: Talking = g.talking
	for e: Dictionary in tk._favor_asks(p):
		return str(e["topic"])
	var counts := {}
	for r: Dictionary in g.content.rows("topic_answers"):
		if str(r["person"]) != p or r.has("favor"):
			continue
		var tp := str(r["topic"])
		if not tk.topics.has(tp) or tp in ["q_how", "q_good", "q_odd"] or tp == "p_" + p:
			continue
		if r.has("cond") and not tk._cond(str(r["cond"])):
			continue
		counts[tp] = int(counts.get(tp, 0)) + 1
	var best := ""
	var most := 0
	var newest := ""
	var newest_day := -1
	for tp: String in counts:
		if int(counts[tp]) > most and not tk.asked.has(p + ":" + tp):
			most = int(counts[tp])
			best = tp
		if int(tk.topics[tp]) > newest_day:
			newest_day = int(tk.topics[tp])
			newest = tp
	return best if best != "" else newest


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
	rng.seed = hash([g.seed_value, p, _now() / 30])
	return _fill(str(fit[rng.randi() % fit.size()]["text"]), p)


## Conditions a line can carry: time (morning, afternoon, evening), weather
## (rain, snow, fog, storm, clear), season, where (indoors, outdoors).
func _fits(r: Dictionary) -> bool:
	var g := s()
	if r.has("time"):
		var m := g.clock.minute
		var t := "morning" if m < 720 else ("afternoon" if m < 1050 else "evening")
		if str(r["time"]) != t:
			return false
	if r.has("weather") and not g.current_weather().begins_with(str(r["weather"])):
		return false
	if r.has("season") and g.clock.season_name().to_lower() != str(r["season"]):
		return false
	if r.has("where"):
		var inside := g.in_town_room()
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
		var other := SlowTime.RESPONSES.filter(func(x: String) -> bool: return not likes.has(x))
		pair = [likes[0] if not likes.is_empty() else "listen", other[beat % other.size()] if not other.is_empty() else "ask"]
	return [{"id": str(pair[0]), "label": _t("st_resp_" + str(pair[0])), "default": true}, {"id": str(pair[1]), "label": _t("st_resp_" + str(pair[1]))}]


## "Sure, walk with me": a free person's yes.
func spend_yes(p: String) -> String:
	var k := "dr_spend_yes_" + p
	return _fill(_t(k) if s().content.has("text", k) else _t("dr_spend_yes_any"), p)


# --- invitations --------------------------------------------------------------------------------

## At most three activities that suit this person and today, theirs first.
func invite_list(p: String) -> Array:
	var g := s()
	var all := g.slow.invite_options(p)
	var order: Array = []
	if g.content.has("invite_first", p):
		order = g.content.row("invite_first", p)["order"]
	var out := []
	var trip_done := false
	var pick := func(o: Dictionary) -> void:
		var act := str(o["id"])
		var base := act.get_slice(":", 0) if act.begins_with("park_trip:") else act
		if base == "park_trip":
			if trip_done:
				return
			trip_done = true
		if g.ledger.next_good_day(p, base, _day()) < 0:
			return
		if out.size() < MAX_CHOICES and not out.any(func(x: Dictionary) -> bool: return str(x["id"]) == act):
			out.append({"id": act, "label": str(o["label"])})
	for want: String in order:
		for o: Dictionary in all:
			var act := str(o["id"])
			if act == want or act.begins_with(want + ":"):
				pick.call(o)
	for o: Dictionary in all:
		pick.call(o)
	if not out.is_empty():
		(out[0] as Dictionary)["default"] = true
	return out


## They suggest the time themselves: the first day it can happen. Returns
## their line, and remembers the suggestion for "Sounds good".
func suggest(p: String, activity: String) -> String:
	var g := s()
	var base := activity.get_slice(":", 0) if activity.begins_with("park_trip:") else activity
	var day := g.ledger.next_good_day(p, base, _day())
	if day < 0:
		_invite = {}
		return _fill(_t("te_no_day", {"name": _first(p)}), p)
	_invite = {"activity": activity, "offset": day - _day()}
	var a := g.content.row("invitations", base)
	var when := _t("dr_today") if day == _day() else (_t("dr_tomorrow") if day == _day() + 1 else g.content.text("day_" + Town.DAYS[posmod(day, 7)]))
	var k := "dr_inv_suggest_" + p
	return _fill(_t(k if g.content.has("text", k) else "dr_inv_suggest_any", {"day": when, "time": GameClock.time_of(int(a.get("at", 1080))), "what": _t(str(a["name"])).to_lower()}), p)


func suggestion() -> Dictionary:
	return _invite


# --- gifts ---------------------------------------------------------------------------------------

## Whether holding this item and right-clicking someone gives it: never a
## tool or a favor item, never something a favor wants of them, never
## something they'd turn down.
func giftable(p: String, item: String) -> bool:
	var g := s()
	if item == "" or not g.content.has("items", item) or not g.content.has("townsfolk", p) or not g.town.met.has(p):
		return false
	var kind := str(g.content.row("items", item).get("kind", ""))
	if kind in (tune("never_gift") as Array):
		return false
	if not g.jobs.wants(p, item).is_empty():
		return false
	var o := g.favors.owner_of(item)
	if not o.is_empty() and not bool(o.get("taken", true)):
		return false
	if kind in ["book", "romance"]:
		return true
	return g.town.taste(p, item) != "no"


# --- balloons ---------------------------------------------------------------------------------

## A quick line floats over someone's head and fades. Cut to the length.
func balloon(who: String, text: String, call: bool = false) -> void:
	if who == "" or text == "":
		return
	text = text.strip_edges()
	var most := int(tune("balloon_chars"))
	if text.length() > most:
		text = text.substr(0, most - 1).strip_edges() + "…"
	balloons = balloons.filter(func(b: Dictionary) -> bool: return str(b["who"]) != who)
	var life := float(tune("balloon_seconds")) + float(tune("balloon_per_word")) * float(text.split(" ").size())
	balloons.append({"who": who, "text": text, "born": _clock, "life": life, "call": call})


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
	rng.seed = hash([g.seed_value, p, kind, _now() / 60])
	return _fill(str(fit[rng.randi() % fit.size()]["text"]), p)


## Balloons showing now: [{who, text, call, age}].
func shown_balloons() -> Array:
	var out := []
	for b: Dictionary in balloons:
		out.append({"who": b["who"], "text": b["text"], "call": b["call"], "age": _clock - float(b["born"]), "life": b["life"]})
	return out


# --- each frame ------------------------------------------------------------------------------

func update(delta: float) -> void:
	_clock += delta
	balloons = balloons.filter(func(b: Dictionary) -> bool: return _clock - float(b["born"]) < float(b["life"]))
	var g := s()
	if not g.in_town or g.in_town_room():
		_chatter.clear()
		return
	# Overheard chatter, a line at a time.
	if not _chatter.is_empty():
		_chatter_wait -= delta
		if _chatter_wait <= 0.0:
			var ln: Dictionary = _chatter.pop_front()
			if g.town.shown(str(ln["who"])):
				balloon(str(ln["who"]), str(ln["text"]))
			_chatter_wait = float(tune("chatter_gap_seconds"))
		return
	_chatter_wait -= delta
	if _chatter_wait <= 0.0:
		_chatter_wait = 1.0
		_maybe_chatter()


## A group standing together near the ranger talks among themselves: two
## to four balloon lines, once per group per game hour.
func _maybe_chatter() -> void:
	var g := s()
	if g.festivals.active != "" or active() or g.simple_talk():
		return
	var reach := float(tune("chatter_reach_tiles"))
	for r: Dictionary in g.content.rows("overheard_chatter"):
		var gid := str(r["group"])
		if _now() - int(overheard.get(gid, -99999)) < int(tune("chatter_repeat_minutes")):
			continue
		var who: Array = r["people"]
		if not _together(who, reach):
			continue
		if not _fits(r):
			continue
		overheard[gid] = _now()
		for ln: Array in r["lines"]:
			_chatter.append({"who": str(ln[0]), "text": _fill(str(ln[1]), str(ln[0]))})
		_chatter_wait = 0.0
		return


## Everyone in the group out, standing still, close together, and the ranger
## within reach of them.
func _together(who: Array, reach: float) -> bool:
	var g := s()
	var centre := Vector2.ZERO
	for p: String in who:
		if not g.town.people.has(p) or not g.town.shown(p) or not (g.town.people[p]["path"] as Array).is_empty() or g.life.cast.has(p):
			return false
		centre += g.town.people[p]["pos"] as Vector2
	centre /= float(who.size())
	for p: String in who:
		if (g.town.people[p]["pos"] as Vector2).distance_to(centre) > float(tune("chatter_group_tiles")):
			return false
	return g.town_pos.distance_to(centre) <= reach


## Every chatter row's lines, for tests and the sample sheet.
func chatter_rows() -> Array:
	return s().content.rows("overheard_chatter")


# --- saving ------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"chatted": chatted.duplicate(), "overheard": overheard.duplicate()}


func from_dict(d: Dictionary) -> void:
	chatted = {}
	for k: String in d.get("chatted", {}):
		chatted[k] = int(d["chatted"][k])
	overheard = {}
	for k: String in d.get("overheard", {}):
		overheard[k] = int(d["overheard"][k])
	end()
	balloons = []
	_chatter = []


func new_game() -> void:
	from_dict({})
