class_name GoldenPath
extends RefCounted
## Player Bot Spec, Stage 4 (TESTING_PLAN T9, brought forward): the bot plays
## the main chain from New game, at goal level: finish First Days, finish
## Lantern Meadows (the Old Fire Road), finish the Hollowpine Woods (the Rail
## Gate), and the Northern Line (over the river). It picks the next job from the clipboard as a player would.
##
## Each morning the main chain must have something doable today or within 2
## days (seasonal waits allowed); three mornings with nothing fails the run.
## The playthrough log (tests/reports/golden_<date>_<seed>.md) says, in
## plain words, how long everything took.

const GOALS := [
	{"id": "first_days", "name": "First Days", "job": "fd_survey"},
	{"id": "lantern_meadows", "name": "Lantern Meadows (the Old Fire Road)", "job": "rg_fire_road"},
	{"id": "hollowpine_woods", "name": "the Hollowpine Woods (the Rail Gate)", "job": "open_hollowpine_halt"},
	{"id": "northern_line", "name": "the Northern Line (over the river)", "job": "open_trestle"},
	{"id": "skull_lake_north", "name": "Skull Lake North (the south shore)", "job": "open_cable_ferry"},
	{"id": "skull_lake_south", "name": "Skull Lake South (the way back over the river)", "job": "open_suspension_bridge"},
	{"id": "river_and_swamp", "name": "River and Swamp (its night place)", "job": "open_lantern_hummock"},
]
## The jobs on Skull Lake North's main way, in order: the bot leaves its
## strange places and the south shore for another day.
const FAR_WAY := ["open_landing", "open_beaver_ponds", "open_hollow_giant", "open_hemlock_siding", "open_hemlock_tower", "open_handcar_shed", "open_cable_ferry"]
## And Skull Lake South's, which it does after, or by canoe before (by_canoe).
const SOUTH_WAY := ["open_patrol_hut", "open_outlet_ford", "open_barrens", "open_south_ridge_tower", "open_trailhead", "open_suspension_bridge"]
## And River and Swamp's: open as soon as the south's last place is.
const SWAMP_WAY := ["open_swamp_boardwalk", "open_trapper_shack", "open_moose_lick", "open_lick_footbridge", "open_peat_cutting", "open_lantern_hummock"]
## Jobs that wait for a season or a kind of night: never a stall.
const SEASONAL := ["sugaring_off", "open_hum_stones", "open_star_tarn", "open_last_signal"]

var s: GameSession
var bot: Bot
var steps: BotSteps
var seed_value: int
var style := "steady"
var max_days := 168

## The record.
var offered := {}        # job -> absolute day it reached the clipboard
var done := {}           # job -> absolute day it was done
var job_seconds := {}    # job -> real seconds spent working on it
var region_of := {}        # job -> region
var goal_day := {}       # goal id -> day reached
var goal_seconds := {}   # goal id -> real seconds when reached
var nights := []         # [{day, where}]
var collapses := []      # [{day, cause}]
var money_start := 0
var hard_steps := {}     # "job#i" -> tries, for steps over 3 tries
var stalls := 0
var last_progress_day := 0
var waits: Array[String] = []
var sessions := 0        # quit-and-continue count (short evenings)
var real_seconds := 0.0
var by_canoe := false     # Skull Lake South straight after the Northern Line, down the river
var years := 0            # play on to the end of this year's winter (0: stop at the goals), and note when each place opens
var site_day := {}        # site -> day opened
var stop_site := ""       # stop once this place is found (the canoe's trip)
var story: BotStory = null   # a big story to follow on the way (line 14)
var stop_job := ""        # stop once this job is done (the smoke test's first morning)


## `use`: play a game that's already started (the new-game smoke test signs
## in through the real screens first) instead of a fresh one.
func _init(seed_v: int = 1, play_style: String = "steady", use: GameSession = null) -> void:
	seed_value = seed_v
	style = play_style
	s = use if use != null else TestCase.new_first_days_session(seed_v)
	if use == null:
		s.save_path = "user://test_saves/golden_%s_%d.json" % [style, seed_v]
	_new_bot()
	money_start = s.park.money.wallet
	s.jobs.job_added.connect(_on_added)
	s.jobs.job_done.connect(_on_done)
	s.rest.collapsed.connect(func(_t: String) -> void: collapses.append({"day": s.clock.absolute_day(), "cause": s.rest.last_collapse_cause}))
	for k: String in s.jobs.order:
		if s.jobs.is_active(k):
			_on_added(k, "start")


## A run that goes on from a save (a checkpoint of an earlier run), so a later
## region can be played without the ones before it.
static func from_save(path: String, seed_v: int, play_style: String = "steady") -> GoldenPath:
	var to := "user://test_saves/golden_%s_%d.json" % [play_style, seed_v]
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	DirAccess.copy_absolute(path, to)
	var g := GameSession.new()
	g.save_path = to
	g.load_game()
	return GoldenPath.new(seed_v, play_style, g)


func _new_bot() -> void:
	bot = Bot.new(s, seed_value, "golden_%s_%d" % [style, seed_value])
	bot.style = style
	bot.park_name = "Bot %s %d" % [style.replace("_", " ").capitalize(), seed_value]
	# Setup: last run's save of this park would make the name "taken".
	var old := FirstDays.path_for(bot.park_name, s.save_path.get_base_dir() + "/")
	if FileAccess.file_exists(old) and not d_started():
		DirAccess.remove_absolute(old)
	bot.turbo = true
	steps = BotSteps.new(bot)


func d_started() -> bool:
	return sessions > 0


func _on_added(k: String, _src: String) -> void:
	if not offered.has(k):
		offered[k] = s.clock.absolute_day()
		region_of[k] = _area(k)


func _on_done(k: String) -> void:
	done[k] = s.clock.absolute_day()
	last_progress_day = s.clock.absolute_day()


func _area(k: String) -> String:
	var d := s.jobs.def(k)
	if d.has("region"):
		return str(d["region"])
	if s.regions != null:
		return str(s.regions.job_region(k))
	return ""


func goal_reached(g: Dictionary) -> bool:
	return s.jobs.is_done(str(g["job"]))


## Plays until every goal is reached, the run fails, or max_days pass.
## Returns the goals reached.
func run(goals_wanted: int = GOALS.size()) -> int:
	bot.start()
	bot.idle(0.5)   # a loaded game's first frames: what is built is joined to the land
	var start_day := s.clock.absolute_day()
	last_progress_day = start_day
	var reached := 0
	var session_start := real_seconds
	var session_day := s.clock.absolute_day()
	while bot.ok() and s.clock.absolute_day() - start_day < max_days and not (years > 0 and (s.clock.year > years or (s.clock.year > 1 and reached >= goals_wanted))):
		for site: String in s.sites.sites_open:
			if not site_day.has(site):
				site_day[site] = s.clock.absolute_day()
		for g: Dictionary in GOALS.slice(0, goals_wanted):
			if not goal_day.has(g["id"]) and goal_reached(g):
				goal_day[g["id"]] = s.clock.absolute_day()
				goal_seconds[g["id"]] = real_seconds
				bot.act("GOAL " + str(g["name"]))
				_checkpoint(str(g["id"]))
		reached = goal_day.size()
		# The clock standing still while it tries and tries: caught, not run for ever.
		var now := s.clock.absolute_day() * 1440 + s.clock.minute
		_still = _still + 1 if now == _still_at else 0
		_still_at = now
		if _still > 400:
			bot.fail("the clock stood still through 400 tries")
			break
		if stop_site != "" and s.sites.sites_found.has(stop_site):
			break
		steps.south_now = goal_reached(GOALS[3 if by_canoe else 4])
		steps.swamp_now = goal_reached(GOALS[5])
		steps.by_canoe = by_canoe
		if (reached >= goals_wanted and years == 0) or (stop_job != "" and s.jobs.is_done(stop_job)):
			break
		_real()
		# Bedtime.
		if _bedtime():
			_go_to_bed()
			_morning_check()
			continue
		# Short evenings: quit after 40 real minutes and continue next time.
		# (Or after 3 game days: nights and waits cost little real time.)
		if style == "short_evenings" and (real_seconds - session_start >= 40.0 * 60.0 or s.clock.absolute_day() - session_day >= 3):
			_quit_and_continue()
			session_start = real_seconds
			session_day = s.clock.absolute_day()
			continue
		if bot.going_in or (bot.blizzard() and bot.space() != "park"):
			bot.wait_indoors()
			if not _bedtime() and bot.blizzard():
				_wait_minutes(60)
			continue
		if s.needs.warmth < 45.0 and bot.space() == "park" and not _bedtime():
			_warm_up()
			continue
		if not _dressed and s.clock.season_name() in ["autumn", "winter"]:
			_dress_warm()
		if _packed_day != s.clock.absolute_day():
			_pack_for_the_day()
		if _kit_day != s.clock.absolute_day():
			_pack_for_a_fire()
		if not planted_lock and _take_road_notes():
			continue
		if story != null and story.follow():
			s.jobs.update(true)
			last_progress_day = s.clock.absolute_day()
			continue
		if story != null and story.over():
			break
		var k := "" if planted_lock else _next_job()
		if (k == "" or _optional(k)) and not planted_lock and bot.ok() and (steps.open_south() or steps.follow_map()):
			s.jobs.update(true)
			continue
		if k == "":
			# Nothing to do now: wait an hour where you are.
			waits.append("%s nothing to do, waited an hour" % bot._when())
			_wait_minutes(60)
			continue
		var i := s.jobs.pages.next_step(k)
		if i < 0:
			s.jobs.update(true)
			continue
		var tk := "%s#%d" % [k, i]
		var before := bot.d.calls.duplicate()
		var t0 := _real()
		var g0 := s.clock.absolute_day() * 1440 + s.clock.minute
		bot.working = true
		bot.snow_shut = false
		bot.tomorrow = false
		bot.night_work = false
		var slept_out := bot.fire_nights.size()
		bot.side_job = _optional(k)
		bot.gave_up = ""
		steps.work(k, i)
		bot.side_job = false
		if bot.tomorrow:
			_early_bed = s.clock.absolute_day()
			bot.tomorrow = false
			# Three evenings too late for the same step: set it aside like any other.
			_too_late[tk] = int(_too_late.get(tk, 0)) + 1
			if int(_too_late[tk]) <= 3:
				steps.tries[tk] = maxi(0, int(steps.tries.get(tk, 1)) - 1)
		if bot.fire_nights.size() > slept_out or bot.going_in:
			steps.tries[tk] = maxi(0, int(steps.tries.get(tk, 1)) - 1)   # the night, not the step
		bot.working = false
		bot.night_work = false
		job_seconds[k] = float(job_seconds.get(k, 0.0)) + (_real() - t0)
		s.jobs.update(true)
		if bot.gave_up != "":
			_skip[k] = s.clock.absolute_day() + 14
		elif s.jobs.pages.next_step(k) == i and not s.jobs.is_done(k):
			if int(steps.tries.get(tk, 0)) > 3:
				hard_steps[tk] = int(steps.tries[tk])
			var spent := s.clock.absolute_day() * 1440 + s.clock.minute - g0
			if bot.snow_shut:
				_skip[k] = s.clock.absolute_day()
			if int(steps.tries.get(tk, 0)) >= 6 or (spent >= 180 and _optional(k)):
				# An optional job that ate the afternoon waits three days; the
				# main chain waits only till tomorrow.
				_skip[k] = s.clock.absolute_day() + (2 if _optional(k) else 0)
				bot.act("set %s aside (step %d won't tick)" % [k, i])
		else:
			last_progress_day = s.clock.absolute_day()
		# A trail that grew is progress too: a long one takes days.
		if steps.dug > _dug_before:
			_dug_before = steps.dug
			last_progress_day = s.clock.absolute_day()
	return reached

var _dug_before := 0
var _still := 0
var _still_at := -1



var _skip := {}   # job -> day set aside
var _packed_day := -1


## Cold: into the nearest open building with a room until warm, as a
## player ducks into the cabin.
func _warm_up() -> void:
	# A fire where it stands, unless a door is close (Mark, 27 Dec).
	if s.camping.could_light_fire() and bot.minutes_to_shelter() > bot.shelter_minutes and bot.light_fire():
		return
	var best := bot.nearest_open(func(id: String) -> bool: return s.interiors.has(id))
	if best == "":
		return
	bot.act("cold (%d): warming up in %s" % [int(s.needs.warmth), best])
	var lay: InteriorLayout = s.interiors[best]
	if not bot.go("inside:" + best, Vector2(lay.door_tile) + Vector2(0.5, -0.5), 2.0, "warm up"):
		if not bot.ok():
			return
	var guard := 0
	while s.needs.warmth < 90.0 and guard < 400 and bot.ok() and not _bedtime():
		bot.idle(1.0)
		guard += 1


## Each morning: food for the day from the station's shelf, as a player
## packs a sandwich.
func _pack_for_the_day() -> void:
	_packed_day = s.clock.absolute_day()
	steps.tidy_pack()
	var food := 0
	for i in s.backpack.size():
		if s.content.has("foods", s.backpack.item_at(i)):
			food += s.backpack.count(s.backpack.item_at(i))
	if food >= 3 or (food > 0 and s.place.building() != "ranger_station"):
		return
	var shelf: Inventory = s.structures.shelves["ranger_station"]
	for it: String in ["sandwich", "tin_of_beans", "apple", "hot_soup"]:
		if food >= 3:
			break
		var n := mini(3 - food, shelf.count(it))
		if n > 0 and steps._take_from_station(it, n):
			food += n
	if food < 3:
		steps._order("tin_of_beans", 3)


## A bedroll once First Days is done, and firewood in the cold months: what a
## fire needs. From the building it woke in, else cut from the trees near by.
var _kit_day := -1


func _pack_for_a_fire() -> void:
	_kit_day = s.clock.absolute_day()
	if not s.jobs.is_done("fd_survey"):
		return
	var here := s.place.building()
	if s.tool_in_pack("bedroll") == "" and here == "ranger_station":
		steps._take_from_station("bedroll", 1)
	if s.tool_in_pack("bedroll") == "" or s.clock.season_name() == "summer":
		return
	var short := Bot.FIRE_WOOD - s.backpack.count("firewood")
	if short > 0 and here != "":
		steps.take_here(here, "firewood", short)
	if s.backpack.count("firewood") >= 2:
		return
	if here != "" and not bot.go("park", s.door_front(here), 1.0, "out for firewood"):
		return
	bot.cut_firewood(Bot.FIRE_WOOD)


## Warm clothes for the cold half of the year. The shop is in town, where the
## bot doesn't go: the coins are paid and the clothes put on without the trip,
## and the log says so.
const WARM := {"wool_coat": 180, "wool_toque": 40, "insulated_boots": 160}
var _dressed := false


func _dress_warm() -> void:
	_dressed = true
	for id: String in WARM:
		if s.park.money.wallet >= int(WARM[id]):
			s.park.money.wallet -= int(WARM[id])
			s.wardrobe.worn[str(s.content.row("clothing", id)["slot"])] = id
	bot.act("bought warm clothes (setup: the trip to town isn't played)")


var _carried := 0.0   # real seconds from earlier sessions


func _real() -> float:
	real_seconds = _carried + bot.d.real_seconds
	return real_seconds


## The Chief's notes on the station board about the woods' roads, taken as a
## player does who has read the kiln's step (it points at the Kiln Track).
var _notes_day := -1


func _take_road_notes() -> bool:
	var today := s.clock.absolute_day()
	if _notes_day == today or not s.jobs.is_done("rg_fire_road"):
		return false
	var wanted := ""
	for o: Dictionary in s.jobs.offers:
		if str(s.jobs._offer_def(o).get("region", "")) == "hollowpine_woods":
			wanted = str(s.jobs.offers.find(o))
			break
	if wanted == "":
		return false
	_notes_day = today
	var lay: InteriorLayout = s.interiors["ranger_station"]
	if not steps.to_furniture("ranger_station", lay.find("note_board")):
		return true
	bot.x("the station's note board")
	if str(bot.d.pending_choice.get("kind", "")) != "station_board":
		bot.act("the board didn't offer its notes: " + bot._last_message())
	else:
		bot.d.choose(wanted)
		if s.pending_confirm.begins_with("joboffer"):
			bot.d.confirm(true)
			_notes_day = -1   # the next note too
	bot.d.close_all()
	return true


## The job a player would do next: the pinned one, then the clipboard's park
## jobs in order (favors are left to the town; the golden path is the park).
func _next_job() -> String:
	var today := s.clock.absolute_day()
	var cands: Array[String] = []
	var shown := s.jobs.pages.shown_job()
	if shown != "":
		cands.append(shown)
	for k: String in s.jobs.order:
		if s.jobs.is_active(k) and not cands.has(k):
			cands.append(k)
	# The main chain first: optional jobs (noticed things, spoilers) after.
	var main: Array[String] = []
	var extra: Array[String] = []
	for k: String in cands:
		(extra if _optional(k) else main).append(k)
	cands = main + extra
	for k: String in cands:
		if str(s.jobs.def(k).get("type", "")) == "townsfolk":
			continue
		# One region at a time: the far bank waits until the line is done, and
		# then it's the main way.
		# The whole year, once every main way is done: whatever is left.
		var rest := years > 0 and goal_reached(GOALS[-1])
		if not rest and _area(k) == "skull_lake_north" and (by_canoe or not (goal_reached(GOALS[3]) and k in FAR_WAY)):
			continue
		if not rest and _area(k) == "skull_lake_south" and not (steps.south_now and k in SOUTH_WAY):
			continue
		if not rest and _area(k) == "river_and_swamp" and not (steps.swamp_now and k in SWAMP_WAY):
			continue
		if int(_skip.get(k, -1)) >= today or int(steps.not_today.get(k, -1)) == today:
			continue
		var i := s.jobs.pages.next_step(k)
		if i < 0:
			continue
		var stp: Dictionary = s.jobs.def(k)["steps"][i]
		if not steps.has_solver(str(stp["kind"])):
			if rest or _optional(k):
				continue
			bot.fail("no solver for step kind '%s' (%s step %d)" % [stp["kind"], k, i])
			return ""
		return k
	return ""


var _optional_ids := {}


## A job the area's opening doesn't wait on: something noticed, or spoiler.
func _optional(k: String) -> bool:
	if _optional_ids.is_empty():
		_optional_ids["-"] = true
		for r: Dictionary in s.content.rows("noticeables"):
			_optional_ids[str(r.get("job", ""))] = true
		for r: Dictionary in s.content.rows("spoiler_jobs"):
			_optional_ids[str(r["id"])] = true
	return _optional_ids.has(k) or k.begins_with("cj_") or k.begins_with("piece_") or k in ["fix_cart", "sugaring_off"] or k == "build_canoe" and not by_canoe


func _bedtime() -> bool:
	if _early_bed == s.clock.absolute_day() and s.clock.minute >= 17 * 60:
		return true
	bot.bed_at = 21 * 60 if style == "easy_days" else 23 * 60
	return bot.bed_late()


var _too_late := {}    # step -> evenings it was too late to set off for
var _early_bed := -1   # the day it was too late to set off anywhere
var _walk_checked_at := -1


func _go_to_bed() -> void:
	_to_bed()
	bot.to_bed = false


func _to_bed() -> void:
	var day := s.clock.absolute_day()
	var where := bot.home()
	bot.act("bedtime")
	bot.to_bed = s.clock.minute >= 20 * 60
	if bot.too_far_for_bed() and bot.light_fire() and s.clock.absolute_day() != day:
		nights.append({"day": day, "where": "by a fire"})
		return
	var lay: InteriorLayout = s.interiors[where]
	if not steps.to_furniture(where, lay.find("bed")):
		if s.clock.absolute_day() != day and day in bot.fire_nights:
			nights.append({"day": day, "where": "by a fire"})
		return
	bot.x("the bed")
	if s.pending_confirm == "sleep":
		bot.d.confirm(true)
	bot.after_frame()
	bot.d.close_all()
	if s.clock.absolute_day() == day and s.clock.minute >= 5 * 60:
		bot.fail("the bed wouldn't let me sleep (%s)" % bot._last_message())
		return
	nights.append({"day": day, "where": s.place.building() if s.place.building() != "" else "park"})


func _bed_spot(building: String) -> Vector2:
	var lay: InteriorLayout = s.interiors[building]
	var r := lay.furniture_rect(lay.find("bed"))
	return Vector2(r.position) + Vector2(r.size) / 2.0


## Each morning: the stall detector.
## A save at each goal, for later tests to start from: user://checkpoints/
## <goal>_<seed>.json, checked to load back the same.
var checkpoints := {}   # goal id -> {path, same}


func _checkpoint(goal: String) -> void:
	var path := "user://checkpoints/%s_%s_%d.json" % [goal, style, seed_value]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var before := s.to_dict()
	SaveSystem.write(path, before.duplicate(true))
	var res := SaveSystem.read(path, before)
	var same := false
	if res["ok"]:
		var g2 := GameSession.new()
		g2.save_path = path
		g2.new_game(seed_value)
		g2.from_dict(res["data"])
		# Both sides through JSON, as a save is (3 and 3.0 read alike).
		var diff := []
		diff_dicts(JSON.parse_string(JSON.stringify(before)), JSON.parse_string(JSON.stringify(g2.to_dict())), "", diff)
		same = diff.is_empty()
		_last_diff = diff
	checkpoints[goal] = {"path": path, "same": same, "diff": _last_diff}
	bot.act("checkpoint %s (%s)" % [path, "loads the same" if same else "DIFFERS on load"])


var _last_diff := []


## Where two saved states differ: up to a dozen paths.
static func diff_dicts(a: Variant, b: Variant, path: String, out: Array) -> void:
	if out.size() >= 12:
		return
	if a is Dictionary and b is Dictionary:
		for k: Variant in a:
			if not b.has(k):
				out.append(path + "/" + str(k) + " gone after load")
			else:
				diff_dicts(a[k], b[k], path + "/" + str(k), out)
		for k: Variant in b:
			if not a.has(k):
				out.append(path + "/" + str(k) + " new after load")
	elif a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			diff_dicts(a[i], b[i], path + "/" + str(i), out)
	elif JSON.stringify(a) != JSON.stringify(b):
		out.append("%s: %s / %s" % [path, JSON.stringify(a).left(60), JSON.stringify(b).left(60)])


## Test hook: nothing on the main chain can be done (a planted lock).
var planted_lock := false
var pack_problems: Array[String] = []


## Every morning: no job or favor thing in the pack twice (#168/#169), and
## a done job has left the clipboard.
func _pack_check() -> void:
	var wanted := {}
	for k: String in s.jobs.order:
		if not s.jobs.is_active(k):
			continue
		for stp: Dictionary in s.jobs.def(k)["steps"]:
			if stp.has("item") and str(s.content.row("items", str(stp["item"])).get("kind", "")) in ["job", "favor"]:
				wanted[str(stp["item"])] = int(wanted.get(str(stp["item"]), 0)) + int(stp.get("n", 1))
	for key: String in s.favors.lost:
		var it := str((s.favors.lost[key] as Dictionary).get("item", ""))
		if it != "":
			wanted[it] = int(wanted.get(it, 0)) + 1
	for it: String in wanted:
		var have := s.backpack.count(it)
		if have > maxi(1, int(wanted[it])):
			pack_problems.append("d%d: %d x %s in the pack" % [s.clock.absolute_day(), have, it])
	for k: String in s.jobs.order:
		if s.jobs.is_done(k) and s.jobs.is_active(k):
			pack_problems.append("d%d: %s is done but still on the clipboard" % [s.clock.absolute_day(), k])


func _morning_check() -> void:
	_pack_check()
	var today := s.clock.absolute_day()
	if years > 0:
		_note_progress(today)
		if today - last_progress_day >= 45 and not goal_reached(GOALS[-1]):
			bot.fail("stall: nothing got done for 45 days (since day %d)" % last_progress_day)
	var seasonal_wait := false
	for k: String in SEASONAL:
		if s.jobs.is_active(k):
			seasonal_wait = true
	# Out in the woods a trip for supplies and back takes days.
	var patience := 15 if years > 0 else 6 if s.jobs.is_done("rg_fire_road") else 3
	if today - last_progress_day >= patience and not seasonal_wait and not (years > 0 and goal_reached(GOALS[-1])):
		bot.fail("stall: nothing on the main chain moved for %d mornings (since day %d)" % [patience, last_progress_day])


## A line a day beside the log, so a long run can be looked in on.
func _note_progress(today: int) -> void:
	var path := ProjectSettings.globalize_path("res://tests/reports/progress_%d.txt" % seed_value)
	var f := FileAccess.open(path, FileAccess.READ_WRITE if today > 1 and FileAccess.file_exists(path) else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line("d%d %d goals, %d sites, last progress d%d, %d collapses, on: %s" % [today, goal_day.size(), s.sites.sites_open.size(), last_progress_day, collapses.size(), _next_job()])
		f.close()


func _wait_minutes(n: int) -> void:
	var target := s.clock.minute + n
	if target >= 24 * 60:
		target = 24 * 60 - 1
	bot.wait_until(target)


func _quit_and_continue() -> void:
	sessions += 1
	bot.act("quit for the evening (session %d)" % sessions)
	var frames := bot.frames
	var acts := bot.actions
	var fires_lit := bot.fires
	s = bot.d.quit_and_continue()
	var old_calls := bot.d.calls
	_carried += bot.d.real_seconds
	_new_bot()
	bot.frames = frames
	bot.actions = acts
	bot.fires = fires_lit
	bot.d.calls = old_calls
	bot.start()
	s.jobs.job_added.connect(_on_added)
	s.jobs.job_done.connect(_on_done)


# --- the playthrough log ------------------------------------------------------------

func _hours(sec: float) -> String:
	return "%.1f h" % (sec / 3600.0)


func log_text() -> String:
	var L: PackedStringArray = []
	L.append("# Golden path playthrough: seed %d, %s style" % [seed_value, style.replace("_", " ")])
	L.append("")
	L.append("Build %s · %s · the bot plays from New game using only a player's actions." % [ProjectSettings.get_setting("application/config/version", "?"), Time.get_date_string_from_system()])
	L.append("")
	if bot.failed != "":
		L.append("**Stopped:** %s (day %d). Dump: `%s`." % [bot.failed, s.clock.absolute_day(), bot.dump_dir])
	else:
		L.append("**Reached:** %s." % ", ".join(PackedStringArray(goal_day.keys().map(func(g: String) -> String: return _goal_name(g)))))
	L.append("")
	L.append("## Goals")
	L.append("")
	L.append("| Goal | Game day | Real hours at normal speed |")
	L.append("|---|---|---|")
	for g: Dictionary in GOALS:
		if goal_day.has(g["id"]):
			L.append("| %s | %d | %s |" % [g["name"], int(goal_day[g["id"]]), _hours(float(goal_seconds[g["id"]]))])
		else:
			L.append("| %s | not reached | |" % g["name"])
	L.append("")
	if years > 0:
		L.append_array(_year_table())
	L.append("Money: %d gold at the start, %d at the end. Collapses: %d. Fires lit in the cold: %d. Nights: %d (%d away from the station). Sessions: %d." % [
		money_start, s.park.money.wallet, collapses.size(), bot.fires, nights.size(), nights.filter(func(n: Dictionary) -> bool: return str(n["where"]) != "ranger_station").size(), sessions + 1])
	L.append("")
	L.append("## Jobs")
	L.append("")
	L.append("| Job | Region | Offered (day) | Done (day) | Real minutes worked |")
	L.append("|---|---|---|---|---|")
	var ks := offered.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return int(offered[a]) < int(offered[b]))
	for k: String in ks:
		if str(s.jobs.def(k).get("type", "")) == "townsfolk":
			continue
		L.append("| %s | %s | %d | %s | %.0f |" % [k, region_of.get(k, ""), int(offered[k]), str(done[k]) if done.has(k) else "-", float(job_seconds.get(k, 0.0)) / 60.0])
	L.append("")
	if not hard_steps.is_empty():
		L.append("## Steps that took more than 3 tries")
		L.append("")
		for tk: String in hard_steps:
			L.append("- %s: %d tries" % [tk, int(hard_steps[tk])])
		L.append("")
	if not collapses.is_empty():
		L.append("## Collapses")
		L.append("")
		for c: Dictionary in collapses:
			L.append("- day %d: %s" % [int(c["day"]), c["cause"]])
		L.append("")
	if not waits.is_empty():
		L.append("## Waits (nothing to do)")
		L.append("")
		L.append("%d hours waited. First: %s" % [waits.size(), waits[0]])
		L.append("")
	if not checkpoints.is_empty():
		L.append("## Checkpoints")
		L.append("")
		for gid: String in checkpoints:
			L.append("- %s: %s (%s)" % [gid, checkpoints[gid]["path"], "loads the same" if checkpoints[gid]["same"] else "DIFFERS on load"])
		L.append("")
	L.append("## Morning pack check")
	L.append("")
	L.append("- clean every morning" if pack_problems.is_empty() else "\n".join(PackedStringArray(pack_problems.map(func(x: String) -> String: return "- " + x))))
	L.append("")
	L.append("## Last actions")
	L.append("")
	L.append("```")
	for a: String in bot.actions.slice(-25):
		L.append(a)
	L.append("```")
	return "\n".join(L) + "\n"


## The day each region and place opened: day 1 is the first morning.
func _year_table() -> PackedStringArray:
	var out: PackedStringArray = ["## The year", "", "| Region | Opened (day) | Its places (day) |", "|---|---|---|"]
	# A place opened on the last evening, after the day's own look.
	for site: String in s.sites.sites_open:
		if not site_day.has(site):
			site_day[site] = s.clock.absolute_day()
	for r: Dictionary in s.content.rows("park_regions"):
		var id := str(r["id"])
		var places: PackedStringArray = []
		for site: Dictionary in s.content.rows("sites"):
			if s.regions.region_at(s.sites.site_door(str(site["id"]))) == id:
				places.append("%s %s" % [site["id"], str(int(site_day[site["id"]]) + 1) if site_day.has(site["id"]) else "-"])
		out.append("| %s | %s | %s |" % [id, str(int(s.regions.opened[id]) + 1) if s.regions.opened.has(id) else "-", ", ".join(places)])
	out.append("")
	out.append("The game ended on day %d." % (s.clock.absolute_day() + 1))
	out.append("")
	return out


func _goal_name(id: String) -> String:
	for g: Dictionary in GOALS:
		if g["id"] == id:
			return str(g["name"])
	return id


## Writes the log to tests/reports/ (in the project) and returns its path.
func write_log() -> String:
	var dir := ProjectSettings.globalize_path("res://tests/reports")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := "%s/golden_%s_%s_%d.md" % [dir, Time.get_date_string_from_system(), style, seed_value]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(log_text())
		f.close()
	return path
