class_name TownNews
extends RefCounted
## What the town passes on (split from talking.gd, M2 four townsfolk t4). A
## part of the Talk owner: session.talking.town_news, saved in its block.
##   Rumors that narrow: what people say about a place draws a circle on
##     the map, sized by how reliable they are; overlapping circles narrow.
##   The grapevine: what happens in public spreads over a day or two, from
##     the Percolator, and Bev gets it slightly wrong. Nothing private is
##     spilled.
##   The Humdrum Gazette: a weekly page on Sundays.


var _s: WeakRef
var g: GameSession:
	get:
		return _s.get_ref() as GameSession
## Townsfolk Talk Spec (0.10.36): only big news raises a "..." sign: a site
## opened, a lost party found. Small gossip waits for an ordinary chat.
const BIG_NEWS := ["site_open", "lost_found"]
var news: Array = []               # [{id, event, day, args}]: public happenings spreading
var circles: Dictionary = {}       # topic -> [{who, x, y, r}]: rumor circles on the map
var narrowed: Dictionary = {}      # topic -> {x, y, r}: the overlap of its circles
var gazettes: Array = []           # [{week, items: [text]}]
var gazette_unread: bool = false
var week_deeds: Array = []         # this week's park deeds, for the Gazette
var rng := RandomNumberGenerator.new()


func _init(session: GameSession) -> void:
	_s = weakref(session)


## How reliable someone is about a kind of thing: small, medium or large.
func reliability(person: String, kind: String) -> String:
	if not g.content.has("talk_people", person):
		return "large"
	var rel: Dictionary = g.content.row("talk_people", person).get("reliable", {})
	return str(rel.get(kind, rel.get("other", "large")))


## A rumor circle from someone about a topic's place: near it, never on it,
## sized by how reliable they are. Two overlapping circles narrow.
func add_circle(topic: String, person: String) -> void:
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
	var off := Vector2.from_angle(rng.randf() * TAU) * rad * rng.randf_range(g.tuning.num("talk.rumor_off_least"), g.tuning.num("talk.rumor_off_most"))
	if g.town.marked(person, "wanders") and rng.randf() < g.tuning.num("talk.wanders_wrong_chance"):
		off = Vector2.from_angle(rng.randf() * TAU) * rad * g.tuning.num("talk.wanders_off")
	var c := {"who": person, "x": at.x + off.x, "y": at.y + off.y, "r": rad}
	list.append(c)
	circles[topic] = list
	_narrow(topic)
	if not g.regions.may_show(lm):
		return          # kept, and drawn once its region opens
	g.tell(g.content.text("rumor_circle", {"name": g.shops.first_name(person), "topic": g.talking.topic_name(topic)}))


## Overlapping circles make a new, smaller one: their overlap, never below
## the tuned least size. Circles that don't overlap stay apart.
func _narrow(topic: String) -> void:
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
	if list.size() >= 2 and not cur.is_empty() and float(cur["r"]) < float(list[0]["r"]) - g.tuning.num("talk.narrowed_least"):
		narrowed[topic] = cur
		if g.regions.may_show(str(g.content.row("topics", topic)["landmark"])):
			g.tell(g.content.text("rumor_narrowed", {"topic": g.talking.topic_name(topic)}))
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
	var out := []
	for topic: String in circles:
		var lm := str(g.content.row("topics", topic).get("landmark", ""))
		if lm != "" and (g.map.is_landmark_mapped(lm) or not g.regions.may_show(lm)):
			continue
		if narrowed.has(topic):
			var n: Dictionary = narrowed[topic]
			out.append({"id": "talk:" + topic, "center": Vector2(float(n["x"]), float(n["y"])), "radius": float(n["r"]), "text": g.talking.topic_name(topic)})
			continue
		for c: Dictionary in circles[topic]:
			out.append({"id": "talk:%s:%s" % [topic, c["who"]], "center": Vector2(float(c["x"]), float(c["y"])), "radius": float(c["r"]), "text": g.content.text("rumor_label", {"name": g.shops.first_name(str(c["who"])), "topic": g.talking.topic_name(topic)})})
	return out


## Something happened in public: it spreads over a day or two.
func on_event(event: String, args: Dictionary = {}, instant: bool = false) -> void:
	var id := "%s:%d:%d" % [event, g.clock.absolute_day(), news.size()]
	news.append({"id": id, "event": event, "day": g.clock.absolute_day(), "args": args, "instant": instant})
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
	return g.content.text("hh_news", {"line": g.talking._fill(str(lines["hour"]).format(_args(n)))})


## Whether someone knows a piece of news yet: Wren and Bev first, then the
## rest over a day or two. Nothing from Spend time ever spreads.
func knows(person: String, n: Dictionary) -> bool:
	if bool(n.get("instant", false)):
		return true
	var delay := int((g.tuning.value("talk.spread_days") as Dictionary).get(person, 1))
	return g.clock.absolute_day() - int(n["day"]) >= delay


## A piece of news this person would bring up now, or {}.
func _news_for(person: String, big_only: bool = false) -> Dictionary:
	# Big news first (0.10.36), then gossip (Town Talk Spec: small news never
	# comes up in talk).
	var order := news.filter(func(n: Dictionary) -> bool: return BIG_NEWS.has(str(n["event"]).get_slice(":", 0)))
	if not big_only:
		order.append_array(news.filter(func(n: Dictionary) -> bool: return not BIG_NEWS.has(str(n["event"]).get_slice(":", 0))))
	for n: Dictionary in order:
		if g.ledger.was_said("news:%s:%s" % [n["id"], person]) or not knows(person, n):
			continue
		if g.clock.absolute_day() - int(n["day"]) > g.ledger.fresh_days(str(n["event"]).get_slice(":", 0)):
			continue
		if _grape_row(str(n["event"])).is_empty():
			continue
		# Nobody gossips to someone about themselves: their own book chat, the
		# favor you did them (0.10.32, #146: "I heard you did Bev a favor").
		if str(n["event"]).get_slice(":", 1) == person:
			continue
		return n
	return {}


func has_news(person: String, big_only: bool = false) -> bool:
	if not big_only:
		return not _news_for(person).is_empty()
	for n: Dictionary in news:
		if not BIG_NEWS.has(str(n["event"]).get_slice(":", 0)):
			continue
		if g.ledger.was_said("news:%s:%s" % [n["id"], person]) or not knows(person, n):
			continue
		if g.clock.absolute_day() - int(n["day"]) > g.ledger.fresh_days(str(n["event"]).get_slice(":", 0)):
			continue
		if str(n["event"]).get_slice(":", 1) == person:
			continue
		return true
	return false


func _grape_row(event: String) -> Dictionary:
	var kind := event.get_slice(":", 0)
	return g.content.row("grapevine", kind) if g.content.has("grapevine", kind) else {}


## The news someone brings up unprompted, in their voice; Bev's version
## slightly wrong. "" when none.
func news_line(person: String, big_only: bool = false, mark: bool = true) -> String:
	var n := _news_for(person, big_only)
	if n.is_empty():
		return ""
	if mark:
		g.ledger.note_said("news:%s:%s" % [n["id"], person])
	var r := _grape_row(str(n["event"]))
	var lines: Dictionary = r.get("lines", {})
	var subject := str(n["event"]).get_slice(":", 1)
	# Someone helped close to them: they heard it from their own.
	if str(n["event"]).begins_with("favor_done") and lines.has("close_" + person) and _close_to(person, subject):
		return g.talking._fill(str(lines["close_" + person]).format(_args(n)))
	var text := str(lines.get(person, lines.get("any", "")))
	return g.talking._fill(text.format(_args(n)))


func _close_to(person: String, other: String) -> bool:
	var pairs: Array = g.tuning.value("talk.close_pairs")
	return pairs.has(person + ":" + other) or pairs.has(other + ":" + person)


func _args(n: Dictionary) -> Dictionary:
	var a: Dictionary = (n.get("args", {}) as Dictionary).duplicate()
	var subject := str(n["event"]).get_slice(":", 1)
	if g.content.has("townsfolk", subject):
		a["who"] = g.shops.first_name(subject)
	if a.has("site"):
		a["site"] = g.park.place_name(str(a["site"]))
	return a


## Sunday morning: this week's Gazette, built from the week's deeds and its
## ordinary news.
func print_gazette() -> void:
	if g.clock.weekday() != g.tuning.integer("talk.gazette_weekday") or not g.town_open:
		return
	var week := g.clock.absolute_day() / Town.DAYS.size()
	if not gazettes.is_empty() and int(gazettes[-1]["week"]) == week:
		return
	rng.seed = hash([g.seed_value, week, "gazette"])
	var items := PackedStringArray()
	var head := ""
	for d: Dictionary in week_deeds:
		var key := "gz_deed_" + str(d["event"]).get_slice(":", 0)
		if g.content.has("text", key):
			var line := g.content.text(key, _args({"event": d["event"], "args": d["args"]}))
			if head == "":
				head = line
			else:
				items.append(line)
	# Hester and Books: a special item the week it comes (the library renamed).
	for r: Dictionary in g.content.rows("gazette"):
		if str(r["kind"]) == "special" and not g.talking.has_flag("gz:" + str(r["id"])):
			g.talking.set_flag("gz:" + str(r["id"]))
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
	var parts := PackedStringArray([g.content.text("gz_masthead", {"n": int(gz["week"]) + 1}), str(gz["head"]).to_upper()])
	for it: String in gz["items"]:
		parts.append("· " + it)
	parts.append(g.content.text("gz_footer"))
	return "\n\n".join(parts)


## The Gazette in the mailbox is taken: true if there was an unread one.
func take_gazette() -> bool:
	var was := gazette_unread
	gazette_unread = false
	return was


func to_dict() -> Dictionary:
	return {"news": news.duplicate(true), "circles": circles.duplicate(true), "narrowed": narrowed.duplicate(true),
		"gazettes": gazettes.duplicate(true), "gazette_unread": gazette_unread, "week_deeds": week_deeds.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	news = (d["news"] as Array).duplicate(true)
	circles = (d["circles"] as Dictionary).duplicate(true)
	narrowed = (d["narrowed"] as Dictionary).duplicate(true)
	gazettes = (d["gazettes"] as Array).duplicate(true)
	gazette_unread = bool(d["gazette_unread"])
	week_deeds = (d["week_deeds"] as Array).duplicate(true)


func new_game() -> void:
	news = []
	circles = {}
	narrowed = {}
	gazettes = []
	gazette_unread = false
	week_deeds = []
