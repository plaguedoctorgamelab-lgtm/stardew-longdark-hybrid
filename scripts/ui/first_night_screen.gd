class_name FirstNightScreen
extends Control
## First Days (0.10.25), sealed: the first night's picture. What it shows is
## in docs/spoilers/first_night_SPOILERS.md. Mark's picture fills the screen
## (240 x 135, shown twice the size); its one moving touch is drawn here
## from his glow frames. Any key carries on to the morning.

signal closed

const W := 480.0
const H := 270.0

var session: GameSession
var _tex: Texture2D
var _glow: Texture2D
var _t: float = 0.0
var _motes: Array = []   # {"from", "to", "start", "len", "wob"}
var _hint: Label
var _rng := RandomNumberGenerator.new()
var _closing := false     # a key was pressed: it is fading out


func setup(s: GameSession) -> void:
	session = s
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_hint = Label.new()
	_hint.text = s.content.text("fd_night_go")
	_hint.position = Vector2(0, H - 14)
	_hint.size = Vector2(W - 6, 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 7)
	_hint.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	_hint.add_theme_color_override("font_outline_color", Color8(26, 22, 32))
	_hint.add_theme_constant_override("outline_size", 3)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)


func open() -> void:
	_tex = Art.texture("vig_first_night") if Art.has_picture("vig_first_night") else null
	_glow = Art.texture("fx_first_night_glow") if Art.has_picture("fx_first_night_glow") else null
	_rng.seed = session.seed_value
	_motes = []
	var n := session.tuning.integer("first_days.night_glows")
	var secs := session.tuning.num("first_days.night_seconds")
	for i in n:
		# Out of the ferns along the foot of the picture, to the sign's letters.
		var from := Vector2(_rng.randf_range(12, 236), _rng.randf_range(112, 132)) * 2.0
		var to := Vector2(166 + (210.0 - 166.0) * (float(i) + 0.5) / float(n), 76 + (i % 2) * 5) * 2.0
		_motes.append({"from": from, "to": to, "start": secs * 0.55 * float(i) / float(maxi(1, n - 1)), "len": secs * 0.4, "wob": _rng.randf_range(0, TAU)})
	begin()


## Fades in, from the start.
func begin() -> void:
	_t = 0.0
	_closing = false
	_hint.modulate.a = 0.0
	modulate.a = 0.0
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)


## Seconds before the "any key" hint shows.
func hint_from() -> float:
	return session.tuning.num("first_days.night_seconds")


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_hint.modulate.a = clampf((_t - hint_from()) * 0.8, 0.0, 0.8)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06))
	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(W, H)), false)
	if _glow == null:
		return
	var fw := float(_glow.get_height())
	for m: Dictionary in _motes:
		var f := (_t - float(m["start"])) / float(m["len"])
		if f < 0.0:
			continue
		var settled := f >= 1.0
		var e := clampf(f, 0.0, 1.0)
		e = e * e * (3.0 - 2.0 * e)
		var p: Vector2 = (m["from"] as Vector2).lerp(m["to"], e)
		if not settled:
			p.x += sin(_t * 2.2 + float(m["wob"])) * 6.0 * (1.0 - e)
			p.y += cos(_t * 1.7 + float(m["wob"])) * 3.0 * (1.0 - e)
		# A slow breathing glow; brighter once it has settled in a letter.
		var k := int(floor(_t * 4.0 + float(m["wob"]) * 2.0)) % 4
		if settled:
			k = 2 if int(_t * 2.0 + float(m["wob"])) % 3 != 0 else 1
		var a := clampf(f * 3.0, 0.0, 1.0)
		draw_texture_rect_region(_glow, Rect2(p - Vector2(fw, fw), Vector2(fw, fw) * 2.0), Rect2(k * fw, 0, fw, fw), Color(1, 1, 1, a))


func handle(event: InputEvent) -> void:
	if _t < 1.0 or _closing:
		return
	var key := event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo
	var click := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	if key or click:
		_closing = true
		get_viewport().set_input_as_handled()
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.6)
		tw.tween_callback(func() -> void:
			visible = false
			closed.emit())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		handle(event)
