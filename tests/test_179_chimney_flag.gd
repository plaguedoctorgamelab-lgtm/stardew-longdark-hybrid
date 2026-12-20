extends RefCounted
## Tracker #179 (Mark's play test, 0.11.7): the Old Cabin chimney job's flag
## was hidden behind the cabin. Its spot stood on the roof's tiles, which the
## cabin's picture is drawn over. No outdoor job spot may stand where a
## building's picture covers it.


## The tiles a building's picture covers, placed as the world view places it
## (on the bottom middle of its footprint; the station by its door).
static func _picture_rect(s: GameSession, st: Dictionary) -> Rect2:
	var row := s.content.row("structures", st["id"])
	var art := s.home.station_sprite() if st["id"] == Home.STATION else str(row["sprite"])
	var tex := Art.texture(art)
	if tex == null:
		return Rect2()
	var fx := float(st["pos"][0])
	var fy := float(st["pos"][1])
	var fw := float(st["size"][0])
	var fh := float(st["size"][1])
	var w := tex.get_width() / 16.0
	var h := tex.get_height() / 16.0
	var left := fx + fw / 2.0 - w / 2.0
	if st["id"] == Home.STATION:
		var door_px := float(int(st["door"][0]) - int(st["pos"][0])) * 16.0 + 8.0
		left = fx + (door_px - float(row.get("art_door_px", door_px))) / 16.0
	return Rect2(left, fy + fh - h, w, h)


func test_no_job_flag_is_hidden_behind_a_building(t: TestCase) -> void:
	var s := TestCase.new_session()
	var hidden: Array[String] = []
	for table: String in ["job_spots", "spoiler_job_spots"]:
		for sp: Dictionary in s.content.rows(table):
			if str(sp.get("where", "")) != "outdoor":
				continue
			var mid := Vector2(float(sp["pos"][0]), float(sp["pos"][1])) + Vector2(0.5, 0.5)
			for st: Dictionary in s.world.meta["structures"]:
				if _picture_rect(s, st).has_point(mid):
					hidden.append("%s behind %s" % [sp["id"], st["id"]])
	t.equal(hidden, [], "every outdoor job flag can be seen")
