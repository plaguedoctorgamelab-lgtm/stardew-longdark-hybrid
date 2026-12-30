class_name ChoiceScreen
extends Panel
## A short list to pick from with the mouse: recipes at the workbench, at a
## fire (cooking) or anywhere (personal crafting), a specialty, or the place a
## sign should name. Recipe lists stay open so several things can be made; a
## single choice closes the list.

signal chosen(kind: String, option_id: String)

var session: GameSession
var kind: String = ""
var title_label: Label
var hint_label: Label
var list: VBoxContainer
var _stay_open: bool = false
var scroll: ScrollContainer
var face: TextureRect
var grid: GridContainer
var person: String = ""          # who the choice is about, when it's talk
var said_label: Label            # Dialog Rework: their last line, over the row
var hearts_box: Control          # their hearts, in the corner
var marker: Control              # the small marker on the highlighted choice
var highlight: int = 0           # the highlighted choice (talk only)
var _buttons: Array[Button] = []
var _ids: Array[String] = []

const BIG := Rect2(60, 20, 360, 230)
const TALK := Rect2(34, 150, 412, 92)
const ROW := Rect2(34, 164, 412, 100)   # Dialog Rework: the talk box with the row under it


func setup(s: GameSession) -> void:
	session = s
	size = BIG.size
	position = BIG.position
	KitStyle.frame(self)
	title_label = Label.new()
	title_label.position = Vector2(8, 4)
	add_child(title_label)
	hint_label = Label.new()
	hint_label.position = Vector2(8, size.y - 14)
	hint_label.text = s.content.text("ui_close_hint")
	add_child(hint_label)
	# Long lists (crafting with every magic version) scroll.
	scroll = ScrollContainer.new()
	scroll.position = Vector2(8, 18)
	scroll.size = Vector2(size.x - 16, size.y - 36)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	# Talking to someone (tracker #122): a low box along the bottom, their
	# picture on the left and the choices on the right, in two columns.
	face = TextureRect.new()
	face.position = Vector2(6, 6)
	face.size = Vector2(64, 64)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.visible = false
	add_child(face)
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 2)
	grid.visible = false
	scroll.add_child(grid)
	said_label = Label.new()
	said_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said_label.visible = false
	add_child(said_label)
	hearts_box = Control.new()
	hearts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hearts_box)
	marker = Control.new()
	marker.size = Vector2(4, 7)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.z_index = 2
	marker.draw.connect(func() -> void:
		marker.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(4, 3.5), Vector2(0, 7)]), KitStyle.TEXT_DARK))
	marker.visible = false
	add_child(marker)
	visible = false


## options: [{"id", "label"}]
func open(choice_kind: String, title: String, options: Array, stay_open: bool = false) -> void:
	kind = choice_kind
	_stay_open = stay_open
	person = person_of(choice_kind)
	_rows_wanted = maxi(3, options.size()) if choice_kind.begins_with("row:") else 3
	_layout(person != "")
	title_label.text = title
	hint_label.text = session.content.text("ui_craft_hint" if stay_open else "ui_close_hint")
	_fill(options)
	visible = true


## The townsperson a choice is about ("talk:gus", "ask:gus", "invday:gus:…"),
## or "".
func person_of(choice_kind: String) -> String:
	var parts := choice_kind.split(":")
	if parts.size() < 2 or not parts[0] in TALK_KINDS:
		return ""
	var p := parts[1]
	return p if session.content.has("townsfolk", p) or p == Shops.GROCER else ""


const TALK_KINDS := ["grocer", "talk", "gift", "reply", "intro_name", "spend", "row", "favask", "scene"]


var _rows_wanted: int = 3   # the talk row grows to Town Talk's four


func _layout(talk: bool) -> void:
	var r := ROW if talk else BIG
	position = r.position
	size = r.size
	face.visible = talk
	# Dialog Rework: one column of at most three, under their last line.
	list.visible = true
	grid.visible = false
	said_label.visible = false
	marker.visible = false
	for c in hearts_box.get_children():
		c.queue_free()
	if talk:
		face.texture = portrait(person)
		title_label.position = Vector2(76, 4)
		var said := session.convo.last_line if session.convo != null else ""
		said_label.text = said
		said_label.visible = said != ""
		said_label.position = Vector2(76, 16)
		said_label.size = Vector2(size.x - 84, 0)
		var top := 16.0 + (said_label.get_line_count() * (said_label.get_line_height() + maxi(1, said_label.get_theme_constant("line_spacing"))) + 6.0 if said != "" else 0.0)
		# Grows upward to fit their line and the row: never a scrollbar.
		var need := top + float(_rows_wanted) * 18.0 + 8.0
		if need > size.y:
			size.y = need
			position.y = ROW.end.y - need
		scroll.position = Vector2(76, top)
		scroll.size = Vector2(size.x - 82, size.y - top - 4)
		hint_label.visible = false
		if session.content.has("townsfolk", person):
			var row := Hearts.row(session, person, 6)
			hearts_box.add_child(row)
			hearts_box.position = Vector2(size.x - 6 - 10 * 7, 5)
	else:
		title_label.position = Vector2(8, 4)
		scroll.position = Vector2(8, 18)
		scroll.size = Vector2(size.x - 16, size.y - 36)
		hint_label.position = Vector2(8, size.y - 14)
		hint_label.visible = true
	if scroll.get_child_count() > 0:
		scroll.scroll_vertical = 0


## Someone's picture: their portrait, or a crop of their sprite's head.
func portrait(p: String) -> Texture2D:
	var pic := "portrait_%s_neutral" % p
	if Art.has_picture(pic):
		return Art.texture(pic)
	var sheet := str(session.content.row("townsfolk", p).get("sprite", ""))
	if sheet != "" and Art.has_picture(sheet):
		var head := AtlasTexture.new()
		head.atlas = Art.texture(sheet)
		head.region = Rect2(0, 4, 16, 16)
		return head
	return null


func _fill(options: Array) -> void:
	for box: Container in [list, grid]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var talk := person != ""
	_buttons.clear()
	_ids.clear()
	highlight = 0
	for o: Dictionary in options:
		var b := Button.new()
		b.text = str(o["label"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Long lines (the staff board) wrap inside the list.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(scroll.size.x - 12 if talk else size.x - 28, 0)
		b.disabled = not bool(o.get("enabled", true))
		b.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT   # the right button is X's
		# A favor's own line stands out (tracker #112).
		if bool(o.get("favor", false)):
			b.add_theme_color_override("font_color", KitStyle.PINE)
		var id: String = o["id"]
		b.pressed.connect(func() -> void: _pick(id))
		if talk:
			# Keys pick the highlighted one; the buttons never take focus.
			b.focus_mode = Control.FOCUS_NONE
			var i := _buttons.size()
			b.mouse_entered.connect(func() -> void: set_highlight(i))
			if bool(o.get("default", false)):
				highlight = i
		_buttons.append(b)
		_ids.append(id)
		list.add_child(b)
	if talk:
		set_highlight.call_deferred(highlight)


## Dialog Rework: the highlighted choice, marked; pressing on picks it.
func set_highlight(i: int) -> void:
	if _buttons.is_empty() or person == "":
		return
	highlight = clampi(i, 0, _buttons.size() - 1)
	for j in _buttons.size():
		var b := _buttons[j]
		if not is_instance_valid(b):
			return
		if j == highlight:
			b.add_theme_stylebox_override("normal", b.get_theme_stylebox("hover"))
		else:
			b.remove_theme_stylebox_override("normal")
	var hb := _buttons[highlight]
	marker.position = scroll.position + hb.position + Vector2(-6, hb.size.y / 2.0 - 3.5)
	marker.visible = true
	marker.queue_redraw()


func _process(_delta: float) -> void:
	# The marker follows its button once the list has laid itself out.
	if visible and marker.visible and highlight < _buttons.size() and is_instance_valid(_buttons[highlight]):
		var hb := _buttons[highlight]
		marker.position = scroll.position + hb.position + Vector2(-6, hb.size.y / 2.0 - 3.5)


## The highlighted choice's id ("" with none).
func highlighted_id() -> String:
	return _ids[highlight] if highlight < _ids.size() else ""


## Keys in a talk list: move the highlight; X or Enter picks it. Returns
## true when the key was used.
func handle(event: InputEvent) -> bool:
	if person == "" or _buttons.is_empty():
		return false
	if event.is_action_pressed("move_up") or event.is_action_pressed("move_left"):
		set_highlight(highlight - 1)
		return true
	if event.is_action_pressed("move_down") or event.is_action_pressed("move_right"):
		set_highlight(highlight + 1)
		return true
	if event.is_action_pressed("interact") or event.is_action_pressed("confirm"):
		if not _buttons[highlight].disabled:
			_pick(_ids[highlight])
		return true
	return false


## A right-click beside the choices is X as well: the marked one.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and handle(event):
		accept_event()


func _pick(option_id: String) -> void:
	# A pick can open the next list in this same screen (passing time: the
	# activity, then how long). Only close if it didn't (tracker #89).
	var was := kind
	var stayed := _stay_open
	chosen.emit(kind, option_id)
	if not stayed and kind == was:
		visible = false


const STATIONS := {"workbench": "ui_workbench", "fire": "ui_cooking", "anywhere": "ui_crafting"}


## Shows the workbench's recipes, greyed when the backpack lacks what they need.
func open_workbench() -> void:
	open_station("workbench")


## Shows a station's recipes: workbench, cook or personal.
func open_station(station: String) -> void:
	open(station, session.content.text(STATIONS[station]), session.crafting.recipe_options(station), true)


## Shows a fresh list in place, keeping the screen open (the catalog, the
## staff board).
func reopen(choice_kind: String, title: String, options: Array) -> void:
	open(choice_kind, title, options, true)
	hint_label.text = session.content.text("ui_close_hint")


func is_station() -> bool:
	return STATIONS.has(kind)


func refresh() -> void:
	if visible and is_station():
		_fill(session.crafting.recipe_options(kind))


## The actions that close it, besides Esc and the key that opened it (ScreenStack).
func closing_keys() -> Array:
	return ["backpack", "cancel"]


func close() -> void:
	if visible and not _stay_open:
		chosen.emit(kind, "")
	visible = false
