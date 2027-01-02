class_name Regions
extends RefCounted
## Region Development Spec (10 Dec 2026), phase one.
##
## Stage 0, the groundwork:
## - the six regions in order (park_regions), each opened by the player when its
##   own condition holds (Park in Spring Spec, Mark's region rules);
## - sites that open themselves: each new site has a notice post with its
##   first job, which joins the clipboard when the site is found;
## - a note board in every shelter (game_session.read_note_board);
## - a weekly supply drop into each open shelter's chest;
## - storage on the vehicles: a cart bed and a canoe dry bag.
##
## Stage 1, Lantern Meadows (region_sites): the Picnic Terraces, the Trout
## Pool, the Meadow Bird Blind, the Hum Stones, and the Old Fire Road.
##
## Stage 2, the Hollowpine Woods (0.11.0): the Star Tarn's star chart (a page
## a clear night, the bird log's way), the Sugarbush's sap and boil, the
## towers' radios reporting in once Cedar Knob's is strung, and the Rail
## Gate, which opens the Northern Line.

signal changed

const CART_SLOTS := 4
const CANOE_SLOTS := 2
const RAILCAR_SLOTS := 16
const SUPPLY: Dictionary = {"planks": 4, "nails": 6}
const SUPPLY_CAP: Dictionary = {"planks": 8, "nails": 12}
const STAR_PAGES := 5
const SAP_DAYS := 14                # the sap runs on spring's first days
const BOIL_SAP := 4
const BOIL_WOOD := 6
const BOIL_SYRUP := 2
const BOIL_MINUTES := 180
const MAPLES := 4

var _s: WeakRef
var content: ContentDB
var tuning: Tuning
var opened: Dictionary = {}         # region id -> the day the player opened it
var cart_bed: Inventory
var canoe_bag: Inventory
var railcar_bed: Inventory   # Site Jobs Rework: the railcar's flatbed
var supply_week: int = -1           # the last week a supply drop came
var hide_day: int = -1              # the last day the bird log was kept
var hum_order: Array = []           # stone index -> its pitch (0 lowest .. 4 highest)
var hum_next: int = 0               # the pitch to strike next
var tarn_night: int = -1            # the last night a star chart page was copied
var sap_days: Dictionary = {}       # tapped maple spot id -> the day its bucket was taken
var boil_day: int = -1              # the last day the sugar shack boiled
var report_day: int = -1            # the day reporting in began (-1: not yet)
var reported: Dictionary = {}       # finished job keys already reported in
var scene_pic: String = ""          # a picture behind the next notice (main shows it)
var _rows: Array = []
var _regions: Array = []
var _land: Dictionary = {}         # region id -> its land as polygons (shapes overlap; the first wins)
var _places: Dictionary = {}           # region -> its sites' landmarks, looked up once


var _train: Dictionary = {}        # the ghost train as it passes: x of its front, seen (never saved)
var _watch: Dictionary = {}       # a shift on watch under way: {at, looks, smoke, day}
var _site_region: Dictionary = {}  # site -> the region it is in (site_shut)
var _light: Dictionary = {}       # the lights on the last place's hummock: {night, leg} (never saved)
var _hum_day: int = -1            # the night the rails were last heard to hum


func _init(session: GameSession) -> void:
	_s = weakref(session)
	content = session.content
	tuning = session.tuning
	_rows = content.rows("region_sites")
	_regions = content.rows("park_regions")
	_regions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["order"]) < int(b["order"]))
	cart_bed = Inventory.new(content, CART_SLOTS)
	canoe_bag = Inventory.new(content, CANOE_SLOTS)
	railcar_bed = Inventory.new(content, RAILCAR_SLOTS)
	railcar_bed.takes_heavy = true
	session.jobs.job_done.connect(_on_job_done)
	session.jobs.spots_changed.connect(_on_spots)


func s() -> GameSession:
	return _s.get_ref()


func _t(id: String, args: Dictionary = {}) -> String:
	return content.text(id, args)


func today() -> int:
	return s().clock.absolute_day()


func new_game() -> void:
	opened = {}
	_light = {}
	for r: Dictionary in _regions:
		if str(r["opens_when"]) == "always":
			opened[str(r["id"])] = today()
	cart_bed.clear()
	canoe_bag.clear()
	railcar_bed.clear()
	supply_week = -1
	hide_day = -1
	hum_order = []
	hum_next = 0
	tarn_night = -1
	sap_days = {}
	boil_day = -1
	report_day = -1
	reported = {}


# --- the regions --------------------------------------------------------------------------------

func region_ids() -> Array[String]:
	var out: Array[String] = []
	for a: Dictionary in _regions:
		out.append(str(a["id"]))
	return out


func region_row(id: String) -> Dictionary:
	for a: Dictionary in _regions:
		if str(a["id"]) == id:
			return a
	return {}


## The region a tile position is in: the first shape that holds it.
func region_at(pos: Vector2) -> String:
	for a: Dictionary in _regions:
		var poly := PackedVector2Array()
		for p: Array in a["shape"]:
			poly.append(Vector2(float(p[0]), float(p[1])))
		if Geometry2D.is_point_in_polygon(pos, poly):
			return str(a["id"])
	return "" if _regions.is_empty() else str(_regions[0]["id"])


func region_center(id: String) -> Vector2:
	var a := region_row(id)
	if a.is_empty():
		return Vector2.INF
	return Vector2(float(a["center"][0]), float(a["center"][1]))


## Whether the player has opened a region (Mark's region rules, 23 Dec).
func is_open(id: String) -> bool:
	return opened.has(id)


## Whether a spot is behind the walls of a region not yet open.
func is_shut(pos: Vector2) -> bool:
	var id := region_strict(pos)
	return id != "" and bool(region_row(id)["walled"]) and not is_open(id)


## Whether a site is in a region not yet open. A site doesn't move, so where it
## is gets looked up once: trail travel asks every frame.
func site_shut(id: String) -> bool:
	if not _site_region.has(id):
		_site_region[id] = region_strict(s().sites.site_pos(id))
	var region := str(_site_region[id])
	return region != "" and bool(region_row(region)["walled"]) and not is_open(region)


## Whether this is the far bank while it's still to open. It has no walls,
## only the river, whose ford and ice wait for it to open: an older game may
## have left its ranger there.
func over_the_river(pos: Vector2) -> bool:
	return region_strict(pos) == "skull_lake_north" and not is_open("skull_lake_north")


## Opens every region whose own condition (opens_when) now holds, and says so.
func open_due() -> void:
	for r: Dictionary in _regions:
		var id := str(r["id"])
		if opened.has(id) or str(r["opens_when"]) == "always" or not s().conditions.test(str(r["opens_when"])):
			continue
		opened[id] = today()
		s().tell(_t(str(r["open_line"]), {"region": region_name(id)}))
		s().jobs.refresh_spots()
		if id == "northern_line":
			s().tell(_t("rg_line_tree_gone"))
			_irons_note()
		# What it hints at beyond: one site in each region it leads to.
		var marks := 0
		for lm: String in r["hints"]:
			if s().actions.do({"kind": "rumor", "landmark": lm}, {}) != "":
				marks += 1
		if marks > 0:
			s().tell(_t("rg_new_mark"))
		s().sites.reach_changed()    # a way in by water joins its landing's trail
		s().finds._apply_seasons()   # the river's ford and ice wait for both its banks
		changed.emit()


## The bridge gate, step 2: the kiln's irons bring Mend the bridge, once the
## Northern Line is open too.
func _irons_note() -> void:
	var jb := s().jobs
	if is_open("northern_line") and jb.is_done("open_charcoal_kiln") and jb.is_done("find_bridge") and not jb.is_done("mend_bridge"):
		s().show_note(_t("hw_irons_bridge"))


## A shut way in reach: what it says when tried (Mark's region rules), or "".
func shut_line(pos: Vector2, reach: float) -> String:
	var jb := s().jobs
	for id: String in jb.spot_ids():
		var r := jb.spot_row(id)
		if r.has("shut") and str(r["action"]) == "" and jb.spot_shown(id) and pos.distance_to(_nearest_on(id, pos)) <= reach + jb.spot_slack():
			return _t(str(r["shut"]))
	return ""


## The river by a ranger on the Northern Line, while the region across it is
## still to open: its water, or in winter its ice, is that region's border.
## X asks this last, so the bank's own things come first.
func shut_water() -> String:
	var g := s()
	if g.place.riding != "" or region_strict(g.place.park_pos()) != "northern_line":
		return ""
	var way := g.facing_vector()
	var t := g.place.park_tile() + way
	if not g.vehicles.is_water(t):
		return ""
	for _n in tuning.integer("northern_line.river_most_tiles"):
		t += way
		if not g.vehicles.is_water(t):
			if is_open(region_at(Vector2(t) + Vector2(0.5, 0.5))):
				return ""
			return _t("nl_ice_thin" if g.clock.season_name() == "winter" else "nl_river_shut")
	return ""


## A barrier that is itself a place still to map (the old bridge), in reach,
## or "". X maps it, then says why it's shut: the map's mark is there,
## and the bridge's post stands 15 tiles back.
func shut_place(pos: Vector2, reach: float) -> String:
	if shut_line(pos, reach) == "":
		return ""
	for r: Dictionary in content.rows("landmarks"):
		var id := str(r["id"])
		if bool(r.get("barrier", false)) and not s().map.is_landmark_mapped(id) and pos.distance_to(s().world.landmark_pos(id)) <= reach + s().jobs.spot_slack():
			return id
	return ""


## The point of an outdoor spot nearest to pos (a barrier is several tiles long).
func _nearest_on(id: String, pos: Vector2) -> Vector2:
	var at := s().jobs.spot_pos(id)
	var size: Array = s().jobs.spot_row(id)["size"]
	return Vector2(clampf(pos.x, at.x - float(size[0]) / 2.0, at.x + float(size[0]) / 2.0), clampf(pos.y, at.y - 0.5, at.y - 0.5 + float(size[1])))


## A region's own land: its shape less every region before it.
func land(id: String) -> Array:
	if _land.is_empty():
		var before: Array[PackedVector2Array] = []
		for r: Dictionary in _regions:
			var shape := PackedVector2Array()
			for p: Array in r["shape"]:
				shape.append(Vector2(float(p[0]), float(p[1])))
			var left: Array[PackedVector2Array] = [shape]
			for b in before:
				var next: Array[PackedVector2Array] = []
				for piece in left:
					next.append_array(Geometry2D.clip_polygons(piece, b))
				left = next
			_land[str(r["id"])] = left
			before.append(shape)
	return _land[id]


## Whether the map may show a place: its region is open, it's a barrier the
## ranger has been told of, or an open region hints at it (Mark's region rules).
func may_show(landmark_id: String) -> bool:
	var row := content.row("landmarks", landmark_id)
	var until := str((row.get("hint", {}) as Dictionary).get("until", ""))
	if until != "" and s().conditions.test(until):
		return false          # what it points at is over with
	if bool(row.get("barrier", false)) or is_open(region_at(s().world.landmark_pos(landmark_id))):
		return true
	for r: Dictionary in _regions:
		if is_open(str(r["id"])) and (r["hints"] as Array).has(landmark_id):
			return true
	return false


## How far the ranger has drawn a region: "closed" until it opens, "blank",
## "sketched" from its second mapped place, "complete" once most are mapped
## (Folded Map Spec, section 1). Worked out from the map, never kept.
func stage(id: String) -> String:
	if not is_open(id):
		return "closed"
	var places := places_in(id)
	var mapped := places.filter(func(lm: String) -> bool: return s().map.is_landmark_mapped(lm)).size()
	var enough := mini(floori(places.size() * s().tuning.num("map.complete_share")), places.size() - 1)
	if mapped >= enough:
		return "complete"
	return "sketched" if mapped >= s().tuning.integer("map.sketched_places") else "blank"


## The landmarks of the sites in a region.
func places_in(id: String) -> Array[String]:
	if _places.is_empty():
		for r: Dictionary in content.rows("sites"):
			var lm := str(r["landmark"])
			var region := region_at(s().world.landmark_pos(lm))
			if not _places.has(region):
				_places[region] = [] as Array[String]
			(_places[region] as Array[String]).append(lm)
	return _places.get(id, [] as Array[String])


## Where the places the ranger knows nothing of are.
func unfound_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for r: Dictionary in content.rows("landmarks"):
		var lm := str(r["id"])
		if not s().map.is_landmark_mapped(lm) and not s().map.sighted.has(lm):
			out.append(s().world.landmark_pos(lm))
	return out


func _on_job_done(key: String) -> void:
	open_due()
	if key == "rg_fire_road":
		# Mend the bridge waits for the road (0.10.52): say it's come in.
		s().show_note(_t("rg_fire_road_done_bridge" if s().jobs.is_done("find_bridge") else "rg_fire_road_done"))
	if key == "open_charcoal_kiln":
		_irons_note()


## A gate unlocked opens the region behind it at once. Cedar Knob's radio
## strung: reporting in starts from today.
func _on_spots() -> void:
	open_due()
	if s().jobs.spots_done.has("cedar_radio") and report_day < 0:
		report_day = today()


## The region a tile is in, or "" outside every shape (no fallback).
func region_strict(pos: Vector2) -> String:
	for a: Dictionary in _regions:
		var poly := PackedVector2Array()
		for p: Array in a["shape"]:
			poly.append(Vector2(float(p[0]), float(p[1])))
		if Geometry2D.is_point_in_polygon(pos, poly):
			return str(a["id"])
	return ""


## The region a park job's work is in, for its card (tracker #159): its own
## "region", or where its first site or spot is. "" for town favors.
func job_region(key: String) -> String:
	var g := s()
	var d := g.jobs.def(key)
	if d.is_empty() and content.has("jobs", key):
		d = content.row("jobs", key)
	if d.is_empty() or str(d.get("type", "")) == "townsfolk":
		return ""
	if str(d.get("region", "")) != "":
		return str(d["region"])
	for stp: Dictionary in d.get("steps", []):
		if stp.has("site") and content.has("sites", str(stp["site"])):
			var sp: Variant = content.row("sites", str(stp["site"])).get("spot")
			if sp is Array:
				return region_strict(Vector2(float(sp[0]), float(sp[1])))
		if stp.has("spot") and not g.jobs.spot_row(str(stp["spot"])).is_empty() and str(g.jobs.spot_row(str(stp["spot"]))["where"]) == "outdoor":
			return region_strict(g.jobs.spot_pos(str(stp["spot"])))
	return ""


func region_name(id: String) -> String:
	var a := region_row(id)
	return "" if a.is_empty() else _t(str(a["name"]))


# --- the sites -------------------------------------------------------------------------------

func rows() -> Array:
	return _rows


func row(id: String) -> Dictionary:
	for r: Dictionary in _rows:
		if str(r["id"]) == id:
			return r
	return {}


func spot(id: String) -> Vector2:
	var r := row(id)
	if r.is_empty():
		return Vector2.INF
	var p: Array = r["spot"]
	return Vector2(float(p[0]) + 0.5, float(p[1]) + 0.5)


func notice_pos(id: String) -> Vector2:
	var baked: Variant = s().world.meta.get("trail_job_points", {}).get("notice_" + id)
	if baked is Array:
		return Vector2(float(baked[0]) + 0.5, float(baked[1]) + 1.0)
	var r := row(id)
	var at: Array = r.get("notice_at", [-3, -2])
	return spot(id) + Vector2(float(at[0]), float(at[1])) + Vector2(0.0, 0.5)


func _hum_pos(id: String, k: int) -> Vector2:
	for p: Dictionary in row(id).get("props", []):
		if int(p.get("hum", -1)) == k:
			return spot(id) + Vector2(float(p["at"][0]), float(p["at"][1])) + Vector2(0.0, 0.5)
	return Vector2.INF


## Whether it's raining and dark: the Hum Stones hum.
func humming() -> bool:
	var g := s()
	return g.current_weather() in ["rain", "storm"] and g.wildlife.phase() in ["dusk", "night"]


## Every picture to draw at the new sites now, in far_sites' prop format.
func props() -> Array:
	var g := s()
	var out: Array = []
	var hum := humming()
	for r: Dictionary in _rows:
		var c := spot(str(r["id"]))
		out.append({"sprite": "obj_site_notice", "pos": notice_pos(str(r["id"])), "frames": 1, "fps": 1.0, "site": str(r["id"])})
		for p: Dictionary in r.get("props", []):
			if not g.conditions.test(str(p.get("shows", ""))):
				continue
			var art := str(p["sprite"])
			if p.has("hum") and hum:
				art = "obj_hum_stone_glow_%d" % int(p["hum"])
			elif bool(p.get("maple", false)):
				art = maple_art()
			elif bool(p.get("tarn", false)) and stars_showing():
				art = "obj_star_tarn_night"
			out.append({"sprite": art, "pos": c + Vector2(float(p["at"][0]), float(p["at"][1])) + Vector2(0.0, 0.5),
					"frames": int(p.get("frames", 1)), "fps": float(p.get("fps", 2.0)), "site": str(r["id"])})
	if lights_out():
		out.append({"sprite": "obj_follow_light", "pos": light_pos(), "frames": 1, "fps": 1.0, "site": "lantern_hummock"})
	return out


## Tiles the stones and notice posts stand on: solid, like a bench.
func solid_tiles() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Dictionary in _rows:
		var np := notice_pos(str(r["id"]))
		out.append(Vector2i(floori(np.x), floori(np.y - 0.5)))
		for p: Dictionary in r.get("props", []):
			# A picture that covers ground nobody walks on (the Star Tarn's water).
			if p.has("block"):
				var b: Array = p["block"]
				var at := Vector2i(spot(str(r["id"])).floor())
				for yy in int(b[3]):
					for xx in int(b[2]):
						out.append(at + Vector2i(int(b[0]) + xx, int(b[1]) + yy))
			var sz: Array = p.get("size", [0, 0])
			if str(p.get("shows", "")) != "" or int(sz[0]) <= 0:
				continue
			var pos := spot(str(r["id"])) + Vector2(float(p["at"][0]), float(p["at"][1]))
			out.append(Vector2i(floori(pos.x), floori(pos.y)))
	return out


func apply_solid() -> void:
	var g := s()
	for t: Vector2i in solid_tiles():
		g.world.set_blocked(t, true)


## X outdoors: a notice post, the bird hide, a Hum Stone. True when handled.
func interact(pos: Vector2, reach: float) -> bool:
	var g := s()
	for r: Dictionary in _rows:
		var id := str(r["id"])
		if pos.distance_to(spot(id)) > 12.0:
			continue
		# The nearer of a stone and the notice post takes the press: stone 1
		# stands beside the post (tracker #156).
		if notice_for_x(pos, reach) == id:
			_read_notice(id)
			return true
		# A site still to map, or ready to declare open, takes the press
		# before its stones, as the prompt says (#197).
		if g.hands.bare_site_in_reach(reach) == id:
			return false
		var stone := hum_stone_for_x(pos, reach) if id == "hum_stones" else -1
		if stone >= 0:
			_strike(stone)
			return true
		if id == "bird_blind" and pos.distance_to(g.jobs.spot_pos("bird_blind_hide")) <= reach + 1.2 \
				and g.jobs.spots_done.has("bird_blind_hide") and g.hands.bare_site_in_reach(reach) != "bird_blind":
			_sit_in_hide()
			return true
		if id == "star_tarn" and pos.distance_to(spot(id) + Vector2(0.0, -1.5)) <= reach + 1.5 and g.hands.bare_site_in_reach(reach) != "star_tarn":
			_copy_stars()
			return true
		if id == "last_signal" and signal_for_x(pos, reach):
			_tend_signal()
			return true
		if id == "trailhead" and g.far.register_in_reach(pos, reach):
			g.far.read_register()
			return true
		if id in ["barrens", "peat_cutting"] and _pick_fruit(pos, reach):
			return true
		if id == "moose_lick" and lick_seat_in_reach(pos, reach):
			_watch_the_lick()
			return true
		if id == "sap_camp":
			var maple := tapped_maple(pos, reach)
			if maple != "":
				_take_sap(maple)
				return true
			if g.jobs.spots_done.has("sap_shack") and pos.distance_to(g.jobs.spot_pos("sap_shack")) <= reach + 1.5:
				_boil()
				return true
	return false


# --- the Hollowpine Woods ----------------------------------------------------------------------

## A maple's picture this season.
func maple_art() -> String:
	match s().clock.season_name():
		"autumn":
			return "obj_sugar_maple_autumn"
		"winter":
			return "obj_sugar_maple_bare"
	return "obj_sugar_maple"


## The night a time belongs to: after midnight is still last night.
func night_of() -> int:
	var m := s().clock.minute
	return today() if m >= 21 * 60 else today() - 1


## The hours the strange places keep: 9 pm to 4 am.
func _late_night() -> bool:
	var m := s().clock.minute
	return m >= 21 * 60 or m < 4 * 60


## Whether the Star Tarn shows its stars now: a clear night, 9 pm to 4 am,
## not at full moon.
func stars_showing() -> bool:
	var g := s()
	return _late_night() and g.current_weather() == "clear" and not g.creatures.is_full_moon_day()


func _copy_stars() -> void:
	var g := s()
	var have := g.far.fact("star_chart")
	if have >= STAR_PAGES:
		g.tell(_t("hw_tarn_done") if stars_showing() else _t("hw_tarn_day"))
		return
	if not g.jobs.known.has("open_star_tarn"):
		g.tell(_t("hw_tarn_not_yet"))
		return
	var m := g.clock.minute
	if not (m >= 21 * 60 or m < 4 * 60):
		g.tell(_t("hw_tarn_early") if m >= 17 * 60 else _t("hw_tarn_day"))
		return
	if g.current_weather() != "clear":
		g.tell(_t("hw_tarn_cloud"))
		return
	if g.creatures.is_full_moon_day():
		g.tell(_t("hw_tarn_moon"))
		return
	if tarn_night == night_of():
		g.tell(_t("hw_tarn_today"))
		return
	tarn_night = night_of()
	g.pass_minutes(45)
	g.far.count("star_chart")
	g.tell(_t("hw_tarn_page", {"n": have + 1, "of": STAR_PAGES}))
	if have + 1 >= STAR_PAGES:
		g.far.count("star_chart_full")
		var left := g.backpack.add("tarn_chart", 1)
		if left > 0:
			g.ground.to_ground("tarn_chart", left)
		g.park.office.add_note(_t("hw_tarn_full"), "strange")
		scene_pic = "vig_star_tarn"
		g.show_note(_t("hw_tarn_full"))
	changed.emit()


## What was planted and is in fruit within reach, the nearest, or "". One that
## has something to say before it's ready (`unripe`: the peat, still wet) counts.
func fruit_in_reach(pos: Vector2, reach: float) -> String:
	var jb := s().jobs
	var best := ""
	var best_d := reach + jb.spot_slack()
	for id: String in jb.spot_ids():
		var fruit: Dictionary = jb.spot_row(id).get("fruits", {})
		if fruit.is_empty() or not jb.spots_done.has(id):
			continue
		var d := pos.distance_to(jb.spot_pos(id))
		if d <= best_d and (fruit.has("unripe") or s().conditions.test(str(fruit["when"]))):
			best_d = d
			best = id
	return best


## What X does at it, for the prompt.
func fruit_verb(id: String) -> String:
	return _t(str((s().jobs.spot_row(id)["fruits"] as Dictionary).get("verb", "ss_verb_pick_fruit")))


## X at something planted that fruits (a job spot's `fruits`): picks it, every
## few days while its season lasts. The day is kept as a fact. The peat is the
## same: a stack, taken when it has dried, and cut again.
func _pick_fruit(pos: Vector2, reach: float) -> bool:
	var g := s()
	var id := fruit_in_reach(pos, reach)
	if id != "":
		var fruit: Dictionary = g.jobs.spot_row(id)["fruits"]
		if not g.conditions.test(str(fruit["when"])):
			g.tell(_t(str(fruit["unripe"])))
			return true
		var from := str(fruit.get("tuning", "skull_lake_south.fruit"))
		var days := tuning.integer(from + "_days")
		if today() - int(g.facts.value("picked:" + id, -days)) < days:
			g.tell(_t(str(fruit.get("soon", "ss_fruit_soon"))))
			return true
		var n := tuning.integer(from + "_each")
		if fruit.has("fact") and g.far.fact(str(fruit["fact"])) == 0:
			g.far.count(str(fruit["fact"]))
			g.jobs.mark_dirty()
		g.facts.put("picked:" + id, today())
		var left := g.backpack.add(str(fruit["item"]), n)
		if left > 0:
			g.ground.to_ground(str(fruit["item"]), left)
		g.tell(_t(str(fruit.get("got", "ss_fruit_got")), {"n": n}))
		return true
	return false


## Whether the sap runs today: spring's first two weeks.
func sap_running() -> bool:
	var g := s()
	return g.clock.season_name() == "spring" and g.clock.day <= SAP_DAYS


func _take_sap(mid: String) -> void:
	var g := s()
	if not sap_running():
		g.tell(_t("hw_sap_none"))
		return
	if not g.jobs.is_active("sugaring_off"):
		g.tell(_t("hw_sap_no_job"))
		return
	if int(sap_days.get(mid, -1)) == today():
		g.tell(_t("hw_sap_today"))
		return
	sap_days[mid] = today()
	var left := g.backpack.add("sap_bucket", 1)
	if left > 0:
		g.ground.to_ground("sap_bucket", left)
	g.pass_minutes(10)
	g.tell(_t("hw_sap_got"))
	g.jobs.mark_dirty()
	changed.emit()


## The sugar shack's evaporator: 4 buckets of sap and 6 firewood, three
## hours, two jars of syrup.
func _boil() -> void:
	var g := s()
	if not sap_running() and g.crafting.have("sap_bucket") < BOIL_SAP:
		g.tell(_t("hw_boil_idle"))
		return
	if g.crafting.have("sap_bucket") < BOIL_SAP or g.crafting.have("firewood") < BOIL_WOOD:
		g.tell(_t("hw_boil_need", {"sap": g.crafting.have("sap_bucket"), "wood": g.crafting.have("firewood")}))
		return
	g.crafting._take("sap_bucket", BOIL_SAP)
	g.crafting._take("firewood", BOIL_WOOD)
	boil_day = today()
	g.jobs.mark_spots_changed()
	g.pass_minutes(BOIL_MINUTES)
	var left := g.backpack.add("maple_syrup", BOIL_SYRUP)
	if left > 0:
		g.ground.to_ground("maple_syrup", left)
	scene_pic = "vig_sugaring_off"
	g.show_note(_t("hw_boil_done"))
	g.jobs.event("collect", {"place": "sugaring"})
	changed.emit()


# --- the lookout's watch (M3 piece 4) ---------------------------------------------------------

## How many looks of a shift are done, sitting where the ranger is now.
func watch_looks(structure: String) -> int:
	return int(_watch["looks"]) if _watch.get("at", "") == structure else 0


## X at a watch desk: one look, an hour long. A shift is a few of them in one
## sitting, and the smoke seen on one is called in on the radio before the next.
func keep_watch() -> void:
	var g := s()
	var at := g.place.building()
	if g.wellbeing.is_day_off():
		g.tell(g.wellbeing.refusal_line())
		return
	if g.far.fact("ridge_watched") > 0:
		g.tell(_t("ss_watch_done"))
		return
	if not g.jobs.is_active("open_" + at):
		g.tell(_t("ss_watch_idle"))
		return
	if bool(_watch.get("smoke", false)):
		g.tell(_t("ss_watch_call_first"))
		return
	if g.wildlife.phase() == "night":
		g.tell(_t("ss_watch_dark"))
		return
	if _watch.get("at", "") != at:
		_watch = {"at": at, "looks": 0, "smoke": false, "day": today()}
	g.pass_minutes(tuning.integer("skull_lake_south.watch_minutes"))
	if _watch.is_empty() or g.place.building() != at:
		return
	var n := int(_watch["looks"]) + 1
	_watch["looks"] = n
	if n >= tuning.integer("skull_lake_south.watch_looks"):
		_watch = {}
		g.far.count("ridge_watched")
		g.show_note(_t("ss_watch_look_4") + "\n\n" + _t("ss_watch_over"))
	elif n == tuning.integer("skull_lake_south.watch_smoke_at"):
		_watch["smoke"] = true
		g.tell(_t("ss_watch_smoke"))
	else:
		g.tell(_t("ss_watch_look_1" if n == 1 else "ss_watch_look_2"))
	g.jobs.mark_dirty()


# --- River and Swamp (M3 piece 5) ------------------------------------------------------------

## The seat behind the rope at the watching place, in reach.
func lick_seat_in_reach(pos: Vector2, reach: float) -> bool:
	var g := s()
	return g.jobs.spots_done.has("lick_seat") and g.hands.bare_site_in_reach(reach) != "moose_lick" \
			and pos.distance_to(g.jobs.spot_pos("lick_seat")) <= reach + g.jobs.spot_slack()


## Whether what comes at dusk is there now.
func lick_moose() -> bool:
	return s().jobs.spots_done.has("lick_seat") and s().wildlife.phase() == "dusk"


func _watch_the_lick() -> void:
	var g := s()
	if not lick_moose():
		g.tell(_t("rs_lick_not_yet"))
		return
	if int(g.facts.value("lick_day", -1)) == today():
		g.tell(_t("rs_lick_still_here"))
		return
	g.facts.put("lick_day", today())
	var first := g.far.fact("moose_watched") == 0
	g.far.count("moose_watched")
	g.pass_minutes(tuning.integer("river_and_swamp.lick_minutes"))
	if first:
		g.show_note(_t("rs_lick_first"))
	else:
		g.tell(_t("rs_lick_again"))
	g.jobs.mark_dirty()


## Whether the spring flood is in a building (its row's `floods`): it wants
## pumping out when it's first mended, and again each spring.
func flooded(id: String) -> bool:
	var g := s()
	if id == "" or not content.has("structures", id) or not content.row("structures", id).has("floods") or not g.structures.is_open(id):
		return false
	var spring := today() - g.clock.season * tuning.integer("time.days_per_season") - (g.clock.day - 1)
	return int(g.facts.value("dried:" + id, -1)) < spring or not g.facts.has("dried:" + id)


## X at the pump: an hour's work, a few times over.
func work_pump() -> void:
	var g := s()
	var id := g.place.building()
	if not flooded(id):
		g.tell(_t("rs_pump_dry"))
		return
	if g.wellbeing.is_day_off():
		g.tell(g.wellbeing.refusal_line())
		return
	g.needs.spend(tuning.num("river_and_swamp.pump_energy"))
	g.pass_minutes(tuning.integer("river_and_swamp.pump_minutes"))
	var n := int(g.facts.value("pumped:" + id, 0)) + 1
	if n < tuning.integer("river_and_swamp.pump_goes"):
		g.facts.put("pumped:" + id, n)
		g.tell(_t("rs_pump_%d" % n))
		return
	g.facts.put("pumped:" + id, 0)
	g.facts.put("dried:" + id, today())
	g.far.count("shack_dry")
	g.tell(_t("rs_pump_done"))
	g.jobs.mark_dirty()


## The lights over the last place come out on any night, whatever the weather,
## while its job is on and tonight's haven't been followed to the end.
func lights_out() -> bool:
	var g := s()
	return _late_night() and g.jobs.is_active("open_lantern_hummock") \
			and g.far.fact("hummock_nights") < light_nights() and int(g.facts.value("hummock_day", -1)) != night_of()


func light_nights() -> int:
	return (row("lantern_hummock")["lights"] as Array).size()


## Where the light waits now: it goes on ahead as the ranger comes up to it.
func light_pos() -> Vector2:
	var path: Array = row("lantern_hummock")["lights"][s().far.fact("hummock_nights")]
	var at: Array = path[int(_light["leg"]) if int(_light.get("night", -1)) == night_of() else 0]
	return Vector2(float(at[0]) + 0.5, float(at[1]) + 0.5)


## What shines there at night, for the screen: [where, how far, how bright].
func glows() -> Array:
	if not lights_out():
		return []
	return [[light_pos(), tuning.num("river_and_swamp.light_glow_tiles"), tuning.num("river_and_swamp.light_glow_strength")]]


func _follow_lights() -> void:
	var g := s()
	if g.place.in_building() or g.place.in_town() or not lights_out() \
			or g.place.park_pos().distance_to(light_pos()) > tuning.num("river_and_swamp.light_near_tiles"):
		return
	var n := g.far.fact("hummock_nights")
	var path: Array = row("lantern_hummock")["lights"][n]
	if int(_light.get("night", -1)) != night_of():
		_light = {"night": night_of(), "leg": 0}
		g.tell(_t("rs_light_moves"))
	_light["leg"] = int(_light["leg"]) + 1
	if int(_light["leg"]) < path.size():
		changed.emit()
		return
	g.facts.put("hummock_day", night_of())
	_light = {}
	g.far.count("hummock_nights")
	if n == 0:      # the mitten's owner pays its way back
		g.park.money.earn(g.park.today(), "jobs", tuning.integer("river_and_swamp.lost_thing_money"))
	elif n + 1 == light_nights():
		g.far.count("hummock_followed")
		g.actions.do({"kind": "rumor", "landmark": "cave_door"}, {})
	g.show_note(_t("rs_light_night_%d" % (n + 1)))
	g.jobs.mark_dirty()
	changed.emit()


## Whether a spot is busy today (the sugar shack boiling).
func busy(id: String) -> bool:
	if id == "signal_clean":
		return signal_burning()
	return id == "sap_shack" and boil_day == today()


## X at a tower's radio. Cedar Knob's needs its aerial strung first; then
## any tower's radio offers Report in. True when handled here.
func radio(location: String) -> bool:
	var g := s()
	if bool(_watch.get("smoke", false)) and _watch["at"] == location:
		_watch["smoke"] = false
		g.show_note(_t("ss_watch_called"))
		return true
	if location == "cedar_knob" and not g.jobs.spots_done.has("cedar_radio"):
		if g.jobs.is_active("open_cedar_knob") and g.jobs.spot_open("cedar_radio"):
			g.hands.work_job_spot("cedar_radio")
		else:
			g.tell(_t("hw_radio_hiss"))
		return true
	if not g.jobs.unlocks.has("report_in") or str(content.row("structures", location).get("kind", "")) != "tower":
		return false
	g.ask_choice("rg_radio:" + location, _t("hw_radio_title"),
			[{"id": "report", "label": _t("hw_radio_report")}, {"id": "listen", "label": _t("hw_radio_listen")}, {"id": "", "label": _t("ui_leave_it")}])
	return true


## Report in: the jobs finished since the last report, read back.
func report_in() -> String:
	var g := s()
	var names: PackedStringArray = []
	for k: String in g.jobs.order:
		var st: Dictionary = g.jobs.known.get(k, {})
		if st.is_empty() or not bool(st.get("finished", false)) or int(st.get("fin_day", -1)) < report_day or reported.has(k):
			continue
		if str(g.jobs.def(k).get("type", "")) == "townsfolk":
			continue
		reported[k] = true
		names.append(str(g.jobs.def(k)["name"]))
	var text := _t("hw_report_none") if names.is_empty() else _t("hw_report_some", {"list": ", ".join(names)})
	g.tell(text)
	return text


## The sites a region's last place waits for, itself apart: [how many are
## open, how many there are]. Its row names them (waits_for), or it's every
## other site in the region.
func rest_of(site: String) -> Array[int]:
	var last := content.row("sites", site)
	var out: Array[int] = [0, 0]
	for r: Dictionary in content.rows("sites"):
		var counts: bool = str(r["id"]) in last["waits_for"] if last.has("waits_for") else str(r.get("region", "")) == str(last["region"])
		if str(r["id"]) != site and counts:
			out[1] += 1
			if s().sites.sites_open.has(str(r["id"])):
				out[0] += 1
	return out


## Whether every other site in a site's region is open (a region's last place
## waits for them: M3, Mark 25 Dec).
func rest_open(site: String) -> bool:
	var n := rest_of(site)
	return n[0] == n[1]


## Whether the rockfall on the Northern Line has all been broken up.
func line_clear() -> bool:
	for v: Array in s().world.meta["trail_job_points"]["cutting_rockfall"]:
		if not s().land.obstacle_at(Vector2i(int(v[0]), int(v[1]))).is_empty():
			return false
	return true


## What a region's last place says while its job waits for the others, or "".
func site_waits(id: String) -> String:
	var r := row(id)
	var job := str(r.get("job", ""))
	if job == "":
		return ""       # a building with no site to open
	var jr := content.row("jobs", job)
	if jr.is_empty() or s().jobs.known.has(job) or not str(jr["appears"]).contains("region_rest_open:") or rest_open(id):
		return ""
	var n := rest_of(id)
	return _t("rg_site_waits", {"name": content.text(str(content.row("landmarks", id)["name"])), "n": n[0], "of": n[1]})


func _read_notice(id: String) -> void:
	var g := s()
	var r := row(id)
	var job := str(r.get("job", ""))
	var jr := content.row("jobs", job)
	var parts := PackedStringArray([_t("rg_notice")])
	# The region's last place: its note would name the others, so until its
	# job comes the notice says only what it waits for.
	if not jr.is_empty() and not g.jobs.known.has(job) and str(jr["appears"]).contains("region_rest_open:") and not rest_open(id):
		var n := rest_of(id)
		parts.append(_t("rg_notice_waits", {"n": n[0], "of": n[1]}))
		g.show_note("\n\n".join(parts))
		return
	if not jr.is_empty():
		parts.append(_t(str(jr["note"])))
	if g.sites.sites_open.has(id):
		parts.append(_t("rg_notice_done"))
	elif not g.jobs.known.has(job) and not g.conditions.test("start_done"):
		parts.append(_t("rg_notice_later"))
	elif g.first.is_held(job):
		parts.append(_t("rg_notice_held"))
	g.show_note("\n\n".join(parts))
	g.jobs.mark_dirty()


func _sit_in_hide() -> void:
	var g := s()
	var have := g.far.fact("bird_log")
	var days := g.tuning.integer("sites.bird_log_days")
	if have >= days:
		# A game from when the log took longer: it's full already.
		if g.far.fact("bird_log_full") == 0:
			g.far.count("bird_log_full")
			changed.emit()
		g.tell(_t("rg_hide_full"))
		return
	if g.wildlife.phase() == "night":
		g.tell(_t("rg_hide_dark"))
		return
	if hide_day == today():
		g.tell(_t("rg_hide_today"))
		return
	hide_day = today()
	g.pass_minutes(60)
	g.far.count("bird_log")
	var bird := _t("rg_bird_%d" % (absi(hash("%d:%d" % [g.seed_value, today()])) % 8))
	g.tell(_t("rg_hide_sit", {"bird": bird, "n": have + 1, "of": days}))
	if have + 1 >= days:
		g.far.count("bird_log_full")
		g.tell(_t("rg_hide_full"))
	changed.emit()


## The new site whose notice post X reads here, or "". The nearer of the
## post and a stone takes the press (tracker #156), and the nearer of the
## post and a site still to map or ready to declare open (#197). The same goes
## for a thing to work with X: the shed's pallet and a maple stand by posts.
func notice_for_x(pos: Vector2, reach: float) -> String:
	var bare := s().hands.bare_site_in_reach(reach)
	for r: Dictionary in _rows:
		var id := str(r["id"])
		var nd := pos.distance_to(notice_pos(id))
		if nd > reach + 0.5:
			continue
		if bare == id and pos.distance_to(s().sites.site_door(id)) <= nd:
			continue
		var stone := hum_stone_for_x(pos, reach) if id == "hum_stones" else -1
		if stone >= 0 and pos.distance_to(_hum_pos(id, stone)) <= nd:
			continue
		if _work_nearer(pos, reach, nd):
			continue
		return id
	return ""


## Whether something X works is in reach and nearer than `d`: a job's spot, or
## a tapped maple.
func _work_nearer(pos: Vector2, reach: float, d: float) -> bool:
	var j := s().jobs
	var spot_id := j.spot_in_reach("x", pos, reach)
	if spot_id != "" and pos.distance_to(j.spot_pos(spot_id)) <= d:
		return true
	var maple := tapped_maple(pos, reach)
	return maple != "" and pos.distance_to(j.spot_pos(maple)) <= d


## The tapped maple in reach, or "".
func tapped_maple(pos: Vector2, reach: float) -> String:
	var j := s().jobs
	for k in MAPLES:
		var mid := "sap_maple_%d" % k
		if j.spots_done.has(mid) and pos.distance_to(j.spot_pos(mid)) <= reach + 0.6:
			return mid
	return ""


## The Hum Stone X strikes here, or -1. While the site is still to map, or
## ready to declare open, X does that instead: inside the ring a stone is
## nearly always in reach (tracker #197).
func hum_stone_for_x(pos: Vector2, reach: float) -> int:
	if s().hands.bare_site_in_reach(reach) == "hum_stones":
		return -1
	return hum_stone_in_reach(pos, reach)


## The Hum Stone in reach (the nearest), or -1. X or the hammer strikes it.
func hum_stone_in_reach(pos: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach + 0.4
	for k in 5:
		var hp := _hum_pos("hum_stones", k)
		if hp == Vector2.INF:
			continue
		var d := pos.distance_to(hp)
		if d <= best_d:
			best_d = d
			best = k
	return best


func strike(k: int) -> void:
	_strike(k)


func _strike(k: int) -> void:
	var g := s()
	if not humming():
		g.tell(_t("rg_hum_quiet"))
		return
	if hum_order.size() != 5:
		_shuffle_hum()
	var pitch := int(hum_order[k])
	# The tune found: one press plays the whole chord, once a night.
	if g.far.fact("hum_tuned") > 0:
		var tonight := g.clock.absolute_day()
		var rest := int(g.facts.value("hum_chord_day", -1)) == tonight
		g.facts.put("hum_chord_day", tonight)
		g.tell(_t("rg_hum_rest" if rest else "rg_hum_played"))
		return
	# A right note stays rung; a wrong one only sounds wrong.
	var note := {"note": _t("rg_hum_note_%d" % pitch)}
	if pitch != hum_next:
		g.tell(_t("rg_hum_wrong" if pitch > hum_next else "rg_hum_still", note))
		return
	hum_next += 1
	if hum_next >= 5:
		hum_next = 0
		g.far.count("hum_tuned")
		g.first.magical_first("fact:hum_tuned")
		g.facts.put("hum_chord_day", g.clock.absolute_day())
		g.tell(_t("rg_hum_tuned"))
	else:
		g.tell(_t("rg_hum_right", note.merged({"n": hum_next})))
	changed.emit()


## Each save's stones have their own order of notes.
func _shuffle_hum() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hum:%d" % s().seed_value)
	hum_order = [0, 1, 2, 3, 4]
	for i in range(4, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = hum_order[i]
		hum_order[i] = hum_order[j]
		hum_order[j] = tmp


## The stone with a pitch (tests and the debug panel).
func stone_with_pitch(pitch: int) -> int:
	if hum_order.size() != 5:
		_shuffle_hum()
	return hum_order.find(pitch)


# --- mornings: earnings and the supply drop ----------------------------------------------------

func morning() -> void:
	var g := s()
	open_due()      # the water gate's work shows by the morning after
	if g.clock.season == 0 and g.clock.day == 1:
		for sh: String in Year.SHELTERS:
			if flooded(sh) and g.facts.has("dried:" + sh):
				g.wellbeing.add_morning_line(_t("rs_flood_in"))
	var total := 0
	var parts: PackedStringArray = []
	for r: Dictionary in _rows:
		if r.get("earn") == null:
			continue
		var amount := earn_for(r, today() - 1)
		if amount <= 0:
			continue
		total += amount
		parts.append("%s %s" % [_t(str(r["name"])), content.coins(amount)])
		g.park.money.earn(g.park.today(), str((r["earn"] as Dictionary)["source"]), amount)
	if total > 0:
		g.tell(_t("far_earned", {"money": total, "list": ", ".join(parts)}))
	_supply_drop()
	if line_clear() and not g.facts.has("line_clear_day"):
		g.facts.put("line_clear_day", today() - 1)
	if int(g.facts.value("signal_day", -1)) < today() - 1:
		_signal_night(today() - 1, false)


# --- the Northern Line's nights (M3 piece 2) ------------------------------------------------

## Each frame: the signal's night counts at midnight for a ranger standing
## by it (morning() counts it for one who isn't), and the ghost train.
func update(delta: float) -> void:
	var g := s()
	if not _watch.is_empty() and (g.place.building() != _watch["at"] or _watch["day"] != today()):
		_watch = {}      # one sitting: stepping out ends the shift
	_follow_lights()
	if not _train.is_empty():
		_run_train(delta)
		return
	if g.clock.minute < tuning.integer("northern_line.hum_minute") or g.place.in_building() or g.place.in_town() \
			or not is_open("northern_line"):
		return
	if g.clock.minute >= tuning.integer("northern_line.midnight") and int(g.facts.value("signal_day", -1)) < today() \
			and g.place.park_pos().distance_to(spot("last_signal")) <= tuning.num("northern_line.signal_near_tiles"):
		_signal_night(today(), true)
	if _train_due():
		_start_train()


## The cleaned signal in reach, for X: filled with oil, or looked at.
func signal_for_x(pos: Vector2, reach: float) -> bool:
	var g := s()
	return g.jobs.spots_done.has("signal_clean") and g.hands.bare_site_in_reach(reach) != "last_signal" \
			and pos.distance_to(g.jobs.spot_pos("signal_clean")) <= reach + g.jobs.spot_slack()


## Whether the signal has burned its nights and turned green for good.
func signal_green() -> bool:
	return s().far.fact("signal_green") > 0


func signal_burning() -> bool:
	return s().far.fact("signal_oil") > 0


func _tend_signal() -> void:
	var g := s()
	var of := tuning.integer("northern_line.signal_nights")
	if signal_green():
		g.tell(_t("nl_signal_green"))
	elif signal_burning():
		g.tell(_t("nl_signal_burning", {"left": g.far.fact("signal_oil"), "n": g.far.fact("signal_nights"), "of": of}))
	elif g.crafting.have("lamp_oil") < 1:
		g.tell(_t("nl_signal_no_oil"))
	else:
		g.crafting._take("lamp_oil", 1)
		g.far.count("signal_oil", tuning.integer("northern_line.oil_nights"))
		g.pass_minutes(tuning.integer("northern_line.fill_minutes"))
		g.tell(_t("nl_signal_lit", {"nights": tuning.integer("northern_line.oil_nights")}))
		g.jobs.refresh_spots()
		changed.emit()


## A night the lamp burned. It counts wherever the ranger sleeps, and running
## dry keeps the count. On the last it whistles and turns green.
func _signal_night(day: int, near: bool) -> void:
	var g := s()
	if signal_green() or not signal_burning():
		return
	g.facts.put("signal_day", day)
	g.far.count("signal_oil", -1)
	g.far.count("signal_nights")
	if g.far.fact("signal_nights") >= tuning.integer("northern_line.signal_nights"):
		g.far.count("signal_green")
		g.park.office.add_note(_t("nl_signal_turned" if near else "nl_signal_found"), "strange")
		g.tell(_t("nl_signal_turned" if near else "nl_signal_found"))
	elif g.far.fact("signal_oil") == 0:
		g.tell(_t("nl_signal_dry"))
	g.jobs.refresh_spots()
	changed.emit()


## The night of the ghost train (Mark, 10 and 26 Dec): autumn's second full
## moon, once the line is clear. Cleared after that in its year, the train
## comes on the next full moon instead, that once.
func train_night(day: int) -> bool:
	var clear := int(s().facts.value("line_clear_day", -1))
	if clear < 0 or day < clear:
		return false
	var season_days := s().clock.days_per_season()
	var year_days := season_days * GameClock.SEASONS.size()
	var october := GameClock.SEASONS.find("autumn") * season_days + tuning.integer("northern_line.train_day") - 1
	if day % year_days == october:
		return true
	# "The next full moon": not the one of the night it was cleared.
	if day == clear or clear % year_days <= october or not s().creatures.is_full_moon_day(s().clock.day_of(day)):
		return false
	for d in range(clear + 1, day):
		if s().creatures.is_full_moon_day(s().clock.day_of(d)):
			return false          # it has been already
	return true


## Whether it comes now: its night, just after midnight, not yet seen
## tonight, and the ranger in sight of the rails. It waits for a ranger on
## the railcar to step off.
func _train_due() -> bool:
	var g := s()
	if line_clear() and not g.facts.has("line_clear_day"):
		g.facts.put("line_clear_day", today())
	if int(g.facts.value("train_day", -1)) == today() or not train_night(today()) or not _by_the_line():
		return false
	if _hum_day != today():
		_hum_day = today()
		g.tell(_t("nl_rails_hum"))
	return g.clock.minute >= tuning.integer("northern_line.midnight") and g.place.riding == ""


func _by_the_line() -> bool:
	var at := s().place.park_pos()
	var x: Array = tuning.value("northern_line.train_x")
	return at.x >= float(x[0]) and at.x <= float(x[1]) and absf(at.y - s().vehicles.rail_y(at.x)) <= tuning.num("northern_line.train_sight_tiles")


func _start_train() -> void:
	var g := s()
	g.vehicles.off_the_line()
	_train = {"x": g.place.park_pos().x - tuning.num("northern_line.train_start_tiles"), "seen": false}


## The train rolls by, west to east. As the caboose draws level it's been
## seen: only by the ranger, and only from here (D11).
func _run_train(delta: float) -> void:
	var g := s()
	var x: float = float(_train["x"]) + delta * tuning.num("northern_line.train_speed_tiles")
	_train["x"] = x
	if g.place.in_building() or g.place.in_town() or not _by_the_line():
		_train = {}
		return
	var past := x - tuning.num("northern_line.caboose_tiles") - g.place.park_pos().x
	if not bool(_train["seen"]) and past >= 0.0:
		_train["seen"] = true
		g.facts.put("train_day", today())
		var first := not g.facts.has("midnight_train")
		g.facts.put("midnight_train", true)
		g.tell(_t("nl_train_seen" if first else "nl_train_again"))
		g.park.office.add_note(_t("nl_train_note"), "strange")
	if past > tuning.num("northern_line.train_start_tiles"):
		_train = {}


## The train to draw now, front first: [{sprite, pos, lift}].
func train_out() -> Array:
	var out: Array = []
	if _train.is_empty():
		return out
	for c: Dictionary in tuning.value("northern_line.train_cars"):
		var x := float(_train["x"]) - float(c["back"])
		out.append({"sprite": str(c["sprite"]), "pos": Vector2(x, s().vehicles.rail_y(x) + tuning.num("railway.wheels_down_tiles") + float(c.get("in_front", 0.0))), "lift": float(c.get("lift", 0.0)), "wave": bool(c.get("wave", false))})
	return out


func earn_for(r: Dictionary, day: int) -> int:
	var g := s()
	var e: Dictionary = r["earn"]
	if str(e.get("only_days", "")) == "rain":
		if not g.sites.sites_open.has(str(r["id"])) or int(g.facts.value("rain_day", -99)) != day:
			return 0
		var n: Array = e["n"]
		var parties := int(n[0]) + absi(hash("%d:%s:%d" % [g.seed_value, str(r["id"]), day])) % (int(n[1]) - int(n[0]) + 1)
		return parties * int(content.row("income_sources", str(e["source"]))["price"])
	return g.far.earn_for(r, day)


## The shelters that get the weekly drop: every open one, and the station.
func supply_shelters() -> Array[String]:
	var g := s()
	var out: Array[String] = ["ranger_station"]
	for sh: String in Year.SHELTERS:
		if g.structures.is_open(sh) and g.structures.chests.has(sh):
			out.append(sh)
	return out


func _supply_drop() -> void:
	var g := s()
	var wk := today() / 7
	if wk == supply_week or today() % 7 != 0 or today() == 0:
		return
	supply_week = wk
	var lines: PackedStringArray = []
	for sh: String in supply_shelters():
		var inv: Inventory = g.structures.chests.get(sh, null)
		if inv == null:
			continue
		var got: PackedStringArray = []
		for it: String in SUPPLY:
			var room := int(SUPPLY_CAP[it]) - inv.count(it)
			var n := mini(int(SUPPLY[it]), room)
			if n <= 0:
				continue
			var left := inv.add(it, n)
			if n - left > 0:
				got.append("%d %s" % [n - left, content.item_word(it)])
		if not got.is_empty():
			lines.append(_t("rg_supply_line", {"items": ", ".join(got), "place": _shelter_name(sh)}))
	if not lines.is_empty():
		# Three wordings in turn, so no week reads like the last.
		var key := ["rg_supply_drop", "rg_supply_drop_1", "rg_supply_drop_2"][int(g.clock.absolute_day() / 7) % 3] as String
		g.wellbeing.add_morning_line(_t(key, {"list": "; ".join(lines)}))


func _shelter_name(sh: String) -> String:
	return s().far._shelter_name(sh)


# --- vehicle storage ---------------------------------------------------------------------------

func storage_of(kind: String) -> Inventory:
	if kind == "railcar":
		return railcar_bed
	return cart_bed if kind == "cart" else canoe_bag


## X at a parked cart or canoe: get in, or open its storage.
func vehicle_choice(kind: String) -> void:
	var g := s()
	var nm := content.item_word(kind) if content.has("items", kind) else kind
	g.ask_choice("rg_vehicle:" + kind, _t("rg_vehicle_title", {"vehicle": nm}),
			[{"id": "ride", "label": _t("rg_vehicle_ride")}, {"id": "store", "label": _t("rg_vehicle_store")}, {"id": "", "label": _t("ui_leave_it")}])


func on_choice(kind: String, option: String) -> void:
	var g := s()
	if kind.begins_with("rg_radio:"):
		if option == "report":
			report_in()
		elif option == "listen":
			g.hands.tower_radio_listen(kind.substr(9))
		return
	if kind.begins_with("rg_vehicle:"):
		var vk := kind.substr(11)
		if option == "ride":
			g.tell(g.vehicles.board(vk))
		elif option == "store":
			g.open_storage(_t({"cart": "rg_cart_bed", "railcar": "sj_railcar_bed"}.get(vk, "rg_canoe_bag")), storage_of(vk))


# --- saving ------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"opened": opened.duplicate(), "cart": cart_bed.to_array(), "canoe": canoe_bag.to_array(), "railcar": railcar_bed.to_array(), "supply_week": supply_week,
		"hide_day": hide_day, "hum_order": hum_order.duplicate(), "hum_next": hum_next,
		"tarn_night": tarn_night, "sap_days": sap_days.duplicate(), "boil_day": boil_day, "report_day": report_day,
		"reported": reported.keys()}


func from_dict(d: Dictionary) -> void:
	_train = {}
	_watch = {}
	_light = {}
	_hum_day = -1
	opened = (d["opened"] as Dictionary).duplicate()
	cart_bed.clear()
	canoe_bag.clear()
	cart_bed.from_array(d["cart"])
	canoe_bag.from_array(d["canoe"])
	railcar_bed.clear()
	railcar_bed.from_array(d["railcar"])
	supply_week = int(d["supply_week"])
	hide_day = int(d["hide_day"])
	hum_order = (d["hum_order"] as Array).duplicate()
	hum_next = int(d["hum_next"])
	tarn_night = int(d["tarn_night"])
	sap_days = (d["sap_days"] as Dictionary).duplicate()
	boil_day = int(d["boil_day"])
	report_day = int(d["report_day"])
	reported = {}
	for k: Variant in d["reported"]:
		reported[str(k)] = true


## The answers this owner gives to what the game asks (O3c piece c2: each
## owner registers its own; GameSession only asks each to).
func register_conditions(c: Conditions) -> void:
	c.register("region_open", "regions", func(a: String) -> bool: return is_open(a))
	c.register("region_rest_open", "regions", func(a: String) -> bool: return rest_open(a))
	c.register("signal_green", "regions", func(_a: String) -> bool: return signal_green())
	c.register("lick_moose", "regions", func(_a: String) -> bool: return lick_moose())
	c.register("line_clear", "regions", func(_a: String) -> bool: return line_clear())


func register_answers() -> void:
	var c := s().choices
	for verb: String in ["rg_radio", "rg_vehicle"]:
		c.add(verb, "regions", func(q: Dictionary, o: String) -> void:
			if o != "":
				on_choice(q["kind"], o))


# --- what others ask of this owner (O3c piece c4, D1: no one else writes its fields) ---

## A picture for behind the next notice.
func set_scene_pic(art: String) -> void:
	scene_pic = art


## The picture behind the notice has been shown.
func clear_scene_pic() -> void:
	scene_pic = ""
