extends RefCounted
## Mark's music and Art Request 16 (21 November 2026): which piece plays when,
## the music setting, every music file loading, and the new pictures in use.


## A moment as Music.moment gives it, with only what matters said.
func _at(over: Dictionary) -> Dictionary:
	var m := {"title": false, "season": "spring", "night": false, "indoors": false, "festival": false, "place": "nowhere"}
	m.merge(over, true)
	return m


func test_each_moment_has_its_piece(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rows := s.content.rows("music")
	for c: Array in [
		[{"title": true, "season": "", "place": ""}, "title", "the title screen"],
		[{}, "outdoors", "a spring day outdoors"],
		[{"season": "summer", "indoors": true}, "indoors", "indoors"],
		[{"season": "autumn", "night": true}, "night", "an autumn night outdoors"],
		[{"season": "autumn", "night": true, "indoors": true}, "indoors", "an autumn night indoors"],
		[{"season": "winter"}, "winter", "a winter day"],
		[{"season": "winter", "indoors": true}, "indoors", "a warm room in winter"],
		[{"season": "winter", "night": true}, "night", "a winter night"],
		[{"season": "summer", "place": "hollowpine_woods"}, "hollowpine_woods", "a summer day in the Hollowpine Woods"],
		[{"place": "town"}, "town", "Humdrum's streets"],
		[{"place": "lantern_meadows", "night": true}, "night", "night still has its own"],
		[{"place": "town", "indoors": true}, "indoors", "inside a shop"],
		[{"place": "town", "festival": true, "night": true}, "festival", "a festival after dark"],
	]:
		t.equal(Music.pick(rows, _at(c[0])), c[1], c[2])


## #185: the old pieces are out of spring, summer and autumn, at any hour and place.
func test_the_old_pieces_are_only_winters(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rows := s.content.rows("music")
	var places: Array = s.regions.region_ids() + ["town", "nowhere"]
	for season in ["spring", "summer", "autumn", "winter"]:
		for place: String in places:
			for bits in 8:
				var m := _at({"season": season, "place": place, "night": bits & 1 > 0, "indoors": bits & 2 > 0, "festival": bits & 4 > 0})
				var f := str(s.content.row("music", Music.pick(rows, m))["file"])
				t.check(not f.contains("ranger_station_morning") and not f.contains("trail_through_the_pines"), "%s plays no retired piece" % m)
				t.check(season == "winter" or not f.contains("snowbound"), "%s: Snowbound Ridge waits for winter" % m)
	t.check(not str(s.content.row("music", "title")["file"]).contains("ranger_station"), "nor does the title")


func test_the_game_says_its_own_moment(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(Music.moment(s, true)["title"], "the title")
	var m := Music.moment(s, false)
	t.equal(m["season"], "spring", "the season")
	TestCase.put(s, {"map": Place.TOWN})
	t.equal(Music.moment(s, false)["place"], "town", "in town")
	t.check(not Music.moment(s, false)["indoors"], "the street is outdoors")
	var fest := s.content.row("festivals", "lantern_night")
	s.clock.season = int(fest["season"])
	s.clock.day = int(fest["day"])
	s.clock.minute = int(fest["start"])
	t.check(Music.moment(s, false)["festival"], "Lantern Night is on in the street")
	TestCase.put(s, {"map": Place.PARK})
	t.check(not Music.moment(s, false)["festival"], "and not heard from the park")


func test_every_music_file_loads(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("music"):
		var f := str(r["file"])
		t.check(ResourceLoader.exists(f) and load(f) is AudioStream, "%s loads as sound" % f)


func test_the_music_setting_cycles_and_off_is_silent(t: TestCase) -> void:
	var s := TestCase.new_session()
	var m := Music.new()
	m.setup(s.content, s.tuning)
	var start := Settings.music()
	var seen: Array[String] = []
	for i in Settings.MUSIC.size():
		seen.append(Settings.next_music())
	t.equal(Settings.music(), start, "four presses come back round")
	t.check(seen.has("off") and seen.has("low") and seen.has("high"), "off, quiet and loud are all offered")
	while Settings.music() != "off":
		Settings.next_music()
	t.check(m.volume_db() <= -79.0, "off is silent")
	while Settings.music() != start:
		Settings.next_music()
	m.free()


func test_the_new_pictures_are_in_use(t: TestCase) -> void:
	var s := TestCase.new_session()
	for n in ["item_sticks", "item_true_compass", "furniture_trunk", "furniture_bunk_bed", "obj_tree_birch", "obj_tree_pine_alt_3", "ground_grass_plain", "ui_wood_frame", "ui_tab_backpack"]:
		t.check(ResourceLoader.exists("res://art/final/%s.png" % n), "%s is finished art" % n)
	var grass := s.content.row("art_variety", "ground_grass")
	t.equal(str(grass["pictures"][0]), "ground_grass_plain", "the plain grass leads the mix")
	var oak := s.content.row("art_variety", "obj_tree_oak")
	t.check((oak["pictures"] as Array).has("obj_tree_maple") and (oak["pictures"] as Array).has("obj_tree_birch"), "maple and birch grow among the oaks")
