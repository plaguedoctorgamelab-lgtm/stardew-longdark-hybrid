class_name MapPaper
extends Control
## The paper of the folded map (docs/Folded Map Spec.md): the land, the
## trails and the railway, for one of the three views. The lab drew the land
## ahead (tools/bake_map.gd); the graphics card blends it, pencil where the
## ranger has surveyed and color where a region is complete, so it costs
## nothing to open. The trails come from the real ground. Nothing here is
## kept in a save: it is all worked out from the map, the regions and the land.

const DIR := "res://data/world/map/"
const DOT := 0.5                 # the map is drawn in dots half the size of the game's
const EDGE := 16                 # dots of empty paper round each picture
const FOLD := 264                # dots from one fold to the next: six squares of the grid
const CELL := 2                  # dots to a square of the busy grid
const WOBBLE := 14.0             # the hand's wobble, in tiles at most
const WOB_STEP := 8              # tiles to a point of the wobble's picture
const TRAIL_GROUNDS := ["trail", "boards", "trail_snowed", "sandbar"]
const PAPER := Color8(243, 232, 203)
const INK := Color8(72, 56, 44)
const PENCIL := Color8(104, 92, 82)
const TRAIL := Color8(152, 88, 54)
const SNOWED := Color8(112, 142, 176)    # a trail snowed in
const ICE := Color8(230, 242, 247)
const MAX_REGIONS := 8
const HIDES := 12                # tiles round an unfound place where no trail shows
const SCRAP := 20                # tiles of trail too few to draw alone
const STAGES := {"closed": 1, "blank": 2, "sketched": 2, "complete": 3}
const SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D color_pic : filter_nearest;
uniform sampler2D pencil_pic : filter_nearest;
uniform sampler2D paper_pic : filter_nearest, repeat_enable;
uniform sampler2D seen_pic : filter_linear;
uniform sampler2D foot_pic : filter_nearest;
uniform bool feet;
uniform sampler2D wobble_pic : filter_linear;
uniform vec4 paper : source_color;
uniform vec4 ink : source_color;
uniform vec4 pencil : source_color;
uniform vec4 ice_color : source_color;
uniform vec2 dots;
uniform vec2 from;
uniform vec2 first_tile;
uniform vec2 land_tiles;
uniform vec2 world_tiles;
uniform float scale;
uniform float edge;
uniform float fold;
uniform float wobble;
uniform bool ice;
uniform int stage[8];
uniform int covers;
uniform vec3 cover[8];          // a place to hide: its middle and how far round it, in dots
uniform vec2 cover_from[8];     // and where the ground laid over it is copied from

vec2 tile_at(vec2 p) {
	vec2 in_land = (p - edge) / scale;
	return in_land + first_tile + (texture(wobble_pic, in_land / land_tiles).rg - 0.5) * 2.0 * wobble;
}

float seen_at(vec2 p) {
	vec2 t = tile_at(p);
	float sum = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			sum += min(1.0, texture(seen_pic, (t + vec2(float(x), float(y)) * 2.0) / world_tiles).r * 255.0);
		}
	}
	return sum / 25.0;
}

void fragment() {
	vec2 p = floor(UV * dots) + 0.5 + from;
	vec3 sheet = texture(paper_pic, p / fold).rgb;
	vec3 c = paper.rgb * (sheet.r + 0.085);
	vec2 size = vec2(textureSize(color_pic, 0));
	if (p.x > 0.0 && p.y > 0.0 && p.x < size.x && p.y < size.y) {
		vec3 d = texture(pencil_pic, p / size).rgb * 255.0;
		int region = int(d.g / 30.0 + 0.5);
		int rim = int(d.b / 16.0 + 0.01);
		int wet = int(d.b + 0.5) - rim * 16;
		int st = region > 0 ? stage[region - 1] : 0;
		if (st == 1) {
			c *= 0.97;
			c = mix(c, pencil.rgb, sheet.g * 0.17);
		} else if (st == 2) {
			float s = seen_at(p) + (sheet.b - 0.5) * 0.5;
			c = mix(c, pencil.rgb, d.r / 255.0 * smoothstep(0.34, 0.6, s));
			if (ice && wet == 3) { c = mix(c, ice_color.rgb, 0.75 * smoothstep(0.34, 0.6, s)); }
			if (feet) {
				vec2 t = tile_at(p);
				vec2 in_tile = fract(t) * scale;
				if (int(t.x) % 2 == int(t.y) % 2 && in_tile.x < 1.0 && in_tile.y < 1.0 && texture(foot_pic, t / world_tiles).r > 0.0) { c = mix(c, pencil.rgb, 0.55); }
			}
		} else if (st == 3) {
			vec2 at = p;
			for (int i = 0; i < covers; i++) {
				if (distance(p, cover[i].xy) < cover[i].z) { at = p + cover_from[i]; }
			}
			vec3 land = texture(color_pic, at / size).rgb;
			if (ice && wet == 3) { land = mix(land, ice_color.rgb, 0.75); }
			c = land * (sheet.r + 0.085);
		}
		if (rim > 0) {
			int other = rim > 1 ? stage[rim - 2] : 0;
			if (max(st, other) >= 2) { c = mix(c, ink.rgb, 0.62); }
		}
	}
	COLOR = vec4(c, 1.0);
}
"""

static var _lines_file: Dictionary = {}

var session: GameSession
var view := ""
var scale_dots := 1.0            # dots to a tile in this view
var from := Vector2.ZERO         # the dot of the view's picture at the paper's top left
var land: ColorRect
var ways: Node2D
var bounds: Rect2i
var _shade: ShaderMaterial
var _seen: ImageTexture
var _feet: ImageTexture
var _pics: Dictionary = {}       # view -> its two pictures, loaded ahead
var _noises: Array = []
var _mask := PackedByteArray()
var _fords: Dictionary = {}      # tiles of water the trail wades, by their place in _mask
var _regions := PackedByteArray()
var _trails: Dictionary = {}     # square of ground -> its lines (MapTrails)
var _near: Dictionary = {}       # tile of trail -> the tiles its lines go to
var version := 0                 # goes up each time the lines are picked
var _rail := PackedVector2Array()
var _snowy: Dictionary = {}      # tiles of trail snowed in
var _changed: Dictionary = {}    # squares of ground to work out again
var _known := -1                 # how many places were known when the lines were picked
var _stale := true               # the lines to draw must be picked again
var _pencil := PackedVector2Array()
var _color := PackedVector2Array()
var _snowed := PackedVector2Array()
var _ice := PackedVector2Array()  # where the river can be crossed on foot
var _rails := [PackedVector2Array(), PackedVector2Array()]
var _ties := [PackedVector2Array(), PackedVector2Array()]


## The noises everything hand-drawn is wobbled by: two for the lines, two
## for the shading.
static func noises() -> Array:
	var out := []
	for pair: Array in [[1, 0.012], [2, 0.012], [3, 0.05], [4, 0.02]]:
		var one := FastNoiseLite.new()
		one.seed = pair[0]
		one.frequency = pair[1]
		out.append(one)
	return out


static func wobble(t: Vector2, n: Array) -> Vector2:
	return Vector2((n[0] as FastNoiseLite).get_noise_2dv(t), (n[1] as FastNoiseLite).get_noise_2dv(t)) * WOBBLE


## Where a spot of the park is drawn, in tiles: the wobble undone.
static func drawn_at(t: Vector2, n: Array) -> Vector2:
	var at := t
	for i in 4:
		at = t - wobble(at, n)
	return at


## The dot of a view's picture a drawn spot falls on.
static func dot(at: Vector2, land_box: Rect2i, k: float) -> Vector2:
	return (at - Vector2(land_box.position)) * k + Vector2.ONE * EDGE


static func picture_size(tiles: Vector2i, k: float) -> Vector2i:
	return Vector2i((Vector2(tiles) * k).ceil()) + Vector2i.ONE * EDGE * 2


static func cells(size: Vector2i) -> Vector2i:
	return Vector2i(ceili(size.x / float(CELL)), ceili(size.y / float(CELL)))


## What the lab worked out ahead besides the pictures (tools/bake_map.gd).
static func baked() -> Dictionary:
	if _lines_file.is_empty():
		var f := FileAccess.open(DIR + "lines.dat", FileAccess.READ)
		_lines_file = f.get_var()
	return _lines_file


func setup(s: GameSession, room: Vector2) -> void:
	session = s
	size = room
	clip_contents = true
	bounds = s.world.baked_bounds()
	_noises = noises()
	var b := baked()
	_mask = (b["mask"] as PackedByteArray).decompress(bounds.size.x * bounds.size.y, FileAccess.COMPRESSION_DEFLATE)
	_regions = (b["regions"] as PackedByteArray).decompress(bounds.size.x * bounds.size.y / 4, FileAccess.COMPRESSION_DEFLATE)
	_trails = (b["trails"] as Dictionary).duplicate()
	_join_all()
	_fords = b["fords"]
	_rail = b["rail"]
	land = ColorRect.new()
	land.size = room
	land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_shade.shader = sh
	land.material = _shade
	add_child(land)
	for v: String in s.tuning.value("map.view_dots"):
		_pics[v] = [load(DIR + v + "_color.png"), load(DIR + v + "_pencil.png")]
	ways = Node2D.new()
	ways.draw.connect(_draw_ways)
	add_child(ways)
	for set_up: Array in [["paper", PAPER], ["ink", INK], ["pencil", PENCIL], ["ice_color", ICE], ["dots", room / DOT], ["first_tile", Vector2(bounds.position)], ["land_tiles", Vector2(bounds.size)],
			["world_tiles", Vector2(s.world.width, s.world.height)], ["edge", float(EDGE)], ["fold", float(FOLD)], ["wobble", WOBBLE], ["paper_pic", load(DIR + "paper.png")], ["wobble_pic", _wobble_picture()]]:
		_shade.set_shader_parameter(set_up[0], set_up[1])
	_draw_ahead()
	s.world.tile_changed.connect(_on_tile)
	for t: Vector2i in s.world.changed_tiles():
		_on_tile(t)


## Draws one speck of the paper out of sight as the game starts. The first
## time a computer meets the shader its graphics card takes a moment to get it
## ready, and the map would open late for it.
func _draw_ahead() -> void:
	var out_of_sight := SubViewport.new()
	out_of_sight.name = "DrawnAhead"
	out_of_sight.size = Vector2i(2, 2)
	out_of_sight.disable_3d = true
	out_of_sight.render_target_update_mode = SubViewport.UPDATE_ONCE
	var speck := ColorRect.new()
	speck.size = Vector2(2, 2)
	speck.material = _shade
	out_of_sight.add_child(speck)
	add_child(out_of_sight)


func _wobble_picture() -> ImageTexture:
	var s := bounds.size / WOB_STEP
	var im := Image.create(s.x, s.y, false, Image.FORMAT_RGF)
	for y in s.y:
		for x in s.x:
			var w := wobble(Vector2(bounds.position) + (Vector2(x, y) + Vector2(0.5, 0.5)) * WOB_STEP, _noises) / WOBBLE / 2.0 + Vector2(0.5, 0.5)
			im.set_pixel(x, y, Color(w.x, w.y, 0))
	return ImageTexture.create_from_image(im)


## A tile of ground is not what it was: the trails near it are worked out
## again when next drawn. (-1, -1) means the whole park may have changed.
func _on_tile(t: Vector2i) -> void:
	if t.x < 0:
		_trails = (baked()["trails"] as Dictionary).duplicate()
		_join_all()
		_mask = (baked()["mask"] as PackedByteArray).decompress(_mask.size(), FileAccess.COMPRESSION_DEFLATE)
		_changed.clear()
		_snowy.clear()
		_stale = true
		for changed: Vector2i in session.world.changed_tiles():
			_on_tile(changed)
		return
	var at := t - bounds.position
	if at.x < 0 or at.y < 0 or at.x >= bounds.size.x or at.y >= bounds.size.y:
		return
	var ground := session.world.ground_at(t)
	if ground == "dug_earth":
		return        # a badger's hole: the trail is still there, to be filled
	var i := at.y * bounds.size.x + at.x
	# A ford the lab drew the trail over stays one while there's a way across.
	var on := 1 if TRAIL_GROUNDS.has(ground) or (_fords.has(i) and ground != "deep_water") else 0
	if ground == "trail_snowed":
		_snowy[at] = true
	else:
		_snowy.erase(at)
	if on == 1 or ground in ["ice", "deep_water"]:
		_stale = true        # a trail snowed in, or ice to cross by
	if _mask[i] == on:
		return
	_mask[i] = on
	_stale = true
	for y in range((at.y - MapTrails.REACH - 2) / MapTrails.BLOCK, (at.y + MapTrails.REACH + 2) / MapTrails.BLOCK + 1):
		for x in range((at.x - MapTrails.REACH - 2) / MapTrails.BLOCK, (at.x + MapTrails.REACH + 2) / MapTrails.BLOCK + 1):
			_changed[Vector2i(x, y)] = true


## A sheet of the same paper with nothing on it, for the plan of Humdrum.
func blank_sheet() -> ColorRect:
	var out := ColorRect.new()
	out.size = size
	out.material = _shade.duplicate()
	(out.material as ShaderMaterial).set_shader_parameter("from", Vector2(-FOLD * 10.0, -FOLD * 10.0 + 21.0))
	(out.material as ShaderMaterial).set_shader_parameter("color_pic", _pics["whole"][0])
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


## The middle of a region as it's drawn, in tiles of the park.
func region_middle(id: String) -> Vector2:
	return (baked()["boxes"][session.regions.region_ids().find(id)] as Rect2).get_center()


## Works out the trails again round every changed tile, or round a few.
func patch_trails(most: int = 1 << 30) -> void:
	for block: Vector2i in _changed.keys().slice(0, most):
		_changed.erase(block)
		for q: Array in _trails.get(block, []):
			for k in 2:
				var old: Array = _near[q[k]]
				old.erase(q[1 - k])
				if old.is_empty():
					_near.erase(q[k])
		var l := MapTrails.lines_in(_mask, bounds.size.x, block)
		_join(l)
		for q: Array in l:
			q[2] = drawn_at((q[2] as Vector2) + Vector2(bounds.position), _noises)
			q[3] = drawn_at((q[3] as Vector2) + Vector2(bounds.position), _noises)
		if l.is_empty():
			_trails.erase(block)
		else:
			_trails[block] = l


func _join_all() -> void:
	_near = {}
	for block: Vector2i in _trails:
		_join(_trails[block])


func _join(l: Array) -> void:
	for q: Array in l:
		for k in 2:
			if not _near.has(q[k]):
				_near[q[k]] = []
			(_near[q[k]] as Array).append(q[1 - k])


## Brings the paper up to date with the game.
func refresh() -> void:
	var d := session.map.take_dirty()
	if _seen == null or d["all"] or not (d["chunks"] as Array).is_empty():
		_stale = true
		var seen := Image.create_from_data(session.map.width, session.map.height, false, Image.FORMAT_L8, session.map.revealed)
		var feet := Image.create_from_data(session.map.width, session.map.height, false, Image.FORMAT_L8, session.map.traced)
		if _seen == null:
			_seen = ImageTexture.create_from_image(seen)
			_feet = ImageTexture.create_from_image(feet)
			_shade.set_shader_parameter("seen_pic", _seen)
			_shade.set_shader_parameter("foot_pic", _feet)
		else:
			_seen.update(seen)
			_feet.update(feet)
	_shade.set_shader_parameter("ice", session.world.frozen)
	var st := stages()
	if st != _shade.get_shader_parameter("stage"):
		_stale = true
		_shade.set_shader_parameter("stage", st)
	_cover_up()
	# A place found or seen, even with no new ground, opens the way to it.
	var known := session.map.mapped_landmarks.size() * 1000 + session.map.sighted.size()
	if known != _known:
		_known = known
		_stale = true
	if _stale:
		patch_trails()
		_pick_lines(st)
		_stale = false
		version += 1
		ways.queue_redraw()


## Lays ground over the ponds and islands that are places not yet found, so a
## region's color never gives them away.
func _cover_up() -> void:
	var at := PackedVector3Array()
	var copy := PackedVector2Array()
	for id: String in baked()["covers"]:
		if session.map.is_landmark_mapped(id):
			continue
		var c: Array = baked()["covers"][id]
		var p := dot_of(c[0])
		at.append(Vector3(p.x, p.y, float(c[1]) * scale_dots))
		copy.append((c[2] as Vector2) * scale_dots)
	_shade.set_shader_parameter("covers", at.size())
	at.resize(MAX_REGIONS)
	copy.resize(MAX_REGIONS)
	_shade.set_shader_parameter("cover", at)
	_shade.set_shader_parameter("cover_from", copy)


## How each region is drawn, in the order of the regions: see STAGES.
func stages() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(MAX_REGIONS)
	var ids := session.regions.region_ids()
	for i in ids.size():
		out[i] = STAGES[session.regions.stage(ids[i])]
	return out


## Turns to a view: "whole", "region" or "close".
func show_view(id: String) -> void:
	if view == id:
		return
	view = id
	scale_dots = float((session.tuning.value("map.view_dots") as Dictionary)[id])
	_shade.set_shader_parameter("scale", scale_dots)
	_shade.set_shader_parameter("feet", id == "close")
	_shade.set_shader_parameter("color_pic", _pics[id][0])
	_shade.set_shader_parameter("pencil_pic", _pics[id][1])
	_cover_up()
	ways.queue_redraw()


## Moves the paper so a dot of the view's picture is at its top left.
func scroll(to: Vector2) -> void:
	from = to.round()
	_shade.set_shader_parameter("from", from)
	var k := scale_dots * DOT
	ways.scale = Vector2.ONE * k
	ways.position = (Vector2.ONE * EDGE - from) * DOT - Vector2(bounds.position) * k


## The dot of this view's picture a spot of the park is drawn on.
func dot_of(t: Vector2) -> Vector2:
	return dot(drawn_at(t, _noises), bounds, scale_dots)


## Which region a tile is drawn in, by its number from 0, or -1.
func region_of(t: Vector2i) -> int:
	return _regions[t.y / 2 * (bounds.size.x / 2) + t.x / 2] - 1


## Picks the lines to draw: what the ranger has walked near, and, in a
## complete region, the trails that join those up.
func _pick_lines(st: PackedInt32Array) -> void:
	_pencil = PackedVector2Array()
	_color = PackedVector2Array()
	_snowed = PackedVector2Array()
	var shown := session.map.revealed
	var wide := session.map.width
	var off := bounds.position.y * wide + bounds.position.x
	var left_out := _left_out(st)
	for block: Vector2i in _trails:
		for l: Array in _trails[block]:
			var a: Vector2i = l[0]
			var r := region_of(a)
			if r < 0 or st[r] < 2:
				continue
			var c: Vector2i = l[1]
			var seen := shown[off + a.y * wide + a.x] == 1 and shown[off + c.y * wide + c.x] == 1
			if st[r] == 3:
				if not seen and (left_out.has(a) or left_out.has(c)):
					continue
				if _snowy.has(a):
					_snowed.append(l[2])
					_snowed.append(l[3])
				else:
					_color.append(l[2])
					_color.append(l[3])
			elif seen and _snowy.has(a):
				_snowed.append(l[2])
				_snowed.append(l[3])
			elif seen and (a.x + a.y + c.x + c.y) % 11 < 7:
				_pencil.append(l[2])
				_pencil.append(l[3])
	_pick_rail(st)
	_ice = PackedVector2Array()
	for v: Array in session.world.meta.get("seasonal", {}).get("ice_crossing", []):
		var t := Vector2i(int(v[0]), int(v[1]))
		if session.world.ground_at(t) == "ice" and session.map.is_revealed(t):
			_ice.append(drawn_at(Vector2(t) + Vector2(0.5, 0.5), _noises))


## Every line on the paper now, as pairs of points in drawn tiles.
func drawn_lines() -> Array[PackedVector2Array]:
	return [_pencil, _color, _snowed, _rails[0], _rails[1]]


## The trails of a complete region that stay off the map: a dead end the
## ranger hasn't walked, and the way to a place not yet found.
func _left_out(st: PackedInt32Array) -> Dictionary:
	if not st.has(3):
		return {}
	var wide := session.map.width
	return secret_ways(_near, session.regions.unfound_spots(), bounds, session.map.revealed, bounds.position.y * wide + bounds.position.x, wide)


## The tiles of trail that would give a place away: `near` is each tile's
## neighbours along the lines, `hidden` the places not found, and `shown` what
## has been walked, `off` and `wide` saying where a tile is in it. The lab asks
## with nothing found and nothing walked, to grow its trees over those trails.
static func secret_ways(near: Dictionary, hidden: Array[Vector2], land_box: Rect2i, shown: PackedByteArray, off: int, wide: int) -> Dictionary:
	var out := {}
	var ends: Array[Vector2i] = []
	for a: Vector2i in near:
		if shown[off + a.y * wide + a.x] == 0 and (near[a] as Array).size() < 2:
			ends.append(a)
	for p: Vector2 in hidden:
		var at := Vector2i(p) - land_box.position
		for y in range(at.y - HIDES, at.y + HIDES + 1):
			for x in range(at.x - HIDES, at.x + HIDES + 1):
				var a := Vector2i(x, y)
				if near.has(a) and shown[off + y * wide + x] == 0:
					ends.append(a)
	while not ends.is_empty():
		var a: Vector2i = ends.pop_back()
		if out.has(a):
			continue
		out[a] = true
		for c: Vector2i in near[a]:
			if out.has(c) or shown[off + c.y * wide + c.x] == 1:
				continue
			if (near[c] as Array).filter(func(q: Vector2i) -> bool: return not out.has(q)).size() < 2:
				ends.append(c)
	# What's left and joins nothing the ranger has walked may be a mere scrap.
	var been := {}
	for a: Vector2i in near:
		if been.has(a) or out.has(a) or shown[off + a.y * wide + a.x] == 1:
			continue
		var piece: Array[Vector2i] = [a]
		been[a] = true
		var joins := false
		var i := 0
		while i < piece.size():
			for c: Vector2i in near[piece[i]]:
				if shown[off + c.y * wide + c.x] == 1:
					joins = true
				elif not been.has(c) and not out.has(c):
					been[c] = true
					piece.append(c)
			i += 1
		if not joins and piece.size() < SCRAP:
			for c in piece:
				out[c] = true
	return out


func _pick_rail(st: PackedInt32Array) -> void:
	_rails = [PackedVector2Array(), PackedVector2Array()]
	_ties = [PackedVector2Array(), PackedVector2Array()]
	for i in _rail.size() - 1:
		var t := Vector2i(_rail[i].round())
		var r := region_of((t - bounds.position).clamp(Vector2i.ZERO, bounds.size - Vector2i.ONE))
		if r < 0 or st[r] < 2 or (st[r] == 2 and not session.map.is_revealed(t)):
			continue
		var how := 0 if st[r] == 3 else 1
		_rails[how].append(_rail[i])
		_rails[how].append(_rail[i + 1])
		if i % 3 == 0:
			var across := (_rail[i + 1] - _rail[i]).orthogonal().normalized()
			_ties[how].append(_rail[i] + across)
			_ties[how].append(_rail[i] - across)


func _draw_ways() -> void:
	var px := 1.0 / (scale_dots * DOT)     # one of the game's own dots, in tiles
	for p in _ice:
		ways.draw_rect(Rect2(p - Vector2.ONE * 0.75, Vector2.ONE * 1.5), ICE)
	for q: Array in [[_pencil, PENCIL, 0.75], [_color, TRAIL, 1.0], [_snowed, SNOWED, 1.0], [_rails[1], PENCIL, 0.5], [_rails[0], INK, 0.5]]:
		if not (q[0] as PackedVector2Array).is_empty():
			ways.draw_multiline(q[0], q[1], float(q[2]) * px)
	for how in 2:
		var ties := PackedVector2Array()
		for i in range(0, _ties[how].size(), 2):
			var mid: Vector2 = (_ties[how][i] + _ties[how][i + 1]) / 2.0
			for e in 2:
				ties.append(mid + (_ties[how][i + e] - mid) * 1.5 * px)
		if not ties.is_empty():
			ways.draw_multiline(ties, INK if how == 0 else PENCIL, 0.5 * px)
