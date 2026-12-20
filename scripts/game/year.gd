class_name Year
extends RefCounted
## Phase 6c, the year (docs/Phase 6c Spec.md): the three mysteries (the last
## ranger's journal pages, the lighthouse keeper, the wandering signs), the
## shelters as homes (the second home, the magical way between them), park
## status and Humdrum's four additions, the yearly review, the far bank's
## badges, and the lab's hidden things.
##
## What the mysteries mean, and the hidden things, are in the lab's spoiler
## notes (docs/spoilers, git-ignored). Their words are in spoiler_text and
## their places in spoiler_year; this file only keeps score.

const MYSTERIES: Array[String] = ["ranger", "lighthouse", "signs"]
const STAMPS: Array[String] = ["sites", "map", "visitors", "upkeep", "wildlife"]
const LANDING := "nose_landing"
const SHELTERS: Array[String] = ["test_cabin", "static_tower", "hollow_giant", "hemlock_tower", "cedar_knob", "hollowpine_halt"]

var _s: WeakRef
var content: ContentDB
var tuning: Tuning
var pages: Dictionary = {}        # page number (as a string) -> the day it was found
var clues: Dictionary = {}        # "mystery:clue" -> the day it went in the Log
var done: Dictionary = {}         # mystery -> the day it was stamped done
var thermos_day: int = -1         # the night the thermos was left on the step
var lamp_placed: bool = false     # the signal lamp is up by Static Tower
var answered_day: int = -1        # the night the light was answered
var wandered: Dictionary = {}     # "x,y" -> the place the sign really named
var wander_week: int = -1
var sign_clue_n: int = 0          # the next clue a turned sign leaves
var nights: Array = []            # the last nights: where the ranger slept
var wisp_lanterns: Dictionary = {}  # shelter -> true: a lantern hung by its door
var status: int = 0               # 0 Forgotten backwater .. 4 Famous destination
var status_day: Dictionary = {}   # level (as a string) -> the day it was reached
var best: Dictionary = {}         # stamp -> the best level it has had (1..5)
var reviews: Dictionary = {}      # year (as a string) -> {stamp: level}
var moods: Array = []             # the weeks' visitor moods this year
var litter_days: Array = []       # litter counted each morning this year
var camp_nights: Array = []       # the last nights: whether campers stayed
var _last_mood: float = -2.0
var _rows: Dictionary = {}


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	for r: Dictionary in content.rows("spoiler_year"):
		_rows[str(r["id"])] = r


func s() -> GameSession:
	return _s.get_ref()


func _t(id: String, args: Dictionary = {}) -> String:
	return content.text(id, args)


func today() -> int:
	return s().clock.absolute_day()


func new_game() -> void:
	from_dict({})


# --- the last ranger: journal pages ------------------------------------------------------

func page_rows() -> Array:
	return content.rows("spoiler_year").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "page")


func page_row(n: int) -> Dictionary:
	return _rows.get("page_%d" % n, {})


func has_page(n: int) -> bool:
	return pages.has(str(n))


func page_count() -> int:
	return pages.size()


## Whether a page's glint shows: not taken, and its place open.
func page_shown(n: int) -> bool:
	if has_page(n):
		return false
	var r := page_row(n)
	if r.is_empty():
		return false
	var g := s()
	match str(r["where"]):
		"outdoor":
			var site := str(r["site"])
			if site == "upfalls":
				return g.far.ledge_done
			return g.sites.sites_open.has(site)
		"landing":
			return page_count() >= tuning.integer("year.steps_open_pages")
		"raccoon", "post":
			return false
	return true   # indoors: a room the ranger can stand in is open


func take_page(n: int) -> void:
	if has_page(n):
		return
	var g := s()
	pages[str(n)] = today()
	clue("ranger", "page_%d" % n)
	var text := _t("yr_page_found", {"n": n, "of": tuning.integer("year.pages")}) + "\n\n" + _t("yr_page_%d" % n)
	if page_count() == tuning.integer("year.steps_open_pages") and not has_page(9):
		text += "\n\n" + _t("yr_pages_eight")
	g.note_read.emit(text)
	g._refresh_spot_rooms()
	g.far.changed.emit()


## The glints outdoors, for drawing: [{sprite, pos, frames, fps, site}].
func props() -> Array:
	var out: Array = []
	var g := s()
	for r: Dictionary in page_rows():
		var n := int(r["n"])
		if str(r["where"]) != "outdoor" or not page_shown(n):
			continue
		out.append({"sprite": "obj_page_glint", "pos": page_pos(n), "frames": 1, "fps": 1.0, "site": str(r["site"])})
	if lamp_placed:
		var lit := answered_day == today() and g.wildlife.phase() in ["dusk", "night"]
		out.append({"sprite": "obj_signal_lamp", "pos": lamp_pos(), "frames": 2, "fps": 0.0, "frame": 1 if lit else 0, "site": "static_tower"})
	for sh: String in wisp_lanterns:
		out.append({"sprite": "obj_shelter_lantern", "pos": lantern_pos(sh), "frames": 2, "fps": 0.0, "frame": 1 if wisp_road_open() else 0, "site": sh})
	if has_addition("bus"):
		var gate := bus_stop_pos()
		out.append({"sprite": "obj_bus_stop", "pos": gate, "frames": 1, "fps": 1.0, "site": "gate"})
		if bus_now():
			out.append({"sprite": "vehicle_park_bus", "pos": gate + Vector2(4.5, 0.4), "frames": 1, "fps": 1.0, "frame": 0, "site": "gate"})
	if g.sites.sites_open.has("hemlock_tower"):
		out.append({"sprite": "obj_fish_vane", "pos": vane_pos(), "frames": 1, "fps": 1.0, "site": "hemlock_tower"})
	if last_stall_now():
		out.append({"sprite": "obj_sprite_stall_last", "pos": last_stall_pos(), "frames": 1, "fps": 1.0, "site": "sprite_market"})
	if heron_now():
		out.append({"sprite": "creature_great_heron", "pos": g.far.ledge_pos() + Vector2(1.5, 0.2), "frames": 2, "fps": 0.3, "site": "upfalls"})
	if bigfoot_now():
		var bp := bigfoot_pos()
		out.append({"sprite": "creature_bigfoot_glimpse", "pos": bp, "frames": 1, "fps": 1.0, "site": "bigfoot"})
		out.append({"sprite": "obj_bigfoot_prints", "pos": bp + Vector2(-3, 2), "frames": 1, "fps": 1.0, "site": "bigfoot"})
	return out


func page_pos(n: int) -> Vector2:
	var r := page_row(n)
	var at: Array = r.get("at", [0, 0])
	var off := Vector2(float(at[0]), float(at[1]))
	var site := str(r["site"])
	if site == "upfalls":
		return s().far.ledge_pos() + off
	var c := s().far.spot(site)
	if c == Vector2.INF:
		c = s().sites.site_door(site)
	return c + off


## The rooms' glints: furniture rows to put in each room at start.
func room_pieces() -> Array:
	var out: Array = []
	for r: Dictionary in page_rows():
		var w := str(r["where"])
		if w in ["outdoor", "raccoon", "post"]:
			continue
		var room := LANDING if w == "landing" else w
		out.append({"room": room, "row": {"id": "page_%d" % int(r["n"]), "kind": "page", "pos": r["pos"], "size": [1, 1], "sprite": "obj_page_glint", "page": int(r["n"]), "walk": true}})
	# The station's loose floorboard (O1: its row, not code, says where it is).
	for r: Dictionary in content.rows("spoiler_year"):
		if str(r["kind"]) == "floorboard":
			out.append({"room": str(r["where"]), "row": {"id": str(r["id"]), "kind": "floorboard", "pos": [int(r["pos"][0]), int(r["pos"][1])], "size": [1, 1], "sprite": str(r["sprite"]), "walk": true}})
	return out


## The raccoons' mayor trades the page for a bottle cap, once they're settled.
func mayor_trade(item: String) -> bool:
	var g := s()
	if has_page(7) or not g.creatures.settled("raccoons"):
		return false
	if item != "bottle_cap":
		if not s().facts.has("mayor_page_said"):
			s().facts.put("mayor_page_said", true)
			g.message.emit(_t("yr_mayor_has_page"))
			return true
		return false
	g.backpack.remove("bottle_cap", 1)
	take_page(7)
	return true


# --- the landing under Nose Island --------------------------------------------------------

## X at the cave's mouth: down the steps once eight pages are in.
func cave() -> void:
	var g := s()
	if page_count() < tuning.integer("year.steps_open_pages") and not done.has("ranger"):
		g.message.emit(_t("far_cave_not_yet") if page_count() < 4 else _t("yr_cave_almost", {"n": page_count()}))
		return
	g.enter_building(LANDING)


func landing_return() -> Vector2:
	return s().far.spot("nose_island") + Vector2(0, 1.5)


## The thermos on the top step: winter, after dark, after page nine.
func leave_thermos() -> void:
	var g := s()
	if done.has("ranger"):
		g.message.emit(_t("yr_step_quiet"))
		return
	if thermos_day >= 0:
		g.message.emit(_t("yr_thermos_waiting"))
		return
	if not has_page(9):
		g.message.emit(_t("yr_step_cold"))
		return
	if g.selected_item() != "thermos_coffee":
		g.message.emit(_t("yr_step_hint"))
		return
	if g.clock.season != 3 or g.wildlife.phase() not in ["dusk", "night"]:
		g.message.emit(_t("yr_step_not_now"))
		return
	g.backpack.remove("thermos_coffee", 1)
	thermos_day = today()
	g.message.emit(_t("yr_thermos_left"))


# --- the lighthouse keeper ---------------------------------------------------------------

func clue(mystery: String, id: String) -> void:
	var key := mystery + ":" + id
	if clues.has(key):
		return
	clues[key] = today()
	if mystery != "ranger":
		s().message.emit(_t("yr_clue_logged", {"mystery": _t("yr_mystery_" + mystery)}))


func has_clue(mystery: String, id: String) -> bool:
	return clues.has(mystery + ":" + id)


func clue_count(mystery: String) -> int:
	var n := 0
	for k: String in clues:
		if k.begins_with(mystery + ":"):
			n += 1
	return n


func lighthouse_clues() -> int:
	var n := 0
	for c: String in ["radio", "tune", "logbook"]:
		if has_clue("lighthouse", c):
			n += 1
	return n


## The logbook's entries shown now: three, then one more each week of winter.
func logbook_entries() -> int:
	var g := s()
	if g.clock.year > 1:
		return 9
	if g.clock.season == 3:
		return 3 + mini(6, (g.clock.day - 1) / 7 + 1)
	return 3


func logbook_text() -> String:
	var parts := PackedStringArray([_t("far_logbook"), _t("far_logbook_entries")])
	for k in range(4, logbook_entries() + 1):
		parts.append(_t("yr_logbook_%d" % k))
	return "\n\n".join(parts)


func lamp_pos() -> Vector2:
	var p: Dictionary = s().world.structure_placement("static_tower")
	return Vector2(float(p["door"][0]) + 3.5, float(p["door"][1]) + 1.5)


func place_lamp() -> bool:
	var g := s()
	if lamp_placed or g.selected_item() != "signal_lamp":
		return false
	if g.outdoor_pos.distance_to(lamp_pos()) > 3.5:
		return false
	g.backpack.remove("signal_lamp", 1)
	lamp_placed = true
	g.far.changed.emit()
	g.message.emit(_t("yr_lamp_up"))
	return true


func lamp() -> void:
	var g := s()
	if done.has("lighthouse"):
		g.message.emit(_t("yr_lamp_hello"))
		return
	if g.wildlife.phase() not in ["dusk", "night"]:
		g.message.emit(_t("yr_lamp_day"))
		return
	if lighthouse_clues() < 3:
		g.message.emit(_t("yr_lamp_unsure", {"n": lighthouse_clues()}))
		return
	g.pending_confirm = "yr_answer"
	g.confirm_requested.emit("yr_answer", _t("yr_lamp_ask"))


func answer_light(yes: bool) -> void:
	if not yes:
		return
	answered_day = today()
	clue("lighthouse", "answered")
	s().far.changed.emit()
	s().note_read.emit(_t("yr_lamp_answered"))


# --- the wandering signs -----------------------------------------------------------------

func _sign_key(t: Vector2i) -> String:
	return "%d,%d" % [t.x, t.y]


func _key_tile(k: String) -> Vector2i:
	var p := k.split(",")
	return Vector2i(int(p[0]), int(p[1]))


func signs() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for t: Vector2i in s().signs.placed:
		var p: Dictionary = s().signs.placed[t]
		if str(p["item"]) == "trail_sign" and str(p.get("place", "")) != "":
			out.append(t)
	return out


func is_wandered(t: Vector2i) -> bool:
	return wandered.has(_sign_key(t))


## Once a week from summer, one unstamped sign turns overnight.
func _wander() -> void:
	var g := s()
	if done.has("signs") or (g.clock.year == 1 and g.clock.season < tuning.integer("year.signs_from_season")):
		return
	var list := signs().filter(func(t: Vector2i) -> bool: return not bool(g.signs.placed[t].get("stamped", false)) and not is_wandered(t))
	if signs().size() < tuning.integer("year.signs_min") or list.is_empty():
		return
	var week := today() / 7
	if week == wander_week:
		return
	wander_week = week
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g.seed_value, "wander", week])
	var t: Vector2i = list[rng.randi() % list.size()]
	var was := str(g.signs.placed[t]["place"])
	var to := ""
	for sh: String in SHELTERS + ["hollow_giant", "ranger_station"]:
		if sh != was and g.content.has("structures", sh):
			to = sh
			if rng.randf() < 0.5:
				break
	g.signs.repoint(t, to)
	wandered[_sign_key(t)] = was
	g.park.add_note(_t("yr_sign_wandered_note"), "strange")
	g.message.emit(_t("yr_sign_wandered"))


## X at a wandered sign: turned back, and the clue it left goes in the Log.
func turn_back(t: Vector2i) -> bool:
	var g := s()
	var k := _sign_key(t)
	if not wandered.has(k) or not g.signs.placed.has(t):
		return false
	g.signs.repoint(t, wandered[k])
	wandered.erase(k)
	var clues_n := tuning.integer("year.sign_clues")
	if sign_clue_n < clues_n:
		sign_clue_n += 1
		clue("signs", "clue_%d" % sign_clue_n)
		g.note_read.emit(_t("yr_sign_turned") + "\n\n" + _t("yr_sign_clue_%d" % sign_clue_n))
	else:
		g.message.emit(_t("yr_sign_turned"))
	return true


func sign_clues() -> int:
	var n := 0
	for i in range(1, tuning.integer("year.sign_clues") + 1):
		if has_clue("signs", "clue_%d" % i):
			n += 1
	return n


## The badgers, asked at their stone. Delighted to be suspected.
func ask_badgers() -> bool:
	var g := s()
	if sign_clues() < 1 or has_clue("signs", "badgers") or done.has("signs"):
		return false
	if g.outdoor_pos.distance_to(g.creatures.stone()) > tuning.num("world.interact_reach_tiles") + 1.0:
		return false
	clue("signs", "badgers")
	g.note_read.emit(_t("yr_badgers_asked"))
	return true


## The elves, asked at their doors with enough clues: they own up.
func ask_elves() -> bool:
	var g := s()
	if done.has("signs") or not g.creatures.settled("elves"):
		return false
	if sign_clues() < tuning.integer("year.sign_clues_needed") or not has_clue("signs", "badgers"):
		return false
	_finish("signs")
	g.backpack.add("elf_stamp", 1)
	for k: String in wandered.keys():
		var t := _key_tile(k)
		if g.signs.placed.has(t):
			g.signs.repoint(t, wandered[k])
	wandered = {}
	g.note_read.emit(_t("yr_elves_confess"))
	return true


## The elf stamp on a sign: it stays put.
func stamp_sign(t: Vector2i) -> bool:
	var g := s()
	if g.selected_item() != "elf_stamp" or not g.signs.placed.has(t) or str(g.signs.placed[t]["item"]) != "trail_sign":
		return false
	if bool(g.signs.placed[t].get("stamped", false)):
		g.message.emit(_t("yr_sign_stamped_already"))
		return true
	g.signs.stamp(t)
	s().facts.put("sign_stayed", true)
	g.message.emit(_t("yr_sign_stamped"))
	return true


func _finish(mystery: String) -> void:
	if done.has(mystery):
		return
	done[mystery] = today()
	s().park.add_note(_t("yr_done_note_" + mystery), "story")


# --- outdoors: X ----------------------------------------------------------------------------

func interact(pos: Vector2, reach: float) -> bool:
	var g := s()
	var r := reach + 1.0
	for row: Dictionary in page_rows():
		var n := int(row["n"])
		if str(row["where"]) == "outdoor" and page_shown(n) and pos.distance_to(page_pos(n)) <= r:
			take_page(n)
			return true
	if place_lamp():
		return true
	# The lamp, lanterns and vane stand by doors: only close up, so X at
	# the door still goes in.
	if lamp_placed and pos.distance_to(lamp_pos()) <= reach:
		lamp()
		return true
	if hang_lantern():
		return true
	if wisp_road_open() and g.structure_at_door(pos) != "":
		var sh := g.structure_at_door(pos)
		if wisp_lanterns.has(sh):
			wisp_road(sh)
			return true
	if ask_badgers():
		return true
	if g.sites.sites_open.has("hemlock_tower") and pos.distance_to(vane_pos()) <= reach:
		var aurora := g.creatures.aurora_on(today()) or g.creatures.aurora_on(today() + 1)
		g.message.emit(_t("yr_vane_aurora" if aurora else "yr_vane"))
		return true
	if last_stall_now() and pos.distance_to(last_stall_pos()) <= r + 0.5:
		last_stall()
		return true
	if heron_now() and pos.distance_to(g.far.ledge_pos()) <= 6.0 and not s().facts.has("heron"):
		s().facts.put("heron", true)
		g.note_read.emit(_t("yr_heron"))
		return true
	return false


## Indoors: a page's glint, the landing's step, the floorboard.
func interact_inside(f: Dictionary) -> bool:
	match str(f["kind"]):
		"page":
			take_page(int(f["page"]))
			return true
		"top_step":
			leave_thermos()
			return true
		"floorboard":
			floorboard()
			return true
	return false


# --- the shelters as homes ------------------------------------------------------------------

## Called as the ranger goes to sleep in a room with a bed.
func on_sleep(room: String) -> void:
	nights.append(room)
	while nights.size() > tuning.integer("year.second_home_nights"):
		nights.pop_front()


## The shelter slept in most over the last nights, or "".
func second_home() -> String:
	var counts := {}
	for n: String in nights:
		if n in SHELTERS:
			counts[n] = int(counts.get(n, 0)) + 1
	var bestn := 0
	var out := ""
	for k: String in counts:
		if int(counts[k]) > bestn:
			bestn = int(counts[k])
			out = k
	return out


# --- the Wisp Road -------------------------------------------------------------------------

func lantern_pos(sh: String) -> Vector2:
	var p: Dictionary = s().world.structure_placement(sh)
	if p.is_empty():
		return Vector2.INF
	return Vector2(float(p["door"][0]) + 1.5, float(p["door"][1]) + 1.0)


func wisp_road_open() -> bool:
	var g := s()
	return g.creatures.settled("wisps") and g.wildlife.phase() == "dusk"


## A wisp lantern held by a shelter's door is hung there.
func hang_lantern() -> bool:
	var g := s()
	if g.selected_item() != "wisp_lantern" or not g.creatures.settled("wisps"):
		return false
	var sh := g.structure_at_door(g.outdoor_pos)
	if sh == "" or not (sh in SHELTERS or sh == "ranger_station") or wisp_lanterns.has(sh):
		return false
	g.backpack.remove("wisp_lantern", 1)
	wisp_lanterns[sh] = true
	g.far.changed.emit()
	if not s().facts.has("wisp_road_told"):
		s().facts.put("wisp_road_told", true)
		g.note_read.emit(_t("yr_wisp_road_found"))
	else:
		g.message.emit(_t("yr_lantern_hung"))
	return true


func wisp_road(from: String) -> void:
	var g := s()
	if not wisp_road_open():
		g.message.emit(_t("yr_lantern_quiet"))
		return
	var opts := []
	for sh: String in wisp_lanterns:
		if sh != from:
			opts.append({"id": sh, "label": g.signs.place_name(sh) if sh != "ranger_station" else _t("ui_place_station")})
	if opts.is_empty():
		g.message.emit(_t("yr_lantern_alone"))
		return
	# At a door: going in stays a choice.
	opts.append({"id": "inside:" + from, "label": _t("yr_wisp_inside")})
	g.choice_requested.emit("yr_wisp", _t("yr_wisp_title"), opts)


func travel(to: String) -> void:
	var g := s()
	if to.begins_with("inside:"):
		g.enter_building(to.substr(7))
		return
	if not wisp_lanterns.has(to):
		return
	g.outdoor_pos = g.door_front(to) + Vector2(1.0, 0.0)
	g.needs.spend(tuning.num("year.wisp_energy"))
	g.pass_minutes(tuning.integer("year.wisp_minutes"))
	g.travel.traveled.emit()
	g.location_changed.emit(g.location)
	g.message.emit(_t("yr_wisp_arrived", {"place": g.signs.place_name(to) if to != "ranger_station" else _t("ui_place_station")}))


# --- park status -------------------------------------------------------------------------

func status_rows() -> Array:
	return tuning.value("year.status")


func _status_met(k: int) -> bool:
	var g := s()
	var r: Dictionary = status_rows()[k]
	if g.sites.sites_open.size() < int(r.get("sites", 0)):
		return false
	if r.has("map") and g.map.percent_revealed() / 100.0 < float(r["map"]):
		return false
	if r.has("camp_nights") and camp_nights.count(true) < int(r["camp_nights"]):
		return false
	if r.has("stamp"):
		var top := 0
		for st: String in best:
			top = maxi(top, int(best[st]))
		if top < int(r["stamp"]):
			return false
	return true


func check_status() -> void:
	var g := s()
	while status < status_rows().size() - 1 and _status_met(status + 1):
		status += 1
		status_day[str(status)] = today()
		g.park._send_letter(_t("yr_status_letter_%d" % status, {"status": status_name(status)}))
		g.message.emit(_t("yr_status_up", {"status": status_name(status)}))


func status_name(k: int = -1) -> String:
	return _t("yr_status_%d" % (status if k < 0 else k))


## More visitors with each step of status.
func visitor_mult() -> float:
	return 1.0 + tuning.num("year.status_visitors") * status


## Humdrum's additions, by status: "postcards", "saturday", "bnb", "bus".
func has_addition(what: String) -> bool:
	var at := {"postcards": 1, "saturday": 2, "bnb": 3, "bus": 4}
	return status >= int(at.get(what, 99))


func saturday_stall_open() -> bool:
	var g := s()
	return has_addition("saturday") and g.park.week_day() == 6 and g.clock.minute >= 480 and g.clock.minute < 960


## Where the park bus stops: a little in from the park gate.
func bus_stop_pos() -> Vector2:
	var gate: Array = s().world.meta.get("gate", [2, 1442])
	return Vector2(float(gate[0]) + 3.5, float(gate[1]) - 1.5)


## The park bus at the gate: [arrive, leave] minutes, or [].
func bus_now() -> bool:
	if not has_addition("bus"):
		return false
	var m := s().clock.minute
	for t: Variant in tuning.value("year.bus_times"):
		if m >= int(t) and m < int(t) + tuning.integer("year.bus_stays"):
			return true
	return false


# --- Humdrum's additions ---------------------------------------------------------------------

## What stands in town for the park's status: [{id, sprite, foot (tiles), frames, frame}].
func town_props() -> Array:
	var g := s()
	var out: Array = []
	if has_addition("postcards"):
		var gb := g.town.building("grocery")
		out.append({"id": "postcards", "sprite": "obj_postcard_rack", "foot": Vector2(float(gb["pos"][0]) + 0.6, float(gb["front"][1]) + 0.7)})
	if has_addition("saturday"):
		out.append({"id": "saturday", "sprite": "obj_saturday_stall", "foot": Vector2(38.5, 34.0)})
	if has_addition("bnb"):
		var hb := g.town.building("house_fairweather")
		if not hb.is_empty():
			out.append({"id": "bnb_sign", "sprite": "obj_bnb_sign", "foot": Vector2(float(hb["pos"][0]) + float(hb["size"][0]) + 0.4, float(hb["front"][1]) + 0.6)})
			if ottoline_out():
				out.append({"id": "ottoline", "sprite": "npc_ottoline", "foot": Vector2(float(hb["front"][0]) + 1.5, float(hb["front"][1]) + 0.8), "frames": 4, "vframes": 4, "frame": 0})
	return out


func ottoline_out() -> bool:
	var m := s().clock.minute
	return has_addition("bnb") and m >= 480 and m < 1080 and s().festivals.active == ""


## X in town by one of the additions.
func town_interact(pos: Vector2) -> bool:
	var g := s()
	for p: Dictionary in town_props():
		if pos.distance_to(Vector2(p["foot"]) + Vector2(0, -0.5)) > 1.6:
			continue
		match str(p["id"]):
			"postcards":
				g.message.emit(_t("town_postcards"))
			"saturday":
				if saturday_stall_open():
					g.list_requested.emit("yr_stall", _t("town_saturday_title") + "  ·  %dg" % g.park.money.wallet, stall_options())
				else:
					g.message.emit(_t("town_saturday_closed"))
			"bnb_sign":
				g.message.emit(_t("town_bnb_sign"))
			"ottoline":
				talk_ottoline()
		return true
	return false


## The Saturday stall pays better than the grocery for forage.
func stall_price(item: String) -> int:
	var g := s()
	var is_forage := false
	for r: Dictionary in content.rows("forage"):
		if str(r.get("item", "")) == item:
			is_forage = true
	if not is_forage:
		return 0
	var base := g.shops.sell_price("grocery", item)
	if base <= 0:
		var row := content.row("items", item)
		base = maxi(1, roundi(float(row.get("sell", 2)) * tuning.num("shops.buy_share")))
	return maxi(1, roundi(base * tuning.num("year.saturday_price")))


func stall_options() -> Array:
	var g := s()
	var out := []
	var seen := {}
	for i in g.backpack.size():
		var item := g.backpack.item_at(i)
		if item == "" or seen.has(item):
			continue
		seen[item] = true
		var p := stall_price(item)
		if p > 0:
			out.append({"id": "sell:" + item, "label": _t("shop_sell_line", {"name": content.item_name(item), "n": g.backpack.count(item), "price": p})})
	if out.is_empty():
		out.append({"id": "back", "label": _t("town_saturday_none")})
	else:
		out.append({"id": "back", "label": _t("shop_back")})
	return out


func stall_sell(option: String) -> void:
	var g := s()
	if not option.begins_with("sell:"):
		return
	var item := option.substr(5)
	var p := stall_price(item)
	if p <= 0 or not g.backpack.remove(item, 1):
		return
	g.park.money.earn(g.clock.absolute_day(), "shop_sales", p)
	g.message.emit(_t("shop_sold", {"item": content.item_name(item).to_lower(), "price": p}))


func talk_ottoline() -> void:
	var g := s()
	var n := tuning.integer("year.ottoline_lines")
	var k := 1 if not s().facts.has("met_ottoline") else 2 + (today() % (n - 1))
	s().facts.put("met_ottoline", true)
	var mood: String = "happy" if k == 1 else str(["neutral", "happy", "surprised"][today() % 3])
	g.townsperson_spoke.emit({"person": "ottoline", "name": _t("town_ottoline_name"), "hearts": 0, "no_hearts": true, "mood": mood, "text": _t("town_ottoline_%d" % k, {"percent": int(g.map.percent_revealed())})})


# --- the yearly review ---------------------------------------------------------------------

## A stamp's measure, 0..1.
func measure(stamp: String) -> float:
	var g := s()
	match stamp:
		"sites":
			return float(g.sites.sites_open.size()) / maxf(1.0, float(content.rows("sites").size()))
		"map":
			return g.map.percent_revealed() / 100.0
		"visitors":
			if moods.is_empty():
				return maxf(0.0, g.park.last_week_mood)
			var sum := 0.0
			for m: Variant in moods:
				sum += float(m)
			return sum / moods.size()
		"upkeep":
			if litter_days.is_empty():
				return 1.0
			var sum := 0.0
			for n: Variant in litter_days:
				sum += float(n)
			return clampf(1.0 - (sum / litter_days.size()) / tuning.num("year.litter_bad"), 0.0, 1.0)
		"wildlife":
			var n := float(g.wildlife.guide.size())
			for c: String in g.creatures.all_ids:
				if g.creatures.settled(c):
					n += tuning.num("year.settled_counts")
			return clampf(n / tuning.num("year.wildlife_full"), 0.0, 1.0)
	return 0.0


## A stamp's level 1 ("A start") .. 5 ("Outstanding").
func level(stamp: String) -> int:
	var cuts: Array = (tuning.value("year.stamps") as Dictionary)[stamp]
	var v := measure(stamp)
	var lv := 1
	for c: Variant in cuts:
		if v >= float(c):
			lv += 1
	return lv


func review_due() -> bool:
	var g := s()
	return g.clock.season == 3 and g.clock.day == tuning.integer("year.review_day") and g.clock.minute >= tuning.integer("year.review_minute") and not reviews.has(str(g.clock.year))


## Writes this year's review: five stamps, the best kept.
func write_review(year: int = -1) -> Dictionary:
	var g := s()
	if year < 0:
		year = g.clock.year
	var got := {}
	for st: String in STAMPS:
		var lv := level(st)
		got[st] = lv
		best[st] = maxi(int(best.get(st, 0)), lv)
	reviews[str(year)] = got
	check_status()
	return got


func review_text(year: int = -1) -> String:
	var g := s()
	if year < 0:
		year = g.clock.year
	var got: Dictionary = reviews.get(str(year), {})
	if got.is_empty():
		return ""
	var parts := PackedStringArray([_t("yr_review_open", {"year": year, "ranger": g.ranger_name if g.ranger_name != "" else _t("yr_review_ranger")})])
	for st: String in STAMPS:
		parts.append(_t("yr_review_line", {"stamp": _t("yr_stamp_" + st), "level": _t("yr_level_%d" % int(got[st]))}) + " " + _t("yr_review_%s_%d" % [st, mini(3, (int(got[st]) + 1) / 2)]))
	parts.append(_t("yr_review_close_1" if year == 1 else "yr_review_close"))
	parts.append(_t("yr_review_sign"))
	# Phase 7c: in A full life, the ranger's year as well as the park's.
	var mine := g.people.year_section() if g.people != null else ""
	if mine != "":
		parts.append(mine)
	return "\n\n".join(parts)


## Gifts for a stamp at Fine work or better: its framed postcard.
func _review_gifts(got: Dictionary) -> PackedStringArray:
	var g := s()
	var out := PackedStringArray()
	for st: String in STAMPS:
		if int(got[st]) >= 4 and not s().facts.has("postcard_" + st):
			s().facts.put("postcard_" + st, true)
			(g.structures.chests[Home.STATION] as Inventory).add("postcard_" + st, 1)
			out.append(_t("yr_postcard_gift", {"what": content.item_name("postcard_" + st)}))
	return out


func deliver_review(year: int = -1) -> void:
	var g := s()
	if year < 0:
		year = g.clock.year
	var got := write_review(year)
	var text := review_text(year)
	var gifts := _review_gifts(got)
	if not gifts.is_empty():
		text += "\n\n" + "\n".join(gifts)
	g.park.letters.append({"day": g.park.today(), "text": text, "read": true})
	# Phase 7c: the ranger's year gets its own page in the journal too.
	if g.people != null and g.wellbeing.is_full():
		g.people.year_page_due = true
	g.note_read.emit(text)


func any_outstanding() -> bool:
	for st: String in best:
		if int(best[st]) >= 5:
			return true
	return false


# --- the hidden things ----------------------------------------------------------------------

func midsummer() -> bool:
	var g := s()
	return g.clock.season == 1 and g.clock.day == tuning.integer("year.midsummer_day")


func heron_now() -> bool:
	var g := s()
	if not midsummer() or not g.far.ledge_done:
		return false
	var m := g.clock.minute
	return m >= tuning.integer("year.heron_from") and m < tuning.integer("year.heron_from") + 60


## Bigfoot: once, in deep winter, at the far bank's tree line, after dark.
func bigfoot_now() -> bool:
	var g := s()
	if s().facts.has("bigfoot") and int(s().facts.value("bigfoot")) != today():
		return false
	return g.clock.season == 3 and g.clock.day >= tuning.integer("year.bigfoot_from_day") and g.wildlife.phase() in ["dusk", "night"] and g.vehicles.bridge_mended()


func bigfoot_pos() -> Vector2:
	return s().far.spot("hollow_giant") + Vector2(10, -6)


func vane_pos() -> Vector2:
	var p: Dictionary = s().world.structure_placement("hemlock_tower")
	if p.is_empty():
		return Vector2.INF
	return Vector2(float(p["door"][0]) + 3.5, float(p["door"][1]) + 0.9)


## The thirteenth stall: the night of the year's last full moon.
func last_stall_now() -> bool:
	var g := s()
	if g.clock.season != 3 or g.wildlife.phase() != "night" or not g.sites.sites_open.has("sprite_market"):
		return false
	var days := g.creatures.full_days()
	return not days.is_empty() and g.clock.day == int(days[days.size() - 1])


func last_stall_pos() -> Vector2:
	return s().far.spot("sprite_market") + Vector2(-1.5, 3.5)


func last_stall() -> void:
	var g := s()
	var key := "stall13_%d" % g.clock.year
	if s().facts.has(key):
		g.message.emit(_t("yr_stall13_again"))
		return
	s().facts.put(key, true)
	var things := ["lost_mitten", "lost_button", "odd_sock"]
	var item: String = things[g.clock.year % things.size()]
	if g.backpack.add(item, 1) > 0:
		g.ground.to_ground(item, 1)
	g.note_read.emit(_t("yr_stall13", {"item": content.item_name(item).to_lower()}))


## Someone in town has something to say about the far bank, once.
func on_talk(person: String) -> void:
	var g := s()
	if person == "nell" and g.creatures.settled("raccoons") and not s().facts.has("library_card"):
		s().facts.put("library_card", true)
		g.note_read.emit(_t("yr_library_card"))


## Gord, after his first Midsummer with the wicker moose (if he'd been met).
func gord_moose_line() -> String:
	var g := s()
	if s().facts.has("gord_moose") or g.creatures.fact("gord_met") == 0:
		return ""
	var after := g.clock.season > 1 or (g.clock.season == 1 and g.clock.day > tuning.integer("year.midsummer_day")) or g.clock.year > 1
	if not after:
		return ""
	s().facts.put("gord_moose", true)
	return _t("yr_gord_moose")


func floorboard() -> void:
	var g := s()
	if s().facts.has("tin"):
		g.message.emit(_t("yr_floorboard_empty"))
		return
	s().facts.put("tin", true)
	for it: String in ["old_tin", "old_badge", "old_photo"]:
		if g.backpack.add(it, 1) > 0:
			(g.structures.chests[Home.STATION] as Inventory).add(it, 1)
	g.note_read.emit(_t("yr_floorboard"))
	g._refresh_spot_rooms()


func floorboard_shown() -> bool:
	return s().far.shadows_read.has(str(tuning.value("year.solstice_shadow"))) and not s().facts.has("tin")


## Things noticed by being there: called a few times a minute.
func update(_dt: float) -> void:
	var g := s()
	if g.vehicles.riding != "":
		s().facts.put("first_" + g.vehicles.riding, true)
	# The review: the letter waits on the station's desk on winter 28's evening.
	if review_due() and g.location == Home.STATION:
		deliver_review()
	if g.is_indoors() or g.in_town:
		return
	if g.vehicles.land_state().get("frozen", false) and g.outdoor_pos.distance_to(g.far.spot("nose_island")) <= 8.0:
		s().facts.put("nose_ice", true)
	if g.far.has_site("sprite_market") and g.outdoor_pos.distance_to(g.far.spot("sprite_market")) <= 10.0:
		var m := g.clock.minute
		if m >= 23 * 60 + 30 or m < 120:
			s().facts.put("sprite_night", true)
	if bigfoot_now() and not s().facts.has("bigfoot") and g.outdoor_pos.distance_to(bigfoot_pos()) <= tuning.num("year.bigfoot_seen_tiles"):
		s().facts.put("bigfoot", today())
		g.park.add_note(_t("yr_bigfoot_note"), "strange")
		g.message.emit(_t("yr_bigfoot"))


# --- the day -------------------------------------------------------------------------------

func morning() -> void:
	var g := s()
	# The thermos on the step comes back in the morning.
	if thermos_day >= 0 and thermos_day < today() and not done.has("ranger"):
		_finish("ranger")
		g.backpack.add("thermos", 1)
		g.note_read.emit(_t("yr_thermos_back"))
	# The answer on the radio, the morning after.
	if answered_day >= 0 and answered_day == today() - 1 and not done.has("lighthouse"):
		_finish("lighthouse")
		g.note_read.emit(_t("yr_radio_reply"))
	# The page that comes by elf post.
	if not has_page(8) and g.creatures.settled("elves"):
		take_page(8)
	# A review missed on winter 28 (away from the station) comes by mail.
	if g.clock.season == 0 and g.clock.day == 1 and g.clock.year > 1 and not reviews.has(str(g.clock.year - 1)):
		deliver_review(g.clock.year - 1)
	# The year's measures, kept for the review.
	if g.park.last_week_mood >= 0.0 and g.park.last_week_mood != _last_mood:
		_last_mood = g.park.last_week_mood
		moods.append(_last_mood)
	litter_days.append(g.park.litter.size())
	camp_nights.append(g.park.parties.any(func(p: Dictionary) -> bool: return str(p.get("state", "")) == "camp"))
	while camp_nights.size() > 7:
		camp_nights.pop_front()
	if g.clock.season == 0 and g.clock.day == 1 and g.clock.year > 1:
		moods = []
		litter_days = []
	_wander()
	check_status()


# --- badges -----------------------------------------------------------------------------------

## [[id, earned]] for the far bank's twelve badges.
func badges() -> Array:
	var g := s()
	var far_all := true
	for r: Dictionary in g.far.rows():
		var id := str(r["id"])
		if content.has("sites", id) and not g.sites.sites_found.has(id):
			far_all = false
	var skull := true
	for site: String in ["left_eye_island", "right_eye_island", "nose_island", "teeth"]:
		if content.has("sites", site) and not g.map.is_landmark_mapped(str(content.row("sites", site)["landmark"])):
			skull = false
	return [
		["far_bank_found", far_all],
		["skull_on_map", skull],
		["first_canoe", s().facts.has("first_canoe")],
		["first_cart", s().facts.has("first_cart")],
		["nose_on_ice", s().facts.has("nose_ice")],
		["nine_pages", page_count() >= 9],
		["lighthouse_answered", done.has("lighthouse")],
		["sign_stayed", s().facts.has("sign_stayed")],
		["four_shadows", g.far.shadows_read.size() >= 4],
		["sprite_night", s().facts.has("sprite_night")],
		["five_star", any_outstanding()],
		["famous", status >= 4],
	]


# --- saving --------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"pages": pages, "clues": clues, "done": done, "thermos_day": thermos_day, "lamp": lamp_placed,
		"answered_day": answered_day, "wandered": wandered, "wander_week": wander_week, "sign_clue_n": sign_clue_n,
		"nights": nights, "wisp_lanterns": wisp_lanterns, "status": status, "status_day": status_day, "best": best,
		"reviews": reviews, "moods": moods, "litter_days": litter_days, "camp_nights": camp_nights, "last_mood": _last_mood}


## Numbers come back from a save's JSON as floats: whole ones are ints again.
static func _whole(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)):
		return int(v)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _whole(v[k])
		return out
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_whole(x))
		return out
	return v


func from_dict(dd: Dictionary) -> void:
	var moods_in: Array = dd.get("moods", [])
	var d: Dictionary = _whole(dd)
	pages = d.get("pages", {})
	clues = d.get("clues", {})
	done = d.get("done", {})
	thermos_day = int(d.get("thermos_day", -1))
	lamp_placed = bool(d.get("lamp", false))
	answered_day = int(d.get("answered_day", -1))
	wandered = d.get("wandered", {})
	wander_week = int(d.get("wander_week", -1))
	sign_clue_n = int(d.get("sign_clue_n", 0))
	nights = d.get("nights", [])
	wisp_lanterns = d.get("wisp_lanterns", {})
	status = int(d.get("status", 0))
	status_day = d.get("status_day", {})
	best = d.get("best", {})
	reviews = d.get("reviews", {})
	moods = []
	for m: Variant in moods_in:
		moods.append(float(m))
	litter_days = d.get("litter_days", [])
	camp_nights = d.get("camp_nights", [])
	_last_mood = float(dd.get("last_mood", -2.0))


## An older save: what was already done before 6c counts (Phase 6c Spec, 5).
func catch_up() -> void:
	var g := s()
	if g.vehicles.has_canoe():
		s().facts.put("first_canoe", true)
	if g.vehicles.has_cart():
		s().facts.put("first_cart", true)
	if g.sites.sites_found.has("nose_island"):
		s().facts.put("nose_ice", true)
	if g.far.fact("logbook_read") > 0:
		clues["lighthouse:logbook"] = clues.get("lighthouse:logbook", today())
	if g.far.fact("teeth_tune") > 0:
		clues["lighthouse:tune"] = clues.get("lighthouse:tune", today())
	if g.far.fact("dial_heard") > 0:
		clues["lighthouse:radio"] = clues.get("lighthouse:radio", today())


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var c := s().choices
	c.add("yr_wisp", "year", func(_q: Dictionary, o: String) -> void:
		if o != "":
			travel(o))
