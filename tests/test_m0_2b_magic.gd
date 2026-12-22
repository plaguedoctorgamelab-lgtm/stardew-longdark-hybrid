extends RefCounted
## M0 step 6, Phase 2b (Mark's decision, 18 Dec 2026): 2b is done for
## foraging, crafting and skills. For the magic slot: in a new game's spring,
## at least one magical ingredient can be reached on foot from the station,
## with no gate opened, and taken; and its changed recipe (a refit) can be made
## with it. The year-one simulation covers the rest of the year.
##
## "Reached" is the Player Bot's: it plans a walk over the park's real ground
## (walls, rock, water and locked gates all solid) and walks it. Counts only
## are printed, never where an ingredient grows (the 2b spec's secrecy line).

const SEEDS: Array[int] = [12345, 2026, 777]

## Ingredient -> [the refit it makes, the tool refitted, the changed tool].
## Tried in this order: on 18 Dec no glowcap place could be walked to in
## spring on any of these seeds (all past a locked gate), so the sliver first.
const SLOT := {
	"lodestone_sliver": ["refit_compass", "compass", "true_compass"],
	"glowcap": ["refit_lantern", "lantern", "glowcap_lantern"],
}


func _outside(seed_v: int) -> Array:
	var s := TestCase.new_session(seed_v)
	var b := Bot.new(s, seed_v, "magic_2b_%d" % seed_v)
	b.turbo = true
	# The shovel waits in the station's starting chest: into the pack.
	for k: Variant in s.structures.chests:
		var chest: Inventory = s.structures.chests[k]
		if chest != null and chest.count("shovel") > 0 and not s.backpack.has("shovel"):
			chest.remove("shovel", 1)
			s.backpack.add("shovel", 1)
	if s.place.in_building():
		b.go("park", s.door_front("ranger_station"), 1.0, "outside")
	return [s, b]


## The nearest of this save's places for an ingredient that the bot finds a
## walk to, or (-1, -1). Nearest first, stopping at the first: a plan to a
## place with no way there searches the whole park (about ten seconds).
func _nearest_reachable(s: GameSession, b: Bot, id: String) -> Vector2i:
	var places: Array[Vector2i] = []
	for p: Vector2i in s.forage.magic_used:
		if s.forage.magic_at(p) == id:
			places.append(p)
	var from := b.pos()
	places.sort_custom(func(a: Vector2i, c: Vector2i) -> bool: return from.distance_to(Vector2(a)) < from.distance_to(Vector2(c)))
	for p: Vector2i in places:
		if not b.plan(Vector2(p) + Vector2(0.5, 0.5), 1.5).is_empty():
			return p
	return Vector2i(-1, -1)


## Takes the ingredient at p, standing within reach of it: a glowcap is
## picked at night, a lodestone sliver dug up with the shovel.
func _take(s: GameSession, id: String, p: Vector2i) -> bool:
	if id == "glowcap":
		s.debug.set_time(23 * 60)
		return bool(s.forage.pick_forage(p).get("ok", false))
	for f: int in [GameSession.FACING_UP, GameSession.FACING_DOWN, GameSession.FACING_LEFT, GameSession.FACING_RIGHT]:
		s.place.turn(f)
		if s.place.park_tile() + s.facing_vector() == p:
			return bool(s.land.dig().get("dug_up", false))
	# Not beside it in a straight line: step onto the tile next to it.
	for dv: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		if not s.world.is_solid(p + dv) and s.place.pos().distance_to(Vector2(p + dv) + Vector2(0.5, 0.5)) <= 2.5:
			TestCase.put(s, Vector2(p + dv) + Vector2(0.5, 0.5))
			s.place.turn({Vector2i(0, 1): GameSession.FACING_UP, Vector2i(0, -1): GameSession.FACING_DOWN,
				Vector2i(1, 0): GameSession.FACING_LEFT, Vector2i(-1, 0): GameSession.FACING_RIGHT}[dv])
			return bool(s.land.dig().get("dug_up", false))
	return false


func test_a_magic_ingredient_and_its_refit_can_be_had_in_spring(t: TestCase) -> void:
	for seed_v: int in SEEDS:
		var sb := _outside(seed_v)
		var s: GameSession = sb[0]
		var b: Bot = sb[1]
		t.equal(GameClock.SEASONS[s.clock.season], "spring", "seed %d: a new game starts in spring" % seed_v)
		var got := ""
		var at := Vector2i(-1, -1)
		for id: String in SLOT:
			at = _nearest_reachable(s, b, id)
			if at.x >= 0:
				got = id
				break
		print("    seed %d: reachable on foot in spring: %s" % [seed_v, got if got != "" else "none"])
		if got != "" and seed_v == SEEDS[0]:
			# The first seed walks there and makes the refit; the others show
			# a way exists (the walk is long: one is enough).
			t.check(b.walk_to(Vector2(at) + Vector2(0.5, 0.5), 1.5, "to a magical ingredient"), "seed %d: the bot walks to it (%s)" % [seed_v, b.failed])
			t.equal(GameClock.SEASONS[s.clock.season], "spring", "seed %d: still spring when it gets there" % seed_v)
			t.check(_take(s, got, at), "seed %d: and takes the %s" % [seed_v, got])
		t.check(got != "", "seed %d: at least one magical ingredient can be reached on foot in spring" % seed_v)
		if got == "" or seed_v != SEEDS[0]:
			continue
		t.check(s.crafting.ideas_had.has(got), "seed %d: the first find gives the idea for its slot" % seed_v)
		var r: Array = SLOT[got]
		s.enter_building("ranger_station")
		var shown := s.crafting.recipe_options("workbench").map(func(o: Dictionary) -> String: return o["id"])
		t.check(shown.has(r[0]), "seed %d: the workbench shows %s's slot" % [seed_v, r[1]])
		t.check(s.backpack.has(r[1]), "seed %d: the %s is in the pack" % [seed_v, r[1]])
		t.check(s.crafting.craft(r[0]), "seed %d: the changed recipe is made (%s)" % [seed_v, r[0]])
		t.equal(s.backpack.count(r[2]), 1, "seed %d: the changed tool is in the pack" % seed_v)
		t.equal(s.backpack.count(got), 0, "seed %d: the ingredient is used up" % seed_v)
