class_name MapTrails
extends RefCounted
## The trails as the folded map draws them (Folded Map Spec, section 2): one
## thin line down the middle of the real trail, eased into a curve. The lab
## works out the whole park's ahead (tools/bake_map.gd); in the game only the
## ground near a tile dug or changed is worked out again. Nothing here is
## saved: it all comes from the ground.

const BLOCK := 32        # lines are kept by square of ground, this many tiles a side
const RIM := 12          # how far round a square counts towards its lines
const REACH := 6         # how many steps along the line a point is eased over
const SIDE := BLOCK + RIM * 2
const RING: Array[int] = [-SIDE, -SIDE + 1, 1, SIDE + 1, SIDE, SIDE - 1, -1, -SIDE - 1]
const TURNS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]


## The lines of one square of ground. `mask` holds 1 for each tile of trail,
## row by row, `wide` tiles to a row. Returns [[tile a, tile b, point a,
## point b]], where a square holds a line when its first tile lies in it.
static func lines_in(mask: PackedByteArray, wide: int, block: Vector2i) -> Array:
	var from := block * BLOCK - Vector2i(RIM, RIM)
	var tall := mask.size() / wide
	var m := PackedByteArray()
	m.resize(SIDE * SIDE)
	var on: Array[int] = []
	for y in range(1, SIDE - 1):
		var wy := from.y + y
		if wy < 0 or wy >= tall:
			continue
		for x in range(1, SIDE - 1):
			var wx := from.x + x
			if wx >= 0 and wx < wide and mask[wy * wide + wx] == 1:
				m[y * SIDE + x] = 1
				on.append(y * SIDE + x)
	if on.is_empty():
		return []
	_thin(m, on)
	var out := []
	var pts := {}
	for i in on:
		if m[i] == 0:
			continue
		var x := i % SIDE
		var y := i / SIDE
		if x < RIM or y < RIM or x >= RIM + BLOCK or y >= RIM + BLOCK:
			continue
		# Each pair of neighbours once: east, south-east, south, south-west.
		for k: int in [2, 3, 4, 5]:
			var j := i + RING[k]
			if m[j] == 0:
				continue
			# A corner already joined by its two sides needs no short cut.
			if k % 2 == 1 and (m[i + RING[k - 1]] == 1 or m[i + RING[k + 1]] == 1):
				continue
			for q: int in [i, j]:
				if not pts.has(q):
					pts[q] = _eased(m, q) + Vector2(from)
			out.append([from + Vector2i(x, y), from + Vector2i(j % SIDE, j / SIDE), pts[i], pts[j]])
	return out


## Thins the trail to one tile wide (Zhang and Suen), keeping it joined up.
static func _thin(m: PackedByteArray, on: Array[int]) -> void:
	var more := true
	var left := on
	while more:
		more = false
		for step in 2:
			var off: Array[int] = []
			for i in left:
				var n := m[i - SIDE]
				var e := m[i + 1]
				var s := m[i + SIDE]
				var w := m[i - 1]
				if n + e + s + w == 4:
					continue
				if step == 0 and (n * e * s != 0 or e * s * w != 0):
					continue
				if step == 1 and (n * e * w != 0 or n * s * w != 0):
					continue
				var sum := 0
				var turns := 0
				var was := m[i + RING[7]]
				for o in RING:
					var v := m[i + o]
					sum += v
					if v == 1 and was == 0:
						turns += 1
					was = v
				if sum < 2 or sum > 6 or turns != 1:
					continue
				off.append(i)
			if off.is_empty():
				continue
			more = true
			for i in off:
				m[i] = 0
			left = left.filter(func(i: int) -> bool: return m[i] == 1)


## Where a point of the line is drawn: the middle of the points within a few
## steps along it. An end or a fork stays where it is, so lines still meet.
static func _eased(m: PackedByteArray, i: int) -> Vector2:
	var own := Vector2(i % SIDE, i / SIDE) + Vector2(0.5, 0.5)
	var first: Array[int] = _next_to(m, i)
	if first.size() != 2:
		return own
	var sum := own
	var n := 1
	var ways := []
	for way in 2:
		var been := i
		var at := first[way]
		var pts: Array[Vector2] = []
		for step in REACH:
			pts.append(Vector2(at % SIDE, at / SIDE) + Vector2(0.5, 0.5))
			var on := _next_to(m, at)
			on.erase(been)
			if on.size() != 1:
				break
			been = at
			at = on[0]
		ways.append(pts)
	# As many steps each way, so the point isn't pulled along the line.
	for step in mini((ways[0] as Array).size(), (ways[1] as Array).size()):
		sum += ways[0][step] + ways[1][step]
		n += 2
	return sum / n


static func _next_to(m: PackedByteArray, i: int) -> Array[int]:
	var out: Array[int] = []
	var x := i % SIDE
	var y := i / SIDE
	if x < 1 or y < 1 or x >= SIDE - 1 or y >= SIDE - 1:
		return out
	for k in 8:
		if m[i + RING[k]] == 0:
			continue
		if k % 2 == 1 and (m[i + RING[k - 1]] == 1 or m[i + RING[(k + 1) % 8]] == 1):
			continue
		out.append(i + RING[k])
	return out
