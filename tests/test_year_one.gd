extends RefCounted
## M0 step 5: the year-one simulation (TESTING_PLAN.md T8). Every M1
## overhaul must pass it (Mark, 17 Dec). See tests/support/year_sim.gd.


func test_a_year_runs_with_nothing_wrong(t: TestCase) -> void:
	for mode: String in ["job", "full"]:
		var sim := YearSim.new(2026, mode)
		var problems := sim.run()
		print("  year one (%s): %s" % [mode, JSON.stringify(sim.record)])
		t.equal(int(sim.record["days"]), 112, "%s: a whole year of days" % mode)
		t.equal(sim.s.clock.year, 2, "%s: spring of year two" % mode)
		t.equal(int(sim.record["round_trips"]), 4, "%s: the save round-tripped at each season's end" % mode)
		t.equal((sim.record["festivals"] as Array).size(), sim.s.content.rows("festivals").size(), "%s: every festival was on its day" % mode)
		# M0 step 6 (Mark, 18 Dec): aurora nights and calendar events.
		var auroras: Array = sim.record["auroras"]
		var per: Array = sim.s.tuning.value("aurora.per_year")
		t.check(auroras.size() >= int(per[0]) and auroras.size() <= int(per[1]), "%s: %d aurora nights, each seen after dusk (%s)" % [mode, auroras.size(), auroras])
		t.check(auroras.has("winter"), "%s: one of them in winter" % mode)
		var dated := sim.s.content.rows("calendar_events").filter(func(r: Dictionary) -> bool: return r.has("season"))
		t.equal((sim.record["events"] as Array).size(), dated.size(), "%s: every dated calendar event came on its day (%s)" % [mode, sim.record["events"]])
		t.equal(problems.size(), 0, "%s: no problems: %s" % [mode, problems.slice(0, 8)])
		_report(mode, sim, problems)


## The last result, for the status page (tracker_data is local, not in git).
func _report(mode: String, sim: YearSim, problems: Array[String]) -> void:
	var path := ProjectSettings.globalize_path("res://tracker_data/last_year_sim.json")
	var all := {}
	if FileAccess.file_exists(path):
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(path)) == OK and typeof(j.data) == TYPE_DICTIONARY:
			all = j.data
	var rec: Dictionary = sim.record.duplicate(true)
	rec["ok"] = problems.is_empty() and int(rec["days"]) == 112
	rec["first_problems"] = problems.slice(0, 5)
	rec["finished"] = Time.get_datetime_string_from_system(false, true)
	all[mode] = rec
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(all, " "))


## The sim is only worth its pass if it fails when something is wrong: three
## faults planted on purpose, each must be caught.
func test_the_year_sim_catches_planted_faults(t: TestCase) -> void:
	var sim := YearSim.new(7, "job")
	sim.run(1)
	# A day lost without sleeping.
	sim.s.clock.start_next_day()
	sim.run(1)
	t.check(sim.problems.any(func(p: String) -> bool: return p.contains("the clock went")), "a jump in the clock is caught: %s" % [sim.problems.slice(0, 2)])
	# Snow in summer.
	sim = YearSim.new(7, "job")
	sim.s.clock.season = 1
	sim.s.clock.day = 10
	sim.s.weather.today = ["snow", "snow", "snow"] as Array[String]
	sim._last_abs = sim._abs_minute()
	sim.s.process(sim.s.tuning.num("time.real_seconds_per_step"))
	sim._check_step()
	t.check(sim.problems.any(func(p: String) -> bool: return p.contains("snow weather in summer")), "snow in summer is caught: %s" % [sim.problems.slice(0, 2)])
	# A save that forgets something on loading.
	sim = YearSim.new(7, "job")
	var one: Dictionary = JSON.parse_string(JSON.stringify(sim.s.to_dict()))
	var two: Dictionary = one.duplicate(true)
	(two["park"] as Dictionary)["deliver_to"] = "charcoal_kiln"
	t.check(YearSim.first_difference(one, two).contains("park.deliver_to"), "a value lost on loading is caught and named: %s" % YearSim.first_difference(one, two))
