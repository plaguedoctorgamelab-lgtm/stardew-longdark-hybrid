class_name ReportBox
extends Control
## F9: a bug report, straight onto the tracker from the lab's builds, or as one
## file in Downloads from a friend's (DebugTools.friends). The screen is
## caught the moment F9 is pressed, before the box shows. One line says what
## happened, an optional second line adds notes, and Enter sends it with the
## game's state (day, time, weather, where, jobs) and a copy of the save.
## In the lab's builds a copy always stays in the game's user folder, under reports/, so nothing
## is lost when the tracker can't be reached.
##
## The tracker's address is DEFAULT_TRACKER, or the first line of
## user://tracker_address.txt when that file is there.

const W := 480.0
const H := 270.0
const DEFAULT_TRACKER := "http://192.168.50.209:8080"
const ADDRESS_FILE := "user://tracker_address.txt"
const REPORT_DIR := "user://reports"
const LOG_DIR := "user://logs"
const LOGS_KEPT := 2              # this run's log, and the last one's (a crash is in that)
const LOG_TAIL := 100000          # bytes kept of each
# Drawn like the area sign: a wood plate, cream letters, dark-brown outline.
const WOOD := Color8(128, 84, 50)
const WOOD_DARK := Color8(60, 36, 24)
const CREAM := Color8(252, 240, 214)
const FIELD := Color8(246, 232, 204)
const INK := Color8(40, 44, 60)

signal finished(text: String)

var session: GameSession
var _shot: Image
var _title: LineEdit
var _notes: LineEdit
var _status: Label
var _http: HTTPRequest
var _sending := false
var _local := ""
var folder := ""                  # where a friend's report goes; "" is Downloads


func setup(s: GameSession) -> void:
	session = s
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.1, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var plate := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.border_color = WOOD_DARK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	plate.add_theme_stylebox_override("panel", sb)
	plate.size = Vector2(300, 144)
	plate.position = Vector2((W - plate.size.x) / 2.0, 50)
	add_child(plate)
	plate.add_child(_label(_words("report_title") if DebugTools.friends else "Report to the tracker", 12, Vector2(0, 6), plate.size.x, true))
	plate.add_child(_label(_words("report_what"), 8, Vector2(14, 24), 200, false))
	_title = _field(Vector2(14, 36), plate.size.x - 28, 300)
	plate.add_child(_title)
	plate.add_child(_label(_words("report_notes"), 8, Vector2(14, 74), 260, false))
	_notes = _field(Vector2(14, 86), plate.size.x - 28, 1000)
	plate.add_child(_notes)
	_status = _label("", 8, Vector2(0, 124), plate.size.x, true)
	plate.add_child(_status)
	_title.text_submitted.connect(func(_t: String) -> void: _notes.grab_focus())
	_notes.text_submitted.connect(func(_t: String) -> void: _send())
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	_http.request_completed.connect(_on_sent)
	add_child(_http)
	visible = false


func _words(id: String, blanks: Dictionary = {}) -> String:
	return session.content.text(id, blanks)


func _label(text: String, size: int, pos: Vector2, width: float, centred: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, size + 4)
	if centred:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", CREAM)
	l.add_theme_color_override("font_outline_color", WOOD_DARK)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_font_size_override("font_size", size)
	return l


func _field(pos: Vector2, width: float, max_len: int) -> LineEdit:
	var e := LineEdit.new()
	e.position = pos
	e.size = Vector2(width, 16)
	e.max_length = max_len
	e.caret_blink = true
	e.add_theme_color_override("font_color", INK)
	e.add_theme_color_override("caret_color", INK)
	e.add_theme_font_size_override("font_size", 9)
	var sb := StyleBoxFlat.new()
	sb.bg_color = FIELD
	sb.border_color = WOOD_DARK
	sb.set_border_width_all(1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	for st: String in ["normal", "focus"]:
		e.add_theme_stylebox_override(st, sb)
	return e


## Catches the screen as it is now, then shows the box.
func open(viewport: Viewport) -> void:
	_shot = viewport.get_texture().get_image() if DisplayServer.get_name() != "headless" else null   # the tests have no picture
	_title.text = ""
	_notes.text = ""
	_status.text = _words("report_keys") if DebugTools.friends else "Enter: next line, then send.  Esc: cancel.  To: " + address()
	_sending = false
	visible = true
	_title.grab_focus.call_deferred()


func close(text: String = "") -> void:
	visible = false
	finished.emit(text)


static func address() -> String:
	if FileAccess.file_exists(ADDRESS_FILE):
		var line := FileAccess.get_file_as_string(ADDRESS_FILE).strip_edges().get_slice("\n", 0).strip_edges()
		if line != "":
			return line.trim_suffix("/")
	return DEFAULT_TRACKER


## What the game is doing right now, for the report.
static func state_of(g: GameSession, version: String) -> Dictionary:
	var where := ""
	var pos := g.place.park_pos()
	if g.place.in_town():
		where = "town" + (", in " + g.place.town_room() if g.place.town_room() != "" else ", outdoors")
	elif g.place.in_building():
		where = "inside " + g.place.building()
		pos = g.place.pos()
	else:
		where = (g.region_banner.name_of(g.region_banner.current) if g.region_banner.current != "" else "the park") + ", outdoors"
	var jobs: Array = []
	for k: String in g.jobs.order:
		if g.jobs.is_active(k):
			jobs.append(k)
	return {
		"version": version,
		"reported": Time.get_datetime_string_from_system(false, true),
		"ranger": g.ranger_name,
		"when": "Day %d %s, Year %d, %s" % [g.clock.day, g.clock.season_name(), g.clock.year, g.clock.time_text()],
		"weather": g.weather.current(g.clock.minute),
		"where": where,
		"tile": "%d, %d" % [floori(pos.x), floori(pos.y)],
		"pos": [pos.x, pos.y],
		"location": g.place.building(),
		"in_town": g.place.in_town(),
		"town_inside": g.place.town_room(),
		"facing": g.place.facing,
		"jobs": jobs,
		"fps": Engine.get_frames_per_second(),
		# Town Engine, the flag key: the last line and why it won, and the
		# guard report, for the lab to replay.
		"why": g.town.last_why if g.town != null else {},
		"guard": g.ledger.guard_log.slice(-20) if g.ledger != null else [],
		# 0.10.28: the last lines on screen and what became of each.
		"messages": g.message_log.slice(-30),
		"events": g.events.duplicate(true),
		"save": g.to_dict(),
	}


func _send() -> void:
	if _sending:
		return
	var title := _title.text.strip_edges()
	if title == "":
		_status.text = _words("report_empty")
		_title.grab_focus()
		return
	var st := state_of(session, str(ProjectSettings.get_setting("application/config/version", "")))
	var png := _shot.save_png_to_buffer() if _shot != null else PackedByteArray()
	if DebugTools.friends:
		var line := _save_for_friend(title, _notes.text.strip_edges(), st, png)
		if line != "":
			close(line)
		else:   # what they wrote stays, to try again
			_status.text = _words("msg_report_failed")
		return
	_local = _save_local(title, _notes.text.strip_edges(), st, png)
	var body := {"title": title, "notes": _notes.text.strip_edges(), "png": Marshalls.raw_to_base64(png), "state": st}
	_sending = true
	_status.text = "Sending..."
	var err := _http.request(address() + "/api/report", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		_on_sent(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())


## A friend's report: one zip with the picture, what happened, the state with
## the save and the last events, and the game's log. Nothing is sent. Returns
## the line for the screen, or "" if it couldn't be saved. Where Downloads
## can't be written it goes in the game's own reports folder.
func _save_for_friend(title: String, notes: String, st: Dictionary, png: PackedByteArray) -> String:
	var file := "Strange Ranger report %s.zip" % Time.get_datetime_string_from_system(false, true).replace(":", "-")
	var homes := [OS.get_environment("USERPROFILE"), OS.get_environment("HOME"), OS.get_executable_path().get_base_dir(), ProjectSettings.globalize_path("user://")]
	var parts := {
		"report.json": without_folders(JSON.stringify({"title": title, "notes": notes, "state": st}, " "), homes).to_utf8_buffer(),
		"log.txt": without_folders(_logs(), homes).to_utf8_buffer(),
	}
	if not png.is_empty():
		parts["shot.png"] = png
	var spare := ProjectSettings.globalize_path(REPORT_DIR)
	for dir: String in [folder if folder != "" else Screenshot.folder(), spare]:
		if dir == spare:
			DirAccess.make_dir_recursive_absolute(spare)
		if _zip(dir.path_join(file), parts):
			var downloads := dir == OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
			return _words("msg_report_saved" if downloads else "msg_report_saved_in", {"file": file, "folder": dir})
	return ""


## Writes the parts as one zip. Half a file is taken away again.
static func _zip(path: String, parts: Dictionary) -> bool:
	if not DirAccess.dir_exists_absolute(path.get_base_dir()):
		return false
	var z := ZIPPacker.new()
	if z.open(path) != OK:
		return false
	var ok := true
	for name: String in parts:
		ok = ok and z.start_file(name) == OK and z.write_file(parts[name]) == OK and z.close_file() == OK
	ok = z.close() == OK and ok
	if not ok:
		DirAccess.remove_absolute(path)
	return ok


## This run's log and the one before it, newest first, the end of each.
static func _logs() -> String:
	var paths: Array[String] = []
	for f in DirAccess.get_files_at(LOG_DIR):
		if f.ends_with(".log"):
			paths.append(LOG_DIR.path_join(f))
	paths.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	var out := PackedStringArray()
	for p in paths.slice(0, LOGS_KEPT):
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		f.seek(maxi(0, f.get_length() - LOG_TAIL))
		out.append("--- %s\n%s" % [p.get_file(), f.get_buffer(LOG_TAIL).get_string_from_utf8()])
	return "\n".join(out)


## The text without the folders it names on this computer, however their
## slashes are written.
static func without_folders(text: String, folders: Array) -> String:
	for f: String in folders:
		var plain := f.replace("\\", "/").trim_suffix("/")
		if plain.length() < 4:   # nothing, or a bare drive
			continue
		for way: String in [plain, plain.replace("/", "\\"), plain.replace("/", "\\\\")]:
			text = text.replacen(way, "~")
	return text


## Keeps a copy in user://reports/<date time>/: shot.png and report.json.
## Returns the folder's full path.
static func _save_local(title: String, notes: String, st: Dictionary, png: PackedByteArray) -> String:
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-")
	var dir := ProjectSettings.globalize_path(REPORT_DIR).path_join(stamp)
	DirAccess.make_dir_recursive_absolute(dir)
	if not png.is_empty():
		var f := FileAccess.open(dir.path_join("shot.png"), FileAccess.WRITE)
		if f != null:
			f.store_buffer(png)
			f.close()
	var j := FileAccess.open(dir.path_join("report.json"), FileAccess.WRITE)
	if j != null:
		j.store_string(JSON.stringify({"title": title, "notes": notes, "state": st}, " "))
		j.close()
	return dir


func _on_sent(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_sending = false
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var d: Variant = JSON.parse_string(body.get_string_from_utf8())
		var id := str(int((d as Dictionary).get("id", 0))) if d is Dictionary else "?"
		close("Sent to the tracker as #%s." % id)
	else:
		var why := "HTTP %d" % code if result == HTTPRequest.RESULT_SUCCESS else "error %d" % result
		close("Couldn't reach the tracker (%s), so the report is saved in %s. Add shot.png to the tracker by hand." % [why, _local])
