class_name Rest
extends RefCounted
## Collapse, rescue and sleep (O3c piece c2, from GameSession): passing out
## and being carried to a bed, the fee, going to sleep, the evening page and
## the morning's lines.

## The ranger passed out: what happened, for the notice.
signal collapsed(text: String)
## Phase 7b: the evening page, before bed (the game shows it).
signal evening_journal
## The Polish Pass: the night between days is to be shown. "sleep": the screen
## calls pass_night() once the room is dark, "collapse": the night has passed
## already. Either way it calls after_night() when it is over.
signal night_due(kind: String)

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var collapse_count: int = 0
var _collapsing: bool = false
var last_collapse_cause: String = ""   # why the ranger last passed out
var _sleep_after_journal: String = ""
var _sleep_after_radio: String = ""       # bed waits for the Chief's good night
var _night: String = ""                   # "sleep", "camp_sleep" or "collapse" while a night is shown
var _slept: bool = false                  # that night has passed
var _told: Callable = Callable()          # what the morning has to say, once the night is over


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## A game begins or is loaded: nothing waits from the one before.
func clear_waiting() -> void:
	_sleep_after_journal = ""
	_sleep_after_radio = ""
	_night = ""
	_slept = false
	_told = Callable()


## After the evening page: the lines chosen are written, then bed.
func finish_evening(lines: Array) -> void:
	g.pastimes.write(lines)
	var kind := _sleep_after_journal
	_sleep_after_journal = ""
	turn_in(kind)


## To sleep, in a bed or at camp: the night is shown if anything shows it.
## The first night has a picture of its own.
func turn_in(kind: String) -> void:
	if kind == "":
		return
	if night_due.get_connections().is_empty() or g.first.night_waits():
		_sleep_now(kind)
		return
	_night = kind
	_slept = false
	night_due.emit("sleep")


func _sleep_now(kind: String) -> void:
	if kind == "camp_sleep":
		g.camping.camp_sleep()
	else:
		sleep()


## The night being shown is one in the bedroll.
func night_outdoors() -> bool:
	return _night == "camp_sleep"


## The room is dark: the night passes, once.
func pass_night() -> void:
	if _night in ["sleep", "camp_sleep"] and not _slept:
		_slept = true
		_sleep_now(_night)


## The night is over: the morning says what it has to.
func after_night() -> void:
	pass_night()
	_night = ""
	var told := _told
	_told = Callable()
	if told.is_valid():
		told.call()


## A note or the radio was read: bed, if it waited for that.
func after_reading() -> void:
	var kind := _sleep_after_radio
	_sleep_after_radio = ""
	_go_to_bed(kind)


## The evening journal first when it's due, then sleep.
func _go_to_bed(kind: String) -> void:
	if kind == "":
		return
	if evening_journal.get_connections().size() > 0 and g.pastimes.journal_due():
		_sleep_after_journal = kind
		evening_journal.emit()
	else:
		turn_in(kind)


## Each step: midnight and one o'clock are said, before the day ends.
func warn_hour() -> void:
	var at: Array = tuning.value("collapse.late_warnings")
	for i in at.size():
		if g.clock.minute == int(at[i]):
			_warn(content.text("msg_warn_late_%d" % (i + 1), {"time": GameClock.time_of(tuning.integer("time.day_end_minute"))}))


## Energy or warmth is running low (Needs says when).
func warn_need(which: String, level: int) -> void:
	# With a bedroll and firewood in the pack, the way out is right there.
	if which == "warmth" and level == 1 and g.camping.could_light_fire():
		_warn(content.text("msg_warn_warmth_fire"))
		return
	_warn(content.text("msg_warn_%s_%d" % [which, level]))


func _warn(line: String) -> void:
	g.tell(line)
	g.pastimes.warn(line)


func _check_collapse() -> void:
	if _collapsing:
		return
	if g.needs.energy <= 0.0 or g.needs.warmth <= 0.0 or g.clock.is_day_over():
		collapse()


## Which bed the ranger is carried to: the station, or the repaired cabin if
## that is nearer.
func nearest_bed() -> String:
	var here := g.place.park_pos()
	if g.place.in_town():
		here = g.visit.gate_front()
	elif g.place.in_building():
		var dt := g.door_tile_of(g.place.building())
		here = Vector2(float(dt.x) + 0.5, float(dt.y) + 1.0)
	var best := ""
	var best_d := INF
	for r: Dictionary in content.rows("structures"):
		var id: String = r["id"]
		if not r.get("has_bed", false) or not g.structures.is_open(id) or g.park_work.bed_taken(id) or g.regions.flooded(id):
			continue
		var p: Dictionary = world.structure_placement(id)
		var d := here.distance_to(Vector2(float(p["door"][0]) + 0.5, float(p["door"][1]) + 1.0))
		if d < best_d:
			best_d = d
			best = id
	return best


## Why the ranger is about to collapse: "warmth", "energy" or "late" (out
## past the end of the day). Cold is told first: it is the likelier killer.
func collapse_cause() -> String:
	if g.needs.warmth <= 0.0:
		return "warmth"
	if g.needs.energy <= 0.0:
		return "energy"
	return "late"


func collapse() -> void:
	var cause := collapse_cause()
	last_collapse_cause = cause
	_collapsing = true
	collapse_count += 1
	_night = "" if night_due.get_connections().is_empty() else "collapse"
	if _night != "":
		night_due.emit("collapse")
	g.surveys.stop()
	g.pending_confirm = ""
	# 0.10.29 (tracker #142): passing out in town, the ranger is carried home
	# through the gate, to the park's nearest bed. The bed comes before the
	# night passes, as it does for a ranger who goes to bed.
	if g.place.in_town():
		g.talking.cancel_talk()
	var bed := nearest_bed()
	_put_in_bed(bed)
	g.wellbeing.on_sleep(g.wellbeing.place_of_bed(bed), true)
	g.clock.start_next_day(tuning.integer("collapse.wake_minute"))
	wake_with(g.needs.max_energy() * tuning.num("energy.collapse_wake_fraction"), g.needs.max_warmth())
	_collapsing = false
	var kind: String = content.row("structures", bed)["kind"]
	var text := content.text({"cabin": "msg_rescue_cabin", "tower": "msg_rescue_tower"}.get(kind, "msg_rescue_station"))
	# Say plainly why it happened and what to do next time (tracker #6).
	var rescued := text
	text = content.text("msg_collapse_why_" + cause) + " " + content.text("msg_collapse_tip_" + cause, {"time": GameClock.time_of(tuning.integer("time.day_end_minute"))}) + "\n\n" + text
	var fee := rescue_fee()
	if fee > 0:
		g.park.money.spend(g.clock.absolute_day(), "rescue", fee)
		text += " " + content.text("msg_rescue_fee", {"n": fee})
	var woke := wake_lines()
	woke.append_array(take_morning_lines())
	g.save_game()
	var tell := func() -> void:
		collapsed.emit(text if woke.is_empty() else text + "\n\n" + "\n".join(woke))
		# The line over the item bar stays short: the note has the rest.
		g.tell(rescued)
	if _night == "":
		tell.call()
	else:
		_told = tell


## A rescue costs a share of the wallet, up to a most; nothing from an empty one.
func rescue_fee() -> int:
	return mini(floori(g.park.money.wallet * tuning.num("money.rescue_share")), tuning.integer("money.rescue_most"))


func _put_in_bed(structure_id: String) -> void:
	var layout: InteriorLayout = g.interiors[structure_id]
	var bed := layout.find("bed")
	var r := layout.furniture_rect(bed)
	var beside := g.place.clear_spot(layout, Vector2(r.end.x + 0.5, r.position.y + 1.0))
	g.place.travel({"map": structure_id, "pos": beside, "facing": GameSession.FACING_DOWN}, "rescue")


func request_sleep() -> void:
	if g.regions.flooded(g.place.building()):
		g.tell(content.text("rs_bed_wet"))
		return
	g.pending_confirm = "sleep"
	g.ask_confirm("sleep", content.text("msg_sleep_confirm"))


## Bed or bedroll: the first day's good night, the evening journal, then sleep.
func _cf_sleep(q: Dictionary, yes: bool) -> void:
	if not yes:
		return
	if q["kind"] == "sleep" and g.first.goodnight():
		_sleep_after_radio = q["kind"]
	else:
		_go_to_bed(q["kind"])


func sleep() -> void:
	g.log_event("sleep", g.place.building())
	g.year.on_sleep(g.place.building())
	g.wellbeing.on_sleep(g.wellbeing.place_of_bed(g.place.building()))
	g.clock.start_next_day(tuning.integer("time.day_start_minute"))
	wake_with(g.needs.max_energy() * tuning.num("energy.bed_wake_fraction"), g.needs.max_warmth())
	var woke := wake_lines()
	g.save_game()
	g.tell(content.text("msg_saved"))
	if not g.first.on_sleep(woke):
		_tell_morning(woke)


## Waking with this much, wherever the ranger slept: less without a proper
## meal the day before, and the morning says so, kindly.
func wake_with(energy: float, warmth: float) -> void:
	var day := g.clock.absolute_day()
	if g.needs.wake(energy, warmth, day <= tuning.integer("energy.unfed.forgiven_mornings")):
		g.wellbeing.add_morning_line(content.text("rest_woke_hungry_tin" if g.food.larder_kept() else "rest_woke_hungry"))


## The wake-up note. Phase 7's morning line alone goes over the item bar,
## so an ordinary morning needs no key press.
func _tell_morning(woke: PackedStringArray) -> void:
	if _night != "":
		_told = _tell_morning.bind(woke)
		return
	var wb := take_morning_lines()
	if woke.is_empty():
		if not wb.is_empty():
			g.tell(" ".join(wb))
		return
	woke.append_array(wb)
	if not woke.is_empty():
		g.show_note("\n".join(woke))


## Phase 7's lines for this morning, once.
func take_morning_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for l: String in g.wellbeing.take_morning_lines():
		if l != "":
			out.append(l)
	return out


## The level-ups since the ranger last slept, one line each (with the perk a
## level brings), told on waking. A skill that has reached its specialty level
## is offered its choice once, when the wake-up note closes.
func wake_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for e: Array in g.pending_wake:
		var id: String = e[0]
		var l := int(e[1])
		lines.append(content.text("msg_skill_level", {"skill": g.skills._skill_name(id), "level": l}))
		var p := g.skills.perk_at(id, l)
		if not p.is_empty():
			lines.append(content.text("msg_skill_perk", {"perk": content.text(p["text"])}))
	g.pending_wake = []
	for id in g.skills.waiting():
		if not g.skills.offered.has(id):
			g.wake_offer = true
	lines.append_array(g.park.take_morning_lines())
	return lines


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var cf := g.confirms
	cf.add("sleep", "clock", _cf_sleep)
	cf.add("camp_sleep", "camp", _cf_sleep)
