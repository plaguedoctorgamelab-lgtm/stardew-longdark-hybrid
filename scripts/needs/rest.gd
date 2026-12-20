class_name Rest
extends RefCounted
## Collapse, rescue and sleep (O3c piece c2, from GameSession): passing out
## and being carried to a bed, the fee, going to sleep, the evening page and
## the morning's lines.

## The ranger passed out: what happened, for the notice.
signal collapsed(text: String)
## Phase 7b: the evening page, before bed (the game shows it).
signal evening_journal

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


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## After the evening page: the lines chosen are written, then bed.
func finish_evening(lines: Array) -> void:
	g.pastimes.write(lines)
	var kind := _sleep_after_journal
	_sleep_after_journal = ""
	if kind == "sleep":
		sleep()
	elif kind == "camp_sleep":
		g.camping.camp_sleep()


func _check_collapse() -> void:
	if _collapsing:
		return
	if g.needs.energy <= 0.0 or g.needs.warmth <= 0.0 or g.clock.is_day_over():
		collapse()


## Which bed the ranger is carried to: the station, or the repaired cabin if
## that is nearer.
func nearest_bed() -> String:
	var here := g.outdoor_pos
	if g.is_indoors():
		var dt := g.door_tile_of(g.location)
		here = Vector2(float(dt.x) + 0.5, float(dt.y) + 1.0)
	var best := ""
	var best_d := INF
	for r: Dictionary in content.rows("structures"):
		var id: String = r["id"]
		if not r.get("has_bed", false) or not g.structures.is_open(id) or g.park_work.bed_taken(id):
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
	g.surveys.stop()
	g.pending_confirm = ""
	# 0.10.29 (tracker #142): passing out in town, the ranger is carried home
	# through the gate: out of town first, so the bed is the park's nearest
	# and the screen isn't left drawing a town room around a park bed.
	if g.in_town:
		g.visit.cancel_talk()
		g.in_town = false
		g.town_inside = ""
		g.outdoor_pos = g.visit.gate_front()
		g._last_tile = Vector2i(-9999, -9999)
		g.town_moved(false)
	var bed := nearest_bed()
	g.wellbeing.on_sleep(g.wellbeing.place_of_bed(bed), true)
	g.clock.start_next_day(tuning.integer("collapse.wake_minute"))
	g.needs.set_values(g.needs.max_energy() * tuning.num("energy.collapse_wake_fraction"), g.needs.max_warmth())
	_put_in_bed(bed)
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
	collapsed.emit(text if woke.is_empty() else text + "\n\n" + "\n".join(woke))
	# The line over the item bar stays short: the note has the rest.
	g.tell(rescued)


## A rescue costs a share of the wallet, up to a most; nothing from an empty one.
func rescue_fee() -> int:
	return mini(floori(g.park.money.wallet * tuning.num("money.rescue_share")), tuning.integer("money.rescue_most"))


func _put_in_bed(structure_id: String) -> void:
	g.location = structure_id
	var layout: InteriorLayout = g.interiors[structure_id]
	var bed := layout.find("bed")
	var r := layout.furniture_rect(bed)
	g.interior_pos = g.clear_spot(layout, Vector2(r.end.x + 0.5, r.position.y + 1.0))
	g.facing = GameSession.FACING_DOWN
	g.room_changed()


func request_sleep() -> void:
	g.pending_confirm = "sleep"
	g.ask_confirm("sleep", content.text("msg_sleep_confirm"))


## Bed or bedroll: the evening journal first when it's due, then sleep.
func _cf_sleep(q: Dictionary, yes: bool) -> void:
	if not yes:
		return
	if evening_journal.get_connections().size() > 0 and g.pastimes.journal_due():
		_sleep_after_journal = q["kind"]
		evening_journal.emit()
	elif q["kind"] == "sleep":
		sleep()
	else:
		g.camping.camp_sleep()


func sleep() -> void:
	g.log_event("sleep", g.location)
	g.year.on_sleep(g.location)
	g.wellbeing.on_sleep(g.wellbeing.place_of_bed(g.location))
	g.clock.start_next_day(tuning.integer("time.day_start_minute"))
	g.needs.refill()
	var woke := wake_lines()
	g.save_game()
	g.tell(content.text("msg_saved"))
	if not g.first.on_sleep(woke):
		_tell_morning(woke)


## The wake-up note. Phase 7's morning line alone goes over the item bar,
## so an ordinary morning needs no key press.
func _tell_morning(woke: PackedStringArray) -> void:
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
	for l: String in g.wellbeing.morning_lines:
		if l != "":
			out.append(l)
	g.wellbeing.morning_lines = []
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
	lines.append_array(g.park.morning_lines)
	g.park.morning_lines = []
	return lines


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_answers() -> void:
	var cf := g.confirms
	cf.add("sleep", "clock", _cf_sleep)
	cf.add("camp_sleep", "camp", _cf_sleep)
