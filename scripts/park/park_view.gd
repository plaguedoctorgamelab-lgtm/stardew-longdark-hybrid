class_name ParkView
extends Node2D
## Draws the park's people and things in the world: facilities and their
## pads, small placed things, litter, troll badgers and, near the ranger,
## visitors as small characters made from layered pictures. Visitors far away
## are records only; they are drawn as they come within the tuned distance,
## from the same record, so nothing about them changes when they appear.

const TILE := 16
const TAPE_TIE := 25           # the tape is tied this many pixels up a pad stake (Art Request 20)
const SKIN: Array[Color] = [Color(0.98, 0.84, 0.72), Color(0.9, 0.7, 0.55), Color(0.76, 0.56, 0.4), Color(0.55, 0.38, 0.26), Color(0.38, 0.26, 0.18)]
const HAIR: Array[Color] = [Color(0.2, 0.14, 0.1), Color(0.45, 0.3, 0.18), Color(0.8, 0.65, 0.35), Color(0.6, 0.25, 0.12), Color(0.75, 0.75, 0.75)]
const CLOTH: Array[Color] = [Color(0.85, 0.3, 0.25), Color(0.25, 0.45, 0.8), Color(0.95, 0.75, 0.25), Color(0.35, 0.65, 0.4), Color(0.7, 0.4, 0.75), Color(0.95, 0.55, 0.2), Color(0.3, 0.7, 0.75), Color(0.9, 0.9, 0.85)]
const PANTS: Array[Color] = [Color(0.3, 0.32, 0.45), Color(0.45, 0.38, 0.3), Color(0.25, 0.25, 0.25), Color(0.55, 0.5, 0.4), Color(0.2, 0.35, 0.55)]
const HATS: Array[String] = ["", "visitor_hat_cap", "visitor_hat_wide", "visitor_hat_beanie"]
const PACKS: Array[String] = ["", "visitor_pack_small", "visitor_pack_big"]

var session: GameSession
var sort_root: Node2D
var _fac: Dictionary = {}      # pad id -> Sprite2D
var _rope: Dictionary = {}     # pad id -> Array of Sprite2D: a staked pad's corner stakes and tape
var _things: Dictionary = {}   # tile -> Sprite2D
var _litter: Dictionary = {}   # tile -> Sprite2D
var _badgers: Array = []       # Sprite2D
var _people: Dictionary = {}   # "party:member" -> Node2D
var _rent: Sprite2D
var _mailbox: Sprite2D
var _gate: Dictionary = {}     # Gate Campground: piece name -> Sprite2D (tents, benches, pump, woodpile...)
var _gate_key: String = ""     # what was last drawn there, to redraw only on a change
var _time: float = 0.0
var _wait: float = 0.0
var show_all: bool = false     # debug: visitors are drawn wherever they are loaded


func setup(s: GameSession, root: Node2D) -> void:
	session = s
	sort_root = root
	_rent = _sprite("obj_rent_sign")
	var rt := session.park_work.rent_sign_tile()
	_place(_rent, Vector2(rt) + Vector2(0.5, 1.0))
	_mailbox = _sprite("obj_station_mailbox")
	_place(_mailbox, session.visit.mailbox_pos() + Vector2(0, 0.5))
	session.park.changed.connect(refresh)
	session.day_began.connect(refresh)
	refresh()


func _sprite(art: String) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.centered = false
	spr.texture = Art.texture(art)
	spr.offset = Vector2(-spr.texture.get_width() / 2.0, -spr.texture.get_height())
	sort_root.add_child(spr)
	return spr


## Stands a sprite with its bottom middle on a point given in tiles.
func _place(spr: Node2D, at: Vector2) -> void:
	spr.position = (at * TILE).round()


func _set_art(spr: Sprite2D, art: String) -> void:
	var tex := Art.texture(art)
	if spr.texture != tex:
		spr.texture = tex
		spr.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())


func _free_rope(id: String) -> void:
	for n: Node in _rope[id]:
		n.queue_free()
	_rope.erase(id)


## A pad's roping: four corner stakes, and a piece of tape per tile along
## each edge, tied TAPE_TIE pixels up the stakes. Each piece is sorted one
## pixel in front of the edge's ground line so the stakes stand over it.
func _rope_pad(rc: Rect2i) -> Array:
	var out := []
	for c: Vector2i in [rc.position, Vector2i(rc.end.x, rc.position.y), Vector2i(rc.position.x, rc.end.y), rc.end]:
		var stake := _sprite("obj_pad_stakes")
		_place(stake, Vector2(c))
		out.append(stake)
	for i in rc.size.x:
		for gy: int in [rc.position.y, rc.end.y]:
			var h := _sprite("obj_pad_tape_h")
			var th := h.texture.get_height()
			h.position = Vector2((rc.position.x + i) * TILE, gy * TILE - 1)
			h.offset = Vector2(0, 1 - TAPE_TIE - ceili(th / 2.0))
			out.append(h)
	for i in rc.size.y:
		for gx: int in [rc.position.x, rc.end.x]:
			var v := _sprite("obj_pad_tape_v")
			v.position = Vector2(gx * TILE, (rc.position.y + i + 1) * TILE - 1)
			v.offset = Vector2(-floori(v.texture.get_width() / 2.0), 1 - TILE - TAPE_TIE)
			out.append(v)
	return out


## Redraws the facilities, placed things, litter and badgers.
func refresh() -> void:
	if session == null:
		return
	var park := session.park
	_rent.visible = session.structures.is_open("test_cabin")
	# The mailbox comes with the town; its flag is up when a letter waits.
	_mailbox.visible = session.town_open
	_set_art(_mailbox, "obj_station_mailbox_full" if not session.favors.mailbox.is_empty() or not session.life.mail_gifts.is_empty() else "obj_station_mailbox")
	# The second room pushes the mailbox along (Phase 4b).
	_place(_mailbox, session.visit.mailbox_pos() + Vector2(0, 0.5))
	# Facilities, pads and kits.
	var want := {}
	for r: Dictionary in park.pad_rows():
		var id: String = r["id"]
		var st := park.pad_state(id)
		if st == "" and not park.pad_shown(id):
			continue
		var art := "obj_pad_stakes"
		var f := park.fac_row(id)
		if st == "kit" or st == "building":
			art = "obj_kit_crates"
		elif st == "built" and r.has("camp"):
			art = "obj_fire_ring_lit" if session.gate_camp.fire_lit() else "obj_fire_ring"
		elif st == "built":
			art = f["sprite"]
			if f.has("sprite_badger") and park._badger_napping(id):
				art = f["sprite_badger"]
			if f.has("sprite_closed") and park.fac_closed(id):
				art = f["sprite_closed"]
		want[id] = art
	for id: String in _fac.keys():
		if not want.has(id):
			(_fac[id] as Node).queue_free()
			_fac.erase(id)
	for id: String in want:
		if not _fac.has(id):
			_fac[id] = _sprite(want[id])
		var spr: Sprite2D = _fac[id]
		_set_art(spr, want[id])
		var rc := park.pad_rect(id)
		var at := Vector2(rc.position.x + rc.size.x / 2.0, rc.end.y)
		if park.pad_row(id)["facility"] == "tower_lookout":
			at = session.door_front("static_tower") + Vector2(1.5, -0.4)
		elif park.pad_row(id).has("camp") and park.pad_state(id) == "built":
			at = session.gate_camp.fire_pos()
		elif want[id] == "obj_pad_stakes" or want[id] == "obj_kit_crates":
			at = Vector2(rc.position.x + rc.size.x / 2.0, rc.position.y + rc.size.y / 2.0 + 0.5)
		elif park.pad_row(id)["facility"] == "dock":
			spr.z_index = -15
		_place(spr, at)
		# A staked pad is roped off: a stake at each corner and flagging
		# tape between them. The tower's lookout keeps its single stake by
		# the door.
		var roped: bool = want[id] == "obj_pad_stakes" and park.pad_row(id)["facility"] != "tower_lookout"
		spr.visible = not roped
		if roped and not _rope.has(id):
			_rope[id] = _rope_pad(rc)
		elif not roped and _rope.has(id):
			_free_rope(id)
	for id: String in _rope.keys():
		if not want.has(id):
			_free_rope(id)
	_gate_key = ""
	_draw_gate()
	# Small things.
	for t: Vector2i in _things.keys():
		if not park.things.has(t):
			(_things[t] as Node).queue_free()
			_things.erase(t)
	for t: Vector2i in park.things:
		var th: Dictionary = park.things[t]
		var row := session.content.row("placeables", th["id"])
		var art: String = row["sprite"]
		if th["id"] == "trash_can":
			if bool(th["tipped"]):
				art = row["sprite_tipped"]
			elif int(th["trash"]) >= session.tuning.integer("upkeep.can_capacity"):
				art = row["sprite_full"]
		elif th["id"] == "fire_ring" and int(th["lit"]) > 0:
			art = row["sprite_lit"]
		if not _things.has(t):
			_things[t] = _sprite(art)
			_place(_things[t], Vector2(t) + Vector2(0.5, 1.0))
		_set_art(_things[t], art)
	# Litter.
	for t: Vector2i in _litter.keys():
		if not park.litter.has(t):
			(_litter[t] as Node).queue_free()
			_litter.erase(t)
	for t: Vector2i in park.litter:
		if not _litter.has(t):
			var spr := _sprite("obj_litter_%d" % int(park.litter[t]))
			spr.z_index = -15
			_place(spr, Vector2(t) + Vector2(0.5, 1.0))
			_litter[t] = spr
	# Badgers.
	for spr: Node in _badgers:
		spr.queue_free()
	_badgers = []
	for b: Dictionary in park.badgers:
		var spr := _sprite("troll_badger")
		spr.hframes = 4
		spr.offset = Vector2(-8, -16)
		spr.set_meta("tile", b["tile"])
		spr.visible = int(b["away_until"]) <= session.clock.absolute_day() and str(b.get("nap", "")) == ""
		_place(spr, Vector2(b["tile"]) + Vector2(0.5, 1.0))
		_badgers.append(spr)


func _process(delta: float) -> void:
	if session == null or not is_visible_in_tree():
		return
	_time += delta
	for i in _badgers.size():
		var spr: Sprite2D = _badgers[i]
		if spr.visible:
			spr.frame = int(_time * 3.0 + i) % 2 if int(_time) % 4 == 0 else 2
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0
		# Pads appear as sites become ready; check now and then.
		var shown := 0
		for r: Dictionary in session.park.pad_rows():
			if session.park.pad_shown(r["id"]) or session.park.pad_state(r["id"]) != "":
				shown += 1
		if shown != _fac.size():
			refresh()
		_draw_gate()
	_draw_people()
	_bob_notes()


## Gate Campground spec: the camp's own pieces. Before the kit, the old fire
## ring in the mown corner; built, the tents of the parties camped there (lit
## in the evening, out one by one in quiet hours), the log benches, pump,
## woodpile (four fill levels), notice board and lanterns. The fire ring
## itself is the pad's sprite. Redrawn when anything in it changes.
func _draw_gate() -> void:
	var gc := session.gate_camp
	if gc == null or not gc.has_pad():
		return
	var st := session.park.pad_state(GateCamp.PAD)
	var key := st
	if st == "built":
		key += "|%s|%s" % [gc.woodpile_art(), str(gc.fire_lit())]
		for p: Dictionary in gc.tents_up():
			key += "|%d:%s" % [int(p["tent"]), str(gc.tent_lit(p))]
		for i in (gc.layout("lanterns") as Array).size():
			key += "|L" + str(gc.lantern_lit(i))
		key += "|" + str(gc.evening_kind() in ["sing", "tune"] and gc.fire_lit() and gc.evening() and not gc.at_camp().is_empty())
	if key == _gate_key:
		return
	_gate_key = key
	var want := {}
	if st != "built":
		if st == "" or st == "ordered":
			want["old"] = ["obj_fire_ring", gc.at(gc.layout("before"))]
	else:
		var benches: Array = gc.layout("benches")
		for i in benches.size():
			want["bench%d" % i] = ["fest_log_bench", gc.at(benches[i])]
		want["pump"] = ["obj_water_pump", gc.at(gc.layout("pump"))]
		want["woodpile"] = [gc.woodpile_art(), gc.at(gc.layout("woodpile"))]
		want["board"] = ["obj_camp_notice_board", gc.at(gc.layout("board"))]
		var ls: Array = gc.layout("lanterns")
		for i in ls.size():
			want["lantern%d" % i] = ["obj_camp_lantern_lit" if gc.lantern_lit(i) else "obj_camp_lantern", gc.at(ls[i])]
		var arts: Array = gc.layout("tent_art")
		for p: Dictionary in gc.tents_up():
			var ti := int(p["tent"])
			want["tent%d" % ti] = [str(arts[ti % arts.size()]) + ("_lit" if gc.tent_lit(p) else ""), gc.tent_pos(ti)]
		if gc.evening_kind() in ["sing", "tune"] and gc.fire_lit() and gc.evening() and not gc.at_camp().is_empty():
			want["notes"] = ["emote_music", gc.fire_pos() + Vector2(0.3, -1.6)]
	for k: String in _gate.keys():
		if not want.has(k):
			(_gate[k] as Node).queue_free()
			_gate.erase(k)
	for k: String in want:
		if not _gate.has(k):
			_gate[k] = _sprite(want[k][0])
		_set_art(_gate[k], want[k][0])
		_place(_gate[k], want[k][1])
		if k == "notes":
			(_gate[k] as Sprite2D).z_index = 5
			(_gate[k] as Sprite2D).set_meta("base", (_gate[k] as Sprite2D).position)
	if st == "built" and _fac.has(GateCamp.PAD):
		_set_art(_fac[GateCamp.PAD], "obj_fire_ring_lit" if gc.fire_lit() else "obj_fire_ring")


## The tune's notes float up over the gate fire.
func _bob_notes() -> void:
	var n: Sprite2D = _gate.get("notes")
	if n == null or not n.has_meta("base"):
		return
	var base: Vector2 = n.get_meta("base")
	var f := fmod(_time * 0.5, 1.0)
	n.position = base + Vector2(sin(_time * 2.0) * 3.0, -f * 10.0).round()
	n.modulate.a = 1.0 - f * 0.8


## Draws the visitors near the ranger, one figure per person.
func _draw_people() -> void:
	var used := {}
	_spread_parties()
	if not session.place.in_building():
		var near := session.tuning.num("visitors.near_tiles")
		var r := session.place.park_pos()
		for p: Dictionary in session.park.visitors.parties:
			var pos: Vector2 = p["pos"]
			if not show_all and pos.distance_to(r) > near:
				continue
			var n := int(p["size"]) + int(p["guide"])
			for i in n:
				var key := "%d:%d" % [int(p["id"]), i]
				used[key] = true
				var node: Node2D = _people.get(key)
				if node == null:
					node = _make_person(p, i)
					_people[key] = node
				_pose(node, p, i)
				# Talking and Favors: a party with a ranger question shows a "?".
				if i == 0:
					var q := node.get_node_or_null("Ask") as Sprite2D
					var asks := session.talking != null and session.talking.visitors.asking(str(p["id"])) and Art.has_picture("emote_question")
					if asks and q == null:
						q = Sprite2D.new()
						q.name = "Ask"
						q.texture = Art.texture("emote_question")
						q.position = Vector2(0, -36)
						q.z_index = 5
						node.add_child(q)
					if q != null:
						q.visible = asks
	for key: String in _people.keys():
		if not used.has(key):
			(_people[key] as Node).queue_free()
			_people.erase(key)


## Mark's whole patrons (Art Request 30), by who they are in a party. A
## party bigger than its pool, or a pool with no pictures, falls back to the
## people put together from parts.
const POOLS := {
	"day_hiker": ["patron_hiker_pack", "patron_poles_man", "patron_poles_woman", "patron_runner", "patron_birder", "patron_photographer", "patron_wheelchair"],
	"cryptid_hunter": ["patron_cryptid_hunter", "patron_photographer"],
	"family": ["patron_mum", "patron_dad_carrier"],
	"family_kid": ["patron_kid_boots", "patron_kid_net"],
	"campers": ["patron_camper_chair", "patron_camper_guitar", "patron_hiker_pack"],
	"anglers": ["patron_angler"],
	"tour_group": ["patron_tourist", "patron_poles_man", "patron_poles_woman", "patron_photographer", "patron_birder"],
	"guide": ["patron_tour_guide"],
	"scout": ["patron_scout"],
	"scout_leader": ["patron_scout_leader"],
}


## Which of Mark's patrons person i of a party is, or "".
func patron_sheet(p: Dictionary, i: int) -> String:
	var kind: String = p["kind"]
	if kind == "oddball":
		return "oddball_" + str(p.get("oddball", "banana"))
	var guide := i >= int(p["size"])
	var leader := (kind == "scout_troop" or kind == "summer_camp") and i == int(p["size"]) - 1
	var pool := kind
	if guide:
		pool = "guide"
	elif kind == "scout_troop" or kind == "summer_camp":
		pool = "scout_leader" if leader else "scout"
	elif kind == "family" and i >= 2:
		pool = "family_kid"
	var names: Array = POOLS.get(pool, [])
	if names.is_empty():
		return ""
	var pick := str(names[posmod(hash([int(p["look"]), i]), names.size())])
	return pick if Art.has_picture(pick) else ""


func _make_person(p: Dictionary, i: int) -> Node2D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(p["look"]), i])
	var node := Node2D.new()
	sort_root.add_child(node)
	var kind: String = p["kind"]
	var guide := i >= int(p["size"])
	var leader := (kind == "scout_troop" or kind == "summer_camp") and i == int(p["size"]) - 1
	var kid := (kind == "family" and i >= 2) or ((kind == "scout_troop" or kind == "summer_camp") and not leader)
	var whole := patron_sheet(p, i)
	if whole != "":
		var one := Sprite2D.new()
		one.centered = false
		one.texture = Art.texture(whole)
		one.hframes = 4
		one.vframes = 4
		one.offset = Vector2(-8, -30)
		node.add_child(one)
		if kid:
			node.scale = Vector2(0.75, 0.75)
		node.set_meta("jitter", Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.25, 0.25)))
		return node
	var shirt := CLOTH[rng.randi() % CLOTH.size()]
	var pants := PANTS[rng.randi() % PANTS.size()]
	var hat := HATS[rng.randi() % HATS.size()]
	var pack := PACKS[rng.randi() % PACKS.size()]
	var scarf := false
	if kind == "scout_troop":
		shirt = Color(0.78, 0.7, 0.45)
		pants = Color(0.4, 0.42, 0.3)
		hat = "visitor_hat_beanie" if not leader else "visitor_hat_wide"
		pack = "visitor_pack_small" if not leader else "visitor_pack_big"
		scarf = true
	elif guide:
		shirt = Color(0.3, 0.5, 0.3)
		pants = Color(0.45, 0.38, 0.3)
		hat = "visitor_hat_wide"
		pack = ""
	elif kind == "campers":
		pack = "visitor_pack_big"
	elif kind == "anglers":
		hat = "visitor_hat_wide"
	var layers := [["visitor_body", SKIN[rng.randi() % SKIN.size()]], ["visitor_hair", HAIR[rng.randi() % HAIR.size()]], ["visitor_pants", pants], ["visitor_shirt", shirt]]
	if scarf:
		layers.append(["visitor_scarf", Color(0.2, 0.55, 0.3)])
	if pack != "":
		layers.append([pack, Color(0.55, 0.4, 0.3).lerp(shirt, 0.3)])
	if hat != "":
		layers.append([hat, CLOTH[rng.randi() % CLOTH.size()]])
	for l: Array in layers:
		var spr := Sprite2D.new()
		spr.centered = false
		spr.texture = Art.texture(l[0])
		spr.hframes = 4
		spr.vframes = 4
		# Hair and hats can sit a pixel higher than drawn, to clear the eyes.
		var lift := float((session.tuning.value("look.visitor_layer_lift") as Dictionary).get(l[0], 0))
		spr.offset = Vector2(-8, -24 - lift)
		spr.modulate = l[1]
		node.add_child(spr)
	if kid:
		node.scale = Vector2(0.8, 0.8)
	node.set_meta("jitter", Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.25, 0.25)))
	return node


var _party_shift: Dictionary = {}   # party id -> where its group stands, from its own spot
var _party_lag: Dictionary = {}     # party id -> how far behind a party ahead on the trail it walks


## Parties standing or walking on the same spot are drawn a little apart,
## each group on its own patch of open ground, so they never stack into one
## pile (tracker #134: families waiting at the gate, two parties that set
## off together walking as one heap).
const GROUP_SLOTS := [Vector2(0, 0), Vector2(2.6, 0.3), Vector2(-2.6, 0.3), Vector2(0, 2.0), Vector2(2.6, 2.3), Vector2(-2.6, 2.3), Vector2(0, -2.0), Vector2(5.2, 0.6), Vector2(-5.2, 0.6), Vector2(0, 4.6), Vector2(2.6, 4.9), Vector2(-2.6, 4.9)]


func _spread_parties() -> void:
	_party_shift.clear()
	_party_lag.clear()
	var placed: Array = []   # [center, walking]
	var ps: Array = session.park.visitors.parties.duplicate()
	ps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for p: Dictionary in ps:
		var st := str(p["state"])
		if st == "camp" or st == "done" or st == "lost":
			continue
		if session.gate_camp.by_tent(p):
			continue
		var pos := _gather(p)
		var walking := st == "walk"
		var shift := Vector2.ZERO
		if walking:
			# Behind any party already on this bit of trail.
			var ahead := placed.filter(func(e: Array) -> bool: return bool(e[1]) and (e[0] as Vector2).distance_to(pos) < 1.2).size()
			_party_lag[int(p["id"])] = 1.6 * float(ahead)
		else:
			for slot: Vector2 in GROUP_SLOTS:
				var c := pos + slot
				if _solid_near(c):
					continue
				if placed.any(func(e: Array) -> bool: return not bool(e[1]) and (e[0] as Vector2).distance_to(c) < 2.2):
					continue
				shift = slot
				break
		placed.append([pos + shift, walking])
		_party_shift[int(p["id"])] = shift


## Where a party gathers: its own spot, or beside the tables at a picnic.
func _gather(p: Dictionary) -> Vector2:
	var pos: Vector2 = p["pos"]
	var visitors := session.park.visitors
	if visitors.doing(p) != "picnic":
		return pos
	var place := str((p["legs"][int(p["leg"])] as Dictionary)["ref"])
	for pad: String in session.park.built_pads("picnic_area", place):
		var r := Rect2(session.park.pad_rect(pad)).grow(1.0)
		return pos.clamp(r.position, r.end)
	return pos


func _solid_near(c: Vector2) -> bool:
	var w := session.world
	if w == null:
		return false
	return w.is_solid(Vector2i(floori(c.x), floori(c.y))) or w.is_solid(Vector2i(floori(c.x - 1.0), floori(c.y))) or w.is_solid(Vector2i(floori(c.x + 1.0), floori(c.y)))


## Where one person of a party stands, and which way they face.
func _pose(node: Node2D, p: Dictionary, i: int) -> void:
	var pos: Vector2 = p["pos"]
	var state: String = p["state"]
	var path: PackedVector2Array = p["path"]
	var dir := Vector2.DOWN
	var pi := int(p["pi"])
	if state == "walk" and pi < path.size():
		var d := path[pi] - pos
		if d.length() > 0.01:
			dir = d.normalized()
	var jit: Vector2 = node.get_meta("jitter")
	var at := pos
	var walking := state == "walk"
	if walking:
		# A loose line behind the leader.
		at = pos - dir * (0.75 * i + float(_party_lag.get(int(p["id"]), 0.0))) + Vector2(-dir.y, dir.x) * jit.x
	elif session.gate_camp.by_tent(p):
		# Gate Campground: by their tent in the afternoon, round the fire in
		# the evening, in their tent in quiet hours.
		var gc := session.gate_camp
		if gc.asleep(p):
			node.visible = false
			return
		if state == "camp" and gc.evening() and gc.fire_lit():
			var n := maxi(1, gc.at_camp().size())
			var k := gc.at_camp().find(p)
			var a := TAU * (float(maxi(k, 0)) + float(i) / maxf(1.0, float(p["size"])) * 0.6) / float(n) + 0.4
			at = gc.fire_pos() + Vector2(cos(a) * 1.5, sin(a) * 0.9 + 0.1)
		else:
			at = gc.tent_spot(p, i) + jit * 0.8
	elif state == "camp" and str(p["home"]) != "" and str(p["home"]) != "cabin":
		var c := session.park.pad_center(str(p["home"]))
		var a := TAU * float(i) / maxf(1.0, float(p["size"]))
		at = c + Vector2(cos(a), sin(a) * 0.6) * 1.6
	else:
		# A loose ring, wide enough that nobody stands on anybody (tracker #134).
		var n := maxf(1.0, float(p["size"]) + float(p["guide"]))
		var a := TAU * float(i) / n + 0.5
		var c: Vector2 = _gather(p) + (_party_shift.get(int(p["id"]), Vector2.ZERO) as Vector2)
		var ring := 0.0 if n <= 1.0 else 0.45 + 0.2 * n
		at = c + Vector2(cos(a) * ring, sin(a) * ring * 0.6) + jit * 0.5
		if _solid_near(at) and not _solid_near(c + Vector2(-cos(a) * ring, sin(a) * ring * 0.6)):
			at = c + Vector2(-cos(a) * ring, sin(a) * ring * 0.6)
	node.visible = true
	_place(node, at + Vector2(0.0, 0.5))
	var row := 0
	if absf(dir.x) > absf(dir.y):
		row = 1 if dir.x > 0.0 else 3
	else:
		row = 0 if dir.y > 0.0 else 2
	var frame := 0
	if walking:
		frame = int(_time * 6.0 + i) % 4
	for c: Node in node.get_children():
		(c as Sprite2D).frame = row * 4 + frame
