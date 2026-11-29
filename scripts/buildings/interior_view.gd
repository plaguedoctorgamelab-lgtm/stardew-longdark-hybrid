class_name InteriorView
extends Node2D
## Draws the inside of a building: the back wall seen from the front, with its
## windows and other wall pieces; the floor and rugs; thin trim round the room;
## furniture with its shadows; and the ranger.

const TILE := 16

var session: GameSession
var sort_root: Node2D
var _furniture_sprites: Dictionary = {}   # furniture id -> {"sprite", "row"}
var _floor: Node2D
var current: String = ""
var _night: bool = false   # last drawn as night: lamps lit, night windows
var _people: Dictionary = {}   # townsperson id -> Node2D, in a town shop's room


## Whether it is night now, for lamps and windows.
func _is_night() -> bool:
	return Daylight.is_night(session.tuning, session.clock.season_name(), session.clock.minute)


func _process(_delta: float) -> void:
	if current == "" or not visible:
		return
	_place_people()
	_ghost.queue_redraw()
	var n := _is_night()
	if n != _night:
		_night = n
		refresh()
		_floor.queue_redraw()


var _ghost: Node2D   # where held furniture would go, in the station (Phase 4b)


func setup(s: GameSession) -> void:
	session = s
	_ghost = Node2D.new()
	_ghost.z_index = 30
	_ghost.draw.connect(_draw_ghost)
	add_child(_ghost)
	_floor = Node2D.new()
	_floor.z_index = -20
	_floor.draw.connect(_draw_room)
	add_child(_floor)
	sort_root = Node2D.new()
	sort_root.y_sort_enabled = true
	add_child(sort_root)


func show_room(structure_id: String, ranger_node: Node2D) -> void:
	current = structure_id
	for c in sort_root.get_children():
		if c != ranger_node:
			c.queue_free()
	_furniture_sprites.clear()
	_people.clear()
	var layout: InteriorLayout = session.room_layout(structure_id)
	for f: Dictionary in layout.furniture:
		if f["kind"] == "exit":
			continue
		var spr := Sprite2D.new()
		spr.centered = false
		var r := layout.furniture_rect(f)
		spr.position = Vector2(r.position.x + r.size.x / 2.0, r.end.y) * TILE
		sort_root.add_child(spr)
		Shadow.attach(spr, r.size.x * TILE, session.tuning)
		_furniture_sprites[f["id"]] = {"sprite": spr, "row": f}
	ranger_node.reparent(sort_root)
	_night = _is_night()
	refresh()
	_floor.queue_redraw()


func refresh() -> void:
	for id: String in _furniture_sprites:
		var spr: Sprite2D = _furniture_sprites[id]["sprite"]
		var f: Dictionary = _furniture_sprites[id]["row"]
		var art_name: String = f["sprite"]
		if f["kind"] == "stove" and session.structures.stove_lit(current):
			art_name = art_name + "_lit" if Art.has_picture(art_name + "_lit") else "furniture_stove_lit"
		elif _night and f["kind"] == "decor" and Art.has_picture(art_name + "_lit"):
			art_name += "_lit"
		if f["kind"] == "job_spot":
			art_name = session.jobs.spot_sprite(id)
			spr.visible = art_name != "" and not session.room_layout(current).hidden.has(id)
			if not spr.visible:
				continue
		spr.texture = Art.texture(art_name)
		spr.offset = Vector2(-spr.texture.get_width() / 2.0, -spr.texture.get_height())


func room_center_px() -> Vector2:
	var layout: InteriorLayout = session.room_layout(current)
	return Vector2(layout.size) * TILE / 2.0


func _draw_room() -> void:
	if current == "":
		return
	var layout: InteriorLayout = session.room_layout(current)
	var inside: Dictionary = session.room_inside(current)
	var floor_tex := Art.texture(inside["floor"])
	var wall_tex := Art.texture(inside["wall"])
	var base_tex := Art.texture(inside.get("wall_base", inside["wall"]))
	var w := layout.size.x
	var h := layout.size.y
	var wh := layout.wall_height
	_floor.draw_rect(Rect2(-2000, -2000, 4000, 4000), Color(0.05, 0.04, 0.04))
	# Back wall: the bottom row of it carries the skirting board. A wall
	# picture as tall as the whole wall (Art Request 18) is one strip a column.
	var strip := wall_tex.get_height() >= wh * TILE
	for y in wh:
		for x in range(1, w - 1):
			if strip:
				if y == 0:
					_floor.draw_texture(wall_tex, Vector2(x, 0) * TILE)
			else:
				_floor.draw_texture(base_tex if y == wh - 1 else wall_tex, Vector2(x, y) * TILE)
	# Floor: a few board pictures mixed so no pattern repeats.
	var floors: Array[Texture2D] = [floor_tex]
	for a: String in inside.get("floor_alts", []):
		floors.append(Art.texture(a))
	for y in range(wh, h - 1):
		for x in range(1, w - 1):
			_floor.draw_texture(floors[posmod(x * 7 + y * 13 + x * y, floors.size())], Vector2(x, y) * TILE)
	for d: Dictionary in inside.get("decor", []):
		var dn := str(d["sprite"])
		if _night and Art.has_picture(dn + "_night"):
			dn += "_night"
		_floor.draw_texture(Art.texture(dn), Vector2(float(d["pos"][0]), float(d["pos"][1])) * TILE)
	for r: Dictionary in inside.get("rugs", []):
		_floor.draw_texture(Art.texture(r["sprite"]), Vector2(float(r["pos"][0]), float(r["pos"][1])) * TILE)
	# Thin trim round the room, on the inside edge of the border tiles.
	if inside.has("trim"):
		var trim := Art.texture(inside["trim"])
		var k := float(trim.get_width())
		var left := TILE - k
		var right := float((w - 1) * TILE)
		var bottom := float((h - 1) * TILE)
		_floor.draw_texture_rect(trim, Rect2(left, -k, k, bottom + 2 * k), true)
		_floor.draw_texture_rect(trim, Rect2(right, -k, k, bottom + 2 * k), true)
		_floor.draw_texture_rect(trim, Rect2(left, -k, right - left + k, k), true)
		_floor.draw_texture_rect(trim, Rect2(left, bottom, right - left + k, k), true)
	# The split station's inside wall, from the ceiling to the floor's end,
	# with its doorway (Art Request 29).
	if layout.inner_x >= 0:
		var iw := Art.texture("interior_inner_wall")
		var idw := Art.texture("interior_inner_doorway")
		for y in range(0, h - 1):
			if layout.in_inner_doorway(y):
				# A one-row doorway keeps its frame; a wide one is just open floor.
				if layout.inner_door_h == 1:
					_floor.draw_texture(idw, Vector2(layout.inner_x, y) * TILE)
				continue
			_floor.draw_texture(iw, Vector2(layout.inner_x, y) * TILE)
	for t: Vector2i in layout.doors:
		_floor.draw_texture(Art.texture("furniture_door"), Vector2(t * TILE))


## Decorating: the held piece, faint, where C would put it, edged green if it
## fits and red if not; a lifted station piece the same way.
func _draw_ghost() -> void:
	if session.location != Home.STATION or current != Home.STATION:
		return
	var item := session.selected_item()
	var p := {}
	var art := ""
	if not session.home.carrying.is_empty():
		var c: Dictionary = session.home.carrying
		var sz := Vector2i(int(c["size"][0]), int(c["size"][1]))
		var rect := session.home.target_rect(session.interior_pos, session.facing, sz, "floor")
		p = {"rect": rect, "why": session.home.floor_problem(rect, str(c["id"])), "place": "floor"}
		art = str(c["sprite"])
	elif item != "" and session.content.has("furniture", item):
		p = session.home.preview(item)
		art = str(p.get("sprite", ""))
	if not p.has("rect"):
		return
	var r: Rect2i = p["rect"]
	var ok := str(p["why"]) == ""
	var box := Rect2(Vector2(r.position) * TILE, Vector2(r.size) * TILE)
	var tex := Art.texture(art) if art != "" else null
	if tex != null:
		var at := Vector2(box.position.x + box.size.x / 2.0 - tex.get_width() / 2.0, box.end.y - tex.get_height())
		if str(p["place"]) != "floor":
			at = box.position
		_ghost.draw_texture(tex, at.round(), Color(1, 1, 1, 0.55))
	_ghost.draw_rect(box, Color(0.35, 0.85, 0.4, 0.9) if ok else Color(0.9, 0.3, 0.25, 0.9), false, 1.0)


## Townsfolk in a town shop's room: the keeper behind the counter and anyone
## visiting, where Shops says they are.
func _place_people() -> void:
	if not session.shops.has_room(current):
		return
	var here := session.shops.people_in(current)
	for id: String in here:
		if not _people.has(id):
			var r := session.content.row("townsfolk", id) if session.content.has("townsfolk", id) else {"id": id, "sprite": "npc_gord_dressed", "look": {}}
			var node := TownView.person_node(session, r)
			sort_root.add_child(node)
			_people[id] = node
		var node: Node2D = _people[id]
		# Someone in a heart event is drawn by the scene instead.
		node.visible = not session.life.cast.has(id)
		node.position = ((here[id] as Vector2) * TILE).round()
	for id: String in _people:
		if not here.has(id):
			(_people[id] as Node2D).visible = false


## The top middle of a person's picture in this room, for the name over them.
func head_of(person: String) -> Vector2:
	var node: Node2D = _people.get(person)
	if node == null:
		return Vector2.ZERO
	return position + node.position + Vector2(0, -30)
