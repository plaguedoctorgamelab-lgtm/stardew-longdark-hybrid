extends RefCounted
## One game, not two (M2 piece 6, docs/One Game Spec.md), part 6a: the town has
## the park's grass, its trees turn with the season, its sign shows on walking
## in, and a pet that is along comes too.


func _session() -> GameSession:
	var s := TestCase.new_session()
	s.debug.force_weather("clear")
	s.debug.set_time(10 * 60)
	s.town_open = true
	return s


func _town_view(s: GameSession) -> TownView:
	var v := TownView.new()
	v.setup(s)
	return v


## The lawn's lime, as tools/town_green.py finds it.
func _lime(c: Color) -> bool:
	return c.a > 0.0 and c.g8 >= 140 and c.b8 <= 36 and float(c.r8) / c.g8 >= 0.7 and float(c.r8) / c.g8 <= 0.9


func test_no_town_picture_has_the_lime_grass(t: TestCase) -> void:
	var seen := 0
	var bad: Array[String] = []
	for f: String in ResourceLoader.list_directory("res://art/final"):
		if not f.begins_with("town_") or not f.ends_with(".png"):
			continue
		seen += 1
		var img := (load("res://art/final/" + f) as Texture2D).get_image()
		img.convert(Image.FORMAT_RGBA8)
		var lime := 0
		for y in img.get_height():
			for x in img.get_width():
				if _lime(img.get_pixel(x, y)):
					lime += 1
		if lime > 0:
			bad.append("%s (%d)" % [f, lime])
	t.check(seen > 100, "the town's pictures were looked at (%d)" % seen)
	t.equal(bad, [] as Array[String], "no lime left")


func test_the_lawn_is_the_parks_own_grass(t: TestCase) -> void:
	var s := _session()
	var lawn: Dictionary = s.tuning.value("town_look.ground.l")
	var park: Dictionary = s.content.row("art_variety", "ground_grass")
	t.equal(lawn["pictures"], park["pictures"], "the same pictures as the park's grass")
	t.equal(lawn["weights"], park["weights"], "as often")


func test_the_towns_maples_turn_with_the_season(t: TestCase) -> void:
	var s := _session()
	var v := _town_view(s)
	t.check(v._leafy.size() >= 4, "the maples are among them (%d)" % v._leafy.size())
	for i in 4:
		s.clock.season = i
		v._update_lights(false)
		var green: bool = (s.tuning.value("look.green_seasons") as Array).has(s.clock.season_name())
		for l: Array in v._leafy:
			t.check((l[0] as Sprite2D).texture == (l[2] if green else l[1]), "%s in %s" % [(l[0] as Sprite2D).position, s.clock.season_name()])
	v.free()


func test_the_towns_sign_shows_on_walking_in(t: TestCase) -> void:
	var s := _session()
	var signs: Array[String] = []
	s.region_entered.connect(func(r: String) -> void: signs.append(r))
	s.region_banner.update()
	s.visit.enter_town()
	var a := s.region_banner.update()
	t.equal(a, RegionBanner.TOWN, "the town's sign")
	t.check(s.content.has("text", "region_" + a) and s.content.has("text", "region_sub_" + a), "with its words")
	t.equal(s.region_banner.update(), "", "once")
	s.visit.leave_town()
	t.equal(s.region_banner.update(), "", "back in the same region: no sign")
	s.visit.enter_town()
	t.equal(s.region_banner.update(), "", "not again within the hour")
	s.visit.leave_town()
	s.region_banner.update()
	s.debug.set_time(12 * 60)
	s.visit.enter_town()
	t.equal(s.region_banner.update(), RegionBanner.TOWN, "later it does")
	t.check(s.regions.region_ids().has(s.region_banner.current), "the park's region is still the park's")


func test_a_loaded_game_in_town_starts_without_the_sign(t: TestCase) -> void:
	var s := _session()
	s.region_banner.update()
	s.visit.enter_town()
	var s2 := _session()
	s2.from_dict(s.to_dict())
	t.check(s2.place.in_town(), "loaded in town")
	t.equal(s2.region_banner.update(), "", "no sign on loading")


func test_a_pet_along_comes_to_town(t: TestCase) -> void:
	var s := _session()
	s.pet.choose("dog")
	TestCase.put(s, s.pet.pos)
	s.pet.touch()
	s.pet.touch()
	t.check(s.pet.along, "along")
	s.pet.update(0.1)
	s.visit.enter_town()
	s.pet.update(0.1)
	var near := s.tuning.num("pet.follow_tiles") + 0.5
	t.check(s.pet.in_town(), "in town")
	t.check(s.pet.pos.distance_to(s.place.street_pos()) <= near, "beside the ranger in the street")
	for i in 40:
		s.move(Vector2.LEFT, 0.1)
		s.pet.update(0.1)
	t.check(s.pet.pos.distance_to(s.place.street_pos()) <= near, "and it follows")
	s.visit.enter_town_room("grocery")
	var waits := s.pet.pos
	for i in 40:
		s.pet.update(0.1)   # it comes up to the door
	t.check(s.pet.in_town() and s.pet.pos.distance_to(s.place.street_pos()) <= near, "at the shop's door")
	s.visit.leave_town_room()
	s.pet.update(0.1)
	t.check(s.pet.pos.distance_to(s.place.street_pos()) <= near and waits != Vector2.INF, "there when the ranger comes out")
	s.visit.leave_town()
	s.pet.update(0.1)
	t.check(not s.pet.in_town(), "back in the park")
	t.check(s.pet.pos.distance_to(s.place.park_pos()) <= near, "beside the ranger at the gate")


func test_a_pet_at_home_stays_there(t: TestCase) -> void:
	var s := _session()
	s.pet.choose("cat")
	s.pet.update(0.1)
	s.visit.enter_town()
	s.pet.update(0.1)
	t.check(not s.pet.in_town(), "not in town")
	t.equal(s.pet.pos, s.pet.home_spot(), "at home")


func test_x_in_town_pats_the_pet_and_never_sends_it_home(t: TestCase) -> void:
	var s := _session()
	s.pet.choose("dog")
	s.pet.along = true
	s.visit.enter_town()
	s.pet.update(0.1)
	var before := s.pet.points
	t.check(s.pet.pat_in_town(), "patted")
	t.check(s.pet.points > before, "friendship")
	t.check(not s.pet.pat_in_town(), "once a day")
	t.check(s.pet.along, "still along")


func test_the_town_is_on_the_parks_map(t: TestCase) -> void:
	var s := _session()
	var m := MapScreen.new()
	m.setup(s)
	t.check(m.town_mark() != Vector2.INF, "marked once the road is open")
	t.check(m.town_mark().distance_to(s.visit.gate_front()) < 1.0, "at the gate")
	s.town_open = false
	t.equal(m.town_mark(), Vector2.INF, "not before")
	s.town_open = true
	m.open()
	t.check(not m.town_plan.visible, "in the park: the park's map")
	m.switch_maps()
	t.check(not m.town_plan.visible, "and only that")
	m.close()
	s.visit.enter_town()
	m.open()
	t.check(m.town_plan.visible, "in town: the town's plan")
	m.switch_maps()
	t.check(not m.town_plan.visible and m.clip.visible, "the key shows the park's map")
	t.equal(s.travel.travel_options(), [], "no walking off down a trail from town")
	m.switch_maps()
	t.check(m.town_plan.visible, "and back")
	# X closes a finished job's card, and the map opens on what changed in
	# that same frame: the same X must not turn it over to the town's plan.
	Input.action_press("interact")
	m.open_flourish([], "")
	m._x_pressed()
	t.check(not m.town_plan.visible, "the X that opened it leaves it on the park")
	m._opened_at = -1
	m._x_pressed()
	t.check(m.town_plan.visible, "the next X switches")
	Input.action_release("interact")
	m.close()
	m.free()
