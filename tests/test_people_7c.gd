extends RefCounted
## Phase 7c, A full life, stage three (docs/Phase 7 Spec.md, and the spoiler
## addendum's section 6: each surprise can happen and shows correctly).
## Kindness both ways, invitations and missed plans, first names, the
## Chief's and family letters, the pet, staff and visitors, memories of what
## helped, the season page, the yearly review's new section, rare moments.


func _full() -> GameSession:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 1)
	s.set_ranger_name("Robin")
	return s


func _friends(s: GameSession, people: Array, hearts: int = 4) -> void:
	for p: String in people:
		s.town.met[p] = true
		s.debug.set_hearts(p, hearts)


func _talk_text(s: GameSession, person: String) -> String:
	var said := {}
	var f := func(talk: Dictionary) -> void: said["t"] = str(talk.get("text", ""))
	s.townsperson_spoke.connect(f)
	s.talking._talk_to(person)
	s.townsperson_spoke.disconnect(f)
	return str(said.get("t", ""))


func _in_town(s: GameSession) -> void:
	s.town_open = true
	s.visit.enter_town()


# --- kindness -------------------------------------------------------------------------------

func test_kindness_arrives_on_ordinary_days_too(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["wren", "bev", "rosa"])
	s.tuning.set_value("people.kindness_chance", 1.0)
	s.tuning.set_value("people.notice_chance", 0.0)
	for th: String in Wellbeing.THREADS:
		s.wellbeing.values[th] = 0.3
	var said := s.people._kindness(s.clock.absolute_day())
	t.check(said != "", "a kindness on an ordinary day")
	var got_something := not s.people.porch.is_empty() or said != s.content.text("pt_porch_gift")
	t.check(got_something, "on the porch, or a small act in passing")
	for id: String in s.people.given:
		t.check(not bool(s.content.row("people_kindness", id).get("notice", false)), "noticing rows only on low days")


func test_the_porch_gift_is_taken_with_its_note(t: TestCase) -> void:
	var s := _full()
	var r := s.content.row("people_kindness", "bev_2")
	s.people.give(r)
	t.check(not s.people.porch.is_empty(), "left on the porch")
	TestCase.put(s, s.door_front(Home.STATION))
	t.check(s.people.porch_in_reach(), "by the station door")
	var note := s.people.take_porch()
	t.check(note.contains("Bev"), "the note says who: " + note)
	t.check(s.backpack.has("jam_jar") or (s.structures.chests[Home.STATION] as Inventory).count("jam_jar") > 0, "the jam is the ranger's")
	t.check(s.people.porch.is_empty(), "the porch is clear")


func test_noticing_kindness_when_the_ranger_is_low(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["wren", "bev", "rosa", "dot", "sol", "teo", "esme", "agnes"])
	s.wellbeing.face = "low"
	s.tuning.set_value("people.kindness_chance", 0.0)
	s.tuning.set_value("people.notice_chance", 1.0)
	var any := false
	for i in 40:
		s.people.given = {}
		s.people.porch = []
		if s.people._kindness(s.clock.absolute_day()) != "":
			any = true
	t.check(any, "friends notice and leave something")


func test_leaving_something_on_a_step_is_remembered(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["bev"])
	s.backpack.add("berries", 3)
	var said := s.people.leave_gift("house_kowalski", "berries")
	t.check(said.contains("Bev"), "left on Bev's step: " + said)
	t.check(bool(s.wellbeing.today["kindness"]), "kindness given counts")
	var p0 := s.town.points("bev")
	var lines := s.people.on_talk("bev")
	t.check(lines.size() >= 1 and lines[0].contains("berries"), "Bev mentions it")
	t.equal(s.town.points("bev"), p0, "for no friendship (D12: not on the list)")


# --- invitations and first names -------------------------------------------------------------

func test_an_invitation_taken_up(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["rosa"])
	s.people._add_invite("rosa", "supper", s.clock.absolute_day())
	_in_town(s)
	s.clock.set_minute(1100)
	t.equal(s.pastimes.problem("invite"), "", "supper with Rosa, in town at supper time")
	var p0 := s.town.points("rosa")
	t.check(s.pastimes.begin("invite", 30), "begins")
	t.equal(str(s.pastimes.active["vignette"]), "vig_supper_friend", "the supper picture")
	s.pastimes.end(true)
	t.check(s.town.points("rosa") > p0, "friendship grows")
	t.check((s.wellbeing.today["meals"] as Dictionary).has("supper"), "it was supper")
	t.equal(str(s.wellbeing.today["friend_meal"]), "rosa", "with a friend")


func test_a_missed_invitation_is_met_with_understanding(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["rosa"])
	s.people._add_invite("rosa", "supper", s.clock.absolute_day())
	s.clock.start_next_day()
	t.equal(str(s.people.missed.get("rosa", "")), "supper", "missed")
	var lines := s.people.on_talk("rosa")
	t.check(lines.size() >= 1, "Rosa says something kind")
	for l: String in lines:
		t.check(not l.to_lower().contains("disappointed") and not l.to_lower().contains("worried"), "never hurt: " + l)


func test_the_first_day_off_has_an_invitation(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["marge"], 2)
	while not s.wellbeing.is_day_off():
		s.clock.start_next_day()
	var found := false
	for inv: Dictionary in s.ledger.invites():
		found = found or int(inv["day"]) == s.clock.absolute_day()
	t.check(found, "someone asks the ranger along on the first day off")


func test_first_names_for_friends_and_on_the_day_off(t: TestCase) -> void:
	var s := _full()
	s.town.met["dot"] = true
	s.debug.set_hearts("dot", 1)
	t.check(not s.people.uses_first_name("dot"), "an acquaintance says Ranger")
	s.debug.set_hearts("dot", 4)
	t.check(s.people.uses_first_name("dot"), "a close friend uses the name")
	s.debug.set_hearts("dot", 1)
	s.wellbeing.debug_day_off_today(true)
	t.check(s.people.uses_first_name("dot"), "everyone does on the day off")
	var j := TestCase.new_session()
	j.wellbeing.new_game("job")
	t.check(j.people.uses_first_name("dot"), "Just the job: as before")


func test_the_book_club_on_the_day_off(t: TestCase) -> void:
	var s := _full()
	for p: String in ["agnes", "wren", "sol"]:
		s.pastimes.tastes_known[p] = true
	s.wellbeing.debug_day_off_today(true)
	_in_town(s)
	s.clock.set_minute(900)
	t.equal(s.pastimes.problem("book_club"), "", "the book club meets")
	s.wellbeing.debug_day_off_today(false)
	t.check(s.pastimes.problem("book_club") != "", "only on the day off")


# --- letters ----------------------------------------------------------------------------------

func test_the_chiefs_welcome_and_seasons(t: TestCase) -> void:
	var s := _full()
	t.check(s.park.office.letters.any(func(l: Dictionary) -> bool: return str(l["text"]).contains("The last ranger forgot to")), "the welcome mentions the last ranger")
	var n := s.park.office.letters.size()
	while s.clock.day != 1 or s.clock.absolute_day() == 0:
		s.clock.start_next_day()
	t.check(s.park.office.letters.size() > n, "a letter on the season's first day")
	var signed := 0
	for l: Dictionary in s.park.office.letters.slice(n):
		if str(l["text"]).contains(s.content.text("chief_sign")):
			signed += 1
	t.check(signed >= 1, "signed the same way")


func test_a_note_of_care_brings_an_extra_day_off(t: TestCase) -> void:
	var s := _full()
	var d := s.clock.absolute_day()
	s.wellbeing.mean_history = []
	for i in 7:
		s.wellbeing.mean_history.append([d - 7 + i, -0.9])
	var lines := s.people._letters(d)
	t.check(not lines.is_empty(), "a letter")
	t.equal(s.wellbeing.extra_off, d + 1, "tomorrow off")
	s.clock.start_next_day()
	t.check(s.wellbeing.is_day_off(), "it's a day off")
	t.check(s.wellbeing.covered(), "the Chief arranged cover")
	t.check(not s.wellbeing.park_closed(), "the park stays open")
	s.wellbeing.mean_history = []
	for i in 7:
		s.wellbeing.mean_history.append([d + i, -0.9])
	s.people._letters(d + 1)
	t.equal(s.wellbeing.extra_off, d + 1, "at most once a season")


func test_letters_from_home_about_the_real_year(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["wren"])
	s.pastimes.hobbies["birdwatching"] = 1
	t.equal(s.people.family_letters, 0, "none yet")
	var q0 := s.wellbeing.weekly_quote()
	while s.clock.day != s.tuning.integer("people.family_day"):
		s.clock.start_next_day()
	t.equal(s.people.family_letters, 1, "a letter from home")
	t.check(not s.people.replied, "waiting for a reply")
	t.check(str(s.park.office.letters[-1]["text"]).contains("Robin"), "to the ranger by name")
	t.check(s.content.has("text", "pt_write_home"), "")
	TestCase.put(s, {"map": Home.STATION})
	s.clock.set_minute(1100)
	t.equal(s.pastimes.problem("write_home"), "", "writing home at the desk")
	s.pastimes.begin("write_home", 30)
	s.pastimes.end(true)
	t.check(s.people.replied, "written")
	var fam := 0
	for r: Dictionary in s.content.rows("weekly_quotes"):
		if str(r["unlock"]) == "family":
			fam += 1
	t.check(fam >= 10, "the family's sayings (%d)" % fam)
	t.check(q0.is_empty() or str(q0.get("unlock", "")) != "family", "not before the first letter")


func test_the_birthday(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["wren", "bev"])
	s.clock.season = s.wellbeing.favorite_season
	s.clock.day = s.tuning.integer("people.birthday_day")
	t.check(s.people.is_birthday(), "the birthday")
	s.people._letters(s.clock.absolute_day())
	t.equal((s.structures.chests[Home.STATION] as Inventory).count("birthday_card"), 1, "a card from home")
	t.check(s.people.porch.any(func(p: Dictionary) -> bool: return str(p["note"]).contains("Wren") and str(p["note"]).contains("Bev")), "friends leave something together")


func test_parcels_can_come(t: TestCase) -> void:
	var s := _full()
	s.tuning.set_value("people.parcel_chance", 1.0)
	s.people._letters(s.clock.absolute_day())
	var chest := s.structures.chests[Home.STATION] as Inventory
	t.check(chest.count("cocoa_tin") + chest.count("wool_socks") + chest.count("book_the_old_park_service") >= 1, "a parcel from the Chief")
	var said := s.people._family_parcel()
	t.check(said != "", "a parcel from home")


# --- the pet, staff, visitors ----------------------------------------------------------------

func test_the_pet_plays_and_the_cat_has_its_pictures(t: TestCase) -> void:
	var s := _full()
	TestCase.put(s, {"map": Home.STATION})
	s.clock.set_minute(700)
	t.equal(s.pastimes.problem("pet_play"), "pt_why_pet", "no pet yet")
	s.pet.choose("cat")
	t.equal(s.pastimes.problem("pet_play"), "", "play with the cat")
	t.check(s.pastimes.problem("pet_walk") != "", "cats don't do walks")
	s.pastimes.begin("pet_play", 30)
	t.equal(str(s.pastimes.active["vignette"]), "vig_cat_play", "the cat's own picture")
	s.pastimes.end(true)
	s.backpack.add("book_small_hours", 1)
	s.pastimes.begin("read", 30)
	t.equal(str(s.pastimes.active["vignette"]), "vig_cat_lap", "reading with the cat on your lap")
	s.pastimes.end(true)


func test_the_pet_greets_the_ranger_home(t: TestCase) -> void:
	var s := _full()
	s.pet.choose("dog")
	s.clock.set_minute(600)
	s.people.on_location("")
	s.clock.set_minute(900)
	t.check(s.people.on_location(Home.STATION) != "", "the dog meets you at the door")
	t.equal(s.people.on_location(Home.STATION), "", "once a day")


func test_staff_have_their_own_day_off(t: TestCase) -> void:
	var s := _full()
	var st := {"person": "x", "role": "custodian", "assigned": [], "off": false, "from": 0}
	s.park.office.staff.append(st)
	t.check(not s.wellbeing.staff_off(st, s.wellbeing.usual_day_off), "never the ranger's day off")
	var off := 0
	for d in 7:
		if s.wellbeing.staff_off(st, d):
			off += 1
	t.equal(off, 1, "one day a week")


func test_a_visitor_card_can_come(t: TestCase) -> void:
	var s := _full()
	s.tuning.set_value("people.visitor_card_chance", 1.0)
	s.sites.sites_open["old_cabin"] = true
	while s.clock.weekday() != 0 or s.clock.absolute_day() == 0:
		s.clock.start_next_day()
	t.check((s.structures.chests[Home.STATION] as Inventory).count("thank_you_card") >= 1, "a thank-you card")


# --- memories, the season, the year -----------------------------------------------------------

func test_memories_of_what_helped(t: TestCase) -> void:
	var s := _full()
	var wb := s.wellbeing
	var d := s.clock.absolute_day()
	wb.mean_history = [[d - 3, -0.6], [d - 2, -0.4], [d - 1, -0.1], [d, 0.2]]
	wb.face = "content"
	var f := wb._fresh_today()
	f["pleasures"] = {"read": 120}
	wb.days = [{"abs": d - 1, "score": {"body": 0.2, "mind": 0.4, "heart": 0.1}, "f": f}]
	s.people._memories(d)
	t.equal(s.people.memories.size(), 1, "remembered")
	wb.face = "tired"
	var l := s.people.memory_line()
	t.check(l.to_lower().contains("book"), "the book is remembered: " + l)
	wb.face = "content"
	t.equal(s.people.memory_line(), "", "only when it matters")


func test_the_season_page(t: TestCase) -> void:
	var s := _full()
	s.people.choose_aim("swim")
	s.people.on_pastime("swim", 200)
	s.people.on_pastime("read", 60)
	s.clock.season = 1
	s.clock.day = 28
	s.clock.start_next_day()
	t.check(s.people.season_due, "the season page waits")
	var lines := s.people.season_lines()
	t.check(lines.size() >= 2, "what helped, and the aim")
	t.check("\n".join(lines).contains("swim"), "the swimming: " + "\n".join(lines))
	t.check(not s.people.aim_options().is_empty(), "things to aim at")
	s.people.choose_aim("read")
	t.check(not s.people.season_due, "done")


func test_the_yearly_review_has_the_rangers_year(t: TestCase) -> void:
	var s := _full()
	s.pastimes.entries.append({"day": 5, "lines": ["The lake was very still today."]})
	var sec := s.people.year_section()
	t.check(sec.contains(s.content.text("wb_year_title").to_upper()), "a section of its own")
	t.check(sec.contains("The lake was very still today."), "with the journal's moments")
	t.equal(s.people.year_section(), sec, "the same each time it's read")
	var j := TestCase.new_session()
	j.wellbeing.new_game("job")
	t.equal(j.people.year_section(), "", "Just the job: the park's review only")
	t.check(Art.has_picture("review_ranger_year"), "its picture")


# --- rare moments and the last ranger -----------------------------------------------------------

func test_rare_moments_stay_rare(t: TestCase) -> void:
	var s := _full()
	s.tuning.set_value("people.rare_drift_chance", 1.0)
	var n := 0
	for i in 20:
		if s.people.rare_drift("water") != "":
			n += 1
	t.equal(n, 2, "a rare drift line at most twice a year")
	s.pet.choose("dog")
	s.tuning.set_value("people.pet_rare_chance", 1.0)
	var r := 0
	for i in 10:
		var l := s.people.on_activity("pet_play", {"done": 30})
		if l.contains("stone") or l.contains("feather") or l.contains("asleep"):
			r += 1
	t.check(r <= 2, "the pet's rare moments stay rare (%d)" % r)


func test_the_last_ranger_touches_happen_once(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["wren"], 5)
	s.pastimes.tries["sat_water"] = 1
	var a := s.people.on_talk("wren")
	t.check(a.size() >= 1, "Wren mentions the bench, once")
	var b := s.people.on_talk("wren")
	t.check(b.is_empty(), "and not again")
	s.pastimes.library_stock = ["small_hours", "rain_on_tin"]
	var first := s.pastimes.use_library()
	var second := s.pastimes.use_library()
	t.check(first.length() > second.length(), "the first library book has a name inside")


# --- the content -----------------------------------------------------------------------------

func test_every_surprise_is_a_spoiler_row(t: TestCase) -> void:
	var s := _full()
	for r: Dictionary in s.content.rows("people_kindness"):
		t.check(bool(r.get("spoiler", false)), "kindness %s is a spoiler" % r["id"])
	for r: Dictionary in s.content.rows("ranger_letters"):
		t.check(bool(r.get("spoiler", false)), "letter %s is a spoiler" % r["id"])
	for r: Dictionary in s.content.rows("wellbeing_lines"):
		if str(r["kind"]) in ["rare", "pet_rare", "last_ranger"]:
			t.check(bool(r.get("spoiler", false)), "line %s is a spoiler" % r["id"])
	for r: Dictionary in s.content.rows("people_kindness"):
		if r.has("item"):
			t.check(s.content.has("items", str(r["item"])), "%s gives a real thing" % r["id"])
	for p: String in s.content.ids("townsfolk"):
		t.check(s.content.has("people_kindness", p + "_invite"), "%s has an invitation" % p)


func test_no_numbers_and_no_guilt_in_7c(t: TestCase) -> void:
	var s := _full()
	var re := RegEx.new()
	re.compile("[0-9%]")
	for r: Dictionary in s.content.rows("people_kindness"):
		t.check(re.search(str(r.get("note", ""))) == null, "no digits: " + str(r["id"]))
	for r: Dictionary in s.content.rows("ranger_letters"):
		t.check(re.search(str(r["text"])) == null, "no digits: " + str(r["id"]))
		for word: String in ["disappointed", "worried about you", "you should"]:
			t.check(not str(r["text"]).to_lower().contains(word), "no guilt (%s): %s" % [word, r["id"]])


func test_7c_state_survives_saving(t: TestCase) -> void:
	var s := _full()
	_friends(s, ["rosa"])
	s.people._add_invite("rosa", "supper", s.clock.absolute_day())
	s.people.give(s.content.row("people_kindness", "wren_1"))
	s.people.memories.append({"what": "read", "friend": ""})
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := GameSession.new()
	s2.from_dict(d)
	t.equal(s2.people.to_dict(), s.people.to_dict(), "everything as it was")


func test_every_7c_picture_is_in(t: TestCase) -> void:
	for p: String in ["vig_cat_play", "vig_cat_lap", "vig_slow_morning_cat", "vig_walk_friend", "vig_porch_two", "vig_fishing_invite", "vig_picnic_two",
			"vig_book_club", "item_thank_you_card", "item_recipe_card_family", "item_birthday_card", "review_ranger_year", "obj_porch_gift"]:
		t.check(Art.has_picture(p), p)
