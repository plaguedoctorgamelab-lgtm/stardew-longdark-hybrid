class_name VisitorTalk
extends RefCounted
## The park visitors' talk (split from talking.gd, M2 four townsfolk t4): a
## wave back, and a ranger question or two, answered from what the ranger
## really knows. A part of the Talk owner: session.talking.visitors, saved in
## its block.


var _s: WeakRef
var g: GameSession:
	get:
		return _s.get_ref() as GameSession
var visitors_week: Dictionary = {"waves": 0, "good": 0}
var party_q: Dictionary = {}       # party id -> question id, or "" once asked
var _q_told: Dictionary = {}       # party id -> true once they've said they have a question
var _q_wait: float = 0.0
var rng := RandomNumberGenerator.new()


func _init(session: GameSession) -> void:
	_s = weakref(session)


## F in the park: the nearest party waves back, and their visit is a little
## better. Kids wave harder. (O4b b1: the one wave, from Talking.)
func wave_back() -> String:
	var best := {}
	var best_d := g.tuning.num("meet.wave_reach_tiles")
	for p: Dictionary in g.park.visitors.parties:
		var d := (p["pos"] as Vector2).distance_to(g.place.park_pos())
		if d < best_d and str(p.get("state", "")) != "gone":
			best = p
			best_d = d
	if best.is_empty():
		return g.content.text("meet_wave_nobody")
	if not bool(best.get("waved", false)):
		best["waved"] = true
		best["mood"] = int(best["mood"]) + g.tuning.integer("talk.wave_mood")
		note_visitor_wave()
	var kids := str(best["kind"]) in ["family", "scouts"]
	return g.content.text("vis_wave_kids" if kids else "vis_wave", {"party": g.park.visitors.party_name(best)})


## A park party waved back: counted for the week.
func note_visitor_wave() -> void:
	visitors_week["waves"] = int(visitors_week["waves"]) + 1


## Each moment in the park: a party with a question comes over, once.
func update(delta: float) -> void:
	if g.place.in_town() or g.place.in_building() or g.talking.ui_busy or g.pending_confirm != "":
		return
	_q_wait -= delta
	if _q_wait > 0.0:
		return
	_q_wait = 1.0
	for p: Dictionary in g.park.visitors.parties:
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
		if not _q_told.has(pid) and (p["pos"] as Vector2).distance_to(g.place.park_pos()) <= g.tuning.num("talk.visitor_ask_tiles"):
			_q_told[pid] = true
			g.tell(g.content.text("vis_has_question", {"party": g.park.visitors.party_name(p)}))
			return


## A party with a question within reach of the ranger, or {}.
func party_asking_near(pos: Vector2, reach: float) -> Dictionary:
	for p: Dictionary in g.park.visitors.parties:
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
	var rows := g.content.rows("visitor_questions")
	return str(rows[rng.randi() % rows.size()]["id"]) if not rows.is_empty() else ""


## Parties with a question to ask now, for the "?" over them.
func asking(pid: String) -> bool:
	return str(party_q.get(pid, "")) != ""


## The ranger answers from what they actually know: a good answer sends
## them off happy; without one, the ranger says so honestly.
func answer_visitor(p: Dictionary, q: String) -> String:
	var r := g.content.row("visitor_questions", q)
	var args := {"party": g.park.visitors.party_name(p)}
	var good := _good_answer(str(r["needs"]), args)
	var text := g.content.text(str(r["question"]), args) + "\n" + (g.content.text(str(r["good"]), args) if good else g.content.text("vis_not_sure"))
	if good:
		p["mood"] = int(p["mood"]) + g.tuning.integer("talk.answer_mood")
		visitors_week["good"] = int(visitors_week["good"]) + 1
	return text


func _good_answer(needs: String, args: Dictionary) -> bool:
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
			args["thing"] = g.content.text("vis_thing_jay")
			return true
		"lake":
			return g.sites.sites_open.has("kettle_pond")
	return false


## The Chief notices a good week of greetings and answers.
func chief_line() -> String:
	var line := ""
	if int(visitors_week["waves"]) + int(visitors_week["good"]) >= g.tuning.integer("talk.chief_notice"):
		line = g.content.text("chief_helpful_ranger")
	visitors_week = {"waves": 0, "good": 0}
	return line


func to_dict() -> Dictionary:
	return {"visitors_week": visitors_week.duplicate()}


func from_dict(d: Dictionary) -> void:
	visitors_week = (d["visitors_week"] as Dictionary).duplicate()
	party_q = {}


func new_game() -> void:
	visitors_week = {"waves": 0, "good": 0}
	party_q = {}
