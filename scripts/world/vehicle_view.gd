class_name VehicleView
extends Node2D
## Phase 6a: the canoe at the water's edge and the cart where it's parked
## (when the ranger isn't in them), Troll Badger Bridge's toll box once the
## bridge is mended, and the "trail closed" signs in winter.

const TILE := 16

var session: GameSession
var sort_root: Node2D
var _canoe: Sprite2D
var _cart: Sprite2D
var _toll: Sprite2D
var _railcar: Sprite2D
var _raft: Sprite2D
var _crates: Dictionary = {}   # site -> Sprite2D (Site Jobs Rework: supply crates)
var _signs: Array[Sprite2D] = []
var _signs_on: int = -1


func setup(s: GameSession, root: Node2D) -> void:
	session = s
	sort_root = root
	_canoe = _make("obj_canoe_beached")
	_cart = _make("vehicle_cart")
	_cart.region_enabled = true
	_cart.region_rect = Rect2(0, 0, 32, 32)
	_cart.offset = Vector2(-16, -28)
	_toll = _make("obj_toll_box")
	_railcar = _make("vehicle_railcar")
	_railcar.hframes = 4
	_railcar.offset = Vector2(-24, -32)
	_raft = _make("obj_ferry_raft")
	_raft.z_index = -1


## The parked cart shows the same driver as the moving one.
func dress(poses: Dictionary) -> void:
	_cart.texture = Art.texture(str(poses.get("cart", "vehicle_cart")))


func _make(art: String) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.centered = false
	if Art.has_picture(art):
		spr.texture = Art.texture(art)
		spr.offset = Vector2(-spr.texture.get_width() / 2.0, -spr.texture.get_height() + 4)
	spr.visible = false
	sort_root.add_child(spr)
	return spr


func _process(_delta: float) -> void:
	if session == null:
		return
	var outside := not session.place.in_building() and not session.place.in_town()
	var v := session.vehicles
	_canoe.visible = outside and v.has_canoe() and session.place.riding != "canoe" and v.canoe_pos != Vector2.INF
	if _canoe.visible:
		_canoe.position = (v.canoe_pos * TILE).round()
	_cart.visible = outside and v.has_cart() and session.place.riding != "cart" and v.cart_pos != Vector2.INF
	if _cart.visible:
		_cart.position = (v.cart_pos * TILE).round()
	_railcar.visible = outside and v.has_railcar() and v.railcar_pos != Vector2.INF
	if _railcar.visible:
		# The ranger rides on its deck: drawn under them as they pump. Its
		# handle goes by how far it has rolled, so it stops when the car does.
		var on := session.place.riding == "railcar"
		_railcar.position = ((v.railcar_pos + Vector2(0, session.tuning.num("railway.wheels_down_tiles"))) * TILE).round()
		_railcar.z_index = -1 if on else 0
		_railcar.frame = posmod(floori(v.railcar_pos.x * session.tuning.num("railway.frames_per_tile")), 4)
		_railcar.rotation = v.rail_slope(v.railcar_pos.x) * session.tuning.num("railway.tip")
		if on:
			_railcar.flip_h = session.place.facing == GameSession.FACING_LEFT
	# The ferry waits at whichever bank the ranger is nearer.
	var banks := v.ferry_ends()
	_raft.visible = outside and not banks.is_empty()
	if _raft.visible:
		var y: float = session.place.park_pos().y
		var south: bool = absf(y - banks[1].y) < absf(y - banks[0].y)
		_raft.position = ((banks[1] + Vector2(0, -1.5) if south else banks[0] + Vector2(0, 2.0)) * TILE).round()
	_update_crates(outside)
	var tb := v.toll_box_pos()
	_toll.visible = outside and tb != Vector2.INF
	if _toll.visible:
		_toll.position = (tb * TILE).round()
	var winter := 1 if outside and bool(v.land_state()["snowed"]) else 0
	if winter != _signs_on:
		_signs_on = winter
		for spr in _signs:
			spr.queue_free()
		_signs.clear()
		if winter == 1:
			for p: Array in session.world.meta.get("seasonal", {}).get("closed_signs", []):
				var spr := _make("obj_sign_closed_winter")
				spr.visible = true
				spr.position = ((Vector2(float(p[0]), float(p[1])) + Vector2(0.5, 1.0)) * TILE).round()
				_signs.append(spr)


## Site Jobs Rework: a crate by each site's notice post while it holds anything.
func _update_crates(outside: bool) -> void:
	var p := session.park
	for site: String in p.crates:
		var full := outside and not (p.crates[site] as Inventory).is_empty()
		if full and not _crates.has(site):
			var spr := _make("obj_supply_crate")
			spr.position = (p.crate_pos(site) * TILE).round()
			_crates[site] = spr
		if _crates.has(site):
			(_crates[site] as Sprite2D).visible = full
