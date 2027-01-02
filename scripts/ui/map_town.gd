class_name MapTown
extends Control
## The plan of Humdrum, on the folded map's paper (docs/Folded Map Spec.md,
## section 7): what M opens in town. Split from map_screen.gd; it keeps
## nothing of its own.

const TOWN_PX := 2.8                   # how large each town tile is drawn
const TOWN_VIEW := Vector2(384, 168)   # where the plan sits on the paper
const TOWN_COLORS := {
	"l": Color8(132, 186, 92), "d": Color8(88, 140, 70), "c": Color8(176, 168, 152),
	"g": Color8(214, 186, 132), "p": Color8(226, 212, 186), "f": Color8(156, 104, 72),
	"b": Color8(150, 105, 70), "s": Color8(126, 196, 214), "w": Color8(70, 136, 192),
}
const TOWN_SHOP := Color8(200, 112, 84)
const TOWN_HOME := Color8(150, 128, 170)
const TOWN_OTHER := Color8(220, 190, 120)

var session: GameSession


func setup(s: GameSession) -> void:
	session = s
	size = TOWN_VIEW
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _origin() -> Vector2:
	return ((TOWN_VIEW - Vector2(session.town.size) * TOWN_PX) / 2.0).round()


## The plan of Humdrum: its grounds, its buildings named, and the ranger.
func _draw() -> void:
	var t := session.town
	var o := _origin()
	for y in t.size.y:
		for x in t.size.x:
			var c: Color = TOWN_COLORS.get(t.ground_at(Vector2i(x, y)), TOWN_COLORS["l"])
			draw_rect(Rect2(o + Vector2(x, y) * TOWN_PX, Vector2(TOWN_PX, TOWN_PX)), c)
	var f := get_theme_default_font()
	var taken: Array[Rect2] = []
	for b: Dictionary in t.buildings:
		var r := Rect2(o + Vector2(float(b["pos"][0]), float(b["pos"][1])) * TOWN_PX, Vector2(float(b["size"][0]), float(b["size"][1])) * TOWN_PX)
		var id := str(b["id"])
		var kind := str(session.content.row("town_places", id).get("kind", "")) if session.content.has("town_places", id) else ""
		var col := TOWN_SHOP if kind == "shop" else (TOWN_HOME if kind == "home" else TOWN_OTHER)
		draw_rect(r, col)
		draw_rect(r, MapPaper.TRAIL.darkened(0.35), false, 1.0)
		taken.append(r.grow(-1.0))
	# The road back to the park, on the east edge.
	var road := session.content.text("map_town_to_park")
	var rw := f.get_string_size(road, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
	var ry := o.y + 33.0 * TOWN_PX + 7.0   # just under Main Street, where it leaves town
	draw_string(f, Vector2(o.x + float(t.size.x) * TOWN_PX - rw - 2.0, ry), road, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, MapPaper.INK)
	taken.append(Rect2(o.x + float(t.size.x) * TOWN_PX - rw - 3.0, ry - 6.0, rw + 2.0, 7.0))
	# The names over all the buildings, clear of them and of each other.
	for b: Dictionary in t.buildings:
		var r := Rect2(o + Vector2(float(b["pos"][0]), float(b["pos"][1])) * TOWN_PX, Vector2(float(b["size"][0]), float(b["size"][1])) * TOWN_PX)
		var name := map_name(str(b["id"]))
		if name == "":
			continue
		var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		var at := Vector2(r.get_center().x - w / 2.0, r.position.y - 2.0).round()
		at.x = clampf(at.x, 1.0, TOWN_VIEW.x - w - 1.0)
		# A name that would run into another goes under the building, then a
		# line further out, above or below.
		for y: float in [r.position.y - 2.0, r.end.y + 7.0, r.position.y - 9.0, r.end.y + 14.0]:
			at.y = roundf(y)
			var box := Rect2(at - Vector2(1, 6), Vector2(w + 2, 7))
			if not taken.any(func(k: Rect2) -> bool: return k.intersects(box)):
				break
		taken.append(Rect2(at - Vector2(1, 6), Vector2(w + 2, 7)))
		draw_string_outline(f, at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, 2, MapPaper.PAPER)
		draw_string(f, at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, MapPaper.INK)
	# The ranger: in a shop, at its door.
	var p := session.place.street_pos()
	if session.place.in_town_room():
		var b := t.building(session.place.town_room())
		if not b.is_empty():
			p = Vector2(float(b["door"][0]) + 0.5, float(b["door"][1]) + 0.5)
	var rp := o + p * TOWN_PX
	draw_circle(rp, 3.5, MapPaper.PAPER)
	draw_circle(rp, 2.5, Color(0.85, 0.1, 0.1))


## A building's short name on the town plan: the text table's map_<id>, or
## its full name.
func map_name(id: String) -> String:
	var c := session.content
	if c.has("text", "map_" + id):
		return c.text("map_" + id)
	if c.has("town_places", id):
		return str(c.row("town_places", id)["name"])
	return ""
