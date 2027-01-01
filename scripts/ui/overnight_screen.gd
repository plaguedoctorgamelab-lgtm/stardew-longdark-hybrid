class_name OvernightScreen
extends Control
## The Polish Pass: the night between two days. The room darkens, a picture
## for that night's weather comes up, dawn comes up over it, and any key ends
## it. Passing out has a shorter one, dark at once and with no dawn.
##
## Apart from FirstNightScreen because that one plays once, is about something
## else and waits for a key; this one runs by itself, every night. The rules
## are Rest's: pass_night() once it is dark, after_night() when it is over.

signal dark      # nothing of the room shows: the night may pass
signal closed

const VIEW := Vector2(480, 270)

var session: GameSession
var picture: String = ""
var weather: String = ""     # that night's, for its picture and its sound
var _kind: String = "sleep"
var _t: float = 0.0
var _moon: int = -1          # its phase, or -1 for none
var _dark: bool = false
var _camp: bool = false      # out in the bedroll, not in a room with a window
var _dawns: bool = false     # known once the night has passed: the morning's weather
var _pic: TextureRect
var _dawn: TextureRect
var _sky: Control


func setup(s: GameSession) -> void:
	session = s
	size = VIEW
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = VIEW
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	_pic = _full_picture()
	_sky = Control.new()
	_sky.size = VIEW
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.draw.connect(_draw_sky)
	_pic.add_child(_sky)
	_dawn = _full_picture()
	_dawn.texture = Art.texture("vig_night_dawn")
	dark.connect(s.rest.pass_night)


func _full_picture() -> TextureRect:
	var r := TextureRect.new()
	r.size = VIEW
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## The night's picture for a weather: past the window, or round the ranger's
## own fire for a night in the bedroll (tracker #217).
static func picture_for(w: String, camp: bool = false) -> String:
	if camp:
		if w in ["rain", "storm"]:
			return "vig_camp_rain"
		return "vig_campfire" if w == "clear" else ("vig_camp_snow" if w in ["snow", "blizzard"] else "vig_camp_gray")
	if w in ["rain", "storm"]:
		return "vig_night_rain"
	if w in ["snow", "blizzard"]:
		return "vig_night_snow"
	return "vig_night_clear" if w == "clear" else "vig_night_gray"


## Whether the pink dawn comes up: only over a clear night before a clear
## morning, so a night never shows two kinds of weather. It is the window's.
static func dawn_shows(night: String, morning: String, camp: bool) -> bool:
	return night == "clear" and morning == "clear" and not camp


## "sleep" or "collapse" (Rest.night_due).
func open_night(kind: String) -> void:
	_kind = kind
	weather = session.current_weather()
	_camp = session.rest.night_outdoors()
	picture = picture_for(weather, _camp)
	_pic.texture = Art.texture(picture)
	_moon = session.creatures.moon_phase() if weather == "clear" and not _camp else -1
	_dawns = false
	_t = 0.0
	_dark = false
	visible = true
	advance(0.0)


func _secs(key: String) -> float:
	return session.tuning.num("overnight.%s.%s" % [_kind, key])


func _process(delta: float) -> void:
	if visible:
		advance(delta)


## The night goes on by so many seconds.
func advance(delta: float) -> void:
	_t += delta
	var dark_at := _secs("darken")
	var lit := clampf((_t - dark_at) / _secs("rise"), 0.0, 1.0)
	_pic.modulate = Color(lit, lit, lit)
	_dawn.modulate.a = clampf((_t - _secs("dawn_at")) / _secs("dawn"), 0.0, 1.0) if _dawns and _secs("dawn") > 0.0 else 0.0
	_sky.queue_redraw()
	if _t < dark_at:
		modulate.a = _t / dark_at
		return
	if not _dark:
		_dark = true
		dark.emit()
		_dawns = dawn_shows(weather, session.current_weather(), _camp)
	modulate.a = 1.0 - clampf((_t - _secs("fade_at")) / _secs("fade"), 0.0, 1.0)
	if _t >= _secs("fade_at") + _secs("fade"):
		finish()


## Any key ends it: the night passes if it hadn't, and the picture fades.
func handle(event: InputEvent) -> bool:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		if event.is_pressed() and not event.is_echo() and _t < _secs("fade_at"):
			_t = _secs("fade_at")
			advance(0.0)
	return true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		handle(event)
		accept_event()


func finish() -> void:
	visible = false
	closed.emit()


## The moon in its phase, and the rain or the snow falling past the window.
func _draw_sky() -> void:
	var t := session.tuning
	if _moon >= 0 and Art.has_picture("hud_moon"):
		var strip := Art.texture("hud_moon")
		var px := float(strip.get_height())
		var at: Array = t.value("overnight.moon_at")
		_sky.draw_texture_rect_region(strip, Rect2(Vector2(at[0], at[1]), Vector2.ONE * t.num("overnight.moon_px")), Rect2(_moon * px, 0, px, px))
	if weather in ["rain", "storm"]:
		_draw_falling(t.integer("overnight.rain_drops"), t.value("overnight.rain_fall"), Vector2(2, 8), Color(0.65, 0.75, 0.9, 0.35))
	elif weather in ["snow", "blizzard"]:
		_draw_falling(t.integer("overnight.snow_flakes"), t.value("overnight.snow_fall"), Vector2(2, 2), Color(1, 1, 1, 0.7))


func _draw_falling(n: int, fall: Array, drop: Vector2, ink: Color) -> void:
	var pane := _pane()
	var panes: Array = session.tuning.value("overnight.panes")
	for i in n:
		var from := Vector2(absi(hash(i)) % int(pane.size.x), absi(hash(-i)) % int(pane.size.y))
		var p := (from + Vector2(fall[0], fall[1]) * _t).posmodv(pane.size)
		var at := Rect2((pane.position + p).round(), drop)
		if _camp or panes.any(func(a: Array) -> bool: return Rect2(a[0], a[1], a[2], a[3]).encloses(at)):
			_sky.draw_rect(at, ink)


## The window in the picture, on the screen; at camp, all of it.
func _pane() -> Rect2:
	if _camp:
		return Rect2(Vector2.ZERO, VIEW)
	var a: Array = session.tuning.value("overnight.window")
	return Rect2(a[0], a[1], a[2], a[3])
