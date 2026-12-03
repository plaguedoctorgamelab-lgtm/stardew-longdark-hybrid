class_name Hearts
extends RefCounted
## Hearts drawn the same way everywhere (Talking and Favors spec): ten
## slots, slots past a romance candidate's limit drawn locked, the next
## heart filled in quarters. Never numbers anywhere the player sees.

## How many quarters of the next heart are filled: 0 to 3.
static func quarters(g: GameSession, person: String) -> int:
	var per := g.tuning.integer("friendship.points_per_heart")
	if g.town.points(person) >= g.town.cap(person):
		return 0
	return clampi(roundi(float(g.town.points(person) % per) * 4.0 / float(per)), 0, 3)


## The row of ten hearts for a person, each px across.
static func row(g: GameSession, person: String, px: float) -> HBoxContainer:
	var per := g.tuning.integer("friendship.points_per_heart")
	return row_of(g.town.hearts(person), quarters(g, person), g.town.cap(person) / per, px)


static func row_of(full: int, q: int, cap: int, px: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 1)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 10:
		if i < full:
			h.add_child(_pic("ui_heart_full", px))
		elif i >= cap:
			h.add_child(_pic("ui_heart_locked", px))
		elif i == full and q > 0:
			h.add_child(piece(q, px))
		else:
			h.add_child(_pic("ui_heart_empty", px))
	return h


static func _pic(name: String, px: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Art.texture(name) if Art.has_picture(name) else null
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.custom_minimum_size = Vector2(px, px)
	r.size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A heart filled q quarters (0 to 4) from the left: an empty heart with
## the full one over it, cut to width.
static func piece(q: int, px: float) -> Control:
	# Art Request 37: Mark's quarter, half and three-quarter hearts.
	var drawn := {1: "ui_heart_quarter", 2: "ui_heart_half", 3: "ui_heart_three"}
	if drawn.has(q) and Art.has_picture(str(drawn[q])):
		return _pic(str(drawn[q]), px)
	if q >= 4:
		return _pic("ui_heart_full", px)
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_pic("ui_heart_empty", px))
	if q <= 0 or not Art.has_picture("ui_heart_full"):
		return c
	var full := Art.texture("ui_heart_full")
	var w := full.get_width() * clampi(q, 0, 4) / 4.0
	var a := AtlasTexture.new()
	a.atlas = full
	a.region = Rect2(0, 0, w, full.get_height())
	var r := TextureRect.new()
	r.texture = a
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.size = Vector2(px * w / float(full.get_width()), px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(r)
	return c


## A friendship gain in quarters of a heart, rounded, at least one.
static func gain_quarters(g: GameSession, points: int) -> int:
	var per := g.tuning.integer("friendship.points_per_heart")
	return maxi(1, roundi(float(points) * 4.0 / float(per)))


## A friendship gain in plain words: "about half a heart with Teo".
static func gain_words(g: GameSession, points: int, person: String) -> String:
	var q := gain_quarters(g, points)
	var key := "hr_gain_%d" % mini(q, 9)
	if q > 9:
		key = "hr_gain_many"
	var name := g.shops.first_name(person) if person != "" else ""
	return g.content.text(key, {"name": name})
