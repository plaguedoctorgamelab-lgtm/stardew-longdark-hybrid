class_name Jobs
extends RefCounted
## The jobs module (jobs spec, 19 November 2026). The only thing that decides
## what a job is. Jobs are content data: hand-written jobs (jobs, spoiler_jobs),
## templates filled from the park (job_templates), typed steps (job_steps) and
## rewards (rewards). Progress is worked out from the world; a step that stays
## done is recorded the first time it is true and never undone. The Jobs page,
## the pinned note, the map, the toasts and the cards all read from here or
## listen to the five signals.

signal job_added(key: String, source: String)
signal step_done(key: String, step: int)
signal step_undone(key: String, step: int)
signal job_done(key: String)
signal job_retired(key: String)
signal toast(icon: String, color: Color, text: String, sound: String)
signal noticed_now(key: String)
signal spots_changed
signal spot_worked(id: String)   # a spot worked (each cut of the pine too): its little effect plays

const TYPE_ORDER: Array[String] = ["exploring", "upkeep", "trail", "visitor", "townsfolk", "creature"]

var _s: WeakRef
var known: Dictionary = {}          # key -> job state, see _new_state
var order: Array[String] = []       # keys, in the order they were added
var spots_done: Dictionary = {}     # spot id -> true
var unlocks: Dictionary = {}        # unlock id -> true: catalog, catalog_bench ...
var travel_open: Dictionary = {}    # travel place id -> true
var seen_landmarks: Dictionary = {} # landmark id -> true: come within finding distance
var noticed_seen: Dictionary = {}   # noticeable id -> true
var more_given: Dictionary = {}     # something-more id -> true
var pinned: String = ""             # the job the player pinned, or ""
var working: String = ""            # the job last made progress on
var cards: Array = []               # finishing and season cards waiting to be shown
var draws_today: Dictionary = {}    # type -> day last drawn
var _rows: Dictionary = {}          # hand-written job id -> row
var _tpl: Dictionary = {}           # template id -> row
var _spots: Dictionary = {}         # spot id -> row
var _piece_jobs: Dictionary = {}    # new piece's spot id -> [job ids that build it]
var _defs: Dictionary = {}          # key -> filled definition, cached
var _dirty: bool = true
var _since: float = 0.0
var _away: Array = []               # jobs finished while converting an older save
var _quiet: bool = false
var rng := RandomNumberGenerator.new()
# Talking and Favors spec: what the Chief asks is a choice. His upkeep and
# trail jobs, and the template ones, are pinned on the station note board,
# Take it or Leave it; a note left stays up until the season turns. The
# radio's lost party is Take it or Leave it too.
var offers: Array = []              # {"id"} or {"tpl", "blanks"}, with "day"
var lost_offer: int = -1            # the lost party offered on the radio, or -1
var auto_take: bool = false         # tests: offers are taken as they come, as before


func _init(session: GameSession) -> void:
	_s = weakref(session)
	var c := session.content
	for r: Dictionary in c.rows("jobs") + c.rows("spoiler_jobs") + c.rows("town_favors") + c.rows("creature_jobs"):
		_rows[r["id"]] = r
	for r: Dictionary in c.rows("job_templates"):
		_tpl[r["id"]] = r
	for r: Dictionary in c.rows("job_spots") + c.rows("spoiler_job_spots"):
		_spots[r["id"]] = r
	spots_changed.connect(sync_blocks)
	# A new piece (nothing there until it's built, and it takes things) only
	# shows once a job asks for it (tracker #131: a dock went up at the pond
	# while the ranger was picking up litter, before any job wanted one).
	for k: String in _rows:
		for stp: Dictionary in _rows[k].get("steps", []):
			var sp := str(stp.get("spot", ""))
			if sp == "" or not _spots.has(sp) or not is_new_piece(sp):
				continue
			if not _piece_jobs.has(sp):
				_piece_jobs[sp] = []
			(_piece_jobs[sp] as Array).append(k)


## Spots marked "blocks" (the fire road's gate, tracker #167) are solid
## until they are done. Called whenever spots change and after a load.
func sync_blocks() -> void:
	var g := s()
	if g == null or g.world == null:
		return
	var changed := false
	for id: String in _spots:
		var r: Dictionary = _spots[id]
		if not bool(r.get("blocks", false)) or str(r.get("where", "")) != "outdoor":
			continue
		var on := not spots_done.has(id)
		for y in int(r["size"][1]):
			for x in int(r["size"][0]):
				var t := Vector2i(int(r["pos"][0]) + x, int(r["pos"][1]) + y)
				if g.world.is_blocked(t) != on:
					g.world.set_blocked(t, on)
					changed = true
	# Visitors' trail network walks through an open gate, never a shut one.
	if changed and g.park != null and g.park.net != null:
		g.park.net.mark_dirty()


## A spot that is nothing until built and takes things to build.
func is_new_piece(id: String) -> bool:
	var r: Dictionary = _spots.get(id, {})
	return not r.is_empty() and str(r.get("sprite", "")) == "" and str(r.get("sprite_done", "")) != "" \
			and not (r.get("needs", {}) as Dictionary).is_empty()


## Whether a new piece has been asked for: a job that builds it is under
## way or done. Spots that aren't new pieces are always asked for.
func piece_asked(id: String) -> bool:
	if not _piece_jobs.has(id):
		return true
	for k: String in _piece_jobs[id]:
		if known.has(k):
			return true
	return false


## A new piece's name, from the job that builds it ("A dock for Kettle Pond").
func piece_name(id: String) -> String:
	if not _piece_jobs.has(id):
		return id
	return _t(str(_rows[str(_piece_jobs[id][0])]["name"]))


## Takes down new pieces that went up before any job asked for them (old
## saves, tracker #131). Returns {spot id: its needs} for what came down.
func take_down_unasked() -> Dictionary:
	var out := {}
	for id: String in spots_done.keys():
		if _piece_jobs.has(id) and not piece_asked(id):
			spots_done.erase(id)
			out[id] = (_spots[id].get("needs", {}) as Dictionary).duplicate()
	if not out.is_empty():
		_dirty = true
		spots_changed.emit()
	return out


func s() -> GameSession:
	return _s.get_ref()


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


# --- starting, saving --------------------------------------------------------------

func new_game() -> void:
	known = {}
	order = []
	spots_done = {}
	unlocks = {}
	travel_open = {}
	seen_landmarks = {}
	noticed_seen = {}
	more_given = {}
	pinned = ""
	working = ""
	cards = []
	draws_today = {}
	_defs = {}
	_away = []
	_dirty = true
	update(true)
	spots_changed.emit()


func to_dict() -> Dictionary:
	var jobs := []
	for k: String in order:
		jobs.append(known[k])
	return {"jobs": jobs, "spots": spots_done.keys(), "unlocks": unlocks.keys(), "travel": travel_open.keys(),
		"seen": seen_landmarks.keys(), "noticed": noticed_seen.keys(), "more": more_given.keys(),
		"pinned": pinned, "working": working, "draws": draws_today.duplicate(), "offers": offers.duplicate(true), "lost_offer": lost_offer}


## Loads the jobs; an older save has none, and is converted: every job is
## worked out from the world, those already done are finished and paid, and
## one "While you were away..." card lists them.
func from_dict(d: Dictionary, older: bool) -> void:
	known = {}
	order = []
	_defs = {}
	for e: Variant in d.get("jobs", []):
		var st: Dictionary = (e as Dictionary).duplicate(true)
		var k := str(st["key"])
		if not _resolvable(st):
			continue
		for f in ["steps_done", "broken", "counts", "q", "base", "live"]:
			if not st.has(f):
				st[f] = {}
		# JSON gives every number back as a float.
		for f in ["day", "season", "year", "fin_day", "fin_season"]:
			st[f] = int(st.get(f, -1))
		for f in ["counts", "q", "base"]:
			for kk: Variant in (st[f] as Dictionary).keys():
				st[f][kk] = int(st[f][kk])
		st["paid"] = bool(st.get("paid", false))
		st["finished"] = bool(st.get("finished", false))
		known[k] = st
		order.append(k)
	spots_done = _set_of(d.get("spots", []))
	unlocks = _set_of(d.get("unlocks", []))
	travel_open = _set_of(d.get("travel", []))
	seen_landmarks = _set_of(d.get("seen", []))
	noticed_seen = _set_of(d.get("noticed", []))
	more_given = _set_of(d.get("more", []))
	pinned = str(d.get("pinned", ""))
	working = str(d.get("working", ""))
	draws_today = (d.get("draws", {}) as Dictionary).duplicate()
	offers = (d.get("offers", []) as Array).duplicate(true)
	lost_offer = int(d.get("lost_offer", -1))
	cards = []
	_away = []
	_dirty = true
	if older:
		_convert_older()
	spots_changed.emit()


func _set_of(a: Variant) -> Dictionary:
	var out := {}
	for v: Variant in a:
		out[str(v)] = true
	return out


func _resolvable(st: Dictionary) -> bool:
	if bool(st.get("tpl", false)):
		return _tpl.has(str(st["id"]))
	return _rows.has(str(st["id"]))


func _convert_older() -> void:
	var g := s()
	# The designer's park already has its catalog in use.
	unlocks["catalog"] = true
	for site: Dictionary in g.content.rows("sites"):
		for lm in [str(site["landmark"])]:
			if g.map.is_landmark_mapped(lm):
				seen_landmarks[lm] = true
	_quiet = true
	# A save from before First Days keeps the old opening job.
	if not g.first.on and not known.has("station_shipshape"):
		add("station_shipshape", "given")
	update(true)
	_quiet = false
	# A site opened and joined in the older save gets its trail travel.
	for site: Dictionary in g.content.rows("sites"):
		if g.sites.sites_open.has(site["id"]) and g.sites.site_reached(site["id"]):
			travel_open[site["id"]] = true
	if not _away.is_empty():
		cards.append({"kind": "away", "jobs": _away.duplicate()})
	_away = []


# --- definitions -------------------------------------------------------------------

## The job's definition, with any template blanks filled: {id, key, type,
## giver, name, note, size, steps, rewards, more, season, handy, noticed}.
func def(key: String) -> Dictionary:
	if _defs.has(key):
		return _defs[key]
	if not known.has(key):
		return {}
	var st: Dictionary = known[key]
	var d := {}
	if bool(st.get("tpl", false)):
		d = _fill_template(_tpl[st["id"]], st.get("blanks", {}))
	else:
		var r: Dictionary = _rows[st["id"]]
		d = r.duplicate(true)
		d["name"] = _t(r["name"])
		d["note"] = _t(r["note"])
		d["giver"] = str(r.get("giver", s().content.row("job_types", r["type"])["giver"]))
		# A Townsfolk Favor is signed by the person who asked.
		if r.has("from"):
			d["giver_name"] = str(s().content.row("townsfolk", r["from"])["name"])
	d["key"] = key
	_defs[key] = d
	return d


func _fill_template(r: Dictionary, blanks: Dictionary) -> Dictionary:
	var d := r.duplicate(true)
	var args := {}
	for b: String in blanks:
		args[b] = blanks[b]
	d["name"] = _t(r["name"], args)
	var notes: Array = r["notes"]
	var pick := int(blanks.get("_note", 0)) % notes.size()
	d["note"] = _t(notes[pick], args)
	d["giver"] = str(r.get("giver", "")) if str(r.get("giver", "")) != "" else str(s().content.row("job_types", r["type"])["giver"])
	if blanks.has("_giver"):
		d["giver_name"] = str(blanks["_giver"])
	d["steps"] = _fill(d["steps"], args)
	# The rewards' blanks too: "friendship with {person}" stopped a parcel
	# favor dead as it paid (tracker #71).
	if d.has("rewards"):
		d["rewards"] = _fill(d["rewards"], args)
	d["season"] = "template"
	return d


func _fill(v: Variant, args: Dictionary) -> Variant:
	if v is String:
		var sv := v as String
		if sv.begins_with("{") and sv.ends_with("}") and args.has(sv.substr(1, sv.length() - 2)):
			return args[sv.substr(1, sv.length() - 2)]
		# A blank inside a longer string ("place:{site_id}") is filled in
		# as text (tracker #16, #24: these were left unfilled, so the job
		# looked nowhere and never counted a can or bench).
		for a: String in args:
			sv = sv.replace("{" + a + "}", str(args[a]))
		return sv
	if v is Array:
		var out := []
		for e: Variant in v:
			out.append(_fill(e, args))
		return out
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _fill(v[k], args)
		return out
	return v


func step_label(key: String, i: int) -> String:
	var d := def(key)
	var stp: Dictionary = d["steps"][i]
	var args := {}
	if known.has(key):
		args = (known[key].get("blanks", {}) as Dictionary).duplicate()
	if str(stp.get("at", "")) == "busiest":
		args["place"] = s().park.place_name(busiest_for(key))
	# Town Talk Spec: a company favor's step says when and where.
	if str(stp["kind"]) in ["spend", "trip"] and s().ledger.is_company(key):
		var pl := s().ledger.appointment(key)
		if not pl.is_empty():
			return _t(stp["label"], args) + " (" + s().ledger.meet_words(key, pl) + ")"
	return _t(stp["label"], args)


func type_row(key: String) -> Dictionary:
	return s().content.row("job_types", def(key)["type"])


func type_color(type_id: String) -> Color:
	return Color.html("#" + str(s().content.row("job_types", type_id)["color"]))


func giver_name(key: String) -> String:
	var d := def(key)
	if d.has("giver_name"):
		return str(d["giver_name"])
	return _t(s().content.row("givers", d["giver"])["name"])


func giver_how(key: String) -> String:
	return str(s().content.row("givers", def(key)["giver"])["how"])


# --- adding jobs ---------------------------------------------------------------------

func _new_state(id: String, tpl: bool, blanks: Dictionary, source: String) -> Dictionary:
	var g := s()
	return {"key": "", "id": id, "tpl": tpl, "blanks": blanks, "source": source, "day": g.clock.absolute_day(),
		"season": g.clock.season, "year": g.clock.year, "steps_done": {}, "broken": {}, "counts": {}, "q": {}, "base": {}, "live": {},
		"finished": false, "fin_day": -1, "fin_season": -1, "paid": false, "given": [], "new": true, "noticed": source == "noticed"}


## Adds a hand-written job by id. False if it is already known.
func add(id: String, source: String) -> bool:
	if known.has(id) or not _rows.has(id):
		return false
	var st := _new_state(id, false, {}, source)
	st["key"] = id
	_put(st)
	var r: Dictionary = _rows[id]
	_on_add(id, r.get("on_add", []))
	return true


func _put(st: Dictionary) -> void:
	var k: String = st["key"]
	known[k] = st
	order.append(k)
	_defs.erase(k)
	_take_base(k)
	_dirty = true
	if not _quiet:
		var d := def(k)
		if bool(st["noticed"]):
			toast.emit(type_row(k)["icon"], type_color(d["type"]), _t("jt_noted", {"name": d["name"]}), "pencil")
			noticed_now.emit(k)
		else:
			toast.emit(type_row(k)["icon"], type_color(d["type"]), _t("jt_new_job", {"name": d["name"]}), "paper")
	job_added.emit(k, str(st["source"]))
	s().first.on_job_added(k)
	spots_changed.emit()


## What a job sets going when it appears (D3 actions): a rumor on the map,
## litter to pick up.
func _on_add(key: String, on_add: Array) -> void:
	s().actions.do_all(on_add, {"job": key})


## Records the counts a step measures from: things already standing, so
## "2 more trash cans" means more.
func _take_base(key: String) -> void:
	var d := def(key)
	var st: Dictionary = known[key]
	for i in (d["steps"] as Array).size():
		var stp: Dictionary = d["steps"][i]
		if stp["kind"] == "place" and bool(stp.get("more_than_now", false)):
			st["base"][str(i)] = _count_placed(key, stp)


func is_active(key: String) -> bool:
	return known.has(key) and not bool(known[key]["finished"])


func is_done(key: String) -> bool:
	return known.has(key) and bool(known[key]["finished"])


# --- conditions ---------------------------------------------------------------------

## The condition heads the jobs own (D3: read by session.conditions).
func register_conditions(c: Conditions) -> void:
	c.register("job_done", "jobs", func(a: String) -> bool: return is_done(a))
	c.register("job_active", "jobs", func(a: String) -> bool: return is_active(a))
	c.register("not_done", "jobs", func(a: String) -> bool: return not is_done(a))
	c.register("favor", "jobs", func(a: String) -> bool: return known.has(a))
	c.register("spot_done", "jobs", func(a: String) -> bool: return spots_done.has(a))
	# Site Jobs Rework: "days_since:spot,n": n days or more since a spot was done.
	c.register("days_since", "jobs", func(a: String) -> bool:
		var dp := a.split(",")
		return dp.size() == 2 and spots_done.has(dp[0]) and s().facts.has("day:" + dp[0]) \
				and s().clock.absolute_day() - int(s().facts.value("day:" + dp[0])) >= int(dp[1]))
	# "step_open:job,i": the job is on the clipboard and step i isn't done.
	c.register("step_open", "jobs", func(a: String) -> bool:
		var parts := a.split(",")
		return parts.size() == 2 and is_active(parts[0]) and not bool(check(parts[0], int(parts[1]))["done"]))
	c.register("rain_recent", "jobs", func(_a: String) -> bool: return int(s().facts.value("rain_day", -99)) >= s().clock.absolute_day() - 1)
	c.register("scouts_camped", "jobs", func(_a: String) -> bool: return not _scout_party().is_empty())
	c.register("site_open_any_building", "jobs", func(_a: String) -> bool: return not _open_buildings().is_empty())
	# The opening is over (Get the Station Shipshape in an older save, the gate survey now).
	c.register("start_done", "jobs", func(_a: String) -> bool: return is_done("station_shipshape") or is_done("fd_survey"))


## Stock delivered for a job is used once the job is done, so it can't be
## taken back out of the chest (tracker #59).
func _use_up_stock(d: Dictionary) -> void:
	var g := s()
	for stp: Dictionary in d.get("steps", []):
		if str(stp["kind"]) != "deliver" or stp.has("spot") or not stp.has("chest") or bool(stp.get("keep", false)):
			continue
		var chests: Array[String] = []
		if str(stp["chest"]) == "open_buildings":
			chests = _open_buildings()
		else:
			chests.append(str(stp["chest"]))
		for c in chests:
			if not g.structures.chests.has(c):
				continue
			var inv: Inventory = g.structures.chests[c]
			for it: String in stp["items"]:
				var n := mini(inv.count(it), int(stp["items"][it]))
				if n > 0:
					inv.remove(it, n)


func _open_buildings() -> Array[String]:
	var g := s()
	var out: Array[String] = []
	for id in g.structures.ids():
		if id != "ranger_station" and g.structures.is_open(id):
			out.append(id)
	return out


func _scout_party() -> Dictionary:
	for p: Dictionary in s().park.parties:
		if str(p["kind"]) == "scout_troop" and str(p.get("home", "")) != "" and not bool(p.get("gone", false)):
			return p
	return {}


# --- places ----------------------------------------------------------------------------

## A place named in job data, in tiles, or Vector2.INF when it is not known.
func _where(key: String, at: String) -> Vector2:
	var g := s()
	if at.begins_with("spot:"):
		return spot_pos(at.substr(5))
	if at.begins_with("spawn:"):
		return g.world.spawn(at.substr(6))
	if at.begins_with("place:"):
		var pl := at.substr(6)
		if pl != "gate" and not g.content.has("sites", pl):
			return Vector2.INF
		return g.park.place_spot(pl)
	if at.begins_with("pad:"):
		return g.park.pad_center(at.substr(4))
	if at.begins_with("point_xy:"):
		var xy := at.substr(9).split(",")
		return Vector2(float(xy[0]) + 0.5, float(xy[1]) + 0.5)
	if at.begins_with("point:"):
		return _point(at.substr(6), 0)
	if at == "scout_camp":
		if known.has(key) and (known[key]["blanks"] as Dictionary).has("camp_x"):
			return Vector2(float(known[key]["blanks"]["camp_x"]), float(known[key]["blanks"]["camp_y"]))
		var p := _scout_party()
		if p.is_empty():
			return Vector2.INF
		var home := g.park.place_spot(g.park._home_place(p))
		if known.has(key):
			known[key]["blanks"]["camp_x"] = home.x
			known[key]["blanks"]["camp_y"] = home.y
		return home
	if at == "lost":
		var lost: Dictionary = g.park.lost
		if lost.is_empty():
			return Vector2.INF
		return lost["center"] as Vector2
	if at == "busiest":
		return g.park.place_spot(busiest_for(key))
	return Vector2.INF


## The busiest place, chosen once when a job first asks and kept, so the
## step can name it and it doesn't move under the ranger (tracker #62).
func busiest_for(key: String) -> String:
	if not known.has(key):
		return _busiest()
	var b: Dictionary = known[key].get("blanks", {})
	if not b.has("busiest"):
		b["busiest"] = _busiest()
		known[key]["blanks"] = b
	return str(b["busiest"])


func _point(name: String, idx: int) -> Vector2:
	var pts: Dictionary = s().world.meta.get("trail_job_points", {})
	if not pts.has(name):
		return Vector2.INF
	var v: Array = pts[name]
	if v.size() > 0 and v[0] is Array:
		v = v[idx]
	return Vector2(float(v[0]) + 0.5, float(v[1]) + 0.5)


func _busiest() -> String:
	var g := s()
	var best := "gate"
	var most := -1
	for id: String in g.sites.sites_open:
		var n := 0
		for t: Vector2i in g.park.things:
			if g.park.place_of(Vector2(t)) == id:
				n += 1
		if n > most:
			most = n
			best = id
	return best


func gap(name: String) -> Dictionary:
	return (s().world.meta.get("trail_job_gaps", {}) as Dictionary).get(name, {})


# --- spots ----------------------------------------------------------------------------

func spot_row(id: String) -> Dictionary:
	return _spots.get(id, {})


func spot_ids() -> Array:
	return _spots.keys()


func spot_pos(id: String) -> Vector2:
	var r := spot_row(id)
	if r.is_empty():
		return Vector2.INF
	if str(r["where"]) != "outdoor":
		return s().door_front(r["where"])
	var p: Variant = r.get("pos", [0, 0])
	if p is String:
		var parts := (p as String).split(":")
		return _point(parts[1], int(parts[2]))
	return Vector2(float(p[0]) + float(r["size"][0]) / 2.0, float(p[1]) + 0.5)


func spot_tile(id: String) -> Vector2i:
	var p := spot_pos(id)
	var r := spot_row(id)
	if p is Vector2 and r.has("size"):
		return Vector2i(floori(p.x - float(r["size"][0]) / 2.0), floori(p.y))
	return Vector2i(floori(p.x), floori(p.y))


## Whether a spot is shown in the world now: not done (or done with a
## picture of after), and its condition holds.
func spot_shown(id: String) -> bool:
	var r := spot_row(id)
	if r.is_empty():
		return false
	if spots_done.has(id) and str(r.get("sprite_done", "")) == "":
		return false
	if not spots_done.has(id) and not piece_asked(id):
		return false
	return s().conditions.test(str(r.get("shows", "")))


## Whether a spot is there to work on now.
func spot_open(id: String) -> bool:
	return not spots_done.has(id) and spot_shown(id) and str(spot_row(id).get("action", "")) != ""


func spot_sprite(id: String) -> String:
	var r := spot_row(id)
	if spots_done.has(id):
		# The sugar shack, steaming while the sap boils (Hollowpine Woods).
		if r.has("sprite_busy") and s().regions.busy(id):
			return str(r["sprite_busy"])
		return str(r.get("sprite_done", ""))
	# A spot worked in several goes (the downed pine): a picture for each.
	if r.has("stages"):
		var st: Array = r["stages"]
		return str(st[clampi(hits_on(id), 0, st.size() - 1)])
	if r.has("sprite_winter") and s().clock.season_name() == "winter":
		return str(r["sprite_winter"])
	if r.has("sprite_autumn") and s().clock.season_name() == "autumn":
		return str(r["sprite_autumn"])
	return str(r.get("sprite", ""))


## The outdoor spot in reach for an action ("x", "axe" or "hammer"), or "".
func spot_in_reach(action: String, pos: Vector2, reach: float) -> String:
	var best := ""
	var best_d := reach + 0.6
	for id: String in _spots:
		var r: Dictionary = _spots[id]
		if str(r["where"]) != "outdoor" or str(r.get("action", "")) != action or not spot_open(id):
			continue
		var d := pos.distance_to(spot_pos(id))
		if d <= best_d:
			best_d = d
			best = id
	return best


## Works a spot: tidies it, chops it, knocks it open. Returns the text to
## say, or "" if it could not be done.
func work_spot(id: String) -> String:
	var g := s()
	var r := spot_row(id)
	if r.is_empty() or spots_done.has(id):
		return ""
	# A gate bolted on one side (the Station Road gate opens from the woods,
	# to its west): from_side is the way to stand from it.
	if r.has("from_side") and not g.place.in_building() \
			and (g.place.park_pos() - spot_pos(id)).dot(Vector2(float(r["from_side"][0]), float(r["from_side"][1]))) <= 0.0:
		g.tell(_t("hw_gate_other_side"))
		return ""
	var needs: Dictionary = r.get("needs", {})
	# Say everything it takes and what's short, not just the first thing
	# missing (tracker #69: the sawmill took its things without a word).
	var short := {}
	for it: String in needs:
		if g.crafting.have(it) < int(needs[it]):
			short[it] = int(needs[it]) - g.crafting.have(it)
	if not short.is_empty():
		g.tell(_t("jt_spot_short", {"verb": _t(str(r.get("verb", "fb_verb_repair"))), "needs": needs_text(needs), "short": needs_text(short)}))
		return ""
	# First Days: some spots take several goes (the pine's four cuts),
	# each with its own effort and time.
	if r.has("energy"):
		g.needs.spend(float(r["energy"]))
	spot_worked.emit(id)
	if int(r.get("hits", 1)) > 1 and hits_on(id) + 1 < int(r["hits"]):
		s().facts.put("hits:" + id, hits_on(id) + 1)
		_dirty = true
		spots_changed.emit()
		if int(r.get("minutes", 0)) > 0:
			g.pass_minutes(int(r["minutes"]))
		return _t(str(r.get("hit_text", "fd_cut")), {"n": hits_on(id), "total": int(r["hits"])})
	for it: String in needs:
		g.crafting._take(it, int(needs[it]))
	spots_done[id] = true
	s().facts.put("day:" + id, g.clock.absolute_day())
	if r.has("hits"):
		s().facts.put("hits:" + id, int(r["hits"]))
	var gives: Dictionary = r.get("gives", {})
	var into: Inventory = g.structures.chests.get(str(r.get("gives_to", "")), null)
	for it: String in gives:
		if into != null:
			into.add(it, int(gives[it]))
			g.pickup_shown(it, int(gives[it]))
		else:
			# What won't fit lands where the ranger stands, never lost.
			var left := g.backpack.add(it, int(gives[it]))
			if left > 0:
				g.ground.to_ground(it, left)
	var text := _t(str(r["done_text"])) if str(r.get("done_text", "")) != "" else ""
	if not needs.is_empty():
		text = (text + " " if text != "" else "") + _t("jt_spot_used", {"needs": needs_text(needs)})
	_dirty = true
	spots_changed.emit()
	if int(r.get("minutes", 0)) > 0:
		g.pass_minutes(int(r["minutes"]))
	update()
	return text


## How many goes a spot has had (the pine's cuts so far).
func hits_on(id: String) -> int:
	return int(s().facts.value("hits:" + id, 0))


## A job row's name, before the job is known.
func _name_of_row(id: String) -> String:
	return _t(str(_rows[id]["name"])) if _rows.has(id) else id


## "6 nails and 3 roofing" for a {item: n} list.
func needs_text(items: Dictionary) -> String:
	var parts: Array[String] = []
	for it: String in items:
		parts.append("%d %s" % [int(items[it]), s().content.item_name(it).to_lower()])
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, parts.size() - 1)) + " " + _t("ui_and") + " " + parts[-1]


## Whether a spot that blocks digging stands on a tile.
func spot_blocks_dig(t: Vector2i) -> bool:
	for id: String in _spots:
		var r: Dictionary = _spots[id]
		if bool(r.get("blocks_dig", false)) and not spots_done.has(id) and spot_tile(id) == t:
			return true
	return false


# --- events -----------------------------------------------------------------------------

## Something happened that a step counts: litter picked up, a bathroom
## cleaned, a badger shooed, a survey done, a stove lit, a party talked to,
## a can emptied. data: {pos, pad, place, structure, party}.
func event(kind: String, data: Dictionary) -> void:
	# Phase 7: on a day off no park job is given, finished or rewarded.
	# Townsfolk Favors aren't park jobs: they work fully on a day off
	# (Talking and Favors spec, tracker #102 and #103).
	var rest := s() != null and s().wellbeing != null and s().wellbeing.is_rest_day()
	for k: String in order:
		if not is_active(k):
			continue
		var d := def(k)
		# Tracker #154: litter picked on a day off is gone, so it still
		# counts; the job finishes on the next working day.
		if rest and str(d["type"]) != "townsfolk" and kind != "pick_up":
			continue
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if not _event_matches(k, stp, kind, data):
				continue
			# A favor's steps are done one after another: telling Wren
			# what Bev said only counts once Bev has said it.
			if str(d["type"]) == "townsfolk" and not _earlier_done(k, i) and not _any_order_ok(d, i):
				continue
			if str(d["type"]) == "townsfolk" and bool(check(k, i)["done"]):
				continue
			var key := str(i)
			if kind == "clean" and data.has("pad"):
				key = str(i) + ":" + str(data["pad"])
			elif kind == "light" and data.has("structure"):
				key = str(i) + ":" + str(data["structure"])
			known[k]["counts"][key] = int(known[k]["counts"].get(key, 0)) + int(data.get("n", 1))
			working = k
	_dirty = true
	update()


func _event_matches(key: String, stp: Dictionary, kind: String, data: Dictionary) -> bool:
	match str(stp["kind"]):
		"pick_up":
			if kind != "pick_up":
				return false
			var at := _where(key, str(stp["at"]))
			return at != Vector2.INF and (data["pos"] as Vector2).distance_to(at) <= float(stp["r"])
		"clean":
			if kind != "clean" or not stp.has("bathroom"):
				return false
			return str(stp["bathroom"]) == "all" or str(stp["bathroom"]) == str(data.get("pad", ""))
		"shoo":
			return kind == "shoo" and str(data.get("place", "")) == str(stp["place"])
		"empty":
			return kind == "empty" and str(data.get("place", "")) == str(stp["place"])
		"survey":
			if kind != "survey":
				return false
			# A favor may want a clear day, or the work done before dusk.
			if stp.has("weather") and s().current_weather() != str(stp["weather"]):
				return false
			if stp.has("before") and s().clock.minute >= int(stp["before"]):
				return false
			var at := _where(key, str(stp["at"]))
			return at != Vector2.INF and (data["pos"] as Vector2).distance_to(at) <= float(stp["r"])
		"light":
			return kind == "light"
		"talk_to":
			# Talking and Favors: a favor's talk step is asked about.
			if stp.has("topic") and str(data.get("topic", "")) != str(stp["topic"]):
				return false
			if stp.has("person"):
				return kind == "talk" and str(stp["person"]) == str(data.get("person", ""))
			return kind == "talk" and (str(stp["party"]) == str(data.get("party", "")))
		"give_to":
			return kind == "give_to" and str(stp["person"]) == str(data.get("person", "")) and str(stp["item"]) == str(data.get("item", ""))
		"collect", "help":
			# A pickup names its favor: it ticks that favor's step only.
			if data.has("key") and str(data["key"]) != key:
				return false
			return kind == str(stp["kind"]) and str(stp["place"]) == str(data.get("place", ""))
		# Talking and Favors: company favors finish with Spend time, an
		# invitation, or a park trip.
		"spend":
			return kind == "spend" and str(stp["person"]) == str(data.get("person", ""))
		"trip":
			return kind == "spend" and str(data.get("kind", "")) == "trip" and str(stp["person"]) == str(data.get("person", ""))
		"find_thing":
			return kind == "pick" and str(stp["item"]) == str(data.get("item", ""))
		"stock_woodpile", "clear_ash":
			return kind == str(stp["kind"])
	return false


## An asking-around favor: its asks in any order, the telling last.
func _any_order_ok(d: Dictionary, i: int) -> bool:
	return bool(d.get("any_order", false)) and i < (d["steps"] as Array).size() - 1


func _earlier_done(key: String, i: int) -> bool:
	for j in i:
		if not bool(check(key, j)["done"]):
			return false
	return true


# --- the step checks -------------------------------------------------------------------

## A step as it stands: {done, n, total}. n and total are given for steps
## with a count (0 and 0 otherwise).
func check(key: String, i: int) -> Dictionary:
	var st: Dictionary = known[key]
	var d := def(key)
	var stp: Dictionary = d["steps"][i]
	var kind := str(stp["kind"])
	if (st["steps_done"] as Dictionary).has(str(i)):
		return {"done": true, "n": 0, "total": 0}
	var g := s()
	# Phase 5b: a creature job's steps go in order, and read the creatures.
	if Creatures.STEP_KINDS.has(kind):
		var cr := g.creatures.step_check(stp)
		cr["done"] = bool(cr["done"]) and _earlier_done(key, i)
		return cr
	match kind:
		"pack":
			var need := needs(key)
			for it: String in need:
				if g.crafting.have(it) < int(need[it]):
					return {"done": _others_done(key, i), "n": 0, "total": 0}
			return {"done": true, "n": 0, "total": 0}
		"go_to":
			return _check_go_to(key, i, stp)
		"find":
			if stp.has("site"):
				return {"done": g.sites.sites_found.has(stp["site"]), "n": 0, "total": 0}
			return {"done": seen_landmarks.has(stp["landmark"]), "n": 0, "total": 0}
		"map":
			var lm := str(stp.get("landmark", ""))
			if stp.has("site"):
				lm = str(g.content.row("sites", stp["site"])["landmark"])
			return {"done": g.map.is_landmark_mapped(lm), "n": 0, "total": 0}
		"read":
			return {"done": g.notes_read.has(stp["note"]), "n": 0, "total": 0}
		"talk_to":
			return {"done": int(st["counts"].get(str(i), 0)) > 0, "n": 0, "total": 0}
		"clear":
			return _check_clear(stp)
		"dig":
			return _check_dig(stp)
		"join_trail":
			return {"done": joined(key, stp), "n": 0, "total": 0}
		"repair":
			if stp.has("spot"):
				# Site Jobs Rework: the railcar's step counts the pieces at hand.
				var sr := spot_row(str(stp["spot"]))
				if bool(sr.get("count_needs", false)) and not spots_done.has(stp["spot"]):
					var have := 0
					var need: Dictionary = sr.get("needs", {})
					for it: String in need:
						if g.sites.owned_anywhere(it) >= int(need[it]):
							have += 1
					return {"done": false, "n": have, "total": need.size()}
				return {"done": spots_done.has(stp["spot"]), "n": 0, "total": 0}
			var sid := str(stp["structure"])
			var parts := g.content.row("structures", sid)["repair_steps"] as Array
			var done := 0
			for rs: Dictionary in parts:
				if g.structures.step_done(sid, rs["id"]):
					done += 1
			return {"done": g.structures.is_open(sid), "n": done, "total": parts.size()}
		"sign":
			return _check_sign(key, stp)
		"place":
			var have := _count_placed(key, stp) - int(st["base"].get(str(i), 0))
			var want := int(stp["n"])
			return {"done": have >= want, "n": clampi(have, 0, want), "total": want if want > 1 else 0}
		"deliver":
			if stp.has("spot"):
				return {"done": spots_done.has(stp["spot"]), "n": 0, "total": 0}
			return _check_deliver(stp)
		"clean":
			if stp.has("spots"):
				var n := 0
				for sp: String in stp["spots"]:
					if spots_done.has(sp):
						n += 1
				var tot := (stp["spots"] as Array).size()
				return {"done": n >= tot, "n": n, "total": tot if tot > 1 else 0}
			return _check_clean(key, i, stp)
		"empty":
			return {"done": int(st["counts"].get(str(i), 0)) > 0 and not g.park.cans_need_emptying(str(stp["place"])), "n": 0, "total": 0}
		# Gate Campground: the woodpile filled, the ash cleared.
		"stock_woodpile":
			var most := g.tuning.integer("gate_camp.wood_most")
			return {"done": g.gate_camp.wood >= most, "n": g.gate_camp.wood, "total": most}
		"clear_ash":
			return {"done": not g.gate_camp.ash, "n": 0, "total": 0}
		"pick_up":
			var n := int(st["counts"].get(str(i), 0))
			var want := int(stp["n"])
			return {"done": n >= want, "n": mini(n, want), "total": want if want > 1 else 0}
		"shoo":
			return {"done": int(st["counts"].get(str(i), 0)) > 0 or g.park.badger_at(str(stp["place"])) < 0, "n": 0, "total": 0}
		"survey":
			return {"done": int(st["counts"].get(str(i), 0)) > 0, "n": 0, "total": 0}
		"light":
			# Hollowpine Halt: one building's stove.
			if stp.has("structure"):
				return {"done": int(st["counts"].get(str(i) + ":" + str(stp["structure"]), 0)) > 0, "n": 0, "total": 0}
			var bs := _open_buildings()
			var n := 0
			for b in bs:
				if int(st["counts"].get(str(i) + ":" + b, 0)) > 0:
					n += 1
			return {"done": n >= bs.size() and not bs.is_empty(), "n": n, "total": bs.size() if bs.size() > 1 else 0}
		"open":
			return {"done": g.sites.sites_open.has(stp["site"]), "n": 0, "total": 0}
		"settle":
			return {"done": g.sites.site_step_done(str(stp["site"]), "settle"), "n": 0, "total": 0}
		"give_to":
			var n := int(st["counts"].get(str(i), 0))
			var want := int(stp["n"])
			return {"done": n >= want, "n": mini(n, want), "total": want if want > 1 else 0}
		"collect":
			return {"done": int(st["counts"].get(str(i), 0)) > 0, "n": 0, "total": 0}
		"help":
			var m := int(st["counts"].get(str(i), 0))
			var want := int(stp["minutes"])
			return {"done": m >= want, "n": mini(m, want), "total": want}
		"find_thing":
			return {"done": int(st["counts"].get(str(i), 0)) > 0 or g.backpack.count(str(stp["item"])) > 0, "n": 0, "total": 0}
		"spend", "trip":
			return {"done": int(st["counts"].get(str(i), 0)) > 0, "n": 0, "total": 0}
		# First Days: the park named; a person met.
		"named":
			return {"done": g.first.park_name != "", "n": 0, "total": 0}
		"meet":
			return {"done": g.town.met.has(str(stp["person"])), "n": 0, "total": 0}
	return {"done": false, "n": 0, "total": 0}


func _others_done(key: String, i: int) -> bool:
	var d := def(key)
	for j in (d["steps"] as Array).size():
		if j == i or str(d["steps"][j]["kind"]) == "open":
			continue
		if not bool(check(key, j)["done"]):
			return false
	return true


func _check_go_to(key: String, i: int, stp: Dictionary) -> Dictionary:
	var g := s()
	var st: Dictionary = known[key]
	if str(stp["at"]) == "open_buildings":
		var bs := _open_buildings()
		var n := 0
		for b in bs:
			if int(st["counts"].get(str(i) + ":" + b, 0)) > 0:
				n += 1
			elif g.place.building() == b or (not g.place.in_building() and g.place.park_pos().distance_to(g.door_front(b)) <= float(stp["r"])):
				st["counts"][str(i) + ":" + b] = 1
				n += 1
		return {"done": n >= bs.size() and not bs.is_empty(), "n": n, "total": bs.size() if bs.size() > 1 else 0}
	if g.place.in_building():
		return {"done": false, "n": 0, "total": 0}
	var at := _where(key, str(stp["at"]))
	if at == Vector2.INF or g.place.park_pos().distance_to(at) > float(stp["r"]):
		return {"done": false, "n": 0, "total": 0}
	if stp.has("window"):
		var w: Array = stp["window"]
		if g.clock.minute < int(w[0]) or g.clock.minute > int(w[1]):
			return {"done": false, "n": 0, "total": 0}
	if stp.has("weather") and g.current_weather() != str(stp["weather"]):
		return {"done": false, "n": 0, "total": 0}
	if bool(stp.get("fresh_day", false)) and g.clock.absolute_day() <= int(st["day"]):
		return {"done": false, "n": 0, "total": 0}
	return {"done": true, "n": 0, "total": 0}


func _clear_targets(stp: Dictionary) -> Dictionary:
	# {"tiles": [obstacle tiles to clear], "spots": [spot ids]}
	var tiles: Array[Vector2i] = []
	if stp.has("points"):
		# One named set of points, or several (trunks and the brush beside them).
		var names: Array = stp["points"] if stp["points"] is Array else [stp["points"]]
		for nm: Variant in names:
			var pts: Variant = (s().world.meta.get("trail_job_points", {}) as Dictionary).get(str(nm), [])
			if pts is Array and (pts as Array).size() > 0:
				if (pts as Array)[0] is Array:
					for p: Array in pts:
						tiles.append(Vector2i(int(p[0]), int(p[1])))
				else:
					tiles.append(Vector2i(int(pts[0]), int(pts[1])))
	if stp.has("gap_brush"):
		var gp := gap(str(stp["gap_brush"]))
		for p: Array in gp.get("tiles", []):
			var t := Vector2i(int(p[0]), int(p[1]))
			if s().world.object_at(t) == "brush":
				tiles.append(t)
	return {"tiles": tiles, "spots": stp.get("spots", [])}


func _check_clear(stp: Dictionary) -> Dictionary:
	var g := s()
	var tg := _clear_targets(stp)
	var n := 0
	var tot := 0
	for t: Vector2i in tg["tiles"]:
		tot += 1
		if g.land.cleared.has(t) or g.land.obstacle_at(t).is_empty():
			n += 1
	for sp: String in tg["spots"]:
		tot += 1
		if spots_done.has(sp):
			n += 1
	return {"done": n >= tot, "n": n, "total": tot if tot > 1 else 0}


## A gap is dug when trail joins its two ends; its count is the tiles of its
## line that are trail.
func _check_dig(stp: Dictionary) -> Dictionary:
	var g := s()
	if stp.has("diggings"):
		var place := str(stp["diggings"])
		for t: Vector2i in g.park.diggings:
			if g.park.place_of(Vector2(t)) == place:
				return {"done": false, "n": 0, "total": 0}
		return {"done": true, "n": 0, "total": 0}
	var gp := gap(str(stp["gap"]))
	if gp.is_empty():
		return {"done": false, "n": 0, "total": 0}
	var grounds: Array = g.tuning.value("sites.reach_grounds")
	var n := 0
	var tiles: Array = gp["tiles"]
	for p: Array in tiles:
		if grounds.has(g.world.ground_at(Vector2i(int(p[0]), int(p[1])))):
			n += 1
	var a := Vector2i(int(gp["a"][0]), int(gp["a"][1]))
	var b := Vector2i(int(gp["b"][0]), int(gp["b"][1]))
	var done := g.sites.trail_joins(a, b, 6)
	return {"done": done, "n": n if not done else tiles.size(), "total": tiles.size()}


## Whether a join_trail step's two ends are joined by trail.
func joined(key: String, stp: Dictionary) -> bool:
	var g := s()
	var to := Vector2.INF
	var to_site := ""
	if stp.has("site"):
		to_site = str(stp["site"])
	elif stp.has("point"):
		to = _point(str(stp["point"]), 0)
	if not stp.has("from_site") and not stp.has("from_point"):
		return to_site != "" and g.sites.site_reached(to_site)
	var from := Vector2.INF
	if stp.has("from_site"):
		from = g.sites.site_door(str(stp["from_site"]))
	else:
		from = _point(str(stp["from_point"]), 0)
	if to_site != "":
		to = g.sites.site_door(to_site)
	if from == Vector2.INF or to == Vector2.INF:
		return false
	return g.sites.trail_reach_near(from, to, g.tuning.integer("sites.spot_reach_tiles"))


func _check_sign(key: String, stp: Dictionary) -> Dictionary:
	var g := s()
	if stp.has("site"):
		return {"done": g.sites.site_signed(str(stp["site"])), "n": 0, "total": 0}
	var at := _where(key, str(stp["at"]))
	if at == Vector2.INF:
		return {"done": false, "n": 0, "total": 0}
	var places: Array = stp.get("places", [])
	var n := 0
	for pl: String in places:
		for t: Vector2i in g.signs.placed:
			# Measured from the tile's middle, with half a tile to spare, as
			# for things put down (tracker #29).
			if str(g.signs.placed[t]["item"]) != "trail_sign" or (Vector2(t) + Vector2(0.5, 0.5)).distance_to(at) > float(stp["r"]) + 0.5:
				continue
			if pl == "any" or str(g.signs.placed[t]["place"]) == pl:
				n += 1
				break
	return {"done": n >= places.size(), "n": n, "total": places.size() if places.size() > 1 else 0}


func _count_placed(key: String, stp: Dictionary) -> int:
	var g := s()
	var at := _where(key, str(stp["at"]))
	if at == Vector2.INF:
		return 0
	var r := float(stp["r"])
	var thing := str(stp["thing"])
	var n := 0
	for t: Vector2i in g.park.things:
		if str(g.park.things[t]["id"]) == thing and (Vector2(t) + Vector2(0.5, 0.5)).distance_to(at) <= r + 0.5:
			n += 1
	for t: Vector2i in g.signs.placed:
		if str(g.signs.placed[t]["item"]) == thing and (Vector2(t) + Vector2(0.5, 0.5)).distance_to(at) <= r + 0.5:
			n += 1
	return n


func _check_deliver(stp: Dictionary) -> Dictionary:
	var g := s()
	var chests: Array[String] = []
	if str(stp["chest"]) == "open_buildings":
		chests = _open_buildings()
	else:
		chests.append(str(stp["chest"]))
	var items: Dictionary = stp["items"]
	var n := 0
	for c in chests:
		if not g.structures.chests.has(c):
			continue
		var all := true
		for it: String in items:
			if (g.structures.chests[c] as Inventory).count(it) < int(items[it]):
				all = false
		if all:
			n += 1
	return {"done": n >= chests.size() and not chests.is_empty(), "n": n, "total": chests.size() if chests.size() > 1 else 0}


func _check_clean(key: String, i: int, stp: Dictionary) -> Dictionary:
	var g := s()
	var st: Dictionary = known[key]
	var pads: Array[String] = []
	if str(stp["bathroom"]) == "all":
		for p: String in g.park.built_pads("bathroom"):
			pads.append(p)
	else:
		pads.append(str(stp["bathroom"]))
	var n := 0
	for p in pads:
		if int(st["counts"].get(str(i) + ":" + p, 0)) > 0:
			n += 1
	return {"done": n >= pads.size(), "n": n, "total": pads.size() if pads.size() > 1 else 0}


## Everything the steps still to do will need, with counts: {item: count}.
## Tools once each; materials added up.
func needs(key: String) -> Dictionary:
	var g := s()
	var d := def(key)
	var need := {}
	for i in (d["steps"] as Array).size():
		var stp: Dictionary = d["steps"][i]
		if str(stp["kind"]) == "pack":
			for it: String in stp.get("items", {}):
				need[it] = int(need.get(it, 0)) + int(stp["items"][it])
			continue
		if bool(check(key, i)["done"]):
			continue
		match str(stp["kind"]):
			"repair":
				if stp.has("spot"):
					var r := spot_row(str(stp["spot"]))
					if str(r.get("action", "")) in ["axe", "hammer"]:
						need[r["action"]] = 1
					for it: String in r.get("needs", {}):
						need[it] = maxi(int(need.get(it, 0)), int(r["needs"][it]))
				else:
					var sid := str(stp["structure"])
					for rs: Dictionary in g.content.row("structures", sid)["repair_steps"]:
						if int(g.structures.progress[sid][rs["id"]]) > 0:
							continue
						for m: String in rs["materials"]:
							need[m] = int(need.get(m, 0)) + int(rs["materials"][m])
					need["hammer"] = 1
			"dig", "join_trail":
				need["shovel"] = 1
			"clear":
				var tg := _clear_targets(stp)
				for t: Vector2i in tg["tiles"]:
					var ob := g.land.obstacle_at(t)
					if not ob.is_empty():
						need[str(g.content.row("obstacles", ob["id"])["tool"])] = 1
				for sp: String in tg["spots"]:
					var r := spot_row(sp)
					if not spots_done.has(sp) and str(r.get("action", "")) in ["axe", "hammer"]:
						need[r["action"]] = 1
				if stp.has("tool"):
					need[stp["tool"]] = 1
			"sign":
				var c := check(key, i)
				var missing := 1
				if int(c["total"]) > 0:
					missing = int(c["total"]) - int(c["n"])
				need["trail_sign"] = int(need.get("trail_sign", 0)) + missing
				need["hammer"] = 1
			"place":
				var c := check(key, i)
				var want := int(stp["n"])
				var have := int(c["n"]) if int(c["total"]) > 0 else 0
				var item := str(stp["thing"])
				need[item] = int(need.get(item, 0)) + want - have
				if item == "cairn" or s().content.row("items", item).get("needs_tool", "") == "hammer":
					need["hammer"] = 1
			"deliver":
				if stp.has("spot"):
					for it: String in stp.get("items", {}):
						need[it] = int(need.get(it, 0)) + int(stp["items"][it])
				else:
					# Typed, so a single chest doesn't throw (found by the Player Bot:
					# the job card's "needs" stopped short at the wood box).
					var chests: Array[String] = []
					if str(stp["chest"]) == "open_buildings":
						chests = _open_buildings()
					else:
						chests.append(str(stp["chest"]))
					for it: String in stp["items"]:
						var more := 0
						for c: String in chests:
							if g.structures.chests.has(c):
								more += maxi(0, int(stp["items"][it]) - (g.structures.chests[c] as Inventory).count(it))
						if more > 0:
							need[it] = int(need.get(it, 0)) + more
			"light":
				need["firewood"] = int(need.get("firewood", 0)) + maxi(1, _open_buildings().size())
			"survey":
				for it in ["map", "compass"]:
					need[it] = 1
	return need


## Where to get something a job needs, in a few words, or "".
func where_to_get(key: String, item: String) -> String:
	var g := s()
	var d := def(key)
	for stp: Dictionary in d["steps"]:
		if str(stp.get("from_spot", "")) != "" and str(stp.get("thing", "")) == item and not spots_done.has(str(stp["from_spot"])):
			return _t("jt_where_spot")
	var lock := catalog_lock(item)
	if lock != "" and g.guide.where_to_get(item) == _t("where_order"):
		return _t("jt_where_locked_catalog", {"what": _t("jt_lock_" + lock)})
	return g.guide.where_to_get(item)


## The unlock a catalog item waits for, or "" when it can be ordered.
func catalog_lock(item: String) -> String:
	if not unlocks.has("catalog"):
		return "catalog"
	for r: Dictionary in s().content.rows("catalog"):
		if str(r.get("item", "")) == item and str(r.get("unlock", "")) != "" and not unlocks.has(str(r["unlock"]).trim_prefix("catalog_")) and not unlocks.has(str(r["unlock"])):
			return str(r["unlock"]).trim_prefix("catalog_")
	return ""


# --- the tick ---------------------------------------------------------------------------

func mark_dirty() -> void:
	_dirty = true


## Called each frame by the session: checks jobs a few times a second, or at
## once when something changed.
func process(real_delta: float) -> void:
	_since += real_delta
	if _dirty or _since >= 0.5:
		update()


## Works everything out: new jobs, noticed jobs, steps done and undone, jobs
## finished. force skips the wait.
func update(_force: bool = false) -> void:
	_since = 0.0
	_dirty = false
	var g := s()
	if g == null:
		return
	_watch_landmarks()
	if g.wellbeing != null and g.wellbeing.is_rest_day():
		# Favors still finish and pay on a day off; park jobs wait.
		for k: String in order.duplicate():
			if is_active(k) and str(def(k)["type"]) == "townsfolk":
				_update_job(k)
		return
	g.first.release()
	_appear()
	_notice()
	_lost_party()
	g.first.watch()
	for k: String in order.duplicate():
		if is_active(k):
			_update_job(k)


func _watch_landmarks() -> void:
	var g := s()
	if g.place.in_building():
		return
	var r := g.tuning.num("sites.find_radius_tiles")
	for lm: String in ["broken_bridge"]:
		if not seen_landmarks.has(lm) and g.place.park_pos().distance_to(g.world.landmark_pos(lm)) <= r:
			seen_landmarks[lm] = true


## Adds the hand-written jobs whose time has come. Seasonal jobs appear only
## on a season's first morning (the season's turn).
func _appear(season_turn: bool = false) -> void:
	for id: String in _rows:
		var r: Dictionary = _rows[id]
		if known.has(id) or bool(r.get("noticed", false)) or r.has("offer"):
			continue
		var season := str(r.get("season", "until_done"))
		if season not in ["until_done", "template"]:
			if not season_turn or s().facts.has("retired:%s:%d" % [id, s().clock.year]):
				continue
		if s().conditions.test(str(r["appears"])):
			if _goes_on_board(id):
				_offer({"id": id})
			elif not s().first.hold_back(id):
				add(id, "given")


## The Chief's upkeep and trail jobs go on the station note board; the
## first job, and the story's exploring jobs, join at once.
func _goes_on_board(id: String) -> bool:
	if auto_take or id == "station_shipshape" or id in FirstDays.CHAIN:
		return false
	var r: Dictionary = _rows[id]
	return str(r.get("giver", "")) == "chief" and str(r["type"]) in ["upkeep", "trail"]


func _offer(o: Dictionary) -> void:
	var k := _offer_key(o)
	for e: Dictionary in offers:
		if _offer_key(e) == k:
			return
	o["day"] = s().clock.absolute_day()
	offers.append(o)
	if not _quiet:
		toast.emit("icon_notes", Color(0.55, 0.45, 0.3), _t("jt_offer_pinned", {"name": _name_words(_offer_def(o))}), "paper")


func _offer_key(o: Dictionary) -> String:
	return str(o["id"]) if o.has("id") else "tpl:%s:%s" % [o["tpl"], str((o["blanks"] as Dictionary).get("_at", ""))]


## A job's name as words: hand-written rows hold a text id.
func _name_words(d: Dictionary) -> String:
	var n := str(d["name"])
	return _t(n) if s().content.has("text", n) else n


func _offer_def(o: Dictionary) -> Dictionary:
	if o.has("id"):
		return _rows[str(o["id"])]
	return _fill_template(_tpl[str(o["tpl"])], o["blanks"])


## The station board's notes, for its list.
func offer_options() -> Array:
	var out := []
	for i in offers.size():
		out.append({"id": str(i), "label": _t("jt_offer_line", {"name": _name_words(_offer_def(offers[i]))})})
	if lost_offer >= 0 and not s().park.lost.is_empty():
		out.append({"id": "lost", "label": _t("jt_offer_lost", {"party": s().park.party_name(s().park.lost_party())})})
	out.append({"id": "", "label": _t("ui_leave_it")})
	return out


## A note read close: what it asks, its rewards, Take it or Leave it.
func offer_text(i: int) -> String:
	var o: Dictionary = offers[i]
	var d := _offer_def(o)
	var parts := PackedStringArray([_t("jt_offer_head", {"name": _name_words(d), "who": giver_name_of(d)})])
	var note := ""
	if o.has("id"):
		note = _t(str(d.get("note", "")))
	else:
		var notes: Array = d.get("notes", [])
		if not notes.is_empty():
			note = _t(str(notes[int((o["blanks"] as Dictionary).get("_note", 0)) % notes.size()]), o["blanks"])
	if note != "":
		parts.append(note)
	parts.append(_t("fv_take_or_leave"))
	return "\n\n".join(parts)


func giver_name_of(d: Dictionary) -> String:
	var gid := str(d.get("giver", "chief"))
	var c := s().content
	return _t(str(c.row("givers", gid)["name"])) if c.has("givers", gid) else _t("jt_giver_chief_short")


func answer_offer(i: int, yes: bool) -> String:
	if i < 0 or i >= offers.size():
		return ""
	if not yes:
		return _t("fv_note_left")
	var o: Dictionary = offers[i]
	offers.remove_at(i)
	if o.has("id"):
		add(str(o["id"]), "given")
	else:
		draw(str(o["tpl"]), o["blanks"])
	return ""


## The lost party on the radio: Take it adds the search.
func answer_lost_offer(yes: bool) -> String:
	if not yes or s().park.lost.is_empty():
		return _t("jt_lost_left") if not yes else ""
	var p := s().park.lost_party()
	var key := "tpl:find_lost:%d" % int(s().park.lost["party"])
	if known.has(key):
		return ""
	var st := _new_state("find_lost", true, {"party": s().park.party_name(p), "place": s().park.lost_place_name(), "_note": 0}, "given")
	st["key"] = key
	_put(st)
	return ""


## The ranger jots a job down for themselves (First Days: "Desk's a mess",
## on first coming into the station after the day-1 chain).
func note_down(id: String) -> bool:
	if known.has(id) or not _rows.has(id):
		return false
	var st := _new_state(id, false, {}, "noticed")
	st["key"] = id
	_put(st)
	return true


func _notice() -> void:
	var g := s()
	if g.place.in_building():
		return
	if g.is_night() and not g.lantern_lit():
		return
	for n: Dictionary in g.content.rows("noticeables"):
		var nid: String = n["id"]
		if noticed_seen.has(nid) or known.has(str(n["job"])):
			continue
		var pos := Vector2.INF
		if n.has("spot"):
			pos = spot_pos(str(n["spot"]))
		else:
			pos = Vector2(float(n["pos"][0]) + 0.5, float(n["pos"][1]) + 0.5)
		if pos == Vector2.INF or g.place.park_pos().distance_to(pos) > float(n.get("radius", g.tuning.num("jobs.notice_radius_tiles"))):
			continue
		if not s().conditions.test(str(n.get("condition", ""))):
			continue
		noticed_seen[nid] = true
		var id := str(n["job"])
		var st := _new_state(id, false, {}, "noticed")
		st["key"] = id
		_put(st)
		_on_add(id, n.get("on_add", []))


## The radio's lost party is a Visitor Request: it appears with the party
## lost, and is retired (not failed) when they turn up at the gate.
func _lost_party() -> void:
	var g := s()
	var lost: Dictionary = g.park.lost
	var active := ""
	for k: String in order:
		if is_active(k) and bool(known[k]["tpl"]) and str(known[k]["id"]) == "find_lost":
			active = k
	if lost.is_empty():
		lost_offer = -1
	if not lost.is_empty() and active == "" and not auto_take:
		lost_offer = int(lost["party"])
	elif not lost.is_empty() and active == "":
		var p := g.park.lost_party()
		var key := "tpl:find_lost:%d" % int(lost["party"])
		if known.has(key):
			return
		var st := _new_state("find_lost", true, {"party": g.park.party_name(p), "place": g.park.lost_place_name(), "_note": 0}, "given")
		st["key"] = key
		_put(st)
	elif lost.is_empty() and active != "":
		var st: Dictionary = known[active]
		if int(st["counts"].get("1", 0)) == 0:
			retire(active)


func _update_job(k: String) -> void:
	var st: Dictionary = known[k]
	var d := def(k)
	if _made_pointless(k):
		_finish_half(k)
		return
	var n_steps := (d["steps"] as Array).size()
	var all := true
	for i in n_steps:
		var stp: Dictionary = d["steps"][i]
		var kind := str(stp["kind"])
		var c := check(k, i)
		var was := (st["steps_done"] as Dictionary).has(str(i)) or (st["broken"] as Dictionary).has(str(i)) == false and (st.get("live", {}) as Dictionary).has(str(i))
		var stays := _stays(kind)
		var ok := bool(c["done"])
		if kind == "open" and not _others_done(k, i):
			ok = ok and false
		# Count toasts at each quarter.
		if not ok and int(c["total"]) > 1:
			var q := int(floor(float(c["n"]) * 4.0 / float(c["total"])))
			var lastq := int(st["q"].get(str(i), 0))
			if q > lastq and q < 4:
				st["q"][str(i)] = q
				working = k
				if not _quiet:
					toast.emit(type_row(k)["icon"], type_color(d["type"]), _t("jt_count_toast", {"step": step_label(k, i), "done": c["n"], "total": c["total"]}), "")
		if not st.has("live"):
			st["live"] = {}
		var live: Dictionary = st["live"]
		if ok:
			if not live.has(str(i)) and not (st["steps_done"] as Dictionary).has(str(i)):
				live[str(i)] = true
				st["broken"].erase(str(i))
				if stays:
					st["steps_done"][str(i)] = true
				working = k
				if not _quiet and n_steps > 1:
					toast.emit("mark_tick", type_color(d["type"]), _t("jt_step_done", {"step": step_label(k, i)}), "chime")
				step_done.emit(k, i)
			elif stays:
				st["steps_done"][str(i)] = true
		else:
			all = false
			if live.has(str(i)) and not stays:
				live.erase(str(i))
				st["broken"][str(i)] = true
				if not _quiet:
					toast.emit("mark_undone", Color(0.85, 0.5, 0.15), _t("jt_step_undone", {"step": step_label(k, i)}), "low")
				step_undone.emit(k, i)
	if all:
		_finish(k)


## A template job the world has done for the ranger (a custodian cleaned the
## bathroom, the cans were emptied, the litter picked up): its need has gone
## and the ranger did none of it.
func _made_pointless(k: String) -> bool:
	var st: Dictionary = known[k]
	if not bool(st["tpl"]) or not (st["counts"] as Dictionary).is_empty() or not (st["steps_done"] as Dictionary).is_empty():
		return false
	var tid := str(st["id"])
	var check_id := str(_tpl[tid]["check"])
	if check_id not in ["bath_grubby", "cans_full", "litter_near"]:
		return false
	for b: Dictionary in candidates(tid):
		if str(b.get("_at", "")) == str(st["blanks"].get("_at", "")):
			return false
	return true


## Finishes a job done by someone else: half its money, and a line naming who.
func _finish_half(k: String) -> void:
	var g := s()
	var st: Dictionary = known[k]
	var money := 0
	for r: Dictionary in def(k).get("rewards", []):
		if str(r["kind"]) == "money":
			money += int(r["n"])
	var n := roundi(money * g.tuning.num("jobs.half_pay_share"))
	st["finished"] = true
	st["paid"] = true
	st["fin_day"] = g.clock.absolute_day()
	st["fin_season"] = g.clock.season
	if n > 0:
		g.park.money.earn(g.park.today(), "jobs", n)
	var line := _t("jt_template_retired_half", {"who": _t("jt_staff"), "n": n})
	st["given"] = [{"icon": "reward_money", "text": line}]
	if not _quiet:
		toast.emit(type_row(k)["icon"], type_color(def(k)["type"]), def(k)["name"] + ": " + line, "")
	if pinned == k:
		pinned = ""
	job_done.emit(k)


func _stays(kind: String) -> bool:
	var c := s().content
	if c.has("job_steps", kind):
		return bool(c.row("job_steps", kind)["stays_done"])
	return true


# --- finishing and rewards --------------------------------------------------------------

func _finish(k: String) -> void:
	var g := s()
	var st: Dictionary = known[k]
	st["finished"] = true
	st["fin_day"] = g.clock.absolute_day()
	st["fin_season"] = g.clock.season
	st["new"] = true
	if pinned == k:
		pinned = ""
	if working == k:
		working = ""
	var card := {"kind": "done", "key": k, "lines": [], "more": "", "unlocked": [], "map": []}
	if not bool(st["paid"]):
		st["paid"] = true
		var d := def(k)
		_use_up_stock(d)
		var before := order.duplicate()
		for r: Dictionary in d.get("rewards", []):
			var line := _give(k, r, card)
			if line != "":
				var ic := _reward_icon(str(r["kind"]))
				if str(r["kind"]) == "friendship":
					ic = "heart:%d" % Hearts.gain_quarters(g, int(r["n"]))
				card["lines"].append({"icon": ic, "text": line})
		# Jobs that wait on this one appear now, so the card can list them.
		_appear()
		var more_id := str(d.get("more", ""))
		if str(d.get("check", "")) == "badger_at":
			more_id = "more_badger" if not s().facts.has("badger_more") else ""
			s().facts.put("badger_more", true)
		if more_id != "" and not more_given.has(more_id) and s().content.has("spoiler_more", more_id):
			more_given[more_id] = true
			var mr := s().content.row("spoiler_more", more_id)
			card["more"] = _t(mr["text"])
			s().actions.do_all(mr.get("effects", []), {"text": card["more"]})
		for nk: String in order:
			if not before.has(nk):
				(card["unlocked"] as Array).append(def(nk)["name"])
		st["given"] = card["lines"].duplicate(true)
		st["more_text"] = card["more"]
		if str(d.get("done_note", "")) != "":
			card["note"] = _t(d["done_note"])
	if _quiet:
		_away.append({"name": def(k)["name"], "lines": card["lines"]})
	else:
		cards.append(card)
	spots_changed.emit()
	job_done.emit(k)


func _reward_icon(kind: String) -> String:
	var c := s().content
	return str(c.row("rewards", kind)["icon"]) if c.has("rewards", kind) else "reward_things"


## Gives one reward and says what it gave (D3: done by session.actions).
func _give(k: String, r: Dictionary, card: Dictionary) -> String:
	return s().actions.do(r, {"job": k, "card": card})


## A reward kind's value in money, for a duplicate.
func _value_of(kind: String) -> int:
	var c := s().content
	return int(c.row("rewards", kind).get("value", 0)) if c.has("rewards", kind) else 0


## The action verbs the jobs own (D3): a job's or favor's rewards, which also
## write the reward card, what a job sets going when it appears, and a hidden
## extra's effects. A duplicate reward is swapped for its value in money.
func register_actions(a: Actions) -> void:
	a.register("money", "jobs", ["n"], func(r: Dictionary, ctx: Dictionary) -> String:
		var g := s()
		var k := str(ctx.get("job", ""))
		var n := int(r["n"])
		if known.has(k) and bool(known[k]["tpl"]):
			n = roundi(n * rng.randf_range(1.0 - g.tuning.num("jobs.template_money_spread"), 1.0 + g.tuning.num("jobs.template_money_spread")))
		g.park.money.earn(g.park.today(), "jobs", n)
		return _t("jt_r_money_got", {"n": n}))
	a.register("xp", "jobs", ["skill", "n"], func(r: Dictionary, _ctx: Dictionary) -> String:
		s().skills.add_xp(str(r["skill"]), int(r["n"]))
		return _t("jt_r_xp", {"n": int(r["n"]), "skill": s().skills._skill_name(str(r["skill"]))}))
	a.register("rumor", "jobs", ["landmark"], func(r: Dictionary, ctx: Dictionary) -> String:
		var g := s()
		var lm := str(r["landmark"])
		var job := str(r.get("job", ""))
		if g.rumors.has(lm) or g.map.is_landmark_mapped(lm) or (job != "" and known.has(job)):
			if job != "" and not known.has(job) and not g.first.hold_back(job):
				add(job, "unlocked")
			return ""
		g.rumors[lm] = true
		_card_map(ctx, {"kind": "rumor", "landmark": lm})
		if job != "" and not g.first.hold_back(job):
			add(job, "unlocked")
		return _t("jt_r_rumor_got", {"name": _t(g.content.row("landmarks", lm)["name"])}))
	a.register("travel", "jobs", [], func(r: Dictionary, ctx: Dictionary) -> String:
		var place := str(r.get("site", r.get("place", "")))
		if travel_open.has(place):
			return _dup(_value_of("travel"))
		travel_open[place] = true
		_card_map(ctx, {"kind": "travel", "place": place})
		return _t(str(r["label"])) if r.has("label") else _t("jt_r_travel", {"name": s().travel.travel_name(place)}))
	a.register("reveal", "jobs", ["label"], func(r: Dictionary, ctx: Dictionary) -> String:
		var g := s()
		var at := Vector2.INF
		if r.has("landmark"):
			at = g.world.landmark_pos(str(r["landmark"]))
		elif r.has("point"):
			at = _point(str(r["point"]), 0)
		var rad := float(r.get("radius", 30))
		if r.has("radius_key"):
			rad = g.tuning.num(str(r["radius_key"]))
		if at != Vector2.INF:
			g.map.reveal_circle(at, rad)
			_card_map(ctx, {"kind": "reveal", "pos": at})
		return _t(str(r["label"])))
	a.register("unlock", "jobs", ["what"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var what := str(r["what"])
		if unlocks.has(what):
			return _dup(_value_of("unlock"))
		unlocks[what] = true
		return _t("jt_r_unlock_" + what))
	a.register("job", "jobs", ["job"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var id := str(r["job"])
		if not known.has(id):
			# The first week's cap: it joins later, and the card says so.
			if s().first.hold_back(id):
				return _t("fd_r_job_later", {"name": _name_of_row(id)})
			add(id, "unlocked")
		return _t("jt_r_job", {"name": def(id)["name"]}) if known.has(id) else "")
	a.register("story", "jobs", ["text", "label"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var g := s()
		var text := _t(str(r["text"]))
		if bool(r.get("letter", false)):
			g.park.add_letter(text, false)
		else:
			g.park.add_note(text, "story")
		return _t(str(r["label"])))
	a.register("things", "jobs", ["items"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var g := s()
		var items: Dictionary = r["items"]
		var parts: PackedStringArray = []
		var left_any := false
		for it: String in items:
			parts.append("%s x%d" % [g.content.item_name(it), int(items[it])])
			var left := g.backpack.add(it, int(items[it]))
			if left > 0:
				left_any = true
				(g.structures.chests["ranger_station"] as Inventory).add(it, left)
		var list := ", ".join(parts)
		if left_any:
			return _t("jt_r_things_chest", {"list": list, "place": _t(g.content.row("structures", "ranger_station")["name"])})
		return _t("jt_r_things_got", {"list": list}))
	a.register("card", "jobs", ["label"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var g := s()
		g.park.add_card({"day": g.park.today(), "text": _t("jt_thank_you_card"), "asks": false, "read": false, "pinned": false})
		return _t(str(r["label"])))
	for verb: String in ["tip", "note"]:
		a.register(verb, "jobs", ["label"], func(r: Dictionary, _ctx: Dictionary) -> String: return _t(str(r["label"])))
	a.register("friendship", "jobs", ["person", "n"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var g := s()
		var who := str(r["person"])
		g.town.mark_met(who)
		g.town.befriend(who, "favor", int(r["n"]))
		return Hearts.gain_words(g, int(r["n"]), who))
	a.register("recipe", "jobs", ["recipe"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var rid := str(r["recipe"])
		s().crafting.learn_recipe(rid)
		return _t("jt_r_recipe", {"name": _t(s().content.row("recipes", rid)["name"])}))
	# What a job sets going when it appears (on_add).
	a.register("mark_rumor", "jobs", ["landmark"], func(r: Dictionary, _ctx: Dictionary) -> String:
		s().rumors[str(r["landmark"])] = true
		return "")
	a.register("litter", "jobs", ["at", "n", "r"], func(r: Dictionary, ctx: Dictionary) -> String:
		var g := s()
		var key := str(ctx.get("job", ""))
		var at := _where(key, str(r["at"]))
		if at != Vector2.INF:
			g.park.scatter_litter(at, int(r["n"]), float(r["r"]), hash([g.seed_value, key]))
		return "")
	# A hidden extra's effects (spoiler_more); ctx carries its text.
	a.register("notebook", "jobs", [], func(_r: Dictionary, ctx: Dictionary) -> String:
		s().park.add_note(str(ctx.get("text", "")), "strange")
		return "")
	a.register("chest", "jobs", ["structure", "items"], func(r: Dictionary, _ctx: Dictionary) -> String:
		var g := s()
		var sid := str(r["structure"])
		if g.structures.chests.has(sid):
			for it: String in r["items"]:
				(g.structures.chests[sid] as Inventory).add(it, int(r["items"][it]))
		return "")
	a.register("stoves", "jobs", [], func(_r: Dictionary, _ctx: Dictionary) -> String:
		for b in _open_buildings():
			s().structures.light_stove(b, s().tuning.integer("warmth.stove_minutes_per_firewood"))
		return "")


## A reward's mark on the map, on the reward card (when there is one).
func _card_map(ctx: Dictionary, mark: Dictionary) -> void:
	var card: Variant = ctx.get("card", null)
	if card is Dictionary and (card as Dictionary).has("map"):
		((card as Dictionary)["map"] as Array).append(mark)


func _dup(value: int) -> String:
	if value <= 0:
		return ""
	var g := s()
	g.park.money.earn(g.park.today(), "jobs", value)
	return _t("jt_r_dup", {"n": value})


## Takes a job off the clipboard at the season's turn (or a lost party found
## by others). Nothing done is lost: it simply goes.
func retire(k: String) -> void:
	if not known.has(k):
		return
	var st: Dictionary = known[k]
	if not bool(st["tpl"]):
		s().facts.put("retired:%s:%d" % [st["id"], s().clock.year], true)
	known.erase(k)
	order.erase(k)
	_defs.erase(k)
	if pinned == k:
		pinned = ""
	if working == k:
		working = ""
	spots_changed.emit()
	job_retired.emit(k)


# --- mornings, seasons, templates -------------------------------------------------------

## Each morning: the season's turn on its first day, then template jobs
## topped up to their targets.
func morning(first_of_season: bool) -> void:
	var g := s()
	# Phase 7: a day off holds the morning's new jobs (and a season's turn)
	# until the next working morning.
	if g.wellbeing != null and g.wellbeing.is_rest_day():
		if first_of_season:
			s().facts.put("held_season_turn", true)
		s().facts.put("held_morning", true)
		return
	if s().facts.has("held_season_turn"):
		s().facts.erase("held_season_turn")
		first_of_season = true
	s().facts.erase("held_morning")
	if first_of_season and g.clock.absolute_day() > 1:
		_season_turn()
	# First Days: the spring upkeep job waits for day 3 of the first spring.
	elif g.first.on and g.clock.year == 1 and g.clock.absolute_day() + 1 == g.tuning.integer("first_days.spring_upkeep_day"):
		_appear(true)
	_draw_templates()
	update(true)


## Phase 7: today stopped being a day off (the weekly page chose another
## day): the morning that was held happens now.
func release_held() -> void:
	if s().facts.has("held_morning"):
		morning(false)


func _season_turn() -> void:
	var g := s()
	var retired := 0
	for k: String in order.duplicate():
		if not is_active(k):
			continue
		var st: Dictionary = known[k]
		var started := not (st["steps_done"] as Dictionary).is_empty() or not (st.get("live", {}) as Dictionary).is_empty()
		var d := def(k)
		var season := str(d.get("season", "until_done"))
		if started:
			continue
		if bool(st["tpl"]) and str(st["id"]) != "find_lost":
			retire(k)
			retired += 1
		elif season not in ["until_done", "template"] and season != g.clock.season_name():
			retire(k)
			retired += 1
	# 0.11.0: a finished "every_year" job (Sugaring Off) comes back each
	# time its season comes round.
	for k: String in known.keys():
		var d := def(k)
		if bool(d.get("every_year", false)) and bool(known[k].get("finished", false)) \
				and str(d.get("season", "")) == g.clock.season_name():
			known.erase(k)
			order.erase(k)
	# Notes left on the station board go when the season turns.
	offers.clear()
	var before := order.size()
	_appear(true)
	cards.append({"kind": "season", "season": g.clock.season_name(), "retired": retired, "new": maxi(0, order.size() - before)})


func _draw_templates() -> void:
	var g := s()
	# First Days: none until the opening is over, and none in the first
	# week (its jobs come from going out, not the morning's letter).
	if not g.conditions.test("start_done") or g.first.cap_on():
		return
	rng.seed = hash([g.seed_value, g.clock.absolute_day()])
	for typ: String in ["upkeep", "trail"]:
		var target := g.tuning.integer("jobs.template_target_" + typ)
		var have := 0
		for k: String in order:
			if is_active(k) and bool(known[k]["tpl"]) and def(k)["type"] == typ:
				have += 1
		var on_board := {}
		for o: Dictionary in offers:
			if o.has("tpl"):
				on_board[_offer_key(o)] = true
				if str(_tpl[str(o["tpl"])]["type"]) == typ:
					have += 1
		var per_morning := g.tuning.integer("jobs.templates_per_morning")
		var drawn := 0
		while have < target and drawn < per_morning:
			var cands := []
			for tid: String in _tpl:
				var r: Dictionary = _tpl[tid]
				if r["type"] != typ or bool(r.get("card", false)) or str(r["check"]) == "lost_party":
					continue
				for b: Dictionary in candidates(tid):
					var key := "tpl:%s:%s" % [tid, str(b.get("_at", ""))]
					if not is_active(key) and not on_board.has(key):
						cands.append([tid, b, key])
			if cands.is_empty():
				break
			var pick: Array = cands[rng.randi() % cands.size()]
			if auto_take:
				draw(pick[0], pick[1])
			else:
				_offer({"tpl": pick[0], "blanks": pick[1]})
			have += 1
			drawn += 1


## Adds a template job now with its blanks. Returns its key, or "".
func draw(tid: String, blanks: Dictionary) -> String:
	var key := "tpl:%s:%s" % [tid, str(blanks.get("_at", ""))]
	if is_active(key):
		return ""
	if known.has(key):
		known.erase(key)
		order.erase(key)
	var b := blanks.duplicate()
	b["_note"] = rng.randi() % maxi(1, (_tpl[tid]["notes"] as Array).size())
	var st := _new_state(tid, true, b, "given")
	st["key"] = key
	_put(st)
	return key


## Where a template fits in the park now: a list of blanks, one per place.
func candidates(tid: String) -> Array:
	var g := s()
	var r: Dictionary = _tpl[tid]
	var out := []
	var check_id := str(r["check"])
	var open_places: Array = ["gate"]
	for id: String in g.sites.sites_open:
		open_places.append(id)
	match check_id:
		"bath_grubby":
			for pad: String in g.park.built_pads("bathroom"):
				if g.park.bath_state(pad) in ["grubby", "filthy"]:
					var pl := str(g.park.pad_row(pad).get("place", g.park.place_of(g.park.pad_center(pad))))
					out.append(_blanks(pl, {"pad": pad}))
		"cans_full":
			for pl: String in open_places:
				if g.park.cans_need_emptying(pl, g.tuning.num("jobs.cans_full_share")):
					out.append(_blanks(pl, {}))
		"litter_near":
			for pl: String in open_places:
				var n := g.park.litter_near(g.park.place_spot(pl), 14.0)
				if n >= g.tuning.integer("jobs.litter_template_min"):
					out.append(_blanks(pl, {"count": n}))
		"few_cans":
			for pl: String in open_places:
				if pl == "gate":
					continue
				var cans := 0
				for t: Vector2i in g.park.things:
					if str(g.park.things[t]["id"]) == "trash_can" and g.park.place_of(Vector2(t)) == pl:
						cans += 1
				if cans < 2 and g.park.visits_week(pl) > 0:
					out.append(_blanks(pl, {"count": 2 - cans}))
		"no_bench":
			for pl: String in open_places:
				if pl == "gate":
					continue
				var has := false
				for t: Vector2i in g.park.things:
					if str(g.park.things[t]["id"]) == "bench" and g.park.place_of(Vector2(t)) == pl:
						has = true
				if not has:
					out.append(_blanks(pl, {}))
		"gate_wood_low":
			if g.gate_camp.built() and g.gate_camp.wood <= g.tuning.integer("gate_camp.wood_low"):
				out.append(_blanks("gate", {}))
		"gate_ash":
			if g.gate_camp.built() and g.gate_camp.ash:
				out.append(_blanks("gate", {}))
		"low_firewood":
			for b in _open_buildings():
				if g.structures.chests.has(b) and (g.structures.chests[b] as Inventory).count("firewood") < g.tuning.integer("jobs.restock_below"):
					var bl := _blanks("", {"structure": b, "building": _t(g.content.row("structures", b)["name"])})
					bl["_at"] = b
					out.append(bl)
		"badger_at":
			for b: Dictionary in g.park.badgers:
				if int(b["away_until"]) <= g.clock.absolute_day():
					out.append(_blanks(str(b["place"]), {}))
		"diggings":
			var seen := {}
			for t: Vector2i in g.park.diggings:
				var pl := g.park.place_of(Vector2(t))
				if pl != "" and not seen.has(pl):
					seen[pl] = true
					out.append(_blanks(pl, {}))
		"name_sign_gone":
			for id: String in g.sites.sites_open:
				if not g.sites.site_signed(id):
					out.append(_blanks(id, {}))
		"tree_down", "junction_no_pointer":
			pass   # needs storms that drop trees, and named junctions: not yet in the game
		# Townsfolk Favors (Phase 4, 4a step 7): one per person someone met.
		"forage_wish", "hot_dish":
			var season := g.clock.season_name()
			for id: String in _met_people():
				for it: String in _likes(id):
					if not g.content.has("items", it):
						continue
					var ok := false
					if check_id == "forage_wish":
						ok = g.content.has("forage", it) and (g.content.row("forage", it)["seasons"] as Array).has(season) and str(g.content.row("items", it)["kind"]) != "magic"
					else:
						ok = str(g.content.row("items", it)["kind"]) == "food" and g.content.has("recipes", it)
					if ok:
						out.append(_person_blanks(id, {"item": it, "item_name": g.content.item_name(it).to_lower(), "count": 4}))
						break
		"parcel":
			for id: String in _met_people():
				if not g.town.marked(id, "mayor"):
					out.append(_person_blanks(id, {}))
		"lost_thing":
			var things := ["lost_mitten", "lost_keys", "lost_locket", "lost_glasses"]
			for id: String in _met_people():
				# Someone who just had a lost thing found doesn't lose another
				# for a season (tracker #65: Marge's keys again).
				var prev := "tpl:%s:%s" % [tid, id]
				if known.has(prev) and bool(known[prev].get("finished", false)) and g.clock.absolute_day() - int(known[prev].get("fin_day", -999)) < g.clock.days_per_season():
					continue
				# Tracker #168: two people never lose the same kind of thing
				# at once, so two sets of keys can't be mixed up.
				var start := absi(hash(id)) % things.size()
				var it := ""
				for n in things.size():
					var cand: String = things[(start + n) % things.size()]
					if not g.favors.thing_out(cand, "tpl:%s:%s" % [tid, id]):
						it = cand
						break
				if it == "":
					continue
				out.append(_person_blanks(id, {"item": it, "item_name": g.content.item_name(it).to_lower(), "at": "trail"}))
		"shop_hand":
			for pl: Dictionary in g.content.rows("town_places"):
				var keepers := g.shops.keepers_of(str(pl["id"]))
				var keeper := str(keepers[0]) if not keepers.is_empty() else ""
				if str(pl["kind"]) == "shop" and keeper != "" and g.town.met.has(keeper) and g.shops.has_room(str(pl["id"])):
					var b := _person_blanks(keeper, {"place": str(pl["id"]), "shop_name": str(pl["name"])})
					b["_at"] = str(pl["id"])
					out.append(b)
	return out


func _met_people() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in s().content.rows("townsfolk"):
		if s().town.met.has(str(r["id"])):
			out.append(str(r["id"]))
	return out


## The things a person loves and likes, plain items only.
func _likes(person: String) -> Array[String]:
	var out: Array[String] = []
	var c := s().content
	if not c.has("gift_tastes", person):
		return out
	var r := c.row("gift_tastes", person)
	for it: String in (r.get("love", []) as Array) + (r.get("like", []) as Array):
		if not it.begins_with("group:"):
			out.append(it)
	return out


func _person_blanks(person: String, extra: Dictionary) -> Dictionary:
	var g := s()
	var b := {"person": person, "person_name": g.shops.first_name(person), "_giver": str(g.content.row("townsfolk", person)["name"]), "_at": person}
	b.merge(extra, true)
	return b


## The things favors collect at a place now (a parcel at the post office):
## each collect step there whose turn has come.
func collect_here(place: String) -> Array[String]:
	var out: Array[String] = []
	for w: Dictionary in collect_waiting(place):
		out.append(str(w["item"]))
	return out


## The same, with each thing's favor: [{key, item}]. M0 blocker (Mark's play
## test, 18 Dec): a thing whose collect step was ticked but which never
## reached the ranger (an old save, from when one pickup ticked every favor
## waiting there) waits again, so its favor can still finish.
func collect_waiting(place: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: String in order:
		if not is_active(k) or str(def(k)["type"]) != "townsfolk":
			continue
		var d := def(k)
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) != "collect" or str(stp["place"]) != place or not _earlier_done(k, i):
				continue
			if not bool(check(k, i)["done"]) or _collected_but_lost(k, i):
				out.append({"key": k, "item": str(stp["item"])})
	return out


## A collect step ticked whose thing is still wanted by a later give-to step
## of the same favor, but which the ranger has nowhere.
func _collected_but_lost(key: String, i: int) -> bool:
	var d := def(key)
	var item := str(d["steps"][i]["item"])
	for j in range(i + 1, (d["steps"] as Array).size()):
		var later: Dictionary = d["steps"][j]
		if str(later["kind"]) == "give_to" and str(later["item"]) == item and not bool(check(key, j)["done"]):
			return s() != null and s().sites.owned_anywhere(item) == 0
	return false


## The give-to step of an active favor that wants this item from the ranger
## for this person now: {key, i, left, keep}, or {}.
func wants(person: String, item: String) -> Dictionary:
	for k: String in order:
		if not is_active(k):
			continue
		var d := def(k)
		if str(d["type"]) != "townsfolk":
			continue
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) != "give_to" or str(stp["person"]) != person or str(stp["item"]) != item:
				continue
			if bool(check(k, i)["done"]) or not _earlier_done(k, i):
				continue
			var left := int(stp["n"]) - int(known[k]["counts"].get(str(i), 0))
			return {"key": k, "i": i, "left": left, "keep": bool(d.get("keep_items", false))}
	return {}


func _blanks(place: String, extra: Dictionary) -> Dictionary:
	var g := s()
	var b := {"site": g.park.place_name(place) if place != "" else "", "site_id": place, "_at": place}
	b.merge(extra, true)
	return b


## A suggestion card that asks for something: its template, filled. {} if
## the card's ask has none.
func card_template(card: Dictionary) -> Dictionary:
	var ev := str(card.get("event", ""))
	var map := {"want_bench": "v_bench", "want_picnic": "v_picnic", "bathroom_filthy": "v_bathroom", "lost_home": "v_sign", "no_trash_can": "v_cans"}
	if not map.has(ev) or not _tpl.has(map[ev]):
		return {}
	var g := s()
	var place := str(card.get("place", "gate"))
	var b := _blanks(place, {"card": str(card["text"])})
	if map[ev] == "v_bathroom":
		var pads := g.park.built_pads("bathroom", place)
		if pads.is_empty():
			return {}
		b["pad"] = pads[0]
	if map[ev] == "v_cans":
		b["count"] = 2
	b["_at"] = place + ":" + str(card.get("day", 0))
	b["_giver"] = _t("jt_giver_card", {"who": str(card.get("who", _t("jt_giver_visitors")))})
	return {"tid": map[ev], "blanks": b}


## Takes a card on as a job ("Take this on"). Returns the job's key or "".
func take_card(card: Dictionary) -> String:
	var t := card_template(card)
	if t.is_empty():
		return ""
	card["taken"] = true
	return draw(str(t["tid"]), t["blanks"])


# --- reading for the screens ----------------------------------------------------------

## The tab a job is on: "current", "noticed" or "done".
func tab_of(k: String) -> String:
	var st: Dictionary = known[k]
	if bool(st["finished"]):
		return "done"
	var started := not (st["steps_done"] as Dictionary).is_empty() or not (st.get("live", {}) as Dictionary).is_empty()
	if bool(st["noticed"]) and not started and pinned != k:
		return "noticed"
	return "current"


## The jobs on a tab, in the page's order: grouped by type; within a type
## pinned first, then most progress, then newest. Done: newest first.
func list(tab: String) -> Array[String]:
	var keys: Array[String] = []
	for k: String in order:
		if tab_of(k) == tab:
			keys.append(k)
	if tab == "done":
		keys.sort_custom(func(a: String, b: String) -> bool: return int(known[a]["fin_day"]) > int(known[b]["fin_day"]))
		return keys
	var idx := {}
	for i in order.size():
		idx[order[i]] = i
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ta := TYPE_ORDER.find(def(a)["type"])
		var tb := TYPE_ORDER.find(def(b)["type"])
		if ta != tb:
			return ta < tb
		if (a == pinned) != (b == pinned):
			return a == pinned
		var pa := progress(a)
		var pb := progress(b)
		if pa != pb:
			return pa > pb
		return int(idx[a]) > int(idx[b]))
	return keys


## Steps done out of steps, as a share.
func progress(k: String) -> float:
	var d := def(k)
	var n := (d["steps"] as Array).size()
	return float(steps_done_count(k)) / float(maxi(1, n))


func steps_done_count(k: String) -> int:
	if is_done(k):
		return (def(k)["steps"] as Array).size()
	var d := def(k)
	var n := 0
	for i in (d["steps"] as Array).size():
		if bool(check(k, i)["done"]):
			n += 1
	return n


## The first step not done, or -1.
func next_step(k: String) -> int:
	if is_done(k):
		return -1
	var d := def(k)
	for i in (d["steps"] as Array).size():
		if not bool(check(k, i)["done"]):
			return i
	return -1


## The job the pinned note shows: pinned, else the one last worked on.
func shown_job() -> String:
	if pinned != "" and is_active(pinned):
		return pinned
	if working != "" and is_active(working):
		return working
	return ""


func active_count() -> int:
	var n := 0
	for k: String in order:
		if is_active(k):
			n += 1
	return n


func toggle_pin(k: String) -> void:
	pinned = "" if pinned == k else k


## The job a step links to, or "" (a step another job would complete).
## "link" may list several jobs along the way (the tower's trail needs Stake
## Trail East, then West, then the pond trail): the first still to do is
## named, so a finished one never leaves the step pointing at it (tracker
## #34). With all of them done, nothing is named and the gap still to dig
## is marked instead.
func link_of(k: String, i: int) -> String:
	var stp: Dictionary = def(k)["steps"][i]
	if bool(check(k, i)["done"]):
		return ""
	var links: Variant = stp.get("link", [])
	if links is String:
		links = [links]
	for l: String in links:
		if known.has(l) and not is_done(l):
			return l
	return ""


## Where a job's next step happens, in tiles, or Vector2.INF. A place not yet
## found is never given away: those steps have no spot.
## Where "Show on map" should look for a step: its place, or for a place
## not found yet the rumor's circle (tracker #22: these showed nothing).
func map_pos(k: String, i: int) -> Vector2:
	var p := step_pos(k, i)
	if p != Vector2.INF or i < 0:
		return p
	var stp: Dictionary = def(k)["steps"][i]
	var lm := str(stp.get("landmark", ""))
	if stp.has("site"):
		lm = str(s().content.row("sites", stp["site"])["landmark"])
	if lm == "":
		return Vector2.INF
	for h: Dictionary in MapScreen.hints(s()):
		if str(h.get("id", "")) == lm:
			return h["center"]
	return Vector2.INF


func step_pos(k: String, i: int) -> Vector2:
	var g := s()
	if i < 0:
		return Vector2.INF
	var stp: Dictionary = def(k)["steps"][i]
	if Creatures.STEP_KINDS.has(str(stp["kind"])):
		return g.creatures.step_pos(stp)
	match str(stp["kind"]):
		"pack":
			return g.door_front("ranger_station")
		"find":
			return Vector2.INF
		"map", "open", "sign", "join_trail":
			if stp.has("site"):
				if not g.sites.sites_found.has(str(stp["site"])):
					return Vector2.INF
				if str(stp["kind"]) == "join_trail":
					var gp := g.sites.trail_gap(str(stp["site"]))
					if not gp.is_empty():
						return Vector2(gp["b"]) + Vector2(0.5, 0.5)
				return g.sites.site_door(str(stp["site"]))
			if stp.has("landmark"):
				return g.world.landmark_pos(str(stp["landmark"])) if seen_landmarks.has(str(stp["landmark"])) else Vector2.INF
			if stp.has("point"):
				return _point(str(stp["point"]), 0)
			if stp.has("at"):
				return _where(k, str(stp["at"]))
		"repair":
			if stp.has("spot"):
				return spot_pos(str(stp["spot"]))
			return g.door_front(str(stp["structure"]))
		"dig":
			if stp.has("gap"):
				var gp := gap(str(stp["gap"]))
				if not gp.is_empty():
					return Vector2(float(gp["a"][0]) + 0.5, float(gp["a"][1]) + 0.5)
		"clear":
			var tg := _clear_targets(stp)
			for sp: String in tg["spots"]:
				if not spots_done.has(sp):
					return spot_pos(sp)
			for t: Vector2i in tg["tiles"]:
				if not g.land.obstacle_at(t).is_empty():
					return Vector2(t) + Vector2(0.5, 0.5)
		"clean":
			if stp.has("spots"):
				for sp: String in stp["spots"]:
					if not spots_done.has(sp):
						return spot_pos(sp)
			elif str(stp.get("bathroom", "")) not in ["", "all"]:
				return g.park.pad_center(str(stp["bathroom"]))
		"place", "pick_up", "go_to", "survey":
			if str(stp.get("at", "")) == "open_buildings":
				return Vector2.INF
			return _where(k, str(stp["at"]))
		"deliver":
			if stp.has("spot"):
				return spot_pos(str(stp["spot"]))
			if str(stp["chest"]).begins_with("ranger_station"):
				return g.door_front("ranger_station")
			if str(stp["chest"]) != "open_buildings":
				return g.door_front(str(stp["chest"]))
		"empty", "shoo":
			return g.park.place_spot(str(stp["place"]))
		"stock_woodpile":
			return g.gate_camp.piece_pos("woodpile")
		"clear_ash":
			return g.gate_camp.fire_pos()
		"talk_to":
			if stp.has("person"):
				return Vector2.INF
			if str(stp["party"]) == "lost":
				return _where(k, "lost")
			return _where(k, "scout_camp")
		"find_thing":
			var b: Dictionary = known[k].get("blanks", {}) if known.has(k) else {}
			if b.has("lost_cx"):
				return Vector2(float(b["lost_cx"]), float(b["lost_cy"]))
			if stp.has("at") and not str(stp["at"]).contains("{"):
				return _where(k, str(stp["at"]))
			return Vector2.INF
		"light":
			return Vector2.INF
		"meet":
			return g.park.place_spot("gate")
	return Vector2.INF


## The dig gaps of every active job, for the map's red flags: [{a, b}].
func dig_gaps() -> Array:
	var out := []
	for k: String in order:
		if not is_active(k):
			continue
		var d := def(k)
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) == "dig" and stp.has("gap") and not bool(check(k, i)["done"]):
				var gp := gap(str(stp["gap"]))
				if not gp.is_empty():
					out.append({"a": Vector2i(int(gp["a"][0]), int(gp["a"][1])), "b": Vector2i(int(gp["b"][0]), int(gp["b"][1]))})
			elif str(stp["kind"]) == "join_trail" and stp.has("site") and not stp.has("from_site") and not bool(check(k, i)["done"]) and s().map.is_landmark_mapped(str(s().content.row("sites", stp["site"])["landmark"])):
				var gp := s().sites.trail_gap(str(stp["site"]))
				if not gp.is_empty() and link_of(k, i) == "":
					out.append(gp)
	return out


## What active jobs still want cleared, for the marks over them in the world
## (tracker #26: the burn's brush was hard to tell from its bushes).
## [{pos: tiles, top middle of the thing}]
func clear_marks() -> Array:
	var out := []
	var g := s()
	var seen := {}
	for k: String in order:
		if not is_active(k):
			continue
		var d := def(k)
		# The next step's spot to fix (the cart, the boathouse): an arrow
		# over it too, so it can be found on the ground (tracker #80).
		var ni := next_step(k)
		if ni >= 0:
			var ns: Dictionary = d["steps"][ni]
			var sid := str(ns.get("spot", ""))
			if str(ns["kind"]) == "repair" and sid != "" and not spots_done.has(sid) and spot_shown(sid) and not seen.has(sid):
				seen[sid] = true
				var sp0 := spot_pos(sid)
				if sp0 != Vector2.INF and str(spot_row(sid)["where"]) == "outdoor":
					out.append({"pos": sp0 - Vector2(0, 0.5)})
		for i in (d["steps"] as Array).size():
			var stp: Dictionary = d["steps"][i]
			if str(stp["kind"]) != "clear" or bool(check(k, i)["done"]):
				continue
			var tg := _clear_targets(stp)
			for t: Vector2i in tg["tiles"]:
				var ob := g.land.obstacle_at(t)
				if ob.is_empty() or seen.has(ob["origin"]):
					continue
				var o: Vector2i = ob["origin"]
				seen[o] = true
				var w := float(g.world.object_type(g.world.object_at(o))["size"][0])
				out.append({"pos": Vector2(o.x + w / 2.0, o.y)})
			for sp: String in tg["spots"]:
				if spots_done.has(sp):
					continue
				var p := spot_pos(sp)
				if p != Vector2.INF:
					out.append({"pos": p - Vector2(0, 0.5)})
	return out


## The map's markers: one per active job with a known next step:
## [{pos, color, pinned, name, step}].
func map_marks() -> Array:
	var out := []
	var shown := shown_job()
	for k: String in order:
		if not is_active(k):
			continue
		var i := next_step(k)
		var p := step_pos(k, i)
		if p == Vector2.INF:
			continue
		# A step that wants something put down within r shows its circle
		# (tracker #55: which marker? the map didn't say).
		var stp: Dictionary = def(k)["steps"][i]
		var r := float(stp.get("r", 0)) if str(stp["kind"]) in ["sign", "place"] and not stp.has("site") else 0.0
		# Survey spots can be done in any order: each one not yet surveyed is
		# flagged, with how near is near enough (tracker #137).
		if str(stp["kind"]) == "survey":
			var steps: Array = def(k)["steps"]
			for j in steps.size():
				var sj: Dictionary = steps[j]
				if str(sj["kind"]) != "survey" or bool(check(k, j)["done"]):
					continue
				var pj := step_pos(k, j)
				if pj != Vector2.INF:
					out.append({"pos": pj, "color": type_color(def(k)["type"]), "pinned": k == shown, "name": def(k)["name"], "step": step_label(k, j), "key": k, "r": float(sj.get("r", 0))})
			continue
		out.append({"pos": p, "color": type_color(def(k)["type"]), "pinned": k == shown, "name": def(k)["name"], "step": step_label(k, i), "key": k, "r": r})
	return out


## What a sign, cairn or park thing about to go down at t will do for the
## jobs, as lines to say (tracker #61: a sign that didn't count said
## nothing). `thing` is the item for signs and markers, the placeable id
## for park things.
func placed_feedback(t: Vector2i, thing: String, place_id: String = "") -> Array[String]:
	var out: Array[String] = []
	var g := s()
	var p := Vector2(t) + Vector2(0.5, 0.5)
	for k: String in order:
		if not is_active(k):
			continue
		var i := next_step(k)
		if i < 0:
			continue
		var stp: Dictionary = def(k)["steps"][i]
		var kind := str(stp["kind"])
		var is_sign := kind == "sign" and thing == "trail_sign" and not stp.has("site")
		if not is_sign and not (kind == "place" and str(stp.get("thing", "")) == thing):
			continue
		var at := _where(k, str(stp["at"]))
		if at == Vector2.INF:
			continue
		var r := float(stp["r"])
		var d := p.distance_to(at)
		var name := str(def(k)["name"])
		if d > r + 0.5:
			if d <= r * 4.0 + 6.0:
				out.append(_t("msg_job_place_far", {"job": name, "n": ceili(d - r)}))
			continue
		if is_sign:
			var places: Array = stp.get("places", [])
			if not places.has("any") and not places.has(place_id):
				var names := PackedStringArray()
				for pl in places:
					names.append(g.signs.place_name(str(pl)))
				out.append(_t("msg_job_sign_wrong", {"job": name, "places": ", ".join(names)}))
				continue
		out.append(_t("msg_job_place_counts", {"job": name}))
	return out


## Takes the next card waiting to be shown, or {}.
func take_card_to_show() -> Dictionary:
	if cards.is_empty():
		return {}
	# The season's card first.
	for i in cards.size():
		if str(cards[i]["kind"]) == "season":
			var c: Dictionary = cards[i]
			cards.remove_at(i)
			return c
	var c: Dictionary = cards[0]
	cards.remove_at(0)
	return c


func mark_seen(k: String) -> void:
	if known.has(k):
		known[k]["new"] = false


func any_new(tab: String) -> bool:
	for k: String in list(tab):
		if bool(known[k]["new"]):
			return true
	return false


# --- debug --------------------------------------------------------------------------------

func debug_finish(k: String) -> void:
	if not is_active(k):
		return
	var d := def(k)
	for i in (d["steps"] as Array).size():
		known[k]["steps_done"][str(i)] = true
		if not known[k].has("live"):
			known[k]["live"] = {}
		known[k]["live"][str(i)] = true
	_finish(k)


func debug_reset(k: String) -> void:
	if not known.has(k):
		return
	var st: Dictionary = known[k]
	st["steps_done"] = {}
	st["broken"] = {}
	st["counts"] = {}
	st["q"] = {}
	st["live"] = {}
	st["finished"] = false
	st["paid"] = false


func debug_lines(spoilers: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in order:
		var d := def(k)
		if bool(known[k]["noticed"]) and not spoilers:
			out.append(ContentDB.lab("lab_noticed_hidden"))
			continue
		out.append("%s  %s  %d/%d" % [k, "DONE" if is_done(k) else "", steps_done_count(k), (d["steps"] as Array).size()])
	return out


## A job spot done for good (a site's crate filled): the flags redraw.
func mark_spot_done(id: String) -> void:
	spots_done[id] = true
	mark_dirty()
	spots_changed.emit()


## A landmark seen (mapped) by the ranger.
func see_landmark(landmark_id: String) -> void:
	seen_landmarks[landmark_id] = true


## The job spots' flags redraw (a spot's state changed outside the jobs).
func mark_spots_changed() -> void:
	spots_changed.emit()


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## A filled definition is worked out again when next asked.
func drop_def(key: String) -> void:
	_defs.erase(key)


## These jobs are dropped from the list, and unpinned if pinned.
func forget(keys: Array) -> void:
	for k: String in keys:
		if known.has(k):
			known.erase(k)
			order.erase(k)
	if pinned in keys:
		pinned = ""
