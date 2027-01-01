class_name JobRewards
extends RefCounted
## What finishing a job gives (split from jobs.gd, M2 the park in spring): the
## action verbs a job's or favor's rewards use (D3), with the line and the map
## mark each puts on the reward card. A part of the Jobs owner:
## session.jobs.rewards. It keeps nothing of its own.

var _s: WeakRef
var g: GameSession:
	get:
		return _s.get_ref() as GameSession
var j: Jobs:
	get:
		return g.jobs


func _init(session: GameSession) -> void:
	_s = weakref(session)


func _t(id: String, args: Dictionary = {}) -> String:
	return g.content.text(id, args)


## A reward kind's value in money, for a duplicate.
func _value_of(kind: String) -> int:
	var c := g.content
	return int(c.row("rewards", kind).get("value", 0)) if c.has("rewards", kind) else 0


## The action verbs the jobs own (D3): a job's or favor's rewards, which also
## write the reward card, what a job sets going when it appears, and a hidden
## extra's effects. A duplicate reward is swapped for its value in money.
func register(a: Actions) -> void:
	a.register("money", "jobs", ["n"], func(r: Dictionary, ctx: Dictionary) -> String:
		var k := str(ctx.get("job", ""))
		var n := int(r["n"])
		if j.known.has(k) and bool(j.known[k]["tpl"]):
			n = roundi(n * j.rng.randf_range(1.0 - g.tuning.num("jobs.template_money_spread"), 1.0 + g.tuning.num("jobs.template_money_spread")))
		g.park.money.earn(g.park.today(), "jobs", n)
		return _t("jt_r_money_got", {"n": n}))
	a.register("xp", "jobs", ["skill", "n"], func(r: Dictionary, _ctx: Dictionary) -> String:
		g.skills.add_xp(str(r["skill"]), int(r["n"]))
		return _t("jt_r_xp", {"n": int(r["n"]), "skill": g.skills._skill_name(str(r["skill"]))}))
	a.register("rumor", "jobs", ["landmark"], func(r: Dictionary, ctx: Dictionary) -> String:
		var lm := str(r["landmark"])
		var job := str(r.get("job", ""))
		if g.rumors.has(lm) or g.map.is_landmark_mapped(lm) or (job != "" and j.known.has(job)):
			if job != "" and not j.known.has(job) and not g.first.hold_back(job):
				j.add(job, "unlocked")
			return ""
		g.rumors[lm] = true
		_card_map(ctx, {"kind": "rumor", "landmark": lm})
		if job != "" and not g.first.hold_back(job):
			j.add(job, "unlocked")
		# The map's own vague name for it: the place keeps its secret (Mark, 1 Jan).
		return _t("jt_r_rumor_got", {"name": _t(str(g.content.row("landmarks", lm)["hint"]["text"]))}))
	a.register("sight", "jobs", ["landmark"], func(r: Dictionary, ctx: Dictionary) -> String:
		var lm := str(r["landmark"])
		var job := str(r.get("job", ""))
		if job != "" and not j.known.has(job) and not g.first.hold_back(job):
			j.add(job, "unlocked")
		if g.map.sighted.has(lm) or g.map.is_landmark_mapped(lm):
			return ""
		g.rumors[lm] = true
		g.map.sight(lm)
		_card_map(ctx, {"kind": "sight", "landmark": lm})
		return _t("jt_r_sight", {"name": _t(g.content.row("landmarks", lm)["name"])}))
	a.register("travel", "jobs", [], func(r: Dictionary, ctx: Dictionary) -> String:
		var place := str(r.get("site", r.get("place", "")))
		if j.travel_open.has(place):
			return _dup(_value_of("travel"))
		j.open_travel(place)
		_card_map(ctx, {"kind": "travel", "place": place})
		return _t(str(r["label"])) if r.has("label") else _t("jt_r_travel", {"name": g.travel.travel_name(place)}))
	a.register("reveal", "jobs", ["label"], func(r: Dictionary, ctx: Dictionary) -> String:
		var at := Vector2.INF
		if r.has("landmark"):
			at = g.world.landmark_pos(str(r["landmark"]))
		elif r.has("point"):
			at = j._point(str(r["point"]), 0)
		var rad := float(r.get("radius", g.tuning.num("jobs.reveal_radius")))
		if r.has("radius_key"):
			rad = g.tuning.num(str(r["radius_key"]))
		if at != Vector2.INF:
			g.map.reveal_circle(at, rad)
			_card_map(ctx, {"kind": "reveal", "pos": at})
		return _t(str(r["label"])))
	a.register("unlock", "jobs", ["what"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var what := str(r["what"])
		if j.unlocks.has(what):
			return _dup(_value_of("unlock"))
		j.unlock(what)
		return _t("jt_r_unlock_" + what))
	a.register("job", "jobs", ["job"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var id := str(r["job"])
		if not j.known.has(id):
			# The first week's cap: it joins later, and the card says so.
			if g.first.hold_back(id):
				return _t("fd_r_job_later", {"name": j._name_of_row(id)})
			j.add(id, "unlocked")
		return _t("jt_r_job", {"name": j.def(id)["name"]}) if j.known.has(id) else "")
	a.register("story", "jobs", ["text", "label"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var text := _t(str(r["text"]))
		if bool(r.get("letter", false)):
			g.park.office.add_letter(text, false)
		else:
			g.park.office.add_note(text, "story")
		return _t(str(r["label"])))
	a.register("things", "jobs", ["items"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var items: Dictionary = r["items"]
		var parts: PackedStringArray = []
		var left_any := false
		for it: String in items:
			parts.append("%s x%d" % [g.content.item_name(it), int(items[it])])
			var left := g.backpack.add(it, int(items[it]))
			if left > 0:
				left_any = true
				g.structures.keep(it, left)
		var list := ", ".join(parts)
		if left_any:
			return _t("jt_r_things_chest", {"list": list, "place": _t(g.content.row("structures", "ranger_station")["name"])})
		return _t("jt_r_things_got", {"list": list}))
	a.register("card", "jobs", ["label"], func(r: Dictionary, _ctx: Dictionary) -> String:
		g.park.office.add_card({"day": g.park.today(), "text": _t("jt_thank_you_card"), "asks": false, "read": false, "pinned": false})
		return _t(str(r["label"])))
	for verb: String in ["tip", "note"]:
		a.register(verb, "jobs", ["label"], func(r: Dictionary, _ctx: Dictionary) -> String: return _t(str(r["label"])))
	a.register("friendship", "jobs", ["person", "n"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var who := str(r["person"])
		g.town.mark_met(who)
		g.town.befriend(who, "favor", int(r["n"]))
		return Hearts.gain_words(g, int(r["n"]), who))
	a.register("recipe", "jobs", ["recipe"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var rid := str(r["recipe"])
		g.crafting.learn_recipe(rid)
		return _t("jt_r_recipe", {"name": _t(g.content.row("recipes", rid)["name"])}))
	# What a job sets going when it appears (on_add).
	a.register("mark_rumor", "jobs", ["landmark"], func(r: Dictionary, _ctx: Dictionary) -> String:
		g.rumors[str(r["landmark"])] = true
		return "")
	a.register("litter", "jobs", ["at", "n", "r"], func(r: Dictionary, ctx: Dictionary) -> String:
		var key := str(ctx.get("job", ""))
		var at := j._where(key, str(r["at"]))
		if at != Vector2.INF:
			g.park.scatter_litter(at, int(r["n"]), float(r["r"]), hash([g.seed_value, key]))
		return "")
	# A hidden extra's effects (spoiler_more); ctx carries its text.
	a.register("notebook", "jobs", [], func(_r: Dictionary, ctx: Dictionary) -> String:
		g.park.office.add_note(str(ctx.get("text", "")), "strange")
		return "")
	a.register("chest", "jobs", ["structure", "items"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var sid := str(r["structure"])
		if g.structures.chests.has(sid):
			for it: String in r["items"]:
				g.structures.keep(it, int(r["items"][it]), sid)
		return "")
	a.register("stoves", "jobs", [], func(_r: Dictionary, _ctx: Dictionary) -> String:
		for b in j._open_buildings():
			g.structures.light_stove(b, g.tuning.integer("warmth.stove_minutes_per_firewood"))
		return "")


## A reward's mark on the map, on the reward card (when there is one).
func _card_map(ctx: Dictionary, mark: Dictionary) -> void:
	var card: Variant = ctx.get("card", null)
	if card is Dictionary and (card as Dictionary).has("map"):
		((card as Dictionary)["map"] as Array).append(mark)


func _dup(value: int) -> String:
	if value <= 0:
		return ""
	g.park.money.earn(g.park.today(), "jobs", value)
	return _t("jt_r_dup", {"n": value})


## A part only a job gives, lost to a full chest before 0.11.79, is put back
## in the station chest when the game is opened: the Star Tarn's lamp glass,
## say, without which the railcar can't be mended.
func return_lost() -> void:
	var c := g.content
	var owed := {}   # part -> how many finished jobs have given
	for k: String in j.order:
		if j.is_done(k):
			for r: Dictionary in j.def(k).get("rewards", []):
				if str(r["kind"]) == "things":
					for it: String in r["items"]:
						if not c.has("catalog", it):
							owed[it] = int(owed.get(it, 0)) + int(r["items"][it])
	for it: String in owed:
		var used := 0
		var wanted := false
		for r: Dictionary in c.rows("job_spots"):
			var n := int((r.get("needs", {}) as Dictionary).get(it, 0))
			if j.spots_done.has(str(r["id"])):
				used += n
			elif n > 0:
				# Not for a barrier whose region opened another way (the water gate).
				var shows := str(r.get("shows", ""))
				wanted = wanted or not shows.begins_with("not:region_open:") or g.conditions.test(shows)
		var lost := int(owed[it]) - used - g.sites.owned_anywhere(it)
		for t: Vector2i in g.ground.piles:
			lost -= (g.ground.piles[t] as Inventory).count(it)
		if wanted and lost > 0:
			g.structures.keep(it, lost)
