class_name MapMarks
extends Node2D
## What stands on the folded map's paper (docs/Folded Map Spec.md, "Names and
## marks"): places and their names, the ranger's hat, the flag of the job
## being followed, what people told of, signs and cairns. Everything is put
## down once for a view, in the dots of its picture, and moves with the paper.
## It decides only where a thing is drawn; what may be shown is asked of the
## systems that know. Nothing here is saved.

const DOT := MapPaper.DOT
const SPOTS := MapPaper.DIR + "names.json"
const CELL := MapPaper.CELL
const NAME_PX := 7
const BIG_PX := 8                       # a region's name on the whole park's map
const TEXT := Color8(58, 44, 34)
const OLD := Color8(112, 88, 66)        # old names and what people told of
const RED := Color8(184, 66, 48)
const HALO := Color8(243, 232, 203, 225)
const TALL := 17.0                      # dots a line of a name takes
const NEAR := 3.0                       # dots between an icon and its name
# How much worse than a free spot beside its icon a name's spot is: over a
# trail, river or railway; further out than beside; nearer to some other icon.
const CROSSING := 70.0
const CROSSED := 1.5                    # and more for every square it covers
const BESIDE := 6                       # dots from the icon that still count as beside it
const FURTHER := 130.0
const NOT_ITS_OWN := 200.0
const SPOT := 6.0                       # dots round a spot of the followed job, at least
const BETWEEN := 25.0                   # right beside its own, but no nearer than to another
const TOWN_OFF := Vector2(-34, 4)       # Humdrum lies past the map's edge, in dots
const HAT := Vector2(32, 22)             # dots the ranger's hat takes
const PENCIL_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 pencil : source_color;
uniform vec4 paper : source_color;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float round_it = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a), min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	float dark = 1.0 - dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float ink = round_it < 0.5 ? 0.85 : clamp(dark * 1.1 - 0.35, 0.0, 0.7);
	COLOR = vec4(mix(paper.rgb, pencil.rgb, ink), step(0.5, c.a));
}
"""

var session: GameSession
var paper: MapPaper
var penciled: Node2D                  # the icons still in pencil, under the rest
var icons: Array = []                  # {id, at, art, rect, pencil, name}
var names: Array = []                  # {text, lines, at, rect, px, color, crosses}
var named: Array = []                  # every place, named or not for want of room: {at, name}
var unplaced: Array[String] = []       # names with no room beside their icon
var circles: Array = []                # {at, r, text}
var gaps: Array = []                   # trail still to dig: [from, to]
var work: Array = []                   # {at, r, pinned}
var jobs: Array = []                   # what the mouse can ask about: {at, name, step}
var posts: Array = []                  # signs and cairns: {at, sign}
var hat := Vector2.INF
var flag := Vector2.INF
var spots_made: Dictionary = {}        # view -> name -> [way to write it, how far its middle is from the icon's]: the lab's choice
var _found: Dictionary = {}            # view -> name -> the same, where the lab's wouldn't do here
var _kept: Dictionary = {}             # view -> what was put down, until something it came from changes
var _taken: Array[Rect2] = []
static var _spots: Array = []
var _busy := PackedByteArray()         # by squares of CELL dots: 1 where a line, a river or a border is
var _rims := PackedByteArray()         # 1 where a border is
var _wide := 0
var _high := 0


func setup(s: GameSession, on: MapPaper) -> void:
	session = s
	paper = on
	if FileAccess.file_exists(SPOTS):
		spots_made = JSON.parse_string(FileAccess.get_file_as_string(SPOTS))
	penciled = Node2D.new()
	penciled.show_behind_parent = true
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = PENCIL_SHADER
	m.shader = sh
	m.set_shader_parameter("pencil", MapPaper.PENCIL)
	m.set_shader_parameter("paper", MapPaper.PAPER)
	penciled.material = m
	penciled.draw.connect(func() -> void: _draw_icons(penciled, true))
	add_child(penciled)


## Moves everything with the paper.
func scroll() -> void:
	position = -paper.from * DOT


## Puts everything down for the paper's view. The names are kept until a
## place, a rumor or a trail changes; the hat, the flag and the work are new
## each time.
func place() -> void:
	icons.clear()
	gaps.clear()
	circles.clear()
	var view := paper.view
	_icon("ranger_station", session.door_front("ranger_station"), Vector2(8, -12), "map_icon_ranger_station", _t("ui_place_station"), false)
	var town := town_mark()
	if town != Vector2.INF:
		_icon(RegionBanner.TOWN, town, TOWN_OFF, "map_icon_" + RegionBanner.TOWN, session.region_banner.name_of(RegionBanner.TOWN), false)
	var old := []
	var open := []
	if view == "whole":
		open = session.regions.region_ids().filter(session.regions.is_open).map(func(id: String) -> Array: return [id, session.regions.stage(id)])
	else:
		_places()
		_told()
	if view == "close":
		old = session.archive.map_labels().filter(func(l: Dictionary) -> bool: return session.regions.is_open(session.regions.region_at(l["pos"])))
	var key := hash([icons, circles, open, old, paper.version])
	if int((_kept.get(view, {}) as Dictionary).get("key", 0)) == key:
		var was: Dictionary = _kept[view]
		names = was["names"]
		named = was["named"]
		unplaced = was["unplaced"]
		_taken = (was["taken"] as Array[Rect2]).duplicate()
	else:
		_name_all(open, old)
		_kept[view] = {"key": key, "names": names, "named": named, "unplaced": unplaced, "taken": _taken.duplicate()}
	_followed()
	_hat()
	_posts()
	queue_redraw()
	penciled.queue_redraw()


func _name_all(open: Array, old: Array) -> void:
	names = []
	named = []
	unplaced = []
	_taken = []
	_fill_busy()
	for i: Dictionary in icons:
		_taken.append((i["rect"] as Rect2).grow(1.0))
	for o: Array in open:
		_region_name(o[0])
	for c: Dictionary in circles:
		var r: float = minf(c["r"], 22.0)
		_taken.append(Rect2(c["at"] - Vector2(r, r), Vector2(r, r) * 2.0))
	_name_icons()
	for c: Dictionary in circles:
		var r: float = c["r"]
		_name(c["text"], Rect2(c["at"] - Vector2(r, r), Vector2(r, r) * 2.0), OLD)
	for l: Dictionary in old:
		_name(str(l["text"]), Rect2(paper.dot_of(l["pos"]), Vector2.ZERO), OLD)


## Signs and cairns, close up, never on top of a place.
func _posts() -> void:
	posts.clear()
	if paper.view != "close":
		return
	for t: Vector2i in session.signs.placed:
		var at := paper.dot_of(Vector2(t) + Vector2(0.5, 0.5))
		if session.signs.map_shows_placed(t) and not icons.any(func(i: Dictionary) -> bool: return (i["rect"] as Rect2).has_point(at)):
			posts.append({"at": at, "sign": str(session.signs.placed[t]["place"]) != ""})


## Where Humdrum is on the park's map: at the gate, once its road is open.
func town_mark() -> Vector2:
	return session.visit.gate_front() if session.town_open else Vector2.INF


## Where the ranger is in the park: indoors, at the building's door.
func ranger_pos() -> Vector2:
	return session.door_front(session.place.building()) if session.place.in_building() else session.place.park_pos()


## How much a card laid here would cover, in the game's own dots: a name or
## icon counts one, the hat and the flag more.
func covered_by(card: Rect2) -> float:
	var r := Rect2(card.position / DOT, card.size / DOT)
	var n := 0.0
	for o: Dictionary in icons + names:
		n += 1.0 if r.intersects(o["rect"]) else 0.0
	for p: Vector2 in [hat, flag]:
		n += 5.0 if p != Vector2.INF and r.grow(12.0).has_point(p) else 0.0
	return n


func _t(id: String) -> String:
	return session.content.text(id)


func _places() -> void:
	for r: Dictionary in session.content.rows("landmarks"):
		var id := str(r["id"])
		var at := session.world.landmark_pos(id)
		if session.map.is_landmark_mapped(id):
			var art := "map_icon_" + id
			if not Art.has_picture(art):
				art = str(r.get("mark", "map_mark_clearing"))
			_icon(id, at, Vector2.ZERO, art, _t(r["name"]), session.regions.stage(session.regions.region_at(at)) != "complete")
		elif session.map.sighted.has(id):
			_icon(id, at, Vector2.ZERO, "", _t(r["name"]), true)
	if paper.view == "region" or paper.view == "close":
		for g: Dictionary in session.guide.trail_gaps():
			gaps.append([paper.dot_of(Vector2(g["a"]) + Vector2(0.5, 0.5)), paper.dot_of(Vector2(g["b"]) + Vector2(0.5, 0.5))])


## An icon, its picture's own dots twice the size of the land's. With no
## picture it's a cross: a place seen from afar.
func _icon(id: String, at: Vector2, off: Vector2, art: String, name: String, pencil: bool) -> void:
	var p := (paper.dot_of(at) + off).round()
	var s := Vector2(10, 10) if art == "" else Art.texture(art).get_size() / DOT
	icons.append({"id": id, "at": p, "art": art, "rect": Rect2(p - (s / 2.0).round(), s), "pencil": pencil, "name": name})


## The job being followed has the map's only flag, always red. Its foot is at
## the spot, or beside the icon that stands there. Close up, the other jobs
## are small dots.
func _followed() -> void:
	flag = Vector2.INF
	work.clear()
	jobs.clear()
	for m: Dictionary in session.jobs.pages.map_marks():
		var p := paper.dot_of(m["pos"]).round()
		if bool(m["pinned"]) or paper.view == "close":
			jobs.append({"at": p, "name": m["name"], "step": m["step"]})
		if bool(m["pinned"]):
			if flag == Vector2.INF:
				flag = _beside(p, Vector2(14, 20), Vector2(2, 20))
				_taken.append(Rect2(flag - Vector2(2, 20), Vector2(14, 20)))
			elif paper.view != "whole":
				work.append({"at": p, "r": float(m.get("r", 0.0)) * paper.scale_dots, "pinned": true})
				continue
			if float(m.get("r", 0.0)) > 0.0 and paper.view != "whole":
				work.append({"at": p, "r": float(m["r"]) * paper.scale_dots, "pinned": true})
		elif paper.view == "close" and not bool(m.get("red_flags", false)):
			work.append({"at": p, "r": 0.0, "pinned": false})


func _hat() -> void:
	hat = Vector2.INF
	if not session.marker_visible():
		return
	# Nor does it cover a spot the followed job asks for.
	for w: Dictionary in work:
		if w["pinned"]:
			_taken.append(Rect2((w["at"] as Vector2) - Vector2(SPOT, SPOT), Vector2(SPOT, SPOT) * 2.0))
	hat = _beside(paper.dot_of(ranger_pos()).round(), HAT, HAT / 2.0)
	_taken.append(Rect2(hat - HAT / 2.0, HAT))


## The nearest spot to p where a thing of this size covers nothing, its own
## middle or foot at `foot` from its top left.
func _beside(p: Vector2, s: Vector2, foot: Vector2) -> Vector2:
	var best := p
	var best_d := INF
	for y in range(-60, 61, 4):
		for x in range(-72, 73, 4):
			var d := Vector2(x, y * 1.2).length_squared()
			if d < best_d and _clear(Rect2(p + Vector2(x, y) - foot, s)):
				best_d = d
				best = p + Vector2(x, y)
	return best


func _clear(r: Rect2) -> bool:
	for o in _taken:
		if o.intersects(r):
			return false
	return true


## What people told of: a rough circle in pencil, and who said what.
func _told() -> void:
	for h: Dictionary in MapScreen.hints(session):
		circles.append({"at": paper.dot_of(h["center"]), "r": maxf(13.0, float(h["radius"]) * paper.scale_dots), "text": str(h["text"])})


# --- names ------------------------------------------------------------------------

## The squares names keep clear of: the lab's (water and borders), and the
## trails and railway drawn now.
func _fill_busy() -> void:
	var cells := MapPaper.cells(MapPaper.picture_size(paper.bounds.size, paper.scale_dots))
	_wide = cells.x
	_high = cells.y
	var made: Array = MapPaper.baked()["busy"][paper.view]
	_busy = (made[0] as PackedByteArray).decompress(_wide * _high, FileAccess.COMPRESSION_DEFLATE)
	_rims = (made[1] as PackedByteArray).decompress(_wide * _high, FileAccess.COMPRESSION_DEFLATE)
	var k := paper.scale_dots / CELL
	var off := Vector2.ONE * MapPaper.EDGE / CELL - Vector2(paper.bounds.position) * k
	for lines: PackedVector2Array in paper.drawn_lines():
		for i in range(0, lines.size(), 2):
			var c := lines[i] * k + off
			_busy[int(c.y) * _wide + int(c.x)] = 1


## Each icon's name, where the lab found room for it with every place on the
## map (tools/bake_map.gd). Only a name something new lies under, such as a
## trail just dug, looks for another spot.
func _name_icons() -> void:
	var made: Dictionary = spots_made.get(paper.view, {})
	if not _found.has(paper.view):
		_found[paper.view] = {}
	var found: Dictionary = _found[paper.view]
	var left := []
	for i: Dictionary in icons:
		named.append({"at": i["at"], "name": i["name"]})
		# A cross is smaller than the icon the lab made room beside.
		if i["art"] == "" or not _as_made(str(i["name"]), i["at"], made.get(str(i["id"]), [])):
			left.append(i)
	left = left.filter(func(i: Dictionary) -> bool: return not _as_made(str(i["name"]), i["at"], found.get(str(i["id"]) + str(i["art"]), [])))
	for i: Dictionary in left:
		if _name(i["name"], i["rect"], TEXT) < INF:
			found[str(i["id"]) + str(i["art"])] = _how(i)
		else:
			unplaced.append(i["name"])


## Where the name just put down lies, as spots_made keeps it.
func _how(i: Dictionary) -> Array:
	var n: Dictionary = names.back()
	var mid := (n["rect"] as Rect2).get_center() - (i["at"] as Vector2)
	return [i["name"], Array(n["lines"]), mid.x, mid.y, _busy_under(n["rect"])]


func _as_made(text: String, at: Vector2, how: Array) -> bool:
	if how.is_empty() or how[0] != text:
		return false
	var lines := PackedStringArray(how[1])
	var s := Vector2(_width(lines, NAME_PX), TALL * lines.size())
	var r := Rect2((at + Vector2(how[2], how[3]) - s / 2.0).round(), s)
	var hit := _busy_under(r)
	if hit < 0 or hit > int(how[4]) or not _clear(r):
		return false
	_put(text, lines, r, TEXT, hit)
	return true


func _put(text: String, lines: PackedStringArray, r: Rect2, color: Color, hit: int) -> void:
	names.append({"text": text, "lines": lines, "at": r.position, "rect": r, "px": NAME_PX, "color": color, "crosses": hit > 0})
	_taken.append(r.grow_individual(2, 0, 2, 0))


## The lab's search (tools/bake_map.gd): finds every name a spot, the tightest
## corners first, over and over with those left without room moved to the
## front, and keeps the best go. Returns {id: [text, lines, x, y, squares
## crossed]}, x and y from the icon's middle to the name's.
func find_spots(goes: int) -> Dictionary:
	var order := icons.duplicate()
	var crowd := {}
	for i: Dictionary in order:
		crowd[i["id"]] = order.filter(func(o: Dictionary) -> bool: return (o["at"] as Vector2).distance_squared_to(i["at"]) < 14400.0).size()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return crowd[a["id"]] > crowd[b["id"]] if crowd[a["id"]] != crowd[b["id"]] else str(a["id"]) < str(b["id"]))
	var clear: Array[Rect2] = []
	for i: Dictionary in icons:
		clear.append((i["rect"] as Rect2).grow(1.0))
	var best := {}
	var best_bad := INF
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for go in goes:
		_taken = clear.duplicate()
		names.clear()
		unplaced.clear()
		var out := {}
		var bad := 0.0
		var first := []
		for i: Dictionary in order:
			var cost := _name(i["name"], i["rect"], TEXT)
			if cost == INF:
				unplaced.append(i["name"])
				first.append(i)
				bad += 1000.0
				continue
			out[i["id"]] = _how(i)
			bad += cost
			if cost >= CROSSING:
				first.append(i)
		# A spot one of these passed over may do now the rest are down, and its
		# moving may make room for another.
		for again in 3:
			for i: Dictionary in first:
				if not out.has(i["id"]) or int(out[i["id"]][4]) == 0:
					continue
				var was: Dictionary = names.filter(func(n: Dictionary) -> bool: return n["text"] == i["name"])[0]
				names.erase(was)
				_taken.erase((was["rect"] as Rect2).grow_individual(2, 0, 2, 0))
				_name(i["name"], i["rect"], TEXT)
				out[i["id"]] = _how(i)
				bad -= CROSSING if int(out[i["id"]][4]) == 0 else 0.0
		if bad < best_bad:
			best_bad = bad
			best = out
		if bad == 0.0:
			break
		# Those with a line under them go a little earlier each time, and those
		# with no room a long way.
		for i: Dictionary in first:
			var at := order.find(i)
			order.remove_at(at)
			order.insert(maxi(0, at - (rng.randi_range(5, 40) if not out.has(i["id"]) else rng.randi_range(1, 9))), i)
	unplaced.assign(icons.filter(func(i: Dictionary) -> bool: return not best.has(i["id"])).map(func(i: Dictionary) -> String: return i["name"]))
	return best


## Puts a name right beside a thing: to its right or left, under or over it.
## It never covers an icon, a border or another name, and crosses a trail,
## river or railway only when every spot beside it would. Returns how good the
## spot is, the less the better, or INF when there's none.
func _name(text: String, on: Rect2, color: Color) -> float:
	var best := {}
	var best_cost := INF
	for lines: PackedStringArray in _ways_to_write(text):
		var s := Vector2(_width(lines, NAME_PX), TALL * lines.size())
		var more := (lines.size() - 1) * 9.0
		# Only what stands close enough to be in the way.
		var reach := on.grow_individual(s.x + 58.0, s.y + 58.0, s.x + 58.0, s.y + 58.0)
		var close := _taken.filter(func(o: Rect2) -> bool: return o.intersects(reach))
		var others := icons.map(func(i: Dictionary) -> Rect2: return i["rect"]).filter(func(o: Rect2) -> bool: return o != on and o.intersects(reach))
		for q: Array in spots():
			var cost := float(q[0]) + more
			# The best first, so the rest can't be better.
			if cost >= best_cost:
				break
			var r := Rect2(_spot(on, s, q), s)
			if not _on_paper(r) or close.any(r.intersects):
				continue
			var hit := _busy_under(r, 1 << 30 if best.is_empty() else maxi(0, int((best_cost - cost - CROSSING) / CROSSED)))
			if hit < 0:
				continue
			if hit > 0:
				cost += CROSSING + hit * CROSSED
			var own := _apart(r, on)
			if others.any(func(o: Rect2) -> bool: return _apart(r, o) <= own):
				cost += BETWEEN if own <= NEAR + 2.0 else NOT_ITS_OWN
			if cost < best_cost:
				best_cost = cost
				best = {"lines": lines, "rect": r, "hit": hit}
	if not best.is_empty():
		_put(text, best["lines"], best["rect"], color, best["hit"])
	return best_cost


## The gap between two boxes.
static func _apart(a: Rect2, b: Rect2) -> float:
	return Vector2(maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x)), maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))).length()


## Where a name may go round a thing, the best spots first: [how much less
## good it is than right beside it, the side, how far along, how far out].
static func spots() -> Array:
	if _spots.is_empty():
		for far: int in [0, 3, 6, 9, 12, 16, 20, 25, 31]:
			var out := far * 1.5 + (FURTHER if far > BESIDE else 0.0)
			for d in range(-16, 17, 2):
				_spots.append([absf(d) * 0.5 + out, 0, d, far])
				_spots.append([absf(d) * 0.5 + out + 1.0, 1, d, far])
			for d in range(-48, 49, 4):
				_spots.append([absf(d) * 0.25 + out + 4.0, 2, d, far])
				_spots.append([absf(d) * 0.25 + out + 5.0, 3, d, far])
		_spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a.hash() < b.hash())
	return _spots


func _spot(on: Rect2, s: Vector2, q: Array) -> Vector2:
	var mid := on.get_center() - s / 2.0
	match int(q[1]):
		0: return Vector2(on.end.x + NEAR + q[3], mid.y + q[2]).round()
		1: return Vector2(on.position.x - NEAR - q[3] - s.x, mid.y + q[2]).round()
		2: return Vector2(mid.x + q[2], on.end.y + q[3]).round()
	return Vector2(mid.x + q[2], on.position.y - q[3] - s.y).round()


## A name in one line, and in two where it has more than one word.
func _ways_to_write(text: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = [PackedStringArray([text])]
	var words := text.split(" ")
	if words.size() > 1:
		var best := PackedStringArray()
		for i in range(1, words.size()):
			var two := PackedStringArray([" ".join(words.slice(0, i)), " ".join(words.slice(i))])
			if best.is_empty() or maxi(two[0].length(), two[1].length()) < maxi(best[0].length(), best[1].length()):
				best = two
		out.append(best)
	return out


func _width(lines: PackedStringArray, px: int) -> float:
	var w := 0.0
	for l in lines:
		w = maxf(w, ThemeDB.fallback_font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / DOT)
	return ceilf(w)


## On the whole park's map the paper's edges are the picture's; closer, the
## paper goes on past the land.
func _on_paper(r: Rect2) -> bool:
	var s := Vector2(_wide, _high) * CELL
	var side := (paper.size.x / DOT - s.x) / 2.0 if paper.view == "whole" else s.x
	return r.position.y >= 2.0 and r.end.y <= s.y - 2.0 and r.position.x >= -side + 4.0 and r.end.x <= s.x + side - 4.0


## How many squares of trail, water or railway lie under a name, or -1 when a
## border does. It stops counting past `most`.
func _busy_under(r: Rect2, most: int = 1 << 30) -> int:
	var hit := 0
	var x0 := maxi(0, int(r.position.x) / CELL)
	var x1 := mini(_wide - 1, int(r.end.x - 1.0) / CELL)
	for y in range(maxi(0, int(r.position.y + 4.0) / CELL), mini(_high - 1, int(r.end.y - 4.0) / CELL) + 1):
		var end := y * _wide + x1
		var i := _busy.find(1, y * _wide + x0)
		while i >= 0 and i <= end:
			if _rims[i] == 1:
				return -1
			hit += 1
			if hit > most:
				return hit
			i = _busy.find(1, i + 1)
	return hit


## A region's emblem over its name, as near the region's middle as it goes
## without lying on anything.
func _region_name(id: String) -> void:
	var text := session.region_banner.name_of(id)
	var art := str(session.regions.region_row(id)["emblem"])
	var pic := Art.texture(art).get_size() if art != "" else Vector2.ZERO
	var want := paper.dot_of(session.regions.region_center(id))
	var made: Array = (spots_made.get("whole", {}) as Dictionary).get("region:" + id, [])
	if not made.is_empty() and made[0] == text:
		var ready := PackedStringArray(made[1])
		var box := Rect2(Vector2(made[2], made[3]), Vector2(made[4], made[5]))
		if _clear(box) and _busy_under(box) == 0:
			_put_region(id, text, ready, box, art, pic, 0)
			return
	var own := session.regions.region_ids().find(id)
	var best := {}
	var best_cost := INF
	for lines: PackedStringArray in _ways_to_write(text):
		var s := Vector2(maxf(pic.x, _width(lines, BIG_PX)), pic.y + (TALL + 2.0) * lines.size())
		for y in range(-130, 131, 10):
			for x in range(-130, 131, 10):
				var cost := Vector2(x, y).length() + (lines.size() - 1) * 12.0
				if cost >= best_cost:
					continue
				var r := Rect2((want + Vector2(x, y) - s / 2.0).round(), s)
				if not _on_paper(r) or not _clear(r) or not _inside(r, own):
					continue
				var hit := _busy_under(r)
				if hit < 0:
					continue
				cost += hit * 40.0
				if cost < best_cost:
					best_cost = cost
					best = {"lines": lines, "rect": r, "hit": hit}
	if best.is_empty():
		unplaced.append(text)
		return
	_put_region(id, text, best["lines"], best["rect"], art, pic, best["hit"])


func _put_region(id: String, text: String, lines: PackedStringArray, r: Rect2, art: String, pic: Vector2, hit: int) -> void:
	names.append({"text": text, "lines": lines, "at": r.position + Vector2(0, pic.y), "rect": r, "px": BIG_PX, "color": TEXT, "crosses": hit > 0, "emblem": art, "pencil": session.regions.stage(id) != "complete", "region": id})
	_taken.append(r)


func _inside(r: Rect2, region: int) -> bool:
	for p: Vector2 in [r.position, r.end, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y)]:
		var t := (p - Vector2.ONE * MapPaper.EDGE) / paper.scale_dots
		if t.x < 0 or t.y < 0 or t.x >= paper.bounds.size.x or t.y >= paper.bounds.size.y or paper.region_of(Vector2i(t)) != region:
			return false
	return true


# --- drawing ------------------------------------------------------------------------

func _draw_icons(on: Node2D, in_pencil: bool) -> void:
	for i: Dictionary in icons:
		if i["art"] != "" and bool(i["pencil"]) == in_pencil:
			on.draw_texture(Art.texture(i["art"]), (i["rect"] as Rect2).position * DOT)
	for n: Dictionary in names:
		if str(n.get("emblem", "")) != "" and bool(n["pencil"]) == in_pencil:
			var tex := Art.texture(n["emblem"])
			var r: Rect2 = n["rect"]
			on.draw_texture_rect(tex, Rect2(Vector2(r.get_center().x - tex.get_width() / 2.0, r.position.y) * DOT, tex.get_size() * DOT), false)


func _draw() -> void:
	for c: Dictionary in circles:
		draw_circle_by_hand(self, c["at"] * DOT, float(c["r"]) * DOT)
	for g: Array in gaps:
		draw_gap(self, g[0] * DOT, g[1] * DOT)
	for w: Dictionary in work:
		var at: Vector2 = w["at"] * DOT
		var r: float = maxf(w["r"], SPOT) if w["pinned"] else w["r"]    # a small one still has to be seen
		if r > 4.0:
			draw_circle(at, r * DOT, Color(RED, 0.12))
			draw_arc(at, r * DOT, 0.0, TAU, 32, Color(RED, 0.8), 0.75)
		else:
			draw_circle(at, 2.0, MapPaper.INK)
			draw_circle(at, 1.25, Color8(226, 190, 110))
	for p: Dictionary in posts:
		var at: Vector2 = (p["at"] as Vector2) * DOT
		var half := Vector2(1.5, 1.5) if p["sign"] else Vector2(1, 1)
		draw_rect(Rect2(at - half, half * 2.0), MapPaper.TRAIL if p["sign"] else MapPaper.PENCIL)
	_draw_icons(self, false)
	for i: Dictionary in icons:
		if i["art"] == "":
			draw_cross(self, (i["at"] as Vector2) * DOT)
	for n: Dictionary in names:
		_write(n)
	if flag != Vector2.INF:
		draw_flag(self, flag * DOT)
	if hat != Vector2.INF:
		draw_hat(self, hat * DOT)


func _write(n: Dictionary) -> void:
	var f := ThemeDB.fallback_font
	var px: int = n["px"]
	var r: Rect2 = n["rect"]
	var y: float = (n["at"] as Vector2).y * DOT + f.get_ascent(px) * 0.93
	for l: String in n["lines"]:
		var w := f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var x := r.get_center().x * DOT - w / 2.0
		draw_string_outline(f, Vector2(x, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 2, HALO)
		draw_string(f, Vector2(x, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, px, n["color"])
		y += (TALL + (2.0 if px == BIG_PX else 0.0)) * DOT


## Drawn by hand: once round and a little more, never quite meeting.
static func draw_circle_by_hand(on: CanvasItem, at: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 44:
		var a := -1.2 + i * TAU * 1.18 / 44.0
		pts.append(at + Vector2(cos(a), sin(a) * 0.9) * (r + sin(a * 2.3) * 0.8 + i * 0.03))
	on.draw_polyline(pts, Color(MapPaper.PENCIL, 0.9), 0.75)


## A trail still to dig: a small stake at each end and dashes between.
static func draw_gap(on: CanvasItem, a: Vector2, b: Vector2) -> void:
	on.draw_dashed_line(a, b, MapPaper.INK, 0.75, 2.0)
	for p: Vector2 in [a, b]:
		on.draw_rect(Rect2(p - Vector2(1, 3.5), Vector2(2, 4.5)), MapPaper.INK)
		on.draw_rect(Rect2(p - Vector2(0.5, 3), Vector2(1, 3.5)), Color8(214, 168, 112))


## A place seen from a lookout and not yet reached.
static func draw_cross(on: CanvasItem, at: Vector2) -> void:
	for d: Vector2 in [Vector2(2, 2), Vector2(2, -2)]:
		on.draw_line(at - d, at + d, MapPaper.PENCIL, 1.0)


## The flag of the job being followed, its foot at p.
static func draw_flag(on: CanvasItem, p: Vector2) -> void:
	on.draw_line(p, p + Vector2(0, -10), MapPaper.INK, 1.0)
	on.draw_colored_polygon(PackedVector2Array([p + Vector2(0.5, -10), p + Vector2(6.5, -7.5), p + Vector2(0.5, -5)]), RED)


## The ranger: the hat, its middle at p. Its picture is empty over the crown.
static func draw_hat(on: CanvasItem, p: Vector2) -> void:
	on.draw_texture_rect(Art.texture("item_ranger_hat"), Rect2(p - Vector2(8, 10.5), Vector2(16, 16)), false)
