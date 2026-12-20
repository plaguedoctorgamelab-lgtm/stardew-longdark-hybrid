class_name BotSteps
extends RefCounted
## Player Bot Spec, Stage 3: how a player does each kind of job step, using
## only the bot's verbs. One solver per step kind used on the main chain.
## A step kind with no solver fails the run and names the kind: that's how a
## new kind of step gets noticed.
##
## A solver does the work and returns; the runner then asks the game whether
## the step ticked. Where to go comes from the game's own "show on map"
## (Jobs.step_pos / map_pos), as the player's clipboard would show it.

const KINDS := ["find_thing", "find", "clear", "deliver", "named", "place", "clean", "meet", "survey",
		"go_to", "repair", "dig", "join_trail", "map", "open", "sign", "pick_up", "read", "pack",
		"lay_trail", "wait_at", "light", "stock_woodpile", "clear_ash", "empty", "shoo"]

var bot: Bot
var s: GameSession
var tries := {}   # "key#i" -> attempts


func _init(b: Bot) -> void:
	bot = b
	s = b.s


func has_solver(kind: String) -> bool:
	return KINDS.has(kind)


## Works on step i of job k. Returns false if the run failed.
func work(k: String, i: int) -> bool:
	var stp: Dictionary = s.jobs.def(k)["steps"][i]
	var kind := str(stp["kind"])
	var tk := "%s#%d" % [k, i]
	tries[tk] = int(tries.get(tk, 0)) + 1
	if not has_solver(kind):
		return bot.fail("no solver for step kind '%s' (%s step %d)" % [kind, k, i])
	bot.act("step %s #%d %s (try %d)" % [k, i, kind, tries[tk]])
	if not _fetch_needs(k):
		return bot.ok()
	# Something to find that's in the station's shelf or chest: take it.
	if kind == "find_thing" and _fetch(str(stp["item"]), 1):
		return true
	match kind:
		"find":
			return _find(k, i, stp)
		"map", "open":
			if stp.has("site"):
				return _site_x(k, i, stp)
			return _go_x(k, i, stp)
		"sign":
			return _sign(k, i, stp)
		"find_thing", "pick_up", "read":
			return _go_x(k, i, stp)
		"repair":
			if stp.has("structure") and not stp.has("spot"):
				return _repair_structure(k, i, str(stp["structure"]))
			return _tool_at(k, i, stp, str(stp.get("tool", "hammer")))
		"clear":
			return _tool_at(k, i, stp, str(stp.get("tool", "axe")))
		"dig", "join_trail", "lay_trail":
			return _dig(k, i, stp)
		"deliver":
			return _deliver(k, i, stp)
		"named":
			return _named()
		"place":
			return _place(k, i, stp)
		"clean", "empty", "shoo", "clear_ash", "stock_woodpile":
			return _go_x(k, i, stp)
		"meet", "wait_at":
			return _meet(k, i, stp)
		"survey":
			return _survey(k, i, stp)
		"go_to":
			return _go(k, i)
		"pack":
			return _pack(k)
		"light":
			return _light(k, i, stp)
	return bot.fail("no solver for step kind '%s'" % kind)


func _done(k: String, i: int) -> bool:
	s.jobs.update(true)
	return s.jobs.is_done(k) or bool(s.jobs.check(k, i)["done"])


## Where the step happens, as the map shows it, in the park.
func _where(k: String, i: int) -> Vector2:
	var p := s.jobs.step_pos(k, i)
	if p == Vector2.INF:
		p = s.jobs.map_pos(k, i)
	return p


## Turn to face a point (a tap of the direction key).
func face(target: Vector2) -> void:
	var to := target - bot.pos()
	if to.length() < 0.01:
		return
	var dir := Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y))
	bot.d.step(dir, 0.0001)


func _go(k: String, i: int) -> bool:
	var p := _where(k, i)
	if p == Vector2.INF:
		return bot.fail("%s step %d has no place on the map" % [k, i])
	var stp: Dictionary = s.jobs.def(k)["steps"][i]
	return bot.go("park", p, maxf(0.8, float(stp.get("r", 2)) - 0.5), k)


## Find a place from the rumor's circle on the map: walk to its middle,
## then round the circle until it's found.
func _find(k: String, i: int, stp: Dictionary) -> bool:
	var lm := str(stp.get("landmark", ""))
	if stp.has("site"):
		lm = str(s.content.row("sites", stp["site"])["landmark"])
	var center := Vector2.INF
	var radius := 4.0
	for h: Dictionary in MapScreen.hints(s):
		if str(h.get("id", "")) == lm:
			center = h["center"]
			radius = float(h.get("radius", 4.0))
	if center == Vector2.INF:
		center = _where(k, i)
	if center == Vector2.INF:
		return bot.fail("%s step %d: nothing on the map says where %s is" % [k, i, lm])
	var pts: Array[Vector2] = [center]
	for n in 8:
		pts.append(center + Vector2.from_angle(TAU * n / 8.0) * radius * 0.6)
	for p: Vector2 in pts:
		if bot.late():
			return true
		if not bot.try_go_near("park", p, k):
			if not bot.ok():
				return false
			continue
		bot.idle(0.5)
		if _done(k, i):
			return true
	return true


## A site's map and opening: X at its building's door, or at its marker
## post or cairn; yes to "Declare it open?".
func _site_x(k: String, i: int, stp: Dictionary) -> bool:
	var row := s.content.row("sites", str(stp["site"]))
	var lm := str(row["landmark"])
	var p := Vector2.INF
	if str(row.get("structure", "")) != "":
		p = s.door_front(str(row["structure"]))
	else:
		p = landmark_object(lm)
	if p == Vector2.INF:
		return bot.fail("%s step %d: no marker for %s" % [k, i, lm])
	if not bot.go_near("park", p, k):
		return false
	bot.hold_nothing()
	for n in 3:
		face(p)
		bot.x("%s %s" % [stp["kind"], lm])
		if s.pending_confirm != "" and s.pending_confirm != "sleep":
			bot.act("yes: " + s.pending_confirm)
			bot.d.confirm(true)
		bot.d.close_all()
		if _done(k, i):
			return true
	return true


## Where X reaches a landmark's post or cairn: its object's middle.
func landmark_object(lm: String) -> Vector2:
	var w := s.world
	var c0 := w.chunk_of(Vector2i(w.landmark_pos(lm)))
	var best := Vector2.INF
	var want := "landmark:" + lm
	for cy in range(c0.y - 2, c0.y + 3):
		for cx in range(c0.x - 2, c0.x + 3):
			var cc := Vector2i(cx, cy)
			for o: Array in w.objects_in_chunk(cc):
				var ot := w.object_type(str(o[2]))
				if str(ot.get("interact", "")) != want:
					continue
				var size: Array = ot["size"]
				best = Vector2(cc.x * w.chunk_size + int(o[0]) + float(size[0]) / 2.0, cc.y * w.chunk_size + int(o[1]) + float(size[1]) / 2.0)
	return best if best != Vector2.INF else w.landmark_pos(lm)


## A trail sign naming the site, put up near it.
func _sign(k: String, i: int, stp: Dictionary) -> bool:
	if not stp.has("site"):
		return _place(k, i, {"thing": "trail_sign", "r": stp.get("r", 2)})
	var lm := str(s.content.row("sites", str(stp["site"]))["landmark"])
	if not s.backpack.has("trail_sign") and not _fetch("trail_sign", 1):
		return bot.fail("%s step %d: no trail sign to put up" % [k, i])
	var center := s.sites.site_pos(str(stp["site"]))
	var r := maxf(1.5, s.tuning.num("sites.sign_distance_tiles") - 1.5)
	if not bot.go("park", center, r, k) and not bot.ok():
		return false
	bot.hold("trail_sign")
	bot.c("put up the sign")
	if str(bot.d.pending_choice.get("kind", "")) == "sign_place":
		bot.act("it names " + lm)
		bot.d.choose(lm)
	bot.d.close_all()
	return true


## Walk to the step's spot, face it and press X; then C if X did nothing.
func _go_x(k: String, i: int, stp: Dictionary) -> bool:
	var p := _where(k, i)
	if p == Vector2.INF:
		return bot.fail("%s step %d (%s) has no place on the map" % [k, i, stp["kind"]])
	if not bot.go_near("park", p, k):
		return false
	bot.hold_nothing()
	for n in 12:
		face(p)
		bot.x(str(stp["kind"]))
		bot.d.close_all()
		if _done(k, i) or _where(k, i) != p:
			return true
	return true


## Hold a tool, go to the spot, face it and press C until the spot is done.
func _tool_at(k: String, i: int, stp: Dictionary, tool: String) -> bool:
	if not s.backpack.has(tool):
		return bot.fail("%s step %d needs the %s, which isn't in the pack" % [k, i, tool])
	for target_round in 12:
		var p := _where(k, i)
		if p == Vector2.INF:
			return true
		if not bot.go("park", p, 1.2, k):
			return false
		# The obstacle there says which tool cuts it (trunks want the saw).
		var use := tool
		var ob: Dictionary = s.land.obstacle_at(Vector2i(p.floor()))
		if not ob.is_empty():
			use = str(s.content.row("obstacles", ob["id"]).get("tool", tool))
			if not s.backpack.has(use) and not _fetch(use, 1):
				return bot.fail("%s step %d needs the %s" % [k, i, use])
		bot.hold(use)
		for n in 30:
			if bot.late():
				return true
			face(p)
			bot.c(use)
			bot.idle(0.3)
			if _done(k, i) or _where(k, i) != p:
				break
		if _done(k, i):
			return true
	return true


## A building's repair: each step's materials fetched, then the hammer at
## the door until it's open.
func _repair_structure(k: String, i: int, id: String) -> bool:
	var st := s.structures
	for step: String in st.steps_remaining(id):
		var mats: Dictionary = st.step_materials(id, step)
		for it: String in mats:
			var want := int(mats[it])
			if s.backpack.count(it) < want and not _fetch(it, want - s.backpack.count(it)):
				bot.act("no %s for the %s's %s" % [it, id, step])
	var door := s.door_front(id)
	if not bot.go("park", door, 1.0, "repair " + id):
		return false
	bot.hold("hammer")
	for n in 40:
		if st.is_open(id) or bot.late():
			break
		face(door - Vector2(0, 1))
		bot.c("hammer the " + id)
		bot.idle(0.2)
		if not st.is_open(id) and st.choose_step(id, s.backpack) == "":
			bot.act("out of materials for " + id + ": " + bot._last_message())
			break
	return true


## Dig the gaps in a trail with the shovel: stand on the trail's end, face
## the next tile toward the far end, dig, step on, as a player would.
func _dig(k: String, i: int, stp: Dictionary) -> bool:
	if not s.backpack.has("shovel") and not _fetch("shovel", 1):
		return bot.fail("%s step %d needs the shovel" % [k, i])
	for round_n in 6:
		if _done(k, i) or bot.late():
			return true
		var gp := {}
		if str(stp["kind"]) == "join_trail" and stp.has("site"):
			gp = s.sites.trail_gap(str(stp["site"]))
		elif stp.has("gap"):
			gp = s.jobs.gap(str(stp["gap"]))
		if gp.is_empty():
			var gaps := s.jobs.dig_gaps()
			if gaps.is_empty():
				return true
			gp = gaps[0]
		var a := Vector2i(int(gp["a"][0]), int(gp["a"][1])) if gp["a"] is Array else Vector2i(gp["a"])
		var b := Vector2i(int(gp["b"][0]), int(gp["b"][1])) if gp["b"] is Array else Vector2i(gp["b"])
		if not _dig_line(a, b, k):
			return bot.ok()
	return true


func _is_trail(t: Vector2i) -> bool:
	return s.world.ground_at(t) in ["trail", "boards"] or s.land.dug.has(t)


## From a (on the trail) to b, digging each tile on the way.
func _dig_line(a: Vector2i, b: Vector2i, k: String) -> bool:
	var cur := a
	if not bot.go("park", Vector2(cur) + Vector2(0.5, 0.5), 0.6, "the trail's end"):
		return false
	bot.hold("shovel")
	var guard := 0
	while cur != b and guard < 200 and bot.ok() and not bot.late():
		guard += 1
		var dv := b - cur
		var steps_try: Array[Vector2i] = []
		if absi(dv.x) >= absi(dv.y):
			steps_try = [Vector2i(signi(dv.x), 0), Vector2i(0, signi(dv.y))]
		else:
			steps_try = [Vector2i(0, signi(dv.y)), Vector2i(signi(dv.x), 0)]
		var moved := false
		for st: Vector2i in steps_try:
			if st == Vector2i.ZERO:
				continue
			var nxt := cur + st
			if s.world.is_solid(nxt) and not _is_trail(nxt):
				continue
			if not _is_trail(nxt):
				bot.go("park", Vector2(cur) + Vector2(0.5, 0.5), 0.3, "stand to dig")
				bot.d.step(Vector2(st), 0.0001)
				bot.c("dig %s" % nxt)
			if _is_trail(nxt) and not s.world.is_solid(nxt):
				cur = nxt
				if not bot.go("park", Vector2(cur) + Vector2(0.5, 0.5), 0.6, "step on"):
					return false
				moved = true
				break
		if not moved:
			bot.act("can't dig on from %s toward %s: %s" % [cur, b, bot._last_message()])
			return true
	return true


## Gather what the step asks and put it in the chest it names.
func _deliver(k: String, i: int, stp: Dictionary) -> bool:
	var items: Dictionary = stp.get("items", {})
	var chest := str(stp.get("chest", ""))
	for it: String in items:
		if s.backpack.count(it) < 1 and not _fetch(it, int(items[it])):
			return bot.fail("%s step %d needs %d %s and there's none to get" % [k, i, int(items[it]), it])
	var building := chest
	var store := chest
	if chest.begins_with("ranger_station"):
		building = "ranger_station"
	if not s.interiors.has(building):
		return bot.fail("%s step %d delivers to %s, which has no inside" % [k, i, chest])
	var lay: InteriorLayout = s.interiors[building]
	var f := {}
	for row: Dictionary in lay.furniture:
		if str(row["kind"]) == "chest" and str(row.get("store", building)) == store:
			f = row
	if f.is_empty():
		return bot.fail("no chest for %s in %s" % [store, building])
	if not _to_furniture(building, f):
		return false
	bot.x("open " + store)
	if bot.d.storage.get("inventory") != s.structures.chests[store]:
		return bot.fail("X by %s didn't open %s" % [f["id"], store])
	for it: String in items:
		var put := bot.d.store(it, int(items[it]))
		bot.act("put %d %s in %s" % [put, it, store])
	bot.d.close_all()
	return true


## Walk to a piece of furniture inside a building.
func to_furniture(building: String, f: Dictionary) -> bool:
	return _to_furniture(building, f)


func _to_furniture(building: String, f: Dictionary) -> bool:
	var lay: InteriorLayout = s.interiors[building]
	var r := lay.furniture_rect(f)
	# Stand right in front of it (below, as the player does), so X opens
	# this piece and not the one beside it.
	var spot := Vector2(-1, -1)
	for dx in range(r.size.x):
		for t: Vector2i in [Vector2i(r.position.x + dx, r.end.y), Vector2i(r.position.x + dx, r.position.y - 1)]:
			if spot.x < 0 and not lay.is_solid(t) and not lay.doors.has(t):
				spot = Vector2(t) + Vector2(0.5, 0.5)
	if spot.x < 0:
		spot = Vector2(r.position) + Vector2(r.size) / 2.0
		if not bot.go("inside:" + building, spot, Vector2(r.size).length() / 2.0 + 0.9, str(f["id"])):
			return false
	elif not bot.go("inside:" + building, spot, 0.2, str(f["id"])):
		return false
	bot.hold_nothing()
	var near := lay.furniture_near(bot.pos(), s.tuning.num("world.interact_reach_tiles"))
	if str(near.get("id", "")) != str(f["id"]):
		bot.act("X would reach %s, not %s" % [near.get("id", "nothing"), f["id"]])
	return true


## The Make sheet: the carving recipe; the card asks the name.
func _named() -> bool:
	for r: Dictionary in s.content.rows("recipes"):
		if str(r["id"]).begins_with("carve_") and s.crafting.craft_problem(str(r["id"])) == "":
			bot.d.craft(str(r["id"]))
			bot.after_frame()
			return true
	return bot.fail("nothing to carve on the Make sheet (%s)" % s.crafting.craft_problem("carve_park_sign"))


func _place(k: String, i: int, stp: Dictionary) -> bool:
	var thing := str(stp["thing"])
	if not s.backpack.has(thing) and not _fetch(thing, 1):
		return bot.fail("%s step %d places a %s, and there's none in the pack" % [k, i, thing])
	var p := _where(k, i)
	if p == Vector2.INF:
		return bot.fail("%s step %d has no place" % [k, i])
	if not bot.go("park", p, maxf(0.8, float(stp.get("r", 2)) - 1.0), k):
		return false
	bot.hold(thing)
	bot.c("place " + thing)
	# A thing to set down may ask where: C again sets it.
	bot.idle(0.2)
	if not _done(k, i):
		bot.c("set it down")
	return true


func _meet(k: String, i: int, stp: Dictionary) -> bool:
	if stp.has("person"):
		if not bot.talk_with(str(stp["person"])):
			return false
		return true
	return _meet_wait(k, i, stp)


func _meet_wait(k: String, i: int, stp: Dictionary) -> bool:
	var p := _where(k, i)
	if p == Vector2.INF:
		p = s.visit.gate_front()
	if not bot.go("park", p, 2.0, k):
		return false
	for n in 240:
		bot.idle(1.0)
		if _done(k, i) or bot.late():
			return true
		# They come over and talk: say bye once they've said their piece.
		if s.convo != null and not bot.d.said.is_empty():
			var who := str(bot.d.said[-1].get("person", ""))
			bot.d.said.clear()
			if who != "":
				var row := bot.d.talk_row(who)
				if not row.is_empty():
					bot.d.talk(who, str(row[0]["id"]))
		if s.pending_confirm != "":
			bot.d.confirm(true)
	return true


func _survey(k: String, i: int, stp: Dictionary) -> bool:
	var p := _where(k, i)
	if p == Vector2.INF:
		return bot.fail("%s step %d has no survey point" % [k, i])
	if not bot.go("park", p, maxf(0.6, float(stp.get("r", 3)) - 1.5), k):
		return false
	if not bot.hold("map"):
		return bot.fail("surveying needs the map")
	bot.c("survey")
	for n in 120:
		bot.idle(0.5)
		if _done(k, i) or s.surveys.survey_steps_left <= 0:
			break
	bot.d.close_all()
	return true


func _light(k: String, i: int, stp: Dictionary) -> bool:
	return _go_x(k, i, stp)


## Pack what the job needs from the station's shelf and chest.
func _pack(k: String) -> bool:
	return _fetch_needs(k, true)


# --- getting things --------------------------------------------------------------

## The job's materials: anything short is fetched from the station first.
func _fetch_needs(k: String, all: bool = false) -> bool:
	var need: Dictionary = s.jobs.needs(k)
	for it: String in need:
		var want := int(need[it]) if typeof(need[it]) in [TYPE_INT, TYPE_FLOAT] else 1
		if s.backpack.count(it) < want and not _fetch(it, want - s.backpack.count(it)):
			bot.act("couldn't get %d %s for %s" % [want, it, k])
	return bot.ok()


## Gets n of a thing: from the station's shelf or chest, else made on the
## Make sheet (its inputs fetched first). False if neither works.
func _fetch(item: String, n: int) -> bool:
	if _take_from_station(item, n):
		return true
	if _make(item, n):
		return true
	_order(item, n)
	return false


var _ordered_day := {}   # item -> day ordered


## The catalog desk in the station: order supplies (they come in the next
## morning). Once a day per thing.
func _order(item: String, n: int) -> void:
	if not s.content.has("catalog", item) or int(_ordered_day.get(item, -1)) == s.clock.absolute_day():
		return
	var row := s.content.row("catalog", item)
	if str(row.get("kind", "")) != "supply":
		return
	var lay: InteriorLayout = s.interiors["ranger_station"]
	var desk := lay.find("catalog")
	if desk.is_empty() or not _to_furniture("ranger_station", desk):
		return
	bot.x("the catalog desk")
	if str(bot.d.pending_list.get("kind", "")) != "catalog":
		bot.act("the catalog didn't open: " + bot._last_message())
		bot.d.close_all()
		return
	var per := maxi(1, int(row.get("count", 1)))
	var times := ceili(float(n) / float(per)) + (2 if per == 1 else 0)
	var bought := 0
	for t in times:
		if s.park.money.wallet < int(row.get("price", 0)):
			break
		var before := s.park.money.wallet
		bot.d.choose_list(item)
		bot.d.pending_list = {"kind": "catalog"}
		if s.park.money.wallet < before:
			bought += 1
	_ordered_day[item] = s.clock.absolute_day()
	bot.act("ordered %d x %s from the catalog" % [bought, item])
	bot.d.close_all()


## The Make sheet (K): a recipe that makes this, its inputs fetched first.
func _make(item: String, n: int, depth: int = 0) -> bool:
	if depth > 2:
		return false
	for r: Dictionary in s.content.rows("recipes"):
		var res: Dictionary = r.get("result", {})
		if str(res.get("item", "")) != item or not s.crafting.recipes_known.has(str(r["id"])):
			continue
		if str(r.get("station", "anywhere")) != "anywhere":
			continue
		var made := 0
		var times := ceili(float(n) / float(maxi(1, int(res.get("count", 1)))))
		for t in times:
			for inp: String in r["inputs"]:
				var want := int(r["inputs"][inp])
				if s.backpack.count(inp) < want:
					if not _take_from_station(inp, want - s.backpack.count(inp)) and not _make(inp, want - s.backpack.count(inp), depth + 1):
						break
			if s.crafting.craft_problem(str(r["id"])) != "":
				break
			bot.act("make %s" % r["id"])
			bot.d.craft(str(r["id"]))
			made += 1
		return made > 0 and s.backpack.count(item) > 0
	return false


## Takes n of a thing from the station's shelf or chest. False if there's none.
func _take_from_station(item: String, n: int) -> bool:
	# The station first, then any open building whose chest holds it (the
	# saw waits in the old cabin's chest).
	var st := ""
	var where := ""
	var order: Array[String] = ["ranger_station"]
	for id: String in s.structures.ids():
		if id != "ranger_station" and s.structures.is_open(id) and s.interiors.has(id):
			order.append(id)
	for id: String in order:
		if s.structures.shelves.has(id) and (s.structures.shelves[id] as Inventory).count(item) > 0:
			st = id
			where = "shelf"
		elif s.structures.chests.has(id) and (s.structures.chests[id] as Inventory).count(item) > 0:
			st = id
			where = "chest"
		if st != "":
			break
	if where == "":
		return false
	var lay: InteriorLayout = s.interiors[st]
	var f := {}
	for row: Dictionary in lay.furniture:
		if str(row["kind"]) == where and str(row.get("store", st)) == st:
			f = row
	if f.is_empty() or not _to_furniture(st, f):
		return false
	bot.x("open the " + where)
	var got := bot.d.take(item, n)
	bot.act("took %d %s from the %s" % [got, item, where])
	bot.d.close_all()
	return got > 0
