class_name GateCamp
extends RefCounted
## Gate Campground spec (docs/Gate Campground Spec.md): the campground in the
## north-west corner of the entrance clearing.
##
## - The pad is a plain campground pad (the standard kit: $800 and 9 hammer
##   actions) with a layout of its own in data/content/pads.json: six tent
##   spots, the fire ring with three log benches, a pump, a woodpile, a
##   notice board, lanterns and room for a little free library. A spur of
##   trail joins it to the station trail from the start.
## - Campers arrive 15:00-18:00, pitch at a tent spot, spend the evening
##   round the fire, and leave 07:00-10:00 (1 in 4 stay a second night).
##   Park handles them; this keeps the camp's own things.
## - Quiet hours 22:00-07:00: the fire goes out, campers are in their tents,
##   and the tent lights and lanterns go out one by one.
## - The woodpile (20) burns 1 a party a night, 4 at most; empty, campers
##   are a little less happy, never below content. Busy weekends leave ash.
## - Sitting at the fire is a pastime (sit_gate_fire) with lines from
##   campfire_lines: a story about 1 evening in 3, a tune now and then, and
##   the summer sing-along about once a week.
## Numbers are in tuning "gate_camp".

const PAD := "gate_campground"
const BATH := "gate_camp_bathroom"

var _s: WeakRef
var wood: int = 20
var ash: bool = false
var ash_load: int = 0               # parties camped on this weekend's nights
var sing_day: int = -1              # the day of a sing-along evening
var sing_week: int = -1             # the week of the last sing-along
var lit_day: int = -1               # the ranger lit the fire on this day...
var lit_until: int = 0              # ...and it burns until this minute
var heard: Dictionary = {}          # campfire line id -> day heard
var first_night: int = -1           # the day of the camp's first night
var reported: bool = false          # the Chief has mentioned it
var _rng := RandomNumberGenerator.new()


func _init(session: GameSession) -> void:
	_s = weakref(session)


func s() -> GameSession:
	return _s.get_ref()


func t(key: String) -> float:
	return s().tuning.num("gate_camp." + key)


func new_game() -> void:
	wood = int(t("wood_start"))
	ash = false
	ash_load = 0
	sing_day = -1
	sing_week = -1
	lit_day = -1
	lit_until = 0
	heard = {}
	first_night = -1
	reported = false


func to_dict() -> Dictionary:
	return {"wood": wood, "ash": ash, "ash_load": ash_load, "sing_day": sing_day, "sing_week": sing_week, "lit_day": lit_day,
		"lit_until": lit_until, "heard": heard, "first_night": first_night, "reported": reported}


func from_dict(d: Dictionary) -> void:
	new_game()
	wood = int(d["wood"])
	ash = bool(d["ash"])
	ash_load = int(d["ash_load"])
	sing_day = int(d["sing_day"])
	sing_week = int(d["sing_week"])
	lit_day = int(d["lit_day"])
	lit_until = int(d["lit_until"])
	for k: String in d["heard"]:
		heard[k] = int(d["heard"][k])
	first_night = int(d["first_night"])
	reported = bool(d["reported"])


# --- the place ---------------------------------------------------------------------------

func has_pad() -> bool:
	return s().content.has("pads", PAD)


func row() -> Dictionary:
	return s().content.row("pads", PAD)


func built() -> bool:
	return has_pad() and s().park.built(PAD)


## A point of the layout (tiles inside the pad) in world tiles.
func at(local: Variant) -> Vector2:
	var r := row()
	return Vector2(float(r["pos"][0]), float(r["pos"][1])) + Vector2(float(local[0]), float(local[1]))


func layout(key: String) -> Variant:
	return (row()["camp"] as Dictionary)[key]


func fire_pos() -> Vector2:
	return at(layout("fire"))


func tent_pos(i: int) -> Vector2:
	return at((layout("tents") as Array)[i])


## Where a layout piece is in world tiles (for the views and reach checks):
## its bottom middle, a little up so the ranger reaches it from below.
func piece_pos(key: String) -> Vector2:
	return at(layout(key)) + Vector2(0, -0.3)


## The spur of trail and the clear corner: the pad's tiles and the spur
## lose their bushes and stones, and the spur is trail. Done for a new game
## and every load: a save keeps only the ranger's own changes to the land.
func apply_ground() -> void:
	if not has_pad():
		return
	var g := s()
	var r := row()
	var rc := Rect2i(Vector2i(int(r["pos"][0]), int(r["pos"][1])), Vector2i(int(r["size"][0]), int(r["size"][1])))
	var tiles: Array[Vector2i] = []
	for y in range(rc.position.y, rc.end.y):
		for x in range(rc.position.x, rc.end.x):
			tiles.append(Vector2i(x, y))
	var a := Vector2i(int(r["spur"][0][0]), int(r["spur"][0][1]))
	var b := Vector2i(int(r["spur"][1][0]), int(r["spur"][1][1]))
	var spur: Array[Vector2i] = []
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			spur.append(Vector2i(x, y))
	# The park's own work, redone on every load: kept out of the ranger's
	# cleared list, so a new game still starts with untouched land.
	for tt: Vector2i in tiles + spur:
		var o := g.world.object_at(tt)
		if o == "":
			continue
		var size: Array = g.world.object_type(o).get("size", [1, 1])
		for dy in int(size[1]):
			for dx in int(size[0]):
				g.world.set_cleared(tt + Vector2i(dx, dy), true)
		g.land_changed_at(tt)
	for tt: Vector2i in spur:
		if g.world.ground_at(tt) != "trail":
			g.world.set_ground(tt, "trail")
			g.land_changed_at(tt)


# --- campers --------------------------------------------------------------------------------

## The parties camped here now (pitched, at the camp or out for the day).
func parties() -> Array:
	return s().park.visitors.parties.filter(func(p: Dictionary) -> bool: return str(p["home"]) == PAD and p["state"] != "done")


## The parties at the camp itself, done with the day's walking.
func at_camp() -> Array:
	return parties().filter(func(p: Dictionary) -> bool: return p["state"] == "camp")


## Whether a party is by its own tent: at camp, pitching, or not off yet
## (tracker #222: they stood in a heap on the path until it was time to go).
func by_tent(p: Dictionary) -> bool:
	return str(p["home"]) == PAD and (p["state"] == "camp" or s().park.visitors.doing(p) in ["pitch", "wake"])


## In their tent: in quiet hours, and in the morning until they get ready to go.
func asleep(p: Dictionary) -> bool:
	if s().park.visitors.doing(p) == "wake":
		return float(p["wait"]) > t("up_minutes")
	return p["state"] == "camp" and quiet()


## Where person i of a party stands by their tent, in rows.
func tent_spot(p: Dictionary, i: int) -> Vector2:
	var across := int(t("tent_row"))
	var gap: Array = s().tuning.value("gate_camp.tent_gap")
	return tent_pos(int(p.get("tent", 0))) + Vector2(-0.6 + float(gap[0]) * (i % across), 0.5 + float(gap[1]) * (i / across))


## Tents up: parties that have pitched.
func tents_up() -> Array:
	return parties().filter(func(p: Dictionary) -> bool: return p.has("tent"))


## Whether another party can come: six tent spots, counting those on
## their way today.
func has_room(extra: int = 0) -> bool:
	var n := parties().size() + extra
	for a: Dictionary in s().park.visitors.schedule:
		if str(a.get("home", "")) == PAD:
			n += 1
	return n < int(row().get("tents", 6))


## The first free tent spot, mixed so no two neighbours match where it can.
func free_tent() -> int:
	var used := {}
	for p: Dictionary in parties():
		if p.has("tent"):
			used[int(p["tent"])] = true
	for i: int in [0, 2, 4, 1, 3, 5]:
		if not used.has(i) and i < (layout("tents") as Array).size():
			return i
	return -1


## Pitching: the party takes a tent spot.
func pitch(p: Dictionary) -> void:
	if not p.has("tent"):
		var i := free_tent()
		if i >= 0:
			p["tent"] = i


func minute() -> int:
	return s().clock.minute


func quiet(m: int = -1) -> bool:
	if m < 0:
		m = minute()
	return m >= int(t("quiet_from")) or m < int(t("quiet_until"))


func evening(m: int = -1) -> bool:
	if m < 0:
		m = minute()
	return m >= int(t("evening_from")) and not quiet(m)


## The fire burns on any evening campers are at camp, until quiet hours, or
## when the ranger lit it (never in quiet hours).
func fire_lit() -> bool:
	if not built() or quiet() or ash:
		return false
	if lit_day == s().clock.absolute_day() and minute() < lit_until:
		return true
	return evening() and not at_camp().is_empty()


func near(key: String, p: Vector2, reach: float = -1.0) -> bool:
	if reach < 0.0:
		reach = t("piece_reach_tiles")
	return built() and p.distance_to(piece_pos(key)) <= reach


func near_lit_fire(p: Vector2, r: float) -> bool:
	return fire_lit() and p.distance_to(fire_pos()) <= r


## Somewhere to sit at the fire: the fire lit, campers there, the evening.
func can_sit(p: Vector2) -> bool:
	return fire_lit() and evening() and not at_camp().is_empty() and p.distance_to(fire_pos()) <= t("sit_reach_tiles")


func singing_tonight() -> bool:
	return sing_day == s().clock.absolute_day()


# --- the ranger's hands -------------------------------------------------------------------

## X near the camp. True when it was about the camp.
func interact() -> bool:
	var g := s()
	var p := g.place.park_pos()
	if not has_pad():
		return false
	if not built():
		# The old fire ring in the corner, before the kit.
		if g.park.pad_state(PAD) == "" and p.distance_to(piece_pos("before")) <= t("piece_reach_tiles"):
			g.tell(g.content.text("gc_before"))
			return true
		return false
	if near("woodpile", p):
		stock()
		return true
	if near("board", p):
		g.show_note(board_text())
		return true
	if near("pump", p):
		g.tell(g.content.text("msg_gc_pump"))
		return true
	if p.distance_to(fire_pos()) <= t("piece_reach_tiles") + 0.4 or _near_bench(p):
		fire_menu()
		return true
	return false


func _near_bench(p: Vector2) -> bool:
	for b: Variant in layout("benches"):
		if p.distance_to(at(b) + Vector2(0, -0.3)) <= t("piece_reach_tiles"):
			return true
	return false


## What X does here, for the hover hint. "" when nothing.
func hint(p: Vector2) -> String:
	var c := s().content
	if not has_pad():
		return ""
	if not built():
		if s().park.pad_state(PAD) == "" and p.distance_to(piece_pos("before")) <= t("piece_reach_tiles"):
			return c.text("hint_x_gate_before")
		return ""
	if near("woodpile", p):
		return c.text("hint_x_gate_woodpile")
	if near("board", p):
		return c.text("hint_x_gate_board")
	if near("pump", p):
		return c.text("hint_x_gate_pump")
	if p.distance_to(fire_pos()) <= t("piece_reach_tiles") + 0.4 or _near_bench(p):
		return c.text("hint_x_gate_fire")
	return ""


## Stacks the backpack's firewood on the pile.
func stock() -> int:
	var g := s()
	var most := int(t("wood_most"))
	if wood >= most:
		g.tell(g.content.text("msg_gc_pile_full"))
		return 0
	var n := mini(g.backpack.count("firewood"), most - wood)
	if n <= 0:
		g.tell(g.content.text("msg_gc_need_firewood", {"have": wood, "most": most}))
		return 0
	g.backpack.remove("firewood", n)
	wood += n
	g.tell(g.content.text("msg_gc_stocked", {"n": n, "have": wood, "most": most}))
	g.jobs.event("stock_woodpile", {"n": n})
	g.park.mark_changed()
	return n


func fire_menu() -> void:
	var g := s()
	var c := g.content
	var opts := []
	if can_sit(g.place.park_pos()) or (fire_lit() and evening() and not at_camp().is_empty()):
		opts.append({"id": "sit", "label": c.text("gc_sit")})
	if fire_lit():
		opts.append({"id": "cook", "label": c.text("gc_cook")})
	elif ash:
		opts.append({"id": "ash", "label": c.text("gc_ash")})
	else:
		opts.append({"id": "light", "label": c.text("gc_light"), "enabled": not quiet() and wood > 0})
	opts.append({"id": "", "label": c.text("gc_leave")})
	g.ask_choice("gate_fire", c.text("gc_fire_title"), opts)


func answer(option_id: String) -> void:
	var g := s()
	match option_id:
		"sit":
			g.home_life.request_pastime_id("sit_gate_fire")
		"cook":
			if fire_lit():
				g.open_cooking()
		"ash":
			clear_ash()
		"light":
			light()


func light() -> bool:
	var g := s()
	if quiet():
		g.tell(g.content.text("msg_gc_quiet"))
		return false
	if ash:
		g.tell(g.content.text("msg_gc_ash_first"))
		return false
	if wood <= 0:
		g.tell(g.content.text("msg_gc_no_wood"))
		return false
	wood -= 1
	lit_day = g.clock.absolute_day()
	lit_until = mini(minute() + int(t("fire_light_minutes")), int(t("quiet_from")))
	g.tell(g.content.text("msg_gc_lit" if not at_camp().is_empty() else "msg_gc_lit_alone"))
	g.park.mark_changed()
	return true


func clear_ash() -> void:
	var g := s()
	ash = false
	ash_load = 0
	g.home_life.work_minutes(20)
	g.tell(g.content.text("msg_gc_ash_cleared"))
	g.jobs.event("clear_ash", {})
	g.park.mark_changed()


func wood_word() -> String:
	var c := s().content
	var most := int(t("wood_most"))
	if wood <= 0:
		return c.text("gc_wood_empty")
	if wood <= int(t("wood_low")):
		return c.text("gc_wood_low")
	if wood >= most - 2:
		return c.text("gc_wood_full")
	return c.text("gc_wood_some")


func board_text() -> String:
	var g := s()
	var c := g.content
	var fc := g.weather.forecast(g.clock.absolute_day())
	var news := c.text("gc_news_none")
	if int(g.park.week.get("visitors", 0)) > 0:
		news = c.text("gc_news_visitors", {"n": int(g.park.week["visitors"])})
	return c.text("gc_board", {"forecast": c.text(g.weather.row(fc["tomorrow"])["name"]).to_lower(), "wood": wood_word(),
		"tents": tents_up().size(), "news": news})


# --- evenings ------------------------------------------------------------------------------

## Every ten park minutes (from Park): the sing-along is settled as the
## evening starts.
func ten_minutes(m: int) -> void:
	if not built():
		return
	var g := s()
	var day := g.clock.absolute_day()
	if m >= int(t("evening_from")) and m < int(t("evening_from")) + 10 and sing_day != day:
		var week := int(day / 7)
		_rng.seed = hash([g.seed_value, day, "gate_sing"])
		if g.clock.season_name() == "summer" and sing_week != week and not at_camp().is_empty() \
				and (_rng.randf() < t("sing_chance") or g.park.week_day(day) == g.tuning.integer("money.week_days") - 1):
			sing_day = day
			sing_week = week
			g.park.add_event({"type": "singalong", "place": "gate"})
			g.park.office.add_note(g.content.text("msg_gc_sing_tonight"))


## Tonight's kind of evening at the fire: "sing", "story", "tune" or "chat"
## (the same all evening, from the day).
func evening_kind() -> String:
	var g := s()
	var day := g.clock.absolute_day()
	if sing_day == day:
		return "sing"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g.seed_value, day, "gate_evening"])
	var r := rng.randf()
	if r < t("story_share"):
		return "story"
	if r < t("story_share") + t("tune_share"):
		return "tune"
	return "chat"


## A line for a drift while sitting at the fire: the evening's own kind
## first (a story at most once an evening), then chat.
func fire_line() -> String:
	var g := s()
	if quiet():
		return ""
	var day := g.clock.absolute_day()
	var kind := evening_kind()
	var told := false
	for id: String in heard:
		if int(heard[id]) == day and not id.begins_with("cf_chat"):
			told = true
	var want := kind if not (told and kind in ["story", "tune"]) else "chat"
	var pick := _pick_line(want, day)
	if pick == "" and want != "chat":
		pick = _pick_line("chat", day)
	if pick == "":
		return ""
	heard[pick] = day
	return str(g.content.row("campfire_lines", pick)["text"])


## A story from the campers at one of the other campgrounds, or a bit of chat
## once the stories have all been told today ("" when there's nothing new).
func camper_story() -> String:
	var day := s().clock.absolute_day()
	for kind: String in ["story", "chat"]:
		var id := _pick_line(kind, day)
		if id != "":
			heard[id] = day
			return str(s().content.row("campfire_lines", id)["text"])
	return ""


func _pick_line(kind: String, day: int) -> String:
	var rows: Array = s().content.rows("campfire_lines").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == kind)
	if rows.is_empty():
		return ""
	# The least lately heard, so stories come round in turn.
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(heard.get(str(a["id"]), -9999)) < int(heard.get(str(b["id"]), -9999)))
	var oldest := int(heard.get(str(rows[0]["id"]), -9999))
	var fresh := rows.filter(func(r: Dictionary) -> bool: return int(heard.get(str(r["id"]), -9999)) == oldest)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s().seed_value, day, kind, heard.size()])
	var r: Dictionary = fresh[rng.randi() % fresh.size()]
	if int(heard.get(str(r["id"]), -9999)) == day:
		return ""
	return str(r["id"])


# --- the night -----------------------------------------------------------------------------

## From Park's night, before the parties' nights are counted down: the
## woodpile burns, an empty pile costs a little mood (never below content),
## the sing-along lifts it, and busy weekends leave ash.
func night(day: int, staying: Array) -> void:
	if not built() or staying.is_empty():
		return
	var g := s()
	var n := staying.size()
	var burn := mini(n * int(t("wood_per_party")), int(t("wood_busy_night")))
	var short := wood < burn
	wood = maxi(0, wood - burn)
	for p: Dictionary in staying:
		var m := int(p["mood"])
		if short:
			m = maxi(m + int(t("empty_mood")), mini(m, 0))
		if sing_day == day:
			m += int(t("sing_mood"))
		p["mood"] = m
	if first_night < 0:
		first_night = day
	# Friday and Saturday nights: a busy weekend leaves the ring full of ash.
	var wd := g.park.week_day(day)
	var days := g.tuning.integer("money.week_days")
	if wd == days - 2 or wd == days - 1:
		ash_load += n
		if ash_load >= int(t("ash_weekend_parties")):
			ash = true
	elif wd == days:
		ash_load = 0


## The Chief's weekly report: the first week with a night here says so.
func report_line() -> String:
	if reported or first_night < 0:
		return ""
	reported = true
	return s().content.text("gc_report_first")


# --- for the views ------------------------------------------------------------------------

## Whether a tent's light is on: in the evening before quiet hours, and for
## a little while after, going out one tent at a time.
func tent_lit(p: Dictionary) -> bool:
	var m := minute()
	if m < int(t("evening_from")) - 60 and m >= int(t("quiet_until")):
		return false
	if not quiet(m):
		return p["state"] == "camp"
	if m < int(t("quiet_until")):
		return false
	return p["state"] == "camp" and m < int(t("quiet_from")) + (int(p.get("tent", 0)) + 1) * int(t("lights_out_step"))


func lantern_lit(i: int) -> bool:
	var m := minute()
	if not Daylight.is_night(s().tuning, s().clock.season_name(), m):
		return false
	if not quiet(m):
		return true
	return m >= int(t("quiet_from")) and m < int(t("quiet_from")) + (7 + i) * int(t("lights_out_step"))


## Light sources at night: [Vector2 tile, radius in tiles, strength].
func glows() -> Array:
	var out := []
	if not built():
		return out
	if fire_lit():
		out.append([fire_pos() + Vector2(0, -0.4), t("glow_fire_tiles"), 1.0])
	for p: Dictionary in tents_up():
		if tent_lit(p):
			out.append([tent_pos(int(p["tent"])) + Vector2(0, -0.6), t("glow_tent_tiles"), 0.7])
	var ls: Array = layout("lanterns")
	for i in ls.size():
		if lantern_lit(i):
			out.append([at(ls[i]) + Vector2(0, -1.4), t("glow_lantern_tiles"), 0.8])
	return out


## The woodpile's picture: four fill levels.
func woodpile_art() -> String:
	var most := maxi(1, int(t("wood_most")))
	var lvl := 0
	if wood > 0:
		lvl = clampi(ceili(float(wood) * 3.0 / most), 1, 3)
	return "obj_camp_woodpile_%d" % lvl
