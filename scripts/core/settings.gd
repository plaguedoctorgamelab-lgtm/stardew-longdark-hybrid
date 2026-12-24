class_name Settings
extends RefCounted
## The player's own settings, kept on this computer for every game (not in a
## save): user://settings.json. The Options screen (Esc, then Options) sets
## them. For now one setting (tracker #7):
##   hover_tips  "first_week": the hover tips show for the first days of a
##               game (tuning ui.hover_tip_days), then stop;
##               "always", or "off".
##   fullscreen  true (the start, tracker #37): the game fills the screen,
##               drawn at the biggest whole-number scale that fits (4 times
##               on a 1920 x 1080 screen). F11 or Options switches it.

const PATH := "user://settings.json"
const HOVER_TIPS := ["first_week", "always", "off"]
const LOUDNESSES := ["music", "sound"]   # each a slider, 0 (off) to 1
## The four words the setting was kept as before it was a slider (0.11.69).
const OLD_LOUDNESS := {"off": 0.0, "low": 0.5, "medium": 0.75, "high": 1.0}
const SILENT := -80.0

static var values: Dictionary = {"hover_tips": "first_week", "show_pinned_job": true, "show_unlocks_on_map": true, "music": 0.75, "sound": 0.75, "motion": true, "weather_effects": true, "fullscreen": true}
static var _loaded: bool = false


static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		var tips := str((parsed as Dictionary).get("hover_tips", "first_week"))
		if HOVER_TIPS.has(tips):
			values["hover_tips"] = tips
		for k: String in LOUDNESSES:
			if (parsed as Dictionary).has(k):
				values[k] = loudness_from(parsed[k])
		for k in ["show_pinned_job", "show_unlocks_on_map", "motion", "weather_effects", "fullscreen"]:
			if (parsed as Dictionary).has(k):
				values[k] = bool(parsed[k])


static func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(values, " "))


static func hover_tips() -> String:
	load_once()
	return str(values["hover_tips"])


## Moves the hover tips setting on to the next choice, saves it and returns it.
static func next_hover_tips() -> String:
	load_once()
	var i := HOVER_TIPS.find(values["hover_tips"])
	values["hover_tips"] = HOVER_TIPS[(i + 1) % HOVER_TIPS.size()]
	save()
	return values["hover_tips"]


## How loud "music" or "sound" plays: 0 (off) to 1, as its slider stands.
static func loudness(key: String) -> float:
	load_once()
	return float(values[key])


static func set_loudness(key: String, share: float) -> void:
	load_once()
	values[key] = clampf(share, 0.0, 1.0)
	save()


## A loudness as a settings file holds it: a share, or one of the old words.
static func loudness_from(kept: Variant) -> float:
	if kept is String:
		return float(OLD_LOUDNESS.get(kept, OLD_LOUDNESS["medium"]))
	return clampf(float(kept), 0.0, 1.0)


## The slider's place in decibels, `top` at its far end. Cubed, so each
## step sounds about as big as the last. SILENT is off.
static func decibels(key: String, top: float) -> float:
	var share := loudness(key)
	return SILENT if share <= 0.0 else top + linear_to_db(share * share * share)


## An on/off setting (the jobs spec's "Show pinned job" and "Show unlocks
## on the map"; both on unless turned off).
static func flag(key: String) -> bool:
	load_once()
	return bool(values.get(key, true))


static func toggle(key: String) -> bool:
	load_once()
	values[key] = not flag(key)
	save()
	return bool(values[key])


## Whether hover tips show on this day of the game.
static func tips_showing(day: int, first_days: int) -> bool:
	match hover_tips():
		"always":
			return true
		"off":
			return false
	return day <= first_days


## Fills the screen or shows a window, as the setting says. A window is
## sized to the biggest whole-number scale of 480 x 270 that fits the
## screen's usable area, so it is never shrunk a step by its title bar.
static func apply_window() -> void:
	load_once()
	if DisplayServer.get_name() == "headless":
		return
	if flag("fullscreen"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var area := DisplayServer.screen_get_usable_rect()
	var k := maxi(1, mini(int((area.size.x - 16) / 480.0), int((area.size.y - 48) / 270.0)))
	var size := Vector2i(480 * k, 270 * k)
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)
