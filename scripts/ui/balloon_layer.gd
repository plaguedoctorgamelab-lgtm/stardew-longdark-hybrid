class_name BalloonLayer
extends Control
## Dialog Rework (0.10.27): quick lines float in small speech balloons over
## the speaker's head, out in the world: wave answers, passing hellos, calls
## and overheard chatter. Cream, a one-pixel dark outline and a tail,
## stretched to fit one short line; a call ("Ranger!") bounces. Drawn here
## at the screen's full resolution, in the game's text font. A balloon never
## asks for a press and never stops the ranger.

const PAD := Vector2(4, 2)
const FONT_SIZE := 7

var _shown: Array = []   # [{who, text, call, age, life, at}] this frame


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(480, 270)


## Each frame: the session's balloons over the people the town view draws
## (view null: none show, as in a room or the park).
func show_for(s: GameSession, view: TownView) -> void:
	_shown.clear()
	if view != null and s.convo != null:
		for b: Dictionary in s.convo.shown_balloons():
			var at := view.head_on_screen(str(b["who"]))
			if at == Vector2.INF:
				continue
			var e := b.duplicate()
			e["at"] = at
			_shown.append(e)
	visible = not _shown.is_empty()
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	# Newest first, nearest its speaker; an older balloon in the way moves
	# up above it, so an exchange reads as a little stack.
	var order := _shown.duplicate()
	order.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["age"]) < float(y["age"]))
	var placed: Array[Rect2] = []
	for b: Dictionary in order:
		var text := str(b["text"])
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		var w := ceilf(tw.x) + PAD.x * 2.0
		var h := ceilf(font.get_height(FONT_SIZE)) + PAD.y * 2.0
		var at: Vector2 = b["at"]
		var age := float(b["age"])
		var life := float(b["life"])
		# A call bounces for its first moments.
		var lift := 0.0
		if bool(b["call"]) and age < 1.2:
			lift = absf(sin(age * 9.0)) * 3.0 * (1.2 - age)
		var r := Rect2(Vector2(roundf(at.x - w / 2.0), roundf(at.y - h - 4.0 - lift)), Vector2(w, h))
		r.position.x = clampf(r.position.x, 2.0, size.x - w - 2.0)
		var lifted := false
		var moved := true
		while moved:
			moved = false
			for q: Rect2 in placed:
				if q.grow(1.0).intersects(r):
					r.position.y = q.position.y - h - 3.0
					moved = true
					lifted = true
		placed.append(r)
		r.position.y = maxf(r.position.y, 2.0)
		# Fades in and out.
		var a := clampf(minf(age / 0.2, (life - age) / 0.5), 0.0, 1.0)
		var ink := Color(KitStyle.INK, a)
		var cream := Color(KitStyle.CREAM, a)
		draw_rect(r.grow(1.0), ink)
		draw_rect(r, cream)
		# The tail, toward the speaker (a balloon lifted above a newer one
		# has none).
		if not lifted:
			_tail(r, at, ink, cream)
		draw_string(font, r.position + Vector2(PAD.x, PAD.y + font.get_ascent(FONT_SIZE)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(KitStyle.TEXT_DARK, a))


func _tail(r: Rect2, at: Vector2, ink: Color, cream: Color) -> void:
	var tx := clampf(at.x, r.position.x + 3.0, r.end.x - 3.0)
	var tail := PackedVector2Array([Vector2(tx - 3.0, r.end.y), Vector2(tx + 3.0, r.end.y), Vector2(tx, r.end.y + 4.0)])
	draw_colored_polygon(PackedVector2Array([tail[0] + Vector2(-1, 0), tail[1] + Vector2(1, 0), tail[2] + Vector2(0, 1.5)]), ink)
	draw_colored_polygon(tail, cream)
