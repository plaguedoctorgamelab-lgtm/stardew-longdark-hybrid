class_name GateArch
extends Node2D
## The arch over the road at the park gate, with the park's name on its board
## once it is carved (the Polish Pass). Its feet are at the node's position,
## so the ranger walks behind it and in front of it as with any building.

const TALL := 80

var session: GameSession
var _pic: Sprite2D
var _name: Label
var _lantern: Sprite2D   # lit at night
var _closed: Sprite2D    # Phase 7: hung under the name on a day off with nobody to cover


func setup(s: GameSession) -> void:
	session = s
	var gate: Array = s.world.meta["gate"]
	var off: Array = s.tuning.value("look.arch.off_gate_tiles")
	position = (Vector2(gate[0], gate[1]) + Vector2(off[0], off[1])) * WorldView.TILE
	_pic = Sprite2D.new()
	_pic.centered = false
	add_child(_pic)
	_name = Label.new()
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.add_theme_color_override("font_color", KitStyle.INK)
	var board: Array = s.tuning.value("look.arch.board")
	_name.position = Vector2(board[0], board[1])
	_name.size = Vector2(board[2], board[3])
	add_child(_name)
	_lantern = Sprite2D.new()
	_lantern.texture = Art.texture("obj_park_arch_lantern")
	_lantern.centered = false
	var at: Array = s.tuning.value("look.arch.lantern")
	_lantern.position = Vector2(at[0], at[1])
	add_child(_lantern)
	_closed = Sprite2D.new()
	_closed.texture = Art.texture("obj_sign_closed_today")
	_closed.centered = false
	_closed.region_enabled = true
	var cut: Array = s.tuning.value("look.arch.closed_cut")
	_closed.region_rect = Rect2(cut[0], cut[1], cut[2], cut[3])
	var hung: Array = s.tuning.value("look.arch.closed_at")
	_closed.position = Vector2(hung[0], hung[1])
	add_child(_closed)
	show_closed()
	s.land_replaced.connect(refresh)
	s.clock.step_passed.connect(func(_m: int) -> void: _light())
	refresh()


## Its picture for the season, and the name as it is now.
func refresh() -> void:
	var pic := "obj_park_arch_snow" if session.clock.season_name() == "winter" else "obj_park_arch"
	_pic.texture = Art.texture(pic)
	_pic.offset = Vector2(-_pic.texture.get_width() / 2.0, -_pic.texture.get_height())
	_name.text = session.first.arch_name()
	var board: Array = session.tuning.value("look.arch.board")
	# A long name is cut smaller, to stay on the board.
	var sizes: Array = session.tuning.value("look.arch.name_sizes")
	var font := _name.get_theme_font("font")
	for px: int in sizes:
		_name.add_theme_font_size_override("font_size", px)
		if font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= float(board[2]):
			break
	_name.size = Vector2(board[2], board[3])
	_light()


## The Closed today sign, when the park is.
func show_closed() -> void:
	_closed.visible = session.wellbeing.park_closed()


func _light() -> void:
	_lantern.visible = Daylight.is_night(session.tuning, session.clock.season_name(), session.clock.minute)


## The lantern's light at night: [where, in tiles; how far; how strong].
func glow() -> Array:
	var mid := _lantern.position + _lantern.texture.get_size() / 2.0
	return [(position + mid) / WorldView.TILE, session.tuning.num("look.arch.glow_tiles"), session.tuning.num("look.arch.glow_strength")]
