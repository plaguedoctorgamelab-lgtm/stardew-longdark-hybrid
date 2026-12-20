extends RefCounted
## O3b piece b4 (docs/O3 Split GameSession Spec.md): ranger work, part 1,
## moves out of GameSession to its owners: chopping, clearing and building
## trail (Land), trail travel (TrailTravel), crafting, recipes and ideas
## (Crafting), foraging (Forage) and skills (Skills). The tests reach them
## through session.<system>.

const GONE_SECTIONS := ["chopping trees", "clearing and building trail", "trail travel",
	"crafting (phase 2b)", "foraging (phase 2b)", "recipes and ideas", "skills (phase 2b)"]
const GONE_FUNCS := ["chop", "clear_obstacle", "dig", "travel_to", "travel_options", "craft",
	"recipe_status", "learn_recipe", "pick_forage", "dig_up", "skill_lines", "choose_specialty"]


func test_the_sections_are_gone_from_the_session(t: TestCase) -> void:
	var text := FileAccess.get_file_as_string("res://scripts/game/game_session.gd")
	var left: Array[String] = []
	for sec: String in GONE_SECTIONS:
		if text.contains("# --- " + sec):
			left.append(sec)
	for f: String in GONE_FUNCS:
		if text.contains("\nfunc " + f + "("):
			left.append(f)
	t.equal(left, [], "no ranger-work section or function is left in GameSession")


func test_each_owner_is_on_the_session(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.get("land") is Land, "session.land is the Land")
	t.check(s.get("travel") is TrailTravel, "session.travel is the TrailTravel")
	t.check(s.get("crafting") is Crafting, "session.crafting is the Crafting")
	t.check(s.forage.has_method("pick_forage"), "Forage picks")
	t.check(s.skills.has_method("skill_lines"), "Skills writes its page")


## The work still does what it did, through its owner.
func test_the_work_runs_through_its_owner(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.new_game()
	var crafting: Object = s.get("crafting")
	var land: Object = s.get("land")
	t.check(crafting != null and land != null, "the owners are there")
	if crafting == null or land == null:
		return
	var rid := ""
	for r: Dictionary in s.content.rows("recipes"):
		if str(r["learned"]) != "start":
			rid = r["id"]
			break
	t.check(crafting.call("learn_recipe", rid), "a recipe is learned")
	t.check((crafting.get("recipes_known") as Dictionary).has(rid), "and known to Crafting")
	t.check(not (s.skills.call("skill_lines") as PackedStringArray).is_empty(), "the Skills page has lines")
	land.get("cleared")[Vector2i(3, 4)] = "fallen_log"
	var d: Dictionary = land.call("land_to_dict")
	land.set("cleared", {})
	land.call("land_from_dict", d)
	t.equal((land.get("cleared") as Dictionary).size(), 1, "the land's save comes back")
	t.check(not (s.get("travel").call("travel_places") as Dictionary).is_empty(), "trail travel knows the station")


## The new owners hold the game weakly (as Park does): a game let go of is
## freed, not kept alive by its own parts (the full run ran out of memory
## when they held it strongly).
func test_a_released_game_is_freed(t: TestCase) -> void:
	var s := GameSession.new()
	var w: WeakRef = weakref(s)
	s.release()
	s = null
	t.check(w.get_ref() == null, "the game is freed once let go")
