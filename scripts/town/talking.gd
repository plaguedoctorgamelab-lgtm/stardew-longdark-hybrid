class_name Talking
extends RefCounted
## Talking and Favors spec, stage 3: talking. Talking to someone opens a
## small choice, never a dialogue tree: Chat, Ask about…, Tell about…,
## Give…. Everything is in the person's own voice, and no answer is wrong.
##   Topics: places, people, odd things and things mentioned, collected in
##     the notebook as the ranger plays.
##   Ask about: anyone can be asked about any topic, each their own take; a
##     favor's talk steps are asked about, and the step ticks.
##   Tell about: park stories and the ranger's own life, told proudly; the
##     right person gives something back.
##   The grapevine: what happens in public spreads over a day or two, from
##     the Percolator, and Bev gets it slightly wrong. People remember what
##     they're told. Nothing private is spilled.
##   Rumors that narrow: what people say about a place draws a circle on
##     the map, sized by how reliable they are; overlapping circles narrow.
##   The Humdrum Gazette: a weekly page on Sundays.
##   Park visitors: a wave, and a ranger question or two.

var _s: WeakRef
var topics: Dictionary = {}        # topic id -> day it joined the notebook
var asked: Dictionary = {}         # "person:topic" -> day last asked
var said: Dictionary = {}          # answer or line id -> day last said (no repeats within a season)
var stories: Dictionary = {}       # story id -> day earned
var told: Dictionary = {}          # "story:person" -> day told
var news: Array = []               # [{id, event, day, args}]: public happenings spreading
var heard: Dictionary = {}         # "news id:person" -> true: they've brought it up
var news_day: Dictionary = {}      # 0.10.33 (#147): person -> the day they last told you news; the "..." comes down till tomorrow
var memory_said: Dictionary = {}   # memory line id -> true
var circles: Dictionary = {}       # topic -> [{who, x, y, r}]: rumor circles on the map
var narrowed: Dictionary = {}      # topic -> {x, y, r}: the overlap of its circles
var gazettes: Array = []           # [{week, items: [text]}]
var gazette_unread: bool = false
var week_deeds: Array = []         # this week's park deeds, for the Gazette
var visitors_week: Dictionary = {"waves": 0, "good": 0}
var party_q: Dictionary = {}       # party id -> question id, or "" once asked
var _q_told: Dictionary = {}       # party id -> true once they've said they have a question
var _q_wait: float = 0.0
var flags: Dictionary = {}         # what the ranger has done that makes a story: lost_found, friend, book
var first_snow: Dictionary = {}    # year -> the day of that winter's first snow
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


func _fill(text: String) -> String:
	# 0.10.35: "Books are restless in {season}" came out raw.
	if text.contains("{season}"):
		text = text.replace("{season}", s().clock.season_name())
	return s().content.fill(text)


# --- the menu ------------------------------------------------------------------------

## What can be said to someone now: favor things first, then Chat, Ask
## about…, Tell about… (with a story to tell) and Give… (with a gift held).
func menu(person: String) -> Array:
	var g := s()
	var out := []
	if not g.content.has("townsfolk", person):
		return [{"id": "chat"}]
	out.append_array(g.visit.favor_lines(person))
	out.append_array(favor_menu_lines(person))
	out.append({"id": "chat", "label": _t("talk_chat")})
	out.append({"id": "ask", "label": _t("talk_ask")})
	if not tell_options(person).is_empty():
		out.append({"id": "tell", "label": _t("talk_tell")})
	if not g.visit.gift_options(person).is_empty():
		out.append({"id": "give", "label": _t("talk_give_menu")})
	return out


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
	c.register("talk", "talking", func(a: String) -> bool: return flags.has(a))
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

## The things this person can be asked about: a favor's question first
## (marked), the three that are always there, then every topic held.
##
## 0.10.17 (tracker #117): the list was every topic at once, forty and more,
## and a favor's question was easy to miss among look-alikes (tracker #112).
## Now: the favor's questions, the three always there, things someone has
## mentioned, then a row each for places, people and odd things, which open
## their own short lists (kind given).
func ask_options(person: String, kind: String = "") -> Array:
	var g := s()
	var out := []
	var seen := {}
	if kind == "":
		for e: Dictionary in _favor_asks(person):
			out.append({"id": str(e["topic"]), "label": _t("ask_favor_line", {"name": topic_name(str(e["topic"])), "favor": str(g.jobs.def(str(e["key"]))["name"])}), "favor": true})
			seen[str(e["topic"])] = true
		for q: String in ["q_how", "q_good", "q_odd"]:
			out.append({"id": q, "label": topic_name(q)})
	var counts := {}
	for id: String in known_topics():
		if seen.has(id) or id in ["q_how", "q_good", "q_odd"] or id == "p_" + person:
			continue
		var k := str(g.content.row("topics", id).get("kind", "mentioned"))
		if k == "always":
			k = "mentioned"
		if kind == "" and k in ASK_GROUPS:
			counts[k] = int(counts.get(k, 0)) + 1
			continue
		if kind != "" and k != kind:
			continue
		out.append({"id": id, "label": topic_name(id)})
	for k: String in ASK_GROUPS:
		if counts.has(k):
			out.append({"id": "more:" + k, "label": _t("ask_more_" + k, {"n": counts[k]})})
	out.append({"id": "", "label": _t("talk_bye")})
	return out


## The kinds of topic that wait behind their own row in the Ask list.
const ASK_GROUPS := ["place", "person", "odd", "book"]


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


## Asks someone about a topic: their own take, in a line or two. What it
## gives (a topic, a rumor circle, a favor's step) happens here.
func ask(person: String, topic: String) -> String:
	var g := s()
	var key := person + ":" + topic
	# A favor's exchange first.
	g.weird.on_ask(person, topic)
	for e: Dictionary in _favor_asks(person):
		if str(e["topic"]) != topic:
			continue
		var ex := _favor_exchange(str(e["key"]), int(e["i"]), person)
		g.jobs.event("talk", {"person": person, "topic": topic})
		asked[key] = _day()
		var step_note := _t("ask_step_ticked", {"favor": str(g.jobs.def(str(e["key"]))["name"]), "n": g.jobs.steps_done_count(str(e["key"])), "of": (g.jobs.def(str(e["key"]))["steps"] as Array).size()})
		_gives(person, topic, ex)
		# Dialog Rework: no counts in the talk box; the step ticks as a note.
		g.tell(step_note)
		return _fill(str(ex.get("text", ""))) + ("\n\n" + _fill(str(ex["next"])) if str(ex.get("next", "")) != "" else "")
	# Hester and Books: a finished book.
	if topic.begins_with("bk_"):
		asked[key] = _day()
		return g.quill.ask_book(person, topic.substr(3))
	if int(asked.get(key, -1)) == _day():
		return _again_line(person)
	asked[key] = _day()
	var r := _answer(person, topic)
	if r.is_empty():
		return _fill(_t("ta_none_" + person, {"topic": topic_name(topic)}) if g.content.has("text", "ta_none_" + person) else _t("ta_none_any", {"topic": topic_name(topic)}))
	said[str(r["id"])] = _day()
	_gives(person, topic, r)
	return _fill(str(r["text"]))


func _again_line(person: String) -> String:
	var k := "ta_again_" + person
	return _t(k) if s().content.has("text", k) else _t("ta_again_any")


## The best answer this person has for a topic now: one not said this
## season first, then any.
func _answer(person: String, topic: String) -> Dictionary:
	var g := s()
	var fresh := []
	var any := []
	for r: Dictionary in g.content.rows("topic_answers"):
		if str(r["topic"]) != topic or str(r["person"]) != person or r.has("favor"):
			continue
		if r.has("cond") and not s().conditions.test(str(r["cond"])):
			continue
		any.append(r)
		if _day() - int(said.get(str(r["id"]), -999)) >= g.tuning.integer("talk.no_repeat_days"):
			fresh.append(r)
	var pool := fresh if not fresh.is_empty() else any
	if pool.is_empty():
		return {}
	rng.seed = hash([g.seed_value, person, topic, _day()])
	return pool[rng.randi() % pool.size()]


func _favor_exchange(key: String, i: int, person: String) -> Dictionary:
	var g := s()
	var id := str(g.jobs.known[key]["id"])
	for r: Dictionary in g.content.rows("topic_answers"):
		if str(r.get("favor", "")) == id and int(r.get("step", -1)) == i and str(r["person"]) == person:
			return r
	return {"text": _t("ta_favor_any", {"name": _first(person)})}


## What an answer hands on: a new topic, a rumor circle on the map.
func _gives(person: String, topic: String, r: Dictionary) -> void:
	var g := s()
	if r.has("topic_gives"):
		add_topic(str(r["topic_gives"]))
	var lm := str(g.content.row("topics", topic).get("landmark", "")) if g.content.has("topics", topic) else ""
	if lm != "" and bool(r.get("rumor", true)) and not g.map.is_landmark_mapped(lm):
		add_circle(topic, person)


# --- rumors that narrow ------------------------------------------------------------------

## How reliable someone is about a kind of thing: small, medium or large.
func reliability(person: String, kind: String) -> String:
	var g := s()
	if not g.content.has("talk_people", person):
		return "large"
	var rel: Dictionary = g.content.row("talk_people", person).get("reliable", {})
	return str(rel.get(kind, rel.get("other", "large")))


## A rumor circle from someone about a topic's place: near it, never on it,
## sized by how reliable they are. Two overlapping circles narrow.
func add_circle(topic: String, person: String) -> void:
	var g := s()
	var r := g.content.row("topics", topic)
	var lm := str(r["landmark"])
	var list: Array = circles.get(topic, [])
	for c: Dictionary in list:
		if str(c["who"]) == person:
			return
	var size := reliability(person, str(r.get("rkind", "park")))
	var rad := float((g.tuning.value("talk.rumor_radius") as Dictionary)[size])
	var at: Vector2 = g.world.landmark_pos(lm)
	rng.seed = hash([g.seed_value, topic, person])
	# Pip is often in the wrong place, and now and then exactly right.
	var off := Vector2.from_angle(rng.randf() * TAU) * rad * rng.randf_range(0.3, 0.75)
	if person == "pip" and rng.randf() < 0.5:
		off = Vector2.from_angle(rng.randf() * TAU) * rad * 1.6
	var c := {"who": person, "x": at.x + off.x, "y": at.y + off.y, "r": rad}
	list.append(c)
	circles[topic] = list
	_narrow(topic)
	g.tell(_t("rumor_circle", {"name": _first(person), "topic": topic_name(topic)}))


## Overlapping circles make a new, smaller one: their overlap, never below
## the tuned least size. Circles that don't overlap stay apart.
func _narrow(topic: String) -> void:
	var g := s()
	var list: Array = circles.get(topic, [])
	var least := g.tuning.num("talk.rumor_min_radius")
	var cur := {}
	for c: Dictionary in list:
		var here := {"x": float(c["x"]), "y": float(c["y"]), "r": float(c["r"])}
		if cur.is_empty():
			cur = here
			continue
		var o := overlap(cur, here, least)
		if not o.is_empty():
			cur = o
	if list.size() >= 2 and not cur.is_empty() and float(cur["r"]) < float(list[0]["r"]) - 0.01:
		narrowed[topic] = cur
		g.tell(_t("rumor_narrowed", {"topic": topic_name(topic)}))
	elif list.size() >= 2:
		narrowed.erase(topic)


## The overlap of two circles as a circle ({} if they don't touch).
static func overlap(a: Dictionary, b: Dictionary, least: float) -> Dictionary:
	var pa := Vector2(float(a["x"]), float(a["y"]))
	var pb := Vector2(float(b["x"]), float(b["y"]))
	var ra := float(a["r"])
	var rb := float(b["r"])
	var d := pa.distance_to(pb)
	if d >= ra + rb:
		return {}
	if d + rb <= ra:
		return {"x": pb.x, "y": pb.y, "r": maxf(rb, least)}
	if d + ra <= rb:
		return {"x": pa.x, "y": pa.y, "r": maxf(ra, least)}
	# The lens between them: its middle, and half its width.
	var near_a := pa + (pb - pa).normalized() * (d - rb)
	var near_b := pa + (pb - pa).normalized() * ra
	var mid := (near_a + near_b) / 2.0
	var w := near_a.distance_to(near_b) / 2.0
	return {"x": mid.x, "y": mid.y, "r": maxf(w, least)}


## The circles to draw on the map: every rumor about a place not yet found,
## labeled with who said it, and the narrowed one.
func map_circles() -> Array:
	var g := s()
	var out := []
	for topic: String in circles:
		var lm := str(g.content.row("topics", topic).get("landmark", ""))
		if lm != "" and g.map.is_landmark_mapped(lm):
			continue
		if narrowed.has(topic):
			var n: Dictionary = narrowed[topic]
			out.append({"id": "talk:" + topic, "center": Vector2(float(n["x"]), float(n["y"])), "radius": float(n["r"]), "text": topic_name(topic)})
			continue
		for c: Dictionary in circles[topic]:
			out.append({"id": "talk:%s:%s" % [topic, c["who"]], "center": Vector2(float(c["x"]), float(c["y"])), "radius": float(c["r"]), "text": _t("rumor_label", {"name": _first(str(c["who"])), "topic": topic_name(topic)})})
	return out


## Who was right about a found place: their circle held it.
func right_about(topic: String) -> Array[String]:
	var g := s()
	var out: Array[String] = []
	var lm := str(g.content.row("topics", topic).get("landmark", ""))
	if lm == "":
		return out
	var at: Vector2 = g.world.landmark_pos(lm)
	for c: Dictionary in circles.get(topic, []):
		if Vector2(float(c["x"]), float(c["y"])).distance_to(at) <= float(c["r"]):
			out.append(str(c["who"]))
	return out


# --- telling --------------------------------------------------------------------------

## Earns every story whose condition holds now.
func update_stories() -> void:
	for r: Dictionary in s().content.rows("stories"):
		var id := str(r["id"])
		if not stories.has(id) and s().conditions.test(str(r["cond"])):
			stories[id] = _day()


func tell_options(person: String) -> Array:
	var out := []
	for r: Dictionary in s().content.rows("stories"):
		var id := str(r["id"])
		if stories.has(id) and not told.has(id + ":" + person):
			out.append({"id": id, "label": _t(str(r["name"]))})
	return out


## Tells someone a story: they react their own way. The right person gives
## something back (friendship once per story, a topic, a hint).
func tell(person: String, story: String) -> String:
	var g := s()
	var r := g.content.row("stories", story)
	told[story + ":" + person] = _day()
	var reacts: Dictionary = r.get("reacts", {})
	var line := str(reacts[person]) if reacts.has(person) else _t("tell_react_" + person, {"story": _t(str(r["name"])).to_lower()})
	var parts := PackedStringArray([_fill(line)])
	if (r.get("cares", []) as Array).has(person):
		g.town.add_points(person, g.tuning.integer("talk.story_points"))
		var gives: Dictionary = r.get("gives", {})
		if gives.has(person):
			add_topic(str(gives[person]))
	# Told the people who were right about a place: "Told you!"
	var topic := str(r.get("topic", ""))
	if topic != "" and right_about(topic).has(person):
		parts.append(_t("tell_told_you", {"name": _first(person)}))
	# What's told is remembered, and what's public spreads.
	if bool(r.get("public", true)):
		heard["story:%s:%s" % [story, person]] = true
	return "\n\n".join(parts)


# --- the grapevine and memory --------------------------------------------------------------

## Something happened in public: it spreads over a day or two.
func on_event(event: String, args: Dictionary = {}, instant: bool = false) -> void:
	var g := s()
	var id := "%s:%d:%d" % [event, _day(), news.size()]
	news.append({"id": id, "event": event, "day": _day(), "args": args, "instant": instant})
	if event.begins_with("site_open") or event == "lost_found" or event.begins_with("favor_done"):
		week_deeds.append({"event": event, "args": args})
	while news.size() > g.tuning.integer("talk.news_kept"):
		news.pop_front()


## A piece of news as the Hour tells it, or "".
func hour_news(n: Dictionary) -> String:
	var r := _grape_row(str(n["event"]))
	var lines: Dictionary = r.get("lines", {})
	if not lines.has("hour"):
		return ""
	return _t("hh_news", {"line": _fill(str(lines["hour"]).format(_args(n)))})


## Whether someone knows a piece of news yet: Wren and Bev first, then the
## rest over a day or two. Nothing from Spend time ever spreads.
func knows(person: String, n: Dictionary) -> bool:
	var g := s()
	if bool(n.get("instant", false)):
		return true
	var delay := int((g.tuning.value("talk.spread_days") as Dictionary).get(person, 1))
	return _day() - int(n["day"]) >= delay


## A piece of news this person would bring up now, or {}.
func _news_for(person: String, big_only: bool = false) -> Dictionary:
	var g := s()
	# Big news first (0.10.36), then gossip (Town Talk Spec: small news never
	# comes up in talk).
	var order := news.filter(func(n: Dictionary) -> bool: return BIG_NEWS.has(str(n["event"]).get_slice(":", 0)))
	if not big_only:
		order.append_array(news.filter(func(n: Dictionary) -> bool: return not BIG_NEWS.has(str(n["event"]).get_slice(":", 0))))
	for n: Dictionary in order:
		if heard.has(str(n["id"]) + ":" + person) or not knows(person, n):
			continue
		if _day() - int(n["day"]) > g.ledger.fresh_days(str(n["event"]).get_slice(":", 0)):
			continue
		if _grape_row(str(n["event"])).is_empty():
			continue
		# Nobody gossips to someone about themselves: their own book chat, the
		# favor you did them (0.10.32, #146: "I heard you did Bev a favor").
		if str(n["event"]).get_slice(":", 1) == person:
			continue
		return n
	return {}


## Townsfolk Talk Spec (0.10.36): only big news raises a "..." sign: a site
## opened, a lost party found. Small gossip waits for an ordinary chat.
const BIG_NEWS := ["site_open", "lost_found"]


func has_news(person: String, big_only: bool = false) -> bool:
	if not big_only:
		return not _news_for(person).is_empty()
	var g := s()
	for n: Dictionary in news:
		if not BIG_NEWS.has(str(n["event"]).get_slice(":", 0)):
			continue
		if heard.has(str(n["id"]) + ":" + person) or not knows(person, n):
			continue
		if _day() - int(n["day"]) > g.ledger.fresh_days(str(n["event"]).get_slice(":", 0)):
			continue
		if str(n["event"]).get_slice(":", 1) == person:
			continue
		return true
	return false


## 0.10.33 (#147): told you a piece of news today already.
func told_news_today(person: String) -> bool:
	return int(news_day.get(person, -1)) == _day()


func _grape_row(event: String) -> Dictionary:
	var g := s()
	var kind := event.get_slice(":", 0)
	return g.content.row("grapevine", kind) if g.content.has("grapevine", kind) else {}


## The news someone brings up unprompted, in their voice; Bev's version
## slightly wrong. "" when none.
func news_line(person: String, big_only: bool = false, mark: bool = true) -> String:
	var n := _news_for(person, big_only)
	if n.is_empty():
		return ""
	if mark:
		heard[str(n["id"]) + ":" + person] = true
		news_day[person] = _day()
	var r := _grape_row(str(n["event"]))
	var lines: Dictionary = r.get("lines", {})
	var subject := str(n["event"]).get_slice(":", 1)
	# Someone helped close to them: they heard it from their own.
	if str(n["event"]).begins_with("favor_done") and lines.has("close_" + person) and _close_to(person, subject):
		return _fill(str(lines["close_" + person]).format(_args(n)))
	var text := str(lines.get(person, lines.get("any", "")))
	return _fill(text.format(_args(n)))


func _close_to(person: String, other: String) -> bool:
	var pairs: Array = s().tuning.value("talk.close_pairs")
	return pairs.has(person + ":" + other) or pairs.has(other + ":" + person)


func _args(n: Dictionary) -> Dictionary:
	var g := s()
	var a: Dictionary = (n.get("args", {}) as Dictionary).duplicate()
	var subject := str(n["event"]).get_slice(":", 1)
	if g.content.has("townsfolk", subject):
		a["who"] = _first(subject)
	if a.has("site"):
		a["site"] = g.park.place_name(str(a["site"]))
	return a


## A line drawing on what they remember of the ranger, said once.
func memory_line(person: String) -> String:
	var g := s()
	for r: Dictionary in g.content.rows("ranger_memory"):
		var id := str(r["id"])
		if str(r["person"]) != person or memory_said.has(id):
			continue
		var needs := str(r["needs"])
		var ok := false
		if needs.begins_with("answer:"):
			ok = str(g.meet.answers.get(person, "")) == needs.substr(7)
		elif needs.begins_with("told:"):
			ok = told.has(needs.substr(5) + ":" + person)
		if ok and _day() > int(g.town.talked_day.get(person, -1)) - 1:
			memory_said[id] = true
			return _fill(str(r["text"]))
	return ""


## Fog brings the odd things out: someone with something strange to say.
## The odd thing a question-mark sign promises, told as if asked about
## (Town Engine: the sign's first line). "" when none.
func odd_line(person: String) -> String:
	var g := s()
	if g.weird != null:
		for id: String in g.weird.seen:
			var topic := str(g.weird._row(id).get("topic", ""))
			if topic == "" or int(asked.get(person + ":" + topic, -1)) >= 0:
				continue
			for a: Dictionary in g.content.rows("topic_answers"):
				if str(a["person"]) == person and str(a["topic"]) == topic:
					return ask(person, topic)
	if g.current_weather() == "fog" and int(asked.get(person + ":q_odd", -1)) != _day() and g.content.has("dialogue", "tf_fog_" + person):
		return ask(person, "q_odd")
	return ""


## 0.10.35 (#147): every odd thing they have to say, so one talk hears them
## all and the "?" comes down.
func odd_lines(person: String) -> Array[String]:
	var out: Array[String] = []
	while has_odd(person) and out.size() < 4:
		var line := odd_line(person)
		if line == "":
			break
		out.append(line)
	return out


func has_odd(person: String) -> bool:
	var g := s()
	if g.weird != null and g.weird.has_odd(person):
		return true
	return g.current_weather() == "fog" and int(asked.get(person + ":q_odd", -1)) != _day() and g.content.has("dialogue", "tf_fog_" + person)


# --- the Humdrum Gazette ------------------------------------------------------------------

## Sunday morning: this week's Gazette, built from the week's deeds and its
## ordinary news.
func morning() -> void:
	var g := s()
	# The first snow of the winter, for the town's mood.
	if g.clock.season_name() == "winter" and g.current_weather() == "snow" and not first_snow.has(str(g.clock.year)):
		first_snow[str(g.clock.year)] = _day()
	for p: String in g.town.met:
		if g.town.hearts(p) >= g.tuning.integer("people.friend_hearts"):
			flags["friend"] = true
	if not g.pastimes.finished_books.is_empty():
		flags["book"] = true
	update_topics()
	update_stories()
	if g.clock.weekday() != g.tuning.integer("talk.gazette_weekday") or not g.town_open:
		return
	var week := _day() / 7
	if not gazettes.is_empty() and int(gazettes[-1]["week"]) == week:
		return
	rng.seed = hash([g.seed_value, week, "gazette"])
	var items := PackedStringArray()
	var head := ""
	for d: Dictionary in week_deeds:
		var key := "gz_deed_" + str(d["event"]).get_slice(":", 0)
		if g.content.has("text", key):
			var line := _t(key, _args({"event": d["event"], "args": d["args"]}))
			if head == "":
				head = line
			else:
				items.append(line)
	# Hester and Books: a special item the week it comes (the library renamed).
	for r: Dictionary in g.content.rows("gazette"):
		if str(r["kind"]) == "special" and not flags.has("gz:" + str(r["id"])):
			flags["gz:" + str(r["id"])] = true
			if head != "":
				items.insert(0, head)
			head = str(r["text"])
	var plain := g.content.rows("gazette").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "ordinary")
	for i in g.tuning.integer("talk.gazette_ordinary"):
		if plain.is_empty():
			break
		var r: Dictionary = plain[rng.randi() % plain.size()]
		plain.erase(r)
		if head == "":
			head = str(r["text"])
		else:
			items.append(str(r["text"]))
	var classified := g.content.rows("gazette").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "classified")
	if not classified.is_empty():
		items.append(str(classified[rng.randi() % classified.size()]["text"]))
	var odd := g.weird.odd_gazette(week) if g.weird != null else ""
	if odd != "":
		items.append(odd)
	gazettes.append({"week": week, "head": head, "items": Array(items)})
	gazette_unread = true
	week_deeds.clear()


## The latest Gazette as text, or "".
func gazette_text(i: int = -1) -> String:
	if gazettes.is_empty():
		return ""
	var gz: Dictionary = gazettes[i]
	var parts := PackedStringArray([_t("gz_masthead", {"n": int(gz["week"]) + 1}), str(gz["head"]).to_upper()])
	for it: String in gz["items"]:
		parts.append("· " + it)
	parts.append(_t("gz_footer"))
	return "\n\n".join(parts)


# --- park visitors -----------------------------------------------------------------------

## F in the park: the nearest party waves back, and their visit is a little
## better. Kids wave harder.
func wave_visitors() -> String:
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
		visitors_week["waves"] = int(visitors_week["waves"]) + 1
	var kids := str(best["kind"]) in ["family", "scouts"]
	return _t("vis_wave_kids" if kids else "vis_wave", {"party": g.park.party_name(best)})


## Each moment in the park: a party with a question comes over, once.
func update(delta: float) -> void:
	var g := s()
	if g.in_town or g.is_indoors() or g.meet.ui_busy or g.pending_confirm != "":
		return
	_q_wait -= delta
	if _q_wait > 0.0:
		return
	_q_wait = 1.0
	for p: Dictionary in g.park.parties:
		var pid := str(p["id"])
		if party_q.has(pid) and str(party_q[pid]) == "":
			continue
		if not party_q.has(pid):
			rng.seed = hash([g.seed_value, pid, "q"])
			party_q[pid] = _pick_question() if rng.randf() < g.tuning.num("talk.visitor_question_chance") else ""
		if str(party_q[pid]) == "":
			continue
		# 0.10.17 (tracker #124): they come over and say they have a
		# question; X near them hears it, in the talk box, not a passing line.
		if not _q_told.has(pid) and (p["pos"] as Vector2).distance_to(g.outdoor_pos) <= g.tuning.num("talk.visitor_ask_tiles"):
			_q_told[pid] = true
			g.tell(_t("vis_has_question", {"party": g.park.party_name(p)}))
			return


## A party with a question within reach of the ranger, or {}.
func party_asking_near(pos: Vector2, reach: float) -> Dictionary:
	for p: Dictionary in s().park.parties:
		if asking(str(p["id"])) and (p["pos"] as Vector2).distance_to(pos) <= reach:
			return p
	return {}


## X near a party with a question: their question and the ranger's answer.
func hear_question(p: Dictionary) -> String:
	var pid := str(p["id"])
	var q := str(party_q.get(pid, ""))
	if q == "":
		return ""
	party_q[pid] = ""
	return answer_visitor(p, q)


func _pick_question() -> String:
	var rows := s().content.rows("visitor_questions")
	return str(rows[rng.randi() % rows.size()]["id"]) if not rows.is_empty() else ""


## Parties with a question to ask now, for the "?" over them.
func asking(pid: String) -> bool:
	return str(party_q.get(pid, "")) != ""


## The ranger answers from what they actually know: a good answer sends
## them off happy; without one, the ranger says so honestly.
func answer_visitor(p: Dictionary, q: String) -> String:
	var g := s()
	var r := g.content.row("visitor_questions", q)
	var args := {"party": g.park.party_name(p)}
	var good := _good_answer(str(r["needs"]), args)
	var text := _t(str(r["question"]), args) + "\n" + (_t(str(r["good"]), args) if good else _t("vis_not_sure"))
	if good:
		p["mood"] = int(p["mood"]) + g.tuning.integer("talk.answer_mood")
		visitors_week["good"] = int(visitors_week["good"]) + 1
	return text


func _good_answer(needs: String, args: Dictionary) -> bool:
	var g := s()
	match needs:
		"site_trail":
			for id: String in ["kettle_pond", "outlook", "old_cabin", "static_tower"]:
				if g.sites.sites_open.has(id):
					args["site"] = g.park.place_name(id)
					return true
			return false
		"site_mapped":
			for id: String in ["kettle_pond", "outlook", "old_cabin", "static_tower"]:
				if g.sites.sites_open.has(id):
					args["site"] = g.park.place_name(id)
					return true
			return false
		"bathroom":
			return not g.park.built_pads("bathroom", "gate").is_empty() or g.sites.sites_open.size() > 0
		"forecast":
			return g.visit.forecast_heard_today()
		"guide":
			args["thing"] = _t("vis_thing_jay")
			return true
		"lake":
			return g.sites.sites_open.has("kettle_pond")
	return false


## The Chief notices a good week of greetings and answers.
func chief_line() -> String:
	var g := s()
	var line := ""
	if int(visitors_week["waves"]) + int(visitors_week["good"]) >= g.tuning.integer("talk.chief_notice"):
		line = _t("chief_helpful_ranger")
	visitors_week = {"waves": 0, "good": 0}
	return line


# --- saving --------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"topics": topics.duplicate(), "asked": asked.duplicate(), "said": said.duplicate(), "stories": stories.duplicate(), "told": told.duplicate(),
		"news": news.duplicate(true), "heard": heard.keys(), "memory_said": memory_said.keys(), "circles": circles.duplicate(true), "narrowed": narrowed.duplicate(true),
		"gazettes": gazettes.duplicate(true), "gazette_unread": gazette_unread, "week_deeds": week_deeds.duplicate(true), "visitors_week": visitors_week.duplicate(),
		"flags": flags.keys(), "first_snow": first_snow.duplicate(), "news_day": news_day.duplicate()}


func from_dict(d: Dictionary) -> void:
	for f in ["topics", "asked", "said", "stories", "told"]:
		var m := {}
		for k: String in d.get(f, {}):
			m[k] = int(d[f][k])
		set(f, m)
	news = (d.get("news", []) as Array).duplicate(true)
	for n: Dictionary in news:
		n["day"] = int(n["day"])
	heard = {}
	for k: Variant in d.get("heard", []):
		heard[str(k)] = true
	memory_said = {}
	for k: Variant in d.get("memory_said", []):
		memory_said[str(k)] = true
	circles = (d.get("circles", {}) as Dictionary).duplicate(true)
	narrowed = (d.get("narrowed", {}) as Dictionary).duplicate(true)
	gazettes = (d.get("gazettes", []) as Array).duplicate(true)
	gazette_unread = bool(d.get("gazette_unread", false))
	week_deeds = (d.get("week_deeds", []) as Array).duplicate(true)
	var vw: Dictionary = d.get("visitors_week", {})
	visitors_week = {"waves": int(vw.get("waves", 0)), "good": int(vw.get("good", 0))}
	party_q = {}
	flags = {}
	for k: Variant in d.get("flags", []):
		flags[str(k)] = true
	first_snow = {}
	for k: String in d.get("first_snow", {}):
		first_snow[k] = int(d["first_snow"][k])
	news_day = {}
	for k: String in d.get("news_day", {}):
		news_day[k] = int(d["news_day"][k])


func new_game() -> void:
	from_dict({})


## The Gazette in the mailbox is taken: true if there was an unread one.
func take_gazette() -> bool:
	var was := gazette_unread
	gazette_unread = false
	return was


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## Something the ranger did that makes a story.
func set_flag(key: String) -> void:
	flags[key] = true


## A story told to a person ("story:person"), on that day.
func mark_told(key: String, day: int) -> void:
	told[key] = day
