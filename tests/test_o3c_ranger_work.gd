extends RefCounted
## O3c piece c1, first half (docs/O3 Split GameSession Spec.md): ranger work,
## part 2, moves out of GameSession to its owners: signs (Signs), sites and
## the Site Jobs Rework (Sites), hidden things (Finds), surveys (Surveys),
## camp (Camping) and things on the ground (Ground); then the town visit
## (TownVisit), the boards (Boards), X and the item in hand (Hands), the park
## work (ParkWork) and Phase 4b's life (HomeLife).

const GONE_SECTIONS := ["camping", "dropping and throwing away", "signs and trail markers",
	"hidden things", "sites", "mapping", "Site Jobs Rework", "interacting and using items",
	"the boards, the post office", "the park (phase 3)", "Phase 4b: a life there", "jobs"]
const GONE_FUNCS := ["make_camp", "drop_slot", "put_up", "sign_places", "discover", "open_site",
	"site_signed", "start_survey", "map_location", "crew_repair", "enter_town", "answer_talk",
	"open_town_board", "collect_parcel", "interact", "use_item", "eat", "pick_litter", "open_catalog",
	"decorate", "read_fortune"]


func test_the_sections_are_gone_from_the_session(t: TestCase) -> void:
	var text := FileAccess.get_file_as_string("res://scripts/game/game_session.gd")
	var left: Array[String] = []
	for sec: String in GONE_SECTIONS:
		if text.contains("# --- " + sec + " "):
			left.append(sec)
	for f: String in GONE_FUNCS:
		if text.contains("\nfunc " + f + "("):
			left.append(f)
	t.equal(left, [], "no c1 section or function is left in GameSession")


func test_each_owner_is_on_the_session(t: TestCase) -> void:
	var s := TestCase.new_session()
	t.check(s.get("signs") is Signs, "session.signs")
	t.check(s.get("sites") is Sites, "session.sites")
	t.check(s.get("finds") is Finds, "session.finds")
	t.check(s.get("surveys") is Surveys, "session.surveys")
	t.check(s.get("camping") is Camping, "session.camping")
	t.check(s.get("ground") is Ground, "session.ground")
	t.check(s.get("visit") is TownVisit, "session.visit")
	t.check(s.get("boards") is Boards, "session.boards")
	t.check(s.get("hands") is Hands, "session.hands")
	t.check(s.get("park_work") is ParkWork, "session.park_work")
	t.check(s.get("home_life") is HomeLife, "session.home_life")


## The owners load their own parts of a save.
func test_a_save_comes_back_through_the_owners(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.new_game()
	s.sites.sites_found["old_cabin"] = true
	s.finds.mark_found("old_coin")
	s.ground.add_to_pile(s.place.park_tile(), "firewood", 2)
	var d := s.to_dict()
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.check(s2.sites.sites_found.has("old_cabin"), "the site found is kept")
	t.check(s2.finds.finds_found.has("old_coin"), "the find is kept")
	t.equal((s2.ground.piles[s.place.park_tile()] as Inventory).count("firewood"), 2, "the pile is kept")


## O3c c2: starting and loading hand each system its own part, and the save
## keeps version 2's layout (O5 cuts version 3 later): the same keys as 0.11.33.
const SAVE_KEYS := "seed clock weather ranger town shops moose_beaver wardrobe needs backpack structures map camp chopped rumors notes_read sites finds land living park visits facts jobs2 first_days favors meet talking convo slow ledger weird quill gate_camp food archive life fortune festivals home shelter_homes garden wildlife pet creatures vehicles far year regions wellbeing pastimes people areas ranger_name bench_boxes piles"
const LIVING_KEYS := "forage skills recipes ideas pack_frame expedition_pack kits wake"
const RANGER_KEYS := "outdoor_pos interior_pos location facing selected_slot in_town town_open town_pos town_inside"


static func _sorted(keys: Array) -> Array:
	var out := keys.duplicate()
	out.sort()
	return out


func test_the_save_keeps_version_twos_layout(t: TestCase) -> void:
	var s := TestCase.new_session()
	s.new_game()
	var d := s.to_dict()
	t.equal(_sorted(d.keys()), _sorted(Array(SAVE_KEYS.split(" "))), "the save's keys")
	t.equal(_sorted((d["living"] as Dictionary).keys()), _sorted(Array(LIVING_KEYS.split(" "))), "the living block's keys")
	t.equal(_sorted((d["ranger"] as Dictionary).keys()), _sorted(Array(RANGER_KEYS.split(" "))), "the ranger block's keys")
	var s2 := TestCase.new_session()
	s2.from_dict(d)
	t.equal(JSON.stringify(s2.to_dict(), "", true), JSON.stringify(d, "", true), "a save loaded and saved again is the same")
