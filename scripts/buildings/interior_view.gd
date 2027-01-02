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
var _sky: String = ""      # the weather last drawn in the windows (tracker #73)
var _window_cache: Dictionary = {}   # "picture:sky" -> the window with that weather in its glass
var _people: Dictionary = {}   # townsperson id -> Node2D, in a town shop's room
var _anim_t: float = 0.0       # Phase 7d: furniture with frames (the rotisserie) turns
var _anim_k: int = 0
var _parcels: int = 0          # parcels drawn on the post office counter
var _cards_node: Node2D        # postcards pinned up in a townsperson's room
# Phase 7d: where the gifts stand on the collector's shelf (its four
# boards, top to bottom: spring, summer, autumn, winter), in the picture.
const SHELF_BOARDS := [28, 38, 48, 57]
const SHELF_X := [10, 19, 28, 37]


## Whether it is night now, for lamps and windows.
func _is_night() -> bool:
	return Daylight.is_night(session.tuning, session.clock.season_name(), session.clock.minute)


func _process(delta: float) -> void:
	if current == "" or not visible:
		return
	_place_people()
	_anim_t += delta
	if _anim_t >= 0.5:
		_anim_t = 0.0
		_anim_k += 1
		if current == GameSession.POST_OFFICE and session.boards.parcels_waiting().size() != _parcels:
			refresh()
		for id: String in _furniture_sprites:
			if (_furniture_sprites[id]["row"] as Dictionary).has("frames") or (_furniture_sprites[id]["row"] as Dictionary).has("fill"):
				refresh()
				break
	_ghost.queue_redraw()
	var n := _is_night()
	if n != _night:
		_night = n
		refresh()
		_floor.queue_redraw()
	var k := _sky_kind()
	if k != _sky:
		_sky = k
		_floor.queue_redraw()
	if session.regions.flooded(current) != _wet:
		_wet = not _wet
		_floor.queue_redraw()


## What the windows show of the weather by day: "" (the picture's own blue
## sky), or grey, rain, snow or fog. Night windows are their own pictures.
func _sky_kind() -> String:
	if _night:
		return ""
	match session.current_weather():
		"overcast":
			return "grey"
		"rain", "storm":
			return "rain"
		"snow", "blizzard":
			return "snow"
		"fog":
			return "fog"
	return ""


## A window picture with the weather in its glass: the sky-blue pixels
## recoloured, with streaks of rain or flakes of snow. Made once and kept.
func _weather_window(name: String, kind: String) -> Texture2D:
	var key := name + ":" + kind
	if _window_cache.has(key):
		return _window_cache[key]
	var img := Art.texture(name).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var base: Color = {"grey": Color(0.62, 0.66, 0.72), "rain": Color(0.5, 0.56, 0.66), "snow": Color(0.8, 0.83, 0.88), "fog": Color(0.84, 0.85, 0.86)}[kind]
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5 or not (c.b > c.r + 0.08 and c.b >= c.g - 0.02 and c.v > 0.45):
				continue
			var o := base.lerp(Color(c.v, c.v, c.v), 0.25)
			if kind == "rain" and posmod(x * 2 + y, 5) == 0 and posmod(y, 3) != 0:
				o = o.lightened(0.3)
			elif kind == "snow" and posmod(x * 7 + y * 11, 9) == 0:
				o = Color(1, 1, 1)
			o.a = c.a
			img.set_pixel(x, y, o)
	var tex := ImageTexture.create_from_image(img)
	_window_cache[key] = tex
	return tex


var _wet := false    # the spring flood is over the floor (River and Swamp)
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
	_sky = _sky_kind()
	_wet = session.regions.flooded(current)
	refresh()
	_floor.queue_redraw()


func refresh() -> void:
	for id: String in _furniture_sprites:
		var spr: Sprite2D = _furniture_sprites[id]["sprite"]
		var f: Dictionary = _furniture_sprites[id]["row"]
		var art_name: String = f["sprite"]
		# Phase 7d: winter pictures (the coat rack heaped with parkas) and
		# frames that take turns (the rotisserie).
		if f.has("winter") and session.clock.season_name() == "winter":
			art_name = str(f["winter"])
		# Hester and Books: the bay window fogged on a foggy day.
		if f.has("fog_sprite") and session.current_weather() == "fog":
			art_name = str(f["fog_sprite"])
		if f.has("frames"):
			var fr: Array = f["frames"]
			art_name = str(fr[_anim_k % fr.size()])
		if f["kind"] == "stove" and session.structures.stove_lit(current):
			art_name = art_name + "_lit" if Art.has_picture(art_name + "_lit") else "furniture_stove_lit"
		elif _night and f["kind"] == "decor" and Art.has_picture(art_name + "_lit"):
			art_name += "_lit"
		# Hollowpine Woods: Cedar Knob's radio glows once its aerial is strung.
		elif f.has("sprite_on") and session.jobs.spots_done.has("cedar_radio"):
			art_name = str(f["sprite_on"])
		# First Days: the station's wood box and kindling basket fill up.
		if str(f.get("fill", "")) == "wood":
			art_name = "furniture_wood_box_%d" % session.first.wood_level()
		elif str(f.get("fill", "")) == "kindling":
			art_name = "furniture_kindling_basket_full" if session.first.kindling_full() else "furniture_kindling_basket"
		if f["kind"] == "job_spot":
			art_name = session.jobs.spot_sprite(id)
			spr.visible = art_name != "" and not session.room_layout(current).hidden.has(id)
			if not spr.visible:
				continue
		if f["kind"] in ["page", "floorboard"]:
			spr.visible = not session.room_layout(current).hidden.has(id)
			spr.z_index = 1
			if not spr.visible:
				continue
		spr.texture = Art.texture(art_name)
		spr.offset = Vector2(-spr.texture.get_width() / 2.0, -spr.texture.get_height())
		if art_name == "furniture_gift_shelf":
			_fill_shelf(spr)
		if art_name == "int_post_counter":
			_fill_parcels(spr)
	_pin_cards()


## Postcards the ranger sent, pinned up where their person lives or works.
func _pin_cards() -> void:
	if _cards_node == null:
		_cards_node = Node2D.new()
		_cards_node.z_index = 1
		add_child(_cards_node)
	for c: Node in _cards_node.get_children():
		c.queue_free()
	if session.talking == null or not session.place.in_town_room():
		return
	var cards: Array = session.talking.cards_in(current)
	for k in cards.size():
		var g := Sprite2D.new()
		g.texture = Art.texture(str(session.content.row("items", str(cards[k]))["icon"]))
		g.position = Vector2(24 + k * 14, 24 + (k % 2) * 5)
		_cards_node.add_child(g)
	# Art Request 37: small details in the room (a snow globe in the gift
	# shop's window, a book on a library shelf).
	for d: Dictionary in session.weird.room_details(current):
		var spr := Sprite2D.new()
		spr.texture = Art.texture(str(d["sprite"]))
		spr.position = ((d["pos"] as Vector2) + Vector2(0.5, 0.5)) * TILE
		_cards_node.add_child(spr)


## Parcels waiting for the ranger, as boxes on the post office counter,
## seen from the door (Talking and Favors spec).
func _fill_parcels(spr: Sprite2D) -> void:
	for c: Node in spr.get_children():
		if c.name.begins_with("parcel"):
			c.queue_free()
	_parcels = session.boards.parcels_waiting().size()
	for k in mini(_parcels, 3):
		var g := Sprite2D.new()
		g.name = "parcel_%d" % k
		g.centered = false
		var sizes := ["item_parcel_large", "item_parcel_medium", "item_parcel_small"]
		g.texture = Art.texture(sizes[k] if Art.has_picture(sizes[k]) else "item_parcel")
		g.scale = Vector2(1, 1) if Art.has_picture(sizes[k]) else Vector2(0.75, 0.75)
		g.position = spr.offset + Vector2(4 + k * 11, -6 - (k % 2) * 3)
		spr.add_child(g)


## Moose & Beaver's gifts on the collector's shelf, at half size, each
## season on its own board.
func _fill_shelf(spr: Sprite2D) -> void:
	for c: Node in spr.get_children():
		if c.name.begins_with("gift"):
			c.queue_free()
	var rows: Array = session.mb.shelf_rows()
	for r in 4:
		var row: Array = rows[r]
		for k in row.size():
			var g := Sprite2D.new()
			g.name = "gift_%d_%d" % [r, k]
			g.centered = false
			g.texture = Art.texture(str(row[k]))
			g.scale = Vector2(0.5, 0.5)
			g.position = spr.offset + Vector2(SHELF_X[k], SHELF_BOARDS[r] - 8)
			spr.add_child(g)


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
	if session.regions.flooded(current):      # the spring flood, over the boards
		var c: Array = session.tuning.value("river_and_swamp.flood_color")
		_floor.draw_rect(Rect2(Vector2(1, wh) * TILE, Vector2(w - 2, h - 1 - wh) * TILE), Color(c[0], c[1], c[2], c[3]))
	for d: Dictionary in inside.get("decor", []):
		var dn := str(d["sprite"])
		if _night and Art.has_picture(dn + "_night"):
			dn += "_night"
		var tex := Art.texture(dn)
		if _sky != "" and dn.contains("window") and not dn.contains("seat"):
			tex = _weather_window(dn, _sky)
		_floor.draw_texture(tex, Vector2(float(d["pos"][0]), float(d["pos"][1])) * TILE)
		var held: Array = d.get("holds", [])   # the rocks on their shelf
		for i in held.size():
			var slot: Array = session.tuning.value("rocks.shelf_slot")
			var across := session.tuning.integer("rocks.shelf_across")
			_floor.draw_texture(Art.texture(str(held[i])), Vector2(float(d["pos"][0]), float(d["pos"][1])) * TILE + Vector2(float(slot[0]) * (i % across), float(slot[1]) * (i / across)))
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
	var h := session.home_life.home_here()
	if session.place.building() != h.room_id or current != h.room_id:
		return
	var item := session.selected_item()
	var p := {}
	var art := ""
	if not h.carrying.is_empty():
		var c: Dictionary = h.carrying
		var sz := Vector2i(int(c["size"][0]), int(c["size"][1]))
		var rect := h.target_rect(session.place.pos(), session.place.facing, sz, "floor")
		p = {"rect": rect, "why": h.floor_problem(rect, str(c["id"])), "place": "floor"}
		art = str(c["sprite"])
	elif item != "" and session.content.has("furniture", item):
		p = h.preview(item)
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
			if Shops.is_clerk(id):
				r = {"id": id, "sprite": "npc_" + id, "look": {}}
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
