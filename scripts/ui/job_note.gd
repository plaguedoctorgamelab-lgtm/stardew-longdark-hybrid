class_name JobNote
extends Control
## The job in view while playing (jobs spec): a small paper note pinned in the
## top left, with the job's type icon and name and its next step underneath;
## clicking it opens the Jobs page at that job. Under it, toasts slide in for
## the small moments (a job added or noticed, a step done or undone, a count
## at each quarter), stay four seconds and fade; up to three stack. A "!"
## pops over the ranger when a job is noticed.

signal note_clicked(key: String)

const NOTE_SIZE := Vector2(132, 26)
const STEP_Y := 13.0
const HOW_H := 8.0             # the line under the step that says where and how
const TOAST_ICON_X := 7.0      # past the toast flag's ragged left edge
const TOAST_MOST_W := 230.0

var session: GameSession
var _note: Panel
var _icon: TextureRect
var _name: Label
var _step: Label
var _how: Label
## 0.10.28 (tracker #138, #142): toasts come through a MessageFeed: in
## order, quick to make room when more wait, held while a talk is up.
var feed := MessageFeed.new()
var talk_up := false           # a talk or its reply row is up (main sets it)
var _panels: Dictionary = {}   # feed line id -> its Panel
var _key: String = ""
var _last_step: String = ""
var _done_time: float = 0.0
var _morning_time: float = 0.0
var bubble_time: float = 0.0   # the "!" over the ranger
var bubble_at: Vector2 = Vector2.ZERO   # the ranger on screen (main sets it)
var _bubble: TextureRect


func setup(s: GameSession) -> void:
	session = s
	position = Vector2.ZERO
	size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note = Panel.new()
	_note.position = Vector2(3, 3)
	_note.size = NOTE_SIZE
	_note.mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := KitStyle._box(KitStyle.PAPER, KitStyle.WOOD, 1, 1)
	paper.shadow_color = Color(KitStyle.INK, 0.35)
	paper.shadow_size = 2
	paper.shadow_offset = Vector2(1, 2)
	_note.add_theme_stylebox_override("panel", paper)
	_note.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			note_clicked.emit(_key))
	add_child(_note)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.size = Vector2(11, 11)
	_icon.position = Vector2(6, 4)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(_icon)
	_name = _label(Vector2(19, 2), 7, KitStyle.TEXT_DARK)
	_name.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_name.clip_text = false
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.add_theme_constant_override("line_spacing", -2)
	var pin := TextureRect.new()
	pin.texture = Art.texture("mark_pin")
	pin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pin.size = Vector2(9, 9)
	pin.position = Vector2(NOTE_SIZE.x - 11, -3)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(pin)
	_step = _label(Vector2(8, STEP_Y), 6, Color8(52, 60, 110))
	_how = _label(Vector2(8, STEP_Y + HOW_H), 6, Color(KitStyle.PINE, 0.95))
	_how.visible = false
	_bubble = TextureRect.new()
	_bubble.texture = Art.texture("mark_bubble")
	_bubble.size = Vector2(12, 12)
	_bubble.visible = false
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bubble)
	feed.name = "toast"
	feed.most_shown = s.tuning.integer("jobs.toasts_most")
	feed.min_seconds = s.tuning.num("messages.toast_min_seconds")
	feed.stale_minutes = s.tuning.integer("messages.toast_stale_minutes")
	feed.most_waiting = s.tuning.integer("messages.most_waiting")
	# A job's news still counts once the ranger steps out of the room.
	feed.drop_on_move = false
	feed.history = s.message_log
	s.jobs.toast.connect(_on_toast)
	s.jobs.noticed_now.connect(func(_k: String) -> void: bubble_time = 1.6)
	s.day_began.connect(func() -> void: _morning_time = 4.0)


func _label(pos: Vector2, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(l)
	l.size = Vector2(NOTE_SIZE.x - pos.x - 12, 10)   # last: sized by its small print
	return l


func _on_toast(icon: String, color: Color, text: String, _sound: String) -> void:
	feed.history = session.message_log
	feed.push(text, session.message_place(), session.message_minute(), session.tuning.num("jobs.toast_seconds"), {"icon": icon, "color": color})


func _process(delta: float) -> void:
	if session == null:
		return
	_update_note(delta)
	if feed.update(delta, talk_up, session.message_place(), session.message_minute()):
		var live := {}
		for e: Dictionary in feed.shown:
			live[int(e["id"])] = true
			if not _panels.has(int(e["id"])):
				var d: Dictionary = e["data"]
				_panels[int(e["id"])] = _make_toast(str(d.get("icon", "")), d.get("color", Color.WHITE), str(e["text"]))
		for id: int in _panels.keys():
			if not live.has(id):
				(_panels[id] as Panel).queue_free()
				_panels.erase(id)
	var y := (_note.position.y + _note.size.y + 3) if _note.visible else 3.0
	for e: Dictionary in feed.shown:
		var p: Panel = _panels.get(int(e["id"]))
		if p == null:
			continue
		# Slides in from the left edge, fades at the end.
		p.position = Vector2(lerpf(-p.size.x, 3.0, clampf(float(e["up"]) * 4.0, 0.0, 1.0)), y)
		p.modulate.a = clampf(float(e["left"]) / (feed.leave_seconds if bool(e.get("leaving", false)) else 1.0), 0.0, 1.0)
		y += p.size.y + 2
	if bubble_time > 0.0:
		bubble_time -= delta
	_bubble.visible = bubble_time > 0.0
	if _bubble.visible:
		_bubble.position = (bubble_at + Vector2(-6, -34 - 3.0 * sin(bubble_time * 8.0))).round()


func _make_toast(icon: String, _color: Color, text: String) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Nothing drawn past the flag's end (tracker #39: long words ran out
	# past it and its end cap crossed a letter out).
	p.clip_contents = true
	if Art.has_picture("ui_toast"):
		var sb := StyleBoxTexture.new()
		sb.texture = Art.texture("ui_toast")
		sb.set_texture_margin_all(5)
		p.add_theme_stylebox_override("panel", sb)
	else:
		p.add_theme_stylebox_override("panel", KitStyle.tag())
	# No coloured stripe before the icon any more: beside the flag's ragged
	# left edge it read as a line through the start (tracker #39). The
	# type's icon carries its colour.
	var ic := TextureRect.new()
	ic.texture = Art.texture(icon)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size = Vector2(10, 10)
	ic.position = Vector2(TOAST_ICON_X, 2)
	p.add_child(ic)
	var l := Label.new()
	# Clipped before it is sized, or it grows to fit all its words.
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.text = text
	l.add_theme_font_size_override("font_size", 6)
	l.add_theme_color_override("font_color", KitStyle.TEXT_DARK)
	p.add_child(l)
	add_child(p)
	# The flag is as long as its words, up to a most; longer ones end "...".
	# Measured in the game's own font, now the toast is on screen.
	var font := l.get_theme_font("font")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x if font != null else 120.0
	var text_x := TOAST_ICON_X + 12.0
	p.size = Vector2(clampf(text_x + ceilf(w) + 7.0, 60.0, TOAST_MOST_W), 14)
	l.position = Vector2(text_x, 0)
	l.size = Vector2(p.size.x - text_x - 6.0, 12)
	return p


## The name on the note. A long one takes a second line, and the step and
## the note's edge move down to make room (O6a). How the step is done goes
## under it and stays there (#245 to #264: a line said once was soon gone).
func _say_name(words: String, how: String = "") -> void:
	if _name.text != words:
		_name.text = words
	var more := (_name.get_line_count() - 1) * (_name.get_line_height() - 2)
	_name.size.y = 10 + more
	_step.position.y = STEP_Y + more
	_how.position.y = STEP_Y + HOW_H + more
	_how.visible = how != ""
	_how.text = how
	_note.size.y = NOTE_SIZE.y + more + (HOW_H if how != "" else 0.0)


## The note follows the pinning rules: the pinned job, else the one last
## worked on, else how many are waiting; with none, "Nothing on the
## clipboard" for a moment each morning.
func _update_note(delta: float) -> void:
	var jb := session.jobs
	var c := session.content
	if not Settings.flag("show_pinned_job"):
		_note.visible = false
		return
	if _done_time > 0.0:
		_done_time -= delta
		_note.visible = true
		return
	var k := jb.pages.shown_job()
	if _key != "" and k != _key and jb.is_done(_key):
		# The job just finished: "Done!" briefly.
		_step.text = c.text("jt_pinned_done")
		_done_time = 1.5
		_key = ""
		return
	_key = k
	if k != "":
		var d := jb.def(k)
		_note.visible = true
		_icon.texture = Art.texture(jb.type_row(k)["icon"])
		var i := jb.pages.next_step(k)
		var step := ""
		var under := ""
		if i >= 0:
			var how := jb.pages.join_help(k, i, true)
			step = how if how != "" else jb.step_label(k, i)
			under = "" if how != "" else jb.pages.step_help(k, i, true)
			var ck := jb.step_checks.check(k, i)
			if int(ck["total"]) > 1:
				step += "  " + c.text("jt_count", {"done": ck["n"], "total": ck["total"]})
		_say_name(str(d["name"]), under)
		_step.text = step
		return
	var n := jb.pages.active_count()
	_icon.texture = Art.texture("job_kind_note")
	if n > 0:
		_note.visible = true
		_say_name(c.text("jt_waiting_one") if n == 1 else c.text("jt_waiting", {"n": n}))
		_step.text = ""
		return
	if _morning_time > 0.0:
		_morning_time -= delta
		_note.visible = true
		_say_name(c.text("jt_nothing"))
		_step.text = ""
		return
	_note.visible = false
