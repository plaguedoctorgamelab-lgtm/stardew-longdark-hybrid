class_name TalkBox
extends Panel
## The talk box (split from main.gd in O6b): a townsperson's lines, a notice
## or letter a page at a time, and a yes/no question. It shows and it asks;
## the answers go to the session, and what comes after a talk is the Talk
## owner's.

signal scene_read   # a heart event's line was read

const VIEW := Vector2i(480, 270)
const WIDE := Vector2(320, 70)      # a notice or a question, in the middle
const LEFT := 80.0
const FACE_INSET := 76.0            # where words start beside a face
const PAPER_INSET := 8.0
const HEAD_Y := 20.0                # where words start under a note's heading

var session: GameSession
var choice: ChoiceScreen            # the reply row: the picture behind is behind both
var label: Label
var face: TextureRect               # the speaker's portrait (Phase 4)
var name_label: Label               # the speaker's name, over their line (Dialog Rework)
var hearts: Control                 # the speaker's row of hearts, top right (Talking and Favors)
var kind: String = ""               # "talk", "scene", "notice", "radio", or a question's own kind
var pages: Array[String] = []       # what a long note still has to show
var _notes: Array = []              # the note board's: those still to show, each under its heading
var typing: float = -1.0            # characters shown so far while a talk line types out (-1: done)
var _asking: bool = false           # a yes/no question the session waits on
var _person: String = ""            # whose hearts are shown
var _hearts_before: int = 0         # their hearts before this talk: a heart filling is told as it closes
var _backdrop: Control
var _backdrop_pic: TextureRect
var _backdrop_name: String = ""


func setup(s: GameSession, choice_screen: ChoiceScreen) -> void:
	session = s
	choice = choice_screen
	size = WIDE
	position = Vector2(LEFT, 90)
	visible = false
	KitStyle.frame(self)
	label = Label.new()
	label.position = Vector2(PAPER_INSET, 6)
	label.size = Vector2(WIDE.x - PAPER_INSET * 2, WIDE.y - 12)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(label)
	face = TextureRect.new()
	face.position = Vector2(6, 6)
	face.size = Vector2(64, 64)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.visible = false
	add_child(face)
	name_label = Label.new()
	name_label.visible = false
	add_child(name_label)
	hearts = Control.new()
	hearts.visible = false
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hearts)


# --- opening ---------------------------------------------------------------------------

## Someone says something: {person, mood, name, text, and maybe hearts}.
func say(talk: Dictionary) -> void:
	var person := str(talk.get("person", ""))
	set_face(person, str(talk.get("mood", "neutral")))
	# Talking and Favors spec: the talk box shows the name and the same
	# row of drawn hearts as the People page, never words or numbers.
	_person = ""
	for c in hearts.get_children():
		c.queue_free()
	var with_hearts := true
	if bool(talk.get("paw", false)):
		_hearts_row(Hearts.row_of(int(talk["hearts"]), 0, 10, 6))
	elif session.content.has("townsfolk", person) and not bool(talk.get("no_hearts", false)):
		_hearts_row(Hearts.row(session, person, 6))
		_person = person
		_hearts_before = int(talk.get("hearts_before", session.town.hearts(person)))
	else:
		with_hearts = false
	name_label.text = str(talk["name"])
	open("talk", str(talk["text"]))
	hearts.visible = with_hearts


## A heart event's line, or a line of telling (person "").
func say_scene(person: String, mood: String, text: String) -> void:
	set_face(person, mood)
	var head := ""
	if person != "" and session.content.has("townsfolk", person):
		head = str(session.content.row("townsfolk", person)["name"]) + "\n\n"
	open("scene", head + text)


## The note board: one note at a time, each under its own heading (#280).
func open_notes(notes: Array) -> void:
	open("notice", str(notes[0]["text"]), str(notes[0]["head"]), notes.slice(1))


## A yes/no question of any kind: closing the box answers it.
func ask(question: String, text: String) -> void:
	open(question, text)
	_asking = true


func open(what: String, text: String, head: String = "", then: Array = []) -> void:
	_asking = false
	_notes = then
	if what != "talk":
		hearts.visible = false
		for c in hearts.get_children():
			c.queue_free()
	kind = what
	# A favor asked: the asker's face, pleased to ask.
	if kind.begins_with("favor:"):
		var id := kind.substr(6)
		set_face(str(session.content.row("town_favors", id)["from"]) if session.content.has("town_favors", id) else "", "happy")
	elif kind == "fortune":
		set_face(session.town.who("fortune_teller"), "happy")
	elif kind != "talk" and kind != "scene":
		face.texture = null
	face.visible = face.texture != null
	# Dialog Rework: a conversation's box sits low, where its row will be;
	# one short line at a time, typing out, the speaker's name over it.
	var talk := kind == "talk"
	name_label.visible = talk or head != ""
	name_label.remove_theme_font_override("font")
	if head != "":
		name_label.text = head
		name_label.add_theme_font_override("font", KitStyle.bold(label.get_theme_font("font")))
	if talk:
		position = ChoiceScreen.ROW.position
		size = ChoiceScreen.ROW.size
		name_label.position = Vector2(FACE_INSET, 4)
	else:
		size = WIDE
		position.x = LEFT
	var inset := FACE_INSET if face.visible else PAPER_INSET
	label.position.x = inset
	if head != "":
		name_label.position = Vector2(inset, 5)
	label.position.y = 16.0 if talk else (HEAD_Y if head != "" else 6.0)
	label.size.x = size.x - inset - PAPER_INSET
	if talk:
		hearts.position = Vector2(size.x - 6 - 10 * 7, 5)
	# Too long for the screen: shown a page at a time, X turning on
	# (tracker #50: the note after the cabin opened ran off the bottom).
	pages = talk_lines(text) if talk else dialog_pages(text)
	_show_page()


## Nothing here waits any more, and nothing is answered (a play-test start).
func drop() -> void:
	pages.clear()
	_notes.clear()
	kind = ""
	_asking = false
	visible = false


# --- keys and closing ------------------------------------------------------------------

## X or Enter: yes, or on to the next page. N or E: no, or the next page.
func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("confirm") or event.is_action_pressed("interact"):
		answer(true)
	elif event.is_action_pressed("cancel") or event.is_action_pressed("backpack"):
		answer(false)
	else:
		return false
	return true


## A click on the box itself: the right button is X's (Mark, 29 Dec: it did
## nothing here).
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		handle(event)
		accept_event()


## Esc, and the key that opened it: closed, whatever is left to read.
func back() -> void:
	pages.clear()
	_notes.clear()
	answer(false)


func answer(yes: bool) -> void:
	# A talk line still typing: the press finishes it at once.
	if yes and kind == "talk" and typing >= 0.0:
		typing = -1.0
		label.visible_characters = -1
		return
	# The cancel key ends a conversation at any point.
	if not yes and kind == "talk":
		pages.clear()
		typing = -1.0
	if not pages.is_empty():
		_show_page()
		return
	if kind == "notice" and not _notes.is_empty():
		open_notes(_notes)
		return
	visible = false
	hearts.visible = false
	var was := kind
	var asked := _asking
	kind = ""
	_asking = false
	# A heart that filled while talking fills now, as the talk closes.
	if was == "talk" and _person != "" and session.town.hearts(_person) > _hearts_before:
		session.tell(session.content.text("hr_filled", {"name": session.shops.first_name(_person)}))
		_person = ""
	# Any question gets its answer, whatever its kind (0.9.17: the
	# festival's "leave the square?" from 0.9.15 never did, and X stuck).
	if asked:
		session.answer_confirm(yes)
	# A heart event's line was read: on to the next.
	if was == "scene":
		scene_read.emit()
		return
	# After someone's line: the next step of an introduction, a quick reply,
	# a favor they'd like to ask, Esme's reading.
	if was == "talk" and not visible:
		if yes:
			session.talking.after_talk()
		else:
			session.talking.cancel_talk()
	if not visible:
		session.after_reading()


## A conversation is up: a talk line, a heart event, a favor asked, Esme's
## reading (0.10.28).
func in_talk() -> bool:
	return visible and (kind in ["talk", "scene", "fortune"] or kind.begins_with("favor:") or kind.begins_with("friends:"))


## Dialog Rework: a talk line types out.
func _process(delta: float) -> void:
	if typing < 0.0 or not visible:
		return
	typing += delta * session.tuning.num("dialog.text_cps")
	if typing >= float(label.text.length()):
		typing = -1.0
		label.visible_characters = -1
	else:
		label.visible_characters = int(typing)


# --- laying out ------------------------------------------------------------------------

## Dialog Rework: a conversation's text as lines for the box, each at most
## about two short sentences (tuning dialog.line_chars), split at sentence
## ends where it can, else between words.
func talk_lines(text: String) -> Array[String]:
	var most := session.tuning.integer("dialog.line_chars")
	var out: Array[String] = []
	for para in text.split("\n\n", false):
		para = para.strip_edges().replace("\n", " ")
		var sentences := _sentences(para)
		var line := ""
		for sen: String in sentences:
			var joined := sen if line == "" else line + " " + sen
			if joined.length() <= most:
				line = joined
				continue
			if line != "":
				out.append(line)
				line = ""
			if sen.length() <= most:
				line = sen
				continue
			for word in sen.split(" "):
				var w2 := word if line == "" else line + " " + word
				if w2.length() <= most:
					line = w2
				else:
					out.append(line)
					line = word
		if line != "":
			out.append(line)
	if out.is_empty():
		out.append("")
	return out


## Sentences, keeping a closing quote with its sentence.
static func _sentences(para: String) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	var i := 0
	while i < para.length():
		var ch := para[i]
		cur += ch
		if ch in [".", "!", "?", "…"]:
			while i + 1 < para.length() and para[i + 1] in [".", "!", "?", "\"", "'", "”", "’", ")"]:
				i += 1
				cur += para[i]
			if i + 1 >= para.length() or para[i + 1] == " ":
				out.append(cur.strip_edges())
				cur = ""
		i += 1
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


## The text cut into pages that fit the screen, at paragraphs where it
## can, else between words.
func dialog_pages(text: String) -> Array[String]:
	var line_h := label.get_line_height() + label.get_theme_constant("line_spacing")
	var most := maxi(3, int((VIEW.y - 34) / line_h) - (3 if name_label.visible else 1))
	var fits := func(t: String) -> bool:
		label.text = t
		return label.get_line_count() <= most
	var pages: Array[String] = []
	var page := ""
	for para in text.split("\n\n"):
		var joined := para if page == "" else page + "\n\n" + para
		if fits.call(joined):
			page = joined
			continue
		if page != "":
			pages.append(page)
			page = ""
		if fits.call(para):
			page = para
			continue
		for word in para.split(" "):
			var w2 := word if page == "" else page + " " + word
			if fits.call(w2):
				page = w2
			else:
				pages.append(page)
				page = word
	if page != "" or pages.is_empty():
		pages.append(page)
	return pages


func _show_page() -> void:
	var text: String = pages.pop_front()
	if kind == "talk":
		# No labels, no counts, no hints: the line types out.
		label.text = text
		session.convo.set_last_line(text)
		label.visible_characters = 0
		typing = 0.0
		visible = true
		return
	label.visible_characters = -1
	typing = -1.0
	if not pages.is_empty() or not _notes.is_empty():
		text += "\n" + session.content.text("dialog_more")
	label.text = text
	visible = true
	# Grow the box to fit the text, and keep it centred.
	var line_h := label.get_line_height() + label.get_theme_constant("line_spacing")
	var h := label.get_line_count() * line_h + 14
	label.size.y = h - 12
	if name_label.visible:   # a note's heading, over its words
		h += HEAD_Y - 6.0
	size.y = maxi(76 if face.visible else 40, h)
	position.y = (VIEW.y - size.y) / 2.0
	if kind == "scene":
		position.y = ChoiceScreen.ROW.end.y - size.y   # low, so its people are seen


## Art Request 37: a still picture behind the talk during a Spend time (the
## two of them at that person's spot) and while the Humdrum Hour plays.
func update_backdrop() -> void:
	var want := ""
	if session.talking != null and not session.talking.scene.is_empty():
		var p := str(session.talking.scene["person"])
		want = "vig_st_trip" if str(session.talking.scene["kind"]) == "trip" else "vig_st_" + p
	elif kind == "radio" and session.talking != null and session.talking.hour.hour_on():
		want = "vig_humdrum_hour"
	# Hollowpine Woods: the boil and the finished star chart, as pictures.
	elif kind == "notice" and session.regions != null and session.regions.scene_pic != "":
		want = session.regions.scene_pic
	if want != "" and (not Art.has_picture(want) or not (visible or choice.visible)):
		want = ""
	if want == _backdrop_name:
		return
	if want == "" and session.regions != null and _backdrop_name == session.regions.scene_pic:
		session.regions.clear_scene_pic()
	_backdrop_name = want
	if _backdrop == null:
		_backdrop = ColorRect.new()
		(_backdrop as ColorRect).color = Color8(46, 36, 30)
		_backdrop.size = VIEW
		_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_backdrop_pic = TextureRect.new()
		_backdrop_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_backdrop_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_backdrop_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_backdrop_pic.size = VIEW
		_backdrop.add_child(_backdrop_pic)
		get_parent().add_child(_backdrop)
		# Under the talk box and the choice screen, whichever comes first.
		var at := get_index()
		if choice.get_parent() == get_parent():
			at = mini(at, choice.get_index())
		get_parent().move_child(_backdrop, at)
	var was := _backdrop.visible
	_backdrop.visible = want != ""
	if want != "":
		_backdrop_pic.texture = Art.texture(want)
		# Dialog Rework: the scene fades in; no menu between.
		if not was:
			_backdrop.modulate.a = 0.0
			create_tween().tween_property(_backdrop, "modulate:a", 1.0, session.tuning.num("dialog.fade_seconds"))


## The speaker's portrait for the talk box: Mark's portrait in the mood
## the line calls for, or a big crop of their sprite's head until one is
## drawn. "" hides it.
func set_face(person: String, mood: String) -> void:
	face.texture = null
	if person == "" or (not session.content.has("townsfolk", person) and person != "gord" and person != "ottoline" and not MooseBeaver.is_staff(person) and not Art.has_picture("portrait_%s_neutral" % person)):
		return
	var pic := "portrait_%s_%s" % [person, mood]
	if not Art.has_picture(pic):
		pic = "portrait_%s_neutral" % person
	if Art.has_picture(pic):
		face.texture = Art.texture(pic)
		return
	var sheet := str(session.content.row("townsfolk", person).get("sprite", "")) if session.content.has("townsfolk", person) else ""
	if sheet != "" and Art.has_picture(sheet):
		var head := AtlasTexture.new()
		head.atlas = Art.texture(sheet)
		head.region = Rect2(0, 4, 16, 16)
		face.texture = head


## The talk box's row of hearts, in its top right corner.
func _hearts_row(row: Control) -> void:
	hearts.add_child(row)
	row.position = Vector2(0, 0)
	hearts.position = Vector2(size.x - 6 - 10 * 7, 6)
