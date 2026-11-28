extends RefCounted
## 0.9.4: the ranger's name, signed after New Game, and the park's three
## named areas with their banners (Improvements Spec, section 1).


func test_the_ranger_signs_in(t: TestCase) -> void:
	t.equal(SignInSheet.tidy("  wren  "), "Wren", "a name is trimmed and starts with a capital")
	t.equal(SignInSheet.tidy("   "), "", "an empty name is no name")
	t.equal(SignInSheet.tidy("abcdefghijklmnopqrstuvwxyz").length(), 16, "up to 16 letters")
	var s := TestCase.new_session()
	s.set_ranger_name("Robin")
	t.equal(s.content.text("chief_dear"), "Dear Ranger Robin,", "the Chief writes to the ranger by name")
	var d := s.to_dict()
	var s2 := TestCase.new_session()
	s2.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.equal(s2.ranger_name, "Robin", "the name is saved")
	var s3 := TestCase.new_session()
	d.erase("ranger_name")
	s3.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.equal(s3.content.text("chief_dear"), "Dear Ranger,", "a save from before has no name, and reads as before")


func test_the_three_areas(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.leave_town()
	t.equal(s.areas.area_at(s.door_front("ranger_station")), "lantern_meadows", "the station is in Lantern Meadows")
	t.equal(s.areas.area_at(s.world.landmark_pos("static_tower")), "hollowpine_woods", "Static Tower is in the Hollowpine Woods")
	t.equal(s.areas.area_at(s.world.landmark_pos("skull_lake")), "skull_lake_country", "Skull Lake is in Skull Lake Country")
	t.equal(s.areas.name_of("hollowpine_woods"), "The Hollowpine Woods", "each has its name")


func test_a_banner_when_walking_in(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.leave_town()
	s.outdoor_pos = s.door_front("ranger_station")
	t.equal(s.areas.update(), "", "no banner for where you start")
	s.outdoor_pos = s.world.landmark_pos("static_tower")
	t.equal(s.areas.update(), "hollowpine_woods", "walking into the woods shows its banner")
	t.equal(s.areas.update(), "", "once")
	s.outdoor_pos = s.door_front("ranger_station")
	t.equal(s.areas.update(), "lantern_meadows", "and back into the meadows")
	s.outdoor_pos = s.world.landmark_pos("static_tower")
	t.equal(s.areas.update(), "", "not again within the hour")
