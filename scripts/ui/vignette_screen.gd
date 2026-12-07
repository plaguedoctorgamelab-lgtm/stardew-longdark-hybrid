class_name VignetteScreen
extends Control
## Phase 7b: passing time. Mark's still picture fills the screen (240 x 135,
## shown twice the size), with one small moving touch the lab draws over it:
## firelight, falling snow, ripples, steam, stirring leaves, twinkling
## stars, a butterfly, a breathing light. The clock runs on faster; now and
## then a line drifts up. Esc stops where you are (the time still counts);
## Enter skips straight to the end. Silent, as the spec asks.

signal closed(line: String)

const W := 480.0
const H := 270.0
## Where each picture's moving touch sits, as a share of the picture.
const SPOTS := {
	"vig_read_stove": Vector2(0.72, 0.64), "vig_nap": Vector2(0.79, 0.66), "vig_campfire": Vector2(0.86, 0.83),
	"vig_cooking": Vector2(0.40, 0.30), "vig_shower": Vector2(0.80, 0.40), "vig_slow_morning": Vector2(0.56, 0.58),
	"vig_sit_quietly": Vector2(0.36, 0.40), "vig_letters": Vector2(0.83, 0.48),
	# Art Request 41: over the mug, the bowl, the fries; Casa Luna's lamp.
	"vig_eat_percolator_morning": Vector2(0.54, 0.64), "vig_eat_casa_luna_lunch": Vector2(0.44, 0.68),
	"vig_eat_mb_lunch": Vector2(0.63, 0.76), "vig_eat_casa_luna_supper": Vector2(0.585, 0.29),
}

var session: GameSession
var _tex: Texture2D
var _line: Label
var _hint: Label
var _clock: Label
var _bar: ProgressBar          # how much of the chosen time has passed (tracker #89)
var _book: Label               # the book being read, and the bookmark under it
var _book_bar: ProgressBar
var _total: int = 60
var _t: float = 0.0
var _step_wait: float = 0.0
var _line_time: float = 0.0
var _touch: String = ""
var _spot: Vector2 = Vector2(0.5, 0.5)
var _bits: Array = []   # moving pixels: [pos, vel, life]
var _rng := RandomNumberGenerator.new()


func setup(s: GameSession) -> void:
	session = s
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	var back := ColorRect.new()
	back.color = Color(0.04, 0.04, 0.06)
	back.size = size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	# The picture is drawn in _draw, so the moving touch goes over it.
	back.visible = false
	_line = _label(Vector2(0, H - 46), 9)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.size = Vector2(W, 14)
	_hint = _label(Vector2(6, H - 13), 7)
	_hint.text = s.content.text("pt_stop") + "   ·   " + s.content.text("pt_skip")
	_hint.modulate.a = 0.75
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.position = Vector2(200, H - 22)
	_bar.size = Vector2(80, 6)
	_bar.max_value = 1.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	_book = _label(Vector2(0, 4), 8)
	_book.size = Vector2(W, 12)
	_book.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_book_bar = ProgressBar.new()
	_book_bar.show_percentage = false
	_book_bar.position = Vector2(190, 18)
	_book_bar.size = Vector2(100, 4)
	_book_bar.max_value = 1.0
	_book_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_book_bar)
	_clock = _label(Vector2(W - 70, 4), 8)
	_clock.size = Vector2(64, 12)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _label(at: Vector2, sz: int) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color8(26, 22, 32))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func open() -> void:
	var a := session.pastimes.active
	if a.is_empty():
		return
	var pic := str(a["vignette"])
	_tex = Art.texture(pic) if Art.has_picture(pic) else null
	_touch = str(a["touch"])
	_spot = SPOTS.get(pic, Vector2(0.5, 0.5))
	_bits = []
	_rng.seed = hash(pic)
	_line.text = ""
	_line_time = 0.0
	_step_wait = 0.0
	_total = maxi(10, int(a["left"]))
	var reading := str(a.get("book", "")) != ""
	_book.visible = reading
	_book_bar.visible = reading
	if reading:
		_book.text = str(session.content.row("ranger_books", str(a["book"]))["title"])
	_update_bars()
	modulate.a = 0.0
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_clock.text = session.clock.time_text()
	if _line_time > 0.0:
		_line_time -= delta
		_line.modulate.a = clampf(minf(_line_time, 4.0 - _line_time) * 1.5, 0.0, 1.0)
	_step_wait += delta
	var per := session.tuning.num("pastimes.seconds_per_step")
	while _step_wait >= per and session.pastimes.is_active():
		_step_wait -= per
		var l := session.pastimes.tick()
		if l != "":
			_line.text = l
			_line_time = 4.0
	if not session.pastimes.is_active():
		_close_with(session.pastimes.active)
		return
	_update_bars()
	_move_bits(delta)
	queue_redraw()


var _last_line: String = ""


func _ready() -> void:
	pass


func _update_bars() -> void:
	var a := session.pastimes.active
	if a.is_empty():
		return
	_bar.value = clampf(float(a["done"]) / float(_total), 0.0, 1.0)
	if _book_bar.visible:
		var id := str(a["book"])
		var r := session.content.row("ranger_books", id)
		var done := float(session.pastimes.chapters.get(id, 0.0)) + float(a["done"]) / 60.0
		_book_bar.value = clampf(done / maxf(1.0, float(r["chapters"])), 0.0, 1.0)


## Esc: stop here. Enter: skip to the end.
func handle(event: InputEvent) -> bool:
	if not visible:
		return false
	if event.is_action_pressed("cancel") or event.is_action_pressed("pause") or event.is_action_pressed("pass_time"):
		_finish(false)
		return true
	if event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		_finish(true)
		return true
	return true


func _finish(skip: bool) -> void:
	var line := session.pastimes.end(skip)
	_done(line)


func _close_with(_a: Dictionary) -> void:
	_done(_last_line)


func _done(line: String) -> void:
	if not visible:
		return
	visible = false
	_last_line = ""
	closed.emit(line)


## Kept for the finished signal: the line the activity ended with.
func note_line(line: String) -> void:
	_last_line = line


# --- the moving touch ------------------------------------------------------------------

func _move_bits(delta: float) -> void:
	match _touch:
		"snow":
			if _bits.size() < 90 and _rng.randf() < 0.9:
				_bits.append([Vector2(_rng.randf_range(0, W), -2), Vector2(_rng.randf_range(-6, 6), _rng.randf_range(14, 26)), 99.0])
		"window_snow":
			# Phase 7d: snow past Moose & Beaver's window only, not indoors.
			if _bits.size() < 60 and _rng.randf() < 0.8:
				_bits.append([Vector2(_rng.randf_range(W * 0.42, W), -2), Vector2(_rng.randf_range(-4, 4), _rng.randf_range(10, 18)), H * 0.55 / 12.0])
		"leaves", "grass", "bunting":
			if _bits.size() < 10 and _rng.randf() < 0.04:
				_bits.append([Vector2(-4, _rng.randf_range(H * 0.2, H * 0.8)), Vector2(_rng.randf_range(18, 34), _rng.randf_range(-4, 4)), 99.0])
		"steam", "mist":
			if _bits.size() < 24 and _rng.randf() < 0.25:
				var at := Vector2(_spot.x * W, _spot.y * H) if _touch == "steam" else Vector2(_rng.randf_range(0, W), H * 0.75)
				_bits.append([at + Vector2(_rng.randf_range(-6, 6), 0), Vector2(_rng.randf_range(-3, 3), -_rng.randf_range(8, 14) if _touch == "steam" else 0.0), 2.5])
	var keep: Array = []
	for b: Array in _bits:
		b[0] = (b[0] as Vector2) + (b[1] as Vector2) * delta
		b[2] = float(b[2]) - delta
		if _touch in ["leaves", "grass", "bunting"]:
			b[1] = Vector2((b[1] as Vector2).x, sin(_t * 2.0 + (b[0] as Vector2).x * 0.05) * 6.0)
		var p: Vector2 = b[0]
		if float(b[2]) > 0.0 and p.y < H + 4 and p.x < W + 6:
			keep.append(b)
	_bits = keep


## Where the picture sits: the whole screen for Mark's wide vignettes; for
## his near-square ones (Art Request 35), framed on a cream mat in the middle
## of a warm dark ground, so nothing is stretched.
func pic_rect() -> Rect2:
	if _tex == null:
		return Rect2(Vector2.ZERO, size)
	var ts := Vector2(_tex.get_size())
	if ts.x / ts.y >= 1.5:
		return Rect2(Vector2.ZERO, size)
	var h := H - 30.0
	var wd := roundf(h * ts.x / ts.y)
	return Rect2(Vector2(roundf((W - wd) / 2.0), 12.0), Vector2(wd, h))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06))
	var pr := pic_rect()
	if pr.size.x < W:
		draw_rect(Rect2(Vector2.ZERO, size), Color8(46, 36, 30))
		draw_rect(pr.grow(7), Color8(246, 236, 214))
		draw_rect(pr.grow(1), Color8(120, 96, 76))
	if _tex != null:
		draw_texture_rect(_tex, pr, false)
	var c := pr.position + Vector2(_spot.x * pr.size.x, _spot.y * pr.size.y)
	match _touch:
		"fire", "lamp":
			var f := 0.55 + 0.25 * sin(_t * 9.0) + 0.15 * sin(_t * 23.0)
			draw_circle(c, 26.0, Color(1.0, 0.6, 0.2, 0.10 * f))
			draw_circle(c, 14.0, Color(1.0, 0.75, 0.3, 0.16 * f))
		"breath":
			# A soft light that grows and shrinks at a calm breathing pace.
			var b := 0.5 + 0.5 * sin(_t * TAU / 8.0)
			draw_circle(c, 10.0 + 14.0 * b, Color(1.0, 0.96, 0.8, 0.10 + 0.10 * b))
			draw_circle(c, 4.0 + 6.0 * b, Color(1.0, 0.98, 0.9, 0.18 + 0.12 * b))
		"ripples":
			for k in 7:
				var y := H * (0.62 + 0.05 * k)
				var x := fposmod(_t * (10.0 + k * 3.0) + k * 71.0, W + 40.0) - 20.0
				draw_rect(Rect2(Vector2(x, y).round(), Vector2(12, 1)), Color(1, 1, 1, 0.35))
		"stars":
			for k in 26:
				var p := Vector2(fposmod(k * 97.3, W), fposmod(k * 41.7, H * 0.45))
				var a := 0.5 + 0.5 * sin(_t * (1.5 + k % 5) + k)
				draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(1, 1, 0.9, 0.7 * a))
			var s := fposmod(_t, 9.0)
			if s < 0.6:
				var from := Vector2(W * 0.2, H * 0.1)
				draw_line(from + Vector2(s * 300, s * 80), from + Vector2(s * 300 - 18, s * 80 - 5), Color(1, 1, 0.95, 0.8), 2.0)
		"fireflies":
			for k in 12:
				var p := pr.position + Vector2(fposmod(k * 53.7 + _t * (3.0 + k % 3), pr.size.x), pr.size.y * (0.35 + 0.4 * fposmod(k * 0.37, 1.0)) + 4.0 * sin(_t + k))
				var a := maxf(0.0, sin(_t * (1.2 + (k % 4) * 0.3) + k * 1.7))
				draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(1.0, 0.95, 0.45, 0.9 * a))
		"butterfly":
			var p := Vector2(W * 0.5 + 70.0 * sin(_t * 0.6), H * 0.45 + 30.0 * sin(_t * 1.3))
			var flap := 1.0 + absf(sin(_t * 14.0)) * 2.0
			draw_rect(Rect2(p - Vector2(flap, 1), Vector2(flap * 2, 3)), Color(1.0, 0.85, 0.3))
	for b: Array in _bits:
		var p: Vector2 = (b[0] as Vector2).round()
		match _touch:
			"snow", "window_snow":
				draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 1, 1, 0.9))
			"leaves", "grass":
				draw_rect(Rect2(p, Vector2(3, 2)), Color(0.55, 0.75, 0.25, 0.9))
			"bunting":
				draw_rect(Rect2(p, Vector2(2, 2)), Color(1.0, 0.8, 0.85, 0.9))
			"steam", "mist":
				var a := clampf(float(b[2]) / 2.5, 0.0, 1.0)
				draw_circle(p, 5.0 + (2.5 - float(b[2])) * 4.0, Color(1, 1, 1, 0.12 * a))
