extends SceneTree
## Draws the park's land for the folded map (docs/Folded Map Spec.md, section
## 2), once, so the game never has to: the last step of making the world.
## Run it after tools/bake_world.py, or after a change to a region's shape.
##
## For each of the map's three views it writes two pictures to
## data/world/map/: <view>_color.png, the land of a complete region, and
## <view>_pencil.png, which isn't for looking at: red is how dark the pencil
## is, green the region (30 for each, 0 outside the park), blue the border
## (16 for each region it is a border with) and 1 where there is water, 3
## where it's the lake. paper.png is the paper: red its shade, green the
## hatching of a closed region, blue a little roughness.
## lines.dat holds the trails, the railway, where the regions and the busy
## spots are, and the mark that says which world it was all drawn from.
##
## Run: godot --headless --path . -s tools/bake_map.gd
##      then godot --headless --path . --import
##      then godot --headless --path . -s tools/bake_map.gd -- names
## The last finds the spot for every place's name (names.json), with the whole
## park mapped. Run it again after a change to a place, its name or its icon.

const OUT := "res://data/world/map/"
const INK := Color8(72, 56, 44)
const FOREST := Color8(182, 200, 150)
const MEADOW := Color8(236, 224, 158)
const ROCK := Color8(208, 192, 166)
const BOG := Color8(196, 190, 148)
const WATER := Color8(146, 188, 200)
const WATER_EDGE := Color8(84, 128, 146)
const SHADE := [0.0, 0.045, -0.06]     # each color's own, a lighter and a darker touch
const STRIPS := 12
const BIG_PLACES := {"kettle_pond": 34.0, "left_eye_island": 20.0, "right_eye_island": 20.0, "nose_island": 17.0}   # and how many tiles round each to cover
const ROCK_TILES := 6000               # and rock
const CLEARING_TILES := 3000           # water or open ground this small beside a place is that place's own

var world: WorldData
var b: Rect2i
var n := []                            # the noises
var water: Image
var lake: Image
var rock: Image
var meadow: Image
var bog: Image
var reg := PackedByteArray()           # by half tiles: the region's number, from 1
var rw: int
var tree_art := {}
var secret := {}           # tiles of trail that lead only to a place


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("names"):
		_names()
		return
	var t0 := Time.get_ticks_msec()
	world = WorldData.new()
	b = world.baked_bounds()
	rw = b.size.x / 2
	n = MapPaper.noises()
	var kinds := _kinds()
	var mask := PackedByteArray()
	mask.resize(kinds.size())
	for i in kinds.size():
		mask[i] = 1 if MapPaper.TRAIL_GROUNDS.has(kinds[i]) else 0
	var fords := _fords(kinds, mask)
	_no_clearings(kinds)
	water = _soft(kinds, ["deep_water", "shallows", "lake"], 4)
	lake = _soft(kinds, ["lake"], 4)
	rock = _soft(kinds, ["rock"], 32)
	meadow = _soft(kinds, ["grass", "tall_grass"], 32)
	bog = _soft(kinds, ["bog", "fen"], 32)
	_regions()
	for a: String in ["map_tree_pine", "map_tree_round", "map_hill", "map_reeds"]:
		tree_art[a] = _two_ways(_soft_green(Art.image(a)) if a.begins_with("map_tree") else _faded(Art.image(a)))
	print("read the park: %d ms" % (Time.get_ticks_msec() - t0))
	var lines := _lines(mask)
	_secret_ways(lines["trails"])
	var tuning := Tuning.new()
	var views: Dictionary = tuning.value("map.view_dots")
	DirAccess.make_dir_recursive_absolute(OUT)
	_paper()
	var busy := {}
	for v: String in views:
		busy[v] = _draw(v, float(views[v]), lines)
	var f := FileAccess.open(OUT + "lines.dat", FileAccess.WRITE)
	f.store_var({"from": world_mark(), "fords": fords, "mask": mask.compress(FileAccess.COMPRESSION_DEFLATE), "trails": lines["trails"], "rail": lines["rail"],
		"regions": reg.compress(FileAccess.COMPRESSION_DEFLATE), "busy": busy, "boxes": _boxes(reg), "covers": _covers()})
	f.close()
	print("the map is drawn: %d ms" % (Time.get_ticks_msec() - t0))
	quit()


## Finds every name its spot, in a game with the whole park mapped.
func _names() -> void:
	var s := GameSession.new()
	s.new_game()
	s.town_open = true
	for id in s.regions.region_ids():
		s.regions.opened[id] = 1
	for r: Dictionary in s.content.rows("landmarks"):
		s.map.mark_landmark(str(r["id"]))
	s.map.reveal_all()
	var paper := MapPaper.new()
	paper.setup(s, MapScreen.PAPER_SIZE)
	var marks := MapMarks.new()
	marks.setup(s, paper)
	var out := {}
	for v: String in s.tuning.value("map.view_dots"):
		paper.show_view(v)
		paper.refresh()
		marks.spots_made = {}
		marks.place()
		var regions := marks.names.filter(func(n: Dictionary) -> bool: return n.has("region"))
		out[v] = marks.find_spots(1 if v == "whole" else (200 if v == "region" else 40))
		for n: Dictionary in regions:
			var r: Rect2 = n["rect"]
			out[v]["region:" + n["region"]] = [n["text"], Array(n["lines"]), r.position.x, r.position.y, r.size.x, r.size.y]
		print(v, ": ", out[v].size(), " names, over a line: ", out[v].values().filter(func(n: Array) -> bool: return n.size() == 5 and n[4] > 0).map(func(n: Array) -> String: return n[0]), ", no room: ", marks.unplaced)
	var f := FileAccess.open(MapMarks.SPOTS, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " ", true) + "\n")
	f.close()
	marks.free()
	paper.free()
	s.release()
	quit()


## Which world the pictures were drawn from: the land, the regions' shapes and
## the code that draws them. A test holds it to the world in the game.
static func world_mark() -> String:
	var all := ""
	for f: String in ["res://data/world/world.json", "res://data/content/park_regions.json", "res://scripts/ui/map_trails.gd", "res://tools/bake_map.gd"]:
		all += FileAccess.get_md5(f)
	var files := Array(DirAccess.get_files_at(WorldData.WORLD_DIR + "chunks"))
	files.sort()
	for f: String in files:
		if f.ends_with(".json"):
			all += FileAccess.get_md5(WorldData.WORLD_DIR + "chunks/" + f)
	return all.md5_text()


## One square of the paper, which repeats: a little uneven, with a survey
## grid and the folds.
func _paper() -> void:
	var s := MapPaper.FOLD
	var soft := FastNoiseLite.new()
	soft.seed = 3
	soft.frequency = 0.03
	var shade := soft.get_seamless_image(s, s)
	soft.frequency = 0.07
	soft.seed = 5
	var rough := soft.get_seamless_image(s, s)
	var out := Image.create(s, s, false, Image.FORMAT_RGB8)
	for y in s:
		for x in s:
			var v := 0.93 - 0.03 * shade.get_pixel(x, y).r
			for d: int in [x - s / 2, y - s / 2]:
				if d == 0: v -= 0.10
				elif d == 1: v += 0.05
				elif absi(d) < 16: v -= 0.035 * (1.0 - absi(d) / 16.0)
			if (x + s / 2) % 44 == 0 or (y + s / 2) % 44 == 0:
				v -= 0.035
			var hatch := 1.0 if (x + y) % 11 == 0 and rough.get_pixel(x, y).r > 0.3 else 0.0
			out.set_pixel(x, y, Color(v, hatch, rough.get_pixel(x, y).r))
	out.save_png(OUT + "paper.png")


## What the ground is on each tile of the park, row by row.
func _kinds() -> PackedStringArray:
	var out := PackedStringArray()
	out.resize(b.size.x * b.size.y)
	var cs := world.chunk_size
	for y in range(0, b.size.y, cs):
		for x in range(0, b.size.x, cs):
			var rows: PackedStringArray = world.chunk(world.chunk_of(b.position + Vector2i(x, y))).get("ground", PackedStringArray())
			for ly in cs:
				for lx in cs:
					out[(y + ly) * b.size.x + x + lx] = world.ground_codes[rows[ly][lx]] if not rows.is_empty() else "rock"
	return out


## Where the trail wades a stream or takes the stepping stones: the water
## between two trails facing each other is drawn as trail, so its line goes
## on. Returns those tiles.
func _fords(kinds: PackedStringArray, mask: PackedByteArray) -> Dictionary:
	var most := Tuning.new().integer("sites.ford_max_tiles")
	var w := b.size.x
	var out := {}
	for i in kinds.size():
		if mask[i] == 0:
			continue
		for o: int in [1, w]:
			var run: Array[int] = []
			var j := i + o
			while j < kinds.size() and kinds[j] == "shallows" and run.size() <= most and not world.is_solid(b.position + Vector2i(j % w, j / w)):
				run.append(j)
				j += o
			if not run.is_empty() and run.size() <= most and j < kinds.size() and MapPaper.TRAIL_GROUNDS.has(kinds[j]):
				for q in run:
					out[q] = true
	for i: int in out:
		mask[i] = 1
	return out


## A place's own small pond or clearing is left out of the land: its picture
## shows it once it's found, and until then nothing may give the place away.
func _no_clearings(kinds: PackedStringArray) -> void:
	var w := b.size.x
	var alike := {"deep_water": "water", "shallows": "water", "lake": "water", "grass": "grass", "tall_grass": "grass", "rock": "rock", "bog": "bog", "fen": "bog"}
	var been := {}
	for id: String in world.meta["landmarks"]:
		var at := Vector2i(world.landmark_pos(id)) - b.position
		for y in range(maxi(1, at.y - 20), mini(b.size.y - 1, at.y + 21)):
			for x in range(maxi(1, at.x - 20), mini(w - 1, at.x + 21)):
				var kind: String = alike.get(kinds[y * w + x], "")
				if kind == "" or been.has(y * w + x):
					continue
				var most := ROCK_TILES if kind == "rock" else CLEARING_TILES
				var patch: Array[int] = [y * w + x]
				been[y * w + x] = patch[0]
				var big := false
				var head := 0
				while head < patch.size() and patch.size() <= most:
					var i := patch[head]
					head += 1
					for o: int in [1, -1, w, -w]:
						if i + o < 0 or i + o >= kinds.size() or alike.get(kinds[i + o], "") != kind:
							continue
						if not been.has(i + o):
							been[i + o] = patch[0]
							patch.append(i + o)
						elif been[i + o] != patch[0]:
							big = true        # it joins one that was too big to look all the way round
				if not big and patch.size() <= most:
					for i in patch:
						kinds[i] = "forest_floor"


func _soft(kinds: PackedStringArray, of: Array, down: int) -> Image:
	var o := PackedByteArray()
	o.resize(kinds.size())
	for i in kinds.size():
		if of.has(kinds[i]):
			o[i] = 255
	var im := Image.create_from_data(b.size.x, b.size.y, false, Image.FORMAT_L8, o)
	im.resize(b.size.x / down, b.size.y / down, Image.INTERPOLATE_TRILINEAR)
	im.resize(b.size.x / 2, b.size.y / 2, Image.INTERPOLATE_CUBIC)
	return im


## Which region each bit of land is in, with the square corners between
## them rounded. Only the drawing is: the real borders are Regions'.
func _regions() -> void:
	var rows: Array = ContentDB.new().rows("park_regions")
	var s := Vector2i(rw, b.size.y / 2)
	var first := PackedByteArray()
	first.resize(s.x * s.y)
	for r in rows.size():
		var poly := PackedVector2Array()
		for p: Array in rows[r]["shape"]:
			poly.append((Vector2(float(p[0]), float(p[1])) - Vector2(b.position)) / 2.0)
		for y in s.y:
			for x in s.x:
				if first[y * s.x + x] == 0 and Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
					first[y * s.x + x] = r + 1
	var soft: Array[PackedByteArray] = []
	for r in rows.size() + 1:
		var o := PackedByteArray()
		o.resize(first.size())
		for i in first.size():
			o[i] = 255 if first[i] == r else 0
		var im := Image.create_from_data(s.x, s.y, false, Image.FORMAT_L8, o)
		im.resize(s.x / 16, s.y / 16, Image.INTERPOLATE_TRILINEAR)
		im.resize(s.x, s.y, Image.INTERPOLATE_CUBIC)
		soft.append(im.get_data())
	reg.resize(first.size())
	for i in first.size():
		var best := 0
		for r in range(1, soft.size()):
			if soft[r][i] > soft[best][i]:
				best = r
		reg[i] = best


func _region_at(t: Vector2) -> int:
	var x := floori((t.x - b.position.x) / 2.0)
	var y := floori((t.y - b.position.y) / 2.0)
	if x < 0 or y < 0 or x >= rw or y >= b.size.y / 2:
		return 0
	return reg[y * rw + x]


func _look(im: Image, t: Vector2) -> float:
	var x := clampi(floori((t.x - b.position.x) / 2.0), 0, im.get_width() - 1)
	var y := clampi(floori((t.y - b.position.y) / 2.0), 0, im.get_height() - 1)
	return im.get_pixel(x, y).r


## The trails and the railway, as the game draws them.
func _lines(mask: PackedByteArray) -> Dictionary:
	var out := {}
	var count := 0
	for y in b.size.y / MapTrails.BLOCK:
		for x in b.size.x / MapTrails.BLOCK:
			var l := MapTrails.lines_in(mask, b.size.x, Vector2i(x, y))
			# Each end is kept where the map draws it, bends and all.
			for q: Array in l:
				q[2] = MapPaper.drawn_at((q[2] as Vector2) + Vector2(b.position), n)
				q[3] = MapPaper.drawn_at((q[3] as Vector2) + Vector2(b.position), n)
			if not l.is_empty():
				out[Vector2i(x, y)] = l
				count += l.size()
	print("trail: %d lines" % count)
	# The railway: its steps eased into steady curves.
	var steps := PackedVector2Array()
	for r: Array in world.meta["rail_line"]:
		for x in range(int(r[0]), int(r[1])):
			steps.append(MapPaper.drawn_at(Vector2(x, lerpf(float(r[2]), float(r[3]), float(x - int(r[0])) / maxf(1.0, float(r[1]) - float(r[0]))) + 1.0), n))
	var rail := []
	for i in range(0, steps.size(), 3):
		var reach := mini(30, mini(i, steps.size() - 1 - i))
		var sum := Vector2.ZERO
		for k in range(i - reach, i + reach + 1):
			sum += steps[k]
		rail.append(sum / (reach * 2 + 1))
	return {"trails": out, "rail": PackedVector2Array(rail)}


## The trees stand in hundreds, so each is a little softer and greener than
## drawn: the same shape and shading, in the map's own greens.
func _soft_green(art: Image) -> Image:
	var c := art.duplicate() as Image
	c.convert(Image.FORMAT_RGBA8)
	for y in c.get_height():
		for x in c.get_width():
			var q := c.get_pixel(x, y)
			if q.a >= 0.5:
				var v := clampf(q.get_luminance() * 1.5, 0.0, 1.0)
				c.set_pixel(x, y, q.lerp(Color8(62, 92, 66).lerp(Color8(150, 180, 122), v), 0.72))
	return c


## The hills and reeds, paler than drawn, so places stand out over them.
func _faded(art: Image) -> Image:
	var c := art.duplicate() as Image
	c.convert(Image.FORMAT_RGBA8)
	for y in c.get_height():
		for x in c.get_width():
			var q := c.get_pixel(x, y)
			if q.a >= 0.5:
				c.set_pixel(x, y, Color(q.lerp(ROCK, 0.45), 1.0))
	return c


## A drawing in color, and the same in pencil: its outline and darker parts
## in gray on plain paper.
func _two_ways(art: Image) -> Array:
	var c := art.duplicate() as Image
	c.convert(Image.FORMAT_RGBA8)
	var p := Image.create(c.get_width(), c.get_height(), false, Image.FORMAT_RGBA8)
	for y in c.get_height():
		for x in c.get_width():
			var q := c.get_pixel(x, y)
			if q.a < 0.5:
				c.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var rim := false
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var k := Vector2i(x, y) + o
				if k.x < 0 or k.y < 0 or k.x >= c.get_width() or k.y >= c.get_height() or art.get_pixelv(k).a < 0.5:
					rim = true
			var v := 0.5 if rim else clampf(0.55 - q.get_luminance(), 0.0, 0.35)
			p.set_pixel(x, y, Color(v, v, v, 1.0))
	return [c, p]


## A place that is land or water too big to leave out of the picture, as an
## island or a pond: {id: [its middle, how far round it, where to copy the
## ground from]}, in tiles. The paper lays a copy of what's round it over it
## until the place is found.
func _covers() -> Dictionary:
	var out := {}
	for id: String in BIG_PLACES:
		var at := world.landmark_pos(id)
		var r: float = BIG_PLACES[id]
		var want := "lake" if id.ends_with("island") else "forest_floor"
		var best := INF
		for y in range(-150, 151, 6):
			for x in range(-150, 151, 6):
				var d := Vector2(x, y).length()
				if d < best and d > r * 2.0 and _all(at + Vector2(x, y), r + 10.0, want):
					best = d
					out[id] = [at, r, Vector2(x, y)]
		print(id, " covered from ", out.get(id, "NOWHERE"))
	return out


func _all(at: Vector2, r: float, want: String) -> bool:
	for y in range(-int(r), int(r) + 1, 3):
		for x in range(-int(r), int(r) + 1, 3):
			if Vector2(x, y).length() <= r and world.baked_ground_at(Vector2i(at) + Vector2i(x, y)) != want:
				return false
	return true


## The box round each region, in tiles of the park, to open the map on.
func _boxes(reg: PackedByteArray) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var wide := b.size.x / 2
	for i in reg.size():
		var r := reg[i]
		if r == 0:
			continue
		var tile := Rect2(Vector2(b.position) + Vector2(i % wide, i / wide) * 2.0, Vector2(2, 2))
		while out.size() < r:
			out.append(Rect2())
		out[r - 1] = tile if out[r - 1].size.x == 0.0 else out[r - 1].merge(tile)
	return out


## Draws one view. Returns where it is busy, by squares of MapPaper.CELL dots:
## 1 for a river or a border, for the names to keep clear of; and the same
## again for the borders alone.
func _draw(view: String, k: float, lines: Dictionary) -> Array:
	var t0 := Time.get_ticks_msec()
	var size := MapPaper.picture_size(b.size, k)
	var w := size.x
	var h := size.y
	var kind := PackedByteArray()
	kind.resize(w * h)
	var who := PackedByteArray()
	who.resize(w * h)
	var wet := PackedByteArray()
	wet.resize(w * h)
	var color := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var pen := Image.create(w, h, false, Image.FORMAT_RGBA8)
	pen.fill(Color(0, 0, 0, 1))
	var n3: FastNoiseLite = n[2]
	var washes := [FOREST, FOREST, WATER, MEADOW, ROCK, BOG]
	# Painted in strips, side by side: each writes only its own rows.
	var strips: Array[Image] = []
	var pens: Array[Image] = []
	var tall := ceili(h / float(STRIPS))
	for s in STRIPS:
		strips.append(Image.create(w, tall, false, Image.FORMAT_RGBA8))
		pens.append(Image.create(w, tall, false, Image.FORMAT_RGBA8))
		pens[s].fill(Color(0, 0, 0, 1))
	var found := []
	found.resize(STRIPS)
	var paint := func(s: int) -> void: found[s] = _strip(s * tall, mini(h, (s + 1) * tall), w, k, strips[s], pens[s], washes)
	var job := WorkerThreadPool.add_group_task(paint, STRIPS)
	WorkerThreadPool.wait_for_group_task_completion(job)
	kind.clear()
	who.clear()
	wet.clear()
	for s in STRIPS:
		kind.append_array(found[s][0])
		who.append_array(found[s][1])
		wet.append_array(found[s][2])
		color.blit_rect(strips[s], Rect2i(0, 0, w, tall), Vector2i(0, s * tall))
		pen.blit_rect(pens[s], Rect2i(0, 0, w, tall), Vector2i(0, s * tall))
	# Shores and borders.
	var edge := PackedByteArray()
	edge.resize(w * h)
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			for o: int in [1, w]:
				if kind[i] > 0 and kind[i + o] > 0 and (kind[i] == 2) != (kind[i + o] == 2):
					color.set_pixel(x, y, WATER_EDGE)
					pen.set_pixel(x, y, Color(0.8, 0.8, 0.8, 1.0))
				if who[i] != who[i + o] and n3.get_noise_2d(x * 2.2, y * 2.2) > -0.22:
					edge[i] = who[i + o] + 1
					if edge[i - 1] == 0:
						edge[i - 1] = who[i + o] + 1 if who[i - 1] == who[i] else who[i] + 1
	_grow(view, k, size, kind, who, edge, color, pen, lines)
	# The two pictures, and the busy squares.
	var data := PackedByteArray()
	data.resize(w * h * 3)
	var dark := pen.get_data()
	var cells := MapPaper.cells(size)
	var busy := PackedByteArray()
	busy.resize(cells.x * cells.y)
	var rims := busy.duplicate()
	for i in w * h:
		data[i * 3] = dark[i * 4]
		data[i * 3 + 1] = who[i] * 30
		data[i * 3 + 2] = edge[i] * 16 + wet[i]
		if (kind[i] == 2 and wet[i] != 3) or edge[i] > 0:
			var cell := (i / w / MapPaper.CELL) * cells.x + (i % w) / MapPaper.CELL
			busy[cell] = 1
			if edge[i] > 0:
				rims[cell] = 1
	Image.create_from_data(w, h, false, Image.FORMAT_RGB8, data).save_png(OUT + view + "_pencil.png")
	color.convert(Image.FORMAT_RGB8)
	color.save_png(OUT + view + "_color.png")
	print("%s, %d x %d: %d ms" % [view, w, h, Time.get_ticks_msec() - t0])
	return [busy.compress(FileAccess.COMPRESSION_DEFLATE), rims.compress(FileAccess.COMPRESSION_DEFLATE)]


## Paints rows y0 to y1 of a view: the land's colors and the pencil's rub.
## Returns what each dot is, its region, and whether it's water.
func _strip(y0: int, y1: int, w: int, k: float, color: Image, pen: Image, washes: Array) -> Array:
	var kind := PackedByteArray()
	var who := PackedByteArray()
	var wet := PackedByteArray()
	for all: PackedByteArray in [kind, who, wet]:
		all.resize(maxi(0, y1 - y0) * w)
	var n3: FastNoiseLite = n[2]
	var n4: FastNoiseLite = n[3]
	for y in range(y0, y1):
		for x in w:
			var t := (Vector2(x, y) + Vector2(0.5, 0.5) - Vector2.ONE * MapPaper.EDGE) / k + Vector2(b.position)
			t += MapPaper.wobble(t, n)
			var i := (y - y0) * w + x
			who[i] = _region_at(t)
			if who[i] == 0:
				continue
			var rough := n3.get_noise_2d(x, y)
			var c := 1
			if _look(water, t) > 0.36: c = 2
			elif _look(rock, t) + rough * 0.18 > 0.6: c = 4
			elif _look(meadow, t) + rough * 0.18 > 0.5: c = 3
			elif _look(bog, t) + rough * 0.18 > 0.5: c = 5
			kind[i] = c
			if c == 2:
				wet[i] = 3 if _look(lake, t) > 0.2 else 1
			var wash: Color = washes[c]
			var tone := n4.get_noise_2d(x * 1.1 + c * 400.0, y * 1.1) + rough * 0.25
			var dab: float = SHADE[1] if tone > 0.2 else (SHADE[2] if tone < -0.2 else SHADE[0])
			color.set_pixel(x, y - y0, wash.lightened(dab * 3.0) if dab > 0.0 else wash.darkened(-dab))
			# The pencil: a soft rub, with strokes for forest and water.
			var rub := 0.03
			if c == 1:
				rub = 0.10
				if (x - y + 20000 + int(n3.get_noise_2d(x * 0.5, y * 0.5) * 6.0)) % 5 == 0 and n3.get_noise_2d(x * 3.0, y * 3.0) > -0.05:
					rub = 0.26
			elif c == 2:
				rub = 0.5 if (y + int(n4.get_noise_2d(x * 2.0, 0) * 5.0) + 20) % 5 == 0 else 0.16
			elif c == 5:
				rub = 0.3 if (y % 6 == 0 and n3.get_noise_2d(x * 4.0, y * 4.0) > 0.1) else 0.05
			pen.set_pixel(x, y - y0, Color(rub, rub, rub, 1.0))
	return [kind, who, wet]


## The trails that lead only to a place, or past one: the trees grow over them.
func _secret_ways(trails: Dictionary) -> void:
	var near := {}
	for block: Vector2i in trails:
		for l: Array in trails[block]:
			for e in 2:
				if not near.has(l[e]):
					near[l[e]] = []
				(near[l[e]] as Array).append(l[1 - e])
	var places: Array[Vector2] = []
	for r: Dictionary in ContentDB.new().rows("landmarks"):
		places.append(world.landmark_pos(str(r["id"])))
	var walked := PackedByteArray()
	walked.resize(b.size.x * b.size.y)
	secret = MapPaper.secret_ways(near, places, b, walked, 0, b.size.x)
	print("trail tiles kept under trees: %d of %d" % [secret.size(), near.size()])


## The trees, hills and reeds, from the back to the front. They keep off the
## water, the borders and the trails, but not off a path that leads only to a
## place: a gap in the trees would give it away.
func _grow(view: String, k: float, size: Vector2i, kind: PackedByteArray, who: PackedByteArray, edge: PackedByteArray, color: Image, pen: Image, lines: Dictionary) -> void:
	var w := size.x
	var n4: FastNoiseLite = n[3]
	var n3: FastNoiseLite = n[2]
	var keep := PackedByteArray()
	keep.resize(w * size.y)
	for block: Vector2i in lines["trails"]:
		for l: Array in lines["trails"][block]:
			if not secret.has(l[0]) and not secret.has(l[1]):
				_clear_round(keep, size, MapPaper.dot(l[2], b, k), 3)
	for p: Vector2 in lines["rail"]:
		_clear_round(keep, size, MapPaper.dot(p, b, k), 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var things := []
	var gap := 7
	for y in range(14, size.y - 3, gap):
		for x in range(8, w - 8, gap):
			var p := Vector2i(x + rng.randi_range(-3, 3), y + rng.randi_range(-3, 3))
			var roll := rng.randf()
			var i := p.y * w + p.x
			if kind[i] == 0 or kind[i] == 2 or keep[i] == 1:
				continue
			var clear := true
			for q: Vector2i in [Vector2i(-5, 0), Vector2i(5, 0), Vector2i(0, -7), Vector2i(-4, -12), Vector2i(4, -12), Vector2i(0, -13)]:
				var j := i + q.y * w + q.x
				if j < 0 or kind[j] == 2 or who[j] != who[i] or keep[j] == 1:
					clear = false
			if not clear:
				continue
			var clump := n4.get_noise_2d(p.x * 1.7, p.y * 1.7) + n3.get_noise_2d(p.x, p.y) * 0.2
			match kind[i]:
				1:
					if clump > -0.24 and roll < 0.86:
						things.append([p, "map_tree_round" if n4.get_noise_2d(p.x * 0.9 + 900.0, p.y * 0.9) + (roll - 0.43) * 0.5 > 0.12 else "map_tree_pine"])
				3:
					if roll < 0.025:
						things.append([p, "map_tree_round"])
				4:
					if roll < 0.14 and clump > -0.2:
						things.append([p, "map_hill"])
				5:
					if roll < 0.2:
						things.append([p, "map_reeds"])
					elif roll > 0.94:
						things.append([p, "map_tree_pine"])
	things.sort_custom(func(a: Array, c: Array) -> bool: return a[0].y < c[0].y if a[0].y != c[0].y else a[0].x < c[0].x)
	var last := {}
	for q: Array in things:
		var art: Array = tree_art[q[1]]
		var s: Vector2i = art[0].get_size()
		var at: Vector2i = q[0] - Vector2i(s.x / 2, s.y - 1)
		if q[1] == "map_hill":
			# Hills stand apart, clear of the borders.
			var room := Vector2i(q[0].x / 26, q[0].y / 15)
			if last.has(room) or who[q[0].y * w + maxi(0, q[0].x - 13)] != who[q[0].y * w + q[0].x] or who[q[0].y * w + mini(w - 1, q[0].x + 13)] != who[q[0].y * w + q[0].x]:
				continue
			last[room] = true
		color.blend_rect(art[0], Rect2i(Vector2i.ZERO, s), at)
		pen.blend_rect(art[1], Rect2i(Vector2i.ZERO, s), at)
	print("%s: %d trees and hills" % [view, things.size()])


func _clear_round(keep: PackedByteArray, size: Vector2i, p: Vector2, r: int) -> void:
	for y in range(maxi(0, int(p.y) - r), mini(size.y, int(p.y) + r + 1)):
		for x in range(maxi(0, int(p.x) - r), mini(size.x, int(p.x) + r + 1)):
			keep[y * size.x + x] = 1
