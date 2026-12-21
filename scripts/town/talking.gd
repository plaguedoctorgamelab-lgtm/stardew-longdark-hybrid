class_name Talking
extends RefCounted
## Talking and Favors spec, stage 3: talking, as much of it as Town Talk
## keeps (O4a a1, D9: the six-choice menu, Ask about's lists and Tell about
## are retired). Everything is in the person's own voice.
##   Topics: places, people, odd things and things mentioned, collected in
##     the notebook as the ranger plays.
##   A favor's talk step is asked in the talk row, and the step ticks.
##   Stories: what the ranger has done, told on the Humdrum Hour.
##   The grapevine: what happens in public spreads over a day or two, from
##     the Percolator, and Bev gets it slightly wrong. People remember what
##     they're told. Nothing private is spilled.
##   Rumors that narrow: what people say about a place draws a circle on
##     the map, sized by how reliable they are; overlapping circles narrow.
##   The Humdrum Gazette: a weekly page on Sundays.
##   Park visitors: a wave, and a ranger question or two.

var _s: WeakRef
var topics: Dictionary = {}        # topic id -> day it joined the notebook
var stories: Dictionary = {}       # story id -> day earned
var news: Array = []               # [{id, event, day, args}]: public happenings spreading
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


# --- telling --------------------------------------------------------------------------

## Earns every story whose condition holds now.
func update_stories() -> void:
	for r: Dictionary in s().content.rows("stories"):
		var id := str(r["id"])
		if not stories.has(id) and s().conditions.test(str(r["cond"])):
			stories[id] = _day()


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
		if g.ledger.was_said("news:%s:%s" % [n["id"], person]) or not knows(person, n):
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
		if g.ledger.was_said("news:%s:%s" % [n["id"], person]) or not knows(person, n):
			continue
		if _day() - int(n["day"]) > g.ledger.fresh_days(str(n["event"]).get_slice(":", 0)):
			continue
		if str(n["event"]).get_slice(":", 1) == person:
			continue
		return true
	return false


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
		s().ledger.note_said("news:%s:%s" % [n["id"], person])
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

## A park party waved back (the wave is Meeting's): counted for the week.
func note_visitor_wave() -> void:
	visitors_week["waves"] = int(visitors_week["waves"]) + 1


## Each moment in the park: a party with a question comes over, once.
func update(delta: float) -> void:
	var g := s()
	if g.in_town or g.is_indoors() or g.talking.ui_busy or g.pending_confirm != "":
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
	return {"topics": topics.duplicate(), "stories": stories.duplicate(),
		"news": news.duplicate(true), "circles": circles.duplicate(true), "narrowed": narrowed.duplicate(true),
		"gazettes": gazettes.duplicate(true), "gazette_unread": gazette_unread, "week_deeds": week_deeds.duplicate(true), "visitors_week": visitors_week.duplicate(),
		"flags": flags.keys(), "first_snow": first_snow.duplicate()}


func from_dict(d: Dictionary) -> void:
	for f in ["topics", "stories"]:
		var m := {}
		for k: String in d.get(f, {}):
			m[k] = int(d[f][k])
		set(f, m)
	news = (d.get("news", []) as Array).duplicate(true)
	for n: Dictionary in news:
		n["day"] = int(n["day"])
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
	# O4b b3: meeting people and slow time are this owner's; the save keeps
	# them in their own blocks (version 2's layout), handed in with this one.
	meet_from_dict(d.get("meet", {}))
	slow_from_dict(d.get("slow", {}))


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


# === Meeting people (O4b b3: folded in from meeting.gd) ====================
## Meeting people (Town Talk Spec).
##   The wave (F): whoever the ranger faces, up to about half a screen away,
##     answers in a balloon and waits where they are (the wait is the
##     ledger's). Someone due at work waves back and keeps walking.
##   The one sign, "!": read from their list in the ledger, never stored.
##   The welcome: Mayor Pruitt waits by the town sign the first time, and
##     gives the ranger the Who's Who.
##   First meetings: who they are, their name for the ranger, their token.

var call_name: Dictionary = {}     # person -> "first" or "ranger", chosen at the introduction
var tokens: Dictionary = {}        # person -> true: their welcome token was given
var welcomed: bool = false         # the mayor's welcome has happened
var whos_who: bool = false         # the Who's Who is in the notebook
var intro: Dictionary = {}         # a first meeting under way: {person, step} (not saved)
var welcome_due: String = ""       # a first meeting just ended at the name: their welcome is said next (not saved)
var ui_busy: bool = false          # set by the game each frame: a menu, talk or card is open
var waved_back: Dictionary = {}    # person -> the moment (ms) they waved back, for the picture
var last_waver: String = ""        # who answered the last wave, in a balloon


func now() -> int:
	return s().ledger.stamp()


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
		var line := g.convo.balloon_line(p, "wave")
		return line if line != "" else _wave_line(p)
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
	var step := g.tuning.integer("town.hours_step")
	for m in range(g.clock.minute + step, mini(g.clock.minute + minutes + 1, g.tuning.integer("town.day_minutes")), step):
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

func meet_to_dict() -> Dictionary:
	return {"call_name": call_name.duplicate(), "tokens": tokens.keys(), "welcomed": welcomed, "whos_who": whos_who}


## Loads. Older saves' coming-over, wave and question state is dropped; a
## thank-you still due moves to the ledger's list (legacy_thanks).
var legacy_thanks: Array = []


func meet_from_dict(d: Dictionary) -> void:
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


# === Slow time (O4b b3: folded in from slow_time.gd) ====================
## Talking and Favors spec, stage 4: slow time, as much of it as Town Talk
## keeps (O4a a1, D9: "Got a minute?" and invitations from talk are retired).
##   Spend time with: a company favor's scene, a longer talk in beats. They
##     say something, the ranger listens, asks more, shares or lightens it;
##     a good talk goes a step deeper, and their best setting deeper still.
##   Park trips: a friend walks with the ranger on trail to an open site
##     (a company favor's trip, or one booked in an older save). Pip is home
##     before dusk.
##   Postcards: each site and festival gives one; sent through Dot, it
##     arrives next morning and is pinned where they live or work.
##   The Humdrum Hour: Wren's radio show, Fridays 19:00 to 20:00, on any
##     radio, the camp radio included; call in from the tower to tell the
##     whole town at once.

const RESPONSES := ["listen", "ask", "share", "lighten"]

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
	# The weird (stage 5): a strange side hinted at, then shown, at the
	# deepest talks. Otherwise the depth's own ending.
	var odd := g.weird.strange_side(p, depth) if g.weird != null else ""
	if odd != "":
		parts.append(odd)
	elif not endings.is_empty():
		parts.append(_scene_fill(str(endings[depth - 1])))
	var piece := g.weird.spend_piece(p, depth) if g.weird != null else ""
	if piece != "":
		parts.append(piece)
	if depth == 1 and r.has("topic"):
		g.talking.add_topic(str(r["topic"]))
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
			if p == "pip" and g.clock.minute >= g.tuning.integer("slow.pip_home_by") - g.tuning.integer("slow.pip_trip_margin"):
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
	if g.on_trail() and (crumbs.is_empty() or (crumbs[-1] as Vector2).distance_to(here) > g.tuning.num("slow.crumb_tiles")):
		crumbs.append(here)
		while crumbs.size() > g.tuning.integer("slow.crumbs_kept"):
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
	var loved := (_row(person).get("trips", []) as Array).has(card.trim_prefix("pc_"))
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


# --- the Humdrum Hour ------------------------------------------------------------------------

func week() -> int:
	return _day() / Town.DAYS.size()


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
		if _day() - int(n["day"]) > g.tuning.integer("slow.hour_news_days") or news >= g.tuning.integer("slow.hour_news_most"):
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
		g.ledger.note_said("told:%s:%s" % [story, p])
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

func slow_to_dict() -> Dictionary:
	var t := trip.duplicate(true)
	if t.has("crumbs"):
		t["crumbs"] = []
	return {"spent": spent.duplicate(), "missed": missed.keys(), "trip": t, "outgoing": outgoing.duplicate(true),
		"pinned": pinned.duplicate(true), "in_drawer": in_drawer.duplicate(), "cards_sent": cards_sent, "hour_heard": hour_heard,
		"hour_called": hour_called, "said_missed_hour": said_missed_hour, "thanked": thanked.keys()}


func slow_from_dict(d: Dictionary) -> void:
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
	if person == "dot" and not g.town.met.has(person) and g.town_inside != GameSession.POST_OFFICE:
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
	g.weird.on_talk(person)   # M0 fix 6: Gus is asked
	g.creatures.on_talk(person)
	g.year.on_talk(person)
	g.creatures.on_chat(person)
	var before := g.town.hearts(person)
	var talk: Dictionary = _as_called(person, func() -> Dictionary: return g.town.talk(person))   # friendship, once a day
	talk["hearts_before"] = before
	g.wellbeing.on_talk(person)
	g.jobs.event("talk", {"person": person})
	match kind:
		"favor_ask":
			favor_offer = str(item["id"])
			g.quill.on_favor_offered(person)
			talk["text"] = favor_card_lead(favor_offer)
		"chat":
			# Book talk is Hester's chat: who else read it, one more a day.
			# M0 fix 2: typed both ways (an untyped [] here stopped the talk).
			var book: Array[String] = []
			if person == "hester":
				book = g.quill.hester_extras()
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
	if not intro.is_empty():
		_finish_intro_quietly(str(intro["person"]))
	elif welcome_due != "":
		_finish_intro_quietly(welcome_due)


## An introduction left halfway: the highlighted name stands, and the
## welcome token is still given (0.10.36: the question waits for later).
func _finish_intro_quietly(p: String) -> void:
	var g := s()
	# Town Talk Spec: cut short, the meeting still counts; the name defaults
	# to "Ranger".
	if not call_name.has(p):
		answer_name(p, "ranger")
	clear_intro()
	var said := finish_meeting(p)
	if said != "":
		g.tell(said.get_slice("\n\n", said.get_slice_count("\n\n") - 1))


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


## A first meeting's words, or a plain chat's: the welcome, who they are and
## where you'll usually find them; then their name for you and their welcome
## token (after_talk).
func _first_words(person: String) -> Dictionary:
	var g := s()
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
	var talk: Dictionary = _as_called(person, func() -> Dictionary: return _first_words(person))
	_pending_reply = {}
	g.wellbeing.on_talk(person)
	g.jobs.event("talk", {"person": person})
	talk["person"] = person
	g.speak(talk)


## "You'll usually find Bev at Gifts & Notions." for someone who keeps a
## place in town; "" for the rest.
func _find_me(p: String) -> String:
	var g := s()
	for r: Dictionary in g.content.rows("town_places"):
		var staff: Array = g.content.row("places", str(r["id"])).get("staff", []) if g.content.has("places", str(r["id"])) else []
		if (g.shops.keepers_of(str(r["id"])).has(p) or staff.has(p)) and r.has("name"):
			var n := str(r["name"])
			n = g.content.text(n) if g.content.has("text", n) else n
			if n.begins_with("The "):
				n = "the " + n.trim_prefix("The ")
			return g.content.text("ts_find_me", {"name": g.shops.first_name(p), "place": n})
	return ""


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
	var step := next_intro()
	if step.is_empty() and welcome_due != "":
		var wp := welcome_due
		var w := finish_meeting(wp)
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
	if flags.has("tip_tt") or g.convo.active() or ui_busy:
		return
	set_flag("tip_tt")
	g.tell(g.content.text("tt_tip"))


## F: wave. A townsperson answers in a balloon and waits (or, due at work,
## keeps walking); park visitors wave back.
func wave_and_show() -> void:
	var g := s()
	g.raised_hand()
	var said := wave()
	# Dialog Rework: a townsperson's answer floats over their head.
	if last_waver != "":
		g.convo.balloon(last_waver, said)
		clear_last_waver()
		return
	if said != "":
		g.tell(said)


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
	on_event("favor_done:" + p)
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


## The post office counter: send a postcard.
func send_postcard() -> void:
	var g := s()
	var cards := cards_held()
	if cards.is_empty():
		g.tell(g.content.text("pc_none"))
		return
	cards.append({"id": "", "label": g.content.text("talk_bye")})
	g.ask_choice("pc_card", g.content.text("pc_choose"), cards)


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
	if key == "romance_accept" and person == "hester" and g.life.flags.has("hester_ready"):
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


func _ch_pc_card(_q: Dictionary, o: String) -> void:
	var g := s()
	if o == "":
		return
	var opts := []
	for id: String in g.town.met:
		if g.content.has("townsfolk", id):
			opts.append({"id": id, "label": g.shops.first_name(id)})
	opts.append({"id": "", "label": g.content.text("talk_bye")})
	g.ask_choice("pc_to:" + o, g.content.text("pc_to"), opts)


func _ch_research(_q: Dictionary, o: String) -> void:
	var g := s()
	if o == "" and g.convo.active():
		cancel_talk()
	if o != "":
		_say("agnes", g.archive.ask(o))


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
	answer_name(q["arg"], o)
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
	c.add("pc_card", "talking", _ch_pc_card)
	c.add("pc_to", "talking", func(q: Dictionary, o: String) -> void:
		if o != "":
			g.tell(post(q["arg"], o)))
	c.add("callin", "talking", func(_q: Dictionary, o: String) -> void:
		if o != "":
			g.tell(call_in(o)))
	c.add("research", "archive", _ch_research)
	c.add("gift", "town", _ch_gift)
	c.add("intro_name", "talking", _ch_intro_name)
	c.add("reply", "quill", _ch_reply)
