extends RefCounted
## F9's report: the game's state it sends, and the copy it keeps.


func test_state_says_when_and_where(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.debug.set_time(15 * 60)
	var st := ReportBox.state_of(s, "9.9.9")
	t.equal(st["version"], "9.9.9", "version")
	t.check(str(st["when"]).begins_with("Day %d " % s.clock.day), "the day: %s" % st["when"])
	t.check(str(st["when"]).ends_with("3:00 pm"), "the time")
	t.check(str(st["weather"]) != "", "the weather")
	t.check(str(st["where"]) != "", "where: %s" % st["where"])
	t.equal(st["tile"], "%d, %d" % [floori(s.place.park_pos().x), floori(s.place.park_pos().y)], "the tile")
	t.check(st["jobs"] is Array, "the jobs")
	var save: Dictionary = st["save"]
	for k: String in SaveSystem.REQUIRED_KEYS:
		t.check(save.has(k), "the save has " + k)
	t.check(JSON.stringify(st) != "", "it goes as JSON")


func test_local_copy(t: TestCase) -> void:
	var s := TestCase.new_session()
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var dir := ReportBox._save_local("a test", "notes", ReportBox.state_of(s, "0"), img.save_png_to_buffer())
	t.check(FileAccess.file_exists(dir.path_join("shot.png")), "picture kept")
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("report.json")))
	t.check(d is Dictionary and (d as Dictionary)["title"] == "a test", "report kept")
	for f: String in ["shot.png", "report.json"]:
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func test_address(t: TestCase) -> void:
	if not FileAccess.file_exists(ReportBox.ADDRESS_FILE):
		t.equal(ReportBox.address(), ReportBox.DEFAULT_TRACKER, "the default address")
	t.check(not ReportBox.address().ends_with("/"), "no trailing slash")
