class_name FirstSceneScreen
extends FirstNightScreen
## M2 piece 2 (docs/Magical Firsts Spec.md, tracker #193): a short scene the
## first time something truly strange happens. It fades in and out, waits a
## breath and takes any key as the first night's picture does; its picture is
## built from Mark's own sprites, by a row of spoiler_first_scenes.
##
## A row's places are in the art's own pixels, on a small stage enlarged to
## fill the screen; a row's `view` is a smaller stage, for a closer look.
## A thing stands on its foot, the middle of its base. A row with `picture`
## shows that picture instead.

const TILE := 16

var row: Dictionary = {}
var _stage: Vector2
var _line: Label


func setup(s: GameSession) -> void:
	super(s)
	_line = Label.new()
	_line.position = Vector2(0, H - s.tuning.num("first_scenes.line_up"))
	_line.size = Vector2(W, 0)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.add_theme_font_size_override("font_size", s.tuning.integer("first_scenes.line_size"))
	_line.add_theme_color_override("font_color", KitStyle.TEXT_LIGHT)
	_line.add_theme_color_override("font_outline_color", _hint.get_theme_color("font_outline_color"))
	_line.add_theme_constant_override("outline_size", _hint.get_theme_constant("outline_size"))
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_line)


func open_scene(r: Dictionary) -> void:
	row = r
	_stage = _v(r.get("view", session.tuning.value("first_scenes.stage")))
	_line.text = session.content.text(str(r["line"]))
	_line.modulate.a = 0.0
	begin()


func hint_from() -> float:
	return float(row["seconds"])


func _process(delta: float) -> void:
	super(delta)
	if visible:
		_line.modulate.a = clampf(_t - float(row["line_at"]), 0.0, 1.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if row.is_empty():
		return
	if row.has("picture"):   # one of Mark's own, full screen
		var pic := Art.texture(str(row["picture"]))
		var part := size * minf(pic.get_width() / size.x, pic.get_height() / size.y)   # cut to the screen's shape, never stretched
		draw_texture_rect_region(pic, Rect2(Vector2.ZERO, size), Rect2((pic.get_size() - part) / 2.0, part))
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / _stage)
	var light := Color(str(row["light"]))
	_draw_ground(light)
	for th: Dictionary in row["things"]:
		_draw_thing(th, light)
	if bool(row.get("rain", false)):
		_draw_rain()
	draw_set_transform(Vector2.ZERO)


func _draw_ground(light: Color) -> void:
	var tiles: Array = row["ground"]
	for y in ceili(_stage.y / TILE):
		for x in ceili(_stage.x / TILE):
			var pic := str(tiles[absi(hash(Vector2i(x, y))) % tiles.size()])
			draw_texture_rect(Art.texture(pic), Rect2(Vector2(x, y) * TILE, Vector2(TILE, TILE)), false, light)


## A thing: `sprite` at its foot `at`. With `frame` (its frame's size) it
## plays `frames` ([column, row] each) at `fps`. With `to` it goes there
## between `start` and `start + secs`, then plays `then`. `from` is when it
## fades in; `loops` false holds the last frame once there; `glow` things keep their own light and breathe.
func _draw_thing(th: Dictionary, light: Color) -> void:
	var tex := Art.texture(str(th["sprite"]))
	var fr: Array = th.get("frame", [tex.get_width(), tex.get_height()])
	var sz := Vector2(fr[0], fr[1])
	var at := _v(th["at"])
	if th.has("to"):
		at = at.lerp(_v(th["to"]), clampf((_t - float(th["start"])) / float(th["secs"]), 0.0, 1.0))
	var cell := _v(cell_at(th, _t))
	var c := light
	if bool(th.get("glow", false)):
		c = Color.WHITE
		c.a = lerpf(session.tuning.num("first_scenes.glow_low"), 1.0, (sin(_t * session.tuning.num("first_scenes.glow_speed")) + 1.0) / 2.0)
	c.a *= clampf(_t - float(th.get("from", -1.0)), 0.0, 1.0)
	var foot := Rect2((at - Vector2(sz.x / 2.0, sz.y)).round(), sz)
	if bool(th.get("flip", false)):
		foot.size.x = -foot.size.x
	draw_texture_rect_region(tex, foot, Rect2(cell * sz, sz), c)


## The frame a thing shows at a time: walking until it arrives, then `then`.
static func cell_at(th: Dictionary, time: float) -> Array:
	var frames: Array = th.get("frames", [[0, 0]])
	var since := time - float(th.get("start", 0.0))
	var loops := bool(th.get("loops", true))
	if th.has("to"):
		if since >= float(th["secs"]):
			frames = th.get("then", frames)
			since -= float(th["secs"])
		else:
			loops = true
	var k := maxi(0, floori(since * float(th.get("fps", 1.0))))
	return frames[k % frames.size() if loops else mini(k, frames.size() - 1)]


func _draw_rain() -> void:
	var fall := _v(session.tuning.value("first_scenes.rain_fall"))
	var ink := Color(str(session.tuning.value("first_scenes.rain_light")))
	for i in session.tuning.integer("first_scenes.rain_drops"):
		var from := Vector2(absi(hash(i)) % int(_stage.x), absi(hash(-i)) % int(_stage.y))
		var p := (from + fall * _t).posmodv(_stage).round()
		draw_rect(Rect2(p, Vector2(1, 2)), ink)


func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])
