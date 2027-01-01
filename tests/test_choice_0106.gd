extends RefCounted
## 0.10.6: the way to play is its own step after the name (it was a small
## line on the sign-in sheet that was easy to miss), and a day without
## proper meals is noticed gently in the evening journal.


func _sheet() -> SignInSheet:
	var sh := SignInSheet.new()
	sh.setup(ContentDB.new(), Tuning.new())
	sh.open()
	return sh


func test_the_name_then_the_way_to_play(t: TestCase) -> void:
	var sh := _sheet()
	t.equal(sh.step, "name", "the name first")
	sh._on_submit("   ")
	t.equal(sh.step, "name", "a name is needed")
	sh._on_submit("robin")
	t.equal(sh.step, "mode", "then the way to play, as its own step")
	t.equal(sh.ranger_name, "Robin", "the name kept")
	t.equal(sh.mode, "full", "A full life to start with")
	sh.free()


func test_just_the_job_signs_in_at_once(t: TestCase) -> void:
	var sh := _sheet()
	var got := []
	sh.signed.connect(func(n: String) -> void: got.append(n))
	sh._on_submit("robin")
	sh.choose_mode("job")
	t.equal(got, ["Robin"], "signed in")
	t.equal(sh.mode, "job", "Just the job")
	t.check(not sh.visible, "and the sheet closes")
	sh.free()


func test_a_full_life_asks_the_day_off_and_season(t: TestCase) -> void:
	var sh := _sheet()
	var got := []
	sh.signed.connect(func(n: String) -> void: got.append(n))
	sh._on_submit("robin")
	sh.choose_mode("full")
	t.equal(sh.step, "life", "the day off and the season next")
	t.check(got.is_empty(), "not signed yet")
	sh.day_off = 2
	sh.season = 3
	sh._finish()
	t.equal(got, ["Robin"], "signed in")
	t.equal([sh.mode, sh.day_off, sh.season], ["full", 2, 3], "with the choices")
	sh.free()


func test_both_cards_say_what_they_mean(t: TestCase) -> void:
	var c := ContentDB.new()
	var re := RegEx.new()
	re.compile("[0-9]")
	for m: String in ["full", "job"]:
		var d := c.text("sign_in_desc_" + m)
		t.check(d.length() > 40, "%s is described" % m)
		t.check(re.search(d) == null, "no numbers")


func test_a_day_without_meals_is_noticed_in_the_journal(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.wellbeing.new_game("full")
	s.wellbeing.sign_in("full", 6, 0)
	s.clock.set_minute(1300)
	var lines := s.pastimes.evening_lines()
	var missed := []
	for r: Dictionary in s.content.rows("wellbeing_lines"):
		if str(r["kind"]) == "journal" and str(r["slot"]) in ["meals_missed", "meals_none"]:
			missed.append(str(r["text"]))
	t.check(not lines.is_empty() and missed.has(str(lines[0])), "the journal notices first: %s" % [lines])
	t.check(lines.size() <= 3, "still three at most")
	var s2 := TestCase.new_session()
	s2.wellbeing.new_game("full")
	s2.wellbeing.today["meals"] = {"breakfast": true, "supper": true}
	for l: Variant in s2.pastimes.evening_lines():
		t.check(not missed.has(str(l)), "not after proper meals")
	var j := TestCase.new_session()
	j.wellbeing.new_game("job")
	for l: Variant in j.pastimes.evening_lines():
		t.check(not missed.has(str(l)), "not in Just the job")
