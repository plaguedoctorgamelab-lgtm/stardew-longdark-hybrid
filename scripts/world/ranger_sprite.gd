class_name RangerSprite
extends Node2D
## Shows the ranger: 16 by 32, four facings, a four-frame walk. The sheet has
## rows for down, right, up and left. The node's position is the feet.

const FRAME := Vector2i(16, 32)
const FRAMES_PER_SECOND := 8.0

var sprite: Sprite2D
var _anim: float = 0.0
var _still: float = 0.0     # seconds standing still, for the idle bob
var frozen: int = 0         # frames left of a hit-stop: the ranger holds still
## The idle bob (Graphics Polish): after `bob_delay` seconds still, the
## ranger rises a pixel and settles, once each `bob_period` seconds.
var bob_delay: float = 2.0
var bob_period: float = 2.4
var motion: bool = true
var _overlays: Array[Sprite2D] = []   # clothes drawn over the ranger (Phase 4)
## Phase 6a: in the canoe or the cart the ranger is drawn as the vehicle's
## sheet (4 rows: down, right, up, left; 32 x 32 frames).
var vehicle: String = ""
var _base_texture: Texture2D
var _poses: Dictionary = {}   # wave, canoe and cart -> a chosen look's pictures; today's when empty
const STOOP_PX := 6
const ON_FOOT := Vector2(-FRAME.x / 2.0, -FRAME.y + 2)   # the picture from the feet
var _stoop: float = 0.0      # seconds left of a stoop
var _wave: float = 0.0       # seconds left of a wave (Art Request 37)


## Raises a hand for a moment: the ranger's wave.
func wave(seconds: float = 1.2) -> void:
	if vehicle == "" and Art.has_picture(_pose("wave")):
		_wave = seconds


## Stoops over something on the ground for a moment. Walking off ends it.
func stoop(seconds: float) -> void:
	if motion and vehicle == "":
		_stoop = seconds


## Shows how the ranger feels for a moment: a picture over the head, and for
## the cold a shiver.
func feel(what: String, seconds: float) -> void:
	if _feeling == null:
		_feeling = Sprite2D.new()
		_feeling.position = Vector2(0, -FRAME.y - 4)
		add_child(_feeling)
	_feeling.texture = Art.texture({"energy": "emote_sleep", "warmth": "emote_sweat"}[what])
	_feel_left = seconds
	_shivers = what == "warmth" and motion


var _feeling: Sprite2D
var _feel_left: float = 0.0
var _shivers: bool = false


func _show_feeling(delta: float) -> void:
	if _feeling == null:
		return
	_feel_left -= delta
	_feeling.visible = _feel_left > 0.0
	sprite.position.x = float(int(_feel_left * 20.0) % 2) if _shivers and _feel_left > 0.0 else 0.0


const VEHICLE_SHEETS := {"canoe": ["ranger_canoe", 2], "cart": ["vehicle_cart", 1]}


## The picture for waving ("wave") or a vehicle: the look's, or today's.
func _pose(kind: String) -> String:
	return str(_poses.get(kind, VEHICLE_SHEETS[kind][0] if VEHICLE_SHEETS.has(kind) else "ranger_wave"))


func _init() -> void:
	sprite = Sprite2D.new()
	sprite.texture = Art.texture("ranger")
	sprite.region_enabled = true
	sprite.centered = false
	sprite.offset = ON_FOOT
	add_child(sprite)


## Dresses the ranger: the base sheet ("ranger", or "ranger_nohat" under
## a new hat) and an overlay sheet for each piece worn over it. `poses`:
## a chosen look's own pictures for waving and riding.
func set_clothes(base: String, overlays: Array[String], poses: Dictionary = {}) -> void:
	_poses = poses
	if vehicle != "":
		sprite.texture = Art.texture(_pose(vehicle))
	if Art.has_picture(base):
		_base_texture = Art.texture(base)
		if vehicle == "":
			sprite.texture = _base_texture
	for o in _overlays:
		o.queue_free()
	_overlays.clear()
	for name in overlays:
		if not Art.has_picture(name):
			continue
		var o := Sprite2D.new()
		o.texture = Art.texture(name)
		o.region_enabled = true
		o.centered = false
		o.offset = ON_FOOT
		o.region_rect = sprite.region_rect
		sprite.add_child(o)
		o.position = Vector2.ZERO
		o.visible = vehicle == ""
		_overlays.append(o)


## Holds the ranger still for a few frames: a tool has landed.
func freeze(frames: int) -> void:
	if motion:
		frozen = maxi(frozen, frames)


## Draws the ranger in a vehicle ("canoe", "cart"), or on foot ("").
## The railcar has no picture with the ranger in it: they stand on its deck,
## dressed as on foot.
func set_vehicle(kind: String) -> void:
	if not VEHICLE_SHEETS.has(kind) or not Art.has_picture(_pose(kind)):
		kind = ""
	if kind == vehicle:
		return
	if vehicle == "":
		_base_texture = sprite.texture
	vehicle = kind
	for o in _overlays:
		o.visible = kind == ""
	if kind == "":
		sprite.texture = _base_texture if _base_texture != null else Art.texture("ranger")
		sprite.offset = ON_FOOT
		return
	sprite.texture = Art.texture(_pose(kind))
	sprite.offset = Vector2(-16, -26)


func show_state(pixel_pos: Vector2, facing: int, walking: bool, delta: float) -> void:
	if frozen > 0:
		frozen -= 1
		return
	position = pixel_pos.round()
	_show_feeling(delta)
	if vehicle != "":
		if walking:
			_anim += delta * 3.0
		var cols: int = VEHICLE_SHEETS[vehicle][1]
		sprite.region_rect = Rect2((int(_anim) % cols) * 32, facing * 32, 32, 32)
		sprite.position.y = 0.0
		return
	if _wave > 0.0 and not walking:
		_wave -= delta
		sprite.texture = Art.texture(_pose("wave"))
		sprite.region_rect = Rect2((int(_wave * 5.0) % 2) * FRAME.x, facing * FRAME.y, FRAME.x, FRAME.y)
		for o in _overlays:
			o.visible = false
		sprite.position.y = 0.0
		return
	if _wave > 0.0 or sprite.texture == Art.texture(_pose("wave")):
		_wave = 0.0
		sprite.texture = _base_texture if _base_texture != null else Art.texture("ranger")
		for o in _overlays:
			o.visible = true
	if walking:
		_anim += delta * FRAMES_PER_SECOND
		_still = 0.0
	else:
		_anim = 0.0
		_still += delta
	var frame := int(_anim) % 4
	_stoop = 0.0 if walking else maxf(0.0, _stoop - delta)
	var down := STOOP_PX if _stoop > 0.0 else 0   # stooped: the body is lower and the legs are folded away
	sprite.region_rect = Rect2(frame * FRAME.x, facing * FRAME.y, FRAME.x, FRAME.y - down)
	for o in _overlays:
		o.region_rect = sprite.region_rect
	sprite.position.y = float(down) if down > 0 else (-1.0 if bob_up() else 0.0)


## Whether the idle bob has the ranger risen a pixel just now.
func bob_up() -> bool:
	if not motion or _still < bob_delay:
		return false
	return fmod(_still - bob_delay, bob_period) < bob_period * 0.4


# --- a chosen look (Strange addition) --------------------------------------------------------
# Body, hair and hat are sheets that lie on each other (tools/cut_ranger_looks.py).
# Skin and hair are drawn in one set of colors, which the chosen ones replace.
# Each picture is put together once and kept in Art by its name.

const MOODS: Array[String] = ["bright", "content", "okay", "low", "tired"]
const CELL := Vector2i(32, 32)   # a vehicle's frame, and a mood face


## The name of one of a look's pictures: "walk", "hair", "wave", "canoe",
## "cart" or "face_<mood>", put together if it hasn't been yet.
static func look_sheet(w: Wardrobe, what: String) -> String:
	var name := "look_%s_%s" % [what, "_".join(PackedStringArray(w.look.values()))]
	if what != "walk":
		name += "_" + "_".join(PackedStringArray(w.worn.values()))
	if Art.has_picture(name):
		return name
	var img: Image
	match what:
		"walk":
			img = _painted(w, "ranger_body_" + w.look_part("body"))
		"hair":
			img = _hair(w)
		"wave":
			img = _waving(w)
		"canoe":
			img = _paddling(w)
		"cart":
			img = _driving(w)
		_:
			img = _mood_face(w, what.trim_prefix("face_"))
	Art.keep(name, img)
	return name


static func _sheet_image(name: String) -> Image:
	var img: Image = Art.image(name).duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


## A sheet with its skin and hair in the look's colors.
static func _painted(w: Wardrobe, name: String) -> Image:
	var swap := {}
	for kind: String in ["skin", "color"]:
		for r: Dictionary in w.content.rows("ranger_looks"):
			if str(r["kind"]) == kind and bool(r.get("drawn", false)):
				_swaps(swap, r["colors"], w.look_row(kind)["colors"])
	return _recolored(_sheet_image(name), swap)


static func _swaps(swap: Dictionary, from: Array, to: Array) -> void:
	for i in mini(from.size(), to.size()):
		swap[_rgba(from[i])] = _rgba(to[i])


static func _rgba(c: Array) -> int:
	return Color8(int(c[0]), int(c[1]), int(c[2])).to_abgr32()


static func _recolored(img: Image, swap: Dictionary) -> Image:
	var px := img.get_data().to_int32_array()
	for i in px.size():
		var c := px[i] & 0xffffffff
		if swap.has(c):
			px[i] = swap[c]
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, px.to_byte_array())


static func _lay(on: Image, img: Image, from: Rect2i, at: Vector2i) -> void:
	on.blend_rect(img, from, at)


## The hair, cut off above the brim when there is a hat.
static func _hair(w: Wardrobe) -> Image:
	var img := _painted(w, "ranger_hair_" + w.look_part("hair"))
	if w.hat_sheet() != "":
		for r in 4:
			img.fill_rect(Rect2i(0, r * FRAME.y, img.get_width(), w.tuning.integer("ranger_look.under_hat_from")), Color.TRANSPARENT)
	return img


## Two frames each way: the ranger standing, one arm up.
static func _waving(w: Wardrobe) -> Image:
	var out := Image.create_empty(FRAME.x * 2, FRAME.y * 4, false, Image.FORMAT_RGBA8)
	var under := _painted(w, "ranger_body_" + w.look_part("body"))
	var over := w.overlays()
	var hair_at := over.find(look_sheet(w, "hair"))
	var clear: Array = w.tuning.value("ranger_look.wave_clear")
	for r in 4:
		for k in 2:
			var at := Vector2i(k, r) * FRAME
			var stand := Rect2i(Vector2i(0, r) * FRAME, FRAME)
			_lay(out, under, stand, at)
			for i in over.size():
				if i == hair_at and r % 2 == 0:
					# The arm that waves isn't hanging at the side as well.
					out.fill_rect(Rect2i(at + Vector2i(int(clear[0]), int(clear[1])), Vector2i(FRAME.x - int(clear[0]), int(clear[2]))), Color.TRANSPARENT)
				_lay(out, _sheet_image(over[i]), stand, at)
	_lay(out, _painted(w, "ranger_arm_wave"), Rect2i(Vector2i.ZERO, out.get_size()), Vector2i.ZERO)
	return out


## The canoe, with the look's own head, hair and hat on its paddler.
static func _paddling(w: Wardrobe) -> Image:
	var out := _painted(w, "ranger_canoe_seat")
	var places: Array = w.tuning.value("ranger_look.canoe")
	var head := Vector2i(FRAME.x, w.tuning.integer("ranger_look.head_rows"))
	var hair := Vector2i(FRAME.x, w.tuning.integer("ranger_look.hair_rows"))
	var sheets: Array = [[_painted(w, "ranger_body_" + w.look_part("body")), head], [_sheet_image(look_sheet(w, "hair")), hair]]
	if w.hat_sheet() != "":
		sheets.append([_sheet_image(w.hat_sheet()), head])
	for f in places.size():
		var at := Vector2i(f % 2, f / 2) * CELL + Vector2i(int(places[f][0]), int(places[f][1]))
		for s: Array in sheets:
			_lay(out, s[0], Rect2i(Vector2i(0, f / 2) * FRAME, s[1]), at)
	return out


## The cart: the face in its window, with the hat worn in its own colors, or
## hair where the hat was if there is none.
static func _driving(w: Wardrobe) -> Image:
	var img := _painted(w, "vehicle_cart_look")
	if w.hat_sheet() == w.look_row("hat")["part"] and w.hat_sheet() != "":
		return img
	var swap := {}
	var hat := w.hat_sheet()
	_swaps(swap, w.content.row("ranger_looks", w.look_choices("hat")[0])["colors"], w.look_row("color")["colors"] if hat == "" else _main_colors(_sheet_image(hat)))
	return _recolored(img, swap)


## A picture's colors, the most used first, without its dark outline.
static func _main_colors(img: Image) -> Array:
	var count := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.v > 0.5:
				var key := [c.r8, c.g8, c.b8]
				count[key] = int(count.get(key, 0)) + 1
	var out := count.keys()
	out.sort_custom(func(a: Array, b: Array) -> bool: return count[a] > count[b])
	return out


static func _mood_face(w: Wardrobe, mood: String) -> Image:
	var out := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	_lay(out, _painted(w, "face_look_" + w.look_part("body")), Rect2i(Vector2i(MOODS.find(mood), 0) * CELL, CELL), Vector2i.ZERO)
	var hair := _painted(w, "face_hair_" + w.look_part("hair"))
	# The faces know the ranger hat only; under any other, the hair shows.
	var hatted := w.hat_sheet() != "" and w.hat_sheet() == w.look_part("hat")
	if hatted:
		hair.fill_rect(Rect2i(0, 0, CELL.x, w.tuning.integer("ranger_look.face_under_hat_from")), Color.TRANSPARENT)
	_lay(out, hair, Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)
	if hatted:
		_lay(out, _sheet_image("face_hat"), Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)
	return out
