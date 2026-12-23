extends RefCounted
## 0.9.4: the ranger's name, signed after New Game, and the park's three
## named regions with their banners (Improvements Spec, section 1).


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
	d["session"]["ranger_name"] = ""
	s3.from_dict(JSON.parse_string(JSON.stringify(d)))
	t.equal(s3.content.text("chief_dear"), "Dear Ranger,", "a ranger who gave no name is just Ranger")


func test_the_three_areas(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	t.equal(s.region_banner.region_at(s.door_front("ranger_station")), "lantern_meadows", "the station is in Lantern Meadows")
	# Region Development Spec (0.10.48): six regions; Static Tower and Kettle Pond moved into Lantern Meadows.
	t.equal(s.region_banner.region_at(s.world.landmark_pos("static_tower")), "lantern_meadows", "Static Tower is in Lantern Meadows now")
	t.equal(s.region_banner.region_at(s.world.landmark_pos("kettle_pond")), "lantern_meadows", "and Kettle Pond")
	t.equal(s.region_banner.region_at(Vector2(150, 1000)), "hollowpine_woods", "the woods west of the burn are the Hollowpine Woods")
	t.equal(s.region_banner.region_at(s.world.landmark_pos("skull_lake")), "skull_lake_north", "Skull Lake is in Skull Lake North")
	t.equal(s.region_banner.names().size(), 6, "six regions")
	t.equal(s.region_banner.name_of("hollowpine_woods"), "The Hollowpine Woods", "each has its name")


func test_a_banner_when_walking_in(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.visit.leave_town()
	TestCase.put(s, s.door_front("ranger_station"))
	t.equal(s.region_banner.update(), "", "no banner for where you start")
	TestCase.put(s, Vector2(150, 1000))
	t.equal(s.region_banner.update(), "hollowpine_woods", "walking into the woods shows its banner")
	t.equal(s.region_banner.update(), "", "once")
	TestCase.put(s, s.door_front("ranger_station"))
	t.equal(s.region_banner.update(), "lantern_meadows", "and back into the meadows")
	TestCase.put(s, Vector2(150, 1000))
	t.equal(s.region_banner.update(), "", "not again within the hour")
