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
const STOOP_PX := 6
var _stoop: float = 0.0      # seconds left of a stoop
var _wave: float = 0.0       # seconds left of a wave (Art Request 37)


## Raises a hand for a moment: the ranger's wave.
func wave(seconds: float = 1.2) -> void:
	if vehicle == "" and Art.has_picture("ranger_wave"):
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


func _init() -> void:
	sprite = Sprite2D.new()
	sprite.texture = Art.texture("ranger")
	sprite.region_enabled = true
	sprite.centered = false
	sprite.offset = Vector2(-FRAME.x / 2.0, -FRAME.y + 2)
	add_child(sprite)


## Dresses the ranger: the base sheet ("ranger", or "ranger_nohat" under
## a new hat) and an overlay sheet for each piece worn over it.
func set_clothes(base: String, overlays: Array[String]) -> void:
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
		o.offset = sprite.offset
		o.region_rect = sprite.region_rect
		sprite.add_child(o)
		o.position = Vector2.ZERO
		_overlays.append(o)


## Holds the ranger still for a few frames: a tool has landed.
func freeze(frames: int) -> void:
	if motion:
		frozen = maxi(frozen, frames)


## Draws the ranger in a vehicle ("canoe", "cart"), or on foot ("").
func set_vehicle(kind: String) -> void:
	if kind == vehicle:
		return
	if vehicle == "":
		_base_texture = sprite.texture
	vehicle = kind
	for o in _overlays:
		o.visible = kind == ""
	if kind == "" or not VEHICLE_SHEETS.has(kind) or not Art.has_picture(VEHICLE_SHEETS[kind][0]):
		vehicle = ""
		sprite.texture = _base_texture if _base_texture != null else Art.texture("ranger")
		sprite.offset = Vector2(-FRAME.x / 2.0, -FRAME.y + 2)
		return
	sprite.texture = Art.texture(VEHICLE_SHEETS[kind][0])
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
		sprite.texture = Art.texture("ranger_wave")
		sprite.region_rect = Rect2((int(_wave * 5.0) % 2) * FRAME.x, facing * FRAME.y, FRAME.x, FRAME.y)
		for o in _overlays:
			o.visible = false
		sprite.position.y = 0.0
		return
	if _wave > 0.0 or sprite.texture == Art.texture("ranger_wave"):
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
