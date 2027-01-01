class_name FirstDays
extends RefCounted
## The First Days spec (docs/First Days Spec.md, built as 0.10.25): the
## guided day-1 chain (firewood, the park sign, the storm mess), naming the
## park (which names the save file), the first-week clipboard cap with jobs
## held back, the first night's picture, and day 2's gate survey.
##
## A game always has it on. The older tests turn it off (TestCase.old_opening)
## to start with none of it.

signal night_due           # the first night's picture is to be shown; the game calls after_night()
signal naming_requested    # the carving card is to be opened
signal picture_shown(pic: String, text: String)   # a close-up with a line under it

const CHAIN: Array[String] = ["fd_firewood", "fd_sign", "fd_storm", "fd_mayor", "fd_survey"]
const WOOD_STORE := "ranger_station_wood"
const PINE := "fd_pine"
const SIGN_SPOT := "fd_sign_spot"
const SCENE_DUE := "due"

var _s: WeakRef
var on: bool = false               # this save plays the First Days opening
var park_name: String = ""         # "" until the sign is carved
var night_seen: bool = false       # the first night's picture has played
var held: Array = []               # job ids the first-week cap held back, oldest first
var hints: Dictionary = {}         # hint id -> true: each one-line key prompt once
var _lesson: String = ""           # a card waiting for play to be free
var _woke := PackedStringArray()   # the morning's lines, told after the picture
var _greeting: bool = false        # a new game, and the Chief hasn't finished speaking


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref() as GameSession


## The "first_days" condition head (D3): this save plays the First Days opening.
func register_conditions(c: Conditions) -> void:
	c.register("first_days", "first", func(_a: String) -> bool: return on)


func _t(id: String, args: Dictionary = {}) -> String:
	return s().content.text(id, args)


func new_game() -> void:
	on = true
	park_name = ""
	night_seen = false
	held = []
	hints = {}
	_lesson = ""
	_woke = PackedStringArray()
	_greeting = true
	apply_name()


func to_dict() -> Dictionary:
	return {"on": on, "park_name": park_name, "night_seen": night_seen, "held": held.duplicate(), "hints": hints.keys()}


func from_dict(d: Dictionary) -> void:
	on = bool(d["on"])
	park_name = str(d["park_name"])
	night_seen = bool(d["night_seen"])
	held = (d["held"] as Array).duplicate()
	hints = {}
	_lesson = ""
	_greeting = false
	for h: Variant in d["hints"]:
		hints[str(h)] = true
	apply_name()


## The first night's picture is not to come up (the playtest start).
func skip_night() -> void:
	night_seen = true


# --- the Chief on the radio, as the first day begins and ends (Polish Pass) ------------

## A new game begins: the Chief speaks before anything else.
func greet() -> void:
	s().hear_radio(PackedStringArray([_t("fd_first_day")]))


## A game that starts past the first morning (the playtest start).
func skip_greeting() -> void:
	_greeting = false


## What the Chief said was read: the first job starts from it.
func after_greeting() -> void:
	if _greeting:
		_greeting = false
		hint(CHAIN[0])


## Going to bed in the station on the first day: the Chief has one line about
## what was done. True if so; bed follows once it is read.
func goodnight() -> bool:
	var g := s()
	if not on or g.clock.absolute_day() > 0 or g.place.building() != Home.STATION or g.radio_heard.get_connections().is_empty():
		return false
	var done := "none"
	for k: String in CHAIN:
		if g.jobs.is_done(k):
			done = k
	g.hear_radio(PackedStringArray([_t("fd_goodnight", {"done": _t("fd_goodnight_" + done)})]))
	return true


## The name carved on the arch over the road: none until the park has one.
func arch_name() -> String:
	return park_name


# --- the park's name -----------------------------------------------------------------

## The name the game uses: the one carved, or Dusk River Park before.
func shown_name() -> String:
	return park_name if park_name != "" else _t("ui_park_default")


func apply_name() -> void:
	var g := s()
	if g != null:
		g.content.globals["park"] = shown_name()


## Why a name won't do (a text id), or "" if it will. `taken_path` is a
## save file another park already has.
func name_problem(n: String) -> String:
	var g := s()
	var name := n.strip_edges()
	if name.length() < g.tuning.integer("first_days.name_min"):
		return "fd_name_short"
	if name.length() > g.tuning.integer("first_days.name_max"):
		return "fd_name_long"
	var re := RegEx.create_from_string("^[A-Za-z0-9 '\\-]+$")
	if re.search(name) == null or RegEx.create_from_string("[A-Za-z0-9]").search(name) == null:
		return "fd_name_chars"
	var path := path_for(name, g.save_path.get_base_dir() + "/")
	if FileAccess.file_exists(path) and path != g.save_path:
		return "fd_name_taken"
	return ""


## The name the carving card starts with: the park's own, or the same with
## the first free number when another park already has it (0.11.78).
func offered_name() -> String:
	var first := _t("ui_park_default")
	var name := first
	var n := 1
	while name_problem(name) == "fd_name_taken":
		n += 1
		name = "%s %d" % [first, n]
	return name


## The save file's name for a park: safe on any computer.
static func file_stem(name: String) -> String:
	var out := ""
	for ch in name.strip_edges().to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif ch == " " or ch == "-":
			if not out.ends_with("_"):
				out += "_"
	out = out.strip_edges().trim_suffix("_").trim_prefix("_")
	return "park_" + (out if out != "" else "unnamed")


static func path_for(name: String, dir: String = SaveSystem.DEFAULT_DIR) -> String:
	return dir + file_stem(name) + ".json"


## Carves the name: the board becomes the sign, the park takes the name,
## and the save file takes it too. Returns "" or the problem's text id.
func carve(n: String) -> String:
	var g := s()
	var why := name_problem(n)
	if why != "":
		return why
	if park_name != "":
		return "fd_name_set"
	if not g.backpack.remove("good_board", 1):
		var taken := false
		for inv: Inventory in g.crafting.stores_in_reach():
			if inv.remove("good_board", 1):
				taken = true
				break
		if not taken:
			return "fd_need_board"
	park_name = n.strip_edges()
	apply_name()
	if g.backpack.add("park_sign", 1) > 0:
		g.ground.to_ground("park_sign", 1)
	var old := g.save_path
	g.save_path = path_for(park_name, old.get_base_dir() + "/")
	g.tell(_t("fd_carved", {"park": park_name}))
	g.jobs.mark_dirty()
	g.jobs.update(true)
	g.save_game()
	if old != g.save_path and FileAccess.file_exists(old) and old.get_file().begins_with("park_unnamed"):
		DirAccess.remove_absolute(old)
	return ""


# --- the first-week cap ----------------------------------------------------------------

func cap_on() -> bool:
	var g := s()
	return on and g.clock.absolute_day() + 1 <= g.tuning.integer("first_days.cap_days")


## Open jobs on the clipboard, not counting those the ranger jotted down.
func open_count() -> int:
	var jb := s().jobs
	var n := 0
	for k: String in jb.order:
		if jb.is_active(k) and not bool(jb.known[k].get("noticed", false)):
			n += 1
	return n


func has_room() -> bool:
	return not cap_on() or open_count() < s().tuning.integer("first_days.cap")


## Whether a job given now waits instead (and keeps its place in the queue).
func hold_back(id: String) -> bool:
	if has_room() or id in CHAIN:
		held.erase(id)   # given now: no longer waiting (#199)
		return false
	if not held.has(id):
		held.append(id)
	return true


## Whether a job is waiting for room on the clipboard (#199: a site's
## notice post says so).
func is_held(id: String) -> bool:
	return held.has(id)


## Held jobs join, oldest first, while there is room (or once the cap lifts).
func release() -> void:
	var jb := s().jobs
	while not held.is_empty() and has_room():
		var id := str(held.pop_front())
		if not jb.known.has(id):
			jb.add(id, "given")


# --- the chain's helping hand ----------------------------------------------------------

## One line about a key, the first time it's needed.
func hint(id: String) -> void:
	if hints.has(id) or not on or _greeting:
		return
	hints[id] = true
	s().tell(_t("fd_hint_" + id))


## A game from before the belt: once, a line says where the tools went.
func tell_belt() -> void:
	if hints.erase("belt_due"):
		s().tell(_t("msg_belt_new"))


func on_job_added(key: String) -> void:
	if not on or key not in CHAIN:
		return
	var jb := s().jobs
	jb.pinned = key
	hint(key)


func on_job_done(key: String) -> void:
	var g := s()
	magical_first("job:" + key)
	if not on:
		return
	match key:
		"fd_storm":
			# The Chief on the station radio: walk down and meet the mayor.
			g.visit.open_town()
			g.show_note(_t("fd_chief_radio"))
		"fd_mayor":
			hint("evening")
	release()


## Into the station after the chain. (Desk's a mess went with the station's
## mess in 0.10.26, tracker #135.)
## Called as the jobs update: prompts that wait on something in the pack.
func watch() -> void:
	var g := s()
	if not on:
		return
	var jb := g.jobs
	if jb.is_active(CHAIN[0]):
		hint(CHAIN[0])
	if jb.is_active("fd_firewood") and g.backpack.has("axe"):
		hint("axe")
	if jb.is_active("fd_firewood") and g.backpack.count("firewood") >= g.tuning.integer("first_days.firewood"):
		hint("carry")
	if jb.is_active("fd_firewood") and _next_kind("fd_firewood") == "light":
		hint("stove")
	if jb.is_active("fd_sign") and g.backpack.has("park_sign"):
		hint("place")


## The kind of the first step a job still waits for, or "".
func _next_kind(key: String) -> String:
	var jb := s().jobs
	var steps: Array = jb.def(key)["steps"]
	for i in steps.size():
		if not bool(jb.step_checks.check(key, i)["done"]):
			return str(steps[i]["kind"])
	return ""


## Each step: the first time the cold bites out in the park, a line says what
## the red bar is and how to make a fire, well before the first warning.
func feel_cold(ctx: Dictionary) -> void:
	var g := s()
	if hints.has("cold") or hints.has("cold_chest") or bool(ctx["indoors"]) or g.place.in_town():
		return
	if g.needs.warmth_delta(ctx) >= 0.0 or g.needs.warmth >= g.needs.max_warmth() * g.tuning.num("first_days.cold_lesson_below"):
		return
	hint("cold" if g.tool_in_pack("bedroll") != "" else "cold_chest")


# --- lesson cards (the beginner playthrough, 31 Dec) -----------------------------------

## Cards that explain a thing the first time it comes up. The player closes
## them, so they can't be missed as a passing line can.
const LESSONS: Array[String] = ["bars", "garden", "rain", "evening", "town", "pack", "travel", "question", "join"]


## Each step: cold's first bite, then whether a card is due. One at a time.
func notice(ctx: Dictionary) -> void:
	feel_cold(ctx)
	if not lessons_on() or _lesson != "":
		return
	for id: String in LESSONS:
		if not hints.has("lesson_" + id) and _lesson_due(id, ctx):
			_lesson = id
			return


## Only as a game begins: a long game's ranger knows all this.
func lessons_on() -> bool:
	return on and s().clock.absolute_day() < s().tuning.integer("first_days.lesson_days")


func _lesson_due(id: String, ctx: Dictionary) -> bool:
	var g := s()
	var outside := not bool(ctx["indoors"]) and not g.place.in_town()
	match id:
		"bars":
			return g.needs.energy < g.needs.max_energy() * g.tuning.num("first_days.lesson_energy_below")
		"garden":
			return outside and g.garden.distance_to(g.place.park_pos()) <= g.tuning.num("first_days.lesson_near_tiles")
		"rain":
			return outside and g.current_weather() in ["rain", "storm"]
		"evening":
			return g.place.building() == Home.STATION and g.clock.minute >= g.tuning.integer("first_days.lesson_evening_from")
		"town":
			return g.jobs.is_done("fd_mayor")
		"pack":
			return g.jobs.is_done("fd_survey")
		"travel":
			# Finding the way is slow to work out: only from a trail, once
			# there is somewhere else to walk to.
			return outside and g.travel.travel_places().size() > 1 and not g.travel.travel_options().is_empty()
		"question":
			return outside and not g.talking.visitors.party_asking_near(g.place.park_pos(), g.tuning.num("talk.visitor_ask_tiles")).is_empty()
		"join":
			return outside and g.jobs.pages.trail_to_dig()
	return false


## The card waiting, if any: its words, and it won't come again.
func take_lesson() -> String:
	if _lesson == "":
		return ""
	var id := _lesson
	_lesson = ""
	hints["lesson_" + id] = true
	return _t("fd_lesson_" + id)


# --- the downed pine, the wood box and the sign ----------------------------------------

## How full the station's wood box looks: 0 (a few chips) to 3 (heaped).
func wood_level() -> int:
	var g := s()
	if not g.structures.chests.has(WOOD_STORE):
		return 0
	var n := (g.structures.chests[WOOD_STORE] as Inventory).count("firewood")
	var steps: Array = g.tuning.value("first_days.wood_box_levels")
	var lvl := 0
	for i in steps.size():
		if n >= int(steps[i]):
			lvl = i + 1
	return mini(lvl, 3)


func kindling_full() -> bool:
	var g := s()
	return g.structures.chests.has(WOOD_STORE) and (g.structures.chests[WOOD_STORE] as Inventory).count("kindling") > 0


## The carved sign's picture: snowy in winter, mossy after the first night.
func sign_sprite() -> String:
	var g := s()
	if park_name == "":
		return "obj_park_sign_blank"
	var n := "obj_park_sign"
	if g.clock.season_name() == "winter":
		n += "_snow"
	if night_seen:
		n += "_moss"
	return n


## The park sign in reach, or (-1, -1).
func sign_in_reach() -> Vector2i:
	var g := s()
	if g.place.in_building():
		return Vector2i(-1, -1)
	var reach := g.tuning.num("world.interact_reach_tiles") + 0.6
	for t: Vector2i in g.signs.placed:
		if str(g.signs.placed[t]["item"]) == "park_sign" and g.place.park_pos().distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= reach:
			return t
	return Vector2i(-1, -1)


## X on the sign: its name, and after the first night the close-up.
func read_sign() -> void:
	var g := s()
	if night_seen:
		picture_shown.emit("lens_park_sign_moss", _t("fd_sign_moss"))
	else:
		g.tell(_t("fd_sign_read", {"park": shown_name()}))


## The faint path from the station's trail to the downed pine: tiles and
## the picture each uses (0 to 3), so it winds.
func path_tiles() -> Array:
	var g := s()
	if g == null or not on:
		return []
	var a: Array = g.tuning.value("first_days.path_from")
	var b := g.jobs.spot_pos(PINE)
	if b == Vector2.INF:
		return []
	var from := Vector2(float(a[0]), float(a[1]))
	var to := Vector2(b.x - 3.0, b.y)
	var out := []
	var seen := {}
	var n := int(ceil(from.distance_to(to)))
	for i in n + 1:
		var f := float(i) / float(maxi(1, n))
		var p := from.lerp(to, f)
		p.y += sin(f * PI * 2.0) * 1.2
		var t := Vector2i(floori(p.x), floori(p.y))
		if seen.has(t) or g.world.is_solid(t) or not g.world.in_bounds(t):
			continue
		seen[t] = true
		out.append([t, (t.x * 7 + t.y * 3) % 4])
	return out


## How long the walk from the station door to the pine takes, in real
## seconds, along the path at the ground's pace.
func walk_seconds() -> float:
	var g := s()
	var door := g.door_front("ranger_station")
	var pine := g.jobs.spot_pos(PINE)
	var speed := g.tuning.num("movement.trail_speed_tiles") * float((g.tuning.value("movement.ground_speed") as Dictionary).get("grass", 0.9))
	return door.distance_to(pine) * 1.1 / speed


# --- the first night -----------------------------------------------------------------

## Whether the next sleep plays the first night's picture.
func night_waits() -> bool:
	return on and not night_seen


## Asleep: the first time (not a collapse), the picture plays before the
## morning's note. Returns true if it will.
func on_sleep(woke: PackedStringArray) -> bool:
	if not night_waits():
		return false
	night_seen = true
	_woke = woke
	night_due.emit()
	return true


## The picture is over: the morning goes on as usual.
func after_night() -> void:
	var w := _woke
	_woke = PackedStringArray()
	s().rest._tell_morning(w)


# --- magical firsts (M2 piece 2) -----------------------------------------------------

## Something strange happened ("seen:gord_moose", "job:cj_badgers",
## "fact:hum_tuned"): if it has a scene that hasn't played in this game, the
## scene is due. The game shows it when play is next free. The fact is "due"
## until it plays, then true, so a scene still due outlives a save.
func magical_first(what: String) -> void:
	for r: Dictionary in s().content.rows("spoiler_first_scenes"):
		if str(r["when"]) == what and not s().facts.has(_scene_fact(r)):
			s().facts.put(_scene_fact(r), SCENE_DUE)


## Takes the next scene waiting to be shown, or {}.
func take_scene() -> Dictionary:
	for r: Dictionary in s().content.rows("spoiler_first_scenes"):
		if str(s().facts.value(_scene_fact(r), "")) == SCENE_DUE:
			s().facts.put(_scene_fact(r), true)
			return r
	return {}


## No scene is to come up (work done for the player, not by them).
func skip_scenes() -> void:
	while not take_scene().is_empty():
		pass


func _scene_fact(r: Dictionary) -> String:
	return "first_scene:" + str(r["id"])


# --- debugging -------------------------------------------------------------------------

func debug_lines() -> PackedStringArray:
	var out := PackedStringArray()
	out.append(ContentDB.lab("lab_first_days_line") % [on, park_name, night_seen, cap_on(), open_count(), held])
	return out


## The carving card is to be opened.
func ask_naming() -> void:
	naming_requested.emit()
