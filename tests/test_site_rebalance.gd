extends RefCounted
## Mark's site rebalance (27 Dec 2026): four of Skull Lake North's optional
## places stand in Skull Lake South, and in River and Swamp.

const MOVED := {"jawbone_campground": "skull_lake_south", "raccoon_camp": "skull_lake_south",
	"wisp_fen": "river_and_swamp", "sprite_market": "river_and_swamp"}
const CREATURE := {"raccoon_camp": "cj_raccoons", "wisp_fen": "cj_wisps", "sprite_market": "cj_sprites"}


func _count(s: GameSession, region: String) -> int:
	return s.content.rows("sites").filter(func(r: Dictionary) -> bool: return s.regions.region_at(s.world.landmark_pos(str(r["landmark"]))) == region).size()


func test_the_four_stand_in_their_new_regions(t: TestCase) -> void:
	var s := TestCase.new_session()
	for id: String in MOVED:
		var at := s.world.landmark_pos(id)
		t.equal(s.regions.region_at(at), MOVED[id], "%s's region" % id)
		t.check(at.distance_to(s.far.spot(id)) < 0.1, "%s: the map, the land and its pictures agree" % id)
		t.check(str(s.content.row("jobs", "open_" + id)["appears"]).begins_with("region_open:%s and " % MOVED[id]), "%s's job waits for its region" % id)
	t.equal(_count(s, "skull_lake_north"), 13, "Skull Lake North, with two cut (Mark, 29 Dec)")
	t.check(_count(s, "skull_lake_south") in range(2, 9), "Skull Lake South: the two, and up to six of its own")
	t.check(_count(s, "river_and_swamp") in range(2, 9), "River and Swamp: the two, and up to six of its own")
	var strange := MOVED.keys().filter(func(id: String) -> bool: return MOVED[id] == "skull_lake_south" and bool(s.content.row("sites", id)["magic"]))
	t.equal(strange.size(), 1, "one strange place in Skull Lake South")


## Nothing you can do in Skull Lake North points at a place you can't reach.
func test_nothing_points_into_a_shut_region(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("jobs"):
		if str(r["appears"]).contains("region_open:skull_lake_north"):
			for w: Dictionary in r["rewards"]:
				t.check(str(w["kind"]) != "rumor" or not MOVED.has(str(w["landmark"])), "%s hints at %s" % [r["id"], w.get("landmark", "")])


func _older(open: Array, found: Array) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/v7.json"))
	d["sites"] = {"open": open, "found": open + found}
	d["session"]["rumors"].append_array(open + found)
	d["map"]["landmarks"].append_array(open + found)
	var like: Dictionary = d["jobs"]["jobs"][0]
	for id: String in open + found:
		for k: String in ["open_" + id, CREATURE.get(id, "")]:
			if k != "":
				var j := like.duplicate(true)
				j["key"] = k
				j["finished"] = open.has(id)
				d["jobs"]["jobs"].append(j)
	return d


func _keys(d: Dictionary) -> Array:
	return d["jobs"]["jobs"].map(func(j: Dictionary) -> String: return str(j["key"]))


func test_an_older_game_keeps_what_it_opened(t: TestCase) -> void:
	var d := _older(["wisp_fen", "jawbone_campground"], ["raccoon_camp", "sprite_market"])
	d["jobs"]["pinned"] = "open_raccoon_camp"
	t.check(SaveSystem.upgrade(d, 8), "it comes up to version 8")
	for id: String in ["wisp_fen", "jawbone_campground"]:
		t.check(d["sites"]["open"].has(id) and d["sites"]["found"].has(id) and d["map"]["landmarks"].has(id), "%s is still open" % id)
		t.check(_keys(d).has("open_" + id), "%s's finished job is kept" % id)
	for id: String in ["raccoon_camp", "sprite_market"]:
		t.check(not d["sites"]["found"].has(id) and not d["map"]["landmarks"].has(id) and not d["session"]["rumors"].has(id), "%s is to be found again" % id)
		t.check(not _keys(d).has("open_" + id) and not _keys(d).has(CREATURE[id]), "%s leaves no job that can't be done" % id)
	var s := TestCase.new_session()
	SaveSystem.upgrade(d)
	s.from_dict(SaveSystem.whole(d))
	t.equal(s.jobs.pinned, "", "and no pin on one")
	t.check(s.sites.sites_open.has("wisp_fen") and not s.jobs.known.has("cj_raccoons"), "it loads so")


func test_birch_point_shows_the_teeth(t: TestCase) -> void:
	var d := _older([], [])
	var j: Dictionary = d["jobs"]["jobs"][0].duplicate(true)
	j["key"] = "open_birch_point"
	j["finished"] = true
	d["jobs"]["jobs"].append(j)
	SaveSystem.upgrade(d, 8)
	t.check(d["session"]["rumors"].has("teeth"), "a game that opened Birch Point hears of them")
