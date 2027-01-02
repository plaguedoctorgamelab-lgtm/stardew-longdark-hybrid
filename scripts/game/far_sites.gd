class_name FarSites
extends RefCounted
## Phase 6b (docs/Phase 6b Spec.md): the far bank's fifteen sites and what
## happens at them, read from data/content/far_sites.json (written by
## tools/gen_6b.py).
##
## - Each site's pictures (props) stand around its spot; some only show at
##   night, in a season, or once something is done.
## - Open sites earn each day, by the income sources the park already has.
## - The five new creatures (bears, wisps, sprites, raccoons, elves) stand
##   out at their sites at their hours. Being near them and feeding them use
##   Creatures' friendship; the steps of their jobs are counted here.
## - The small things of the spec's section 6: Upfalls' lift, the spa's
##   days, lost visitors, the sprites' night market, the elf post, the Ring
##   of Nine's shadows, the Teeth's tune, the lake's forecast, the coin
##   telescope and Static Tower's dial.

var _s: WeakRef
var content: ContentDB
var tuning: Tuning
var watched_phases: Dictionary = {} # creature -> {phase: true}, for "two different hours"
var wait_day: Dictionary = {}       # fact -> day a wait_at was last counted
var laid: Dictionary = {}           # "creature:i" -> true: a lantern laid on spot i
var deal: String = ""               # the raccoons' deal
var deal_week: Dictionary = {}      # week -> true: the deal's due was paid
var traded: Dictionary = {}         # "stall:day" -> true
var lost: Dictionary = {}           # {pos: [x, y], day, place}
var lost_week: int = -1
var post: Dictionary = {}           # shelter -> Array of items on their way there
var shadows_read: Dictionary = {}   # turning day id -> true
var shadow_target: Dictionary = {}  # {id, pos: [x, y]} while one is out
var tune_pos: int = 0               # the next stone of the Teeth's tune
var tune_night: int = -1
var tune_half: int = 0              # stones learned (the tune is learned in halves)
var seen_far: Dictionary = {}       # creature -> true: put in the guide
var paid_day: int = -1
var _phase: String = ""
var _rows: Array = []
var _water: Dictionary = {}         # site -> Vector2: the nearest water tile, for floats
var _said: Dictionary = {}
var _last_minute: int = -1

signal changed


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	_rows = content.rows("far_sites")


func s() -> GameSession:
	return _s.get_ref()


func _t(id: String, args: Dictionary = {}) -> String:
	return content.text(id, args)


func today() -> int:
	return s().clock.absolute_day()


## Facts are kept with the creatures' (one store: creature steps read them).
func fact(f: String) -> int:
	return s().creatures.fact(f)


func count(f: String, n: int = 1) -> void:
	s().creatures._count(f, n)
	s().jobs.mark_dirty()
	changed.emit()


func rows() -> Array:
	return _rows


func row(id: String) -> Dictionary:
	for r: Dictionary in _rows:
		if str(r["id"]) == id:
			return r
	return {}


func has_site(id: String) -> bool:
	return not row(id).is_empty() and content.has("sites", id)


func spot(id: String) -> Vector2:
	var r := row(id)
	if r.is_empty() or r.get("spot") == null:
		return Vector2.INF
	var p: Array = r["spot"]
	return Vector2(float(p[0]) + 0.5, float(p[1]) + 0.5)


func new_game() -> void:
	watched_phases = {}
	wait_day = {}
	laid = {}
	deal = ""
	deal_week = {}
	traded = {}
	lost = {}
	lost_week = -1
	post = {}
	shadows_read = {}
	shadow_target = {}
	tune_pos = 0
	tune_night = -1
	tune_half = 0
	seen_far = {}
	paid_day = -1
	_phase = ""
	_last_minute = -1
	_water = {}


# --- conditions: the "far:" atoms ------------------------------------------------------------

## The "far:" condition head (D3), registered with session.conditions.
func register_conditions(c: Conditions) -> void:
	c.register("far", "far", func(a: String) -> bool: return atom(a))


## A "far:" atom, for props, jobs and spots.
func atom(arg: String) -> bool:
	var g := s()
	var i := arg.find(":")
	var head := arg if i < 0 else arg.substr(0, i)
	var rest := "" if i < 0 else arg.substr(i + 1)
	match head:
		"night":
			return g.wildlife.phase() == "night"
		"dusk_night":
			return g.wildlife.phase() in ["dusk", "night"]
		"frozen":
			return bool(g.vehicles.land_state()["frozen"])
		"not_frozen":
			return not bool(g.vehicles.land_state()["frozen"])
		"bears_bathing":
			return bears_day() and g.clock.season != 3
		"fact":
			return fact(rest) > 0
		"deal":
			return deal == rest
		"campers":
			return campers(rest, today()) > 0
		"campers_up":
			return campers(rest, today()) > 0 and g.clock.minute >= tuning.integer("far_sites.camp_up_from") and not g.gate_camp.quiet()
		"camp_fire":
			return camp_fire_lit(rest)
		"shown":
			return str(g.creatures.choice.get(rest, "")) in ["hint", "public"]
	return false


# --- the props ------------------------------------------------------------------------------

## Every prop to draw now: [{sprite, pos (feet, in tiles), frames, fps, solid size}].
func props_now() -> Array:
	var g := s()
	var night := g.wildlife.phase() in ["dusk", "night"]
	var out: Array = []
	for r: Dictionary in _rows:
		if r.get("spot") == null:
			continue
		var c := spot(str(r["id"]))
		for p: Dictionary in r.get("props", []):
			if not s().conditions.test(str(p.get("shows", ""))):
				continue
			var pos := _prop_pos(str(r["id"]), p, c)
			if pos == Vector2.INF:
				continue
			var art := str(p["sprite"])
			var frames := int(p.get("frames", 1))
			if night and str(p.get("night", "")) != "":
				art = str(p["night"])
				frames = int(p.get("night_frames", frames))
			if str(p.get("glow", "")) != "" and g.creatures.aurora_now():
				art = str(p["glow"])
			out.append({"sprite": art, "pos": pos, "frames": frames, "fps": float(p.get("fps", 2.0)), "site": str(r["id"])})
			if p.has("sheet"):
				out[-1]["sheet"] = p["sheet"]
	# Phase 6c: journal pages' glints, the signal lamp, door lanterns, the heron, Bigfoot.
	if g.year != null:
		out.append_array(g.year.props())
	if g.regions != null:
		out.append_array(g.regions.props())
	if g.weird != null:
		out.append_array(g.weird.park_props())
	return out


# --- the two campgrounds (Mark, 29 Dec) -------------------------------------------------------

## How many parties camp at a site on a day: none while it's shut, in winter,
## or on a day nobody came.
func campers(site: String, day: int) -> int:
	var r := row(site)
	if not r.has("camp"):
		return 0
	var camp: Dictionary = r["camp"]
	return earn_for(r, day, camp) / int(content.row("income_sources", str(camp["source"]))["price"])


## The campers light their fire of an evening, until quiet hours, unless it's wet.
func camp_fire_lit(site: String) -> bool:
	var g := s()
	return campers(site, today()) > 0 and g.gate_camp.evening() and not (tuning.value("weather.wet") as Array).has(g.current_weather())


func camp_fire_pos(site: String) -> Vector2:
	return _prop_pos(site, {"at": row(site)["camp"]["fire"]}, spot(site))


## The site whose campers' fire is lit within r of p, or "".
func camp_fire_near(p: Vector2, r: float) -> String:
	for rr: Dictionary in _rows:
		if rr.has("camp") and p.distance_to(camp_fire_pos(str(rr["id"]))) <= r and camp_fire_lit(str(rr["id"])):
			return str(rr["id"])
	return ""


## The campgrounds' light at night: [Vector2 tile, radius in tiles, strength].
func glows() -> Array:
	var out := []
	for r: Dictionary in _rows:
		if r.has("camp") and camp_fire_lit(str(r["id"])):
			out.append([camp_fire_pos(str(r["id"])) + Vector2(0, -0.4), tuning.num("gate_camp.glow_fire_tiles"), 1.0])
	return out


func _prop_pos(site: String, p: Dictionary, c: Vector2) -> Vector2:
	var at: Variant = p.get("at", [0, 0])
	if at is String and at in ["water", "river"]:
		return water_near(site)
	return c + Vector2(float(at[0]), float(at[1])) + Vector2(0.0, 0.5)


## The nearest open water to a site's spot (Birch Point's swim raft).
func water_near(site: String) -> Vector2:
	if _water.has(site):
		return _water[site]
	var g := s()
	var c := Vector2i(spot(site))
	var best := Vector2.INF
	for r in range(2, 14):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var t := c + Vector2i(dx, dy)
				if g.world.in_bounds(t) and g.world.baked_ground_at(t) in ["lake", "deep_water"]:
					best = Vector2(t) + Vector2(0.5, 1.0)
					break
			if best != Vector2.INF:
				break
		if best != Vector2.INF:
			break
	_water[site] = best
	return best


## Tiles the always-there props stand on: solid, like a bench.
func solid_tiles() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Dictionary in _rows:
		if r.get("spot") == null:
			continue
		var c := spot(str(r["id"]))
		for p: Dictionary in r.get("props", []):
			if str(p.get("shows", "")) != "":
				continue
			var sz: Array = p.get("size", [0, 0])
			if int(sz[0]) <= 0:
				continue
			var pos := _prop_pos(str(r["id"]), p, c)
			if pos == Vector2.INF:
				continue
			var x0 := floori(pos.x - float(sz[0]) / 2.0)
			var y := floori(pos.y - 0.5)
			for k in int(sz[0]):
				out.append(Vector2i(x0 + k, y))
	return out


func apply_solid() -> void:
	var g := s()
	for t: Vector2i in solid_tiles():
		g.world.set_blocked(t, true)


# --- the creatures ----------------------------------------------------------------------------

func creature_ids() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in content.rows("creatures"):
		if bool(r.get("far", false)):
			out.append(str(r["id"]))
	return out


func creature_row(c: String) -> Dictionary:
	return content.row("creatures", c)


## The creatures out now, where they stand: [{creature, sprite, pos, alt}].
func creatures_out() -> Array:
	var g := s()
	var out: Array = []
	var ph := g.wildlife.phase()
	var season := g.clock.season_name()
	var t := float(g.clock.minute)
	for c: String in creature_ids():
		var r := creature_row(c)
		var o: Dictionary = r["out"]
		var site := str(r["site"])
		if not has_site(site):
			continue
		if not (o["phases"] as Array).has(ph) or not (o["seasons"] as Array).has(season):
			continue
		if c == "bears" and (not bears_day() or g.clock.season == 3):
			continue
		var home := spot(site)
		if home == Vector2.INF:
			continue
		for k in int(o["n"]):
			var a := float(k) * TAU / float(o["n"]) + t * 0.01 * (1.0 + 0.2 * k)
			var rad := 2.5 + float(k % 3)
			var by: Array = o.get("at", [0, 0])   # where they keep to, from its spot
			var p := home + Vector2(float(by[0]), float(by[1])) + Vector2(cos(a) * rad, sin(a) * rad * 0.6) + Vector2(0, 1)
			out.append({"creature": c, "sprite": str(o.get("alt", o["sprite"])) if k % 2 == 1 else str(o["sprite"]), "pos": p, "fly": c in ["wisps", "sprites"]})
		if o.has("mayor"):
			out.append({"creature": c, "sprite": str(o["mayor"]), "pos": home + Vector2(1.5, 1.5), "mayor": true})
	return out


## The Beaver Ponds' beavers, by day from spring to autumn: plain animals,
## not creatures (in the guide once seen close).
func beavers_out() -> Array:
	var g := s()
	if not has_site("beaver_ponds") or g.clock.season == 3 or g.wildlife.phase() == "night":
		return []
	var c := spot("beaver_ponds")
	var t := float(g.clock.minute)
	var out: Array = []
	for k in 2:
		var p := c + Vector2(-4.0 + 7.5 * k, 7.5 - 1.5 * k) + Vector2(sin(t * 0.02 + k) * 1.0, 0)
		out.append({"creature": "", "sprite": "animal_beaver", "pos": p})
	return out


## The bears' days: odd days of the season are theirs.
func bears_day() -> bool:
	return s().clock.day % 2 == 1


# --- each frame -------------------------------------------------------------------------------

func update(_dt: float) -> void:
	var g := s()
	if g.place.in_building() or g.place.in_town():
		_last_minute = -1
		return
	var m := g.clock.minute
	var dm := 0
	if _last_minute >= 0 and m > _last_minute and m - _last_minute < 60:
		dm = m - _last_minute
	_last_minute = m
	var ph := g.wildlife.phase()
	if ph != _phase:
		_phase = ph
		changed.emit()
	var near := tuning.num("creatures.near_tiles")
	var seen := {}
	for o: Dictionary in creatures_out():
		if Vector2(o["pos"]).distance_to(g.place.park_pos()) <= near:
			seen[str(o["creature"])] = true
	for c: String in seen:
		if not seen_far.has(c):
			seen_far[c] = true
			var an := str(creature_row(c).get("animal", ""))
			if content.has("animals", an) and g.wildlife.level_of(an) == "":
				g.wildlife.record(an, "sketch", true)
		g.creatures._near(c, dm)
	for o: Dictionary in beavers_out():
		if Vector2(o["pos"]).distance_to(g.place.park_pos()) <= near and g.wildlife.level_of("beaver") == "":
			g.wildlife.record("beaver", "sketch", true)
	_waits(seen)
	_lost_tick()
	_shadow_tick()


## The step of a far creature's job now: its row, or {}.
func current_step(c: String) -> Dictionary:
	var j := s().jobs
	var key := str(creature_row(c).get("job", ""))
	if not j.is_active(key):
		return {}
	var i := j.pages.next_step(key)
	if i < 0:
		return {}
	return j.def(key)["steps"][i]


func _gate(c: String) -> bool:
	return s().creatures._gate(c)


## Being at a creature's site at its hour: the wait-at steps that count by
## being there (not by X).
func _waits(seen: Dictionary) -> void:
	var g := s()
	var ph := g.wildlife.phase()
	for c: String in creature_ids():
		var st := current_step(c)
		if st.is_empty() or str(st["kind"]) != "wait_at":
			continue
		var want := str(st.get("phase", ""))
		if want == "x":
			continue
		var site := str(creature_row(c)["site"])
		if g.place.park_pos().distance_to(spot(site)) > 8.0:
			continue
		var f := str(st["fact"])
		if want == "distinct":
			var w: Dictionary = watched_phases.get(c, {})
			if w.has(ph):
				continue
			w[ph] = true
			watched_phases[c] = w
			_step(c, f, "far_watch_" + c)
			continue
		if ph != want:
			continue
		if int(wait_day.get(f, -1)) == today():
			continue
		if bool(st.get("gate", false)) and not _gate(c):
			continue
		wait_day[f] = today()
		_step(c, f, "")


func _step(c: String, f: String, said: String) -> void:
	count(f)
	var g := s()
	g.skills.act("creature_step")
	g.creatures.add_points(c, tuning.integer("creatures.step_points"))
	g.tell(_t("far_step_counted", {"name": g.creatures.name_of(c)}))


# --- X near something on the far bank ---------------------------------------------------------

## What X reaches: {what, site, creature, i} or {}.
func in_reach(pos: Vector2, reach: float) -> Dictionary:
	var g := s()
	var r := reach + 1.2
	if not lost.is_empty() and pos.distance_to(_v(lost["pos"])) <= r:
		return {"what": "lost"}
	if shadow_target.has("pos") and pos.distance_to(_v(shadow_target["pos"])) <= r + 1.0:
		return {"what": "shadow_find"}
	for o: Dictionary in creatures_out():
		if Vector2(o["pos"]).distance_to(pos) <= r:
			return {"what": "mayor" if bool(o.get("mayor", false)) else "creature", "creature": str(o["creature"])}
	for i in lantern_spots().size():
		var lp: Vector2 = lantern_spots()[i]
		if pos.distance_to(lp) <= r and current_kind("wisps") == "lay_trail" and not laid.has("wisps:%d" % i):
			return {"what": "lantern", "i": i}
	for rr: Dictionary in _rows:
		var id := str(rr["id"])
		if rr.get("spot") == null or not content.has("sites", id):
			continue
		var c := spot(id)
		if pos.distance_to(c) > 7.0:
			continue
		match id:
			"left_eye_island":
				if pos.distance_to(c + Vector2(0, 0.5)) <= r + 1.0:
					return {"what": "spring", "site": id}
			"sprite_market":
				var stalls: Array = rr["props"]
				for k in range(1, mini(4, stalls.size())):
					if pos.distance_to(_prop_pos(id, stalls[k], c)) <= r + 0.5:
						return {"what": "stall", "site": id, "i": k}
				if pos.distance_to(c) <= r + 1.0:
					return {"what": "ring_market", "site": id}
			"raccoon_camp":
				if deal == "leftovers" and pos.distance_to(c + Vector2(3, 2.5)) <= r:
					return {"what": "bin", "site": id}
				if pos.distance_to(c + Vector2(-2, 3.5)) <= r:
					return {"what": "raccoon_sign", "site": id}
			"hollow_giant":
				if pos.distance_to(_prop_pos(id, rr["props"][0], c)) <= r + 1.0:
					return {"what": "elf_doors", "site": id}
			"ring_of_nine":
				if pos.distance_to(c) <= 5.0:
					return {"what": "ring", "site": id}
			"teeth":
				var k := 0
				for p: Dictionary in rr["props"]:
					if pos.distance_to(_prop_pos(id, p, c)) <= r:
						return {"what": "tooth", "site": id, "i": k}
					k += 1
			"right_eye_island":
				if pos.distance_to(c + Vector2(0, 1)) <= r + 1.5:
					return {"what": "lighthouse", "site": id}
			"nose_island":
				if pos.distance_to(c + Vector2(0, -0.5)) <= r + 1.5:
					return {"what": "cave", "site": id}
	var fire := camp_fire_near(pos, r)
	if fire != "":
		return {"what": "camp_fire", "site": fire}
	# The elf post's boxes at the shelters.
	if g.creatures.settled("elves"):
		for sh: String in post_shelters():
			if pos.distance_to(mailbox_pos(sh)) <= r:
				return {"what": "mailbox", "shelter": sh}
	if g.jobs.unlocks.has("telescope"):
		var tp := g.jobs.spot_pos("outlook_telescope")
		if tp != Vector2.INF and pos.distance_to(tp) <= r:
			return {"what": "telescope"}
	return {}


func current_kind(c: String) -> String:
	var st := current_step(c)
	return "" if st.is_empty() else str(st["kind"])


func interact(pos: Vector2, reach: float) -> bool:
	var hit := in_reach(pos, reach)
	if hit.is_empty():
		return false
	var g := s()
	var item := g.selected_item()
	match str(hit["what"]):
		"lost":
			_find_lost(false)
		"shadow_find":
			_shadow_found()
		"creature":
			var c := str(hit["creature"])
			if c == "sprites" and item == "":
				g.tell(_t("far_market_wants"))
			elif item != "" and (content.has("foods", item) or c == "sprites" or c == "wisps"):
				g.creatures.feed(c, item)
			else:
				g.tell(_t("cr_look", {"name": g.creatures.name_of(c), "n": g.creatures.hearts(c)}))
		"mayor":
			_mayor(item)
		"lantern":
			_lay_lantern(int(hit["i"]), item)
		"spring":
			_spring(item)
		"stall":
			_stall(int(hit["i"]), item)
		"ring_market":
			g.tell(_t("far_market_closed") if g.wildlife.phase() != "night" else _t("far_market_wants"))
		"bin":
			_bin(item)
		"raccoon_sign":
			_raccoon_sign()
		"elf_doors":
			_elf_doors(item)
		"mailbox":
			_mailbox(str(hit["shelter"]), item)
		"ring":
			g.tell(_t("far_ring_quiet"))
		"tooth":
			_tooth(int(hit["i"]))
		"lighthouse":
			_lighthouse()
		"cave":
			g.year.cave()
		"camp_fire":
			var told := g.gate_camp.camper_story()
			g.tell(told if told != "" else _t("far_camp_nothing"))
		"telescope":
			_telescope()
	return true


func _v(a: Variant) -> Vector2:
	var p: Array = a
	return Vector2(float(p[0]), float(p[1]))


# --- Left Eye's hot spring --------------------------------------------------------------------

func _spring(item: String) -> void:
	var g := s()
	var st := current_step("bears")
	if not st.is_empty() and str(st["fact"]) == "bears_learned":
		if g.creatures.hearts("bears") < 1:
			g.tell(_t("cr_not_sure_yet", {"name": g.creatures.name_of("bears"), "n": 1}))
			return
		_step("bears", "bears_learned", "")
		g.show_note(_t("far_bears_learned"))
		return
	if not st.is_empty() and str(st["kind"]) == "bring":
		_bring("bears", st, item)
		return
	if g.clock.season == 3:
		g.needs.add_warmth(g.needs.max_warmth())
		g.pass_minutes(30)
		g.tell(_t("far_spring_warm"))
		return
	if bears_day():
		g.tell(_t("far_spring_bears"))
	elif fact("bears_timetable") > 0:
		g.tell(_t("far_timetable"))
	else:
		g.tell(_t("far_spring_visitors"))


## A bring step: X at the place with the item; it's used up.
func _bring(c: String, st: Dictionary, item: String) -> void:
	var g := s()
	var want := str(st["item"])
	var n := int(st.get("count", 1))
	if g.backpack.count(want) < n:
		g.tell(_t("far_bring_needs", {"n": n, "item": content.item_name(want).to_lower()}))
		return
	if bool(st.get("gate", false)) and not _gate(c):
		return
	g.backpack.remove(want, n)
	_step(c, str(st["fact"]), "")
	if c == "bears":
		g.show_note(_t("far_timetable"))
	elif c == "elves":
		g.show_note(_t("far_hinge"))


# --- Wisp Fen's lanterns ----------------------------------------------------------------------

## The fen pools, where the wisp lanterns go.
func lantern_spots() -> Array:
	var r := row("wisp_fen")
	if r.is_empty():
		return []
	var c := spot("wisp_fen")
	var out: Array = []
	for p: Dictionary in r["props"]:
		if str(p["sprite"]) == "obj_fen_pool":
			out.append(_prop_pos("wisp_fen", p, c) + Vector2(0, 0.6))
	return out


func _lay_lantern(i: int, item: String) -> void:
	var g := s()
	if item != "wisp_lantern":
		g.tell(_t("far_lantern_wants"))
		return
	g.backpack.remove("wisp_lantern", 1)
	laid["wisps:%d" % i] = true
	count("wisp_lanterns")
	g.tell(_t("far_lantern_laid", {"n": laid.size(), "of": lantern_spots().size()}))
	if laid.size() >= lantern_spots().size():
		g.skills.act("creature_step")
		g.creatures.add_points("wisps", tuning.integer("creatures.step_points"))
	changed.emit()


# --- the Sprite Market ------------------------------------------------------------------------

func _stall(i: int, item: String) -> void:
	var g := s()
	if g.wildlife.phase() != "night":
		g.tell(_t("far_market_closed"))
		return
	if not g.creatures.settled("sprites"):
		if item != "":
			g.creatures.feed("sprites", item)
		else:
			g.tell(_t("far_market_not_yet"))
		return
	var key := "%d:%d" % [i, today()]
	if traded.has(key):
		g.tell(_t("far_market_traded"))
		return
	var odd: Array = tuning.value("far_sites.odd_things")
	if not odd.has(item):
		g.tell(_t("far_market_wants"))
		return
	var goods: Array = tuning.value("far_sites.sprite_goods")
	var good := str(goods[(i * 2 + g.creatures.moon_phase()) % goods.size()])
	g.backpack.remove(item, 1)
	g.backpack.add(good, 1)
	traded[key] = true
	g.tell(_t("far_market_trade", {"item": content.item_name(item).to_lower(), "good": content.item_name(good).to_lower()}))


# --- Raccoon Camp ----------------------------------------------------------------------------

func _mayor(item: String) -> void:
	var g := s()
	if g.year.mayor_trade(item):
		return
	var st := current_step("raccoons")
	if not st.is_empty():
		match str(st["fact"]):
			"raccoons_met":
				_step("raccoons", "raccoons_met", "")
				g.show_note(_t("far_mayor_met"))
				return
			"raccoons_deal":
				var opts := []
				for o: Dictionary in g.creatures.secret_row("raccoons").get("offerings", []):
					opts.append({"id": str(o["id"]), "label": _t(str(o["label"]))})
				g.ask_choice("far:deal", _t("far_deal_title"), opts)
				return
			"raccoons_weeks":
				if deal == "caps":
					_pay_deal(item)
					return
	if item != "" and content.has("foods", item):
		g.creatures.feed("raccoons", item)
		return
	g.tell(_t("far_mayor"))


func _bin(item: String) -> void:
	var g := s()
	if item != "" and content.has("foods", item):
		_pay_deal(item)
		return
	g.tell(_t("far_bin"))


func _raccoon_sign() -> void:
	if deal == "naming":
		_pay_deal("")
	else:
		s().tell(_t("far_mayor"))


## The raccoons' weekly due, by the deal agreed.
func _pay_deal(item: String) -> void:
	var g := s()
	var week := today() / 7
	if deal_week.has(week):
		g.tell(_t("far_deal_done"))
		return
	match deal:
		"leftovers":
			if item == "" or not content.has("foods", item):
				g.tell(_t("far_deal_wants", {"what": _t("far_due_leftovers")}))
				return
			g.backpack.remove(item, 1)
		"caps":
			if item != "bottle_cap":
				g.tell(_t("far_deal_wants", {"what": content.item_name("bottle_cap").to_lower()}))
				return
			g.backpack.remove("bottle_cap", 1)
		"naming":
			pass
		_:
			return
	var keeping := current_kind("raccoons") == "keep"
	if keeping and fact("raccoons_weeks") + 1 >= 2 and not _gate("raccoons"):
		return
	deal_week[week] = true
	g.tell(_t("far_deal_kept"))
	if keeping:
		_step("raccoons", "raccoons_weeks", "")


# --- the elves -------------------------------------------------------------------------------

func _elf_doors(item: String) -> void:
	var g := s()
	if g.year.ask_elves():
		return
	var st := current_step("elves")
	if not st.is_empty():
		match str(st["fact"]):
			"elves_letter":
				var opts := []
				for k in 3:
					opts.append({"id": str(k), "label": _t("far_letter_%d" % k)})
				g.ask_choice("far:letter", _t("far_letter_title"), opts)
				return
			"elves_hinge":
				_bring("elves", st, item)
				return
			"elves_secret":
				if not _gate("elves"):
					return
				var opts2 := []
				for k in 2:
					opts2.append({"id": str(k), "label": _t("far_secret_%d" % k)})
				g.ask_choice("far:secret", _t("far_secret_title"), opts2)
				return
	if item != "" and content.has("foods", item):
		g.creatures.feed("elves", item)
		return
	g.tell(_t("far_elves_doors"))


## The shelters with an elf mailbox: every open one.
func post_shelters() -> Array:
	var g := s()
	var out := []
	for id: String in ["ranger_station"] + Year.SHELTERS:
		if id == "ranger_station" or g.structures.is_open(id):
			out.append(id)
	return out


func mailbox_pos(shelter: String) -> Vector2:
	return s().door_front(shelter) + Vector2(1.6, 0.0)


func _mailbox(from: String, item: String) -> void:
	var g := s()
	if item == "" or not g.creatures.settled("elves"):
		g.tell(_t("far_post_empty"))
		return
	var opts := []
	for sh: String in post_shelters():
		if sh != from:
			opts.append({"id": sh + ":" + item, "label": _shelter_name(sh)})
	g.ask_choice("far:post", _t("far_post_title"), opts)


func _shelter_name(sh: String) -> String:
	if sh == "ranger_station":
		return _t("ui_place_station")
	return _t(str(content.row("structures", sh)["name"]))


func _post(to: String, item: String) -> void:
	var g := s()
	var have: Array = post.get(to, [])
	if have.size() >= tuning.integer("far_sites.post_slots"):
		g.tell(_t("far_post_full"))
		return
	var n := g.backpack.count(item)
	if n <= 0:
		return
	g.backpack.remove(item, 1)
	have.append(item)
	post[to] = have
	g.tell(_t("far_post_sent", {"where": _shelter_name(to)}))


func _deliver_post() -> void:
	var g := s()
	for sh: String in post.keys():
		var items: Array = post[sh]
		if items.is_empty() or not g.structures.chests.has(sh):
			continue
		var inv: Inventory = g.structures.chests[sh]
		for it: String in items:
			inv.add(it, 1)
		g.tell(_t("far_post_arrived", {"n": items.size(), "where": _shelter_name(sh)}))
	post = {}


# --- choices --------------------------------------------------------------------------------

func on_choice(kind: String, option: String) -> void:
	var g := s()
	match kind:
		"far:deal":
			deal = option
			_step("raccoons", "raccoons_deal", "")
			g.tell(_t("far_deal_agreed"))
		"far:letter":
			_step("elves", "elves_letter", "")
			g.tell(_t("far_letter_left"))
		"far:secret":
			_step("elves", "elves_secret", "")
			g.show_note(_t("far_secret_kept"))
		"far:post":
			var p := option.split(":")
			if p.size() == 2:
				_post(p[0], p[1])


# --- lost visitors ---------------------------------------------------------------------------

func _open_far_sites() -> Array:
	var g := s()
	var out := []
	for r: Dictionary in _rows:
		var id := str(r["id"])
		if content.has("sites", id) and g.sites.sites_open.has(id) and not g.regions.site_shut(id) and r.get("spot") != null:
			out.append(id)
	return out


## Now and then (about once a week in summer and autumn), at dusk, a
## visitor on the far bank wanders off and sits down to wait.
func _maybe_lose() -> void:
	var g := s()
	if not lost.is_empty() or g.clock.season not in [1, 2]:
		return
	var sites := _open_far_sites()
	if sites.is_empty():
		return
	var week := today() / 7
	if week == lost_week:
		return
	if hash("%d:lost:%d" % [g.seed_value, today()]) % 7 != 0 and today() % 7 != 6:
		return
	var site := str(sites[hash("%d:%d" % [g.seed_value, today()]) % sites.size()])
	if _seat_lost(site):
		lost_week = week
		g.tell(_t("far_lost_visitor", {"place": _t(str(content.row("sites", site)["name"]))}))
		changed.emit()


## Someone sits down to wait on open ground near a site. False if there's none.
func _seat_lost(site: String) -> bool:
	var g := s()
	var c := Vector2i(g.world.landmark_pos(str(content.row("sites", site)["landmark"])))
	var off: Array = tuning.value("far_sites.lost_off_tiles")
	for k in 30:
		var a := float(hash("%d:%d:a" % [today(), k]) % 360) * PI / 180.0
		var d := float(int(off[0]) + hash("%d:%d:d" % [today(), k]) % (int(off[1]) - int(off[0]) + 1))
		var t := c + Vector2i(roundi(cos(a) * d), roundi(sin(a) * d))
		if g.world.in_bounds(t) and not g.world.is_solid(t):
			lost = {"pos": [t.x + 0.5, t.y + 0.7], "day": today(), "place": site}
			return true
	return false


func _lost_tick() -> void:
	var g := s()
	if g.wildlife.phase() == "dusk":
		_maybe_lose()
	if not lost.is_empty() and g.creatures.settled("wisps") and g.wildlife.phase() == "night":
		_find_lost(true)


func _find_lost(by_wisps: bool) -> void:
	var g := s()
	if lost.is_empty():
		return
	var tip := tuning.integer("far_sites.lost_tip")
	g.park.money.earn(g.park.today(), "tips", tip)
	if hikers_late():
		_hikers_out()
		if not by_wisps:
			g.show_note(_t("ss_hiker_here") + "\n\n" + _t("ss_hiker_found", {"party": _party(), "money": tip}))
			g.park.office.add_note(_t("ss_hiker_note", {"party": _party()}), "heart")
		count("hikers_out")
	if by_wisps:
		g.tell(_t("far_lost_wisps", {"place": _t(str(content.row("sites", str(lost["place"]))["name"])), "money": tip}))
	elif not hikers_late():
		g.show_note(_t("far_lost_here") + "

" + _t("far_lost_found", {"money": tip}))
	lost = {}
	changed.emit()


## Where late hikers are, roughly, for the map: a circle, or {}.
func lost_hint() -> Dictionary:
	if not hikers_late():
		return {}
	return {"id": "late_hikers", "center": s().sites.site_door("trailhead"), "radius": tuning.num("skull_lake_south.hiker_map_radius"), "text": _t("ss_hiker_hint")}


# --- the hikers who stay out overnight (M3 piece 4) --------------------------------------------
# They sign the register at the trailhead and sign back in. A party that's
# late is a lost visitor like any other, sat down near the trailhead.

func hikers_late() -> bool:
	return not lost.is_empty() and str(lost["place"]) == "trailhead"


func register_in_reach(pos: Vector2, reach: float) -> bool:
	var g := s()
	return g.jobs.spots_done.has("register_box") and g.hands.bare_site_in_reach(reach) != "trailhead" \
			and pos.distance_to(g.jobs.spot_pos("register_box")) <= reach + g.jobs.spot_slack()


func _party() -> String:
	return _t("ss_party_%d" % (fact("hikers_out") % tuning.integer("skull_lake_south.hiker_parties")))


## Where "see everyone out" points: the late hikers' circle, or the register.
func hikers_pos() -> Vector2:
	return s().sites.site_door("trailhead") if hikers_late() else s().jobs.spot_pos("register_box")


## X at the register. The first reading finds a party that never signed back in.
func read_register() -> void:
	var g := s()
	if hikers_late():
		g.tell(_t("ss_register_out", {"party": _party()}))
	elif fact("hiker_home") > 0:
		var now := _t("ss_register_in", {"party": _party()}) if g.facts.has("hikers_due") else _t("ss_register_empty")
		g.tell(_t("ss_register", {"n": fact("hikers_out"), "now": now}))
	elif lost.is_empty() and _seat_lost("trailhead"):
		g.show_note(_t("ss_register_first", {"party": _party()}))
		changed.emit()
	else:
		g.tell(_t("ss_register_wait"))


## A party is out: the first one that was late, or any after.
func _hikers_out() -> void:
	s().facts.erase("hikers_due")
	count("hiker_home")


## Mornings: a late party has walked out by itself; one that's due signs back
## in, or now and then doesn't; and outside winter another may set out.
func _hikers_morning() -> void:
	var g := s()
	if hikers_late():
		if today() > int(lost["day"]):
			g.tell(_t("ss_hiker_sheepish", {"party": _party()}))
			_hikers_out()
			lost = {}
			count("hikers_out")
		return
	if not g.sites.sites_open.has("trailhead"):
		return
	var roll := hash("%d:hikers:%d" % [g.seed_value, today()])
	if g.facts.has("hikers_due"):
		if today() < int(g.facts.value("hikers_due")):
			return
		if lost.is_empty() and roll % tuning.integer("skull_lake_south.hiker_late_one_in") == 0 and _seat_lost("trailhead"):
			g.tell(_t("ss_hiker_late", {"party": _party()}))
			return
		g.tell(_t("ss_hikers_home", {"party": _party()}))
		_hikers_out()
		count("hikers_out")
	elif g.clock.season_name() != "winter" and roll % tuning.integer("skull_lake_south.hiker_days_between") == 0:
		g.facts.put("hikers_due", today() + tuning.integer("skull_lake_south.hiker_nights"))
		g.tell(_t("ss_hikers_in", {"party": _party()}))


# --- the Ring of Nine's shadows ----------------------------------------------------------------

## Today's turning day id, or "".
func turning_today() -> String:
	var g := s()
	if g.clock.day != tuning.integer("far_sites.turning_day"):
		return ""
	return ["spring_equinox", "midsummer", "autumn_equinox", "midwinter"][g.clock.season]


func _shadow_tick() -> void:
	var g := s()
	var tid := turning_today()
	if tid == "" or shadows_read.has(tid) or not g.sites.sites_open.has("ring_of_nine"):
		return
	if g.wildlife.phase() != "dawn" or g.place.park_pos().distance_to(spot("ring_of_nine")) > 6.0:
		return
	var targets: Dictionary = tuning.value("far_sites.shadows")
	if not targets.has(tid):
		return
	var to: Array = targets[tid]
	var gate: Array = g.world.meta.get("gate", [2, 1442])
	shadow_target = {"id": tid, "pos": [float(gate[0]) + float(to[0]) + 0.5, float(gate[1]) - float(to[1]) + 0.5]}
	shadows_read[tid] = true
	g.show_note(_t("far_ring_shadow"))
	changed.emit()


func _shadow_found() -> void:
	var g := s()
	var tid := str(shadow_target.get("id", ""))
	var gifts: Dictionary = tuning.value("far_sites.shadow_finds")
	var gift: Dictionary = gifts.get(tid, {})
	if gift.has("item"):
		g.backpack.add(str(gift["item"]), int(gift.get("n", 1)))
	g.show_note(_t("far_ring_found", {"what": _t("far_shadow_" + tid)}))
	count("shadow:" + tid)
	shadow_target = {}
	changed.emit()


# --- the Teeth's tune --------------------------------------------------------------------------

## The order the stones light in (the lab's tune), as stone indexes.
func tune() -> Array:
	return tuning.value("far_sites.teeth_tune")


## The stone glowing now for the tune, or -1.
func tune_stone() -> int:
	var g := s()
	if not g.creatures.aurora_now() or fact("teeth_tune") > 0:
		return -1
	# Half the tune a night: the second half waits for another aurora.
	if tune_half == 1 and tune_pos == tune().size() / 2 and tune_night == today():
		return -1
	return int(tune()[tune_pos])


func tune_half_end() -> int:
	var n := tune().size()
	return n / 2 if tune_half == 0 else n


func _tooth(i: int) -> void:
	var g := s()
	var want := tune_stone()
	if want < 0:
		g.tell(_t("far_teeth_quiet"))
		return
	if tune_night != today():
		tune_night = today()
	if i != want:
		g.tell(_t("far_teeth_wrong"))
		tune_pos = 0 if tune_half == 0 else tune().size() / 2
		return
	tune_pos += 1
	if tune_pos >= tune().size():
		count("teeth_tune")
		g.year.clue("lighthouse", "tune")
		g.show_note(_t("far_teeth_learned"))
		changed.emit()
		return
	if tune_half == 0 and tune_pos >= tune().size() / 2:
		tune_half = 1
		g.tell(_t("far_teeth_half"))
		changed.emit()
		return
	g.tell(_t("far_teeth_hum"))
	changed.emit()


# --- Right Eye's lighthouse -------------------------------------------------------------------

func _lighthouse() -> void:
	var g := s()
	if fact("logbook_read") == 0:
		count("logbook_read")
		if not g.backpack.has("lighthouse_logbook"):
			g.backpack.add("lighthouse_logbook", 1)
	# Phase 6c: the logbook grows a page each week of winter.
	g.year.clue("lighthouse", "logbook")
	g.show_note(_t("far_lighthouse") + "\n\n" + g.year.logbook_text())


# --- the coin telescope, the lake's forecast, Static Tower's dial --------------------------------

func _telescope() -> void:
	var g := s()
	for r: Dictionary in content.rows("sites"):
		var id := str(r["id"])
		var lm := str(r["landmark"])
		if g.sites.sites_found.has(id) or g.map.is_landmark_mapped(lm) or g.rumors.has(lm) or not g.regions.may_show(lm):
			continue
		g.rumors[lm] = true
		g.map.mark_landmark(lm)
		g.tell(_t("far_telescope"))
		g.jobs.mark_dirty()
		return
	g.tell(_t("far_telescope_none"))


func lake_forecast() -> PackedStringArray:
	var g := s()
	var st: Dictionary = g.vehicles.land_state()
	var seasons: Dictionary = tuning.value("far_bank.seasons")
	var line := ""
	if bool(st["frozen"]):
		line = _t("far_lake_frozen")
	elif bool(st["melt"]):
		line = _t("far_lake_melt", {"day": int(seasons["melt_days"]) + 1})
	elif g.current_weather() in ["storm", "rain", "blizzard"]:
		line = _t("far_lake_storm")
	else:
		line = _t("far_lake_open", {"day": int(seasons["freeze_day"])})
	var lines := PackedStringArray([_t("far_lake_header"), _t("far_lake_forecast", {"line": line})])
	g.hear_radio(lines)
	return lines


func turn_dial() -> void:
	var g := s()
	var fc := g.weather.forecast(today())
	count("dial_heard")
	g.year.clue("lighthouse", "radio")
	g.show_note(_t("far_dial", {"weather": content.text(g.weather.row(fc["tomorrow"])["name"]).to_lower()}))


# --- the day ----------------------------------------------------------------------------------

## Mornings: yesterday's takings from the far bank's open sites, and the
## elf post arrives.
func morning() -> void:
	var g := s()
	_deliver_post()
	_hikers_morning()
	if not lost.is_empty() and today() - int(lost["day"]) >= 2:
		lost = {}
	if paid_day == today():
		return
	paid_day = today()
	var total := 0
	var parts: PackedStringArray = []
	for r: Dictionary in _rows:
		var here := 0
		for e: Variant in [r.get("earn"), r.get("camp")]:
			if e == null:
				continue
			var amount := earn_for(r, today() - 1, e)
			here += amount
			g.park.money.earn(g.park.today(), str((e as Dictionary)["source"]), amount)
		if here <= 0:
			continue
		total += here
		parts.append("%s %s" % [_t(str(r["name"])), content.coins(here)])
	if total > 0:
		g.tell(_t("far_earned", {"money": total, "list": ", ".join(parts)}))


## What a site (or a new piece) earned on a day, by its "earn" or its "camp".
func earn_for(r: Dictionary, day: int, e: Dictionary = r["earn"]) -> int:
	var g := s()
	if bool(r.get("piece", false)):
		if not g.jobs.unlocks.has(str(r.get("needs_unlock", ""))):
			return 0
	elif not g.sites.sites_open.has(str(r["id"])):
		return 0
	var dps := g.clock.days_per_season()
	var season := posmod(day, dps * 4) / dps
	var dom := posmod(day, dps) + 1
	var sname: String = ["spring", "summer", "autumn", "winter"][season]
	if e.has("seasons") and not (e["seasons"] as Array).has(sname):
		return 0
	if str(e.get("days", "")) == "even" and dom % 2 == 1:
		return 0
	match str(e.get("only_days", "")):
		"turning":
			if dom != tuning.integer("far_sites.turning_day"):
				return 0
		"aurora":
			if not g.creatures.aurora_on(day):
				return 0
		"full_moon":
			if not g.creatures.is_full_moon_day(dom):
				return 0
	if e.has("shows") and not s().conditions.test(str(e["shows"])):
		return 0
	var n: Array = e["n"]
	var parties := int(n[0]) + absi(hash("%d:%s:%d" % [g.seed_value, str(r["id"]) + ("" if e == r["earn"] else ":camp"), day])) % (int(n[1]) - int(n[0]) + 1)
	var price := int(e.get("price", 0))
	if price <= 0:
		price = int(content.row("income_sources", str(e["source"]))["price"])
	return parties * price


# --- jobs ----------------------------------------------------------------------------------

## Whether a far site's settle step is done.
func site_settled(site_id: String) -> bool:
	var r := content.row("sites", site_id)
	var how := str(r.get("settle", ""))
	if how.begins_with("job:"):
		return s().jobs.is_done(how.substr(4))
	if how.begins_with("fact:"):
		return fact(how.substr(5)) > 0
	return true


## Where a far creature step's circle goes.
func step_pos(stp: Dictionary) -> Vector2:
	var at := str(stp.get("at", ""))
	if at.begins_with("site:"):
		var site := at.substr(5)
		if str(stp.get("kind", "")) == "lay_trail":
			var sp := lantern_spots()
			for i in sp.size():
				if not laid.has("wisps:%d" % i):
					return sp[i]
		return spot(site) if spot(site) != Vector2.INF else s().regions.spot(site)
	if at.begins_with("story:"):
		return s().weird.story_pos(at.trim_prefix("story:"))
	return Vector2.INF


func step_total(stp: Dictionary) -> int:
	if str(stp.get("spots", "")) == "fen_pools":
		return maxi(1, lantern_spots().size())
	return int(stp.get("n", 1))


## A sign may stand anywhere near an island site: there's no trail to stand
## it beside.
func sign_ok(t: Vector2i) -> bool:
	for r: Dictionary in content.rows("sites"):
		if str(r.get("reach", "trail")) == "water" and Vector2(t).distance_to(spot(str(r["id"]))) <= 12.0:
			return true
	return false


# --- debug ---------------------------------------------------------------------------------

func debug_lose() -> String:
	var g := s()
	var sites := _open_far_sites()
	var site := "hollow_giant" if sites.is_empty() else str(sites[0])
	var c := spot(site)
	if c == Vector2.INF:
		return ContentDB.lab("lab_no_far_site")
	lost = {"pos": [c.x + 6.0, c.y + 2.0], "day": today(), "place": site}
	changed.emit()
	return ContentDB.lab("lab_visitor_lost_near") % site


# --- saving --------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"watched": watched_phases, "wait_day": wait_day, "laid": laid, "deal": deal, "deal_week": deal_week.keys(),
		"traded": traded, "lost": lost, "lost_week": lost_week, "post": post, "shadows": shadows_read,
		"shadow_target": shadow_target, "tune_pos": tune_pos, "tune_night": tune_night, "tune_half": tune_half, "seen": seen_far, "paid_day": paid_day}


func from_dict(d: Dictionary) -> void:
	watched_phases = d["watched"]
	wait_day = d["wait_day"]
	laid = d["laid"]
	deal = str(d["deal"])
	deal_week = {}
	for w: Variant in d["deal_week"]:
		deal_week[int(w)] = true
	traded = d["traded"]
	lost = d["lost"]
	lost_week = int(d["lost_week"])
	post = d["post"]
	shadows_read = d["shadows"]
	shadow_target = d["shadow_target"]
	tune_pos = int(d["tune_pos"])
	tune_night = int(d["tune_night"])
	tune_half = int(d["tune_half"])
	seen_far = d["seen"]
	paid_day = int(d["paid_day"])
	_phase = ""
	_last_minute = -1
	_water = {}


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var c := s().choices
	c.add("far", "far", func(q: Dictionary, o: String) -> void:
		if o != "":
			on_choice(q["kind"], o))


## Something on the far bank changed: its view redraws.
func mark_changed() -> void:
	changed.emit()
