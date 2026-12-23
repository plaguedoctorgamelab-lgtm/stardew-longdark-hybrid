extends RefCounted
## The Park in Spring, part 5b (docs/Park in Spring Spec.md): a journal that
## doesn't repeat (#184).


## What an ordinary spring day leaves behind: [moment, its blanks, how often].
const DAY := [
	["talk", {"friend": "Wren"}, 0.9], ["talk", {"friend": "Bev"}, 0.4], ["meal_made", {"meal": "porridge"}, 0.7],
	["friend_meal", {"friend": "Marge"}, 0.15], ["gift", {"friend": "Sol"}, 0.25], ["job", {"job": "Litter pick"}, 0.4],
	["birds", {"creature": "robin"}, 0.4], ["water", {}, 0.2], ["meadow", {}, 0.1], ["view", {}, 0.1], ["stars", {}, 0.08],
	["wash", {}, 0.1], ["garden", {}, 0.15], ["mapped", {"place": "Kettle Pond"}, 0.15], ["site_opened", {"place": "Kettle Pond"}, 0.12],
]


func _spring(s: GameSession, day: Array, wet: float, rng: RandomNumberGenerator) -> Array:
	var nights: Array = []
	for i in s.tuning.integer("time.days_per_season"):
		s.clock.day = i + 1
		s.pastimes.new_day()
		s.wellbeing.today["meals"] = {"breakfast": 1, "lunch": 1, "supper": 1} if rng.randf() < 0.75 else {"breakfast": 1}
		s.weather.today.assign(["rain"] if rng.randf() < wet else ["clear"])
		for m: Array in day:
			if rng.randf() < float(m[2]):
				s.pastimes.moment(str(m[0]), m[1])
		nights.append(s.pastimes.evening_lines().duplicate())
	return nights


## Acceptance 12: a spring of ordinary evenings, in five different games: no
## line is offered twice, no page is empty, and most have more than one line.
func test_no_journal_line_comes_twice_in_a_spring(t: TestCase) -> void:
	for seed_value in range(1, 6):
		var s := TestCase.new_session(seed_value)
		s.wellbeing.mode = "full"
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var seen := {}
		var n := 0
		var twice: Array = []
		var empty := 0
		for lines: Array in _spring(s, DAY, 0.3, rng):
			empty += 1 if lines.is_empty() else 0
			for l: String in lines:
				n += 1
				if seen.has(l):
					twice.append(l)
				seen[l] = true
		t.equal(twice, [], "game %d: no line twice in %d" % [seed_value, n])
		t.equal(empty, 0, "game %d: something to say every night" % seed_value)
		t.check(n >= 56, "game %d: two lines a night or better on average (%d in the season)" % [seed_value, n])


## Quiet days run out of moments, not of things to say.
func test_a_quiet_spring_still_has_a_journal(t: TestCase) -> void:
	var s := TestCase.new_session()
	var rng := RandomNumberGenerator.new()
	var seen := {}
	for lines: Array in _spring(s, [], 0.0, rng):
		t.check(lines.size() >= 1, "a line")
		for l: String in lines:
			t.check(not seen.has(l), "once only: %s" % l)
			seen[l] = true


## A line that has been read waits for the ones that haven't, even once it
## may come back.
func test_an_unread_line_comes_first(t: TestCase) -> void:
	var s := TestCase.new_session()
	var ids: Array = s.content.rows("wellbeing_lines").filter(func(r: Dictionary) -> bool: return r["kind"] == "journal" and r["slot"] == "wash").map(func(r: Dictionary) -> String: return str(r["id"]))
	s.clock.year = 3
	for id: String in ids.slice(1):
		s.wellbeing.lines_used[id] = 1
	s.wellbeing.pick("journal", "wash")
	t.equal(int(s.wellbeing.lines_used.get(ids[0], -1)), s.clock.absolute_day(), "the unread one")


## The journal's sightings read as sentences: "Saw a robin today", never
## "Saw a a site at dawn today".
func test_a_sighting_reads_as_a_sentence(t: TestCase) -> void:
	var s := TestCase.new_session()
	for r: Dictionary in s.content.rows("animals"):
		s.pastimes.new_day()
		s.pastimes.on_seen(str(r["id"]), "seen")
		for m: Dictionary in s.pastimes.moments:
			var c := str(m["args"]["creature"])
			t.check(not c.begins_with("a ") and not "aeiou".contains(c.left(1)), "a %s" % c)


## Rain still to come tonight isn't in the journal: only the day so far is.
func test_the_journal_only_knows_the_day_so_far(t: TestCase) -> void:
	for fell: bool in [false, true]:
		var s := TestCase.new_session()
		s.clock.set_minute(17 * 60)
		var blocks: Array[String] = ["clear", "clear", "clear"]
		blocks[0 if fell else 2] = "rain"
		if not fell:
			t.check(s.weather.block_index(s.clock.minute) < 2, "the evening's weather is still to come")
		s.weather.set_today(blocks)
		s.pastimes.new_day()
		s.pastimes.evening_lines()
		var rained := s.pastimes.moments.any(func(m: Dictionary) -> bool: return m["cat"] == "rain")
		t.equal(rained, fell, "rain in the journal only once it has fallen")
