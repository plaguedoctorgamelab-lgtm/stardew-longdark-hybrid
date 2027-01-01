class_name Surveys
extends RefCounted
## Surveys and mapping (O3c piece c1, from GameSession): surveying from a
## tower or lookout, and what the map knows.

signal survey_changed(active: bool, progress: float)
## A survey finished: the map opens so the ranger sees what was drawn.
signal survey_finished

var _s: WeakRef
## The game, held weakly as Park and Vehicles hold it, so it can be freed.
var g: GameSession:
	get:
		return null if _s == null else _s.get_ref()
var content: ContentDB
var tuning: Tuning
var world: WorldData
var survey_steps_left: int = 0
var _begun_at: float = 0.0   # how far into ten minutes it began (clock.step_share)


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	world = session.world


## Whether the map may show a landmark's rough hint: always, unless the hint
## is a rumor the ranger has not yet heard, its region is closed, or what it
## hints at is over with (until).
func hint_known(landmark_id: String) -> bool:
	var h: Dictionary = content.row("landmarks", landmark_id).get("hint", {})
	if not g.regions.may_show(landmark_id):
		return false
	return not bool(h.get("rumor", false)) or g.rumors.has(landmark_id)


func _survey_total_steps() -> int:
	return maxi(1, ceili(g.skills.value("survey_minutes", tuning.num("map.survey_minutes")) / g.clock.step_minutes()))


## True inside a repaired fire tower, where the cab looks out over the forest.
func in_tower() -> bool:
	return g.place.in_building() and content.row("structures", g.place.building())["kind"] == "tower"


## Returns "" if surveying is possible now, or the text id saying why not.
func _survey_conditions_ok() -> String:
	if g.place.in_building() and not in_tower():
		return "msg_survey_weather"
	if not (g.backpack.has("map") and g.backpack.find_family("compass") >= 0):
		return "msg_survey_need_tools"
	if g.is_night():
		# Surveying 4: dawn and dusk are light enough.
		var dusk := Daylight.night_amount(tuning, g.clock.season_name(), g.clock.minute) < 1.0
		if not (dusk and g.skills.flag("survey_twilight")):
			return "msg_survey_dark"
	if not bool(g.weather_row().get("survey", false)):
		if not (g.current_weather() == "rain" and g.skills.flag("survey_rain")):
			return "msg_survey_weather"
	return ""


func start_survey() -> bool:
	if g.home_life._day_off_refuses():
		return false
	var why := _survey_conditions_ok()
	if why != "":
		g.tell(content.text(why))
		return false
	survey_steps_left = _survey_total_steps()
	begin_share()
	g.tell(content.text("msg_survey_start"))
	survey_changed.emit(true, 0.0)
	return true


func _cancel_survey() -> void:
	if survey_steps_left > 0:
		survey_steps_left = 0
		g.tell(content.text("msg_survey_cancelled"))
		survey_changed.emit(false, 0.0)


func survey_radius_here() -> float:
	var r := tuning.num("map.survey_radius")
	if in_tower():
		r = tuning.num("map.tower_radius")
	elif g.on_outlook():
		r = tuning.num("map.outlook_radius")
	elif on_lookout():
		r = tuning.num("map.lookout_radius")
	return g.skills.value("survey_radius", r)


## True at one of the lesser lookouts (the bridge, the pond beach): a site
## with a long view, where a survey reaches further than in the woods.
func on_lookout() -> bool:
	if g.place.in_building() or g.place.in_town():
		return false
	var spawns: Dictionary = world.meta.get("spawns", {})
	for id: String in tuning.value("map.lookouts"):
		if spawns.has(id):
			var p: Array = spawns[id]
			if g.place.park_pos().distance_to(Vector2(float(p[0]), float(p[1]))) <= tuning.num("map.lookout_reach_tiles"):
				return true
	return false


func _finish_survey() -> void:
	var outlook := g.on_outlook()
	var lookout := not outlook and on_lookout()
	var tower := in_tower()
	var at := g.door_front(g.place.building()) if tower else g.place.park_pos()
	g.map.reveal_circle(at, survey_radius_here())
	var action := "high_survey" if tower or outlook or lookout else "survey"
	g.needs.spend(tuning.num("energy.survey") * g.skills.energy_for(action))
	g.skills.act(action)
	g.tell(content.text("msg_tower_survey" if tower else ("msg_outlook_survey" if outlook else ("msg_lookout_survey" if lookout else "msg_survey_done"))))
	survey_changed.emit(false, 1.0)
	g._update_trace()
	g.jobs.event("survey", {"pos": at})
	survey_finished.emit()


func map_location(landmark_id: String) -> void:
	var row := content.row("landmarks", landmark_id)
	g.pastimes.moment("mapped", {"place": content.text(str(row["name"]))})
	g.jobs.see_landmark(landmark_id)
	var radius := float(row.get("reveal_radius", tuning.num("map.location_radius")))
	g.map.reveal_circle(world.landmark_pos(landmark_id), radius)
	g.map.mark_landmark(landmark_id)
	g.jobs.mark_dirty()
	g.needs.spend(tuning.num("energy.map_location") * g.skills.energy_for("map_location"))
	g.skills.act("map_location")
	g.tell(content.text("msg_map_location", {"name": content.text(row["name"])}))
	g.home_life.work_minutes(tuning.integer("map.location_minutes"))
	g._update_trace()
	g.rest._check_collapse()


## No survey under way (a new game, a load, a collapse).
func stop() -> void:
	survey_steps_left = 0


## A survey begins part of the way into ten minutes: its bar counts from there.
func begin_share() -> void:
	_begun_at = g.clock.step_share()


## How much of the survey is done, 0 to 1, moment by moment (#289).
func progress() -> float:
	var total := float(_survey_total_steps())
	var gone := total - float(survey_steps_left) + g.clock.step_share() - _begun_at
	return clampf(gone / (total - _begun_at), 0.0, 1.0)


## Each ten minutes: a survey under way goes on a step, or stops if the
## conditions no longer allow it.
func step() -> void:
	if survey_steps_left <= 0:
		return
	if not _survey_conditions_ok().is_empty():
		_cancel_survey()
		return
	survey_steps_left -= 1
	survey_changed.emit(survey_steps_left > 0, progress())
	if survey_steps_left == 0:
		_finish_survey()
