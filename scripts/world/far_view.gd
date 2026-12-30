class_name FarView
extends Node2D
## Phase 6b: draws the far bank's sites (far_sites.gd): their props, some
## animated or changed by night; the five new creatures at their hours; the
## beavers; wisp lanterns laid; a lost visitor waiting; the elf post's
## mailboxes at the shelters; and the Ring of Nine's shadow mark.

const TILE := 16
## Frame sizes of the creature sheets; others come from the animals table.
const FRAMES := {"npc_sprite": Vector2i(16, 16), "npc_sprite_b": Vector2i(16, 16), "npc_elf": Vector2i(16, 16),
	"creature_wisp": Vector2i(8, 12), "npc_raccoon_mayor": Vector2i(16, 16), "ghost_train_engine": Vector2i(96, 48), "ghost_train_car": Vector2i(80, 48),
	"ghost_train_caboose": Vector2i(64, 48), "ghost_carl_1": Vector2i(24, 32), "ghost_carl_2": Vector2i(24, 32)}

var session: GameSession
var sort_root: Node2D
var _props: Array = []        # [{spr, frames, fps}]
var _beings: Array[Sprite2D] = []
var _extra: Array[Sprite2D] = []
var _dirty := true
var _key := ""
var _t := 0.0


func setup(s: GameSession, root: Node2D) -> void:
	session = s
	sort_root = root
	s.far.changed.connect(func() -> void: _dirty = true)
	s.regions.changed.connect(func() -> void: _dirty = true)
	s.day_began.connect(func() -> void: _dirty = true)
	s.jobs.spots_changed.connect(func() -> void: _dirty = true)
	s.finds.land_season_changed.connect(func() -> void: _dirty = true)


func _sprite(art: String, frames: int = 1) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.centered = false
	if Art.has_picture(art):
		spr.texture = Art.texture(art)
		spr.hframes = maxi(1, frames)
		var w := spr.texture.get_width() / spr.hframes
		spr.offset = Vector2(-w / 2.0, -spr.texture.get_height())
	sort_root.add_child(spr)
	return spr


func _clear() -> void:
	for p: Dictionary in _props:
		(p["spr"] as Sprite2D).queue_free()
	_props.clear()
	for spr in _extra:
		spr.queue_free()
	_extra.clear()


func _rebuild() -> void:
	_clear()
	var f := session.far
	for p: Dictionary in f.props_now():
		var spr := _sprite(str(p["sprite"]), int(p["frames"]))
		if p.has("sheet"):   # someone standing: the first picture of a walking sheet
			spr.hframes = int(p["sheet"][0])
			spr.vframes = int(p["sheet"][1])
			spr.offset = Vector2(-spr.texture.get_width() / spr.hframes / 2.0, -spr.texture.get_height() / float(spr.vframes))
			spr.position = (Vector2(p["pos"]) * TILE).round()
			_extra.append(spr)
			continue
		spr.position = (Vector2(p["pos"]) * TILE).round()
		# A prop with a set frame (6c: a lamp lit or not) doesn't animate.
		if p.has("frame"):
			spr.frame = int(p["frame"])
			_extra.append(spr)
			continue
		_props.append({"spr": spr, "frames": int(p["frames"]), "fps": float(p["fps"])})
	# Wisp lanterns laid on the fen pools: lit at dusk and after.
	var spots := f.lantern_spots()
	var lit := 1 if session.wildlife.phase() in ["dusk", "night"] else 0
	for i in spots.size():
		if f.laid.has("wisps:%d" % i) or session.creatures.settled("wisps"):
			var spr := _sprite("obj_wisp_lantern", 2)
			spr.frame = lit
			spr.position = (Vector2(spots[i]) * TILE).round()
			_extra.append(spr)
	# The lost visitor, sitting on a log.
	if not f.lost.is_empty():
		var spr := _sprite("patron_lost", 2)
		spr.position = (f._v(f.lost["pos"]) * TILE).round()
		_extra.append(spr)
	# The elf post's mailboxes, once the elves are settled.
	if session.creatures.settled("elves"):
		for sh: String in f.post_shelters():
			var spr := _sprite("obj_elf_mailbox")
			spr.position = ((f.mailbox_pos(sh) + Vector2(0, 0.5)) * TILE).round()
			_extra.append(spr)
	# The Ring's shadow ends where something waits.
	if f.shadow_target.has("pos"):
		var spr := _sprite("obj_ring_stone")
		spr.modulate = Color(0.2, 0.2, 0.3, 0.55)
		spr.position = (f._v(f.shadow_target["pos"]) * TILE).round()
		_extra.append(spr)


func _process(delta: float) -> void:
	if session == null:
		return
	_t += delta
	var outside := not session.place.in_building() and not session.place.in_town()
	visible = outside
	var key := "%s:%s:%s:%d:%d:%d" % [session.current_weather(), session.wildlife.phase(), session.clock.season_name(), session.clock.absolute_day(), 1 if session.creatures.aurora_now() else 0, session.clock.minute / 30]
	if key != _key:
		_key = key
		_dirty = true
	if _dirty:
		_dirty = false
		_rebuild()
	for p: Dictionary in _props:
		var spr: Sprite2D = p["spr"]
		spr.visible = outside
		if int(p["frames"]) > 1:
			spr.frame = int(_t * float(p["fps"])) % int(p["frames"])
	for spr in _extra:
		spr.visible = outside
	_draw_beings(outside)


func _draw_beings(outside: bool) -> void:
	var out: Array = session.far.creatures_out() + session.far.beavers_out() + session.regions.train_out() if outside else []
	while _beings.size() < out.size():
		var spr := Sprite2D.new()
		spr.centered = false
		sort_root.add_child(spr)
		_beings.append(spr)
	for i in _beings.size():
		var spr := _beings[i]
		if i >= out.size():
			spr.visible = false
			continue
		var o: Dictionary = out[i]
		var art := str(o["sprite"])
		if bool(o.get("wave", false)):
			art += "_%d" % (1 + int(_t * 3.0) % 2)   # Carl's two pictures: his arm up, his arm down
		if spr.texture == null or str(spr.get_meta("art", "")) != art:
			if not Art.has_picture(art):
				spr.visible = false
				continue
			spr.texture = Art.texture(art)
			spr.set_meta("art", art)
			var fs := _frame_size(art)
			spr.hframes = maxi(1, spr.texture.get_width() / fs.x)
			spr.vframes = maxi(1, spr.texture.get_height() / fs.y)
			spr.offset = Vector2(-fs.x / 2.0, -fs.y - float(o.get("lift", 0.0)))
		spr.visible = true
		var bob := sin(_t * 3.0 + float(i)) * 2.0 if bool(o.get("fly", false)) else 0.0
		spr.position = (Vector2(o["pos"]) * TILE + Vector2(0, bob - (6.0 if bool(o.get("fly", false)) else 0.0))).round()
		spr.frame = int(_t * 4.0 + float(i)) % spr.hframes


func _frame_size(art: String) -> Vector2i:
	if FRAMES.has(art):
		return FRAMES[art]
	for r: Dictionary in session.content.rows("animals"):
		if str(r.get("sprite", "")) == art:
			var f: Array = r["frame"]
			return Vector2i(int(f[0]), int(f[1]))
	return Vector2i(16, 16)
