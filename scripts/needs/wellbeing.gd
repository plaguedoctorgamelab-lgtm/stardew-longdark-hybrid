class_name Wellbeing
extends RefCounted
## Phase 7, A full life (docs/Phase 7 Spec.md), stage one. The ranger's
## Body, Mind and Heart, each a rolling week of days; the face beside the
## clock; the check-in page; the week, its day off and its weekly page.
##
## Two ways to play: "full" (A full life) and "job" (Just the job, today's
## game plus meal buffs). Every rule here asks is_full() first, so Just the
## job never changes. A save from before Phase 7 loads in Just the job.
##
## How it works underneath (never shown to the player):
## - Each day closes on waking with a score per thread, -1 to 1, from what
##   happened: sleep, meals, moving about, cold (Body); the day off, long
##   days, time outdoors (Mind); people, meals together, festivals (Heart).
##   Needs met score about nothing, so an untended ranger settles to fair;
##   only neglected needs score below it; the extras lift.
## - A thread's state is the last seven days' scores, the newest counting
##   most. It is worked out on waking and at one in the afternoon only.
## - The face is the three together; each thread's sky is its own.

signal face_changed(face: String, dropped: bool)

const THREADS: Array[String] = ["body", "mind", "heart"]
const FACES: Array[String] = ["low", "tired", "okay", "content", "bright"]
const SKIES: Array[String] = ["stormy", "drizzly", "cloudy", "fair", "clear"]
const MODES: Array[String] = ["full", "job"]

## The mode a new game takes when nothing chooses one: Just the job, so code
## and tests that start games keep today's game, unless SR_MODE=full is set
## (the test runner's --mode full). The sign-in sheet always chooses.
static var default_mode: String = ""

var _s: WeakRef
var tuning: Tuning
var content: ContentDB

var mode: String = "job"
var pending_mode: String = ""        # takes effect at the next week's start
var usual_day_off: int = 6           # 0 Monday .. 6 Sunday, from the sign-in sheet
var week_choice: int = -1            # this week's chosen day, carried to next week's page
var favorite_season: int = -1        # 0..3, chosen once
var off_day: int = -1                # the absolute day off this week
var week_start: int = -1             # absolute day this week began (a Monday)
var started_day: int = 0             # absolute day A full life began
var switched_on: bool = false        # A full life began this week: the weekly page says so
var switched_off: bool = false
var intention: String = ""           # "Something to carry this week", may be ""
var weekly_due: bool = false         # the weekly page waits to be shown this morning
var weeks_shown: Dictionary = {}     # week start -> true

var days: Array = []                 # the closed days, oldest first, at most window size
var today: Dictionary = {}           # what is happening today
var values: Dictionary = {}          # thread -> -1..1, as last worked out
var face: String = "content"
var mean_history: Array = []         # [abs day, mean] each morning, for the trend
var pending_sleep: Dictionary = {}   # how the ranger slept, waiting for the morning
var bedtimes: Array = []             # the last nights' bedtimes, minutes from midnight (past 1440 after)
var fresh_left: float = 0.0          # minutes of fresh-focus work left
var work_carry: float = 0.0          # leftover minutes, so small speed changes still count
var lines_used: Dictionary = {}      # line id -> absolute day last shown
var quotes_used: Dictionary = {}     # quote id -> year last shown
var morning_lines: Array = []        # told on waking
var fed_until: int = -1              # Just the job: the meal buff wears off (absolute minute)
var _turned_back_at: int = -999      # the last "it's your day off" line, to say it once a while
var low_streak: int = 0              # Phase 7b: mornings in a row at the low face
var warned: int = 0                  # mornings the slow day's warning has been given, this low spell
var slow_day: int = -99              # the absolute day of the last slow day
var extra_off: int = -1              # Phase 7c: the Chief's extra day off (the park stays open)
var days_off_taken: int = 0          # days off rested this season (the Chief notices)
var days_off_year: int = 0           # and this year, for the yearly review
var _year_of_days: int = 1
var _rng := RandomNumberGenerator.new()


func _init(session: GameSession) -> void:
	_s = weakref(session)
	tuning = session.tuning
	content = session.content
	_reset_values()


func s() -> GameSession:
	return _s.get_ref()


func w(key: String) -> float:
	return tuning.num("wellbeing." + key)


static func mode_for_new_game() -> String:
	if default_mode == "":
		default_mode = "full" if OS.get_environment("SR_MODE") == "full" else "job"
	return default_mode


func is_full() -> bool:
	return mode == "full"


func _reset_values() -> void:
	values = {}
	for th: String in THREADS:
		values[th] = tuning.num("wellbeing.start_level")
	face = face_for(_mean())


func _fresh_today() -> Dictionary:
	return {"meals": {}, "late_lunch": false, "steps": 0, "chilled": 0, "contacts": {}, "friend_meal": "", "festival": "",
		"worked": 0.0, "nature": 0.0, "nature_place": "", "town_steps": 0, "pleasures": {}, "exercise": 0, "journal": false, "kindness": false}


# --- starting -------------------------------------------------------------------------

func new_game(chosen_mode: String = "") -> void:
	mode = chosen_mode if chosen_mode in MODES else mode_for_new_game()
	pending_mode = ""
	usual_day_off = int(tuning.integer("wellbeing.default_day_off"))
	week_choice = -1
	favorite_season = -1
	days = []
	today = _fresh_today()
	mean_history = []
	pending_sleep = {}
	bedtimes = []
	fresh_left = 0.0
	work_carry = 0.0
	lines_used = {}
	quotes_used = {}
	morning_lines = []
	intention = ""
	weeks_shown = {}
	weekly_due = false
	switched_on = false
	switched_off = false
	fed_until = -1
	started_day = 0
	low_streak = 0
	warned = 0
	slow_day = -99
	extra_off = -1
	days_off_taken = 0
	days_off_year = 0
	_year_of_days = 1
	_reset_values()
	var g := s()
	_rng.seed = g.seed_value + 7
	week_start = g.clock.absolute_day() - g.clock.weekday()
	# The day off is set when the ranger signs in; a game started without
	# the sign-in sheet (a test's) has none until the next week.
	off_day = -1


## The sign-in sheet's three lines (Phase 7): the way to play, the usual day
## off and the favourite season.
func sign_in(chosen_mode: String, day_off: int, season: int) -> void:
	mode = chosen_mode if chosen_mode in MODES else "full"
	usual_day_off = clampi(day_off, 0, 6)
	week_choice = -1
	favorite_season = clampi(season, -1, 3)
	off_day = week_start + usual_day_off
	started_day = s().clock.absolute_day()
	# Phase 7c: the Chief's welcome letter.
	if s().people != null:
		s().people.welcome()


## The mode chosen in the settings: it starts at the next week's start.
func choose_mode(m: String) -> void:
	if not m in MODES:
		return
	pending_mode = "" if m == mode else m


func mode_shown() -> String:
	return pending_mode if pending_mode != "" else mode


# --- what happens in a day ----------------------------------------------------------------

## A proper meal or a snack eaten. Returns the line to say, or "".
func on_eat(item: String, food: Dictionary, with_person: String, where: String) -> String:
	if not bool(food.get("meal", false)):
		return ""
	var g := s()
	if not is_full():
		# Just the job: a proper meal leaves the ranger well fed a while.
		fed_until = g.clock.absolute_day() * 1440 + g.clock.minute + tuning.integer("wellbeing.meal_buff_minutes")
		return content.text("wb_well_fed")
	var m := g.clock.minute
	var meals: Dictionary = today["meals"]
	var slot := ""
	if m < tuning.integer("wellbeing.lunch_from"):
		slot = "breakfast" if not meals.has("breakfast") else "lunch"
	elif m < tuning.integer("wellbeing.supper_from"):
		slot = "lunch" if not meals.has("lunch") else ""
		if slot == "lunch" and m >= tuning.integer("wellbeing.lunch_late"):
			today["late_lunch"] = true
	else:
		slot = "supper" if not meals.has("supper") else ""
	if slot != "":
		meals[slot] = true
	if with_person != "":
		today["friend_meal"] = with_person
		on_contact(with_person)
	if _rng.randf() > w("meal_line_chance"):
		return ""
	var kind := "plain"
	if with_person != "":
		kind = "friend"
	elif where == "town":
		kind = "town"
	elif where == "outdoors" and slot == "lunch":
		kind = "outdoors"
	elif slot == "breakfast" and where == "home":
		kind = "breakfast"
	elif float(food.get("warmth", 0)) > 0.0:
		kind = "hot"
	return pick("meal", kind, {"meal": content.item_name(item), "friend": _first(with_person)})


## Well fed (Just the job's meal buff): walking costs less for a while.
func walk_mult() -> float:
	var g := s()
	if is_full() or fed_until < 0:
		return 1.0
	return w("meal_buff_walk") if g.clock.absolute_day() * 1440 + g.clock.minute < fed_until else 1.0


## A meaningful contact: a talk with someone the ranger knows, a gift, a
## meal together. A passing hello to a stranger doesn't count.
func on_contact(person: String) -> void:
	if person == "":
		return
	var c: Dictionary = today["contacts"]
	c[person] = int(c.get(person, 0)) + 1


func on_talk(person: String) -> void:
	var g := s()
	if g.content.has("townsfolk", person) and g.town.hearts(person) >= tuning.integer("wellbeing.contact_hearts"):
		on_contact(person)


func on_festival(id: String) -> void:
	today["festival"] = id


## Each ten-minute step: moving about, cold, time outdoors.
func on_step(walked: bool, outdoors: bool, chilled: bool) -> void:
	if not is_full():
		return
	var g := s()
	if walked:
		today["steps"] = int(today["steps"]) + 1
		if g.place.in_town():
			today["town_steps"] = int(today["town_steps"]) + 1
	if chilled:
		today["chilled"] = int(today["chilled"]) + 1
	if outdoors and not (g.pastimes != null and g.pastimes.is_active()):
		var mins := w("nature_work_minutes")
		if is_day_off() or g.walking_slow:
			mins = w("nature_full_minutes_step")
		today["nature"] = float(today["nature"]) + mins
		if mins >= w("nature_full_minutes_step") and not g.place.in_town():
			today["nature_place"] = g.areas.name_of(g.areas.area_at(g.place.park_pos())) if g.areas != null else ""


## Phase 7b: a quiet activity's time. Pleasures only lift: their share
## of the day grows with the minutes up to a full day's worth, and no more.
func on_pastime(id: String, minutes: int, nature: bool, exercise: bool) -> void:
	if not is_full():
		return
	var p: Dictionary = today["pleasures"]
	p[id] = int(p.get(id, 0)) + minutes
	if nature:
		today["nature"] = float(today["nature"]) + minutes
		if not s().place.in_town() and not s().place.in_building():
			today["nature_place"] = s().areas.name_of(s().areas.area_at(s().place.park_pos()))
	if exercise:
		today["exercise"] = int(today["exercise"]) + minutes


## Work done (timed work actions): counts toward a long day, and uses up
## fresh focus.
func on_work(minutes: float) -> void:
	today["worked"] = float(today["worked"]) + minutes
	fresh_left = maxf(0.0, fresh_left - minutes)


## How long a piece of work takes: Mind's swing, and fresh focus. Small
## differences carry over to the next piece of work, so they still count.
func work_minutes(base: int) -> int:
	if not is_full():
		return base
	var exact := float(base) * work_mult() + work_carry
	var step := s().clock.step_minutes()
	var m := maxi(step, int(floor(exact / step)) * step)
	work_carry = clampf(exact - m, -float(step), float(step))
	on_work(float(m))
	return m


## Time taken for work: below one when quicker.
func work_mult() -> float:
	if not is_full():
		return 1.0
	var sky := sky_of("mind")
	if sky == "clear" or fresh_left > 0.0:
		return 1.0 / (1.0 + w("bright_work"))
	if sky == "stormy":
		return 1.0 + w("stormy_work")
	return 1.0


## The energy cap's share: Body's swing.
func energy_mult() -> float:
	if not is_full():
		return 1.0
	match sky_of("body"):
		"clear":
			return 1.0 + w("bright_energy")
		"stormy":
			return 1.0 + w("stormy_energy")
	return 1.0


## Heart bright: townsfolk let slip an extra rumour or tip, now and then.
func heart_tip() -> bool:
	return is_full() and sky_of("heart") == "clear" and _rng.randf() < w("heart_tip_chance")


## Heart stormy: conversations are shorter.
func talk_short() -> bool:
	return is_full() and sky_of("heart") == "stormy"


# --- sleep ----------------------------------------------------------------------------------

## Going to sleep: where, and when. place: own, cabin, bedroll, bedroll_poor.
func on_sleep(place: String, collapsed: bool = false) -> void:
	var g := s()
	var bed := g.clock.minute
	if bed < tuning.integer("time.day_start_minute"):
		bed += 1440
	var wake := 1440 + tuning.integer("collapse.wake_minute" if collapsed else "time.day_start_minute")
	pending_sleep = {"place": place, "bed": bed, "hours": maxf(0.0, float(wake - bed) / 60.0), "collapsed": collapsed}


## The place a bed counts as, for a structure the ranger sleeps in.
func place_of_bed(structure_id: String) -> String:
	return "own" if structure_id == Home.STATION else "cabin"


func bedroll_place() -> String:
	var g := s()
	var wr := g.weather_row()
	if str(wr.get("id", "")) in ["rain", "storm", "snow", "blizzard"] or g.needs.is_chilled():
		return "bedroll_poor"
	return "bedroll"


# --- the morning, and one in the afternoon --------------------------------------------------

## On waking: yesterday closes, the threads are worked out, the week turns,
## and the morning's lines are chosen. Called before the park and the jobs
## start their day.
func morning() -> void:
	var g := s()
	var d := g.clock.absolute_day()
	morning_lines = []
	var sleep := pending_sleep
	pending_sleep = {}
	if sleep.is_empty():
		# A day that turned without a bed (loading, a test's skip): an
		# ordinary night.
		sleep = {"place": "own", "bed": 1320, "hours": 8.0, "collapsed": false, "unknown": true}
	var was_off := is_day_off_on(d - 1)
	var was_slow := slow_day == d - 1
	var rested := (was_off or was_slow) and float(today.get("worked", 0.0)) < w("rested_work_minutes")
	if s().clock.year != _year_of_days:
		_year_of_days = s().clock.year
		days_off_year = 0
	if was_off and rested and is_full():
		days_off_taken += 1
		days_off_year += 1
	if is_full():
		_close_day(d - 1, sleep, was_off, rested)
		# A slow day spent gently lifts the next morning noticeably.
		if was_slow and rested and not days.is_empty():
			var sc: Dictionary = days[-1]["score"]
			for th: String in THREADS:
				sc[th] = maxf(float(sc[th]), w("slow_restore"))
	today = _fresh_today()
	_turn_week(d)
	if not is_full():
		return
	var before := face
	_compute({})
	mean_history.append([d, _mean()])
	while mean_history.size() > 14:
		mean_history.pop_front()
	# Fresh focus: the first stretch of work after a real break.
	var poor_before := days.size() >= 2 and float((days[days.size() - 2] as Dictionary)["f"].get("sleep_h", 8.0)) < w("good_sleep_hours")
	var good_now := not bool(sleep.get("collapsed", false)) and float(sleep["hours"]) >= w("good_sleep_hours")
	if rested or (poor_before and good_now and not bool(sleep.get("unknown", false))):
		fresh_left = w("fresh_work_minutes")
	else:
		fresh_left = 0.0
	_morning_lines(sleep, before)
	if was_slow and rested:
		var l := pick("slow", "after")
		if l != "":
			morning_lines.append(l)
	_slow_spell(d)
	if is_day_off():
		morning_lines.append(pick("day_off", "staff_note" if covered() else "closed_note"))
		if not g.place.in_building() and not g.place.in_town():
			morning_lines.append(pick("day_off", "wake_away"))
	face_changed.emit(face, FACES.find(face) < FACES.find(before))


## Phase 7b: the slow day. Only after the face has been low for three
## mornings running, always warned on at least two mornings first, never two
## in a row, at most one a week, and never on the day off (that's rest
## already). The ranger wakes late and the clipboard stays shut.
func _slow_spell(d: int) -> void:
	var g := s()
	if face != "low":
		low_streak = 0
		warned = 0
		return
	low_streak += 1
	var ok := low_streak >= tuning.integer("wellbeing.slow_after_low_mornings") and warned >= tuning.integer("wellbeing.slow_warning_days") \
		and d - slow_day >= 7 and not is_day_off()
	if not ok:
		var l := pick("warning", "any")
		if l != "":
			morning_lines.append(l)
			warned += 1
		elif warned < 9:
			morning_lines.append(content.text("wb_warning_plain"))
			warned += 1
		return
	slow_day = d
	low_streak = 0
	warned = 0
	g.clock.set_minute(tuning.integer("wellbeing.slow_wake_minute"))
	morning_lines.clear()
	morning_lines.append(pick("slow", "wake"))
	if g.pet.kind != "":
		var l := pick("slow", "pet", {"pet": g.pet.name if g.pet.name != "" else content.text("wb_your_" + g.pet.kind)})
		if l != "":
			morning_lines.append(l)


func is_slow_day() -> bool:
	return is_full() and slow_day == s().clock.absolute_day()


## A day the clipboard stays shut: the day off, or a slow day.
func is_rest_day() -> bool:
	return is_day_off() or is_slow_day()


## A short line when a job finishes (A full life only): bright when Mind
## is bright, flat when it's stormy, quick after a break; often nothing.
func completion_line() -> String:
	if not is_full() or _rng.randf() > w("completion_chance"):
		return ""
	if fresh_left > 0.0:
		return pick("completion", "fresh")
	match sky_of("mind"):
		"clear":
			return pick("completion", "bright")
		"stormy", "drizzly":
			return pick("completion", "flat")
	return pick("completion", "neutral")


func _morning_lines(sleep: Dictionary, before: String) -> void:
	var g := s()
	if bool(sleep.get("collapsed", false)):
		morning_lines.append(pick("collapse", "any"))
	elif not bool(sleep.get("unknown", false)) and str(sleep["place"]) != "own" and _rng.randf() < 0.5:
		morning_lines.append(pick("wake_place", str(sleep["place"])))
	var line := ""
	if fresh_left > 0.0:
		line = pick("fresh", "any")
	if line == "":
		# The weakest thread, named when it matters; a bright one now and then.
		var weak := _weakest()
		if weak != "" and SKIES.find(sky_of(weak)) <= SKIES.find("cloudy"):
			line = pick("morning_thread", weak + ".low", {"friend": _first(_top_friend())})
		else:
			var strong := _strongest()
			if strong != "" and sky_of(strong) == "clear" and _rng.randf() < 0.4:
				var who := _top_friend()
				if strong != "heart" or who != "":
					line = pick("morning_thread", strong + ".bright", {"friend": _first(who)})
	if line == "":
		line = pick("morning", face)
	if favorite_season == g.clock.season and g.clock.day == 1:
		morning_lines.append(content.text("wb_favorite_season_" + g.clock.season_name()))
	if line != "":
		morning_lines.append(line)
	if FACES.find(face) < FACES.find(before) and SKIES.find(face_sky()) <= SKIES.find("cloudy"):
		var n := pick("nudge", "any")
		if n != "":
			morning_lines.append(n)


## Around one in the afternoon: the threads again, with today's good things
## so far counted (today's needs are only judged when the day closes).
func midday() -> void:
	if not is_full():
		return
	var before := face
	var part := _score_day(today, {}, false, false, true)
	_compute(part)
	s().needs.set_cap_mult(energy_mult())
	if face != before:
		face_changed.emit(face, FACES.find(face) < FACES.find(before))


func _close_day(d: int, sleep: Dictionary, was_off: bool, rested: bool) -> void:
	var f := today.duplicate(true)
	f["sleep_h"] = float(sleep["hours"])
	f["sleep_place"] = str(sleep["place"])
	f["collapsed"] = bool(sleep.get("collapsed", false))
	f["day_off"] = was_off
	f["rested"] = rested
	f["meal_n"] = (today["meals"] as Dictionary).size()
	f["regular"] = false
	if not bool(sleep.get("unknown", false)):
		var bed := int(sleep["bed"])
		if bedtimes.size() >= 3:
			var avg := 0.0
			for b: Variant in bedtimes:
				avg += float(b)
			avg /= bedtimes.size()
			f["regular"] = absf(float(bed) - avg) <= w("regular_band_minutes")
		bedtimes.append(bed)
		while bedtimes.size() > 7:
			bedtimes.pop_front()
	var score := _score_day(f, sleep, was_off, rested, false)
	days.append({"abs": d, "score": score, "f": f})
	while days.size() > 7:
		days.pop_front()


## One day's score per thread. partial: only the good things so far (midday).
func _score_day(f: Dictionary, sleep: Dictionary, was_off: bool, rested: bool, partial: bool) -> Dictionary:
	var g := s()
	var body := 0.0
	var mind := 0.0
	var heart := 0.0
	var meal_n := (f["meals"] as Dictionary).size()
	var contacts := 0
	for p: String in f["contacts"]:
		contacts += 1
	var in_mode := g.clock.absolute_day() - started_day
	if not partial:
		# Body: sleep, meals, moving about, cold.
		var h := float(sleep.get("hours", 8.0))
		var q := float((tuning.value("wellbeing.sleep_place") as Dictionary).get(str(sleep.get("place", "own")), 1.0))
		if bool(sleep.get("collapsed", false)) or h < w("short_sleep_hours"):
			body += w("body_poor_sleep")
			mind += w("mind_poor_sleep")
		elif h < w("good_sleep_hours") or q < 0.7:
			body += w("body_short_sleep")
		else:
			if str(sleep.get("place", "")) == "own":
				body += w("body_own_bed")
			if bool(f.get("regular", false)):
				body += w("body_regular")
		body += w("body_meals_%d" % clampi(meal_n, 0, 3))
		var moved := int(f["steps"]) + int(f.get("exercise", 0)) / 10
		if moved >= tuning.integer("wellbeing.active_steps") or int(f.get("exercise", 0)) >= tuning.integer("wellbeing.exercise_minutes"):
			body += w("body_active")
		elif moved < tuning.integer("wellbeing.idle_steps"):
			body += w("body_idle")
		if int(f["chilled"]) >= tuning.integer("wellbeing.cold_steps"):
			body += w("body_cold")
		# Mind: the day off, long days, time outdoors.
		if rested:
			mind += w("mind_day_off")
		elif in_mode >= 7 and not _off_in_window(was_off):
			mind += w("mind_no_day_off")
		if float(f["worked"]) >= w("long_day_minutes"):
			mind += w("mind_long_day")
		# Heart: the week's people.
		if in_mode >= tuning.integer("wellbeing.grace_days") and _window_contacts() + contacts < tuning.integer("wellbeing.week_contacts"):
			heart += w("heart_lonely")
	elif meal_n >= 1:
		body += w("body_meals_3") * 0.5
	# The good things, at any time of day.
	var lift := _pleasure_lift(f)
	body += float(lift["body"])
	mind += float(lift["mind"])
	heart += float(lift["heart"])
	var nature := float(f["nature"])
	var full := w("nature_full_minutes")
	if _window_nature() < w("nature_week_flat"):
		mind += w("mind_nature") * minf(nature, full) / full
	else:
		mind += w("mind_nature_flat") * minf(nature, full) / full
	heart += w("heart_contact") * mini(contacts, tuning.integer("wellbeing.contacts_most"))
	if str(f["friend_meal"]) != "":
		heart += w("heart_friend_meal")
		body += w("body_friend_meal")
	if str(f["festival"]) != "":
		heart += w("heart_festival")
	if favorite_season == g.clock.season:
		body += w("favorite_season")
		mind += w("favorite_season")
		heart += w("favorite_season")
	return {"body": clampf(body, -1.0, 1.0), "mind": clampf(mind, -1.0, 1.0), "heart": clampf(heart, -1.0, 1.0)}


## Phase 7b: what the day's quiet activities, the journal and hobbies kept
## up add to each thread. Each activity counts up to its full minutes; the
## pleasures together add no more than a set amount to a thread.
func _pleasure_lift(f: Dictionary) -> Dictionary:
	var g := s()
	var out := {"body": 0.0, "mind": 0.0, "heart": 0.0}
	var hard := SKIES.find(sky_of("mind")) <= SKIES.find("cloudy")
	for id: String in f.get("pleasures", {}):
		if not content.has("wellbeing_activities", id):
			continue
		var r := content.row("wellbeing_activities", id)
		var share := minf(float(f["pleasures"][id]), float(r["full"])) / float(r["full"])
		for th: String in r["threads"]:
			var v := float(r["threads"][th]) * share
			# Sitting quietly counts most on hard days.
			if id == "sit_quietly" and hard:
				v *= w("quiet_hard_day")
			out[th] = float(out[th]) + v
	if (f.get("pleasures", {}) as Dictionary).has("nap") and float(f.get("sleep_h", 8.0)) < w("good_sleep_hours"):
		out["body"] = float(out["body"]) + w("nap_after_poor_night")
	if bool(f.get("journal", false)):
		out["mind"] = float(out["mind"]) + w("mind_journal")
	if bool(f.get("kindness", false)):
		out["heart"] = float(out["heart"]) + w("heart_kindness")
	if g.pastimes != null:
		var kept := g.pastimes.kept_up()
		if kept >= 1:
			out["mind"] = float(out["mind"]) + w("mind_hobby")
	for th: String in out:
		out[th] = minf(float(out[th]), w("pleasure_most"))
	return out


func _off_in_window(today_off: bool) -> bool:
	if today_off:
		return true
	for d: Dictionary in days:
		if bool(d["f"].get("day_off", false)):
			return true
	return false


func _window_contacts() -> int:
	var n := 0
	for d: Dictionary in days:
		n += (d["f"]["contacts"] as Dictionary).size()
	return n


func _window_nature() -> float:
	var n := 0.0
	for d: Dictionary in days:
		n += float(d["f"].get("nature", 0.0))
	return n


## The threads from the last days' scores, the newest counting most. Days
## from before A full life began count at the starting level.
func _compute(part: Dictionary) -> void:
	var weights: Array = tuning.value("wellbeing.day_weights")
	var start := tuning.num("wellbeing.start_level")
	for th: String in THREADS:
		var num := 0.0
		var den := 0.0
		if not part.is_empty():
			var mw := w("midday_weight")
			num += mw * float(part[th])
			den += mw
		for i in weights.size():
			var k := days.size() - 1 - i
			var v := float((days[k] as Dictionary)["score"][th]) if k >= 0 else start
			num += float(weights[i]) * v
			den += float(weights[i])
		values[th] = num / den
	face = face_for(_mean())
	s().needs.set_cap_mult(energy_mult())


func _mean() -> float:
	var t := 0.0
	for th: String in THREADS:
		t += float(values.get(th, 0.0))
	return t / THREADS.size()


func face_for(v: float) -> String:
	if v >= w("face_bright"):
		return "bright"
	if v >= w("face_content"):
		return "content"
	if v >= w("face_okay"):
		return "okay"
	if v >= w("face_tired"):
		return "tired"
	return "low"


func sky_for(v: float) -> String:
	if v >= w("sky_clear"):
		return "clear"
	if v >= w("sky_fair"):
		return "fair"
	if v >= w("sky_cloudy"):
		return "cloudy"
	if v >= w("sky_drizzly"):
		return "drizzly"
	return "stormy"


func sky_of(thread: String) -> String:
	return sky_for(float(values.get(thread, 0.0)))


## The sky the face matches, for nudges.
func face_sky() -> String:
	return sky_for(_mean())


func _weakest() -> String:
	var best := ""
	var lo := INF
	for th: String in THREADS:
		if float(values[th]) < lo:
			lo = float(values[th])
			best = th
	return best


func _strongest() -> String:
	var best := ""
	var hi := -INF
	for th: String in THREADS:
		if float(values[th]) > hi:
			hi = float(values[th])
			best = th
	return best


func trend() -> String:
	if mean_history.size() < 2:
		return "steady"
	var now := _mean()
	var back := tuning.integer("wellbeing.trend_days")
	var then := float(mean_history[maxi(0, mean_history.size() - 1 - back)][1])
	if now - then > w("trend_step"):
		return "up"
	if then - now > w("trend_step"):
		return "down"
	return "steady"


# --- the week --------------------------------------------------------------------------------

func _turn_week(d: int) -> void:
	var g := s()
	var ws := d - g.clock.weekday()
	if ws == week_start:
		return
	week_start = ws
	switched_on = false
	switched_off = false
	if pending_mode != "":
		var was := mode
		mode = pending_mode
		pending_mode = ""
		if mode == "full" and was != "full":
			# Switching on starts at content: no backlog.
			days = []
			bedtimes = []
			mean_history = []
			started_day = d
			_reset_values()
			switched_on = true
		elif mode == "job":
			switched_off = true
			g.needs.set_cap_mult(1.0)
			morning_lines.append(content.text("wb_now_job"))
	var day := week_choice if week_choice >= 0 else usual_day_off
	off_day = week_start + day
	week_choice = -1
	intention = ""
	weekly_due = is_full() and (d - started_day >= 7 or switched_on) and not weeks_shown.has(week_start)


func is_day_off_on(d: int) -> bool:
	# First Days: the first two days are always working days (the chain,
	# the mayor, the gate survey), whatever day off was chosen.
	if s().first != null and s().first.on and d <= 1:
		return false
	return is_full() and (d == off_day or d == extra_off)


## Phase 7c: kindness given (a gift left on a step, a friend had over).
func on_kindness() -> void:
	if is_full():
		today["kindness"] = true


## Phase 7c: a meal shared at an invitation: it counts as that meal, with a friend.
func on_shared_meal(person: String) -> void:
	if not is_full():
		return
	var m := s().clock.minute
	var meals: Dictionary = today["meals"]
	meals["supper" if m >= tuning.integer("wellbeing.supper_from") else "lunch"] = true
	today["friend_meal"] = person


## Phase 7c: staff take their own day off, never the ranger's.
func staff_off(st: Dictionary, weekday: int = -1) -> bool:
	if not is_full():
		return false
	if weekday < 0:
		weekday = s().clock.weekday()
	var i := s().park.staff.find(st)
	return weekday == (usual_day_off + 3 + maxi(0, i) * 2) % 7


## Today is the ranger's day off (A full life only).
func is_day_off() -> bool:
	return is_day_off_on(s().clock.absolute_day())


## Staff on duty today cover the park on the ranger's day off.
func covered() -> bool:
	var g := s()
	# The Chief's extra day off: cover is arranged.
	if g.clock.absolute_day() == extra_off:
		return true
	for st: Dictionary in g.park.staff:
		if not bool(st.get("off", false)) and int(st.get("from", 0)) <= g.park.today() and not staff_off(st):
			return true
	return false


## The park is shut to visitors today: the day off, and nobody to cover.
func park_closed() -> bool:
	return is_day_off() and not covered()


## On a day off the ranger stays near home: the station's grounds and the
## road to town. Whether a step from a to b is turned back.
func turns_back(a: Vector2, b: Vector2) -> bool:
	# 0.10.7 (tracker #93): the day off no longer keeps the ranger near home.
	# It felt like a fence, and stopped foraging for townsfolk. The park is
	# open to wander and forage; only work is set aside (work_refusal).
	if not tuning.value("wellbeing.day_off_keeps_home"):
		return false
	if not is_day_off():
		return false
	var g := s()
	if g.place.in_town() or g.place.in_building():
		return false
	var home := g.door_front(Home.STATION)
	var r := w("home_radius_tiles")
	return b.distance_to(home) > r and b.distance_to(home) > a.distance_to(home) + 0.0001


func near_home(p: Vector2) -> bool:
	return p.distance_to(s().door_front(Home.STATION)) <= w("home_radius_tiles")


## Work out in the park on a day off: "not today". Returns "" when allowed.
func work_refusal() -> String:
	if not is_day_off():
		return ""
	var g := s()
	if g.place.in_town() or g.place.in_building() or near_home(g.place.park_pos()):
		return ""
	return refusal_line()


## "Not today", always something (a fresh line when there is one).
func refusal_line() -> String:
	var l := pick("day_off", "no_work")
	return l if l != "" else content.text("wb_not_today")


## The line for turning back at the edge of home, at most once a while.
func turn_back_line() -> String:
	var g := s()
	var now := g.clock.absolute_day() * 1440 + g.clock.minute
	if now - _turned_back_at < 60:
		return ""
	_turned_back_at = now
	return pick("day_off", "turn_back")


## The days the weekly page offers: [weekday, label key, festival id].
## In a festival week: the festival day, the day after, or the usual day.
func week_options() -> Array:
	var g := s()
	var out := []
	var fest := festival_this_week()
	if not fest.is_empty():
		var fd := int(fest["abs"])
		out.append([fd - week_start, "wb_off_festival", str(fest["id"])])
		if fd + 1 < week_start + 7:
			out.append([fd + 1 - week_start, "wb_off_after", str(fest["id"])])
	var usual := usual_day_off
	var have := false
	for o: Array in out:
		if int(o[0]) == usual:
			have = true
	if not have:
		out.append([usual, "wb_off_usual", ""])
	return out


## This week's festival: {id, abs}, or {}.
func festival_this_week() -> Dictionary:
	var g := s()
	var dps := g.clock.days_per_season()
	for r: Dictionary in content.rows("festivals"):
		var abs_d := (g.clock.year - 1) * 4 * dps + int(r["season"]) * dps + int(r["day"]) - 1
		if abs_d >= week_start and abs_d < week_start + 7:
			return {"id": r["id"], "abs": abs_d}
	return {}


## The weekly page's choice. A day already gone can't be chosen; choosing
## away from today, when today was the day off, opens today again.
func choose_day_off(weekday: int) -> bool:
	var g := s()
	var d := week_start + clampi(weekday, 0, 6)
	if d < g.clock.absolute_day():
		return false
	var was_today := is_day_off()
	off_day = d
	week_choice = weekday
	if was_today and not is_day_off():
		g.jobs.release_held()
		g.park.reopen_today()
	elif not was_today and is_day_off():
		g.park.close_today()
	return true


func weekly_done(intent: String) -> void:
	intention = intent.strip_edges().left(60)
	weeks_shown[week_start] = true
	weekly_due = false
	switched_on = false


## The weekly page's quote: one for the season, never twice in a year.
func weekly_quote() -> Dictionary:
	var g := s()
	var season := g.clock.season_name()
	var fits: Array = []
	var spare: Array = []
	for r: Dictionary in content.rows("weekly_quotes"):
		if int(quotes_used.get(str(r["id"]), 0)) == g.clock.year:
			continue
		var unlock := str(r.get("unlock", ""))
		if unlock == "town_open" and not g.town_open:
			continue
		# Phase 7c: the family's sayings, once a letter from home has come.
		if unlock == "family" and (g.people == null or g.people.family_letters < 1):
			continue
		if str(r["season"]) == season or str(r["season"]) == "any":
			fits.append(r)
		else:
			spare.append(r)
	var pool := fits if not fits.is_empty() else spare
	if pool.is_empty():
		return {}
	# The same quote for the whole week, whenever the page is looked at.
	var rng := RandomNumberGenerator.new()
	rng.seed = g.seed_value * 31 + week_start
	return pool[rng.randi_range(0, pool.size() - 1)]


func use_quote(id: String) -> void:
	quotes_used[id] = s().clock.year


## The weekly page's picture: one of the season's three, in turn.
func weekly_picture() -> String:
	var g := s()
	return "week_%s_%d" % [g.clock.season_name(), (week_start / 7) % 3 + 1]


## The week just gone, in a line or two: only what went well.
func look_back() -> Array[String]:
	var out: Array[String] = []
	var suppers := 0
	var good_nights := 0
	var rested := false
	var steps := 0
	var meals := 0
	var nature := 0.0
	var fest := ""
	var best_day := -1
	var best := -INF
	for d: Dictionary in days:
		var f: Dictionary = d["f"]
		if str(f["friend_meal"]) != "":
			suppers += 1
		if float(f.get("sleep_h", 0.0)) >= w("good_sleep_hours") and not bool(f.get("collapsed", false)):
			good_nights += 1
		rested = rested or bool(f.get("rested", false))
		steps += int(f["steps"])
		meals += int(f.get("meal_n", 0))
		nature += float(f["nature"])
		if str(f["festival"]) != "":
			fest = str(f["festival"])
		var sc: Dictionary = d["score"]
		var t := float(sc["body"]) + float(sc["mind"]) + float(sc["heart"])
		if t > best:
			best = t
			best_day = int(d["abs"])
	var n := maxi(1, days.size())
	var args := {"friend": _first(_top_friend()), "festival": s().festivals.name_of(fest) if fest != "" else "", "day": _day_name(best_day)}
	var picks: Array[String] = []
	if fest != "":
		picks.append("festival")
	if suppers >= 2:
		picks.append("suppers")
	if rested:
		picks.append("day_off")
	if good_nights * 4 >= n * 3:
		picks.append("slept")
	if meals >= n * 2:
		picks.append("meals")
	if nature >= w("nature_week_flat") * 0.5:
		picks.append("nature")
	if _window_contacts() >= tuning.integer("wellbeing.week_contacts") and args["friend"] != "":
		picks.append("people")
	if steps >= n * tuning.integer("wellbeing.active_steps"):
		picks.append("walks")
	for p: String in picks:
		if out.size() >= 2:
			break
		var l := pick("lookback", p, args)
		if l != "":
			out.append(l)
	if out.is_empty():
		var hard := _mean() < w("face_okay")
		var l := pick("lookback", "hard" if hard or best_day < 0 else "mixed", args)
		if l != "":
			out.append(l)
	return out


# --- the check-in page --------------------------------------------------------------------

## The check-in page: each thread's sky and a line or two in the ranger's
## words, which way things are heading, and a look ahead when slipping.
## Lines stay the same while the page is reread the same day.
var _checkin_day: int = -1
var _checkin: Dictionary = {}


func checkin() -> Dictionary:
	var g := s()
	var d := g.clock.absolute_day()
	if _checkin_day == d and not _checkin.is_empty():
		for th: String in THREADS:
			_checkin[th]["sky"] = sky_of(th)
		return _checkin
	_checkin_day = d
	var out := {}
	var friend := _top_friend()
	var args := {"friend": _first(friend), "day": _day_name(_last_meal_day()), "place": _last_nature_place(), "festival": _last_festival()}
	for th: String in THREADS:
		var lines: Array[String] = []
		for cue: String in _cues(th, friend):
			if lines.size() >= 2:
				break
			var l := pick("checkin", th + "." + cue, args)
			if l != "":
				lines.append(l)
		if lines.is_empty():
			var l := pick("checkin", th + ".fair", args)
			if l != "":
				lines.append(l)
		out[th] = {"sky": sky_of(th), "lines": lines}
	out["trend"] = pick("trend", trend())
	var ahead := _slipping()
	out["ahead"] = pick("ahead", ahead) if ahead != "" else ""
	# Phase 7c: what helped last time, when the ranger is tired or low.
	out["memory"] = s().people.memory_line() if s().people != null else ""
	_checkin = out
	return out


## What happened lately, for each thread, the most telling first.
func _cues(th: String, friend: String) -> Array[String]:
	var n := maxi(1, days.size())
	var good_nights := 0
	var short_nights := 0
	var regular := 0
	var meals := 0
	var steps := 0
	var chilled := 0
	var off := false
	var long_days := 0
	var nature := 0.0
	var friend_meals := 0
	var fest := false
	for d: Dictionary in days:
		var f: Dictionary = d["f"]
		if float(f.get("sleep_h", 8.0)) >= w("good_sleep_hours") and not bool(f.get("collapsed", false)):
			good_nights += 1
		else:
			short_nights += 1
		if bool(f.get("regular", false)):
			regular += 1
		meals += int(f.get("meal_n", 0))
		steps += int(f["steps"])
		chilled += int(f["chilled"])
		off = off or bool(f.get("rested", false))
		if float(f["worked"]) >= w("long_day_minutes"):
			long_days += 1
		nature += float(f["nature"])
		if str(f["friend_meal"]) != "":
			friend_meals += 1
		fest = fest or str(f["festival"]) != ""
	var out: Array[String] = []
	if days.is_empty():
		return out
	match th:
		"body":
			if short_nights * 2 > n:
				out.append("sleep_poor")
			# 0.10.7 (tracker #81): not on an evening after a proper supper,
			# when "beans from the tin, again" would read as tonight's.
			var today_meals: Dictionary = today["meals"]
			if meals < n * 2 and not today_meals.has("supper") and today_meals.size() < 2:
				out.append("meals_missed")
			if chilled >= n * tuning.integer("wellbeing.cold_steps"):
				out.append("cold")
			if good_nights * 4 >= n * 3:
				out.append("regular" if regular * 2 >= n else "sleep_good")
			if meals >= n * 3 - 1:
				out.append("meals_good")
			if steps >= n * tuning.integer("wellbeing.active_steps"):
				out.append("walked")
			elif steps < n * tuning.integer("wellbeing.idle_steps"):
				out.append("sat_around")
		"mind":
			if off:
				out.append("day_off")
			elif n >= 7 and s().clock.absolute_day() - started_day >= 7:
				out.append("no_day_off")
			if long_days * 2 > n:
				out.append("long_days")
			if nature >= w("nature_full_minutes") and _last_nature_place() != "":
				out.append("nature")
			elif nature < w("nature_full_minutes") * 0.25:
				out.append("no_nature")
		"heart":
			if fest:
				out.append("festival")
			if friend_meals > 0 and friend != "":
				out.append("friend_meal")
			if _window_contacts() >= tuning.integer("wellbeing.week_contacts") and friend != "":
				out.append("friends")
			elif _window_contacts() < tuning.integer("wellbeing.week_contacts"):
				out.append("quiet")
				if _missed_friend() != "":
					out.append("missing")
	return out


## What is slipping, for the look ahead: "meals", "sleep", "people", "rest" or "".
func _slipping() -> String:
	if days.size() < 3:
		return ""
	var recent := days.slice(days.size() - 3)
	var meals := 0
	var nights := 0
	for d: Dictionary in recent:
		meals += int(d["f"].get("meal_n", 0))
		if float(d["f"].get("sleep_h", 8.0)) < w("good_sleep_hours") or bool(d["f"].get("collapsed", false)):
			nights += 1
	if meals <= 3:
		return "meals"
	if nights >= 2:
		return "sleep"
	if _window_contacts() < tuning.integer("wellbeing.week_contacts") and s().clock.absolute_day() - started_day >= tuning.integer("wellbeing.grace_days"):
		return "people"
	if sky_of("mind") in ["cloudy", "drizzly", "stormy"] and not _off_in_window(false):
		return "rest"
	return ""


# --- the people the lines name -----------------------------------------------------------

func _first(person: String) -> String:
	if person == "" or not content.has("townsfolk", person):
		return ""
	return s().shops.first_name(person)


## The friend seen most in the last days (ties to the closer friend).
func _top_friend() -> String:
	var g := s()
	var count := {}
	for d: Dictionary in days:
		for p: String in d["f"]["contacts"]:
			count[p] = int(count.get(p, 0)) + int(d["f"]["contacts"][p])
	for p: String in today["contacts"]:
		count[p] = int(count.get(p, 0)) + int(today["contacts"][p])
	var best := ""
	var hi := -1.0
	for p: String in count:
		var v := float(count[p]) + float(g.town.hearts(p)) * 0.1 if content.has("townsfolk", p) else float(count[p])
		if v > hi:
			hi = v
			best = p
	return best


## A friend the ranger knows well and hasn't seen this week, or "".
func _missed_friend() -> String:
	var g := s()
	var seen := {}
	for d: Dictionary in days:
		for p: String in d["f"]["contacts"]:
			seen[p] = true
	var best := ""
	var hi := tuning.integer("wellbeing.friend_hearts") - 1
	for p: String in g.town.met:
		if seen.has(p) or not content.has("townsfolk", p):
			continue
		if g.town.hearts(p) > hi:
			hi = g.town.hearts(p)
			best = p
	return best


func _last_meal_day() -> int:
	for i in range(days.size() - 1, -1, -1):
		if int(days[i]["f"].get("meal_n", 0)) >= 2:
			return int(days[i]["abs"])
	return days[0]["abs"] if not days.is_empty() else -1


func _last_nature_place() -> String:
	for i in range(days.size() - 1, -1, -1):
		var p := str(days[i]["f"].get("nature_place", ""))
		if p != "":
			return p
	return ""


func _last_festival() -> String:
	for i in range(days.size() - 1, -1, -1):
		var p := str(days[i]["f"].get("festival", ""))
		if p != "":
			return s().festivals.name_of(p)
	return ""


func _day_name(abs_day: int) -> String:
	if abs_day < 0:
		return ""
	return content.text("day_" + Town.DAYS[posmod(abs_day, 7)])


# --- the lines --------------------------------------------------------------------------------

## A line for a kind and slot, filled in, that hasn't shown for two game
## weeks; "" when every one has (silence is allowed) or the slot has none.
## Lines whose blanks can't be filled are passed over.
func pick(kind: String, slot: String, args: Dictionary = {}, never_silent: bool = false) -> String:
	var g := s()
	var d := g.clock.absolute_day()
	var gap := tuning.integer("wellbeing.repeat_days")
	if kind == "journal":
		gap = tuning.integer("wellbeing.journal_repeat_days")
	var fits: Array = []
	var spare: Array = []
	for r: Dictionary in content.rows("wellbeing_lines"):
		if str(r["kind"]) != kind or str(r["slot"]) != slot:
			continue
		var t := str(r["text"])
		var ok := true
		for k: String in ["friend", "day", "place", "festival", "meal"]:
			if t.contains("{" + k + "}") and str(args.get(k, "")) == "":
				ok = false
		if not ok:
			continue
		if lines_used.has(str(r["id"])) and d - int(lines_used[str(r["id"])]) < gap:
			spare.append(r)
			continue
		fits.append(r)
	if fits.is_empty() and never_silent and not spare.is_empty():
		spare.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(lines_used.get(str(a["id"]), 0)) < int(lines_used.get(str(b["id"]), 0)))
		fits = [spare[0]]
	if fits.is_empty():
		return ""
	var r: Dictionary = fits[_rng.randi_range(0, fits.size() - 1)]
	lines_used[str(r["id"])] = d
	return content.fill(str(r["text"]).format(args))


# --- debugging ---------------------------------------------------------------------------------

func debug_text() -> String:
	var parts: Array[String] = []
	for th: String in THREADS:
		parts.append("%s %.2f %s" % [th, float(values[th]), sky_of(th)])
	return ContentDB.lab("lab_wellbeing_line") % [
		mode + ("->" + pending_mode if pending_mode != "" else ""), face, off_day, " (today)" if is_day_off() else "", int(fresh_left), work_mult(), energy_mult(), days.size()] + "\n" + "  ".join(parts)


func debug_set_thread(thread: String, v: float) -> void:
	values[thread] = clampf(v, -1.0, 1.0)
	face = face_for(_mean())
	s().needs.set_cap_mult(energy_mult())
	face_changed.emit(face, false)


## Phase 7b: the last week all low days, so the next mornings are low.
func debug_low_spell() -> void:
	var d := s().clock.absolute_day()
	days = []
	for i in 7:
		days.append({"abs": d - 7 + i, "score": {"body": -1.0, "mind": -1.0, "heart": -1.0}, "f": _fresh_today()})
	_compute({})
	face_changed.emit(face, true)


func debug_slow_day() -> void:
	slow_day = s().clock.absolute_day()


func debug_mode_now(m: String) -> void:
	if not m in MODES:
		return
	mode = m
	pending_mode = ""
	if m == "full":
		started_day = s().clock.absolute_day()
		_reset_values()
	s().needs.set_cap_mult(energy_mult())
	face_changed.emit(face, false)


func debug_day_off_today(on: bool) -> void:
	var g := s()
	var was := is_day_off()
	off_day = g.clock.absolute_day() if on else -1
	if was and not is_day_off():
		g.jobs.release_held()
		g.park.reopen_today()
	elif not was and is_day_off():
		g.park.close_today()


# --- saving ------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"mode": mode, "pending_mode": pending_mode, "usual_day_off": usual_day_off, "week_choice": week_choice,
		"favorite_season": favorite_season, "off_day": off_day, "week_start": week_start, "started_day": started_day,
		"switched_on": switched_on, "intention": intention, "weekly_due": weekly_due, "weeks_shown": weeks_shown.keys(),
		"days": days.duplicate(true), "today": today.duplicate(true), "values": values.duplicate(), "face": face,
		"mean_history": mean_history.duplicate(true), "pending_sleep": pending_sleep.duplicate(), "bedtimes": bedtimes.duplicate(),
		"fresh_left": fresh_left, "work_carry": work_carry, "lines_used": lines_used.duplicate(), "quotes_used": quotes_used.duplicate(),
		"fed_until": fed_until, "low_streak": low_streak, "warned": warned, "slow_day": slow_day,
		"extra_off": extra_off, "days_off_taken": days_off_taken, "days_off_year": days_off_year, "year_of_days": _year_of_days,
	}


## A save from before Phase 7 has none of it: Just the job, as it played.
func from_dict(d: Dictionary) -> void:
	var g := s()
	_rng.seed = g.seed_value + 7 + g.clock.absolute_day()
	if d.is_empty():
		new_game("job")
		return
	mode = str(d.get("mode", "job"))
	if not mode in MODES:
		mode = "job"
	pending_mode = str(d.get("pending_mode", ""))
	usual_day_off = int(d.get("usual_day_off", tuning.integer("wellbeing.default_day_off")))
	week_choice = int(d.get("week_choice", -1))
	favorite_season = int(d.get("favorite_season", -1))
	off_day = int(d.get("off_day", -1))
	week_start = int(d.get("week_start", g.clock.absolute_day() - g.clock.weekday()))
	started_day = int(d.get("started_day", 0))
	switched_on = bool(d.get("switched_on", false))
	switched_off = false
	intention = str(d.get("intention", ""))
	weekly_due = bool(d.get("weekly_due", false))
	weeks_shown = {}
	for k: Variant in d.get("weeks_shown", []):
		weeks_shown[int(k)] = true
	days = []
	for e: Dictionary in d.get("days", []):
		days.append(_int_keys(e))
	today = _fresh_today()
	today.merge(d.get("today", {}), true)
	for k: String in ["steps", "chilled", "town_steps", "exercise"]:
		today[k] = int(today[k])
	today["pleasures"] = _int_values(today["pleasures"])
	today["contacts"] = _int_values(today["contacts"])
	today["meals"] = (today["meals"] as Dictionary).duplicate()
	values = {}
	for th: String in THREADS:
		values[th] = float((d.get("values", {}) as Dictionary).get(th, tuning.num("wellbeing.start_level")))
	face = str(d.get("face", face_for(_mean())))
	mean_history = []
	for e: Array in d.get("mean_history", []):
		mean_history.append([int(e[0]), float(e[1])])
	pending_sleep = (d.get("pending_sleep", {}) as Dictionary).duplicate()
	bedtimes = []
	for b: Variant in d.get("bedtimes", []):
		bedtimes.append(int(b))
	fresh_left = float(d.get("fresh_left", 0.0))
	work_carry = float(d.get("work_carry", 0.0))
	lines_used = {}
	for k: String in d.get("lines_used", {}):
		lines_used[k] = int(d["lines_used"][k])
	quotes_used = {}
	for k: String in d.get("quotes_used", {}):
		quotes_used[k] = int(d["quotes_used"][k])
	fed_until = int(d.get("fed_until", -1))
	low_streak = int(d.get("low_streak", 0))
	warned = int(d.get("warned", 0))
	slow_day = int(d.get("slow_day", -99))
	extra_off = int(d.get("extra_off", -1))
	days_off_taken = int(d.get("days_off_taken", 0))
	days_off_year = int(d.get("days_off_year", 0))
	_year_of_days = int(d.get("year_of_days", 1))


## The energy limit Body gives, told to Needs (once a save is all in).
func apply_cap() -> void:
	s().needs.set_cap_mult(energy_mult())


func _int_keys(e: Dictionary) -> Dictionary:
	var out := e.duplicate(true)
	out["abs"] = int(out["abs"])
	var f: Dictionary = out.get("f", {})
	for k: String in ["steps", "chilled", "town_steps", "meal_n", "exercise"]:
		if f.has(k):
			f[k] = int(f[k])
	if f.has("pleasures"):
		f["pleasures"] = _int_values(f["pleasures"])
	if f.has("contacts"):
		f["contacts"] = _int_values(f["contacts"])
	return out


func _int_values(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		out[k] = int(d[k])
	return out


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## A line to be told on waking.
func add_morning_line(line: String) -> void:
	morning_lines.append(line)


## The waking lines, taken (they are told once).
func take_morning_lines() -> Array:
	var out := morning_lines
	morning_lines = []
	return out


## Phase 7c: the Chief gives an extra day off, on that day.
func set_extra_off(day: int) -> void:
	extra_off = day


## A new season: no days off taken yet.
func reset_days_off() -> void:
	days_off_taken = 0


## Today's journal page is written.
func mark_journal_written() -> void:
	today["journal"] = true
