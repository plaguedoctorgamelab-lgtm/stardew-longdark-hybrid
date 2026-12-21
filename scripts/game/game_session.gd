class_name GameSession
extends RefCounted
## One running game. Owns every system and wires them together through their
## signals. Holds the game rules that span systems: what happens each ten
## minutes, collapse and rescue, sleeping, repairs, surveys and saving.
## It draws nothing, so the automated tests drive it directly; the scene tree
## only shows it. Every debug action is a method here.

signal message(text: String)
signal pickup_toast(item: String, n: int)   # the small "+1" over a thing picked up
signal waved                                # the ranger raised a hand
signal storage_opened(title: String, inventory: Inventory)
signal radio_heard(lines: PackedStringArray)
signal confirm_requested(kind: String, text: String)
signal location_changed(location: String)
signal saved(ok: bool)
signal day_began
signal note_read(text: String)
signal land_changed(tile: Vector2i)
signal workbench_opened
signal choice_requested(kind: String, title: String, options: Array)
signal cooking_opened
signal list_requested(kind: String, title: String, options: Array)
## A tool landed on a tile (Graphics Polish: hit-stop and hit reactions).
## kind: "fell", "tree", "brush", "trunk", "dirt" or "stone".
signal tool_landed(tool: String, tile: Vector2i, kind: String)
## The ranger walked into Humdrum through the park gate, or back out.
signal town_changed(in_town: bool)
## A townsperson spoke: {"person", "name", "text", "hearts"}.
signal townsperson_spoke(talk: Dictionary)
## What the ranger wears changed: the views redraw the ranger.
signal clothes_changed
## Phase 4b: a heart event starts (ScenePlayer plays it), and Esme's cards.
signal scene_started(id: String)
signal fortune_read(reading: Dictionary)
signal photo_taken(result: Dictionary)
signal binoculars_changed(on: bool)
signal pet_offered

const FACING_DOWN := 0
const FACING_RIGHT := 1
const FACING_UP := 2
const FACING_LEFT := 3

var tuning: Tuning
var content: ContentDB
var world: WorldData
var clock: GameClock
var weather: WeatherSystem
var needs: Needs
var backpack: Inventory
var structures: Structures
var map: MapState
var interiors: Dictionary = {}   # structure id -> InteriorLayout

var seed_value: int = 0
var save_path: String = SaveSystem.slot_path(1)

# Ranger state. Positions are in tiles; the point is the middle of the feet.
var outdoor_pos: Vector2 = Vector2.ZERO
var interior_pos: Vector2 = Vector2.ZERO
var location: String = ""        # "" outdoors, or the structure id when inside
var facing: int = FACING_DOWN
var selected_slot: int = 0
var moving: bool = false

# Within the current ten-minute step.
var _walked_this_step: float = 0.0
var _rough_this_step: bool = false
var _last_tile: Vector2i = Vector2i(-9999, -9999)

var pending_confirm: String = ""
var save_count: int = 0
var debug_overlay: bool = false
## 0.10.28 (tracker #138, #142): the last lines said on screen and what
## became of each (shown, or let go as too late); the F9 report carries it.
var message_log: Array = []
## Player Bot Spec (TESTING_PLAN T1.4): the last events_max things that
## happened, with game time: travel, jobs, talks, choices, saves, sleeps,
## collapses. In F9 reports and the bot's failure dumps.
var events: Array = []
const EVENTS_MAX := 200
var debug_show_visitors: bool = false

# The ranger's camp, if one is made: {"bed": Vector2i, "fire": Vector2i, "fire_minutes": int}.
# Rumored places the ranger has heard of: landmark id -> true.
var rumors: Dictionary = {}
# Notes from the last ranger already read: note id -> true.
var notes_read: Dictionary = {}
# Changes to the land in this save. The baked world never changes.
# Sites: places to open. Found and opened sites, and debug overrides.
# Hidden things noticed: id -> true. Objects away for the season: tile -> true.

# Phase 2b: living out there.
var forage: Forage
var skills: Skills
var land: Land                       # O3b b4: felling, clearing, digging trail, boardwalk (scripts/world/land.gd)
var travel: TrailTravel              # O3b b4: trail travel (scripts/game/travel.gd)
var crafting: Crafting               # O3b b4: crafting, recipes and ideas (scripts/items/crafting.gd)
var signs: Signs                     # O3c c1: signs, markers, cairns (scripts/world/signs.gd)
var sites: Sites                     # O3c c1: the places to open (scripts/game/sites.gd)
var finds: Finds                     # O3c c1: hidden things, seasonal objects (scripts/game/finds.gd)
var surveys: Surveys                 # O3c c1: surveys and mapping (scripts/map/surveys.gd)
var camping: Camping                 # O3c c1: camp, the camp fire (scripts/game/camping.gd)
var ground: Ground                   # O3c c1: things dropped on the ground (scripts/items/ground.gd)
var visit: TownVisit                 # O3c c1: the ranger in town (scripts/town/town_visit.gd)
var boards: Boards                   # O3c c1: the boards and the post office (scripts/town/boards.gd)
var hands: Hands                     # O3c c1: X and the item in hand (scripts/game/hands.gd)
var park_work: ParkWork              # O3c c1: the ranger's work on the park (scripts/park/park_work.gd)
var home_life: HomeLife              # O3c c1: Phase 4b's life there (scripts/game/home_life.gd)
var rest: Rest                       # O3c c2: collapse, rescue and sleep (scripts/needs/rest.gd)
var place: Place                     # O2 (D4): where the ranger is, the map registry, travel (scripts/core/place.gd)
var pending_wake: Array = []         # [skill id, level]: level-ups told on waking
var wake_offer: bool = false         # a specialty is to be offered once the wake-up note closes
var _loading: bool = false
var park: Park                       # phase 3: money, visitors, facilities and upkeep
var guide: Guide                     # what X and C do here, the "?" marks
var jobs: Jobs                       # the jobs module: every job, its steps and rewards
var first: FirstDays                 # the First Days opening: the day-1 chain, the park's name, the first week
var favors: Favors                   # where Townsfolk Favors come from: the board, asking, the mailbox
var talking: Talking                 # Talking and Favors, stage 3: topics, asking, telling, the grapevine, the Gazette
var convo: Convo                     # Dialog Rework (0.10.27): how a conversation plays; balloons and overheard chatter
var ledger: TownLedger               # Town Engine Spec: plans, what people know, the guard report
var weird: Weird                     # Talking and Favors, stage 5: oddities, strange sides, mysteries (spoilers)
var food: Food                       # More Food spec: the pantry, deliveries, the shops' daily food, campfire and stove recipes
var gate_camp: GateCamp              # Gate Campground spec: the campground in the clearing's north-west corner
var quill: Bookshop                  # Hester and Books: Quill & Cobweb, readers and book chats, Hester's romance and hints
var archive: Archive                 # Hester and Books: the Historical Society's research, folders and old maps
var ranger_name: String = ""            # signed on the sign-in sheet (0.9.4)
var areas: Areas                        # the park's three named areas (0.9.4)
signal area_entered(area: String)
# Phase 4: Humdrum, outside the gate. While in town the park still has the
# ranger at its gate (outdoor_pos), so the park's rules carry on unchanged.
var town: Town
var in_town: bool = false
var town_pos: Vector2 = Vector2.ZERO
# 0.6.7: the road to town opens once the ranger has found their feet in the
# park (tuning town.opens_when), with a letter from the chief.
var town_open: bool = false
var facts: Facts = Facts.new()                  # D3: the world's small facts, one store (O3a a2)
var conditions: Conditions = Conditions.new()   # D3: the one condition reader; each owner registers its heads
var choices: Choices = Choices.new()   # O3b b2: a choice's answer goes to the handler its owner registered
var lists: Choices = Choices.new()     # the stay-open lists (shops, the catalog, the staff board)
var confirms: Choices = Choices.new(false)   # the yes/no questions (a stray yes is ignored, as it always was)
var debug: DebugTools   # O3b b3: the lab's debug tools (the tests and F1), scripts/debug/debug_tools.gd
var interacts: Interacts = Interacts.new()   # what X does outdoors, in order; GameSession registers the handlers (O3b b1)
var actions: Actions = Actions.new()            # D3: the one action language; each owner registers its verbs (O3a a3)
# Phase 4, step 5: the shops, and the one the ranger is inside ("" outdoors
# in town). Inside a shop the ranger stands at interior_pos in its room.
var shops: Shops
var mb: MooseBeaver          # Phase 7d: Moose & Beaver's own parts
var wardrobe: Wardrobe
var town_inside: String = ""
# Phase 4b, a life there: heart events and romance, Esme's readings, the
# festivals, the station as a home, and the garden.
var life: HeartEvents
var fortune: Fortune
var festivals: Festivals
var home: Home
var garden: Garden
# Phase 5a, out in the woods: the animals, the field guide, and a pet.
var wildlife: Wildlife
var pet: Pet
# Phase 5b, Gord and the night: the magical creatures, the moon, auroras.
var creatures: Creatures
var vehicles: Vehicles           # Phase 6a: the canoe, the cart, the toll, the land's seasons
var far: FarSites                # Phase 6b: the far bank's sites, creatures and small things
var year: Year                   # Phase 6c: the mysteries, the homes, status, the review
var regions: Regions             # Region Development Spec: the six areas and their new sites
var wellbeing: Wellbeing         # Phase 7: A full life, Body, Mind and Heart, the week and its day off
var pastimes: Pastimes           # Phase 7b: quiet activities, books, hobbies, the evening journal
var people: People               # Phase 7c: kindness both ways, invitations, letters, the season and the year
var shelter_homes: Dictionary = {}   # Phase 6c: shelter id -> its Home, furnished like the station
var walking_slow: bool = false       # Shift: quieter, and animals let you nearer
## 0.10.29 (tracker #141, #143): a sign over someone's head is heard before a
## gift is given: person -> the day a sign was talked through first.


## Every game made, weakly, so the test runner can let them go (0.10.0):
## the signal links a game makes to its own parts keep it alive otherwise,
## about 24 MB a game, and a full test run ran out of memory.
static var _made: Array = []


## Cuts every signal link on this game and its parts, so it can be freed.
## Only for games that are finished with (the test runner's).
func release() -> void:
	for p: Dictionary in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = get(p["name"])
		if v is Object and is_instance_valid(v):
			_cut_links(v)
	_cut_links(self)
	# The condition heads hold the session too (O3a a1).
	conditions.clear()
	actions.clear()
	interacts.clear()
	choices.clear()
	lists.clear()
	confirms.clear()
	debug.let_go()


static func _cut_links(o: Object) -> void:
	for sig: Dictionary in o.get_signal_list():
		for c: Dictionary in o.get_signal_connection_list(sig["name"]):
			o.disconnect(sig["name"], c["callable"])


## Lets go of every game made so far.
static func release_all() -> void:
	for w: WeakRef in _made:
		var g: GameSession = w.get_ref()
		if g != null:
			g.release()
	_made.clear()


func _init(tuning_path: String = Tuning.DEFAULT_PATH, content_dir: String = ContentDB.CONTENT_DIR, world_dir: String = WorldData.WORLD_DIR) -> void:
	_made.append(weakref(self))
	tuning = Tuning.new(tuning_path)
	content = ContentDB.new(content_dir)
	world = WorldData.new(world_dir)
	clock = GameClock.new(tuning)
	weather = WeatherSystem.new(tuning, content)
	needs = Needs.new(tuning)
	backpack = Inventory.new(content, tuning.integer("storage.backpack_slots"))
	structures = Structures.new(content, tuning)
	map = MapState.new(world.width, world.height, world.explorable_mask(), world.chunk_size)
	for r: Dictionary in content.rows("structures"):
		interiors[r["id"]] = InteriorLayout.new(r)
	forage = Forage.new(content, tuning, world, self)
	skills = Skills.new(content, tuning, self)
	land = Land.new(self)
	travel = TrailTravel.new(self)
	crafting = Crafting.new(self)
	signs = Signs.new(self)
	sites = Sites.new(self)
	finds = Finds.new(self)
	surveys = Surveys.new(self)
	camping = Camping.new(self)
	ground = Ground.new(self)
	visit = TownVisit.new(self)
	boards = Boards.new(self)
	hands = Hands.new(self)
	park_work = ParkWork.new(self)
	home_life = HomeLife.new(self)
	rest = Rest.new(self)
	_make_park_and_jobs()


## The park's systems, the jobs and the townsfolk's ledgers, with their links.
func _make_park_and_jobs() -> void:
	skills.levelled.connect(skills._on_skill_level)
	skills.specs_changed.connect(skills._apply_skills)
	backpack.changed.connect(func() -> void:
		if not crafting._hold_ideas and not _loading:
			crafting._check_ideas())
	clock.step_passed.connect(_on_step)
	clock.day_started.connect(_on_day_started)
	clock.day_end_reached.connect(_on_day_end)
	needs.ran_out.connect(_on_ran_out)
	park = Park.new(self)
	gate_camp = GateCamp.new(self)
	food = Food.new(self)
	land_changed.connect(func(_t: Vector2i) -> void:
		park.net.mark_dirty()
		sites.reach_changed())
	land.tree_changed.connect(func(_t: Vector2i) -> void: sites.reach_changed())
	park.note.connect(func(text: String) -> void: message.emit(text))
	guide = Guide.new(self)
	first = FirstDays.new(self)
	jobs = Jobs.new(self)
	favors = Favors.new(self)
	talking = Talking.new(self)
	convo = Convo.new(self)
	ledger = TownLedger.new(self)
	weird = Weird.new(self)
	quill = Bookshop.new(self)
	archive = Archive.new(self)
	land_changed.connect(func(_t: Vector2i) -> void: jobs.mark_dirty())
	land.tree_changed.connect(func(_t: Vector2i) -> void: jobs.mark_dirty())
	backpack.changed.connect(func() -> void: jobs.mark_dirty())
	# The small things jobs ask about indoors stand in their rooms like furniture.
	for id: String in jobs.spot_ids():
		var sp := jobs.spot_row(id)
		if str(sp["where"]) != "outdoor" and not sp.has("furniture") and interiors.has(sp["where"]):
			(interiors[sp["where"]] as InteriorLayout).furniture.append({"id": id, "kind": "job_spot", "pos": sp["pos"], "size": sp["size"], "sprite": sp["sprite"]})
	jobs.spots_changed.connect(_refresh_spot_rooms)
	_make_town_and_world()


## The town, the home and the living park, the far bank, the year and the regions.
func _make_town_and_world() -> void:
	town = Town.new(self)
	shops = Shops.new(self)
	place = Place.new(self)   # its map registry reads the world, the buildings and the town's rooms
	mb = MooseBeaver.new(self)
	wardrobe = Wardrobe.new(content)
	clock.day_started.connect(func(_d: int, _s: int, _y: int) -> void: town.clear_people())
	life = HeartEvents.new(self)
	life.scene_started.connect(func(id: String) -> void: scene_started.emit(id))
	fortune = Fortune.new(self)
	festivals = Festivals.new(self)
	home = Home.new(self)
	for sh: String in Year.SHELTERS:
		shelter_homes[sh] = Home.new(self, sh)
	garden = Garden.new(self)
	wildlife = Wildlife.new(self)
	pet = Pet.new(self)
	creatures = Creatures.new(self)
	vehicles = Vehicles.new(self)
	far = FarSites.new(self)
	far.apply_solid()
	year = Year.new(self)
	regions = Regions.new(self)
	regions.apply_solid()
	# The journal pages' glints and the station's loose floorboard stand in
	# their rooms like the jobs' small things.
	for pc: Dictionary in year.room_pieces():
		if interiors.has(pc["room"]):
			(interiors[pc["room"]] as InteriorLayout).furniture.append(pc["row"])
	_make_life_and_wire()


## Phase 7's systems, then the links between systems and the registries.
func _make_life_and_wire() -> void:
	areas = Areas.new(self)
	wellbeing = Wellbeing.new(self)
	pastimes = Pastimes.new(self)
	people = People.new(self)
	location_changed.connect(func(loc: String) -> void: first.on_location(loc))
	# 0.10.28 (tracker #138, #142): a new place is checked against the jobs
	# at once, so "you're here" comes before anyone starts talking.
	location_changed.connect(func(_l: String) -> void: jobs.mark_dirty())
	town_changed.connect(func(_b: bool) -> void: jobs.mark_dirty())
	location_changed.connect(func(loc: String) -> void:
		var l := people.on_location(loc)
		if l != "":
			message.emit.call_deferred(l))
	clock.hour_passed.connect(_on_hour_wellbeing)
	set_ranger_name("")
	jobs.job_done.connect(func(key: String) -> void: creatures.on_job_done(key))
	jobs.job_done.connect(home_life._on_job_done_7b)
	jobs.job_done.connect(talking._on_favor_done)
	jobs.job_done.connect(func(key: String) -> void: first.on_job_done(key))
	_register_conditions()
	jobs.register_actions(actions)
	for o: Object in [talking, visit, quill]:
		o.call("register_actions", actions)
	hands._register_interacts()
	for o: Object in [boards, home_life, park_work, hands, rest, sites, signs, visit, talking, creatures, far, regions, year]:
		o.call("register_answers")
	debug = DebugTools.new(self)
	_wire_events()


## D3: the condition heads. Each system registers its own; the session
## registers the ones it still owns (the sites, rumors and finds it keeps,
## the clock, the weather and the map).
func _register_conditions() -> void:
	var c := conditions
	c.register("always", "session", func(_a: String) -> bool: return true)
	c.register("new_game", "session", func(_a: String) -> bool: return true)
	c.register("never", "session", func(_a: String) -> bool: return false)
	c.register("site_found", "session", func(a: String) -> bool: return sites.sites_found.has(a))
	c.register("site_open", "session", func(a: String) -> bool: return sites.sites_open.has(a))
	c.register("site_mapped", "session", func(a: String) -> bool: return map.is_landmark_mapped(str(content.row("sites", a)["landmark"])))
	c.register("landmark_mapped", "session", func(a: String) -> bool: return map.is_landmark_mapped(a))
	# Talk's old "site_found" on a landmark: mapped, or its site open.
	c.register("landmark_known", "session", func(a: String) -> bool: return sites.sites_open.has(a) or map.is_landmark_mapped(a))
	c.register("rumor", "session", func(a: String) -> bool: return rumors.has(a))
	c.register("find", "session", func(a: String) -> bool: return finds.finds_found.has(a))
	c.register("town_open", "session", func(_a: String) -> bool: return town_open)
	c.register("season", "session", func(a: String) -> bool: return clock.season_name() == a)
	c.register("season_day_from", "session", func(a: String) -> bool: return clock.day >= int(a))
	c.register("season_day_to", "session", func(a: String) -> bool: return clock.day <= int(a))
	c.register("day_at_least", "session", func(a: String) -> bool: return clock.absolute_day() + 1 >= int(a))   # day 1 is the first day
	c.register("time", "session", func(a: String) -> bool:
		var ab := a.split("-")
		return clock.minute >= int(ab[0]) and clock.minute <= int(ab[1]))
	c.register("morning", "session", func(_a: String) -> bool: return clock.minute < tuning.integer("time.noon_minute"))
	c.register("weather", "session", func(a: String) -> bool: return current_weather() == a)
	c.register("dry", "session", func(_a: String) -> bool: return not (tuning.value("weather.wet") as Array).has(current_weather()))
	for sys: Object in [jobs, first, town, talking, weird, pastimes, creatures, far, life, festivals]:
		sys.call("register_conditions", c)


## The events log's listeners (Player Bot Spec, Stage 1).
func _wire_events() -> void:
	location_changed.connect(func(loc: String) -> void: log_event("travel", loc))
	town_changed.connect(func(b: bool) -> void: log_event("travel", "town" if b else "park"))
	area_entered.connect(func(a: String) -> void: log_event("area", a))
	jobs.job_added.connect(func(k: String, src: String) -> void: log_event("job_offered", "%s (%s)" % [k, src]))
	jobs.step_done.connect(func(k: String, i: int) -> void: log_event("step_done", "%s #%d" % [k, i]))
	jobs.job_done.connect(func(k: String) -> void: log_event("job_done", k))
	townsperson_spoke.connect(func(t: Dictionary) -> void: log_event("talk", str(t.get("person", t.get("name", "")))))
	choice_requested.connect(func(k: String, _t: String, _o: Array) -> void: log_event("choice_shown", k))
	saved.connect(func(ok: bool) -> void: log_event("save", "ok" if ok else "failed"))
	rest.collapsed.connect(func(_t: String) -> void: log_event("collapse", rest.last_collapse_cause))
	day_began.connect(func() -> void: log_event("day", "%s day %d" % [clock.season_name(), clock.day]))


## Adds one event to the log: {t: "d<day> hh:mm", kind, detail}.
func log_event(kind: String, detail: String = "") -> void:
	var day := clock.absolute_day() if clock != null else 0
	var m := clock.minute if clock != null else 0
	events.append({"t": "d%d %02d:%02d" % [day, m / 60, m % 60], "kind": kind, "detail": detail})
	if events.size() > EVENTS_MAX:
		events = events.slice(events.size() - EVENTS_MAX)


# --- starting and loading ---------------------------------------------------

func new_game(new_seed: int = -1) -> void:
	if new_seed < 0:
		new_seed = randi()
	seed_value = new_seed
	facts.clear()
	clock.set_date(1, 0, 1)
	clock.set_minute(tuning.integer("time.day_start_minute"))
	weather.new_game(seed_value, clock.absolute_day())
	needs.refill()
	_loading = true
	crafting.pack_from_dict({})
	backpack.clear()
	_loading = false
	# Mapping needs only the map and compass (tracker #76: no pencil).
	for item in ["hammer", "lantern", "map", "compass"]:
		backpack.add(item)
	structures.place_found_supplies(seed_value)
	structures.restock_shelves()
	for n: String in ["wildlife", "pet", "creatures"]:
		(get(n) as Object).call("from_dict", {})
	_start(["vehicles", "far", "year", "regions"])
	areas.from_dict({})
	set_ranger_name("")
	_new_ranger()
	_new_land()
	_start(["gate_camp", "food", "park"])
	travel.visits_from_dict({})
	ground.piles_from_list([])
	weather.check_change(clock.minute)
	_start(["first", "jobs", "favors", "talking", "convo", "ledger", "weird", "quill",
		"archive", "town", "shops", "mb", "wardrobe"])
	dressed()
	town_inside = ""
	in_town = false
	town_pos = town.entry
	town_open = false
	_start(["life", "fortune", "festivals", "home"])
	for sh: String in shelter_homes:
		(shelter_homes[sh] as Home).new_game()
	_start(["garden", "wellbeing", "pastimes", "people"])
	home_life._after_home()


## Each named system starts a new game, in the order given.
func _start(names: Array) -> void:
	for n: String in names:
		(get(n) as Object).call("new_game")


## A new game's ranger: at the station door, the ground round it mapped.
func _new_ranger() -> void:
	map.wipe()
	# The ground around the station starts mapped, so home is never lost.
	map.reveal_circle(door_front("ranger_station"), tuning.num("map.home_reveal_radius"))
	location = ""
	outdoor_pos = world.spawn("station")
	facing = FACING_DOWN
	selected_slot = 0
	surveys.stop()
	_last_tile = Vector2i(-9999, -9999)


## A new game's land and the ranger's outdoor things: nothing felled, found,
## known or set down yet.
func _new_land() -> void:
	camping.camp_from_dict({})
	land.chopped_from_list([])
	rumors = {}
	notes_read = {}
	sites.sites_from_dict({})
	finds.finds_from_list([])
	forage.start(seed_value)
	skills.reset()
	crafting.recipes_from_dict({})
	pending_wake = []
	wake_offer = false
	forage.calm_sensing()
	land._reset_land()
	finds._apply_seasons()
	sites.reach_changed()
	crafting.boxes_from_list([])


## Rooms hide the small job things once they are done and gone.
func _refresh_spot_rooms() -> void:
	for id: String in interiors:
		var layout: InteriorLayout = interiors[id]
		layout.hidden = {}
		for f: Dictionary in layout.furniture:
			if str(f["kind"]) == "job_spot" and not jobs.spot_shown(str(f["id"])):
				layout.hidden[str(f["id"])] = true
			elif year != null and str(f["kind"]) == "page" and not year.page_shown(int(f["page"])):
				layout.hidden[str(f["id"])] = true
			elif year != null and str(f["kind"]) == "floorboard" and not year.floorboard_shown():
				layout.hidden[str(f["id"])] = true


## The systems that save and load themselves whole, as save key -> field.
## The rest of the save is in to_dict below; the order things load in is
## from_dict's.
const SAVED_PARTS := {
	"clock": "clock", "weather": "weather", "town": "town", "shops": "shops", "moose_beaver": "mb",
	"wardrobe": "wardrobe", "needs": "needs", "structures": "structures", "map": "map", "park": "park",
	"facts": "facts", "jobs2": "jobs", "first_days": "first", "favors": "favors",
	"talking": "talking", "convo": "convo", "ledger": "ledger", "weird": "weird",
	"quill": "quill", "gate_camp": "gate_camp", "food": "food", "archive": "archive", "life": "life",
	"fortune": "fortune", "festivals": "festivals", "home": "home", "garden": "garden",
	"wildlife": "wildlife", "pet": "pet", "creatures": "creatures", "vehicles": "vehicles", "far": "far",
	"year": "year", "regions": "regions", "wellbeing": "wellbeing", "pastimes": "pastimes",
	"people": "people", "areas": "areas",
}


## The save (version 2's layout): each system's own part under its key.
func to_dict() -> Dictionary:
	var d := {
		"seed": seed_value,
		"ranger": _ranger_to_dict(),
		"backpack": backpack.to_array(),
		"camp": camping.camp_to_dict(),
		"chopped": land.chopped_to_list(),
		"rumors": rumors.keys(),
		"notes_read": notes_read.keys(),
		"sites": sites.sites_to_dict(),
		"finds": finds.finds_to_list(),
		"land": land.land_to_dict(),
		"living": _living_to_dict(),
		"visits": travel.visits_to_dict(),
		"shelter_homes": home_life._shelter_homes_dict(),
		"ranger_name": ranger_name,
		"bench_boxes": crafting.boxes_to_list(),
		"piles": ground.piles_to_list(),
	}
	for key: String in SAVED_PARTS:
		d[key] = (get(SAVED_PARTS[key]) as Object).call("to_dict")
	# Version 2's layout (until O5): the Talk owner's meeting people and slow
	# time keep their own blocks (O4b b3 folded their files into it).
	d["meet"] = talking.meet_to_dict()
	d["slow"] = talking.slow_to_dict()
	return d


## Where the ranger is: GameSession's own part of the save.
func _ranger_to_dict() -> Dictionary:
	return {
		"outdoor_pos": [outdoor_pos.x, outdoor_pos.y],
		"interior_pos": [interior_pos.x, interior_pos.y],
		"location": location,
		"facing": facing,
		"selected_slot": selected_slot,
		"in_town": in_town,
		"town_open": town_open,
		"town_pos": [town_pos.x, town_pos.y],
		"town_inside": town_inside,
	}


## The save's "living" block: foraging, skills, crafting and the wake list.
func _living_to_dict() -> Dictionary:
	var lv := {"forage": forage.to_dict(), "skills": skills.to_dict(), "wake": pending_wake.duplicate(true)}
	lv.merge(crafting.living_to_dict())
	return lv


## Loads a save, each system its own part, in the order they need.
func from_dict(d: Dictionary) -> void:
	seed_value = int(d["seed"])
	facts.from_dict(d.get("facts", {}))   # first: the systems' loads read it
	clock.from_dict(d["clock"])
	weather.from_dict(d["weather"])
	_ranger_from_dict(d)
	needs.from_dict(d["needs"])
	_land_from_dict(d)
	# Gate Campground: a save from before has a full woodpile and the pad ready to build.
	# More Food: a save from before has nothing on its way.
	_load(d, ["gate_camp", "food", "park"])
	sites.reach_changed()
	travel.visits_from_dict(d.get("visits", {}))
	crafting.boxes_from_list(d.get("bench_boxes", []))
	ground.piles_from_list(d.get("piles", []))
	surveys.stop()
	_last_tile = Vector2i(-9999, -9999)
	weather.check_change(clock.minute)
	_people_from_dict(d)
	_world_from_dict(d)


## Each named part loads from the save ({} when an older save has none).
func _load(d: Dictionary, keys: Array) -> void:
	for key: String in keys:
		(get(SAVED_PARTS[key]) as Object).call("from_dict", d.get(key, {}))


## Where the ranger is, and the town the ranger may be in.
func _ranger_from_dict(d: Dictionary) -> void:
	var r: Dictionary = d["ranger"]
	outdoor_pos = Vector2(float(r["outdoor_pos"][0]), float(r["outdoor_pos"][1]))
	interior_pos = Vector2(float(r["interior_pos"][0]), float(r["interior_pos"][1]))
	location = r["location"]
	# A room's layout can change between versions: never load into a wall.
	if interiors.has(location):
		var layout: InteriorLayout = interiors[location]
		if layout.is_solid(Vector2i(floori(interior_pos.x), floori(interior_pos.y))):
			interior_pos = layout.entry
		interior_pos = clear_spot(layout, interior_pos)
	facing = int(r["facing"])
	selected_slot = int(r["selected_slot"])
	# Phase 4: a save from before the town has none of it.
	town.from_dict(d.get("town", {}))
	in_town = bool(r.get("in_town", false))
	# 0.10.29 (tracker #142): a save from passing out in town had the ranger
	# both in town and in a park bed; the bed wins.
	if in_town and location != "":
		in_town = false
		town_inside = ""
	# A save from before 0.6.7 found the road already open.
	town_open = bool(r.get("town_open", true)) or in_town
	var tp: Array = r.get("town_pos", [town.entry.x, town.entry.y])
	town_pos = Vector2(float(tp[0]), float(tp[1]))
	if in_town and town.is_solid(Vector2i(floori(town_pos.x), floori(town_pos.y))):
		town_pos = town.entry
	_load(d, ["shops", "moose_beaver", "wardrobe"])
	dressed()
	town_inside = str(r.get("town_inside", ""))
	if not in_town or not shops.has_room(town_inside):
		town_inside = ""
	elif (shops.rooms[town_inside] as InteriorLayout).is_solid(Vector2i(floori(interior_pos.x), floori(interior_pos.y))):
		interior_pos = (shops.rooms[town_inside] as InteriorLayout).entry


## The pack, the buildings, the map and the land, with what the ranger
## knows and has found. Phase 2b state: a phase 2a save has none, and starts
## at level 0 with the starting recipes and no ideas.
func _land_from_dict(d: Dictionary) -> void:
	var lv: Dictionary = d.get("living", {})
	_loading = true
	crafting.pack_from_dict(lv)
	backpack.from_array(d["backpack"])
	# The pencil is gone (tracker #76): an old save's frees its slot.
	backpack.remove("pencil", backpack.count("pencil"))
	_loading = false
	structures.from_dict(d["structures"])
	map.from_dict(d["map"])
	# Added after the first phase one saves; older saves simply have none.
	camping.camp_from_dict(d.get("camp", {}))
	land.chopped_from_list(d.get("chopped", []))
	rumors = {}
	for id: String in d.get("rumors", []):
		rumors[id] = true
	notes_read = {}
	for id: String in d.get("notes_read", []):
		notes_read[id] = true
	land.land_from_dict(d.get("land", {}))
	sites.sites_from_dict(d.get("sites", {}))
	finds.finds_from_list(d.get("finds", []))
	forage.from_dict(lv.get("forage", {}), seed_value)
	skills.from_dict(lv.get("skills", {}))
	crafting.recipes_from_dict(lv)
	pending_wake = []
	for e: Variant in lv.get("wake", []):
		pending_wake.append([str(e[0]), int(e[1])])
	wake_offer = false
	forage.calm_sensing()
	finds._apply_seasons()


## The Talk owner's part of a save, with its meeting people ("meet") and slow
## time ("slow"), which version 2's layout keeps in blocks of their own.
static func _talk_part(d: Dictionary) -> Dictionary:
	var t: Dictionary = (d.get("talking", {}) as Dictionary).duplicate()
	for part: String in ["meet", "slow"]:
		if not t.has(part):
			t[part] = d.get(part, {})
	return t


## The jobs and the townsfolk. Saves from before the jobs rebuild have no
## jobs: they are worked out from the world, and those already done are
## finished and paid.
func _people_from_dict(d: Dictionary) -> void:
	first.from_dict(d.get("first_days", {}))
	jobs.from_dict(d.get("jobs2", {}), not d.has("jobs2"))
	park_work._hand_back_unasked()
	_load(d, ["favors", "convo"])
	var talk := _talk_part(d)
	ledger.from_dict(d.get("ledger", {}), (talk["slow"] as Dictionary).get("plans", []), d)
	talking.from_dict(talk)
	for p: String in talking.legacy_thanks:
		ledger.owe_thanks(p)
	# Hester and Books: a save from before has her at 0 hearts and no research.
	# Phase 4b: a save from before has none of it.
	_load(d, ["weird", "quill", "archive", "life", "fortune", "festivals"])
	if festivals.active != "" and not (in_town and festivals.on_now()):
		festivals.end_active()
	home.from_dict(d.get("home", {}))
	var shd: Dictionary = d.get("shelter_homes", {})
	for sh: String in shelter_homes:
		(shelter_homes[sh] as Home).from_dict(shd.get(sh, {}))


## The living park, the far bank, the year and the regions; then the
## checks that need everything loaded.
func _world_from_dict(d: Dictionary) -> void:
	_load(d, ["garden", "wildlife", "pet", "creatures", "vehicles", "far", "year"])
	year.catch_up()
	_load(d, ["regions"])
	jobs.sync_blocks()
	# 0.10.54 (#167): areas are walled off; a save left standing in one not
	# yet reached wakes at the station instead of shut in.
	if location == "" and regions.walled_off(outdoor_pos):
		outdoor_pos = world.spawn("station")
		message.emit.call_deferred(content.text("rg_walled_back"))
	_refresh_spot_rooms()
	# Phase 7: a save from before has none of it, and plays Just the job.
	_load(d, ["areas", "wellbeing", "pastimes", "people"])
	set_ranger_name(str(d.get("ranger_name", "")))
	home_life._after_home()
	if location == Home.STATION and (interiors[location] as InteriorLayout).is_solid(Vector2i(floori(interior_pos.x), floori(interior_pos.y))):
		interior_pos = clear_spot(interiors[location], (interiors[location] as InteriorLayout).entry)
	if home.rearranged:
		message.emit.call_deferred(content.text("home_rearranged"))
	# Talking and Favors, stage 1: an older save's stuck favors are mended.
	favors.repair()


func save_game() -> bool:
	jobs.update(true)
	var ok := SaveSystem.write(save_path, to_dict())
	if ok:
		save_count += 1
	saved.emit(ok)
	return ok


## Loads the save. Returns "" on success or the text id of the problem.
func load_game() -> String:
	var res := SaveSystem.read(save_path, {"size": Vector2i(world.width, world.height), "ring_one_offset": world.ring_one_offset()})
	if not res["ok"]:
		return res["error"]
	from_dict(res["data"])
	return ""


# --- facts about the moment -------------------------------------------------

func is_indoors() -> bool:
	return location != ""


## Where a line on screen belongs (0.10.28): a waiting line is let go once
## the ranger is somewhere else. The town's street, a town room, a park
## room, or the park outdoors.
func message_place() -> String:
	if in_town:
		return "town:" + (town_inside if town_inside != "" else "street")
	return location if location != "" else "park"


## A line for the message feed. The systems that moved out of the session
## (O3b b4) say things through this rather than sending its signal.
func tell(text: String) -> void:
	message.emit(text)


## The land changed at a tile: the views, the trail network and the jobs
## look again (for the systems that moved out, as tell is).
func land_changed_at(tile: Vector2i) -> void:
	land_changed.emit(tile)


## Asks the ranger to pick one: the choice screen opens.
func ask_choice(kind: String, title: String, options: Array) -> void:
	choice_requested.emit(kind, title, options)


## Opens a box's storage screen.
func open_storage(title: String, inventory: Inventory) -> void:
	storage_opened.emit(title, inventory)


## A found thing's note, shown to be read.
func show_note(text: String) -> void:
	note_read.emit(text)


## The room the ranger is in was changed (a kit set up): it redraws.
func room_changed() -> void:
	location_changed.emit(location)


## Asks the ranger to confirm something (a yes/no sheet).
func ask_confirm(kind: String, text: String) -> void:
	confirm_requested.emit(kind, text)


## Opens a list sheet of things to pick from.
func ask_list(kind: String, title: String, options: Array) -> void:
	list_requested.emit(kind, title, options)


## A townsperson (or a creature who talks) says something.
func speak(talk: Dictionary) -> void:
	townsperson_spoke.emit(talk)


## A tool landed on a tile: the world shows the hit.
func tool_hit(tool: String, tile: Vector2i, kind: String) -> void:
	tool_landed.emit(tool, tile, kind)


## The radio's lines are heard.
func hear_radio(lines: PackedStringArray) -> void:
	radio_heard.emit(lines)


## The workbench sheet opens.
func open_bench() -> void:
	workbench_opened.emit()


## The cooking sheet opens.
func open_cooking() -> void:
	cooking_opened.emit()


## The small "+1" over a thing picked up.
func pickup_shown(item: String, n: int) -> void:
	pickup_toast.emit(item, n)


## The ranger raised a hand.
func raised_hand() -> void:
	waved.emit()


## A fortune reading opens.
func show_fortune(reading: Dictionary) -> void:
	fortune_read.emit(reading)


## A photo was taken through the lens.
func photo(result: Dictionary) -> void:
	photo_taken.emit(result)


## The binoculars went up or down.
func binoculars(on: bool) -> void:
	binoculars_changed.emit(on)


## The ranger changed clothes.
func dressed() -> void:
	clothes_changed.emit()


## The ranger went into town (true) or out of it (false).
func town_moved(in_town_now: bool) -> void:
	town_changed.emit(in_town_now)


## The game's minute counted from the first day, for how long a line waited.
func message_minute() -> int:
	return clock.absolute_day() * 1440 + clock.minute


## Inside one of Humdrum's shops (Phase 4, step 5).
func in_town_room() -> bool:
	return in_town and town_inside != ""


## A room's layout, park or town, or null.
func room_layout(id: String) -> InteriorLayout:
	if shops.has_room(id):
		return shops.rooms[id]
	return interiors.get(id)


## A room's drawing row (floor, walls, decor), park or town.
func room_inside(id: String) -> Dictionary:
	if shops.has_room(id):
		return shops.inside_row(id)
	if id == Home.STATION:
		return home.inside_row()
	if shelter_homes.has(id):
		return (shelter_homes[id] as Home).inside_row()
	return content.row("structures", id)["interior"]


func ranger_pos() -> Vector2:
	if in_town:
		return interior_pos if town_inside != "" else town_pos
	return interior_pos if is_indoors() else outdoor_pos


func ranger_tile() -> Vector2i:
	var p := outdoor_pos
	return Vector2i(floori(p.x), floori(p.y))


func current_weather() -> String:
	return weather.current(clock.minute)


func weather_row() -> Dictionary:
	return weather.current_row(clock.minute)


## The weather symbol to show: a weather's night symbol after dark, if it has one.
func weather_icon() -> String:
	var row := weather_row()
	if is_night() and row.has("night_icon"):
		return row["night_icon"]
	return row["icon"]


func is_night() -> bool:
	return Daylight.is_night(tuning, clock.season_name(), clock.minute)


func ground_here() -> String:
	if is_indoors():
		return "indoors"
	return world.ground_at(ranger_tile())


## On trail, or on boardwalk the ranger laid (which counts as trail).
func on_trail() -> bool:
	return not is_indoors() and (world.ground_at(ranger_tile()) == "trail" or land.boardwalk.has(ranger_tile()))


func on_outlook() -> bool:
	if is_indoors():
		return false
	var c: Array = world.meta["outlook_center"]
	return outdoor_pos.distance_to(Vector2(float(c[0]), float(c[1]))) <= tuning.num("map.outlook_reach_tiles")


func selected_item() -> String:
	return backpack.item_at(selected_slot)


## The family of an item: a tool and its refitted versions share one.
func family_of(item: String) -> String:
	if item == "":
		return ""
	return str(content.row("items", item).get("family", item))


## The magical ingredient a refitted tool holds, or "".
func refit_of(item: String) -> String:
	if item == "":
		return ""
	return str(content.row("items", item).get("refit", ""))


## The ranger's tool of a family in the backpack (the first one), or "".
func tool_in_pack(family: String) -> String:
	var i := backpack.find_family(family)
	return backpack.item_at(i) if i >= 0 else ""


func lantern_lit() -> bool:
	return family_of(selected_item()) == "lantern"


## How far the held lantern lights, in tiles.
func lantern_radius() -> float:
	var add := pet.lantern_add() if pet != null else 0.0
	if refit_of(selected_item()) == "glowcap":
		return tuning.num("refits.glowcap_lantern_radius") + add
	return tuning.num("light.lantern_radius_tiles") + add


## The three marker rules: on revealed ground, weather that allows it, and
## daytime or on a trail. The true compass keeps the marker at night and in
## fog, off the trail too; only the weathers tuned for it hide it.
func marker_visible() -> bool:
	if is_indoors():
		return map.is_revealed(door_tile_of(location))
	if not map.is_revealed(ranger_tile()):
		return false
	if refit_of(tool_in_pack("compass")) == "lodestone_sliver":
		return not (tuning.value("refits.true_compass_hidden_by") as Array).has(current_weather())
	if bool(weather_row().get("hides_marker", false)):
		return false
	return not is_night() or on_trail() or signs.near_marker()


func speed_tiles_per_second() -> float:
	var s := tuning.num("movement.trail_speed_tiles") * (1.0 + shops.speed_boost())
	if is_indoors() or in_town_room():
		s *= float(tuning.value("movement.ground_speed.grass"))
	else:
		var g := ground_here()
		var table: Dictionary = tuning.value("movement.ground_speed")
		var gs := float(table.get(g, 1.0))
		if g == "tall_grass" and skills.flag("tall_grass_unslowed"):
			gs = float(table.get("grass", 1.0))
		# Waterproof boots: no slowdown wading shallows or crossing bog.
		if (g == "shallows" or g == "bog") and wardrobe.has_effect("wade"):
			gs = float(table.get("grass", 1.0))
		s *= gs
		if not on_trail():
			s *= skills.value("offtrail_speed", 1.0)
		s *= float(weather_row().get("speed", 1.0))
	if needs.is_exhausted():
		s *= tuning.num("movement.exhausted_speed")
	return s * wardrobe.speed_factor()


# --- each frame ---------------------------------------------------------------

func process(real_delta: float) -> void:
	var mended := favors.take_repair_note()
	if mended != "":
		message.emit(mended)
	quill.update(real_delta)
	food.update()
	convo.update(real_delta)
	if in_town:
		weird.update(real_delta)
	else:
		talking.update(real_delta)
		var tr := talking.update_trip()
		if tr == "TRIP_SCENE":
			talking._spend_beat(str(talking.scene["person"]))
		elif tr != "":
			message.emit(tr)
	# 0.10.17 (tracker #113): time runs on at a festival too.
	clock.process(real_delta)
	park.advance_to(park_minute())
	jobs.process(real_delta)
	shops.process()
	if in_town:
		town.update(real_delta)
		# Closing time: the keeper sees the ranger out. In a house, when it
		# gets late or nobody is home any more.
		if town_inside != "" and not town.is_open(town_inside) and not town.can_visit(town_inside) and not town.plan_here(town_inside) and not (town_inside == Bookshop.PLACE and quill.after_hours_ok()):
			var home := str(content.row("town_places", town_inside)["kind"]) == "home"
			var k := town.residents(town_inside)[0] if home else shops.keeper(town_inside)
			visit.leave_town_room()
			message.emit(content.text("town_home_late" if home else "town_closing", {"keeper": shops.first_name(k)}))
		festivals.update()
	life.check(real_delta)
	wildlife.update(real_delta)
	pet.update(real_delta)
	creatures.update(real_delta)
	far.update(real_delta)
	year.update(real_delta)
	vehicles.update()
	if not is_indoors() and not in_town:
		var seen := park.spot_oddballs(outdoor_pos, tuning.num("visitors.oddball_seen_reach"))
		if seen != "":
			message.emit(content.text("msg_oddball_seen", {"name": content.text("oddball_name_" + seen).to_lower(), "n": park.oddballs_seen.size(), "of": content.rows("oddballs").size()}))
	var walked_into := areas.update()
	if walked_into != "":
		area_entered.emit(walked_into)


## The clock's minute with the part of the current ten minutes gone by, so
## visitors walk smoothly between the clock's steps.
func park_minute() -> float:
	if clock.paused or clock.is_day_over():
		return float(clock.minute)
	var k := clampf(clock._accum / tuning.num("time.real_seconds_per_step"), 0.0, 0.999)
	return float(clock.minute) + k * clock.step_minutes()


## Moves the ranger by an input direction for real_delta seconds.
func move(direction: Vector2, real_delta: float) -> void:
	moving = direction.length() > 0.01
	if not moving:
		return
	var dir := direction.normalized()
	if absf(dir.x) > absf(dir.y):
		facing = FACING_RIGHT if dir.x > 0.0 else FACING_LEFT
	else:
		facing = FACING_DOWN if dir.y > 0.0 else FACING_UP
	if surveys.survey_steps_left > 0:
		surveys._cancel_survey()
	var box_arr: Array = tuning.value("movement.ranger_box_tiles")
	var box := Vector2(float(box_arr[0]), float(box_arr[1]))
	var motion := dir * speed_tiles_per_second() * real_delta * (tuning.num("wildlife.slow_walk_speed") if walking_slow else 1.0)
	if _move_off_the_park(motion, box):
		return
	# Phase 6a: in the canoe or the cart, the vehicle's speed and ground.
	if vehicles.riding != "":
		var vm := dir * vehicles.speed(dir) * real_delta
		var was := outdoor_pos
		outdoor_pos = Mover.move(outdoor_pos, vm, box, vehicles.blocks)
		if wellbeing.turns_back(was, outdoor_pos):
			outdoor_pos = was
			home_life._say_turn_back()
			return
		_walked_this_step += was.distance_to(outdoor_pos)
		_update_trace()
		return
	_walk_outdoors(dir, motion, box)


## Walking in a town room, the town street or a park building. True when
## the ranger is in one of them (the step is taken there).
func _move_off_the_park(motion: Vector2, box: Vector2) -> bool:
	if in_town_room():
		var room: InteriorLayout = shops.rooms[town_inside]
		interior_pos = Mover.move(interior_pos, motion, box, room.is_solid)
		if Vector2i(floori(interior_pos.x), floori(interior_pos.y)) == room.door_tile:
			visit.leave_town_room()
		return true
	if in_town:
		town_pos = Mover.move(town_pos, motion, box, town.is_solid)
		_walked_this_step += motion.length()
		# The park road's end, east: back through the gate.
		if town_pos.x >= town.exit_x:
			visit.leave_town()
		return true
	if is_indoors():
		var layout: InteriorLayout = interiors[location]
		interior_pos = Mover.move(interior_pos, motion, box, layout.is_solid)
		var t := Vector2i(floori(interior_pos.x), floori(interior_pos.y))
		var way_out := layout.door_at(t)
		if way_out != "":
			leave_building(way_out)
		return true
	return false


## Walking outdoors on foot.
func _walk_outdoors(dir: Vector2, motion: Vector2, box: Vector2) -> void:
	var before := outdoor_pos
	outdoor_pos = Mover.move(outdoor_pos, motion, box, world.is_solid)
	# Phase 7: on a day off the park beyond home is closed to the ranger.
	if wellbeing.turns_back(before, outdoor_pos):
		outdoor_pos = before
		home_life._say_turn_back()
		return
	var moved := before.distance_to(outdoor_pos)
	_walked_this_step += moved
	# 0.10.17 (tracker #119): once the ranger has been to town, walking
	# into the park gate goes through it; no X needed.
	if dir.x < -0.5 and town_open and talking.welcomed and visit._at_gate():
		visit.enter_town()
		return
	var tuned_rough: Array = tuning.value("energy.rough_grounds")
	if moved > 0.0 and tuned_rough.has(ground_here()):
		_rough_this_step = true
	_update_trace()


func _on_hour_wellbeing(h: int) -> void:
	if h * 60 == tuning.integer("wellbeing.midday_minute"):
		wellbeing.midday()
	# Phase 7c: late on a hard day, staff send the ranger home.
	if h * 60 == tuning.integer("people.staff_minute"):
		var l := people.staff_line()
		if l != "":
			message.emit(l)


func _update_trace() -> void:
	var t := ranger_tile()
	var visible := marker_visible()
	if t != _last_tile:
		_last_tile = t
		map.record_trace(t, visible)
		# Walking a trail maps a strip either side of it; off the trail the
		# ranger leaves only the trace (Game Bible, Mapping).
		if not is_indoors() and not in_town and on_trail() and not bool(weather_row().get("hides_marker", false)):
			map.reveal_circle(outdoor_pos, tuning.num("map.trail_reveal_radius"))
		sites._look_for_sites()
		finds._watch_for_finds()
		forage._watch_magic()
	if visible and map.has_pending():
		map.flush_pending()


# --- each ten minutes ---------------------------------------------------------

func needs_context() -> Dictionary:
	return {
		"indoors": is_indoors() or in_town_room(),
		"stove_lit": is_indoors() and structures.stove_lit(location),
		"weather": weather_row(),
		"season": clock.season_name(),
		"night": is_night(),
		"walked": _walked_this_step > 0.05 or travel._traveling,
		"rough": _rough_this_step,
		"campfire": camping.near_lit_fire() or camping.near_warm_camp(),
		"clothing": wardrobe.warmth(),
		"rain_half": wardrobe.has_effect("rain_half"),
	}


func _on_step(_minute: int) -> void:
	var step_minutes := clock.step_minutes()
	# 0.10.7 (tracker #87): the rain shell looks after itself.
	var shell := wardrobe.rain_shell_step(current_weather() in ["rain", "storm"])
	if shell != "":
		clothes_changed.emit()
		message.emit(content.text("msg_rain_shell_" + shell))
	var ctx := needs_context()
	needs.set_walk_mult(wellbeing.walk_mult())
	needs.step(ctx)
	wellbeing.on_step(bool(ctx["walked"]), not bool(ctx["indoors"]), needs.is_chilled())
	if location == Home.STATION and home.warmth_bonus() > 0.0:
		needs.add_warmth(home.warmth_bonus())
	if in_town_room() and town.is_open(town_inside):
		jobs.event("help", {"place": town_inside, "n": step_minutes})
	_walked_this_step = 0.0
	_rough_this_step = false
	structures.burn(step_minutes)
	camping.burn(step_minutes)
	weather.check_change(clock.minute)
	surveys.step()
	if not is_indoors():
		_update_trace()
		finds._watch_for_finds()
		travel._watch_visits()
	sites._auto_open_sites()
	rest._check_collapse()


## Passes game time at once, as for an action that takes time.
func pass_minutes(minutes: int) -> void:
	var steps := ceili(float(minutes) / clock.step_minutes())
	for i in steps:
		if clock.is_day_over() or rest._collapsing:
			break
		clock.advance_step()
	park.advance_to(float(clock.minute))


func _on_day_started(_day: int, _season: int, _year: int) -> void:
	# Phase 7: yesterday closes for Body, Mind and Heart, and the week turns
	# (its day off), before the park and the jobs start their day.
	wellbeing.morning()
	pastimes.new_day()
	for l: String in pastimes.morning():
		wellbeing.add_morning_line(l)
	for l: String in people.morning():
		if l != "":
			wellbeing.add_morning_line(l)
	# The park finishes yesterday first, under yesterday's weather.
	park.on_new_day()
	# Yesterday's weather is still in place: remember a wet day for the
	# forage that comes up after rain.
	for w: String in weather.today:
		if ["rain", "storm"].has(w):
			forage.note_wet_day(clock.absolute_day() - 1)
			facts.put("rain_day", clock.absolute_day() - 1)
			break
	weather.roll_day(clock.absolute_day())
	# Phase 3: the supply shelf is stocked by catalog orders, not for free.
	structures.stoves_out()
	camping.put_out()
	land._regrow_trees()
	finds._apply_seasons()
	weather.check_change(clock.minute)
	park.start_day()
	jobs.morning(clock.day == 1)
	favors.morning()
	talking.morning()
	for l: String in talking.plans_morning():
		message.emit(l)
	for l: String in quill.morning():
		wellbeing.add_morning_line(l)
	for l: String in archive.morning():
		wellbeing.add_morning_line(l)
	visit._check_town_opens()
	festivals.end_active()
	life.morning()
	home.morning()
	home_life._after_home()
	garden.morning(int(facts.value("rain_day", -9)) == clock.absolute_day() - 1)
	if garden.thirsty:
		# How to water, and where to get a can if there's none (tracker #125).
		wellbeing.add_morning_line(content.text("garden_thirsty") + " " + content.text("garden_how_water" if hands.owns_item("watering_can") else "garden_get_can"))
	wildlife.morning()
	pet.morning()
	far.morning()
	year.morning()
	regions.morning()
	day_began.emit()


func _on_day_end() -> void:
	rest._check_collapse()


func _on_ran_out(_which: String) -> void:
	pass   # handled in _check_collapse after the change settles


# --- collapse, rescue and sleep ---------------------------------------------


## The nearest point to p where the ranger's whole body is clear of walls and
## furniture: p itself if it is. Waking beside the tower's bed used to leave
## the ranger half inside the radio, unable to take a step (tracker #5).
func clear_spot(layout: InteriorLayout, p: Vector2) -> Vector2:
	var box_arr: Array = tuning.value("movement.ranger_box_tiles")
	var half := Vector2(float(box_arr[0]), float(box_arr[1])) / 2.0
	if not Mover.box_hits(p, half, layout.is_solid):
		return p
	var best := layout.entry
	var best_d := INF
	for y in layout.size.y:
		for x in layout.size.x:
			var c := Vector2(x + 0.5, y + 0.5)
			if Mover.box_hits(c, half, layout.is_solid) or layout.door_at(Vector2i(x, y)) != "":
				continue
			var d := c.distance_squared_to(p)
			if d < best_d:
				best_d = d
				best = c
	return best


func answer_confirm(yes: bool) -> void:
	log_event("answer", "%s: %s" % [pending_confirm, "yes" if yes else "no"])
	var kind := pending_confirm
	pending_confirm = ""
	confirms.answer(kind, yes)


func _say_if(said: String) -> void:
	if said != "":
		message.emit(said)


# --- buildings ----------------------------------------------------------------

## The ranger's name, as signed (0.9.4); "" for a save from before.
func set_ranger_name(n: String) -> void:
	ranger_name = n
	content.globals["ranger"] = n if n != "" else "Ranger"
	content.globals["ranger_title"] = "Ranger " + n if n != "" else "Ranger"


func door_front(structure_id: String) -> Vector2:
	var t := door_tile_of(structure_id)
	return Vector2(float(t.x) + 0.5, float(t.y) + 1.5)


## A building's door tile in the world. The landing under Nose Island (6c)
## stands nowhere of its own: its way out is the cave's mouth.
func door_tile_of(structure_id: String) -> Vector2i:
	if structure_id == Year.LANDING:
		var c := year.landing_return()
		return Vector2i(floori(c.x - 0.5), floori(c.y - 1.5))
	var p: Dictionary = world.structure_placement(structure_id)
	return Vector2i(int(p["door"][0]), int(p["door"][1]))


## The split station's living wing has its own door (0.9.3): its tile, from
## the structure row's side_door (tiles from the footprint's corner), or
## (-1, -1) where a building has none.
func side_door_tile(structure_id: String) -> Vector2i:
	var r := content.row("structures", structure_id)
	if not r.has("side_door"):
		return Vector2i(-1, -1)
	var p: Dictionary = world.structure_placement(structure_id)
	return Vector2i(int(p["pos"][0]) + int(r["side_door"][0]), int(p["pos"][1]) + int(r["side_door"][1]))


func side_door_front(structure_id: String) -> Vector2:
	var t := side_door_tile(structure_id)
	return Vector2(float(t.x) + 0.5, float(t.y) + 1.5)


## The building whose door is in reach, or "". door_in says which door:
## "main" or "side".
var door_in: String = "main"


func structure_at_door(pos: Vector2) -> String:
	var reach := tuning.num("world.interact_reach_tiles")
	for s: Dictionary in world.meta["structures"]:
		var door := Vector2(float(s["door"][0]) + 0.5, float(s["door"][1]) + 1.0)
		if pos.distance_to(door) <= reach:
			door_in = "main"
			return s["id"]
		var side := side_door_tile(str(s["id"]))
		if side.x >= 0 and pos.distance_to(Vector2(float(side.x) + 0.5, float(side.y) + 1.0)) <= reach:
			door_in = "side"
			return s["id"]
	return ""


func near_structure(structure_id: String, reach: float) -> bool:
	if is_indoors():
		return false
	var p: Dictionary = world.structure_placement(structure_id)
	var r := Rect2(float(p["pos"][0]), float(p["pos"][1]), float(p["size"][0]), float(p["size"][1]))
	var closest := Vector2(clampf(outdoor_pos.x, r.position.x, r.end.x), clampf(outdoor_pos.y, r.position.y, r.end.y))
	return closest.distance_to(outdoor_pos) <= reach


func enter_building(structure_id: String, door: String = "") -> bool:
	if not structures.is_open(structure_id):
		var names: PackedStringArray = []
		for step in structures.steps_remaining(structure_id):
			names.append(content.text(structures.step_row(structure_id, step)["name"]))
		message.emit(content.text("msg_cabin_locked", {"steps": ", ".join(names)}))
		return false
	surveys._cancel_survey()
	if park_work.bed_taken(structure_id):
		message.emit(content.text("msg_cabin_booked_note", {"party": park.booked_by}))
	location = structure_id
	creatures.on_enter(structure_id)
	var lay: InteriorLayout = interiors[structure_id]
	if door == "":
		door = door_in
	door_in = "main"
	interior_pos = lay.entries.get(door, lay.entry)
	facing = FACING_UP
	location_changed.emit(location)
	# 0.10.7 (tracker #83): the first evening home, a word about T.
	if structure_id == Home.STATION and not pastimes.intro_told and clock.minute % 1440 >= 17 * 60:
		pastimes.mark_intro_told()
		message.emit(content.text("pt_intro"))
	return true


func leave_building(door: String = "main") -> void:
	if not is_indoors():
		return
	if location == Home.STATION or shelter_homes.has(location):
		home_life.home_here().drop_carrying()
	outdoor_pos = side_door_front(location) if door == "side" and side_door_tile(location).x >= 0 else door_front(location)
	location = ""
	facing = FACING_DOWN
	_last_tile = Vector2i(-9999, -9999)
	location_changed.emit(location)
	_update_trace()


const PARA := "\n\n"


const POST_OFFICE := "town_hall"


## Drinks are drunk, not eaten (tracker #114).
const DRINKS := ["coffee", "hot_chocolate", "tea", "rose_hip_tea", "milk"]


func facing_vector() -> Vector2i:
	var dirs: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	return dirs[facing]


## The answer to a choice, sent to its owner (O3b b2; each owner registers its own in `register_answers`, O3c c2).
func answer_choice(kind: String, option_id: String) -> void:
	log_event("answer", "%s: %s" % [kind, option_id])
	if pending_confirm == kind:
		pending_confirm = ""
	choices.answer(kind, option_id)


const SITE_STEPS: Array[String] = ["find", "map", "reach", "repair", "sign", "settle"]


## What a stay-open list shows now, after a pick.
func list_options(kind: String) -> Array:
	return lists.options(kind)


func list_title(kind: String) -> String:
	return lists.title(kind)


## A pick from a stay-open list. Returns a new list kind to show, or "".
func answer_list(kind: String, option_id: String) -> String:
	log_event("answer", "%s: %s" % [kind, option_id])
	if option_id == "":
		return ""
	var nxt: Variant = lists.answer(kind, option_id)
	return "" if nxt == null else str(nxt)


