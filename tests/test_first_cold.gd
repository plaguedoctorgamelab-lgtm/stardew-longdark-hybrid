extends RefCounted
## Mark, 25 Dec: the first days teach that a fire keeps you warm, so a new
## ranger isn't caught out by the cold.

const Fd := preload("res://tests/test_first_days.gd")

var fd := Fd.new()


## The lines the game says while `what` runs.
func _said(s: GameSession, what: Callable) -> PackedStringArray:
	var out := PackedStringArray()
	var hear := func(m: String) -> void: out.append(m)
	s.message.connect(hear)
	what.call()
	s.message.disconnect(hear)
	return out


func _stacked() -> GameSession:
	var s := fd._fd()
	s.first.after_greeting()
	fd._stack_wood(s)
	return s


func _outside(s: GameSession, share: float) -> void:
	TestCase.put(s, s.door_front("ranger_station") + Vector2(0, 3))
	s.weather.today.assign(["rain", "rain", "rain"])
	s.debug.set_time(20 * 60)
	s.debug.force_weather("rain")
	s.debug.set_needs(200, share * s.needs.max_warmth())


func test_the_first_job_ends_with_a_lit_stove(t: TestCase) -> void:
	var s := fd._fd()
	s.first.after_greeting()
	var lines := _said(s, func() -> void: fd._stack_wood(s))
	t.check(s.jobs.is_active("fd_firewood"), "the wood is stacked, and the stove is still to light")
	t.check(lines.has(s.content.text("fd_hint_stove")), "a line says how, and what the red bar is (%s)" % [lines])
	t.check(s.content.text("fd_hint_stove").contains("red bar"), "the red bar is named")
	TestCase.put(s, {"map": "ranger_station"})
	t.check(s.hands.feed_stove(), "the stove lights from the wood box")
	s.jobs.update(true)
	t.check(s.jobs.is_done("fd_firewood"), "and the job is done, one firewood fewer in the box")
	t.check(s.jobs.is_active("fd_sign"), "the sign comes next")


func test_a_stove_lit_early_counts(t: TestCase) -> void:
	var s := fd._fd()
	TestCase.put(s, {"map": "ranger_station"})
	s.backpack.add("firewood", 1)
	t.check(s.hands.feed_stove(), "lit before the wood is stacked")
	fd._stack_wood(s)
	t.check(s.jobs.is_done("fd_firewood"), "it isn't asked for twice")


func test_the_first_cold_evening_says_what_to_do_once(t: TestCase) -> void:
	var s := _stacked()
	_outside(s, 0.82)
	s.backpack.add("bedroll")
	var line := s.content.text("fd_hint_cold")
	var lines := _said(s, func() -> void:
		for i in 6:
			s.clock.advance_step())
	t.equal(Array(lines).count(line), 1, "said once as the red bar starts to drop (%s)" % [lines])
	t.check(s.needs.warmth > 0.4 * s.needs.max_warmth(), "well before the first warning")
	t.check(line.contains("bedroll") and line.contains("firewood"), "it says what makes a fire")
	s.debug.set_needs(200, 82)
	lines = _said(s, func() -> void:
		for i in 6:
			s.clock.advance_step())
	t.check(not lines.has(line), "and never again")


func test_without_the_bedroll_it_says_where_it_is(t: TestCase) -> void:
	var s := _stacked()
	_outside(s, 0.82)
	var lines := _said(s, func() -> void:
		for i in 3:
			s.clock.advance_step())
	t.check(lines.has(s.content.text("fd_hint_cold_chest")), "it's in the station chest (%s)" % [lines])


func test_no_cold_lesson_indoors(t: TestCase) -> void:
	var s := _stacked()
	TestCase.put(s, {"map": "ranger_station"})
	s.debug.set_needs(200, 50)
	s.clock.advance_step()
	t.check(not s.first.hints.has("cold"), "warming up by the stove")


func test_the_warning_says_what_this_ranger_can_do(t: TestCase) -> void:
	var s := _stacked()
	_outside(s, 0.41)
	s.backpack.add("bedroll")
	s.backpack.add("firewood", 2)
	var lines := _said(s, func() -> void: s.clock.advance_step())
	t.check(lines.has(s.content.text("msg_warn_warmth_fire")), "bedroll and wood in the pack: make a fire (%s)" % [lines])
	s.debug.set_needs(200, 70)
	s.debug.set_needs(200, 41)
	s.backpack.remove("firewood", s.backpack.count("firewood"))
	lines = _said(s, func() -> void: s.clock.advance_step())
	t.check(lines.has(s.content.text("msg_warn_warmth_1")), "no wood: go inside (%s)" % [lines])
