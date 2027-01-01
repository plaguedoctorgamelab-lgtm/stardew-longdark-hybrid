class_name RangerPortrait
extends Control
## The ranger standing in a little window on the park at dusk: the sky in
## bands, the far hills, the near grass, and the ranger in what they're
## wearing, drawn twice size. Beside it, on the sign-in sheet and on the
## pack's clothes page, the choices of how they look (Strange addition): body,
## skin, hair, its color and the hat, each with an arrow either way.
## Mark's backdrop (`ui_portrait_backdrop`) is used if it's there.

const SKY := [Color8(52, 46, 92), Color8(86, 64, 118), Color8(150, 86, 122), Color8(218, 120, 104), Color8(246, 178, 112)]
const HILLS_FAR := Color8(62, 74, 108)
const HILLS_NEAR := Color8(40, 97, 67)
const GRASS := Color8(56, 142, 76)
const GRASS_LIGHT := Color8(98, 178, 92)

const ROW_H := 17.0
const ARROW := 14.0
const WORD_W := 78.0

signal look_changed

var wardrobe: Wardrobe
var facing: int = 0      # the way the ranger stands: down, right, up, left
var row: int = -1        # the choice the keys are on, or -1
var _turn: float = 0.0
var _words: Dictionary = {}   # a kind of choice -> the Label that says which it is
var _marks: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Shows this wardrobe's ranger, with the choices to the right of the window.
func setup(w: Wardrobe, window: Vector2) -> void:
	wardrobe = w
	size = window
	for i in Wardrobe.LOOK_KINDS.size():
		_add_row(i, Vector2(size.x + 8, i * ROW_H))
	refresh()


func _add_row(i: int, at: Vector2) -> void:
	var kind := Wardrobe.LOOK_KINDS[i]
	var name_l := _label(at, wardrobe.content.text("look_" + kind))
	_marks.append(name_l)
	_arrow("<", at + Vector2(0, 8), kind, -1)
	_words[kind] = _label(at + Vector2(ARROW, 8), "")
	(_words[kind] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arrow(">", at + Vector2(ARROW + WORD_W, 8), kind, 1)


func _label(at: Vector2, t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.position = at
	l.size = Vector2(WORD_W, 9)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", KitStyle.TEXT_DARK)
	add_child(l)
	return l


func _arrow(t: String, at: Vector2, kind: String, by: int) -> void:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 7)
	for st: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for st: String in ["font_color", "font_pressed_color"]:
		b.add_theme_color_override(st, KitStyle.TEXT_DARK)
	b.add_theme_color_override("font_hover_color", HILLS_NEAR)
	b.pressed.connect(change.bind(kind, by))
	add_child(b)
	b.position = at
	b.size = Vector2(ARROW, 9)


static func small_button(t: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 7)
	for st: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, KitStyle.plank(st))
	b.pressed.connect(action)
	return b


func change(kind: String, by: int) -> void:
	wardrobe.change_look(kind, by)
	refresh()
	look_changed.emit()


## Back to the ranger as first drawn.
func as_it_was() -> void:
	wardrobe.wear_look({})
	refresh()
	look_changed.emit()


func refresh() -> void:
	for kind: String in _words:
		var said := "-"
		if not wardrobe.look.is_empty():
			var all := wardrobe.look_choices(kind)
			said = wardrobe.content.text("look_of", {"n": all.find(str(wardrobe.look[kind])) + 1, "all": all.size()})
			if kind == "hat":
				said = wardrobe.content.text("look_hat_on" if wardrobe.look_part(kind) != "" else "look_hat_off")
		(_words[kind] as Label).text = said
	for i in _marks.size():
		_marks[i].add_theme_color_override("font_color", HILLS_NEAR if i == row else KitStyle.TEXT_DARK)
	queue_redraw()


## Up and down pick a choice, left and right change it. False when the keys
## have gone back above the first, or aren't on the choices.
func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_down"):
		row = mini(row + 1, Wardrobe.LOOK_KINDS.size() - 1)
	elif event.is_action_pressed("ui_up") and row >= 0:
		row -= 1
	elif row >= 0 and event.is_action_pressed("ui_left"):
		change(Wardrobe.LOOK_KINDS[row], -1)
	elif row >= 0 and event.is_action_pressed("ui_right"):
		change(Wardrobe.LOOK_KINDS[row], 1)
	else:
		return false
	refresh()
	return true


## The ranger turns round, a quarter at a time.
func _process(delta: float) -> void:
	if wardrobe == null or not is_visible_in_tree():
		return
	_turn += delta
	if _turn >= wardrobe.tuning.num("ranger_look.turn_seconds"):
		_turn = 0.0
		facing = (facing + 1) % 4
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var inner := r.grow(-2)
	if Art.has_picture("ui_portrait_backdrop"):
		draw_texture_rect(Art.texture("ui_portrait_backdrop"), inner, false)
	else:
		_backdrop(inner)
	if wardrobe != null:
		var w := wardrobe
		var sheets: Array[String] = [w.base_sheet()]
		sheets.append_array(w.overlays())
		var px := Vector2(32, 64)
		var at := Vector2(((size.x - px.x) / 2.0), size.y - px.y - 5).round()
		# A soft shadow under the feet.
		draw_rect(Rect2(at + Vector2(6, px.y - 3), Vector2(px.x - 12, 3)), Color(0, 0, 0, 0.25))
		for sheet: String in sheets:
			if Art.has_picture(sheet):
				draw_texture_rect_region(Art.texture(sheet), Rect2(at, px), Rect2(Vector2(0, facing * RangerSprite.FRAME.y), RangerSprite.FRAME))
	# The window's wooden edge.
	draw_rect(r, KitStyle.WOOD_DARK, false, 2.0)
	draw_rect(r.grow(-2), KitStyle.WOOD_MID, false, 1.0)


func _backdrop(r: Rect2) -> void:
	# Dusk in five bands, darkest at the top.
	var band := ceilf(r.size.y * 0.62 / SKY.size())
	for i in SKY.size():
		draw_rect(Rect2(r.position + Vector2(0, i * band), Vector2(r.size.x, band + 1)), SKY[i])
	# A first star or two.
	draw_rect(Rect2(r.position + Vector2(9, 5), Vector2(1, 1)), Color(1, 1, 0.85))
	draw_rect(Rect2(r.position + Vector2(r.size.x - 12, 9), Vector2(1, 1)), Color(1, 1, 0.85, 0.7))
	var horizon := r.position.y + r.size.y * 0.58
	# Far hills, then pines on the near ridge, in steps of two pixels.
	var x := r.position.x
	while x < r.end.x:
		var t := (x - r.position.x) / r.size.x
		var h := 6.0 + 5.0 * sin(t * 5.2 + 0.6)
		draw_rect(Rect2(Vector2(x, horizon - h), Vector2(2, r.end.y - horizon + h)), HILLS_FAR)
		x += 2.0
	x = r.position.x
	while x < r.end.x:
		var t2 := (x - r.position.x) / r.size.x
		var h2 := 3.0 + 2.0 * sin(t2 * 9.0 + 2.0)
		if int(x) % 9 < 2:
			h2 += 6.0   # a pine's point
		draw_rect(Rect2(Vector2(x, horizon + 6 - h2), Vector2(2, r.end.y - horizon)), HILLS_NEAR)
		x += 2.0
	# The grass the ranger stands on.
	var gy := r.end.y - 14
	draw_rect(Rect2(Vector2(r.position.x, gy), Vector2(r.size.x, 14)), GRASS)
	for k in range(0, int(r.size.x), 5):
		draw_rect(Rect2(Vector2(r.position.x + k + (k % 3), gy + 2 + (k % 4)), Vector2(1, 2)), GRASS_LIGHT)
