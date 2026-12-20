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
signal collapsed(text: String)
signal saved(ok: bool)
signal day_began
signal survey_changed(active: bool, progress: float)
signal camp_changed
signal tree_changed(tile: Vector2i)
signal note_read(text: String)
signal land_changed(tile: Vector2i)
## Phase 6a: the season changed the land in many places at once.
signal land_season_changed
signal workbench_opened
signal choice_requested(kind: String, title: String, options: Array)
signal cooking_opened
signal backpack_grew
signal list_requested(kind: String, title: String, options: Array)
## A survey finished: the map opens so the ranger sees what was drawn.
signal survey_finished
## Things dropped on the ground came or went.
signal piles_changed
## A tool landed on a tile (Graphics Polish: hit-stop and hit reactions).
## kind: "fell", "tree", "brush", "trunk", "dirt" or "stone".
signal tool_landed(tool: String, tile: Vector2i, kind: String)
## The ranger walked into Humdrum through the park gate, or back out.
signal town_changed(in_town: bool)
## A townsperson spoke: {"person", "name", "text", "hearts"}.
signal townsperson_spoke(talk: Dictionary)
signal topics_for_asking(person: String)   # Dialog Rework: "Something else…" opens the notebook's Topics page to ask from
## The ranger walked the trail somewhere in one go (trail travel).
signal traveled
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

var survey_steps_left: int = 0
var pending_confirm: String = ""
var collapse_count: int = 0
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
var _collapsing: bool = false

# The ranger's camp, if one is made: {"bed": Vector2i, "fire": Vector2i, "fire_minutes": int}.
var camp: Dictionary = {}
# Chopped trees: tile -> the absolute day it was chopped. They regrow.
var chopped: Dictionary = {}
# Rumored places the ranger has heard of: landmark id -> true.
var rumors: Dictionary = {}
# Notes from the last ranger already read: note id -> true.
var notes_read: Dictionary = {}
# Changes to the land in this save. The baked world never changes.
var cleared: Dictionary = {}            # obstacle's top-left tile -> obstacle id, cleared for good
var clearing_progress: Dictionary = {}  # obstacle's top-left tile -> actions done so far
var dug: Dictionary = {}                # tile -> true, trail dug by the ranger
var placed: Dictionary = {}             # tile -> {"item": id, "place": id}, signs and markers put up
var _pending_place: Vector2i = Vector2i(-1, -1)
# Sites: places to open. Found and opened sites, and debug overrides.
var sites_found: Dictionary = {}       # site id -> true
var sites_open: Dictionary = {}        # site id -> true
var site_overrides: Dictionary = {}    # "site:step" -> bool, debug only
var _pending_site: String = ""
# Hidden things noticed: id -> true. Objects away for the season: tile -> true.
var finds_found: Dictionary = {}
var seasonal_hidden: Dictionary = {}
var _pending_item: String = ""

# Phase 2b: living out there.
var forage: Forage
var skills: Skills
var recipes_known: Dictionary = {}   # recipe id -> true
var ideas_had: Dictionary = {}       # idea id -> true
var pack_frame: bool = false         # the pack frame is made: the backpack is bigger
var expedition_pack: bool = false    # 0.9.6: bought at the Outfitters, once the frame is had (storage.expedition_pack_slots)
var kits_set: Dictionary = {}        # structure id -> true: a workbench set up there from a kit
var boardwalk: Dictionary = {}       # tile -> true: boardwalk the ranger laid
var pending_wake: Array = []         # [skill id, level]: level-ups told on waking
var wake_offer: bool = false         # a specialty is to be offered once the wake-up note closes
var _trembling: bool = false
var _sensing: bool = false
var _loading: bool = false
var _hold_ideas: bool = false
var park: Park                       # phase 3: money, visitors, facilities and upkeep
var box_offer: bool = false          # pinning cards is offered once the box's note closes
var _pending_pad: String = ""
var piles: Dictionary = {}           # tile -> Inventory: things the ranger dropped on the ground
var guide: Guide                     # what X and C do here, the "?" marks
var jobs: Jobs                       # the jobs module: every job, its steps and rewards
var first: FirstDays                 # the First Days opening: the day-1 chain, the park's name, the first week
var favors: Favors                   # where Townsfolk Favors come from: the board, asking, the mailbox
var favor_offer: String = ""         # a favor the person just talked to would ask for
var meet: Meeting                    # Talking and Favors, stage 2: waves, signs, the welcome, introductions
var talking: Talking                 # Talking and Favors, stage 3: topics, asking, telling, the grapevine, the Gazette
var convo: Convo                     # Dialog Rework (0.10.27): how a conversation plays; balloons and overheard chatter
var ledger: TownLedger               # Town Engine Spec: plans, what people know, the guard report
var slow: SlowTime                   # Talking and Favors, stage 4: Spend time, invitations, park trips, postcards, the Hour
var weird: Weird                     # Talking and Favors, stage 5: oddities, strange sides, mysteries (spoilers)
var food: Food                       # More Food spec: the pantry, deliveries, the shops' daily food, campfire and stove recipes
var gate_camp: GateCamp              # Gate Campground spec: the campground in the clearing's north-west corner
var quill: Bookshop                  # Hester and Books: Quill & Cobweb, readers and book chats, Hester's romance and hints
var archive: Archive                 # Hester and Books: the Historical Society's research, folders and old maps
var radio_day: int = -1              # the day the ranger last heard the forecast
var _pending_reply: Dictionary = {}  # a chat line's quick reply, offered once it's read
var visits: Dictionary = {}          # travel place id -> times the ranger has arrived there
var _near_place: String = ""         # the travel place the ranger is at now, if any
var _traveling: bool = false
var _reach_cache: Dictionary = {}   # "station" -> the tiles trail joins to the station, until the land changes
var last_collapse_cause: String = ""   # why the ranger last passed out
var bench_boxes: Dictionary = {}       # structure id -> Inventory: each workbench's own small box
var ranger_name: String = ""            # signed on the sign-in sheet (0.9.4)
var areas: Areas                        # the park's three named areas (0.9.4)
signal area_entered(area: String)
var recipes_new: Array[String] = []    # recipes learned since the last "you can make this now" pop-up
var shelf_seen: Dictionary = {}      # structure id -> the supply shelf as last looked at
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
signal evening_journal           # Phase 7b: the evening page, before bed (the game shows it)
var _sleep_after_journal: String = ""
var _pastime_pick: String = ""
var shelter_homes: Dictionary = {}   # Phase 6c: shelter id -> its Home, furnished like the station
var walking_slow: bool = false       # Shift: quieter, and animals let you nearer
## 0.10.29 (tracker #141, #143): a sign over someone's head is heard before a
## gift is given: person -> the day a sign was talked through first.
var _sign_heard: Dictionary = {}
var _counter_next: String = ""     # 0.10.36: the next talk is at this shop's counter (its row has Shop)
var _reading_offer: bool = false     # talking to Esme at her caravan offers a reading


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
	forage = Forage.new(content, tuning, world)
	skills = Skills.new(content, tuning)
	skills.levelled.connect(_on_skill_level)
	skills.specs_changed.connect(_apply_skills)
	backpack.changed.connect(func() -> void:
		if not _hold_ideas and not _loading:
			_check_ideas())
	clock.step_passed.connect(_on_step)
	clock.day_started.connect(_on_day_started)
	clock.day_end_reached.connect(_on_day_end)
	needs.ran_out.connect(_on_ran_out)
	park = Park.new(self)
	gate_camp = GateCamp.new(self)
	food = Food.new(self)
	land_changed.connect(func(_t: Vector2i) -> void:
		park.net.mark_dirty()
		_reach_cache.clear())
	tree_changed.connect(func(_t: Vector2i) -> void: _reach_cache.clear())
	park.note.connect(func(text: String) -> void: message.emit(text))
	guide = Guide.new(self)
	first = FirstDays.new(self)
	jobs = Jobs.new(self)
	favors = Favors.new(self)
	meet = Meeting.new(self)
	talking = Talking.new(self)
	convo = Convo.new(self)
	ledger = TownLedger.new(self)
	slow = SlowTime.new(self)
	weird = Weird.new(self)
	quill = Bookshop.new(self)
	archive = Archive.new(self)
	land_changed.connect(func(_t: Vector2i) -> void: jobs.mark_dirty())
	tree_changed.connect(func(_t: Vector2i) -> void: jobs.mark_dirty())
	backpack.changed.connect(func() -> void: jobs.mark_dirty())
	# The small things jobs ask about indoors stand in their rooms like furniture.
	for id: String in jobs.spot_ids():
		var sp := jobs.spot_row(id)
		if str(sp["where"]) != "outdoor" and not sp.has("furniture") and interiors.has(sp["where"]):
			(interiors[sp["where"]] as InteriorLayout).furniture.append({"id": id, "kind": "job_spot", "pos": sp["pos"], "size": sp["size"], "sprite": sp["sprite"]})
	jobs.spots_changed.connect(_refresh_spot_rooms)
	town = Town.new(self)
	shops = Shops.new(self)
	mb = MooseBeaver.new(self)
	wardrobe = Wardrobe.new(content)
	clock.day_started.connect(func(_d: int, _s: int, _y: int) -> void: town.people = {})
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
	jobs.job_done.connect(_on_job_done_7b)
	jobs.job_done.connect(_on_favor_done)
	jobs.job_done.connect(func(key: String) -> void: first.on_job_done(key))
	_register_conditions()
	jobs.register_actions(actions)
	_register_interacts()
	_register_choices()
	_wire_events()


## D3: the condition heads. Each system registers its own; the session
## registers the ones it still owns (the sites, rumors and finds it keeps,
## the clock, the weather and the map).
func _register_conditions() -> void:
	var c := conditions
	c.register("always", "session", func(_a: String) -> bool: return true)
	c.register("new_game", "session", func(_a: String) -> bool: return true)
	c.register("never", "session", func(_a: String) -> bool: return false)
	c.register("site_found", "session", func(a: String) -> bool: return sites_found.has(a))
	c.register("site_open", "session", func(a: String) -> bool: return sites_open.has(a))
	c.register("site_mapped", "session", func(a: String) -> bool: return map.is_landmark_mapped(str(content.row("sites", a)["landmark"])))
	c.register("landmark_mapped", "session", func(a: String) -> bool: return map.is_landmark_mapped(a))
	# Talk's old "site_found" on a landmark: mapped, or its site open.
	c.register("landmark_known", "session", func(a: String) -> bool: return sites_open.has(a) or map.is_landmark_mapped(a))
	c.register("rumor", "session", func(a: String) -> bool: return rumors.has(a))
	c.register("find", "session", func(a: String) -> bool: return finds_found.has(a))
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
	collapsed.connect(func(_t: String) -> void: log_event("collapse", last_collapse_cause))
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
	clock.day = 1
	clock.season = 0
	clock.year = 1
	clock.set_minute(tuning.integer("time.day_start_minute"))
	weather.new_game(seed_value, clock.absolute_day())
	needs.refill()
	_loading = true
	ideas_had = {}
	expedition_pack = false
	_set_pack_frame(false)
	backpack.clear()
	_loading = false
	# Mapping needs only the map and compass (tracker #76: no pencil).
	for item in ["hammer", "lantern", "map", "compass"]:
		backpack.add(item)
	structures.place_found_supplies(seed_value)
	structures.restock_shelves()
	wildlife.from_dict({})
	pet.from_dict({})
	creatures.from_dict({})
	vehicles.new_game()
	far.new_game()
	year.new_game()
	regions.new_game()
	areas.from_dict({})
	set_ranger_name("")
	map.wipe()
	# The ground around the station starts mapped, so home is never lost.
	map.reveal_circle(door_front("ranger_station"), tuning.num("map.home_reveal_radius"))
	location = ""
	outdoor_pos = world.spawn("station")
	facing = FACING_DOWN
	selected_slot = 0
	survey_steps_left = 0
	_last_tile = Vector2i(-9999, -9999)
	camp = {}
	for t: Vector2i in chopped.keys():
		_set_chopped(t, -1)
	rumors = {}
	notes_read = {}
	sites_found = {}
	sites_open = {}
	site_overrides = {}
	finds_found = {}
	forage.start(seed_value)
	skills.reset()
	_reset_recipes()
	_set_kits({})
	pending_wake = []
	wake_offer = false
	_trembling = false
	_sensing = false
	_reset_land()
	_apply_seasons()
	_reach_cache.clear()
	bench_boxes = {}
	recipes_new.clear()
	gate_camp.new_game()
	food.new_game()
	park.new_game()
	visits = {"ranger_station": tuning.integer("travel.visits_needed")}
	_near_place = ""
	piles = {}
	piles_changed.emit()
	camp_changed.emit()
	weather.check_change(clock.minute)
	first.new_game()
	jobs.new_game()
	favors.new_game()
	meet.new_game()
	talking.new_game()
	convo.new_game()
	ledger.new_game()
	slow.new_game()
	weird.new_game()
	quill.new_game()
	archive.new_game()
	town.new_game()
	shops.new_game()
	mb.new_game()
	wardrobe.new_game()
	clothes_changed.emit()
	town_inside = ""
	in_town = false
	town_pos = town.entry
	town_open = false
	life.new_game()
	fortune.new_game()
	festivals.new_game()
	home.new_game()
	for sh: String in shelter_homes:
		(shelter_homes[sh] as Home).new_game()
	garden.new_game()
	wellbeing.new_game()
	pastimes.new_game()
	people.new_game()
	_after_home()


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


func to_dict() -> Dictionary:
	return {
		"seed": seed_value,
		"clock": clock.to_dict(),
		"weather": weather.to_dict(),
		"ranger": {
			"outdoor_pos": [outdoor_pos.x, outdoor_pos.y],
			"interior_pos": [interior_pos.x, interior_pos.y],
			"location": location,
			"facing": facing,
			"selected_slot": selected_slot,
			"in_town": in_town,
			"town_open": town_open,
			"town_pos": [town_pos.x, town_pos.y],
			"town_inside": town_inside,
		},
		"town": town.to_dict(),
		"shops": shops.to_dict(),
		"moose_beaver": mb.to_dict(),
		"wardrobe": wardrobe.to_dict(),
		"needs": needs.to_dict(),
		"backpack": backpack.to_array(),
		"structures": structures.to_dict(),
		"map": map.to_dict(),
		"camp": {} if camp.is_empty() else {
			"bed": [camp["bed"].x, camp["bed"].y],
			"fire": [camp["fire"].x, camp["fire"].y],
			"fire_minutes": camp["fire_minutes"],
			"ember": bool(camp.get("ember", false)),
		},
		"chopped": chopped.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, chopped[t]]),
		"rumors": rumors.keys(),
		"notes_read": notes_read.keys(),
		"sites": {"found": sites_found.keys(), "open": sites_open.keys()},
		"finds": finds_found.keys(),
		"land": land_to_dict(),
		"living": {
			"forage": forage.to_dict(),
			"skills": skills.to_dict(),
			"recipes": recipes_known.keys(),
			"ideas": ideas_had.keys(),
			"pack_frame": pack_frame,
			"expedition_pack": expedition_pack,
			"kits": kits_set.keys(),
			"wake": pending_wake.duplicate(true),
		},
		"park": park.to_dict(),
		"visits": visits.duplicate(),
		"facts": facts.to_dict(),
		"jobs2": jobs.to_dict(),
		"first_days": first.to_dict(),
		"favors": favors.to_dict(),
		"meet": meet.to_dict(),
		"talking": talking.to_dict(),
		"convo": convo.to_dict(),
		"slow": slow.to_dict(),
		"ledger": ledger.to_dict(),
		"weird": weird.to_dict(),
		"quill": quill.to_dict(),
		"gate_camp": gate_camp.to_dict(),
		"food": food.to_dict(),
		"archive": archive.to_dict(),
		"life": life.to_dict(),
		"fortune": fortune.to_dict(),
		"festivals": festivals.to_dict(),
		"home": home.to_dict(),
		"shelter_homes": _shelter_homes_dict(),
		"garden": garden.to_dict(),
		"wildlife": wildlife.to_dict(),
		"pet": pet.to_dict(),
		"creatures": creatures.to_dict(),
		"vehicles": vehicles.to_dict(),
		"far": far.to_dict(),
		"year": year.to_dict(),
		"regions": regions.to_dict(),
		"wellbeing": wellbeing.to_dict(),
		"pastimes": pastimes.to_dict(),
		"people": people.to_dict(),
		"areas": areas.to_dict(),
		"ranger_name": ranger_name,
		"bench_boxes": bench_boxes.keys().map(func(k: String) -> Array: return [k, (bench_boxes[k] as Inventory).to_array()]),
		"piles": piles.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, (piles[t] as Inventory).to_array()]),
	}


func from_dict(d: Dictionary) -> void:
	seed_value = int(d["seed"])
	facts.from_dict(d.get("facts", {}))   # first: the systems' loads read it
	clock.from_dict(d["clock"])
	weather.from_dict(d["weather"])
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
	shops.from_dict(d.get("shops", {}))
	mb.from_dict(d.get("moose_beaver", {}))
	wardrobe.from_dict(d.get("wardrobe", {}))
	clothes_changed.emit()
	town_inside = str(r.get("town_inside", ""))
	if not in_town or not shops.has_room(town_inside):
		town_inside = ""
	elif (shops.rooms[town_inside] as InteriorLayout).is_solid(Vector2i(floori(interior_pos.x), floori(interior_pos.y))):
		interior_pos = (shops.rooms[town_inside] as InteriorLayout).entry
	needs.from_dict(d["needs"])
	# Phase 2b state; a phase 2a save has none, and starts at level 0 with the
	# starting recipes and no ideas.
	var lv: Dictionary = d.get("living", {})
	_loading = true
	ideas_had = {}
	for id: Variant in lv.get("ideas", []):
		if content.has("ideas", str(id)):
			ideas_had[str(id)] = true
	expedition_pack = bool(lv.get("expedition_pack", false))
	_set_pack_frame(bool(lv.get("pack_frame", false)))
	backpack.from_array(d["backpack"])
	# The pencil is gone (tracker #76): an old save's frees its slot.
	backpack.remove("pencil", backpack.count("pencil"))
	_loading = false
	structures.from_dict(d["structures"])
	map.from_dict(d["map"])
	# Added after the first phase one saves; older saves simply have none.
	var c: Dictionary = d.get("camp", {})
	camp = {} if c.is_empty() else {
		"bed": Vector2i(int(c["bed"][0]), int(c["bed"][1])),
		"fire": Vector2i(int(c["fire"][0]), int(c["fire"][1])),
		"fire_minutes": int(c["fire_minutes"]),
		"ember": bool(c.get("ember", false)),
	}
	for t: Vector2i in chopped.keys():
		_set_chopped(t, -1)
	for e: Array in d.get("chopped", []):
		_set_chopped(Vector2i(int(e[0]), int(e[1])), int(e[2]))
	rumors = {}
	for id: String in d.get("rumors", []):
		rumors[id] = true
	notes_read = {}
	for id: String in d.get("notes_read", []):
		notes_read[id] = true
	land_from_dict(d.get("land", {}))
	var sd: Dictionary = d.get("sites", {})
	sites_found = {}
	sites_open = {}
	site_overrides = {}
	for id: String in sd.get("found", []):
		sites_found[id] = true
	for id: String in sd.get("open", []):
		sites_open[id] = true
	finds_found = {}
	for id: String in d.get("finds", []):
		finds_found[id] = true
	forage.from_dict(lv.get("forage", {}), seed_value)
	skills.from_dict(lv.get("skills", {}))
	_reset_recipes()
	for id: Variant in lv.get("recipes", []):
		if content.has("recipes", str(id)):
			recipes_known[str(id)] = true
	var kits := {}
	for id: Variant in lv.get("kits", []):
		kits[str(id)] = true
	_set_kits(kits)
	pending_wake = []
	for e: Variant in lv.get("wake", []):
		pending_wake.append([str(e[0]), int(e[1])])
	wake_offer = false
	_trembling = false
	_sensing = false
	_apply_seasons()
	# Gate Campground: a save from before has a full woodpile and the pad ready to build.
	gate_camp.from_dict(d.get("gate_camp", {}))
	# More Food: a save from before has nothing on its way.
	food.from_dict(d.get("food", {}))
	park.from_dict(d.get("park", {}))
	_reach_cache.clear()
	visits = {"ranger_station": tuning.integer("travel.visits_needed")}
	for k: String in d.get("visits", {}):
		visits[k] = maxi(int(visits.get(k, 0)), int(d["visits"][k]))
	bench_boxes = {}
	for e: Array in d.get("bench_boxes", []):
		var inv := Inventory.new(content, tuning.integer("storage.bench_slots"))
		inv.from_array(e[1])
		bench_boxes[str(e[0])] = inv
	recipes_new.clear()
	_near_place = ""
	piles = {}
	for e: Array in d.get("piles", []):
		var inv := Inventory.new(content, tuning.integer("storage.pile_slots"))
		inv.from_array(e[2])
		piles[Vector2i(int(e[0]), int(e[1]))] = inv
	tidy_piles()
	piles_changed.emit()
	camp_changed.emit()
	survey_steps_left = 0
	_last_tile = Vector2i(-9999, -9999)
	weather.check_change(clock.minute)
	# Saves from before the jobs rebuild have no jobs: they are worked out
	# from the world, and those already done are finished and paid.
	first.from_dict(d.get("first_days", {}))
	jobs.from_dict(d.get("jobs2", {}), not d.has("jobs2"))
	_hand_back_unasked()
	favors.from_dict(d.get("favors", {}))
	meet.from_dict(d.get("meet", {}))
	talking.from_dict(d.get("talking", {}))
	convo.from_dict(d.get("convo", {}))
	ledger.from_dict(d.get("ledger", {}), (d.get("slow", {}) as Dictionary).get("plans", []))
	for p: String in meet.legacy_thanks:
		ledger.thanks_due[p] = true
	slow.from_dict(d.get("slow", {}))
	weird.from_dict(d.get("weird", {}))
	# Hester and Books: a save from before has her at 0 hearts and no research.
	quill.from_dict(d.get("quill", {}))
	archive.from_dict(d.get("archive", {}))
	# Phase 4b: a save from before has none of it.
	life.from_dict(d.get("life", {}))
	fortune.from_dict(d.get("fortune", {}))
	festivals.from_dict(d.get("festivals", {}))
	if festivals.active != "" and not (in_town and festivals.on_now()):
		festivals.active = ""
	home.from_dict(d.get("home", {}))
	var shd: Dictionary = d.get("shelter_homes", {})
	for sh: String in shelter_homes:
		(shelter_homes[sh] as Home).from_dict(shd.get(sh, {}))
	garden.from_dict(d.get("garden", {}))
	wildlife.from_dict(d.get("wildlife", {}))
	pet.from_dict(d.get("pet", {}))
	creatures.from_dict(d.get("creatures", {}))
	vehicles.from_dict(d.get("vehicles", {}))
	far.from_dict(d.get("far", {}))
	year.from_dict(d.get("year", {}))
	year.catch_up()
	regions.from_dict(d.get("regions", {}))
	jobs.sync_blocks()
	# 0.10.54 (#167): areas are walled off; a save left standing in one not
	# yet reached wakes at the station instead of shut in.
	if location == "" and regions.walled_off(outdoor_pos):
		outdoor_pos = world.spawn("station")
		message.emit.call_deferred(content.text("rg_walled_back"))
	_refresh_spot_rooms()
	areas.from_dict(d.get("areas", {}))
	# Phase 7: a save from before has none of it, and plays Just the job.
	wellbeing.from_dict(d.get("wellbeing", {}))
	pastimes.from_dict(d.get("pastimes", {}))
	people.from_dict(d.get("people", {}))
	set_ranger_name(str(d.get("ranger_name", "")))
	_after_home()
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
	return not is_indoors() and (world.ground_at(ranger_tile()) == "trail" or boardwalk.has(ranger_tile()))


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
	return not is_night() or on_trail() or near_marker()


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
	if favors.repair_note != "":
		message.emit(favors.repair_note)
		favors.repair_note = ""
	quill.update(real_delta)
	food.update()
	convo.update(real_delta)
	if in_town:
		weird.update(real_delta)
	else:
		talking.update(real_delta)
		var tr := slow.update_trip()
		if tr == "TRIP_SCENE":
			_spend_beat(str(slow.scene["person"]))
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
			leave_town_room()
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
	if survey_steps_left > 0:
		_cancel_survey()
	var box_arr: Array = tuning.value("movement.ranger_box_tiles")
	var box := Vector2(float(box_arr[0]), float(box_arr[1]))
	var motion := dir * speed_tiles_per_second() * real_delta * (tuning.num("wildlife.slow_walk_speed") if walking_slow else 1.0)
	if in_town_room():
		var room: InteriorLayout = shops.rooms[town_inside]
		interior_pos = Mover.move(interior_pos, motion, box, room.is_solid)
		if Vector2i(floori(interior_pos.x), floori(interior_pos.y)) == room.door_tile:
			leave_town_room()
		return
	if in_town:
		town_pos = Mover.move(town_pos, motion, box, town.is_solid)
		_walked_this_step += motion.length()
		# The park road's end, east: back through the gate.
		if town_pos.x >= town.exit_x:
			leave_town()
		return
	if is_indoors():
		var layout: InteriorLayout = interiors[location]
		interior_pos = Mover.move(interior_pos, motion, box, layout.is_solid)
		var t := Vector2i(floori(interior_pos.x), floori(interior_pos.y))
		var way_out := layout.door_at(t)
		if way_out != "":
			leave_building(way_out)
		return
	# Phase 6a: in the canoe or the cart, the vehicle's speed and ground.
	if vehicles.riding != "":
		var vm := dir * vehicles.speed(dir) * real_delta
		var was := outdoor_pos
		outdoor_pos = Mover.move(outdoor_pos, vm, box, vehicles.blocks)
		if wellbeing.turns_back(was, outdoor_pos):
			outdoor_pos = was
			_say_turn_back()
			return
		_walked_this_step += was.distance_to(outdoor_pos)
		_update_trace()
		return
	var before := outdoor_pos
	outdoor_pos = Mover.move(outdoor_pos, motion, box, world.is_solid)
	# Phase 7: on a day off the park beyond home is closed to the ranger.
	if wellbeing.turns_back(before, outdoor_pos):
		outdoor_pos = before
		_say_turn_back()
		return
	var moved := before.distance_to(outdoor_pos)
	_walked_this_step += moved
	# 0.10.17 (tracker #119): once the ranger has been to town, walking
	# into the park gate goes through it; no X needed.
	if dir.x < -0.5 and town_open and meet.welcomed and _at_gate():
		enter_town()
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


## C with a book: read that book, if it can be read here, for as long as
## chosen. Says why not otherwise.
func read_book_item(item: String) -> void:
	var id := pastimes.book_of_item(item)
	if id == "":
		return
	if pastimes.finished_books.has(id):
		message.emit(content.text("pt_book_finished_already", {"book": content.row("ranger_books", id)["title"]}))
		return
	pastimes.prefer_book = id
	var why := pastimes.problem("read")
	if why != "":
		message.emit(content.text("pt_cant_read_here", {"why": content.text(why)}))
		return
	_pastime_pick = "read"
	choice_requested.emit("pastime_len", content.text("pt_how_long", {"what": content.text("pt_read_book", {"book": content.row("ranger_books", id)["title"]})}), pastimes.length_options())


## Asks how long for one pastime (the gate campground's fire).
func request_pastime_id(id: String) -> void:
	if pastimes.is_active():
		return
	var why := pastimes.problem(id)
	if why != "":
		message.emit(content.text("msg_gc_sit_none") if id == "sit_gate_fire" else content.text("pt_cant_now"))
		return
	_pastime_pick = id
	choice_requested.emit("pastime_len", content.text("pt_how_long", {"what": content.text("pt_" + id)}), pastimes.length_options())


## Phase 7b: T, pass some time quietly: what can be done here and now.
func request_pastime() -> void:
	if pastimes.is_active():
		return
	var opts := pastimes.options()
	if opts.is_empty() or not bool((opts[0] as Dictionary).get("enabled", true)):
		message.emit(content.text("pt_nothing_here"))
		return
	choice_requested.emit("pastime", content.text("pt_title"), opts)


## After the evening page: the lines chosen are written, then bed.
func finish_evening(lines: Array) -> void:
	pastimes.write(lines)
	var kind := _sleep_after_journal
	_sleep_after_journal = ""
	if kind == "sleep":
		sleep()
	elif kind == "camp_sleep":
		camp_sleep()


## Phase 7b: a job done: a short line in A full life, and a moment.
func _on_job_done_7b(key: String) -> void:
	pastimes.moment("job", {"job": str(jobs.def(key).get("name", ""))})
	var l := wellbeing.completion_line()
	if l != "" and wellbeing.is_full() and park.visitors_in_park() > 0 and randf() < tuning.num("people.meaning_chance"):
		l = wellbeing.pick("completion_meaning", "any")
	if l != "":
		message.emit(l)


## Phase 7b: cooking at a fire: a little time in A full life, the cooking
## hobby, and a moment for the journal.
func _cooked_7b(r: Dictionary) -> void:
	var item := str(r["result"]["item"])
	if not content.has("foods", item):
		return
	if wellbeing.is_full():
		pass_minutes(tuning.integer("pastimes.cook_meal_minutes" if bool(content.row("foods", item).get("meal", false)) else "pastimes.cook_minutes"))
	pastimes.moment("meal_made", {"meal": content.item_name(item).to_lower()})
	var h := pastimes.try_hobby("cooking")
	if h != "":
		message.emit.call_deferred(h)


func _say_turn_back() -> void:
	var tb := wellbeing.turn_back_line()
	if tb != "":
		message.emit(tb)


## Phase 7: work out in the park on a day off is turned down with a line.
## True when it is.
func _day_off_refuses() -> bool:
	var r := wellbeing.work_refusal()
	if r == "":
		return false
	message.emit(r)
	return true


## A piece of work's time: Phase 7's Mind and fresh focus (A full life only).
func work_minutes(minutes: int) -> void:
	pass_minutes(wellbeing.work_minutes(minutes))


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
		_look_for_sites()
		_watch_for_finds()
		_watch_magic()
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
		"walked": _walked_this_step > 0.05 or _traveling,
		"rough": _rough_this_step,
		"campfire": near_lit_fire() or near_warm_camp(),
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
	needs.walk_mult = wellbeing.walk_mult()
	needs.step(ctx)
	wellbeing.on_step(bool(ctx["walked"]), not bool(ctx["indoors"]), needs.is_chilled())
	if location == Home.STATION and home.warmth_bonus() > 0.0:
		needs.add_warmth(home.warmth_bonus())
	if in_town_room() and town.is_open(town_inside):
		jobs.event("help", {"place": town_inside, "n": step_minutes})
	_walked_this_step = 0.0
	_rough_this_step = false
	structures.burn(step_minutes)
	if not camp.is_empty() and int(camp["fire_minutes"]) > 0:
		camp["fire_minutes"] = maxi(0, int(camp["fire_minutes"]) - step_minutes)
		if int(camp["fire_minutes"]) == 0:
			camp_changed.emit()
	weather.check_change(clock.minute)
	if survey_steps_left > 0:
		if not _survey_conditions_ok().is_empty():
			_cancel_survey()
		else:
			survey_steps_left -= 1
			survey_changed.emit(survey_steps_left > 0, 1.0 - float(survey_steps_left) / float(_survey_total_steps()))
			if survey_steps_left == 0:
				_finish_survey()
	if not is_indoors():
		_update_trace()
		_watch_for_finds()
		_watch_visits()
	_auto_open_sites()
	_check_collapse()


## Passes game time at once, as for an action that takes time.
func pass_minutes(minutes: int) -> void:
	var steps := ceili(float(minutes) / clock.step_minutes())
	for i in steps:
		if clock.is_day_over() or _collapsing:
			break
		clock.advance_step()
	park.advance_to(float(clock.minute))


func _on_day_started(_day: int, _season: int, _year: int) -> void:
	# Phase 7: yesterday closes for Body, Mind and Heart, and the week turns
	# (its day off), before the park and the jobs start their day.
	wellbeing.morning()
	pastimes.new_day()
	for l: String in pastimes.morning():
		wellbeing.morning_lines.append(l)
	for l: String in people.morning():
		if l != "":
			wellbeing.morning_lines.append(l)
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
	for id: String in structures.stove_minutes:
		structures.stove_minutes[id] = 0
	if not camp.is_empty():
		camp["fire_minutes"] = 0
		camp_changed.emit()
	_regrow_trees()
	_apply_seasons()
	weather.check_change(clock.minute)
	park.start_day()
	jobs.morning(clock.day == 1)
	favors.morning()
	talking.morning()
	for l: String in slow.morning():
		message.emit(l)
	for l: String in quill.morning():
		wellbeing.morning_lines.append(l)
	for l: String in archive.morning():
		wellbeing.morning_lines.append(l)
	_check_town_opens()
	festivals.active = ""
	life.morning()
	home.morning()
	_after_home()
	garden.morning(int(facts.value("rain_day", -9)) == clock.absolute_day() - 1)
	if garden.thirsty:
		# How to water, and where to get a can if there's none (tracker #125).
		wellbeing.morning_lines.append(content.text("garden_thirsty") + " " + content.text("garden_how_water" if owns_item("watering_can") else "garden_get_can"))
	wildlife.morning()
	pet.morning()
	far.morning()
	year.morning()
	regions.morning()
	day_began.emit()


func _on_day_end() -> void:
	_check_collapse()


func _on_ran_out(_which: String) -> void:
	pass   # handled in _check_collapse after the change settles


# --- collapse, rescue and sleep ---------------------------------------------

func _check_collapse() -> void:
	if _collapsing:
		return
	if needs.energy <= 0.0 or needs.warmth <= 0.0 or clock.is_day_over():
		collapse()


## Which bed the ranger is carried to: the station, or the repaired cabin if
## that is nearer.
func nearest_bed() -> String:
	var here := outdoor_pos
	if is_indoors():
		var dt := door_tile_of(location)
		here = Vector2(float(dt.x) + 0.5, float(dt.y) + 1.0)
	var best := ""
	var best_d := INF
	for r: Dictionary in content.rows("structures"):
		var id: String = r["id"]
		if not r.get("has_bed", false) or not structures.is_open(id) or bed_taken(id):
			continue
		var p: Dictionary = world.structure_placement(id)
		var d := here.distance_to(Vector2(float(p["door"][0]) + 0.5, float(p["door"][1]) + 1.0))
		if d < best_d:
			best_d = d
			best = id
	return best


## Why the ranger is about to collapse: "warmth", "energy" or "late" (out
## past the end of the day). Cold is told first: it is the likelier killer.
func collapse_cause() -> String:
	if needs.warmth <= 0.0:
		return "warmth"
	if needs.energy <= 0.0:
		return "energy"
	return "late"


func collapse() -> void:
	var cause := collapse_cause()
	last_collapse_cause = cause
	_collapsing = true
	collapse_count += 1
	survey_steps_left = 0
	pending_confirm = ""
	# 0.10.29 (tracker #142): passing out in town, the ranger is carried home
	# through the gate: out of town first, so the bed is the park's nearest
	# and the screen isn't left drawing a town room around a park bed.
	if in_town:
		cancel_talk()
		in_town = false
		town_inside = ""
		outdoor_pos = gate_front()
		_last_tile = Vector2i(-9999, -9999)
		town_changed.emit(false)
	var bed := nearest_bed()
	wellbeing.on_sleep(wellbeing.place_of_bed(bed), true)
	clock.start_next_day(tuning.integer("collapse.wake_minute"))
	needs.set_values(needs.max_energy() * tuning.num("energy.collapse_wake_fraction"), needs.max_warmth())
	_put_in_bed(bed)
	_collapsing = false
	var kind: String = content.row("structures", bed)["kind"]
	var text := content.text({"cabin": "msg_rescue_cabin", "tower": "msg_rescue_tower"}.get(kind, "msg_rescue_station"))
	# Say plainly why it happened and what to do next time (tracker #6).
	var rescued := text
	text = content.text("msg_collapse_why_" + cause) + " " + content.text("msg_collapse_tip_" + cause, {"time": GameClock.time_of(tuning.integer("time.day_end_minute"))}) + "\n\n" + text
	var fee := rescue_fee()
	if fee > 0:
		park.money.spend(clock.absolute_day(), "rescue", fee)
		text += " " + content.text("msg_rescue_fee", {"n": fee})
	var woke := wake_lines()
	woke.append_array(take_morning_lines())
	save_game()
	collapsed.emit(text if woke.is_empty() else text + "\n\n" + "\n".join(woke))
	# The line over the item bar stays short: the note has the rest.
	message.emit(rescued)


## A rescue costs a share of the wallet, up to a most; nothing from an empty one.
func rescue_fee() -> int:
	return mini(floori(park.money.wallet * tuning.num("money.rescue_share")), tuning.integer("money.rescue_most"))


func _put_in_bed(structure_id: String) -> void:
	location = structure_id
	var layout: InteriorLayout = interiors[structure_id]
	var bed := layout.find("bed")
	var r := layout.furniture_rect(bed)
	interior_pos = clear_spot(layout, Vector2(r.end.x + 0.5, r.position.y + 1.0))
	facing = FACING_DOWN
	location_changed.emit(location)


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


func request_sleep() -> void:
	pending_confirm = "sleep"
	confirm_requested.emit("sleep", content.text("msg_sleep_confirm"))


func answer_confirm(yes: bool) -> void:
	log_event("answer", "%s: %s" % [pending_confirm, "yes" if yes else "no"])
	var kind := pending_confirm
	pending_confirm = ""
	confirms.answer(kind, yes)


## O3b b2: each question's answer goes straight to the handler its owner
## registered, by its verb (Choices). The yes/no questions, the choices and
## the stay-open lists, in one place.
func _register_choices() -> void:
	var cf := confirms
	cf.add("favor", "favors", func(q: Dictionary, yes: bool) -> void: message.emit(favors.answer(q["arg"], yes)))
	cf.add("fvnote", "favors", func(q: Dictionary, yes: bool) -> void: _say_if(favors.take_note(int(q["arg"])) if yes else favors.leave_note(int(q["arg"]))))
	cf.add("fvletter", "favors", _cf_letter)
	cf.add("joboffer", "jobs", func(q: Dictionary, yes: bool) -> void: _say_if(jobs.answer_offer(int(q["arg"]), yes)))
	cf.add("lost_radio", "jobs", func(_q: Dictionary, yes: bool) -> void: message.emit(jobs.answer_lost_offer(yes)))
	cf.add("yr_answer", "year", func(_q: Dictionary, yes: bool) -> void: year.answer_light(yes))
	cf.add("fest_leave", "festivals", func(_q: Dictionary, yes: bool) -> void:
		if yes:
			festivals.leave()
		else:
			festivals.stay())
	cf.add("fortune", "fortune", func(_q: Dictionary, yes: bool) -> void:
		if yes:
			read_fortune())
	cf.add("friends", "life", _cf_friends)
	cf.add("take_down", "park", func(q: Dictionary, yes: bool) -> void:
		if yes:
			_take_down_facility(q["arg"]))
	cf.add("build_spot", "jobs", func(q: Dictionary, yes: bool) -> void:
		if yes:
			work_job_spot(q["arg"], true))
	cf.add("rent_sign", "park", _cf_rent_sign)
	cf.add("sleep", "clock", _cf_sleep)
	cf.add("camp_sleep", "camp", _cf_sleep)
	cf.add("open_site", "sites", _cf_open_site)
	_register_choice_answers()
	_register_lists()


func _say_if(said: String) -> void:
	if said != "":
		message.emit(said)


func _cf_letter(q: Dictionary, yes: bool) -> void:
	_say_if(favors.answer_letter(q["arg"], yes))
	# The next letter, if there is one.
	if favors.next_letter() != "":
		offer_letter()


func _cf_friends(q: Dictionary, yes: bool) -> void:
	if yes and life.end_dating(q["arg"]):
		message.emit(content.text("romance_friends", {"name": shops.first_name(q["arg"])}))


func _cf_rent_sign(_q: Dictionary, yes: bool) -> void:
	if not yes:
		return
	park.rent_mode = "ranger" if park.rent_mode == "rent" else "rent"
	message.emit(content.text("msg_rent_now", {"mode": content.text("rent_for_rent" if park.rent_mode == "rent" else "rent_ranger_only")}))


## Bed or bedroll: the evening journal first when it's due, then sleep.
func _cf_sleep(q: Dictionary, yes: bool) -> void:
	if not yes:
		return
	if evening_journal.get_connections().size() > 0 and pastimes.journal_due():
		_sleep_after_journal = q["kind"]
		evening_journal.emit()
	elif q["kind"] == "sleep":
		sleep()
	else:
		camp_sleep()


func _cf_open_site(_q: Dictionary, yes: bool) -> void:
	var site := _pending_site
	_pending_site = ""
	if yes:
		open_site(site)
	else:
		enter_building(content.row("sites", site)["structure"])


func sleep() -> void:
	log_event("sleep", location)
	year.on_sleep(location)
	wellbeing.on_sleep(wellbeing.place_of_bed(location))
	clock.start_next_day(tuning.integer("time.day_start_minute"))
	needs.refill()
	var woke := wake_lines()
	save_game()
	message.emit(content.text("msg_saved"))
	if not first.on_sleep(woke):
		_tell_morning(woke)


## The wake-up note. Phase 7's morning line alone goes over the item bar,
## so an ordinary morning needs no key press.
func _tell_morning(woke: PackedStringArray) -> void:
	var wb := take_morning_lines()
	if woke.is_empty():
		if not wb.is_empty():
			message.emit(" ".join(wb))
		return
	woke.append_array(wb)
	if not woke.is_empty():
		note_read.emit("\n".join(woke))


## Phase 7's lines for this morning, once.
func take_morning_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for l: String in wellbeing.morning_lines:
		if l != "":
			out.append(l)
	wellbeing.morning_lines = []
	return out


## The level-ups since the ranger last slept, one line each (with the perk a
## level brings), told on waking. A skill that has reached its specialty level
## is offered its choice once, when the wake-up note closes.
func wake_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for e: Array in pending_wake:
		var id: String = e[0]
		var l := int(e[1])
		lines.append(content.text("msg_skill_level", {"skill": _skill_name(id), "level": l}))
		var p := skills.perk_at(id, l)
		if not p.is_empty():
			lines.append(content.text("msg_skill_perk", {"perk": content.text(p["text"])}))
	pending_wake = []
	for id in skills.waiting():
		if not skills.offered.has(id):
			wake_offer = true
	lines.append_array(park.morning_lines)
	park.morning_lines = []
	return lines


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
	_cancel_survey()
	if bed_taken(structure_id):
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
		pastimes.intro_told = true
		message.emit(content.text("pt_intro"))
	return true


func leave_building(door: String = "main") -> void:
	if not is_indoors():
		return
	if location == Home.STATION or shelter_homes.has(location):
		home_here().drop_carrying()
	outdoor_pos = side_door_front(location) if door == "side" and side_door_tile(location).x >= 0 else door_front(location)
	location = ""
	facing = FACING_DOWN
	_last_tile = Vector2i(-9999, -9999)
	location_changed.emit(location)
	_update_trace()


# --- interacting and using items -------------------------------------------

## Through the park gate into Humdrum (Phase 4): like walking into a
## building, but outdoors.
func enter_town() -> void:
	if in_town:
		return
	_cancel_survey()
	in_town = true
	town_pos = town.entry
	facing = FACING_LEFT
	town.place_everyone()
	town_changed.emit(true)
	message.emit(content.text("msg_town_enter"))
	meet.on_enter_town()
	# Talking and Favors: the first time, the mayor is waiting by the sign.
	if meet.maybe_welcome():
		_chat("lyle")


## X at the park gate: through to town, or the road-closed sign before the
## road opens (0.6.7).
func use_gate() -> void:
	if town_open:
		enter_town()
	else:
		message.emit(content.text("msg_town_road_closed"))


## Each morning: once the ranger has done what tuning town.opens_when asks
## (the first job, or a few days gone by), the road to Humdrum opens and the
## chief writes to say so.
func _check_town_opens() -> void:
	if town_open or not conditions.test(str(tuning.value("town.opens_when"))):
		return
	open_town()
	park.morning_lines.append(content.text("msg_town_opens"))


## The gate to town opens: in a morning (_check_town_opens), or on day 1
## once the storm mess is cleared (First Days).
func open_town() -> void:
	if town_open:
		return
	town_open = true
	park.letters.append({"day": park.today(), "text": content.text("letter_town_opens"), "read": false})


## Back out of town to the park side of the gate.
func leave_town() -> void:
	if not in_town:
		return
	in_town = false
	town_inside = ""
	outdoor_pos = gate_front()
	var trip_line := slow.on_enter_park()
	if trip_line != "":
		message.emit.call_deferred(trip_line)
	facing = FACING_RIGHT
	_last_tile = Vector2i(-9999, -9999)
	town_changed.emit(false)


## Whether the ranger is up against the park gate, walking into it.
func _at_gate() -> bool:
	var g: Array = world.meta.get("gate", [2, 1442])
	var front := gate_front()
	return outdoor_pos.x < front.x - 0.4 and absf(outdoor_pos.y - front.y) <= 1.2 and outdoor_pos.distance_to(Vector2(float(g[0]) + 0.5, float(g[1]) + 0.5)) <= 3.5


## The park side of the gate, where the ranger comes back from town.
func gate_front() -> Vector2:
	var g: Array = world.meta.get("gate", [2, 1442])
	var p := Vector2(float(g[0]) + float(tuning.value("town.gate_offset")[0]), float(g[1]) + float(tuning.value("town.gate_offset")[1]))
	if world.is_solid(Vector2i(p)):
		return world.spawn("station")
	return p


## X in town: talk to the person in reach; read the notice board; or a
## building's door, with its name and hours.
func _interact_town() -> void:
	if town_inside != "":
		_interact_town_room()
		return
	# At a festival its stall, activity and supper table come first.
	if festivals.active != "" and _interact_festival():
		return
	var person := town.person_near(town_pos, tuning.num("town.talk_reach_tiles"))
	if person != "":
		_talk_to(person)
		return
	# Phase 6c: the postcard rack, the Saturday stall, the B&B and Ottoline.
	if year.town_interact(town_pos):
		return
	# The caravan's door, while Esme reads: a reading.
	if town.door_at(town_pos, tuning.num("town.door_reach_tiles")) == "caravan" and fortune.open_now():
		_reading_offer = true
		offer_reading()
		return
	if town.notice_board_near(town_pos, tuning.num("town.door_reach_tiles")):
		open_town_board()
		return
	var door := town.door_at(town_pos, tuning.num("town.door_reach_tiles"))
	# The post office's parcel cubby, by its door, outside hours.
	if door == POST_OFFICE and not town.is_open(door) and not parcels_waiting().is_empty():
		collect_parcel(true)
		return
	# Tracker #152: shut, but someone is inside waiting for the ranger (a
	# booked meeting): in, with a line that says so, not the hours.
	if door != "" and shops.has_room(door) and not town.is_open(door) and town.plan_here(door):
		town_inside = door
		interior_pos = (shops.rooms[door] as InteriorLayout).entry
		facing = FACING_UP
		town_changed.emit(true)
		message.emit(content.text("town_meet_in", {"name": content.row("town_places", door)["name"]}))
		return
	if door == Bookshop.PLACE and not town.is_open(door):
		if quill.after_hours_ok():
			enter_town_room(door)
			if life.flags.has("hester_key"):
				message.emit(content.text("hq_key_late"))
			return
		if town.can_visit(Bookshop.FLAT):
			enter_town_room(Bookshop.FLAT)
			message.emit(content.text("town_hester_up"))
			return
	if door != "" and content.has("town_places", door):
		if shops.has_room(door) and town.is_open(door):
			enter_town_room(door)
		elif shops.has_room(door) and town.can_visit(door):
			# A house: knock, and whoever is home lets the ranger in.
			enter_town_room(door)
			message.emit(content.text("town_knock_in", {"name": shops.first_name(town.someone_home(door))}))
		else:
			message.emit(place_line(door))


## Through a shop's door into its room (Phase 4, step 5).
func enter_town_room(place: String) -> void:
	if not in_town or not shops.has_room(place):
		return
	town_inside = place
	interior_pos = (shops.rooms[place] as InteriorLayout).entry
	facing = FACING_UP
	food.on_enter_room(place)
	town_changed.emit(true)
	message.emit(place_line(place))
	if place == MooseBeaver.PLACE:
		mb.on_enter()
	weird.on_enter_room(place)
	creatures.on_enter_room(place)
	if place == Bookshop.PLACE:
		quill.on_enter_shop()
	# A parcel waiting on Dot's shelf: she calls out.
	if place == POST_OFFICE and not parcels_waiting().is_empty() and shops.people_in(place).has("dot"):
		message.emit(content.text("po_one_for_you"))


## Out of a shop onto the street, in front of its door.
func leave_town_room() -> void:
	if town_inside == "":
		return
	# Hester's flat is up the shop's stair: out through the shop's door.
	var b := town.building(Bookshop.PLACE if town_inside == Bookshop.FLAT else town_inside)
	town_inside = ""
	if not b.is_empty():
		var f: Array = b.get("front", [b["door"][0], int(b["door"][1]) + 1])
		town_pos = Vector2(float(f[0]) + 0.5, float(f[1]) + 0.5)
	facing = FACING_DOWN
	town_changed.emit(true)


## X inside a shop: the counter's menu, a bookshelf, or someone to talk to.
func _interact_town_room() -> void:
	var room: InteriorLayout = shops.rooms[town_inside]
	var f := room.furniture_near(interior_pos, tuning.num("shops.counter_reach_tiles"))
	var kind := str(f.get("kind", ""))
	if kind == "counter" and town_inside == POST_OFFICE and not parcels_waiting().is_empty():
		collect_parcel(false)
		return
	if kind == "counter":
		var k := shops.keeper(town_inside)
		if k != "" and not shops.people_in(town_inside).has(k):
			if (shops.shop(town_inside).get("sells", []) as Array).is_empty():
				message.emit(content.text("shop_away", {"name": shops.first_name(k)}))
				return
			message.emit(content.text("shop_honour_jar", {"name": shops.first_name(k)}))
		# Townsfolk Talk Spec (0.10.36): X at the counter talks to the keeper
		# like anywhere else; Shop is the first button in the row.
		elif k != "" and ((content.has("townsfolk", k) and not MooseBeaver.is_staff(k)) or k == Shops.GROCER):
			_counter_next = town_inside
			_talk_to(k)
			return
		open_shop_list(town_inside)
		return
	if kind == "bookshelf":
		list_requested.emit("books", content.text("books_title"), shops.book_options())
		return
	# Hester and Books: the creaky stair up to the flat; the map drawers.
	if kind == "stair":
		if town.can_visit(Bookshop.FLAT):
			enter_town_room(Bookshop.FLAT)
			message.emit(content.text("town_stair_up"))
		else:
			message.emit(content.text("town_stair_shut"))
		return
	if kind == "map_drawers":
		var mo := archive.map_options()
		mo.append({"id": "", "label": content.text("talk_bye")})
		choice_requested.emit("oldmaps", content.text("books_title_hs"), mo)
		return
	var person := shops.person_near(town_inside, interior_pos, tuning.num("town.room_talk_reach_tiles"))
	if person != "":
		_talk_to(person)


## Where the station's mailbox stands: against the station's right-hand
## wall, off the path.
func mailbox_pos() -> Vector2:
	var p: Dictionary = world.structure_placement("ranger_station")
	var extra := home.extra_width() if home != null else 0
	return Vector2(float(p["pos"][0]) + float(p["size"][0]) + extra + 1.5, float(p["pos"][1]) + float(p["size"][1]) - 0.5)


## Town Talk Spec: every talk with a townsperson runs through this one path,
## on the street, in a shop, at a counter or in a doorway (C does the same).
##   1. At a shop counter, the talk is with the keeper.
##   2. Not met yet: the first meeting.
##   3. First talk today: the top item on their list, then the row.
##   4. Already talked today: an "again" line, then the row (a favor ask at
##      the top of their list is still asked: the "!" is always kept).
func _talk_to(person: String, _talk_only: bool = false) -> void:
	var at_counter := _counter_next
	_counter_next = ""
	ledger.check_meets()
	if content.has("townsfolk", person):
		convo.begin(person)
		convo.counter = at_counter
	else:
		convo.end()
	# Town Talk Spec: Dot's introduction and the cubby key happen only at
	# her own counter; met anywhere else, she says where to find her.
	if person == "dot" and not town.met.has(person) and town_inside != POST_OFFICE:
		_say(person, content.text("tt_dot_at_counter"), "happy")
		return
	if not content.has("townsfolk", person) or not town.met.has(person) or MooseBeaver.is_staff(person) or person == "gord":
		_chat(person)
		return
	# Closing time: at a shut counter, a step that can be done now comes
	# first; otherwise the keeper says when and where to find them.
	if at_counter != "" and not town.is_open(at_counter) and convo.favor_action(person).is_empty() and ledger.top_item(person).get("kind", "") != "favor_ask":
		_say(person, closing_line(person))
		return
	_talk_today(person)


## The grocery clerk's line: one of her own that fits now, in turn.
var _grocer_talks := 0
func grocer_line() -> String:
	var fits: Array[String] = []
	for i in 40:
		var id := "grocer_line_%d" % i
		if not content.has("text", id):
			break
		var r := content.row("text", id)
		var cond := r.duplicate()
		cond.erase("at_work")
		if town.line_fits(Shops.GROCER, cond):
			fits.append(str(r["text"]))
	_grocer_talks += 1
	return content.text("grocer_greet") if fits.is_empty() else fits[_grocer_talks % fits.size()]


## A keeper after hours: "We're closed now. Find me at the grocery tomorrow
## from 8:00 am."
func closing_line(person: String) -> String:
	var w := town.next_work(person)
	if w.is_empty():
		return convo.again_line(person)
	var at := GameClock.time_of(int(w["minute"]))
	var when := content.text("tt_when_today", {"time": at}) if int(w["days"]) == 0 		else content.text("tt_when_tomorrow", {"time": at}) if int(w["days"]) == 1 		else content.text("tt_when_day", {"day": content.text("day_" + Town.DAYS[posmod(clock.absolute_day() + int(w["days"]), 7)]), "time": at})
	return content.text("tt_closing_where", {"place": str(content.row("places", str(w["place"])).get("name", w["place"])), "when": when})


## Whether the day's real talk with them has happened.
func talked_today(person: String) -> bool:
	return int(town.talked_day.get(person, -1)) == clock.absolute_day()


## Town Talk Spec: the day's one thing (the top of their list), or an
## "again" line.
func _talk_today(person: String) -> void:
	jobs.update()
	var item := ledger.top_item(person)
	var kind := str(item.get("kind", ""))
	_pending_reply = {}
	if talked_today(person) and kind != "favor_ask" and kind != "piece":
		_say(person, convo.again_line(person))
		return
	weird.on_talk(person)   # M0 fix 6: Gus is asked
	creatures.on_talk(person)
	year.on_talk(person)
	creatures.on_chat(person)
	var was_name: String = content.globals["ranger"]
	if ranger_name != "" and not meet.uses_first_name(person):
		content.globals["ranger"] = "Ranger"
	var before := town.hearts(person)
	var talk := town.talk(person)   # friendship, once a day
	talk["hearts_before"] = before
	content.globals["ranger"] = was_name
	wellbeing.on_talk(person)
	jobs.event("talk", {"person": person})
	match kind:
		"favor_ask":
			favor_offer = str(item["id"])
			quill.on_favor_offered(person)
			talk["text"] = favor_card_lead(favor_offer)
		"chat":
			# Book talk is Hester's chat: who else read it, one more a day.
			# M0 fix 2: typed both ways (an untyped [] here stopped the talk).
			var book: Array[String] = []
			if person == "hester":
				book = quill.hester_extras()
			if not book.is_empty():
				talk["text"] = book[0]
			else:
				var lr := town.line_row(person)
				_pending_reply = lr if lr.has("replies") else {}
		_:
			talk["text"] = str(item.get("text", ""))
	ledger.mark_told(person, item)
	talk["person"] = person
	townsperson_spoke.emit(talk)


## The row under the box (Dialog Rework): at most three choices.
func show_row() -> void:
	var p := convo.person
	if p == "" or not content.has("townsfolk", p):
		convo.end()
		return
	choice_requested.emit("row:" + p, str(content.row("townsfolk", p)["name"]), convo.row(p))


## The conversation ends at once (the cancel key, or walking away): nothing
## is lost and nothing counts twice.
func cancel_talk() -> void:
	log_event("talk_closed")
	convo.end()
	_pending_reply = {}
	favor_offer = ""
	_reading_offer = false
	if not slow.scene.is_empty():
		_spend_choice = {}
		slow.skip()
		message.emit(content.text("dr_spend_left", {"name": shops.first_name(_spend_person)}))
	if not meet.intro.is_empty():
		_finish_intro_quietly(str(meet.intro["person"]))
	elif meet.welcome_due != "":
		_finish_intro_quietly(meet.welcome_due)


## An introduction left halfway: the highlighted name stands, and the
## welcome token is still given (0.10.36: the question waits for later).
func _finish_intro_quietly(p: String) -> void:
	# Town Talk Spec: cut short, the meeting still counts; the name defaults
	# to "Ranger".
	if not meet.call_name.has(p):
		meet.answer_name(p, "ranger")
	meet.intro = {}
	var said := meet.finish_meeting(p)
	if said != "":
		message.emit(said.get_slice("\n\n", said.get_slice_count("\n\n") - 1))


var _spend_lead: String = ""     # "Sure, walk with me", before a Spend time's first line
var _gift_in_box: bool = false   # a gift by right-click: their reaction in the box


## The counter's list (buy, sell and the rest) for a shop.
func open_shop_list(place: String) -> void:
	list_requested.emit("shop:" + place, list_title("shop:" + place), list_options("shop:" + place))


## A pick in the row (Town Talk Spec): the favor step, a place choice
## (Shop, Research, Esme's reading), Give… or Bye.
func answer_row(p: String, option_id: String) -> void:
	log_event("answer", "%s: %s" % [p, option_id])
	if option_id == "" or option_id == "bye":
		cancel_talk()
		return
	if option_id == "shop":
		var place := convo.counter
		cancel_talk()
		open_shop_list(place)
		return
	if option_id == "reading":
		cancel_talk()
		_reading_offer = true
		offer_reading()
		return
	if option_id == "errand":
		_say(p, quill.errand_line(p), "happy")
		return
	# A company favor's appointment kept: its scene, with its vignette.
	if option_id.begins_with("meet:"):
		var fav := option_id.substr(5)
		var pl := ledger.appointment(fav)
		var place := str(pl.get("place", ""))
		if not pl.is_empty():
			ledger.drop(pl)
		convo.end()
		slow.start(p, "spend", {"place": place, "favor": fav})
		_spend_beat(p)
		return
	if option_id == "report":
		var rs := convo.report_step(p)
		jobs.event("talk", {"person": p})
		var ex := talking._favor_exchange(str(rs.get("key", "")), int(rs.get("i", -1)), p) if not rs.is_empty() else {}
		_say(p, talking._fill(str(ex.get("text", content.text("dr_report_any")))) if not ex.is_empty() else content.text("dr_report_any"), "happy")
		return
	if option_id.begins_with("give:") or option_id.begins_with("claim:"):
		answer_talk(p, option_id)
		_say(p, _handed_line(p), "happy")
		return
	answer_talk(p, option_id)


## A topic picked on the notebook's Topics page ("Something else…"); none
## picked, back to the row.
func ask_from_notebook(p: String, topic: String) -> void:
	if convo.person != p:
		return
	if topic == "":
		show_row()
		return
	_say(p, talking.ask(p, topic))


## Their thanks for a favor's thing handed over.
func _handed_line(p: String) -> String:
	var k := "dr_handed_" + p
	return content.fill(content.text(k if content.has("text", k) else "dr_handed_any", {"name": shops.first_name(p)}).replace("{ranger}", meet._call(p)))




## Town Engine: the invite's day menu offers only days the plan can happen
## (the place open, the person free, no festival); if none of the next
## three work, the first day that does.
func invite_days(person: String, activity: String) -> Array:
	var act := activity.get_slice(":", 0) if activity.begins_with("park_trip:") else activity
	var ids := ["inv_today", "inv_tomorrow", "inv_day_after"]
	var out := []
	for i in 3:
		if ledger.why_not(person, act, clock.absolute_day() + i) == "":
			out.append({"id": str(i), "label": content.text(ids[i])})
	if out.is_empty():
		var nd := ledger.next_good_day(person, act, clock.absolute_day() + 3)
		if nd >= 0:
			out.append({"id": str(nd - clock.absolute_day()), "label": content.text("day_" + Town.DAYS[posmod(nd, 7)])})
	out.append({"id": "", "label": content.text("talk_bye")})
	return out


## The talk menu's own lines for favor things in the pack (stage 1).
func talk_options(person: String) -> Array:
	var out := favor_lines(person)
	out.append({"id": "chat", "label": content.text("talk_chat")})
	return out


## Favor things to hand over to someone: "Teo, I found your keys!"
func favor_lines(person: String) -> Array:
	var out := []
	if not content.has("townsfolk", person):
		return out
	var seen := {}
	for i in backpack.size():
		var item := backpack.item_at(i)
		if item == "" or seen.has(item):
			continue
		seen[item] = true
		# Anything an open favor asks of them, ordinary things too: Bev's
		# three stones never showed, and Give hides job things (#161).
		var want := jobs.wants(person, item)
		if not want.is_empty():
			out.append({"id": "give:" + item, "label": _favor_give_line(person, item)})
			continue
		var o := favors.owner_of(item)
		if not o.is_empty() and not bool(o.get("taken", true)) and str(o.get("owner", "")) == person:
			out.append({"id": "claim:" + item, "label": content.text("talk_yours", {"name": shops.first_name(person), "thing": _thing(item)})})
	return out


## Things in the pack someone could be given as a gift (Town Talk Spec): no
## tools, favor items or job items, and nothing once their gift limit is
## reached ([] then, so Give… leaves the row).
func gift_options(person: String) -> Array:
	var out := []
	if not content.has("townsfolk", person):
		return out
	# Town Talk: the bouquet is given through Give… like any gift (accepted
	# only at 8 hearts); it isn't a weekly gift, so it shows past the limit.
	if backpack.count("bouquet") > 0:
		out.append({"id": "bouquet", "label": content.item_name("bouquet")})
	var bday := town.is_birthday(person) and int(town.birthday_gift_year.get(person, 0)) != clock.year
	if town.gifts_left(person) <= 0 and not bday:
		return out
	var seen := {"bouquet": true}
	for i in backpack.size():
		var item := backpack.item_at(i)
		if item == "" or seen.has(item):
			continue
		seen[item] = true
		if str(content.row("items", item).get("kind", "")) in ["favor", "tool", "job"] or town.taste(person, item) == "no":
			continue
		if _job_item(item):
			continue
		out.append({"id": item, "label": content.item_name(item)})
	return out


## Whether some open job or favor wants this item from anyone (it is handed
## over only through the favor step in its owner's row).
func _job_item(item: String) -> bool:
	if not favors.owner_of(item).is_empty() or item in ["returned_book", "unread_book"]:
		return true
	for r: Dictionary in content.rows("townsfolk"):
		if not jobs.wants(str(r["id"]), item).is_empty():
			return true
	return false


## Someone's answer or reaction, shown in the talk box (no friendship for
## the talk itself).
func _say(person: String, text: String, mood: String = "neutral") -> void:
	townsperson_spoke.emit({"person": person, "name": str(content.row("townsfolk", person)["name"]), "text": text, "hearts": town.hearts(person), "mood": mood})


func _thing(item: String) -> String:
	return content.text("fv_thing_" + item) if content.has("text", "fv_thing_" + item) else content.item_name(item).to_lower()


func _favor_give_line(person: String, item: String) -> String:
	var who := shops.first_name(person)
	if item == "parcel":
		return content.text("talk_give_parcel", {"name": who})
	if item in Favors.LOST_THINGS:
		return content.text("talk_found_yours", {"name": who, "thing": _thing(item)})
	return content.text("talk_give", {"name": who, "item": content.item_name(item).to_lower()})


## A choice made in the talk's small menu.
func answer_talk(person: String, option_id: String) -> void:
	log_event("answer", "%s: %s" % [person, option_id])
	if option_id == "" :
		return
	# A favor's question straight from the talk menu (tracker #112).
	if option_id.begins_with("fask:"):
		_say(person, talking.ask(person, option_id.substr(5)))
		return
	if option_id == "research":
		var ro := archive.options()
		if not archive.request.is_empty():
			_say(person, archive.collect() if archive.ready() else content.text("hs_research_waiting"))
			return
		if ro.is_empty():
			_say(person, content.text("hs_research_none"))
			return
		ro.append({"id": "", "label": content.text("talk_bye")})
		choice_requested.emit("research", content.text("hs_research_title"), ro)
		return
	if option_id.begins_with("skillbook:"):
		_say(person, quill.give_skill_book(person, option_id.substr(10)), "happy")
		return
	if option_id == "give":
		# Town Talk Spec: "Give Rosa…", with "Never mind" highlighted, so
		# pressing on never gives.
		var opts := gift_options(person)
		opts.push_front({"id": "", "label": content.text("tt_never_mind"), "default": true})
		choice_requested.emit("gift:" + person, content.text("tt_give_title", {"name": shops.first_name(person)}), opts)
		return
	if option_id.begins_with("give:"):
		var item := option_id.substr(5)
		var want := jobs.wants(person, item)
		if not want.is_empty():
			_hand_over(person, item, want)
		return
	if option_id.begins_with("claim:"):
		var item := option_id.substr(6)
		if favors.claim(person, item) != "":
			var want := jobs.wants(person, item)
			if not want.is_empty():
				_hand_over(person, item, want)


## A first meeting with a townsperson, or the talk of someone who isn't one
## (Moose & Beaver's counter people and Gord have their own).
func _chat(person: String) -> void:
	# 0.10.28: the jobs catch up before the talk holds the world still.
	jobs.update()
	if MooseBeaver.is_staff(person):
		mb.talk(person)
		return
	if person == "gord":
		creatures.talk_gord()
		return
	# The grocery's clerk: one of her own lines, then Shop and Bye.
	if person == Shops.GROCER:
		var opts := []
		if town.is_open("grocery"):
			opts.append({"id": "shop", "label": content.text("ts_shop")})
		opts.append({"id": "", "label": content.text("dr_bye"), "default": true})
		convo.last_line = "\"" + grocer_line() + "\""
		choice_requested.emit("grocer:" + person, shops.first_name(person), opts)
		return
	creatures.on_talk(person)
	year.on_talk(person)
	creatures.on_chat(person)
	var was_name: String = content.globals["ranger"]
	if ranger_name != "" and not meet.uses_first_name(person):
		content.globals["ranger"] = "Ranger"
	var townsfolk := content.has("townsfolk", person)
	var first := townsfolk and not town.met.has(person)
	var before := town.hearts(person) if townsfolk else 0
	var welcome := meet.intro_line(person)
	var talk := town.talk(person)
	talk["hearts_before"] = before
	if welcome != "":
		talk["text"] = welcome
	if first:
		# Town Talk Spec: who they are, and where you'll usually find them;
		# then their name for you and their welcome token (after_talk).
		meet.start_intro(person)
		weird.on_intro(person)
		for extra: String in [_find_me(person), _cubby_key_from(person)]:
			if extra != "":
				talk["text"] = str(talk.get("text", "")) + PARA + extra
	content.globals["ranger"] = was_name
	_pending_reply = {}
	wellbeing.on_talk(person)
	jobs.event("talk", {"person": person})
	talk["person"] = person
	townsperson_spoke.emit(talk)


const PARA := "\n\n"




## "You'll usually find Bev at Gifts & Notions." for someone who keeps a
## place in town; "" for the rest.
func _find_me(p: String) -> String:
	for r: Dictionary in content.rows("town_places"):
		var staff: Array = content.row("places", str(r["id"])).get("staff", []) if content.has("places", str(r["id"])) else []
		if (str(r.get("keeper", "")) == p or staff.has(p)) and r.has("name"):
			var n := str(r["name"])
			n = content.text(n) if content.has("text", n) else n
			if n.begins_with("The "):
				n = "the " + n.substr(4)
			return content.text("ts_find_me", {"name": shops.first_name(p), "place": n})
	return ""


## Townsfolk Talk Spec (0.10.36): a favor asked in person is their lead line
## in the box; the card shows over "I'll do it" / "Not now" (offer_favor).
func favor_card_lead(_id: String) -> String:
	return content.text("te_favor_lead")


## A thing someone would love that the ranger doesn't know yet, said as a
## tip; it is noted as known. "" when there is none.
func _gift_tip(person: String) -> String:
	if not content.has("townsfolk", person):
		return ""
	var known: Dictionary = town.gifts_known.get(person, {})
	for item: String in town.taste_list(person, "love"):
		if not known.has(item) and content.has("items", item):
			known[item] = "love"
			town.gifts_known[person] = known
			return content.text("wb_tip_love", {"name": shops.first_name(person), "item": content.item_name(item).to_lower()})
	return ""


## After someone's line is read: the next beat of a first meeting, a chat's
## two-answer reply, a favor card, or the row.
func after_talk() -> void:
	if not _spend_choice.is_empty():
		var c := _spend_choice
		_spend_choice = {}
		var beat := int(slow.scene.get("beat", 0)) if not slow.scene.is_empty() else 0
		choice_requested.emit("spend:" + _spend_person, str(c["title"]), convo.spend_options(_spend_person, beat))
		return
	var step := meet.next_intro()
	if step.is_empty() and meet.welcome_due != "":
		var wp := meet.welcome_due
		var w := meet.finish_meeting(wp)
		if w != "":
			_say(wp, w, "happy")
			return
	if not step.is_empty():
		var so: Array = step["options"]
		if not so.is_empty():
			(so[0] as Dictionary)["default"] = true
		choice_requested.emit(str(step["kind"]), str(step["title"]), so)
		return
	if not _pending_reply.is_empty():
		var r := _pending_reply
		var p := str(r.get("speaker", ""))
		choice_requested.emit("reply:" + p, str(content.row("townsfolk", p)["name"]), Convo.reply_options(r["replies"]))
		return
	if favor_offer != "":
		offer_favor()
		return
	if offer_reading():
		return
	if convo.active():
		show_row()


## Town Talk Spec: the first time a "!" is on screen outside a talk, the
## tip, once per save.
func sign_seen() -> void:
	if talking.flags.has("tip_tt") or convo.active() or meet.ui_busy:
		return
	talking.flags["tip_tt"] = true
	message.emit(content.text("tt_tip"))


## F: wave. A townsperson answers in a balloon and waits (or, due at work,
## keeps walking); park visitors wave back.
func wave() -> void:
	waved.emit()
	var said := meet.wave()
	# Dialog Rework: a townsperson's answer floats over their head.
	if meet.last_waver != "":
		convo.balloon(meet.last_waver, said)
		meet.last_waver = ""
		return
	if said != "":
		message.emit(said)


## A gift from the talk menu's Give…: as C with it held would.
## How the ranger's messages name a townsperson: their row's "called" if it
## has one (the mayor), else their first name.
func town_called(person: String) -> String:
	var r: Dictionary = content.row("townsfolk", person)
	return str(r.get("called", str(r["name"]).get_slice(" ", 0)))


func give_gift(person: String, item: String) -> void:
	if item == "bouquet":
		_give_bouquet(person)
		return
	var res := town.give(person, item)
	var who := town_called(person)
	if not res["ok"]:
		if res["reason"] in ["no", "limit"]:
			message.emit(content.text("town_gift_" + str(res["reason"]), {"name": who}))
		return
	wellbeing.on_contact(person)
	pastimes.moment("gift", {"friend": shops.first_name(person)})
	var key := "town_gift_birthday" if bool(res.get("birthday", false)) else "town_gift_" + str(res["taste"])
	_say(person, content.text(key, {"name": who, "item": content.item_name(item).to_lower()}), "happy")


## A favor finished: the town hears; if it finished away from the person,
## they'll want to say thank you.
func _on_favor_done(key: String) -> void:
	if not jobs.known.has(key) or str(jobs.def(key)["type"]) != "townsfolk":
		return
	favors.forget_lost(key)
	var p := favors.person_of(key)
	if p == "":
		return
	talking.on_event("favor_done:" + p)
	weird.on_favor_done(str(jobs.known[key]["id"]))
	var steps: Array = jobs.def(key)["steps"]
	# Tracker #153: Spend time and a trip end in their company, so no thanks
	# left waiting for later.
	if not steps.is_empty() and not str(steps[-1]["kind"]) in ["give_to", "talk_to", "spend", "trip"]:
		ledger.thanks_due[p] = true


## The next beat of a Spend time, as a small choice.
func _spend_beat(person: String) -> void:
	var b := slow.beat()
	if b.is_empty():
		return
	# What they say shows in the talk box; the four ways to answer follow
	# once it's read.
	_spend_choice = b
	_spend_person = person
	var lead := _spend_lead
	_spend_lead = ""
	_say(person, (lead + "\n\n" if lead != "" else "") + str(b["line"]), "happy")


var _spend_choice: Dictionary = {}   # a Spend time's beat, its choice shown once the line is read
var _spend_person: String = ""


## The post office counter: send a postcard.
func send_postcard() -> void:
	var cards := slow.cards_held()
	if cards.is_empty():
		message.emit(content.text("pc_none"))
		return
	cards.append({"id": "", "label": content.text("talk_bye")})
	choice_requested.emit("pc_card", content.text("pc_choose"), cards)


## Whether the ranger heard today's forecast.
func forecast_heard_today() -> bool:
	return radio_day == clock.absolute_day()


## After someone's line is read: the favor they ask, as a yes or no.
func offer_favor() -> void:
	if favor_offer == "":
		return
	var id := favor_offer
	favor_offer = ""
	var r := content.row("town_favors", id)
	# Dialog Rework: asked in person, the answer fills the row. Townsfolk
	# Talk Spec (0.10.36): the favor card shows over it, whole.
	if convo.active():
		convo.last_line = favors.card_text({"id": id})
		choice_requested.emit("favask:%s:%s" % [convo.person, id], str(content.row("townsfolk", convo.person)["name"]), [
			{"id": "yes", "label": content.text("dr_favor_yes"), "default": true}, {"id": "no", "label": content.text("dr_favor_no")}])
		return
	pending_confirm = "favor:" + id
	confirm_requested.emit(pending_confirm, content.text("fv_ask", {"name": shops.first_name(str(r["from"])), "name_job": content.text(str(r["name"])), "note": content.text(str(r["note"]))}))


# --- the boards, the post office and favor things (Talking and Favors, stage 1) ---

const POST_OFFICE := "town_hall"


## The town board: its notes, read one at a time.
func open_town_board() -> void:
	weird.on_board()
	if favors.auto_take:
		note_read.emit(content.text("fv_board_title") + "\n\n" + favors.read_board())
		return
	var opts := favors.board_options()
	if not talking.gazettes.is_empty():
		opts.insert(opts.size() - 1, {"id": "gazette", "label": content.text("gz_board_line")})
	if opts.size() <= 1:
		note_read.emit(content.text("fv_board_title") + "\n\n" + content.text("fv_board_empty"))
		return
	choice_requested.emit("town_board", content.text("fv_board_title"), opts)


## Whether the search for the lost party is on the clipboard.
func _searching_lost() -> bool:
	for k: String in jobs.order:
		if jobs.is_active(k) and str(jobs.known[k]["id"]) == "find_lost":
			return true
	return false


## The lost party, offered: Take it or Leave it.
func offer_lost_party(before: String) -> void:
	var lp := park.lost_party()
	if lp.is_empty():
		return
	var t := content.text("jt_lost_offer", {"party": park.party_name(lp), "place": park.lost_place_name()}) + "\n\n" + content.text("fv_take_or_leave")
	pending_confirm = "lost_radio"
	confirm_requested.emit(pending_confirm, (before + "\n\n" if before != "" else "") + t)


## A note on the station board, read close: Take it or Leave it.
func read_job_offer(i: int) -> void:
	pending_confirm = "joboffer:%d" % i
	confirm_requested.emit(pending_confirm, jobs.offer_text(i))


## One note, read close: Take it or Leave it.
func read_town_note(i: int) -> void:
	if i < 0 or i >= favors.board.size():
		return
	pending_confirm = "fvnote:%d" % i
	confirm_requested.emit(pending_confirm, favors.note_text(favors.board[i]))


## The mailbox's next favor letter: Take it or Leave it.
func offer_letter() -> void:
	var id := favors.next_letter()
	if id == "":
		return
	pending_confirm = "fvletter:" + id
	confirm_requested.emit(pending_confirm, content.text("fv_mailbox") + "\n\n" + favors.letter_text(id))


## Parcels waiting at the post office for the ranger now.
func parcels_waiting() -> Array[String]:
	return jobs.collect_here(POST_OFFICE)


## Picks up the next waiting parcel: from Dot's shelf, or the cubby outside
## hours. A full pack says so and the parcel waits.
func collect_parcel(cubby: bool) -> bool:
	var waiting := jobs.collect_waiting(POST_OFFICE)
	if waiting.is_empty():
		return false
	if cubby and not favors.cubby_key:
		message.emit(content.text("po_cubby_locked"))
		return false
	var item := str(waiting[0]["item"])
	if backpack.add(item, 1) > 0:
		message.emit(content.text("msg_no_room"))
		return false
	jobs.event("collect", {"place": POST_OFFICE, "key": str(waiting[0]["key"])})
	pickup_toast.emit(item, 1)
	message.emit(content.text("po_from_cubby" if cubby else "po_from_shelf"))
	return true


## Dot's cubby key, given at the first meeting.
func _cubby_key_from(person: String) -> String:
	if person != "dot" or favors.cubby_key:
		return ""
	favors.cubby_key = true
	return content.text("po_cubby_key")


## Why someone won't take a favor thing that isn't for them.
func _not_for_you(person: String, item: String) -> String:
	var o := favors.owner_of(item)
	var whose := str(o.get("person", ""))
	if whose != "" and whose != person:
		return content.text("fv_not_mine", {"name": shops.first_name(person), "owner": shops.first_name(whose)})
	if whose == person:
		return content.text("fv_not_yet", {"name": shops.first_name(person)})
	return content.text("fv_not_mine_someone", {"name": shops.first_name(person)})


## How a favor item is named in the pack ("Teo's keys, for Teo"), or "".
func item_label(item: String) -> String:
	return favors.item_label(item) if favors != null else ""


## X near a lost thing lying in the park: picked up like a rock.
func pick_lost_near() -> bool:
	var reach := tuning.num("world.interact_reach_tiles") + 0.5
	for e: Dictionary in favors.lying():
		var t: Vector2i = e["tile"]
		if outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= reach:
			var key := favors.lost_at(t)
			if favors.pick_lost(key):
				pickup_toast.emit(str(e["item"]), 1)
				var label := item_label(str(e["item"]))
				message.emit(content.text("msg_found_thing", {"thing": label if label != "" else content.item_name(str(e["item"]))}))
				skills.act("pick")
			return true
	return false


## A building's door: its name, and whether it is open.
func place_line(place: String) -> String:
	if place == "house_fairweather":
		return content.text("town_bnb_sign" if year.has_addition("bnb") else "town_empty_house")
	var r := content.row("town_places", place)
	# Town Engine: hours come from the keeper's days.
	var keeps: Array = content.row("places", place).get("keepers", []) if content.has("places", place) else []
	if keeps.is_empty() and not bool(r.get("always", false)):
		if str(r["kind"]) == "home" and shops.has_room(place):
			if town.someone_home(place) == "":
				return content.text("town_home_nobody", {"name": r["name"]})
			# Tracker #151: going in (a knock, Hester's stair) isn't "too late".
			if town.can_visit(place):
				return content.text("town_door_home", {"name": r["name"]})
			return content.text("town_home_too_late", {"name": r["name"]})
		return content.text("town_door_home", {"name": r["name"]})
	var usual: Array = []
	for d: String in Town.DAYS:
		if usual.is_empty():
			usual = town.hours(place, d)
	var today := town.hours(place, town.weekday())
	if not today.is_empty():
		usual = today
	var hours := content.text("town_hours_always") if bool(r.get("always", false)) or usual.is_empty() 		else content.text("town_hours", {"open": GameClock.time_of(int(usual[0])), "close": GameClock.time_of(int(usual[1]))})
	# The days it shuts are part of its hours (tracker #30: the Percolator
	# was shut on a Wednesday while its door said "open 5 am to 6 pm").
	var shut: Array = [] if bool(r.get("always", false)) else town.closed_days(place)
	if not shut.is_empty():
		var names: Array[String] = []
		for d: String in shut:
			names.append(content.text("day_" + d))
		hours = content.text("town_hours_closed_days", {"hours": hours, "days": ", ".join(names)})
	if town.is_open(place):
		return content.text("town_door_open", {"name": r["name"], "hours": hours})
	if shut.has(town.weekday()):
		return content.text("town_door_closed_today", {"name": r["name"], "day": content.text("day_" + town.weekday()), "hours": hours})
	return content.text("town_door_closed", {"name": r["name"], "hours": hours})


## The name over the person X would talk to in town, or "".
func town_person_in_reach() -> String:
	if in_town_room():
		return shops.person_near(town_inside, interior_pos, tuning.num("town.room_talk_reach_tiles"))
	if not in_town:
		return ""
	return town.person_near(town_pos, tuning.num("town.talk_reach_tiles"))


## Hands a favor's things to the person who asked: not a gift, and not
## counted against the week's gifts. Something only shown is handed back.
func _hand_over(person: String, item: String, want: Dictionary) -> void:
	var n := mini(backpack.count(item), int(want["left"]))
	if n <= 0:
		return
	var keep := bool(want["keep"])
	# Only what the step really counts for leaves the pack: the count is
	# checked first, and if it doesn't move the things come back.
	var key := str(want["key"])
	var was := int((jobs.known[key]["counts"] as Dictionary).get(str(want["i"]), 0))
	if not keep:
		backpack.remove(item, n)
	town.met[person] = true
	# Town Talk Spec: a hand-over gives friendship only through the favor's
	# reward (no talk points here any more); the day's chat stays theirs.
	jobs.event("give_to", {"person": person, "item": item, "n": n})
	if jobs.known.has(key) and int((jobs.known[key]["counts"] as Dictionary).get(str(want["i"]), 0)) == was and not jobs.is_done(key):
		if not keep:
			backpack.add(item, n)
		message.emit(_not_for_you(person, item))
		return
	var who := shops.first_name(person)
	var name := content.item_name(item).to_lower()
	if keep:
		message.emit(content.text("fv_shown", {"name": who, "item": name}))
	elif int(want["left"]) > n:
		message.emit(content.text("fv_handed_n", {"name": who, "n": n, "item": name, "have": n, "want": int(want["left"])}))
	else:
		message.emit(content.text("fv_handed", {"name": who, "item": name}))


## C in town with something held: give it to the person in reach.
func _use_in_town() -> void:
	var person := town_person_in_reach()
	var item := selected_item()
	if item != "" and person == "" and wardrobe.is_clothing(item):
		put_on(item)
		return
	# 0.10.17 (tracker #114): eat or drink in town too, with nobody to give it to.
	if item != "" and person == "" and str(content.row("items", item).get("kind", "")) == "food":
		eat(item)
		return
	# Phase 7c: something left on a friend's step.
	if item != "" and person == "" and not in_town_room():
		var door := town.door_at(town_pos, tuning.num("town.talk_reach_tiles") + 0.5)
		if door != "":
			var left := people.leave_gift(door, item)
			if left != "":
				message.emit(left)
				return
	# Town Talk Spec: C on a townsperson does exactly what X does.
	if person != "" and content.has("townsfolk", person):
		_talk_to(person)
		return
	if person == "" or item == "":
		return
	_give_to(person, item)


## A gift's outcome: in the box (a right-click), else as a message.
func _gift_said(person: String, key: String, args: Dictionary, mood: String = "happy") -> void:
	if _gift_in_box and content.has("townsfolk", person):
		var dk := key.replace("town_gift_", "dr_gift_")
		var pk := dk + "_" + person
		var k := pk if content.has("text", pk) else (dk if content.has("text", dk) else key)
		_say(person, content.fill(content.text(k, args).replace("{ranger}", meet._call(person))), mood)
	else:
		message.emit(content.text(key, args))


## Gives something held to someone: a favor's thing, a bouquet, a book lent,
## or a gift.
## The bouquet (Phase 4b, romance): accepted only at 8 hearts. Reached from
## Give… (Town Talk) and from the held-item path.
func _give_bouquet(person: String) -> void:
	var key := life.give_bouquet(person)
	# Hester and Books: after the longest night, Hester doesn't deflect.
	if key == "romance_accept" and person == "hester" and life.flags.has("hester_ready"):
		key = "hq_bouquet_ready"
	if key != "":
		message.emit(content.text(key, {"name": shops.first_name(person)}))


func _give_to(person: String, item: String) -> void:
	if person == "gord":
		if content.has("foods", item):
			creatures.feed("gord", item)
		return
	# The bouquet (Phase 4b, romance).
	if item == "bouquet":
		_give_bouquet(person)
		return
	# Phase 7b: a book is lent, not given.
	if str(content.row("items", item).get("kind", "")) == "book" and content.has("townsfolk", person):
		var said := pastimes.lend(person, item)
		if said != "":
			message.emit(said)
		return
	var want := jobs.wants(person, item)
	# Something a favor pinned on the board asks of this person: take the
	# favor on and hand it over, rather than it going as a gift (tracker #60).
	if want.is_empty() and favors.take_for(person, item) != "":
		want = jobs.wants(person, item)
	if want.is_empty() and favors.claim(person, item) != "":
		want = jobs.wants(person, item)
	if not want.is_empty():
		_hand_over(person, item, want)
		return
	# A favor item is never an ordinary gift: it's kept, and they say why
	# (Talking and Favors spec: nothing is taken for nothing).
	if str(content.row("items", item).get("kind", "")) == "favor":
		message.emit(_not_for_you(person, item))
		return
	var res := town.give(person, item)
	if bool(res.get("ok", false)):
		wellbeing.on_contact(person)
		pastimes.moment("gift", {"friend": shops.first_name(person)})
	var who := town_called(person)
	if not res["ok"]:
		if res["reason"] in ["no", "limit"]:
			_gift_said(person, "town_gift_" + str(res["reason"]), {"name": who}, "neutral")
		return
	var key := "town_gift_birthday" if bool(res.get("birthday", false)) else "town_gift_" + str(res["taste"])
	_gift_said(person, key, {"name": who, "item": content.item_name(item).to_lower()}, "happy" if str(res["taste"]) in ["love", "like"] or bool(res.get("birthday", false)) else "neutral")


## X outdoors (O3b b1): the registry asks each handler in its order, and the
## first that takes the press wins. The order is `_register_interacts`.
func interact() -> void:
	if pending_confirm != "":
		return
	if in_town:
		_interact_town()
		return
	if is_indoors():
		_interact_inside()
		return
	interacts.run({"pos": outdoor_pos, "reach": tuning.num("world.interact_reach_tiles"), "at_door": structure_at_door(outdoor_pos) != ""})


## What X reaches outdoors, in the order it is asked (O3b b1). The systems
## with their own `interact(pos, reach)` register it as it is; the rest are
## handled here until their sections move to their owners (b4, c1).
func _register_interacts() -> void:
	var r := interacts
	r.add("porch", "people", _ix_porch)   # Phase 7c: something left on the porch
	r.add("vehicle", "vehicles", _ix_vehicle)   # Phase 6a: out of the canoe or cart, or into one; the toll box
	r.add("crate", "park", _ix_crate)   # Site Jobs Rework: a site's supply crate
	r.add_at("year", "year", year.interact, false)   # Phase 6c: pages, the signal lamp, a wisp lantern, the badgers
	r.add("mailbox", "favors", _ix_mailbox)
	r.add("pet", "pet", _ix_pet)   # a door comes first: a pet along waits by it
	r.add_at("regions", "regions", regions.interact, true)   # a new site's notice post, the Hum Stones, the bird hide
	r.add("bare_site", "sites", _ix_bare_site)   # tracker #68, #77: before the far bank's pieces on the same spots
	r.add_at("creatures", "creatures", creatures.interact, true)   # Phase 5b
	r.add_at("far", "far", far.interact, true)   # Phase 6b
	r.add("wildlife", "wildlife", _ix_wildlife)   # a night find, a feather
	r.add("garden", "garden", _ix_garden)
	r.add("door", "structures", _ix_door)
	r.add("camp", "camp", _ix_camp)
	r.add("landmark_first", "map", _ix_landmark_first)   # tracker #25: before forage or a sign beside a cairn
	r.add("job_spot", "jobs", _ix_job_spot)
	r.add("park_sign", "first", _ix_park_sign)   # First Days: the park's own sign
	r.add("tool_spot", "jobs", _ix_tool_spot)   # tracker #48
	r.add("visitor", "talking", _ix_visitor)   # tracker #124
	r.add("park", "park", func(_p: Dictionary) -> bool: return _park_interact())
	r.add("gate", "world", _ix_gate)   # 0.11.2: before forage, or a full pack kept it shut
	r.add("lost", "session", func(_p: Dictionary) -> bool: return pick_lost_near())
	r.add("pile", "session", _ix_pile)
	r.add("forage", "forage", _ix_forage)
	r.add("placed", "signs", _ix_placed)
	r.add("world_thing", "world", _ix_world_thing)   # a find, the gate, a landmark


func _ix_porch(_p: Dictionary) -> bool:
	if not people.porch_in_reach():
		return false
	note_read.emit(people.take_porch())
	return true


func _ix_vehicle(p: Dictionary) -> bool:
	if vehicles.riding != "":
		message.emit(vehicles.leave())
		return true
	var vk := vehicles.in_reach(p["pos"], p["reach"])
	if vk != "":
		# Region Development Spec: a parked vehicle has storage too.
		regions.vehicle_choice(vk)
		return true
	if Vector2(p["pos"]).distance_to(vehicles.toll_box_pos()) <= float(p["reach"]) + 0.5:
		message.emit(vehicles.pay_toll())
		return true
	return false


func _ix_crate(p: Dictionary) -> bool:
	for site: String in park.crates_near(p["pos"], float(p["reach"]) + 0.5):
		storage_opened.emit(content.text("sj_crate_title", {"place": park.dest_name(site)}), park.crate(site))
		return true
	return false


## The station's mailbox: letters from town (Phase 4, Townsfolk Favors).
func _ix_mailbox(p: Dictionary) -> bool:
	if not town_open or Vector2(p["pos"]).distance_to(mailbox_pos()) > 1.5:
		return false
	weird.on_mailbox()
	var gifts := life.take_mail_gifts()
	if talking.gazette_unread:
		talking.gazette_unread = false
		gifts.append(content.text("gz_in_mail") + "\n\n" + talking.gazette_text())
	# Talking and Favors spec: a favor's letter is Take it or Leave it.
	if favors.next_letter() != "" and not favors.auto_take:
		if not gifts.is_empty():
			note_read.emit("\n\n".join(PackedStringArray([content.text("fv_mailbox")]) + PackedStringArray(gifts)))
		offer_letter()
		return true
	var had_mail := not favors.mailbox.is_empty()
	var mail := favors.read_mail()
	var parts := PackedStringArray([content.text("fv_mailbox")])
	parts.append_array(gifts)
	if had_mail or gifts.is_empty():
		parts.append(mail)
	note_read.emit("\n\n".join(parts))
	return true


## The pet and its bowl (Phase 5a). A door comes first: a pet along waits
## by it and mustn't keep you out.
func _ix_pet(p: Dictionary) -> bool:
	if bool(p["at_door"]):
		return false
	var pos: Vector2 = p["pos"]
	var reach := float(p["reach"])
	if pet.bowl_in_reach(pos, reach) and not pet.in_reach(pos, reach):
		pet.fill_bowl()
		return true
	if pet.in_reach(pos, reach):
		if selected_item() == "pet_treat" and pet.give_treat():
			return true
		pet.touch()
		return true
	if pet.spare_in_reach(pos, reach):
		pet.swap()
		return true
	return false


## A site with no building and no post (the logging camp, the landing, the
## far bank's sites) is mapped and declared open at its spot or by its
## landmark (tracker #68, #77).
func _ix_bare_site(p: Dictionary) -> bool:
	var bare := "" if bool(p["at_door"]) else bare_site_in_reach(p["reach"])
	if bare == "":
		return false
	_interact_landmark(str(content.row("sites", bare)["landmark"]))
	return true


func _ix_wildlife(p: Dictionary) -> bool:
	var nf := wildlife.night_find_in_reach(p["pos"], p["reach"])
	if nf != "":
		wildlife.take_night_find(nf)
		return true
	var fe := wildlife.feather_in_reach(p["pos"], p["reach"])
	if fe >= 0:
		wildlife.take_feather(fe)
		return true
	return false


## The garden: pick what's ripe, clear what's withered, or see how it's doing.
func _ix_garden(_p: Dictionary) -> bool:
	var gt := garden.faced()
	if gt.x < 0:
		return false
	var picked := garden.pick(gt)
	if picked != "":
		message.emit(content.text("garden_picked", {"item": content.item_name(picked).to_lower()}))
		return true
	if garden.tiles.has(gt) and bool(garden.tiles[gt]["withered"]):
		message.emit(content.text(garden.dig(gt)))
		return true
	var st := garden.status_text(gt)
	if st != "":
		message.emit(st)
		return true
	return false


## A building's door: map its landmark, declare its site open, or go in.
func _ix_door(p: Dictionary) -> bool:
	var sid := structure_at_door(p["pos"])
	if sid == "":
		return false
	if _landmark_for_structure(sid) != "" and not map.is_landmark_mapped(_landmark_for_structure(sid)):
		map_location(_landmark_for_structure(sid))
		return true
	var site := site_for_structure(sid)
	if site != "" and not sites_open.has(site) and site_ready(site):
		_pending_site = site
		pending_confirm = "open_site"
		confirm_requested.emit("open_site", content.text("msg_open_site_confirm", {"name": content.text(content.row("sites", site)["name"])}))
		return true
	enter_building(sid)
	return true


func _ix_camp(p: Dictionary) -> bool:
	if camp.is_empty():
		return false
	var pos: Vector2 = p["pos"]
	if pos.distance_to(Vector2(camp["bed"]) + Vector2(0.5, 0.5)) <= float(p["reach"]):
		pending_confirm = "camp_sleep"
		confirm_requested.emit("camp_sleep", content.text("msg_camp_sleep_confirm"))
		return true
	if pos.distance_to(Vector2(camp["fire"]) + Vector2(0.5, 0.5)) <= float(p["reach"]):
		if campfire_lit():
			cooking_opened.emit()
		else:
			feed_campfire()
		return true
	return false


## A landmark still to map, or ready to declare open, comes first: forage
## or a sign beside a cairn must not take the press (tracker #25: the
## pond's cairn sits among reeds and was never mapped).
func _ix_landmark_first(p: Dictionary) -> bool:
	var lm := world.interactive_near(p["pos"], float(p["reach"]) + 0.5)
	if lm.is_empty() or not str(lm["interact"]).begins_with("landmark:"):
		return false
	var lid0 := str(lm["interact"]).substr(9)
	var site0 := site_for_landmark(lid0)
	if not map.is_landmark_mapped(lid0) or (site0 != "" and not sites_open.has(site0) and site_ready(site0)):
		if not (seasonal_hidden.has(Vector2i(floori(lm["pos"].x), floori(lm["pos"].y))) or _hidden_near(lm["pos"])):
			_interact_landmark(lid0)
			return true
	return false


func _ix_job_spot(p: Dictionary) -> bool:
	var js := jobs.spot_in_reach("x", p["pos"], p["reach"])
	if js == "":
		return false
	work_job_spot(js)
	return true


func _ix_park_sign(_p: Dictionary) -> bool:
	if first.sign_in_reach().x < 0:
		return false
	first.read_sign()
	return true


## A spot that wants a tool: X uses it from the pack, or says which tool
## (tracker #48: the outlook's bench had an arrow but X did nothing).
func _ix_tool_spot(p: Dictionary) -> bool:
	for tool: String in ["hammer", "axe"]:
		var ts := jobs.spot_in_reach(tool, p["pos"], p["reach"])
		if ts != "" and litter_in_reach().x < 0:
			if backpack.has(tool):
				work_job_spot(ts)
			else:
				message.emit(content.text("msg_spot_needs_tool", {"tool": content.item_name(tool).to_lower()}))
			return true
	return false


## A visitor with a question (the "?" over them): X hears it (tracker #124).
func _ix_visitor(p: Dictionary) -> bool:
	var asker := talking.party_asking_near(p["pos"], tuning.num("talk.visitor_ask_tiles"))
	if asker.is_empty():
		return false
	note_read.emit(talking.hear_question(asker))
	return true


## The town gate in reach comes before forage: stones beside it took every
## press when the pack was full, so the gate never opened (found by the
## Player Bot, 0.11.2). People and park things still come first.
func _ix_gate(p: Dictionary) -> bool:
	var lm := world.interactive_near(p["pos"], float(p["reach"]) + 0.5)
	if lm.is_empty() or str(lm["interact"]) != "gate":
		return false
	use_gate()
	return true


func _ix_pile(_p: Dictionary) -> bool:
	var pile := pile_in_reach()
	if pile.x < 0:
		return false
	storage_opened.emit(content.text("ui_pile"), piles[pile])
	return true


func _ix_forage(_p: Dictionary) -> bool:
	var spot := forage_in_reach()
	if spot.x >= 0:
		pick_forage_around(spot)
		return true
	var source := object_forage_in_reach()
	if source.x >= 0:
		pick_object(source)
		return true
	return false


func _ix_placed(_p: Dictionary) -> bool:
	var sign_t := placed_in_reach()
	if sign_t.x < 0:
		return false
	# Phase 6c: a sign that wandered is turned back; the elf stamp keeps one put.
	if year.turn_back(sign_t) or year.stamp_sign(sign_t):
		return true
	read_placed(sign_t)
	return true


## Last: a find, the gate or a landmark under X, unless it is hidden.
func _ix_world_thing(p: Dictionary) -> bool:
	var obj := world.interactive_near(p["pos"], float(p["reach"]) + 0.5)
	if obj.is_empty():
		return false
	var what: String = obj["interact"]
	if seasonal_hidden.has(Vector2i(floori(obj["pos"].x), floori(obj["pos"].y))) or _hidden_near(obj["pos"]):
		return true
	if what.begins_with("find:"):
		discover(what.substr(5))
	elif what == "gate":
		use_gate()
	elif what.begins_with("landmark:"):
		_interact_landmark(what.substr(9))
	return true


## X at a landmark's post or cairn: map it, or declare its site open, or
## say its name.
func _interact_landmark(lid: String) -> void:
	if not map.is_landmark_mapped(lid):
		map_location(lid)
		return
	# A site with no building (the outlook, the pond) is declared open
	# here, at its post or cairn, as a building is at its door.
	var site := site_for_landmark(lid)
	if site != "" and not sites_open.has(site) and site_ready(site):
		_pending_site = site
		pending_confirm = "open_site"
		confirm_requested.emit("open_site", content.text("msg_open_site_confirm", {"name": content.text(content.row("sites", site)["name"])}))
		return
	message.emit(content.text(content.row("landmarks", lid)["name"]))


## A found site with no building and no post of its own, in reach, still to
## map or ready to declare open: X there does it. Or "".
func bare_site_in_reach(reach: float) -> String:
	for r: Dictionary in content.rows("sites"):
		var id := str(r["id"])
		if str(r["structure"]) != "" or not sites_found.has(id) or sites_open.has(id):
			continue
		if _landmark_has_post(str(r["landmark"])):
			continue
		if outdoor_pos.distance_to(site_door(id)) > reach + 1.0 and outdoor_pos.distance_to(site_pos(id)) > reach + 1.5:
			continue
		if not map.is_landmark_mapped(str(r["landmark"])) or site_ready(id):
			return id
	return ""


func _landmark_has_post(lid: String) -> bool:
	var types: Dictionary = world.meta.get("object_types", {})
	for k: String in types:
		if str(types[k].get("interact", "")) == "landmark:" + lid:
			return true
	return false


## The site a landmark belongs to, or "".
func site_for_landmark(landmark_id: String) -> String:
	for r: Dictionary in content.rows("sites"):
		if r["landmark"] == landmark_id:
			return r["id"]
	return ""


func _landmark_for_structure(structure_id: String) -> String:
	return structure_id if content.has("landmarks", structure_id) else ""


## The piece of furniture X would use now, or {} (outdoors, or none near).
func furniture_in_reach() -> Dictionary:
	if in_town_room():
		return (shops.rooms[town_inside] as InteriorLayout).furniture_near(interior_pos, tuning.num("shops.counter_reach_tiles"))
	if not is_indoors():
		return {}
	var layout: InteriorLayout = interiors[location]
	return layout.furniture_near(interior_pos, tuning.num("world.interact_reach_tiles"))


## The name shown over the piece X would use (Interior Art Guide: "what am I
## looking at?"), or "" for a piece with no name to show.
func furniture_label(f: Dictionary) -> String:
	if f.is_empty() or not content.has("text", "furn_" + str(f["kind"])):
		return ""
	return content.text("furn_" + str(f["kind"]))


func _interact_inside() -> void:
	var layout: InteriorLayout = interiors[location]
	var f := layout.furniture_near(interior_pos, tuning.num("world.interact_reach_tiles"))
	if f.is_empty():
		return
	if year.interact_inside(f):
		return
	match str(f["kind"]):
		"bed":
			if bed_taken(location):
				message.emit(content.text("msg_cabin_booked_note", {"party": park.booked_by}))
				return
			request_sleep()
		"catalog":
			open_catalog()
		"staff_board":
			open_staff_board()
		"radio":
			# Hollowpine Woods: Cedar Knob's radio needs its aerial; once it
			# works, any tower's radio can report in (regions.radio).
			if regions.radio(location):
				return
			tower_radio_listen(location)
		"radio_lake":
			if regions.radio(location):
				return
			far.lake_forecast()
		"job_spot":
			work_job_spot(str(f["id"]))
		"shelf":
			shelf_seen[location] = str((structures.shelves[location] as Inventory).to_array())
			storage_opened.emit(content.text("ui_shelf"), structures.shelves[location])
		"chest":
			# The chest stays the ranger's while guests have the bed, so it can
			# be stocked for them (tracker #57).
			storage_opened.emit(content.text("ui_chest"), structures.chests[str(f.get("store", location))])
		"stove":
			if structures.stove_lit(location):
				cooking_opened.emit()
			else:
				feed_stove()
		"note_board":
			read_note_board()
		"range":
			cooking_opened.emit()
		"pantry":
			food.pantry_x()
		"reading_chair":
			needs.add_energy(tuning.num("home.reading_chair_energy"))
			pass_minutes(tuning.integer("home.reading_chair_minutes"))
			message.emit(content.text("home_read_chair", {"n": tuning.integer("home.reading_chair_energy")}))
		"workbench":
			workbench_opened.emit()
		"find":
			discover(str(f["find"]))
		"exit":
			leave_building()


## A tower's radio, listened to: Static Tower's valve and dial, or the
## forecast and the quiet station ("Listen", once reporting in starts).
func tower_radio_listen(where: String) -> void:
	if where == "hemlock_tower":
		far.lake_forecast()
		return
	if where == "static_tower" and not jobs.unlocks.has("tower_forecast"):
		if jobs.is_active("tower_radio") and jobs.spot_open("tower_radio") and backpack.has("radio_valve"):
			work_job_spot("tower_radio")
		else:
			message.emit(content.text("jt_radio_hiss"))
		return
	# Phase 6b: Static Tower's dial, mended, tunes in the quiet station.
	if where == "static_tower" and jobs.is_active("piece_tower_dial") and jobs.spot_open("tower_dial"):
		work_job_spot("tower_dial")
		return
	if where == "static_tower" and jobs.unlocks.has("radio_dial"):
		use_radio()
		far.turn_dial()
		return
	use_radio()


func use_radio() -> PackedStringArray:
	radio_day = clock.absolute_day()
	# Fridays at seven: the Humdrum Hour.
	if slow.hour_on():
		var hl := slow.hour_lines()
		radio_heard.emit(hl)
		if location == "static_tower" and slow.hour_called != slow.week():
			var opts := []
			for r: Dictionary in content.rows("stories"):
				if talking.stories.has(str(r["id"])):
					opts.append({"id": str(r["id"]), "label": content.text(str(r["name"]))})
			if not opts.is_empty():
				opts.append({"id": "", "label": content.text("talk_bye")})
				choice_requested.emit("callin", content.text("hh_callin_title"), opts)
		return hl
	var fc := weather.forecast(clock.absolute_day())
	var names := []
	for w: String in fc["blocks"]:
		names.append(content.text(weather.row(w)["name"]))
	var lines := PackedStringArray([
		content.text("radio_header"),
		content.text("radio_block_morning", {"weather": names[0]}),
		content.text("radio_block_afternoon", {"weather": names[1]}),
		content.text("radio_block_evening", {"weather": names[2]}),
		content.text("radio_tomorrow", {"weather": content.text(weather.row(fc["tomorrow"])["name"]).to_lower()}),
	])
	var lp := park.lost_party()
	if not lp.is_empty():
		lines.append(content.text("msg_lost_radio", {"party": park.party_name(lp), "place": park.lost_place_name()}))
	# A lost party not yet searched for: Take it or Leave it (left, they
	# still turn up at the gate by morning).
	if not lp.is_empty() and jobs.lost_offer >= 0 and not _searching_lost():
		offer_lost_party("\n".join(lines))
		return lines
	radio_heard.emit(lines)
	return lines


func feed_stove() -> bool:
	if not is_indoors() or not structures.stove_minutes.has(location):
		return false
	var was_lit := structures.stove_lit(location)
	var mult := fire_burn_mult()
	if location == "test_cabin" and jobs.unlocks.has("cabin_chimney"):
		mult *= tuning.num("jobs.chimney_burn_mult")
	if not structures.feed_stove(location, backpack, mult):
		message.emit(content.text("msg_stove_no_wood"))
		return false
	message.emit(content.text("msg_stove_fed" if was_lit else "msg_stove_lit"))
	jobs.event("light", {"structure": location})
	return true


## Works a small thing a job asks about: tidies it, chops it, opens it.
func work_job_spot(id: String, sure: bool = false) -> void:
	if wellbeing.is_day_off():
		message.emit(wellbeing.refusal_line())
		return
	var r := jobs.spot_row(id)
	var tool := str(r.get("action", ""))
	if tool in ["axe", "hammer"] and not backpack.has(tool):
		message.emit(content.text("jt_spot_need", {"what": content.item_name(tool).to_lower()}))
		return
	# Building a new piece uses things up, so it asks first (tracker #131).
	# Short of something, work_spot says what's missing instead.
	var needs: Dictionary = r.get("needs", {})
	if not sure and jobs.is_new_piece(id) and needs.keys().all(func(it: String) -> bool: return have(it) >= int(needs[it])):
		pending_confirm = "build_spot:" + id
		confirm_requested.emit(pending_confirm, content.text("fx_build_confirm", {"verb": content.text(str(r.get("verb", "fb_verb_repair"))), "what": _lower_first(jobs.piece_name(id)), "needs": jobs.needs_text(needs)}))
		return
	var text := jobs.work_spot(id)
	if text != "":
		message.emit(text)
	_check_collapse()


## Uses the held item.
## Puts on a piece of clothing from the backpack; what it replaces goes
## into the backpack in its place (Phase 4, 4a step 6).
## Puts on a piece from the backpack or the spare clothes. What comes off
## goes with the spare clothes, so it never needs room in the backpack.
func put_on(item: String) -> bool:
	if not wardrobe.is_clothing(item):
		return false
	if wardrobe.spare.has(item):
		pass
	elif backpack.count(item) > 0:
		backpack.remove(item, 1)
	else:
		return false
	wardrobe.put_on(item)
	message.emit(content.text("msg_put_on", {"item": content.item_name(item).to_lower()}))
	clothes_changed.emit()
	return true


## Hangs a piece of clothing from a backpack or chest slot on the gear
## wall's spare pegs, out of the pack (0.7.9). Returns false if it isn't
## clothing.
func hang_up(inv: Inventory, i: int) -> bool:
	var item := inv.item_at(i)
	if item == "" or not wardrobe.is_clothing(item):
		return false
	var n := int(inv.slot(i)["count"])
	inv.remove(item, n)
	for k in n:
		wardrobe.keep(item)
	clothes_changed.emit()
	return true


func use_item() -> void:
	if pending_confirm != "":
		return
	if in_town:
		_use_in_town()
		return
	var item := selected_item()
	# The camp radio: the forecast, and the Hour on Fridays, anywhere.
	if item == "camp_radio":
		use_radio()
		return
	# A book in hand: read it, choosing how long (tracker #82, #90, #91).
	if item != "" and str(content.row("items", item).get("kind", "")) == "book":
		read_book_item(item)
		return
	# Decorating the station (Phase 4b): set down, pick up, move.
	if (location == Home.STATION or shelter_homes.has(location)) and (item == "" or content.has("furniture", item) or not home_here().carrying.is_empty()):
		decorate(item)
		return
	if item == "":
		return
	var row := content.row("items", item)
	if content.has("furniture", item) and not is_indoors():
		message.emit(content.text("home_only_station"))
		return
	# The garden: seeds, the watering can, the shovel on the plot.
	if not is_indoors() and garden.faced().x >= 0 and (row["kind"] == "seed" or item == "watering_can" or item == "shovel"):
		use_in_garden(item)
		return
	if row["kind"] == "clothing":
		put_on(item)
	elif row["kind"] == "food":
		eat(item)
	elif row["kind"] == "park_thing":
		place_park_thing()
	elif row["kind"] == "placeable" and row.has("lays"):
		lay_boardwalk()
	elif row["kind"] == "placeable":
		begin_place()
	elif row["kind"] == "kit":
		set_up_kit()
	elif row["kind"] == "page":
		discover(str(row["find"]))
	elif item in ["hammer", "axe"] and not is_indoors() and jobs.spot_in_reach(item, outdoor_pos, tuning.num("clearing.reach_tiles")) != "":
		work_job_spot(jobs.spot_in_reach(item, outdoor_pos, tuning.num("clearing.reach_tiles")))
	elif item == "hammer" and not is_indoors() and regions.hum_stone_in_reach(outdoor_pos, tuning.num("world.interact_reach_tiles")) >= 0:
		# The Hum Stones: the hammer strikes one, as X does (tracker #156).
		regions.strike(regions.hum_stone_in_reach(outdoor_pos, tuning.num("world.interact_reach_tiles")))
	elif item == "hammer":
		if bool(hammer().get("ok", false)):
			tool_landed.emit(item, ranger_tile() + facing_vector(), "hammer")
	elif item == "map":
		start_survey()
	elif item == "binoculars" and not is_indoors() and not in_town:
		var on := wildlife.toggle_binoculars()
		binoculars_changed.emit(on)
		message.emit(content.text("guide_binoculars_on" if on else "guide_binoculars_off"))
	elif item == "camera" and not is_indoors() and not in_town:
		photo_taken.emit(wildlife.take_photo())
	elif item == "axe":
		if not obstacle_in_reach("axe").is_empty():
			_landed(item, clear_obstacle())
		else:
			var r := chop()
			if bool(r.get("ok", false)):
				tool_landed.emit(item, r["tile"], "fell")
	elif item == "saw":
		_landed(item, clear_obstacle())
	elif item == "shovel":
		var t := ranger_tile() + facing_vector()
		if bool(dig().get("ok", false)):
			tool_landed.emit(item, t, "dirt")
	elif family_of(item) == "bedroll":
		make_camp()
	elif item == "firewood" and fire_ring_in_reach().x >= 0:
		light_fire_ring(fire_ring_in_reach())
	elif item == "firewood":
		if is_indoors() and (interiors[location] as InteriorLayout).find("stove").size() > 0:
			feed_stove()
		elif not camp.is_empty() and outdoor_pos.distance_to(Vector2(camp["fire"]) + Vector2(0.5, 0.5)) <= tuning.num("world.interact_reach_tiles"):
			feed_campfire()


## Tells the views a tool landed on an obstacle: what it was made of.
func _landed(tool: String, res: Dictionary) -> void:
	if not bool(res.get("ok", false)) or not res.has("origin"):
		return
	var id := str(res.get("id", ""))
	tool_landed.emit(tool, res["origin"], "trunk" if id == "fallen_trunk" else ("stone" if id.contains("rock") or id.contains("boulder") else "brush"))


func eat(item: String, from: Inventory = null) -> bool:
	var inv := from if from != null else backpack
	# More Food: a box opens, a staple is for cooking, a meal to heat.
	if from == null and inv.has(item) and food.before_eat(item):
		return false
	if not content.has("foods", item) or not inv.remove(item, 1):
		return false
	var food := content.row("foods", item).duplicate()
	if bool(food.get("cooked", false)):
		var k := skills.value("cooked_food", 1.0)
		food["energy"] = float(food["energy"]) * k
		food["warmth"] = float(food["warmth"]) * k
	var e0 := needs.energy
	var w0 := needs.warmth
	needs.eat(food)
	# Say what it did (tracker #32: hot soup seemed not to warm at all).
	var gains: Array[String] = []
	if needs.warmth > w0 + 0.5:
		gains.append(content.text("msg_ate_warmth", {"n": roundi(needs.warmth - w0)}))
	if needs.energy > e0 + 0.5:
		gains.append(content.text("msg_ate_energy", {"n": roundi(needs.energy - e0)}))
	var line := content.text("msg_drank" if is_drink(item) else "msg_ate", {"item": content.item_name(item).to_lower()})
	if not gains.is_empty():
		line += " " + content.text("msg_ate_gains", {"gains": ", ".join(gains)})
	var said := meal_eaten(item, food)
	if said != "":
		line += " " + said
	message.emit(line)
	return true


## Whether the ranger has one of these anywhere: the pack or the station's
## chest.
func owns_item(item: String) -> bool:
	if backpack.has(item):
		return true
	var c: Variant = structures.chests.get("ranger_station")
	return c != null and (c as Inventory).count(item) > 0


## Drinks are drunk, not eaten (tracker #114).
const DRINKS := ["coffee", "hot_chocolate", "tea", "rose_hip_tea", "milk"]


static func is_drink(item: String) -> bool:
	return item in DRINKS


## Phase 7: a proper meal, as Body and Heart notice it (A full life), or
## the meal buff (Just the job). Returns a line to add now and then.
func meal_eaten(item: String, food: Dictionary) -> String:
	var with_person := ""
	var near := town_person_in_reach()
	if near != "" and content.has("townsfolk", near) and town.hearts(near) >= tuning.integer("wellbeing.friend_hearts") - 1:
		with_person = near
	var where := "indoors"
	if in_town or in_town_room():
		where = "town"
	elif location == Home.STATION:
		where = "home"
	elif not is_indoors():
		where = "outdoors"
	if with_person != "" and bool(food.get("meal", false)):
		pastimes.moment("friend_meal", {"friend": shops.first_name(with_person)})
	return wellbeing.on_eat(item, food, with_person, where)


func hammer() -> Dictionary:
	if _day_off_refuses():
		return {"ok": false, "reason": "day_off"}
	if not is_indoors():
		# A sign or cairn in reach, not only the tile in front (tracker #56).
		var pt := placed_in_reach()
		if pt.x >= 0:
			return {"ok": take_down(pt), "reason": "took_down"}
		if camp_in_reach():
			return {"ok": pack_up_camp(), "reason": "packed_camp"}
		var th := thing_in_reach()
		if th.x >= 0:
			return {"ok": pick_up_park_thing(th), "reason": "picked_up"}
		var pad := pad_in_reach(tuning.num("facilities.reach_tiles"))
		if pad != "":
			return hammer_pad(pad)
	var target := ""
	for id in structures.ids():
		if not structures.is_open(id) and near_structure(id, tuning.num("repair.reach_tiles")):
			target = id
	if target == "":
		return {"ok": false, "reason": "nothing"}
	_crate_to_pack_for(target)
	var res := structures.repair_action(target, backpack)
	if not res["ok"]:
		message.emit(content.text("msg_repair_need_hammer" if res["reason"] == "no_tool" else "msg_repair_need_materials"))
		return res
	needs.spend(tuning.num("energy.repair_action") * skills.energy_for("repair"))
	skills.act("repair")
	var step_name := content.text(structures.step_row(target, res["step"])["name"])
	if res["opened"]:
		message.emit(content.text("msg_cabin_repaired"))
	elif res["step_finished"]:
		message.emit(content.text("msg_repair_step_done", {"step": step_name}))
	else:
		message.emit(content.text("msg_repair_progress", {"step": step_name, "done": res["done"], "total": res["total"]}))
	work_minutes(tuning.integer("repair.minutes_per_action"))
	_check_collapse()
	return res


# --- camping ------------------------------------------------------------------

func facing_vector() -> Vector2i:
	var dirs: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	return dirs[facing]


func _camp_spot_ok(t: Vector2i) -> bool:
	if not world.in_bounds(t) or world.is_solid(t):
		return false
	var g := world.ground_at(t)
	return g != "shallows" and g != "deep_water" and g != "rock"


## Lays out the bedroll where the ranger stands and lights a small fire in
## front, using one firewood. One camp at a time: making a new one moves it.
func make_camp() -> bool:
	if is_indoors():
		message.emit(content.text("msg_camp_bad_spot"))
		return false
	var bed := ranger_tile()
	var fire := bed + facing_vector()
	if not _camp_spot_ok(bed) or not _camp_spot_ok(fire):
		message.emit(content.text("msg_camp_bad_spot"))
		return false
	# The ember bedroll needs no firewood: it keeps the camp warm by itself.
	var ember := refit_of(tool_in_pack("bedroll")) == "ember_moss"
	if not ember and not backpack.remove("firewood", 1):
		message.emit(content.text("msg_camp_need_wood"))
		return false
	camp = {"bed": bed, "fire": fire, "fire_minutes": 0 if ember else fire_minutes_per_firewood(), "ember": ember, "bedroll": tool_in_pack("bedroll")}
	skills.act("make_camp")
	camp_changed.emit()
	message.emit(content.text("msg_camp_warm_bedroll" if ember else "msg_camp_made"))
	return true


## Whether the camp's bedroll or fire is within reach.
func camp_in_reach() -> bool:
	if camp.is_empty() or is_indoors():
		return false
	var reach := tuning.num("world.interact_reach_tiles")
	return outdoor_pos.distance_to(Vector2(camp["bed"]) + Vector2(0.5, 0.5)) <= reach or outdoor_pos.distance_to(Vector2(camp["fire"]) + Vector2(0.5, 0.5)) <= reach


## Packs up the camp: the bedroll is kept, the fire put out, the spot left
## clear (tracker #20: a camp made by mistake stayed until slept in).
func pack_up_camp() -> bool:
	if camp.is_empty():
		return false
	camp = {}
	camp_changed.emit()
	message.emit(content.text("msg_camp_packed"))
	return true


## Minutes one firewood burns, in a camp fire or a stove, after skills.
func fire_minutes_per_firewood() -> int:
	return roundi(skills.value("fire_minutes_per_firewood", tuning.num("camp.fire_minutes_per_firewood")))


## How much longer than tuned a fire burns, after skills.
func fire_burn_mult() -> float:
	return float(fire_minutes_per_firewood()) / tuning.num("camp.fire_minutes_per_firewood")


## Beside a camp made with the ember bedroll, which stays warm with no fire.
func near_warm_camp() -> bool:
	if is_indoors() or camp.is_empty() or not bool(camp.get("ember", false)):
		return false
	var r := tuning.num("camp.fire_radius_tiles")
	return outdoor_pos.distance_to(Vector2(camp["bed"]) + Vector2(0.5, 0.5)) <= r or outdoor_pos.distance_to(Vector2(camp["fire"]) + Vector2(0.5, 0.5)) <= r


func campfire_lit() -> bool:
	return not camp.is_empty() and int(camp["fire_minutes"]) > 0


func near_lit_fire() -> bool:
	if is_indoors():
		return false
	if park.fire_ring_lit_near(outdoor_pos, tuning.num("camp.fire_radius_tiles")):
		return true
	if gate_camp.near_lit_fire(outdoor_pos, tuning.num("camp.fire_radius_tiles")):
		return true
	if not campfire_lit():
		return false
	return outdoor_pos.distance_to(Vector2(camp["fire"]) + Vector2(0.5, 0.5)) <= tuning.num("camp.fire_radius_tiles")


## Feeds the camp fire with one firewood.
func feed_campfire() -> bool:
	if camp.is_empty() or not backpack.remove("firewood", 1):
		message.emit(content.text("msg_camp_need_wood"))
		return false
	camp["fire_minutes"] = int(camp["fire_minutes"]) + fire_minutes_per_firewood()
	camp_changed.emit()
	message.emit(content.text("msg_camp_fire_fed"))
	return true


## Sleeping at camp: the next morning at 6:00, partly rested (more with the
## ember bedroll or the Camp hand specialty). The ranger packs up the bedroll
## and puts out the fire, and the game saves.
func camp_sleep() -> void:
	wellbeing.on_sleep(wellbeing.bedroll_place())
	clock.start_next_day(tuning.integer("time.day_start_minute"))
	var ember := bool(camp.get("ember", false))
	var ef := tuning.num("refits.ember_bedroll_restore") if ember else tuning.num("camp.wake_energy_fraction")
	var wf := tuning.num("refits.ember_bedroll_restore") if ember else tuning.num("camp.wake_warmth_fraction")
	var extra := skills.value("camp_restore", 0.0)
	var bonus := float(content.row("items", str(camp.get("bedroll", "bedroll"))).get("rest_bonus", 0.0))
	ef += bonus
	wf += bonus
	needs.set_values(
		maxf(needs.energy, minf(needs.max_energy(), needs.max_energy() * ef + extra)),
		maxf(needs.warmth, minf(needs.max_warmth(), needs.max_warmth() * wf + extra)))
	location = ""
	outdoor_pos = Vector2(camp["bed"]) + Vector2(0.5, 0.5)
	facing = FACING_DOWN
	camp = {}
	camp_changed.emit()
	var woke := wake_lines()
	save_game()
	message.emit(content.text("msg_camp_woke"))
	if not first.on_sleep(woke):
		_tell_morning(woke)


# --- chopping trees -------------------------------------------------------------

func _is_choppable(t: Vector2i) -> bool:
	var trees: Array = tuning.value("axe.trees")
	return trees.has(world.object_at(t)) and not chopped.has(t) and not _kept_trees().has(t)


## Trees the axe leaves alone: the dead tree that marks the fork (tuning
## axe.keep, in the first ring's tiles), though the burn's dead trees are
## felled (tracker #31).
var _kept_tree_set: Dictionary = {}
func _kept_trees() -> Dictionary:
	if _kept_tree_set.is_empty():
		for p: Array in tuning.value("axe.keep")["ring_one_tiles"]:
			_kept_tree_set[world.r1(int(p[0]), int(p[1]))] = true
		_kept_tree_set[Vector2i(-99999, -99999)] = true   # filled, even if there are none
	return _kept_tree_set


## The tree the axe would hit: the one in front if any, else the nearest in reach.
func tree_in_reach() -> Vector2i:
	var reach := tuning.num("axe.reach_tiles")
	var front := ranger_tile() + facing_vector()
	if _is_choppable(front) and outdoor_pos.distance_to(Vector2(front) + Vector2(0.5, 0.5)) <= reach + 0.5:
		return front
	var best := Vector2i(-1, -1)
	var best_d := reach
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := ranger_tile() + Vector2i(dx, dy)
			var d := outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d <= best_d and _is_choppable(t):
				best_d = d
				best = t
	return best


func _set_chopped(t: Vector2i, day: int) -> void:
	if day < 0:
		chopped.erase(t)
		world.set_cleared(t, false)
	else:
		chopped[t] = day
		world.set_cleared(t, true)
	tree_changed.emit(t)


func chop() -> Dictionary:
	if is_indoors():
		return {"ok": false}
	if _day_off_refuses():
		return {"ok": false, "reason": "day_off"}
	if not backpack.has("axe"):
		message.emit(content.text("msg_chop_need_axe"))
		return {"ok": false}
	var t := tree_in_reach()
	if t.x < 0:
		message.emit(content.text("msg_no_tree"))
		return {"ok": false}
	var extra := int((tuning.value("axe.firewood_extra") as Dictionary).get(world.object_at(t), 0))
	_set_chopped(t, clock.absolute_day())
	var n := roundi(skills.value("chop_firewood", tuning.num("axe.firewood"))) + extra
	var left := backpack.add("firewood", n)
	needs.spend(tuning.num("axe.energy") * skills.energy_for("chop"))
	skills.act("chop")
	message.emit(content.text("msg_chopped", {"n": n}))
	if left > 0:
		left = to_ground("firewood", left)
	work_minutes(tuning.integer("axe.minutes"))
	_check_collapse()
	return {"ok": true, "tile": t, "firewood": n}


func _regrow_trees() -> void:
	var days := tuning.integer("axe.regrow_days")
	var box: Array = tuning.value("movement.ranger_box_tiles")
	var size := Vector2(float(box[0]), float(box[1]))
	for t: Vector2i in chopped.keys():
		if clock.absolute_day() - int(chopped[t]) < days:
			continue
		# M0 blocker (Mark's play test): never over trail the ranger dug or
		# boards laid on the stump; the stump stays a stump under them.
		if dug.has(t) or boardwalk.has(t):
			continue
		# Never grow a tree where the ranger stands or the camp is.
		var here := Rect2(outdoor_pos - size / 2.0, size)
		if not is_indoors() and here.intersects(Rect2(Vector2(t), Vector2.ONE)):
			continue
		if not camp.is_empty() and (camp["bed"] == t or camp["fire"] == t):
			continue
		_set_chopped(t, -1)


# --- clearing and building trail ---------------------------------------------

func _reset_land() -> void:
	for t: Vector2i in cleared.keys():
		_set_cleared(t, "", false)
	for t: Vector2i in dug.keys():
		_set_dug(t, false)
	for t: Vector2i in placed.keys():
		placed.erase(t)
		land_changed.emit(t)
	for t: Vector2i in boardwalk.keys():
		_set_boardwalk(t, false)
	clearing_progress = {}


func land_to_dict() -> Dictionary:
	return {
		"cleared": cleared.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, cleared[t]]),
		"progress": clearing_progress.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, clearing_progress[t]]),
		"dug": dug.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y]),
		"placed": placed.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y, placed[t]["item"], placed[t]["place"]]),
		"boardwalk": boardwalk.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y]),
	}


func land_from_dict(d: Dictionary) -> void:
	_reset_land()
	for e: Array in d.get("cleared", []):
		_set_cleared(Vector2i(int(e[0]), int(e[1])), str(e[2]), true)
	for e: Array in d.get("progress", []):
		clearing_progress[Vector2i(int(e[0]), int(e[1]))] = int(e[2])
	for e: Array in d.get("dug", []):
		_set_dug(Vector2i(int(e[0]), int(e[1])), true)
	for e: Array in d.get("placed", []):
		var t := Vector2i(int(e[0]), int(e[1]))
		placed[t] = {"item": str(e[2]), "place": str(e[3])}
		land_changed.emit(t)
	for e: Array in d.get("boardwalk", []):
		_set_boardwalk(Vector2i(int(e[0]), int(e[1])), true)
	_clear_trees_off_trail()


## Saves from before 0.11.11, where a stump regrew over dug trail: the tree
## comes off the trail again (a stump, as the ranger left it).
func _clear_trees_off_trail() -> void:
	var trees: Array = tuning.value("axe.trees")
	for t: Vector2i in dug.keys() + boardwalk.keys():
		if trees.has(world.object_at(t)) and not chopped.has(t) and not _kept_trees().has(t):
			_set_chopped(t, clock.absolute_day())


func _obstacle_row_for(kind: String) -> Dictionary:
	for r: Dictionary in content.rows("obstacles"):
		if r["object"] == kind:
			return r
	return {}


## The obstacle covering a tile: {"origin", "id"}, or empty.
func obstacle_at(t: Vector2i) -> Dictionary:
	for dx in range(0, 3):
		var o := t - Vector2i(dx, 0)
		var kind := world.object_at(o)
		if kind == "" or cleared.has(o):
			continue
		var row := _obstacle_row_for(kind)
		if row.is_empty():
			continue
		var size: Array = world.object_type(kind)["size"]
		if dx < int(size[0]):
			return {"origin": o, "id": row["id"]}
	return {}


## The obstacle a tool would work on: the one in front, else the nearest in
## reach. With a tool given, only obstacles that tool clears.
func obstacle_in_reach(tool: String = "") -> Dictionary:
	if is_indoors():
		return {}
	var reach := tuning.num("clearing.reach_tiles")
	var front := ranger_tile() + facing_vector()
	var best := {}
	var best_d := INF
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := ranger_tile() + Vector2i(dx, dy)
			var ob := obstacle_at(t)
			if ob.is_empty():
				continue
			if tool != "" and content.row("obstacles", ob["id"])["tool"] != tool:
				continue
			var d := outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d > reach + 0.5:
				continue
			if t == front:
				d -= 1.0
			if d < best_d:
				best_d = d
				best = ob
	return best


func _set_cleared(origin: Vector2i, id: String, on: bool) -> void:
	var kind := world.object_at(origin)
	var size: Array = world.object_type(kind).get("size", [1, 1]) if kind != "" else [1, 1]
	for dy in int(size[1]):
		for dx in int(size[0]):
			world.set_cleared(origin + Vector2i(dx, dy), on)
	if on:
		cleared[origin] = id
	else:
		cleared.erase(origin)
	clearing_progress.erase(origin)
	land_changed.emit(origin)


## One action on the obstacle in reach. Each obstacle needs its own tool and
## takes its set number of actions, each costing time and energy.
func clear_obstacle() -> Dictionary:
	if _day_off_refuses():
		return {"ok": false, "reason": "day_off"}
	var ob := obstacle_in_reach()
	if ob.is_empty():
		message.emit(content.text("msg_nothing_to_clear"))
		return {"ok": false, "reason": "nothing"}
	var row := content.row("obstacles", ob["id"])
	var what := content.text(row["name"])
	var tool: String = row["tool"]
	if not backpack.has(tool):
		message.emit(content.text("msg_clear_need_tool", {"tool": content.item_name(tool).to_lower(), "what": what}))
		return {"ok": false, "reason": "no_tool"}
	var key := "clearing." + str(ob["id"])
	var origin: Vector2i = ob["origin"]
	var done := int(clearing_progress.get(origin, 0)) + 1
	# Each obstacle's experience: a cut at a fallen trunk, or clearing brush.
	var action := "trunk_chop" if ob["id"] == "fallen_trunk" else "clear_brush"
	var total := tuning.integer(key + ".actions")
	if ob["id"] == "fallen_trunk":
		total = roundi(skills.value("trunk_actions", total))
	total = maxi(1, total)
	needs.spend(tuning.num(key + ".energy") * skills.energy_for(action))
	var finished := done >= total
	if ob["id"] == "fallen_trunk":
		skills.act(action)
	if finished:
		_set_cleared(origin, ob["id"], true)
		if ob["id"] != "fallen_trunk":
			skills.act(action)
		message.emit(content.text("msg_cleared", {"what": what}))
		var gives: Dictionary = row.get("gives", {})
		for item: String in gives:
			var over := backpack.add(item, int(gives[item]))
			if over > 0:
				to_ground(item, over)
	else:
		clearing_progress[origin] = done
		message.emit(content.text("msg_clear_progress", {"what": what, "done": done, "total": total}))
	var minutes := float(tuning.integer(key + ".minutes"))
	if ob["id"] == "brush":
		minutes = skills.value("brush_minutes", minutes)
	if minutes > 0.0:
		work_minutes(roundi(minutes))
	_check_collapse()
	return {"ok": true, "id": ob["id"], "origin": origin, "done": done, "total": total, "cleared": finished}


func can_dig(t: Vector2i) -> bool:
	if not world.in_bounds(t) or world.is_solid(t) or dug.has(t):
		return false
	if jobs.spot_blocks_dig(t):
		return false
	var diggable: Array = tuning.value("trail.diggable")
	if not diggable.has(world.ground_at(t)):
		return false
	if not camp.is_empty() and (camp["bed"] == t or camp["fire"] == t):
		return false
	return true


func _set_dug(t: Vector2i, on: bool) -> void:
	if on:
		dug[t] = true
		world.set_ground(t, "trail")
	else:
		dug.erase(t)
		world.set_ground(t, "")
	map.touch(t)
	land_changed.emit(t)


## Digs the faced tile (and more, if tuned) into trail.
func dig() -> Dictionary:
	if is_indoors():
		return {"ok": false}
	if _day_off_refuses():
		return {"ok": false, "reason": "day_off"}
	if not backpack.has("shovel"):
		message.emit(content.text("msg_dig_need_shovel"))
		return {"ok": false, "reason": "no_tool"}
	var made: Array[Vector2i] = []
	var t := ranger_tile() + facing_vector()
	if park.diggings.has(t):
		park.fill_digging(t)
		message.emit(content.text("msg_badger_dig_filled"))
		work_minutes(tuning.integer("trail.minutes"))
		return {"ok": true, "tiles": [t]}
	# Something buried here comes up first.
	if forage.magic_at(t) != "" and forage.has_magic(t, clock.absolute_day(), forage_ctx()):
		return dig_up(t)
	# Phase 6a: the shovel on trail widens it to cart trail.
	if world.ground_at(t) in ["trail", "boards"] and not vehicles.is_cart_trail(t):
		var wide := vehicles.widen(t, facing_vector())
		if wide.is_empty():
			message.emit(content.text("msg_cant_dig"))
			return {"ok": false, "reason": "here"}
		needs.spend(tuning.num("trail.energy") * skills.value("dig_energy", 1.0) * skills.energy_for("dig_tile"))
		skills.act("dig_tile", wide.size())
		message.emit(content.text("fb_widened"))
		work_minutes(tuning.integer("trail.minutes"))
		_check_collapse()
		return {"ok": true, "tiles": wide}
	for i in dig_tiles():
		if not can_dig(t):
			break
		_set_dug(t, true)
		made.append(t)
		t += facing_vector()
	if made.is_empty():
		message.emit(content.text("msg_cant_dig"))
		return {"ok": false, "reason": "here"}
	needs.spend(tuning.num("trail.energy") * skills.value("dig_energy", 1.0) * skills.energy_for("dig_tile"))
	skills.act("dig_tile", made.size())
	message.emit(content.text("msg_dug"))
	work_minutes(tuning.integer("trail.minutes"))
	_check_collapse()
	return {"ok": true, "tiles": made}


# --- trail travel --------------------------------------------------------------

## The places trail travel can reach: the station and every site found.
## {id: door point}.
func travel_places() -> Dictionary:
	var out := {"ranger_station": door_front("ranger_station")}
	for r: Dictionary in content.rows("sites"):
		if jobs.travel_open.has(r["id"]):
			out[r["id"]] = site_door(r["id"])
	if jobs.travel_open.has("bridge"):
		out["bridge"] = world.spawn("bridge")
	return out


func travel_name(id: String) -> String:
	if id == "ranger_station":
		return content.text("ui_place_station")
	if id == "bridge":
		return content.text("ui_place_bridge_end")
	if not content.has("sites", id):
		return id
	return content.text(content.row("sites", id)["name"])


## Counts an arrival each time the ranger comes to a place after being well
## away from it.
func _watch_visits() -> void:
	var places := travel_places()
	if _near_place != "" and places.has(_near_place) and outdoor_pos.distance_to(places[_near_place]) > tuning.num("travel.leave_radius_tiles"):
		_near_place = ""
	for id: String in places:
		if id != _near_place and outdoor_pos.distance_to(places[id]) <= tuning.num("travel.arrive_radius_tiles"):
			_near_place = id
			visits[id] = int(visits.get(id, 0)) + 1
			break


## The ground a trail search sees: a badgers' digging is still the trail, a
## hole to fill and not a break that cuts every site past it off (tracker #163).
func trail_ground_at(t: Vector2i) -> String:
	var g := world.ground_at(t)
	if g == "dug_earth" and park.diggings.has(t):
		return "trail"
	return g


## Steps along trail, boardwalk and short fords from tile a to every trail
## tile it joins: {tile: steps}. The same ground site_reached walks on.
func _trail_steps_from(a: Vector2i) -> Dictionary:
	var grounds: Array = tuning.value("sites.reach_grounds")
	var ford_max := tuning.integer("sites.ford_max_tiles")
	var steps := {a: 0}
	var run := {a: 0}
	var queue: Array[Vector2i] = [a]
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var t := queue[head]
		head += 1
		for d in dirs:
			var n := t + d
			if steps.has(n) or world.is_solid(n):
				continue
			var g := trail_ground_at(n)
			var r := 0
			if g == "shallows":
				r = int(run[t]) + 1
				if r > ford_max:
					continue
			elif not grounds.has(g):
				continue
			steps[n] = int(steps[t]) + 1
			run[n] = r
			queue.append(n)
	return steps


## The trail tile under or right beside the ranger, or (-1, -1).
func _trail_start() -> Vector2i:
	var grounds: Array = tuning.value("sites.reach_grounds")
	var here := ranger_tile()
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if grounds.has(world.ground_at(here + d)) and not world.is_solid(here + d):
			return here + d
	return Vector2i(-1, -1)


func travel_minutes_per_tile() -> float:
	var game_min_per_sec := tuning.num("time.minutes_per_step") / tuning.num("time.real_seconds_per_step")
	return game_min_per_sec / tuning.num("movement.trail_speed_tiles") * tuning.num("travel.time_mult")


## Where the ranger can walk the trail to from here, in one go:
## [{id, label, minutes}]. Only from the trail, outdoors, to places arrived at
## often enough and joined to here by trail. Empty when none.
func travel_options() -> Array:
	var out := []
	if is_indoors() or survey_steps_left > 0 or not bool(tuning.value("travel.enabled")):
		return out
	var start := _trail_start()
	if start.x < 0:
		return out
	var steps := _trail_steps_from(start)
	var places := travel_places()
	for id: String in places:
		if outdoor_pos.distance_to(places[id]) <= tuning.num("travel.arrive_radius_tiles"):
			continue
		# Trail travel reaches a place when trail comes within a few tiles of
		# its door, as a site counts as joined (tracker #15).
		var door := Vector2i(places[id])
		var best := -1
		var r := tuning.integer("sites.spot_reach_tiles")
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := door + Vector2i(dx, dy)
				if steps.has(t) and Vector2(t).distance_to(Vector2(door)) <= r and (best < 0 or int(steps[t]) < best):
					best = int(steps[t])
		if best < 0:
			continue
		var minutes := roundi(best * travel_minutes_per_tile())
		out.append({"id": id, "label": content.text("ui_travel_to", {"name": travel_name(id), "time": content.text("ui_hours_minutes", {"h": minutes / 60, "m": minutes % 60})}), "minutes": minutes})
	out = _travel_short_list(out, places)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["minutes"]) < int(b["minutes"]))
	return out


## Walks the trail to a place in one go: the time passes and the walk tires
## the ranger as walking does; the way is not seen again.
func travel_to(id: String) -> bool:
	var opt := {}
	for o: Dictionary in travel_options():
		if o["id"] == id:
			opt = o
	if opt.is_empty():
		message.emit(content.text("msg_travel_cant"))
		return false
	if wellbeing.turns_back(outdoor_pos, travel_places()[id]):
		message.emit(wellbeing.pick("day_off", "turn_back"))
		return false
	outdoor_pos = travel_places()[id]
	facing = FACING_DOWN
	_near_place = id
	_traveling = true
	pass_minutes(int(opt["minutes"]))
	_traveling = false
	_update_trace()
	traveled.emit()
	message.emit(content.text("msg_traveled", {"name": travel_name(id)}))
	_check_collapse()
	return true


# --- dropping and throwing away ------------------------------------------------

## What won't fit in the backpack lands on the ground where the ranger
## stands, as a pile to pick up later (tracker #74). Returns what didn't fit
## even there.
func to_ground(item: String, n: int) -> int:
	if n <= 0 or is_indoors():
		return n
	var t := ranger_tile()
	if not piles.has(t):
		piles[t] = Inventory.new(content, tuning.integer("storage.pile_slots"))
	var left := (piles[t] as Inventory).add(item, n)
	if left < n:
		message.emit(content.text("msg_full_to_ground", {"n": n - left, "item": content.item_name(item).to_lower()}))
		piles_changed.emit()
	else:
		message.emit(content.text("msg_backpack_full"))
	tidy_piles()
	return left


## Drops the stack in slot i of an inventory: on the ground where the ranger
## stands, or, indoors, into the building's chest. Returns true if it went.
func drop_slot(inv: Inventory, i: int) -> bool:
	var s := inv.slot(i)
	if s.is_empty():
		return false
	# M0 fix 4 (P1): the town has nowhere to put things down. Its street and
	# rooms aren't "indoors", and the park position is the gate, so a drop
	# here used to make a pile at the park gate.
	if in_town:
		message.emit(content.text("msg_drop_full"))
		return false
	# A favor thing is never dropped by accident outdoors.
	if not is_indoors() and str(content.row("items", str(s["item"])).get("kind", "")) == "favor":
		message.emit(content.text("msg_favor_no_drop"))
		return false
	# A job's own thing (the good board) stays with the ranger.
	if str(content.row("items", str(s["item"])).get("kind", "")) == "job":
		message.emit(content.text("fd_job_item_keep"))
		return false
	var into: Inventory = null
	if is_indoors():
		into = structures.chests.get(location, null)
		if into == null or into == inv:
			message.emit(content.text("msg_drop_indoors"))
			return false
	else:
		var t := ranger_tile()
		if not piles.has(t):
			piles[t] = Inventory.new(content, tuning.integer("storage.pile_slots"))
		into = piles[t]
		if into == inv:
			return false
	var item: String = s["item"]
	var n := int(s["count"])
	inv.take_slot(i)
	var left := into.add(item, n)
	if left > 0:
		inv.add(item, left)
	if left >= n:
		message.emit(content.text("msg_drop_full"))
		tidy_piles()
		return false
	message.emit(content.text("msg_dropped_chest" if is_indoors() else "msg_dropped", {"n": n - left, "item": content.item_name(item).to_lower()}))
	piles_changed.emit()
	return true


## Throws away the stack in slot i for good. Tools are kept: they can be
## dropped instead.
func trash_slot(inv: Inventory, i: int) -> bool:
	var s := inv.slot(i)
	if s.is_empty():
		return false
	if str(content.row("items", s["item"]).get("kind", "")) in ["tool", "page"]:
		message.emit(content.text("msg_trash_tool"))
		return false
	if str(content.row("items", s["item"]).get("kind", "")) == "job":
		message.emit(content.text("fd_job_item_keep"))
		return false
	inv.take_slot(i)
	message.emit(content.text("msg_trashed", {"n": int(s["count"]), "item": content.item_name(s["item"]).to_lower()}))
	return true


## A pile of dropped things in reach, or (-1, -1).
func pile_in_reach() -> Vector2i:
	if is_indoors():
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var best_d := tuning.num("world.interact_reach_tiles") + 0.5
	for t: Vector2i in piles:
		var d := outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5))
		if d <= best_d and not (piles[t] as Inventory).is_empty():
			best_d = d
			best = t
	return best


## Forgets piles that are empty now, and has the rest drawn afresh.
func tidy_piles() -> void:
	for t: Vector2i in piles.keys():
		if (piles[t] as Inventory).is_empty():
			piles.erase(t)
	piles_changed.emit()


# --- crafting (phase 2b) ---------------------------------------------------------

## The recipes listed at a station: anywhere (the Crafting page), workbench
## (everything but cooking) or fire.
func recipes_at(station: String) -> Array:
	return content.rows("recipes").filter(func(r: Dictionary) -> bool:
		if station == "workbench":
			return r["station"] == "workbench" or r["station"] == "anywhere"
		# More Food: the stove's own recipes aren't for a campfire.
		if station == "fire" and food.hidden_here(r):
			return false
		return r["station"] == station)


## In a building with a workbench (the station's, or one set up from a kit).
func at_workbench() -> bool:
	return is_indoors() and not (interiors[location] as InteriorLayout).find("workbench").is_empty()


## The building's chest, when its things count for making: at a workbench or a
## lit stove inside that building. Otherwise null.
func craft_chest() -> Inventory:
	if not is_indoors() or not structures.chests.has(location):
		return null
	if at_workbench() or can_cook_here():
		return structures.chests[location]
	return null


## The workbench's own small box in this building, when the ranger is at a
## workbench; otherwise null. Made things go in it when the backpack is
## full, and what is in it counts for making (tracker #4).
func bench_box() -> Inventory:
	if not at_workbench():
		return null
	if not bench_boxes.has(location):
		bench_boxes[location] = Inventory.new(content, tuning.integer("storage.bench_slots"))
	return bench_boxes[location]


## Every container in reach while inside a building (Talking and Favors
## spec): its chests, the workbench's box and the supply shelf, wherever
## the ranger stands in the room. Outdoors, none.
func stores_in_reach() -> Array[Inventory]:
	var out: Array[Inventory] = []
	if in_town:
		return out
	# Site Jobs Rework: outdoors, a site's supply crate nearby is at hand.
	if not is_indoors():
		for inv: Inventory in park.crates_near(outdoor_pos, tuning.num("site_jobs.crate_reach_tiles")).values():
			out.append(inv)
		return out
	if structures.chests.has(location):
		out.append(structures.chests[location])
	var layout: InteriorLayout = interiors.get(location, null)
	if layout != null:
		for f: Dictionary in layout.furniture:
			if f.has("store") and structures.chests.has(str(f["store"])) and not out.has(structures.chests[str(f["store"])]):
				out.append(structures.chests[str(f["store"])])
	if bench_boxes.has(location):
		out.append(bench_boxes[location])
	if structures.shelves.has(location):
		out.append(structures.shelves[location])
	# More Food: the station's pantry, wherever the ranger stands inside.
	if location == Home.STATION:
		out.append(home.pantry)
	return out


## How many of an item are at hand: the backpack, and inside a building
## every container there, without moving anything.
func have(item: String) -> int:
	# More Food: "any deli sandwich" counts each kind.
	var group := food.members(item)
	if not group.is_empty():
		var g := 0
		for m: String in group:
			g += have(m)
		return g
	var n := backpack.count(item)
	for inv: Inventory in stores_in_reach():
		n += inv.count(item)
	return n


func has_tool(family: String) -> bool:
	if backpack.find_family(family) >= 0:
		return true
	for inv: Inventory in stores_in_reach():
		if inv.find_family(family) >= 0:
			return true
	return false


## Takes n of an item: from the backpack first, then the workbench's box,
## then the room's other containers.
func _take(item: String, n: int) -> void:
	var group := food.members(item)
	if not group.is_empty():
		var want := n
		for m: String in group:
			var k := mini(want, have(m))
			if k > 0:
				_take(m, k)
				want -= k
		return
	var left := n
	var from: Array = [backpack, bench_box()]
	# More Food: cooking in the station uses the pantry first.
	if location == Home.STATION:
		from.push_front(home.pantry)
	from.append_array(stores_in_reach())
	for inv: Inventory in from:
		if inv == null or left <= 0:
			continue
		var k := mini(left, inv.count(item))
		if k > 0:
			inv.remove(item, k)
			left -= k


## Whether the ranger can make things of this station here.
func station_ok(station: String) -> bool:
	match station:
		"anywhere":
			return true
		"workbench":
			return at_workbench()
		"fire":
			return can_cook_here()
	return false


## The magic slot a recipe shows: the variant whose ingredient the ranger has
## had the idea for, or {}. The slot is invisible until then.
func slot_variant(recipe_id: String) -> Dictionary:
	for v: Dictionary in content.rows("magic_variants"):
		if v["recipe"] == recipe_id and ideas_had.has(v["ingredient"]):
			return v
	return {}


## "" if the recipe can be made now, or the text id saying why not.
func craft_problem(recipe_id: String) -> String:
	if not recipes_known.has(recipe_id):
		return "msg_craft_missing"
	var r := content.row("recipes", recipe_id)
	if bool(r.get("once", false)) and _made_once(recipe_id):
		return "msg_craft_missing"
	if not station_ok(r["station"]):
		return "msg_cook_need_fire" if r["station"] == "fire" else "msg_craft_need_workbench"
	if food.hidden_here(r):
		return "msg_cook_need_stove"
	if r.has("tool") and not has_tool(str(r["tool"])):
		return "msg_craft_need_tool"
	if r.has("refit"):
		var v := slot_variant(recipe_id)
		if v.is_empty() or not has_tool(str(r["refit"])) or have(v["ingredient"]) < 1:
			return "msg_craft_missing"
		return ""
	for k: String in r["inputs"]:
		if have(k) < int(r["inputs"][k]):
			return "msg_craft_missing"
	var res: Dictionary = r["result"]
	if res.has("item"):
		# Room is counted after the inputs leave the backpack.
		var after := Inventory.new(content, backpack.size())
		after.from_array(backpack.to_array())
		for k: String in r["inputs"]:
			after.remove(k, mini(int(r["inputs"][k]), after.count(k)))
		var box := bench_box()
		if after.room_for(res["item"]) < int(res["count"]) and (box == null or box.room_for(res["item"]) < int(res["count"])):
			return "msg_backpack_full"
	return ""


func _made_once(recipe_id: String) -> bool:
	return recipe_id == "pack_frame" and pack_frame


## What a recipe needs and what is at hand: {name, inputs, can}.
func recipe_status(recipe_id: String) -> Dictionary:
	var r := content.row("recipes", recipe_id)
	var inputs := []
	for k: String in r["inputs"]:
		inputs.append({"item": k, "need": int(r["inputs"][k]), "have": have(k)})
	return {"name": content.text(r["name"]), "inputs": inputs, "can": craft_problem(recipe_id) == ""}


func recipe_line(recipe_id: String) -> String:
	var st := recipe_status(recipe_id)
	var parts: PackedStringArray = []
	for e: Dictionary in st["inputs"]:
		parts.append(content.text("ui_recipe_input", {"name": content.item_name(e["item"]), "have": e["have"], "need": e["need"]}))
	return content.text("ui_recipe_line", {"name": st["name"], "inputs": ", ".join(parts)})


## Makes a recipe here. A refit takes the ranger's tool and the magical
## ingredient in its slot, and gives back the changed tool in the same place.
## Making anything takes the tuned time and no energy.
func craft(recipe_id: String) -> bool:
	if not content.has("recipes", recipe_id):
		return false
	var why := craft_problem(recipe_id)
	var r := content.row("recipes", recipe_id)
	if why != "":
		message.emit(content.text(why, {"tool": content.item_name(str(r.get("tool", "saw"))).to_lower()}))
		return false
	# First Days: carving the sign opens the naming card; the board is used
	# once a name is carved (FirstDays.carve).
	if str((r["result"] as Dictionary).get("effect", "")) == "carve_sign":
		first.hint("carve")
		first.naming_requested.emit()
		return true
	_hold_ideas = true
	if r.has("refit"):
		var v := slot_variant(recipe_id)
		var family: String = r["refit"]
		_take(v["ingredient"], 1)
		var inv := backpack
		var i := backpack.find_family(family)
		for other: Inventory in stores_in_reach():
			if i < 0 and other != null:
				inv = other
				i = inv.find_family(family)
		inv.replace_at(i, v["result"])
		message.emit(content.text("msg_refitted", {"tool": content.item_name(family).to_lower(), "ingredient": content.item_name(v["ingredient"]).to_lower()}))
	else:
		for k: String in r["inputs"]:
			_take(k, int(r["inputs"][k]))
		var res: Dictionary = r["result"]
		if str(res.get("effect", "")) == "pack_frame":
			_set_pack_frame(true)
			message.emit(content.text("msg_pack_frame"))
		else:
			var name := content.item_name(res["item"]).to_lower()
			var left := backpack.add(res["item"], int(res["count"]))
			if left > 0 and bench_box() != null:
				# The backpack is full: what is left goes in the bench's box.
				bench_box().add(res["item"], left)
				# A meal made with a full pack: eat it now, or leave it in
				# the box (tracker #109: the pancakes seemed to vanish).
				if content.has("foods", str(res["item"])):
					_cooked_full = str(res["item"])
				else:
					message.emit(content.text("msg_crafted_to_box", {"item": name}))
			elif left > 0:
				# Nowhere else: on the ground, never lost.
				to_ground(str(res["item"]), left)
			else:
				message.emit(content.text("msg_cooked" if r["station"] == "fire" else "msg_crafted", {"item": name}))
	_hold_ideas = false
	if r["station"] == "fire":
		skills.act("cook")
		_cooked_7b(r)
		food.on_cooked(r)
	elif r["station"] == "workbench":
		skills.act("workbench")
	_check_ideas()
	work_minutes(tuning.integer("crafting.minutes"))
	_check_collapse()
	if _cooked_full != "":
		var item := _cooked_full
		_cooked_full = ""
		var nm := content.item_name(item).to_lower()
		choice_requested.emit("cooked_full:" + item, content.text("cook_full_title", {"item": nm}), [
			{"id": "eat", "label": content.text("cook_full_drink" if is_drink(item) else "cook_full_eat", {"item": nm})},
			{"id": "", "label": content.text("cook_full_leave")}])
	return true


var _cooked_full: String = ""   # a meal that went in the workbench box, to offer eating


## The pack frame: the backpack grows to its tuned size, keeping every item.
## How many backpack slots the item bar shows, and number keys reach.
func bar_slots() -> int:
	return mini(tuning.integer("storage.bar_slots"), backpack.size())


## A pack bought at the Outfitters (0.9.6): "frame" or "expedition".
func buy_pack(kind: String) -> void:
	if kind == "expedition":
		expedition_pack = true
	_set_pack_frame(true)


func _set_pack_frame(on: bool) -> void:
	pack_frame = on
	var n := tuning.integer("crafting.pack_frame_slots") if on else tuning.integer("storage.backpack_slots")
	if on and expedition_pack:
		n = tuning.integer("storage.expedition_pack_slots")
	if backpack.size() != n:
		if n < backpack.size():
			backpack.clear()
		backpack.resize(n)
		selected_slot = mini(selected_slot, n - 1)
		backpack_grew.emit()


## The choices at a station: [{id, label, enabled}]. A refit shows its magic
## slot, marked with a question mark; the game never says what it will do.
## At a fire, adding firewood comes first.
func recipe_options(station: String) -> Array:
	var out := []
	if station == "fire":
		out.append({"id": "#firewood", "label": content.text("ui_add_firewood", {"n": backpack.count("firewood")}), "enabled": backpack.has("firewood")})
	# The Crafting page (K) lists every recipe known, wherever it is made; a
	# workbench or fire lists its own.
	var rows: Array = content.rows("recipes") if station == "anywhere" else recipes_at(station)
	if station == "workbench":
		var box := bench_box()
		out.append({"id": "#bench_box", "label": content.text("ui_bench_box", {"n": box.size() - box.slots.filter(func(x: Dictionary) -> bool: return x.is_empty()).size(), "m": box.size()}), "enabled": true})
	# Only recipes the ranger knows are shown: a new one is told in a pop-up
	# when it is learned (tracker #4).
	for r: Dictionary in rows:
		var id: String = r["id"]
		if not recipes_known.has(id):
			continue
		var can := craft_problem(id) == ""
		var label := ""
		if r.has("refit"):
			var v := slot_variant(id)
			if v.is_empty():
				continue
			var tool := content.text("ui_recipe_input", {"name": content.item_name(r["refit"]), "have": 1 if has_tool(r["refit"]) else 0, "need": 1})
			label = content.text("ui_slot_option", {"name": content.text(r["name"]), "inputs": tool, "ingredient": content.item_name(v["ingredient"]), "have": have(v["ingredient"])})
		else:
			label = recipe_line(id)
			if r.has("tool") and not has_tool(str(r["tool"])):
				label += " " + content.text("ui_needs_tool", {"tool": content.item_name(r["tool"]).to_lower()})
			if bool(r.get("once", false)) and _made_once(id):
				label += " " + content.text("ui_made_once")
		if not station_ok(r["station"]):
			label += " " + content.text("ui_made_at_" + str(r["station"]))
		if content.has("text", "recipe_use_" + id):
			label += "\n" + content.text("ui_recipe_use", {"use": content.text("recipe_use_" + id)})
		out.append({"id": id, "label": label, "enabled": can})
	return out


## How a recipe not yet known is learned, in a few words, or "" to keep it
## out of the lists (magic refits, and anything made with a magical
## ingredient, stay unseen until found).
func learn_hint(recipe_id: String) -> String:
	var r := content.row("recipes", recipe_id)
	if r.has("refit"):
		return ""
	for k: String in r["inputs"]:
		if str(content.row("items", k).get("kind", "")) == "magic":
			return ""
	match str(r["learned"]):
		"skill":
			for s: Dictionary in content.rows("skills"):
				for p: Dictionary in s.get("perks", []):
					if (p.get("recipes", []) as Array).has(recipe_id):
						return content.text("ui_learn_skill", {"skill": content.text(s["name"]), "level": int(p["level"])})
		"book":
			for b: Dictionary in content.rows("ranger_books"):
				if str(b.get("teaches", "")) == recipe_id:
					return content.text("ui_learn_book", {"book": b["title"]})
		"person":
			if content.has("townsfolk", str(r.get("teacher", ""))):
				return content.text("ui_learn_person", {"name": shops.first_name(str(r["teacher"]))})
		"idea":
			for idea: Dictionary in content.rows("ideas"):
				if (idea["recipes"] as Array).has(recipe_id):
					if idea.has("item"):
						return content.text("ui_learn_idea", {"item": content.item_name(idea["item"]).to_lower()})
					return content.text("ui_learn_idea_" + str(idea["id"]))
	return ""


## Acts on one choice from recipe_options.
func choose_recipe(option_id: String) -> bool:
	if option_id == "#bench_box":
		storage_opened.emit(content.text("ui_bench_box_title"), bench_box())
		return true
	if option_id.begins_with("#") and option_id != "#firewood":
		return false
	if option_id == "#firewood":
		return feed_stove() if is_indoors() else feed_campfire()
	return craft(option_id)


## Sets up a workbench kit inside a repaired cabin or tower that has none.
func set_up_kit() -> bool:
	var ok := is_indoors() and structures.is_open(location) and ["cabin", "tower"].has(str(content.row("structures", location)["kind"]))
	if ok:
		var layout: InteriorLayout = interiors[location]
		ok = backpack.has("workbench_kit") and layout.set_up_workbench()
		if ok:
			var spot := layout.furniture_rect(layout.find("workbench"))
			if spot.has_point(Vector2i(floori(interior_pos.x), floori(interior_pos.y))):
				interior_pos = layout.entry
	if not ok:
		message.emit(content.text("msg_kit_bad_place"))
		return false
	backpack.remove("workbench_kit", 1)
	kits_set[location] = true
	location_changed.emit(location)
	message.emit(content.text("msg_kit_set_up"))
	return true


func _set_kits(kits: Dictionary) -> void:
	kits_set = {}
	for id: String in interiors:
		(interiors[id] as InteriorLayout).remove_kit_workbench()
	for id: String in kits:
		if interiors.has(id) and (interiors[id] as InteriorLayout).set_up_workbench():
			kits_set[id] = true


## Lays a stretch of boardwalk on the faced tile, on boggy ground or shallows.
## It counts as trail.
func lay_boardwalk() -> bool:
	if is_indoors() or _day_off_refuses():
		return false
	var t := ranger_tile() + facing_vector()
	var on: Array = tuning.value("trail.boardwalk_on")
	if not world.in_bounds(t) or world.is_solid(t) or boardwalk.has(t) or not on.has(world.ground_at(t)) or forage.magic_at(t) != "":
		message.emit(content.text("msg_boardwalk_bad_spot"))
		return false
	if not backpack.remove("boardwalk", 1):
		return false
	_set_boardwalk(t, true)
	needs.spend(tuning.num("trail.boardwalk_energy") * skills.energy_for("boardwalk"))
	skills.act("boardwalk")
	message.emit(content.text("msg_boardwalk_laid"))
	work_minutes(tuning.integer("trail.boardwalk_minutes"))
	_check_collapse()
	return true


func _set_boardwalk(t: Vector2i, on: bool) -> void:
	if on:
		boardwalk[t] = true
		world.set_ground(t, "boards")
	else:
		boardwalk.erase(t)
		world.set_ground(t, "")
	map.touch(t)
	land_changed.emit(t)


# --- signs and trail markers -----------------------------------------------------

## Places a sign can name: the station, every site found and every place
## the ranger has mapped. The nearest come first.
func sign_places() -> Array:
	var out := [{"id": "ranger_station", "label": content.text("ui_place_station")}]
	var found := {}
	for r: Dictionary in content.rows("sites"):
		if sites_found.has(r["id"]):
			found[r["landmark"]] = true
	var rest := []
	for r: Dictionary in content.rows("landmarks"):
		if map.is_landmark_mapped(r["id"]) or found.has(r["id"]):
			rest.append({"id": r["id"], "label": content.text(r["name"]), "d": outdoor_pos.distance_to(world.landmark_pos(r["id"]))})
	rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	for e: Dictionary in rest:
		out.append({"id": e["id"], "label": e["label"]})
	# Each with the way it lies from here (tracker #54).
	var t := ranger_tile()
	for e: Dictionary in out:
		e["label"] = content.text("ui_sign_option", {"place": e["label"], "dir": content.text(sign_direction(t, str(e["id"])))})
	return out


## The sign question, saying first where the ranger is (tracker #54).
func sign_where_title() -> String:
	var here := ""
	var best := INF
	var station := content.text("ui_place_station")
	for pl: String in ["ranger_station"] + Array(content.ids("landmarks")):
		if pl != "ranger_station" and not map.is_landmark_mapped(pl):
			continue
		var d := outdoor_pos.distance_to(place_pos(pl))
		if d < best:
			best = d
			here = station if pl == "ranger_station" else place_name(pl)
	if here == "":
		return content.text("ui_sign_where")
	return content.text("ui_sign_here", {"place": here, "n": roundi(best)}) + " " + content.text("ui_sign_where")


## On a trail or boardwalk, or right beside one (tuned), where a sign belongs.
func near_trail(t: Vector2i) -> bool:
	var r := tuning.integer("signs.beside_trail_tiles")
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if (tuning.value("sites.reach_grounds") as Array).has(world.ground_at(t + Vector2i(dx, dy))):
				return true
	return far != null and far.sign_ok(t)


func place_name(place_id: String) -> String:
	if place_id == "ranger_station":
		return content.text("ui_place_station")
	return content.text(content.row("landmarks", place_id)["name"])


func place_pos(place_id: String) -> Vector2:
	if place_id == "ranger_station":
		return door_front("ranger_station")
	return world.landmark_pos(place_id)


## "" if the item can go on tile t, or the text id saying why not.
func place_problem(t: Vector2i, item: String) -> String:
	var row := content.row("items", item)
	var tool := str(row.get("needs_tool", "hammer"))
	if tool != "" and not backpack.has(tool):
		return "msg_place_need_hammer"
	if not world.in_bounds(t) or world.is_solid(t) or placed.has(t):
		return "msg_place_bad_spot"
	if world.object_at(t) != "" and not cleared.has(t) and not chopped.has(t):
		return "msg_place_bad_spot"
	if not camp.is_empty() and (camp["bed"] == t or camp["fire"] == t):
		return "msg_place_bad_spot"
	var g := world.ground_at(t)
	if row.get("on", "open") == "trail" and not near_trail(t):
		return "msg_sign_need_trail"
	if g in ["shallows", "deep_water", "rock", "boards"]:
		return "msg_place_bad_spot"
	return ""


## The tiles to try putting something on, best first: the faced tile, then
## the tiles either side of it, then either side of the ranger (tracker #17:
## one exact tile was too fussy).
func place_tiles() -> Array[Vector2i]:
	var f := facing_vector()
	var side := Vector2i(f.y, f.x)
	var me := ranger_tile()
	return [me + f, me + f + side, me + f - side, me + side, me - side]


## The first tile that takes the held sign or marker, or (-1, -1); why is
## the reason the faced tile would not do.
func _place_tile(item: String) -> Dictionary:
	var why := ""
	for t: Vector2i in place_tiles():
		var w := place_problem(t, item)
		if w == "":
			return {"tile": t, "why": ""}
		if why == "":
			why = w
	return {"tile": Vector2i(-1, -1), "why": why}


## Starts putting up the held sign or marker on the faced tile (or one
## beside it). A sign asks which place it should name first.
func begin_place() -> bool:
	if is_indoors() or _day_off_refuses():
		return false
	var item := selected_item()
	var pick := _place_tile(item)
	var t: Vector2i = pick["tile"]
	if t.x < 0:
		message.emit(content.text(str(pick["why"])))
		return false
	if content.row("items", item).get("names_place", false):
		_pending_place = t
		_pending_item = item
		pending_confirm = "sign_place"
		choice_requested.emit("sign_place", sign_where_title(), sign_places())
		return true
	return put_up(t, item, "")


## The answer to a choice, sent to its owner (O3b b2: `_register_choice_answers`).
func answer_choice(kind: String, option_id: String) -> void:
	log_event("answer", "%s: %s" % [kind, option_id])
	if pending_confirm == kind:
		pending_confirm = ""
	choices.answer(kind, option_id)


## The choices' answers (O3b b2), each to its owner. Most still live here
## until their sections move (b4, c1); creatures, far sites and regions
## answer their own.
func _register_choice_answers() -> void:
	var c := choices
	c.add("town_board", "talking", _ch_town_board)
	c.add("station_board", "jobs", _ch_station_board)
	c.add("row", "convo", func(q: Dictionary, o: String) -> void: answer_row(q["arg"], o))
	c.add("favask", "favors", _ch_favask)
	c.add("talk", "talking", func(q: Dictionary, o: String) -> void: answer_talk(q["arg"], o))
	c.add("spend", "slow", _ch_spend)
	c.add("pc_card", "slow", _ch_pc_card)
	c.add("pc_to", "slow", func(q: Dictionary, o: String) -> void:
		if o != "":
			message.emit(slow.post(q["arg"], o)))
	c.add("callin", "slow", func(_q: Dictionary, o: String) -> void:
		if o != "":
			message.emit(slow.call_in(o)))
	c.add("cooked_full", "food", _ch_cooked_full)
	c.add("research", "archive", _ch_research)
	c.add("oldmaps", "archive", func(_q: Dictionary, o: String) -> void:
		if o.begins_with("oldmap:"):
			message.emit(archive.study(o.substr(7))))
	c.add("gift", "town", _ch_gift)
	c.add("intro_name", "meet", _ch_intro_name)
	c.add("reply", "quill", _ch_reply)
	c.add("mb_usual", "mb", func(_q: Dictionary, o: String) -> void: mb.answer_usual(o))
	c.add("grocer", "shops", _ch_grocer)
	c.add("specialty", "skills", func(q: Dictionary, o: String) -> void:
		if o != "":
			choose_specialty(q["arg"].get_slice(":", 0), o))
	c.add("fest", "festivals", func(q: Dictionary, o: String) -> void:
		if o != "":
			answer_festival(q["kind"], o))
	c.add("pet", "pet", func(_q: Dictionary, o: String) -> void:
		if o != "":
			pet.choose(o))
	for verb: String in ["creature", "creature_change", "creature_choice"]:
		c.add(verb, "creatures", func(q: Dictionary, o: String) -> void:
			if o != "":
				creatures.on_choice(q["kind"], o))
	c.add("far", "far", func(q: Dictionary, o: String) -> void:
		if o != "":
			far.on_choice(q["kind"], o))
	for verb: String in ["rg_radio", "rg_vehicle"]:
		c.add(verb, "regions", func(q: Dictionary, o: String) -> void:
			if o != "":
				regions.on_choice(q["kind"], o))
	c.add("yr_wisp", "year", func(_q: Dictionary, o: String) -> void:
		if o != "":
			year.travel(o))
	c.add("gate_fire", "gate_camp", func(_q: Dictionary, o: String) -> void:
		if o != "":
			gate_camp.answer(o))
	c.add("pantry", "food", func(_q: Dictionary, o: String) -> void:
		if o != "":
			food.answer(o))
	c.add("pastime", "pastimes", _ch_pastime)
	c.add("pastime_len", "pastimes", _ch_pastime_len)
	c.add("pin_card", "park", _ch_pin_card)
	c.add("sign_place", "signs", _ch_sign_place)


func _ch_town_board(_q: Dictionary, o: String) -> void:
	if o == "gazette":
		note_read.emit(talking.gazette_text())
	elif o != "":
		read_town_note(int(o))


func _ch_station_board(_q: Dictionary, o: String) -> void:
	if o == "lost":
		offer_lost_party("")
	elif o != "":
		read_job_offer(int(o))


func _ch_favask(q: Dictionary, o: String) -> void:
	var p := str(q["arg"]).get_slice(":", 0)
	var id := str(q["arg"]).get_slice(":", 1)
	if o == "":
		cancel_talk()
		return
	var said := favors.answer(id, o == "yes")
	if o == "yes":
		message.emit(content.text("dr_favor_taken"))
	_say(p, said.get_slice("\"", 1) if said.contains("\"") else said, "happy" if o == "yes" else "neutral")


func _ch_spend(q: Dictionary, o: String) -> void:
	var p: String = q["arg"]
	var end := slow.respond(o) if o != "" else slow.skip()
	if end == "":
		_spend_beat(p)
	else:
		# A finished Spend time ends the conversation.
		convo.end()
		_say(p, end, "happy")


func _ch_pc_card(_q: Dictionary, o: String) -> void:
	if o == "":
		return
	var opts := []
	for id: String in town.met:
		if content.has("townsfolk", id):
			opts.append({"id": id, "label": shops.first_name(id)})
	opts.append({"id": "", "label": content.text("talk_bye")})
	choice_requested.emit("pc_to:" + o, content.text("pc_to"), opts)


func _ch_cooked_full(q: Dictionary, o: String) -> void:
	var item: String = q["arg"]
	if o == "eat" and bench_box() != null:
		eat(item, bench_box())
	elif bench_box() != null:
		message.emit(content.text("msg_crafted_to_box", {"item": content.item_name(item).to_lower()}))


func _ch_research(_q: Dictionary, o: String) -> void:
	if o == "" and convo.active():
		cancel_talk()
	if o != "":
		_say("agnes", archive.ask(o))


func _ch_gift(q: Dictionary, o: String) -> void:
	if o != "":
		give_gift(q["arg"], o)
	elif convo.active():
		show_row()


func _ch_intro_name(q: Dictionary, o: String) -> void:
	if o == "":
		cancel_talk()
		return
	meet.answer_name(q["arg"], o)
	after_talk()


func _ch_reply(q: Dictionary, o: String) -> void:
	var p := str(q["arg"]).get_slice(":", 0)
	var r: Dictionary = _pending_reply
	_pending_reply = {}
	if o == "":
		cancel_talk()
		return
	for a: Dictionary in r.get("replies", []):
		if str(a["label"]) == o:
			if a.has("sets"):
				quill.on_reply_set(p, str(a["sets"]))
			_say(p, "\"" + str(a["answer"]) + "\"")


func _ch_grocer(_q: Dictionary, o: String) -> void:
	convo.last_line = ""
	if o == "shop":
		open_shop_list("grocery")


func _ch_pastime(_q: Dictionary, o: String) -> void:
	_pastime_pick = o
	if o != "":
		choice_requested.emit("pastime_len", content.text("pt_how_long", {"what": content.text("pt_" + o)}), pastimes.length_options())


func _ch_pastime_len(_q: Dictionary, o: String) -> void:
	if o != "" and _pastime_pick != "":
		if not pastimes.begin(_pastime_pick, pastimes.minutes_for(o)):
			message.emit(content.text("pt_cant_now"))
	_pastime_pick = ""


func _ch_pin_card(_q: Dictionary, o: String) -> void:
	if o == "":
		return
	park.pin_card(int(o))
	message.emit(content.text("msg_box_pinned"))


func _ch_sign_place(_q: Dictionary, o: String) -> void:
	if o != "" and _pending_place.x >= 0:
		put_up(_pending_place, _pending_item, o)
	_pending_place = Vector2i(-1, -1)
	_pending_item = ""


func put_up(t: Vector2i, item: String, place_id: String) -> bool:
	var why := place_problem(t, item)
	if why != "" or not backpack.remove(item, 1):
		message.emit(content.text(why if why != "" else "msg_place_bad_spot"))
		return false
	var said := jobs.placed_feedback(t, item, place_id)
	placed[t] = {"item": item, "place": place_id}
	var is_sign := item == "trail_sign"
	needs.spend(tuning.num("signs.put_up_energy") * (skills.energy_for("sign") if is_sign else 1.0))
	land_changed.emit(t)
	map.touch(t)
	if place_id != "":
		message.emit(content.text("msg_sign_up", {"place": place_name(place_id)}))
		# Say plainly whether it counts towards opening a site.
		for r: Dictionary in content.rows("sites"):
			if r["landmark"] == place_id and not sites_open.has(r["id"]):
				var ok := site_signed(r["id"])
				message.emit(content.text("msg_sign_counts" if ok else "msg_sign_too_far", {"name": content.text(r["name"]), "n": tuning.integer("sites.sign_distance_tiles")}))
	elif item == "cairn":
		message.emit(content.text("msg_cairn_up"))
	elif item == "park_sign":
		message.emit(content.text("fd_sign_up"))
	else:
		message.emit(content.text("msg_marker_up"))
	for line in said:
		message.emit(line)
	if is_sign:
		skills.act("sign")
	work_minutes(tuning.integer("signs.put_up_minutes"))
	_check_collapse()
	return true


## A sign or marker in reach: the one in front, else the nearest.
func placed_in_reach() -> Vector2i:
	if is_indoors():
		return Vector2i(-1, -1)
	var front := ranger_tile() + facing_vector()
	if placed.has(front):
		return front
	var best := Vector2i(-1, -1)
	var best_d := tuning.num("signs.reach_tiles") + 0.5
	for t: Vector2i in placed:
		var d := outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5))
		if d <= best_d:
			best_d = d
			best = t
	return best


## Which way a sign at t points to its place, as a text id.
func sign_direction(t: Vector2i, place_id: String) -> String:
	var v := place_pos(place_id) - (Vector2(t) + Vector2(0.5, 0.5))
	if v.length() < 3.0:
		return "dir_here"
	var names := ["dir_e", "dir_se", "dir_s", "dir_sw", "dir_w", "dir_nw", "dir_n", "dir_ne"]
	var i := posmod(int(round(v.angle() / (PI / 4.0))), 8)
	return names[i]


func read_placed(t: Vector2i) -> String:
	var p: Dictionary = placed[t]
	var text := content.text("msg_marker_reads")
	if str(p["place"]) != "":
		text = content.text("msg_sign_reads", {"place": place_name(p["place"]), "dir": content.text(sign_direction(t, p["place"]))})
	message.emit(text)
	return text


func take_down(t: Vector2i) -> bool:
	if not placed.has(t):
		return false
	var item: String = placed[t]["item"]
	if backpack.room_for(item) < 1:
		message.emit(content.text("msg_backpack_full"))
		return false
	placed.erase(t)
	backpack.add(item, 1)
	needs.spend(tuning.num("signs.take_down_energy"))
	land_changed.emit(t)
	map.touch(t)
	message.emit(content.text("msg_taken_down", {"item": content.item_name(item).to_lower()}))
	work_minutes(tuning.integer("signs.take_down_minutes"))
	return true


## Whether the map shows a placed sign, marker or cairn. A cairn shows only
## once the ground it stands on is revealed.
func map_shows_placed(t: Vector2i) -> bool:
	if not placed.has(t):
		return false
	var row := content.row("items", placed[t]["item"])
	return not bool(row.get("map_when_revealed", false)) or map.is_revealed(t)


## A trail marker within reach counts as trail for the map marker at night.
func near_marker() -> bool:
	if is_indoors():
		return false
	var r := tuning.num("signs.marker_radius_tiles")
	for t: Vector2i in placed:
		if placed[t]["item"] == "trail_marker" and outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r:
			return true
	return false


## Puts up a sign or marker anywhere, for tests and the debug panel.
func debug_put_up(t: Vector2i, item: String, place_id: String = "") -> bool:
	if backpack.count(item) == 0:
		backpack.add(item, 1)
	if not backpack.has("hammer"):
		backpack.add("hammer", 1)
	return put_up(t, item, place_id)


# --- hidden things -----------------------------------------------------------------

## Notices a hidden thing. The first time, its text is shown as a note and it
## is recorded; any gift it holds is given once.
func discover(find_id: String) -> bool:
	if not content.has("spoiler_finds", find_id):
		return false
	var row := content.row("spoiler_finds", find_id)
	var text := content.text(row["text"])
	if finds_found.has(find_id):
		message.emit(text)
		return false
	finds_found[find_id] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, find_id])
	for g: Dictionary in row.get("gives", []):
		var n := rng.randi_range(int(g["min"]), int(g["max"]))
		if n > 0:
			var left := backpack.add(g["item"], n)
			if left > 0:
				message.emit(content.text("msg_backpack_full"))
	note_read.emit(text)
	return true


## Hidden things noticed by being in the right place at the right time.
func _watch_for_finds() -> void:
	if is_indoors():
		return
	for row: Dictionary in content.rows("spoiler_finds"):
		if not row.has("when") or finds_found.has(row["id"]):
			continue
		var w: Dictionary = row["when"]
		if clock.minute < int(w["from"]) or clock.minute >= int(w["to"]):
			continue
		if current_weather() != str(w["weather"]):
			continue
		if outdoor_pos.distance_to(world.landmark_pos(w["landmark"])) <= float(w["within"]):
			discover(row["id"])


## Whether a hidden thing's moment is happening now, for drawing it.
func find_moment_now(find_id: String) -> bool:
	var w: Dictionary = content.row("spoiler_finds", find_id).get("when", {})
	if w.is_empty():
		return false
	return clock.minute >= int(w["from"]) and clock.minute < int(w["to"]) and current_weather() == str(w["weather"])


## Some things are only there in some seasons.
func _apply_seasons() -> void:
	# Phase 6a: the melt, low water, the ice and the snowed-in trails.
	if vehicles != null and vehicles.apply_land():
		land_season_changed.emit()
	var season := clock.season_name()
	var spots: Dictionary = world.meta.get("finds", {})
	for row: Dictionary in content.rows("spoiler_finds"):
		if not row.has("absent_in") or not spots.has(row["id"]):
			continue
		var p: Array = spots[row["id"]]
		var t := Vector2i(int(p[0]), int(p[1]))
		var away := (row["absent_in"] as Array).has(season)
		if away == seasonal_hidden.has(t):
			continue
		var size: Array = world.object_type(world.object_at(t))["size"]
		for dy in int(size[1]):
			for dx in int(size[0]):
				world.set_cleared(t + Vector2i(dx, dy), away)
		if away:
			seasonal_hidden[t] = true
		else:
			seasonal_hidden.erase(t)
		land_changed.emit(t)


func _hidden_near(pos: Vector2) -> bool:
	for t: Vector2i in seasonal_hidden:
		var size: Array = world.object_type(world.object_at(t))["size"]
		var r := Rect2(Vector2(t), Vector2(float(size[0]), float(size[1])))
		if r.grow(0.01).has_point(pos):
			return true
	return false


## Where this save's berry patch grows: one of a few spots, by the save's seed.
func berry_spot() -> Vector2i:
	var spots: Array = world.meta.get("berry_spots", [])
	if spots.is_empty():
		return Vector2i(-1, -1)
	var p: Array = spots[posmod(hash([seed_value, "berries"]), spots.size())]
	return Vector2i(int(p[0]), int(p[1]))


func debug_finds_text() -> String:
	return content.text("msg_found_count", {"n": finds_found.size()}) + " " + ", ".join(finds_found.keys())


# --- sites -----------------------------------------------------------------------

const SITE_STEPS: Array[String] = ["find", "map", "reach", "repair", "sign", "settle"]


func site_for_structure(structure_id: String) -> String:
	for r: Dictionary in content.rows("sites"):
		if r["structure"] == structure_id:
			return r["id"]
	return ""


func site_pos(site_id: String) -> Vector2:
	return world.landmark_pos(content.row("sites", site_id)["landmark"])


## Where a site is entered: its building's door, or its spot if it has none.
func site_door(site_id: String) -> Vector2:
	var r := content.row("sites", site_id)
	if str(r["structure"]) != "":
		return door_front(r["structure"])
	return Vector2(float(r["spot"][0]) + 0.5, float(r["spot"][1]) + 0.5)


func _look_for_sites() -> void:
	if is_indoors():
		return
	var r := tuning.num("sites.find_radius_tiles")
	for row: Dictionary in content.rows("sites"):
		var id: String = row["id"]
		# Near its landmark or its door: the pond's landmark is mid-water, out
		# of reach from any shore (tracker #26).
		if sites_found.has(id):
			continue
		if outdoor_pos.distance_to(site_pos(id)) <= r or outdoor_pos.distance_to(site_door(id)) <= r:
			sites_found[id] = true
			jobs.mark_dirty()


## Whether a step of opening a site is done.
func site_step_done(site_id: String, step: String) -> bool:
	var key := site_id + ":" + step
	if site_overrides.has(key):
		return bool(site_overrides[key])
	var row := content.row("sites", site_id)
	match step:
		"find":
			return sites_found.has(site_id)
		"map":
			return map.is_landmark_mapped(row["landmark"])
		"reach":
			# Islands are reached by canoe or over the ice: no trail to join.
			if str(row.get("reach", "trail")) == "water":
				return sites_found.has(site_id)
			return site_reached(site_id)
		"repair":
			# Region Development Spec: a new site's own pieces built first.
			for sp: Variant in row.get("repair_spots", []):
				if not jobs.spots_done.has(str(sp)):
					return false
			return str(row["structure"]) == "" or structures.is_open(row["structure"])
		"sign":
			return site_signed(site_id)
		"settle":
			if row.has("settle"):
				return far.site_settled(site_id)
			return not bool(row.get("magic", false))
	return false


## True when the first five steps are done and the site can be declared open.
func site_ready(site_id: String) -> bool:
	for step in SITE_STEPS:
		if not site_step_done(site_id, step):
			return false
	return true


## Whether unbroken trail, cleared of obstacles, joins the site's door to the
## station's door. A trail may ford water: a short wade through shallows
## between trail on both banks counts, a walk along a stream does not.
func site_reached(site_id: String) -> bool:
	# One search from the station answers for every site. It walks the whole
	# trail, so it is kept until the land changes: the hints and "?" marks
	# ask several times a second.
	if not _reach_cache.has("station"):
		_reach_cache["station"] = _trail_reach_from(Vector2i(door_front("ranger_station")))
	var home: Dictionary = _reach_cache["station"]
	var grounds: Array = tuning.value("sites.reach_grounds")
	var start := Vector2i(site_door(site_id))
	if str(content.row("sites", site_id)["structure"]) == "":
		# A site with no building (the outlook, the pond) is reached when the
		# station's trail comes within a few tiles of its spot: its trail ends
		# at the post or cairn, not on the spot itself.
		var r := tuning.integer("sites.spot_reach_tiles")
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := start + Vector2i(dx, dy)
				if Vector2(t).distance_to(Vector2(start)) <= r and home.has(t):
					return true
		return false
	if world.is_solid(start) or not grounds.has(world.ground_at(start)):
		return false
	return home.has(start)


## The gap still to dig between the station's trail and a site's: {a, b},
## the nearest pair of tiles, a on trail joined to the station and b on the
## site's own trail (or its door), both in tiles. {} when the site is joined.
## Kept until the land changes, like the search behind it (tracker #2).
func trail_gap(site_id: String) -> Dictionary:
	if site_reached(site_id):
		return {}
	var key := "gap:" + site_id
	if _reach_cache.has(key):
		return _reach_cache[key]
	if not _reach_cache.has("station"):
		_reach_cache["station"] = _trail_reach_from(Vector2i(door_front("ranger_station")))
	var home: Dictionary = _reach_cache["station"]
	var door := Vector2i(site_door(site_id))
	var theirs := _trail_reach_from(door)
	if theirs.is_empty():
		theirs = {door: 0}
	var a := Vector2i(door_front("ranger_station"))
	var best := INF
	for t: Vector2i in home:
		var d := Vector2(t).distance_squared_to(Vector2(door))
		if d < best:
			best = d
			a = t
	var b := door
	best = INF
	for t: Vector2i in theirs:
		var d := Vector2(t).distance_squared_to(Vector2(a))
		if d < best:
			best = d
			b = t
	var gap := {"a": a, "b": b}
	_reach_cache[key] = gap
	return gap


## Whether trail joins tile b to tile a, searching only near the two (for a
## gap a job asks to dig). margin is how far either side of the line to look.
func trail_joins(a: Vector2i, b: Vector2i, margin: int) -> bool:
	var key := "join:%d,%d:%d,%d" % [a.x, a.y, b.x, b.y]
	if _reach_cache.has(key):
		return bool(_reach_cache[key])
	var grounds: Array = tuning.value("sites.reach_grounds")
	var box := Rect2i(Vector2i(mini(a.x, b.x), mini(a.y, b.y)), Vector2i(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1)).grow(margin)
	var ok := false
	if grounds.has(trail_ground_at(a)) and not world.is_solid(a):
		var seen := {a: true}
		var queue: Array[Vector2i] = [a]
		var head := 0
		while head < queue.size() and not ok:
			var t := queue[head]
			head += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := t + d
				if seen.has(n) or not box.has_point(n) or world.is_solid(n):
					continue
				var g := trail_ground_at(n)
				if not grounds.has(g) and g != "shallows":
					continue
				seen[n] = true
				if n == b:
					ok = true
					break
				queue.append(n)
	_reach_cache[key] = ok
	return ok


## Whether trail from near one point comes within r tiles of another: the
## same test a site uses for being joined.
func trail_reach_near(from: Vector2, to: Vector2, r: int) -> bool:
	var start := Vector2i(-1, -1)
	var grounds: Array = tuning.value("sites.reach_grounds")
	var f := Vector2i(from)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var t := f + Vector2i(dx, dy)
			if start.x < 0 and grounds.has(world.ground_at(t)) and not world.is_solid(t):
				start = t
	if start.x < 0:
		return false
	var key := "from:%d,%d" % [start.x, start.y]
	if not _reach_cache.has(key):
		_reach_cache[key] = _trail_reach_from(start)
	var reach: Dictionary = _reach_cache[key]
	var tt := Vector2i(to)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var t := tt + Vector2i(dx, dy)
			if reach.has(t) and Vector2(t).distance_to(Vector2(tt)) <= r:
				return true
	return false


## Every tile joined to a by trail, boardwalk and short fords: {tile: run}.
func _trail_reach_from(a: Vector2i) -> Dictionary:
	var grounds: Array = tuning.value("sites.reach_grounds")
	var ford_max := tuning.integer("sites.ford_max_tiles")
	if world.is_solid(a) or not grounds.has(trail_ground_at(a)):
		return {}
	var best := {a: 0}   # tile -> fewest shallows waded in a row to get there
	var queue: Array = [[a, 0]]
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var t: Vector2i = queue[head][0]
		var run: int = queue[head][1]
		head += 1
		for d in dirs:
			var n := t + d
			if world.is_solid(n):
				continue
			var g := trail_ground_at(n)
			var r := 0
			if g == "shallows":
				r = run + 1
				if r > ford_max:
					continue
			elif not grounds.has(g):
				continue
			if not best.has(n) or int(best[n]) > r:
				best[n] = r
				queue.append([n, r])
	return best


## Whether a sign naming the site stands on trail near it.
func site_signed(site_id: String) -> bool:
	var landmark: String = content.row("sites", site_id)["landmark"]
	var r := tuning.num("sites.sign_distance_tiles")
	for t: Vector2i in placed:
		if str(placed[t]["place"]) == landmark and site_pos(site_id).distance_to(Vector2(t)) <= r:
			return true
	return false


func open_site(site_id: String) -> bool:
	if not site_ready(site_id):
		return false
	sites_open[site_id] = true
	talking.on_event("site_open:" + site_id, {"site": site_id})
	slow.give_card(site_id)
	pastimes.moment("site_opened", {"place": content.text(str(content.row("sites", site_id)["name"]))})
	map.mark_landmark(content.row("sites", site_id)["landmark"])
	jobs.update()
	return true


func site_lines() -> PackedStringArray:
	var out := PackedStringArray([content.text("site_list_title")])
	if sites_found.is_empty():
		out.append(content.text("site_none"))
		return out
	for row: Dictionary in content.rows("sites"):
		var id: String = row["id"]
		if not sites_found.has(id):
			continue
		var name := content.text(row["name"])
		if sites_open.has(id):
			out.append(content.text("site_open", {"name": name}))
			continue
		var parts: PackedStringArray = []
		for step in SITE_STEPS:
			var label := content.text("site_step_" + step)
			if step == "repair" and str(row["structure"]) == "":
				label = content.text("site_step_repair_none")
			parts.append(content.text("site_step_done", {"name": label}) if site_step_done(id, step) else label)
		out.append(content.text("site_line", {"name": name, "steps": ", ".join(parts)}))
	return out


func debug_site_step(site_id: String, step: String, done: bool) -> void:
	site_overrides[site_id + ":" + step] = done


func debug_open_site(site_id: String) -> void:
	for step in SITE_STEPS:
		site_overrides[site_id + ":" + step] = true
	open_site(site_id)


# --- jobs ------------------------------------------------------------------------

## Reads the note board where the ranger stands: the station's jobs, and any
## notes from the last ranger pinned up here. A note can add rumors: rough
## circles on the map around places not yet found.
func read_note_board() -> String:
	var here := location if is_indoors() else "ranger_station"
	var texts: PackedStringArray = []
	var heard := false
	for n: Dictionary in content.rows("notes"):
		if n["at"] != here or not structures.is_open(n["needs_open"]):
			continue
		texts.append(content.text(n["text"]))
		if not notes_read.has(n["id"]):
			notes_read[n["id"]] = true
			for lm: String in n["rumors"]:
				if not rumors.has(lm):
					rumors[lm] = true
					heard = true
	if here == "ranger_station":
		texts.append_array(creatures.board_lines())
		for l: Dictionary in park.unread_letters():
			texts.append(str(l["text"]))
			l["read"] = true
		if park.cabin_booked():
			texts.append(content.text("msg_cabin_booked", {"party": park.booked_by}))
		var lp := park.lost_party()
		if not lp.is_empty():
			texts.append(content.text("msg_lost_board", {"party": park.party_name(lp), "place": park.lost_place_name()}))
	if texts.is_empty():
		texts.append(content.text("msg_note_board_empty"))
	var text := "\n\n".join(texts)
	note_read.emit(text)
	# Talking and Favors spec: the Chief's jobs pinned here, Take it or Leave it.
	# Region Development Spec: every shelter's board has the station's notes too.
	if (here == "ranger_station" or here in Year.SHELTERS) and (not jobs.offers.is_empty() or jobs.lost_offer >= 0):
		choice_requested.emit("station_board", content.text("jt_station_board"), jobs.offer_options())
		return text
	# Settled creatures: what visitors hear can change, a step a season.
	if here == "ranger_station" and not creatures.change_options().is_empty():
		var opts := creatures.change_options()
		opts.append({"id": "", "label": content.text("ui_leave_it")})
		choice_requested.emit("creature_change", content.text("cr_change_title"), opts)
	if heard:
		message.emit(content.text("msg_rumor_added"))
	return text


# --- mapping ------------------------------------------------------------------

## Whether the map may show a landmark's rough hint: always, unless the hint
## is a rumor the ranger has not yet heard.
func hint_known(landmark_id: String) -> bool:
	var h: Dictionary = content.row("landmarks", landmark_id).get("hint", {})
	return not bool(h.get("rumor", false)) or rumors.has(landmark_id)


func _survey_total_steps() -> int:
	return maxi(1, ceili(skills.value("survey_minutes", tuning.num("map.survey_minutes")) / clock.step_minutes()))


## True inside a repaired fire tower, where the cab looks out over the forest.
func in_tower() -> bool:
	return is_indoors() and content.row("structures", location)["kind"] == "tower"


## Returns "" if surveying is possible now, or the text id saying why not.
func _survey_conditions_ok() -> String:
	if is_indoors() and not in_tower():
		return "msg_survey_weather"
	if not (backpack.has("map") and backpack.find_family("compass") >= 0):
		return "msg_survey_need_tools"
	if is_night():
		# Surveying 4: dawn and dusk are light enough.
		var dusk := Daylight.night_amount(tuning, clock.season_name(), clock.minute) < 1.0
		if not (dusk and skills.flag("survey_twilight")):
			return "msg_survey_dark"
	if not bool(weather_row().get("survey", false)):
		if not (current_weather() == "rain" and skills.flag("survey_rain")):
			return "msg_survey_weather"
	return ""


func start_survey() -> bool:
	if _day_off_refuses():
		return false
	var why := _survey_conditions_ok()
	if why != "":
		message.emit(content.text(why))
		return false
	survey_steps_left = _survey_total_steps()
	message.emit(content.text("msg_survey_start"))
	survey_changed.emit(true, 0.0)
	return true


func _cancel_survey() -> void:
	if survey_steps_left > 0:
		survey_steps_left = 0
		message.emit(content.text("msg_survey_cancelled"))
		survey_changed.emit(false, 0.0)


func survey_radius_here() -> float:
	var r := tuning.num("map.survey_radius")
	if in_tower():
		r = tuning.num("map.tower_radius")
	elif on_outlook():
		r = tuning.num("map.outlook_radius")
	elif on_lookout():
		r = tuning.num("map.lookout_radius")
	return skills.value("survey_radius", r)


## True at one of the lesser lookouts (the bridge, the pond beach): a site
## with a long view, where a survey reaches further than in the woods.
func on_lookout() -> bool:
	if is_indoors() or in_town:
		return false
	var spawns: Dictionary = world.meta.get("spawns", {})
	for id: String in tuning.value("map.lookouts"):
		if spawns.has(id):
			var p: Array = spawns[id]
			if outdoor_pos.distance_to(Vector2(float(p[0]), float(p[1]))) <= tuning.num("map.lookout_reach_tiles"):
				return true
	return false


func _finish_survey() -> void:
	var outlook := on_outlook()
	var lookout := not outlook and on_lookout()
	var tower := in_tower()
	var at := door_front(location) if tower else outdoor_pos
	map.reveal_circle(at, survey_radius_here())
	var action := "high_survey" if tower or outlook or lookout else "survey"
	needs.spend(tuning.num("energy.survey") * skills.energy_for(action))
	skills.act(action)
	message.emit(content.text("msg_tower_survey" if tower else ("msg_outlook_survey" if outlook else ("msg_lookout_survey" if lookout else "msg_survey_done"))))
	survey_changed.emit(false, 1.0)
	_update_trace()
	jobs.event("survey", {"pos": at})
	survey_finished.emit()


func map_location(landmark_id: String) -> void:
	var row := content.row("landmarks", landmark_id)
	pastimes.moment("mapped", {"place": content.text(str(row["name"]))})
	jobs.seen_landmarks[landmark_id] = true
	var radius := float(row.get("reveal_radius", tuning.num("map.location_radius")))
	map.reveal_circle(world.landmark_pos(landmark_id), radius)
	map.mark_landmark(landmark_id)
	jobs.mark_dirty()
	needs.spend(tuning.num("energy.map_location") * skills.energy_for("map_location"))
	skills.act("map_location")
	message.emit(content.text("msg_map_location", {"name": content.text(row["name"])}))
	work_minutes(tuning.integer("map.location_minutes"))
	_update_trace()
	_check_collapse()


# --- foraging (phase 2b) ---------------------------------------------------------

func forage_ctx() -> Dictionary:
	return {"night": is_night(), "weather": current_weather()}


func magic_regrow_mult() -> float:
	return skills.value("magic_regrow", 1.0)


## True when a spot shows something to pick: ground forage grown and not yet
## picked, or a magical ingredient there under its own conditions. Buried
## things never show.
func forage_showing(t: Vector2i) -> bool:
	if is_indoors():
		return false
	var today := clock.absolute_day()
	var id := forage.magic_at(t)
	if id != "":
		if str(content.row("forage", id).get("source", "")) == "buried":
			return false
		return forage.has_magic(t, today, forage_ctx(), magic_regrow_mult())
	return forage.has_ground_now(t, today)


## The showing spot in reach: the one in front, else the nearest; (-1, -1) if none.
func forage_in_reach() -> Vector2i:
	if is_indoors():
		return Vector2i(-1, -1)
	var reach := tuning.num("forage.reach_tiles")
	var front := ranger_tile() + facing_vector()
	if forage_showing(front) and outdoor_pos.distance_to(Vector2(front) + Vector2(0.5, 0.5)) <= reach + 0.5:
		return front
	var best := Vector2i(-1, -1)
	var best_d := reach
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := ranger_tile() + Vector2i(dx, dy)
			if not forage.spots.has(t) and forage.magic_at(t) == "":
				continue
			var d := outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d <= best_d and forage_showing(t):
				best_d = d
				best = t
	return best


## Picks a spot: one of its item, or two on a double pick (Foraging 4 and the
## Gatherer). A magical ingredient is logged as a find the first time.
## The forage under the mouse (p, in tiles) when the ranger can reach it:
## a ground spot or a bush with fruit, within the gathering radius of the
## ranger. (-1, -1) when there is none, or it is too far (tracker #8).
func forage_at(p: Vector2) -> Vector2i:
	if is_indoors():
		return Vector2i(-1, -1)
	var t := Vector2i(floori(p.x), floori(p.y))
	if outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) > tuning.num("forage.pick_radius_tiles"):
		return Vector2i(-1, -1)
	if (forage.spots.has(t) or forage.magic_at(t) != "") and forage_showing(t):
		return t
	if not object_forage_ready(t).is_empty():
		return t
	return Vector2i(-1, -1)


## Picks the forage the mouse clicked on, by the same rules as X: a ground
## spot gathers everything close by, a bush gives its fruit.
func pick_at(t: Vector2i) -> Dictionary:
	if pending_confirm != "":
		return {"ok": false}
	if forage.spots.has(t) or forage.magic_at(t) != "":
		return pick_forage_around(t)
	return pick_object(t)


## Picks the spot in reach and every other spot showing within the tuned
## radius, nearest first, told in one line.
func pick_forage_around(first: Vector2i) -> Dictionary:
	var r := tuning.num("forage.pick_radius_tiles")
	var tiles: Array[Vector2i] = [first]
	var reach := ceili(r)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var t := ranger_tile() + Vector2i(dx, dy)
			if t == first or (not forage.spots.has(t) and forage.magic_at(t) == ""):
				continue
			if outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r and forage_showing(t):
				tiles.append(t)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a == first or b == first:
			return a == first and b != first
		return outdoor_pos.distance_squared_to(Vector2(a)) < outdoor_pos.distance_squared_to(Vector2(b)))
	if tiles.size() == 1:
		return pick_forage(first)
	var got := {}
	var order: Array[String] = []
	var full := false
	for t in tiles:
		var res := pick_forage(t, true)
		if not bool(res["ok"]):
			full = res["reason"] == "full"
			if full:
				break
			continue
		if not got.has(res["item"]):
			order.append(res["item"])
		got[res["item"]] = int(got.get(res["item"], 0)) + int(res["count"])
	if order.is_empty():
		if full:
			message.emit(content.text("msg_backpack_full"))
		return {"ok": false, "reason": "full" if full else "nothing"}
	var parts: PackedStringArray = []
	for item in order:
		parts.append(content.text("msg_picked_part", {"n": got[item], "item": content.item_name(item).to_lower()}))
	message.emit(content.text("msg_picked_many_full" if full else "msg_picked_many", {"list": ", ".join(parts)}))
	return {"ok": true, "items": got}


func pick_forage(t: Vector2i, quiet: bool = false) -> Dictionary:
	if not forage_showing(t):
		return {"ok": false, "reason": "nothing"}
	var today := clock.absolute_day()
	var magic := forage.magic_at(t) != ""
	var id := forage.magic_at(t) if magic else str(forage.spots[t])
	var item: String = content.row("forage", id)["item"]
	var n := 1
	if not magic and _roll_double(t):
		n = 2
	_hold_ideas = true
	var left := backpack.add(item, n)
	_hold_ideas = false
	if left >= n:
		if not quiet:
			message.emit(content.text("msg_backpack_full"))
		return {"ok": false, "reason": "full"}
	if magic:
		forage.mark_picked(t, today)
	else:
		forage.take_ground(t, today)
	_after_pick(item, n - left, magic, quiet)
	return {"ok": true, "item": item, "count": n - left}


func _roll_double(t: Vector2i) -> bool:
	var chance := skills.value("double_pick_chance", 0.0)
	if chance <= 0.0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, t, clock.absolute_day(), clock.minute, "double"])
	return rng.randf() < chance


func _after_pick(item: String, got: int, magic: bool, quiet: bool = false) -> void:
	var name := content.item_name(item).to_lower()
	if quiet:
		pass
	elif magic:
		message.emit(content.text("msg_picked_magic", {"item": name}))
	elif got > 1:
		message.emit(content.text("msg_picked_extra", {"item": name}))
	else:
		message.emit(content.text("msg_picked", {"item": name}))
	skills.act("pick_magic" if magic else "pick")
	if magic and not finds_found.has(item):
		finds_found[item] = true
		note_read.emit(content.text("find_" + item))
	_check_ideas()


## Days before a bush or pine gives again, after skills.
func object_refresh_days(r: Dictionary) -> int:
	var key := str(r["refresh"])
	var days := tuning.num(key)
	if key == "forage.bush_refruit_days":
		days = skills.value("bush_refruit_days", days)
	return maxi(1, roundi(days))


## What the bush or pine at t gives now, or {} if nothing (out of season,
## picked lately, chopped).
func object_forage_ready(t: Vector2i) -> Dictionary:
	var kind := world.object_at(t)
	if kind == "" or not forage.object_rows.has(kind) or chopped.has(t) or cleared.has(t):
		return {}
	var today := clock.absolute_day()
	var r := forage.object_row(kind, today)
	if r.is_empty() or not forage.object_ready(t, r, today, object_refresh_days(r)):
		return {}
	return r


## A bush or pine in reach with something to give: the one in front, else the
## nearest; (-1, -1) if none.
func object_forage_in_reach() -> Vector2i:
	if is_indoors():
		return Vector2i(-1, -1)
	var reach := tuning.num("forage.reach_tiles") + 0.5
	var front := ranger_tile() + facing_vector()
	if not object_forage_ready(front).is_empty():
		return front
	var best := Vector2i(-1, -1)
	var best_d := reach
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := ranger_tile() + Vector2i(dx, dy)
			var d := outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d <= best_d and not object_forage_ready(t).is_empty():
				best_d = d
				best = t
	return best


## Picks from a bush or pine: berries, rose hips or pine resin.
func pick_object(t: Vector2i) -> Dictionary:
	var r := object_forage_ready(t)
	if r.is_empty():
		return {"ok": false, "reason": "nothing"}
	var item: String = r["item"]
	var n := 2 if _roll_double(t) else 1
	_hold_ideas = true
	var left := backpack.add(item, n)
	_hold_ideas = false
	if left >= n:
		message.emit(content.text("msg_backpack_full"))
		return {"ok": false, "reason": "full"}
	forage.mark_object(t, r["id"], clock.absolute_day())
	if item == "pine_resin":
		message.emit(content.text("msg_resin_taken"))
		skills.act("pick")
		_check_ideas()
	else:
		_after_pick(item, n - left, false)
	return {"ok": true, "item": item, "count": n - left}


## Digs up the buried ingredient at t, for good.
func dig_up(t: Vector2i) -> Dictionary:
	var item: String = content.row("forage", forage.magic_at(t))["item"]
	_hold_ideas = true
	var left := backpack.add(item, 1)
	_hold_ideas = false
	if left > 0:
		message.emit(content.text("msg_backpack_full"))
		return {"ok": false, "reason": "full"}
	forage.mark_dug(t)
	needs.spend(tuning.num("trail.energy") * skills.energy_for("dig_tile"))
	message.emit(content.text("msg_dug_up", {"item": content.item_name(item).to_lower()}))
	skills.act("pick_magic")
	if not finds_found.has(item):
		finds_found[item] = true
		note_read.emit(content.text("find_" + item))
	_check_ideas()
	work_minutes(tuning.integer("trail.minutes"))
	_check_collapse()
	return {"ok": true, "item": item, "dug_up": true}


## Tiles each dig lays, after skills.
func dig_tiles() -> int:
	return maxi(1, roundi(skills.value("dig_tiles", tuning.num("trail.tiles_per_action"))))


## Whether a place of an ingredient that is still there to be found lies
## within r tiles of the ranger (only: just that ingredient).
func _magic_within(r: float, only: String = "") -> bool:
	var today := clock.absolute_day()
	for t: Vector2i in forage.magic_used:
		if only != "" and forage.magic_at(t) != only:
			continue
		if outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r and forage.magic_waiting(t, today, magic_regrow_mult()):
			return true
	return false


## True while the ranger carries the compass near a buried lodestone sliver.
func compass_trembling() -> bool:
	if is_indoors() or backpack.find_family("compass") < 0:
		return false
	return _magic_within(tuning.num("magic.compass_tremble_tiles"), "lodestone_sliver")


## The compass trembling, and the Seeker's sense, each said once on coming near.
func _watch_magic() -> void:
	if is_indoors():
		return
	var tremble := compass_trembling()
	if tremble and not _trembling:
		message.emit(content.text("msg_compass_trembles"))
	_trembling = tremble
	var sense := skills.value("sense_magic_tiles", 0.0)
	var sensing := sense > 0.0 and _magic_within(sense)
	if sensing and not _sensing:
		message.emit(content.text("msg_sense_magic"))
	_sensing = sensing


## The tiles the glowcap lantern makes sparkle: finds not yet logged, inside
## its light.
func sparkle_tiles() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if is_indoors() or refit_of(selected_item()) != "glowcap":
		return out
	var r := lantern_radius()
	var finds: Dictionary = world.meta.get("finds", {})
	for id: String in finds:
		if finds_found.has(id):
			continue
		var t := Vector2i(int(finds[id][0]), int(finds[id][1]))
		if seasonal_hidden.has(t):
			continue
		if outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r:
			out.append(t)
	var today := clock.absolute_day()
	for t: Vector2i in forage.magic_used:
		if finds_found.has(forage.magic_at(t)):
			continue
		if outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) <= r and forage.magic_waiting(t, today, magic_regrow_mult()):
			out.append(t)
	return out


# --- recipes and ideas (phase 2b) -------------------------------------------------

## Cooking needs a lit stove indoors or a lit camp fire outdoors.
func can_cook_here() -> bool:
	# The kitchen's range cooks without a fire (Phase 4b).
	if location == Home.STATION and home.has("kitchen"):
		var lay: InteriorLayout = interiors[location]
		var r := lay.find("range")
		if not r.is_empty():
			var rr := lay.furniture_rect(r)
			var c := Vector2(clampf(interior_pos.x, rr.position.x, rr.end.x), clampf(interior_pos.y, rr.position.y, rr.end.y))
			if c.distance_to(interior_pos) <= tuning.num("world.interact_reach_tiles") + 0.5:
				return true
	if is_indoors():
		return structures.stove_minutes.has(location) and structures.stove_lit(location)
	return near_lit_fire()


func _reset_recipes() -> void:
	recipes_known = {}
	for r: Dictionary in content.rows("recipes"):
		if str(r["learned"]) == "start":
			recipes_known[r["id"]] = true


func learn_recipe(recipe_id: String) -> bool:
	if recipes_known.has(recipe_id) or not content.has("recipes", recipe_id):
		return false
	recipes_known[recipe_id] = true
	# Told in a pop-up: "you can make this now", what it is for and where.
	if not _loading:
		recipes_new.append(recipe_id)
	return true


## The pop-up for recipes just learned, and clears them; "" when none.
func take_new_recipes_text() -> String:
	if recipes_new.is_empty():
		return ""
	var lines := PackedStringArray([content.text("msg_recipes_new_title")])
	for id: String in recipes_new:
		var r := content.row("recipes", id)
		var use := content.text("recipe_use_" + id) if content.has("text", "recipe_use_" + id) else ""
		lines.append(content.text("msg_recipe_new_line", {"name": content.text(r["name"]), "where": content.text("ui_where_" + str(r["station"])), "use": use}))
	recipes_new.clear()
	return "\n".join(lines)


## Ideas: the first time an item is in the backpack, the ranger learns what it
## might make, told in one line.
func _check_ideas() -> void:
	for r: Dictionary in content.rows("ideas"):
		if ideas_had.has(r["id"]) or not r.has("item") or not backpack.has(r["item"]):
			continue
		ideas_had[r["id"]] = true
		for rid: String in r["recipes"]:
			learn_recipe(rid)
		message.emit(content.text(r["text"]))


# --- skills (phase 2b) -------------------------------------------------------------

func _skill_name(id: String) -> String:
	return content.text(content.row("skills", id)["name"])


## A level reached: its perk's recipes are learned now; the level-up is told
## on waking.
func _on_skill_level(id: String, l: int) -> void:
	pending_wake.append([id, l])
	var p := skills.perk_at(id, l)
	for rid: String in p.get("recipes", []):
		learn_recipe(rid)


## Offers the first specialty waiting to be chosen. False if none is waiting.
func offer_specialty() -> bool:
	wake_offer = false
	var waiting := skills.waiting()
	if waiting.is_empty():
		return false
	var id: String = waiting[0]
	skills.offered[id] = true
	var opts := []
	for sp: Dictionary in skills.offered_specialties(id):
		opts.append({"id": sp["id"], "label": content.text("ui_specialty_option", {"name": content.text(sp["name"]), "desc": content.text(sp["desc"])}), "enabled": true})
	choice_requested.emit("specialty:" + id, content.text("ui_specialty_title", {"skill": _skill_name(id), "level": skills.specialty_level()}), opts)
	return true


func choose_specialty(id: String, spec_id: String) -> bool:
	if not skills.choose(id, spec_id):
		return false
	message.emit(content.text("msg_specialty_chosen", {"skill": _skill_name(id), "name": content.text(content.row("specialties", spec_id)["name"])}))
	return true


## Puts skill changes that live outside the session in place.
func _apply_skills() -> void:
	structures.actions_override = roundi(skills.value("repair_actions", 0.0))
	structures.plank_mult = skills.value("repair_planks", 1.0)


## The Skills page: each skill's level and progress, what it has given so far,
## and its specialty.
func skill_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for r: Dictionary in content.rows("skills"):
		var id: String = r["id"]
		var l := skills.level(id)
		var p := skills.progress(id)
		if l >= skills.max_level():
			lines.append(content.text("ui_skill_line_max", {"name": _skill_name(id), "level": l}))
		else:
			lines.append(content.text("ui_skill_line", {"name": _skill_name(id), "level": l, "xp": int(p.x), "next": int(p.y)}))
		var got: PackedStringArray = []
		for pk: Dictionary in skills.perks_reached(id):
			got.append(content.text(pk["text"]))
		if not got.is_empty():
			lines.append(content.text("ui_skill_perks", {"list": "; ".join(got)}))
		var sp := str(skills.chosen[id])
		if sp != "":
			lines.append(content.text("ui_skill_specs", {"name": content.text(content.row("specialties", sp)["name"])}))
		elif skills.waiting().has(id):
			lines.append(content.text("ui_skill_choose"))
	lines.append("")
	lines.append(content.text("ui_known_recipes", {"n": recipes_known.size()}))
	return lines


func debug_set_skill(id: String, l: int) -> void:
	skills.set_level(id, l)


## Gives a specialty, raising the skill to its level if needed and replacing
## any earlier choice.
func debug_choose_specialty(spec_id: String) -> bool:
	if not content.has("specialties", spec_id):
		return false
	var id: String = content.row("specialties", spec_id)["skill"]
	if skills.level(id) < skills.specialty_level():
		skills.set_level(id, skills.specialty_level())
	skills.chosen[id] = ""
	return skills.choose(id, spec_id)


func debug_unlock_recipes() -> void:
	for r: Dictionary in content.rows("recipes"):
		recipes_known[r["id"]] = true
	for r: Dictionary in content.rows("ideas"):
		ideas_had[r["id"]] = true


func debug_regrow_forage() -> void:
	forage.regrow_all()


func debug_spawn_forage(t: Vector2i, forage_id: String) -> void:
	forage.add_spot(t, forage_id)


## How many places of each magical ingredient this save uses, and whether it
## has been found. Where they are is shown only with spoilers on.
func debug_magic_text(spoilers: bool) -> String:
	var lines := PackedStringArray()
	for id: String in forage.magic_places:
		var used := forage.magic_used.values().count(id)
		var line := ContentDB.lab("lab_magic_places") % [id, used, "yes" if finds_found.has(id) else "no"]
		if spoilers:
			var at := []
			for t: Vector2i in forage.magic_used:
				if forage.magic_at(t) == id:
					at.append("(%d, %d)" % [t.x, t.y])
			line += "  " + ", ".join(at)
		lines.append(line)
	return "\n".join(lines)


## Stands the ranger beside the nearest place of an ingredient (spoiler debug).
func debug_go_to_magic(id: String) -> bool:
	var best := Vector2i(-1, -1)
	for t: Vector2i in forage.magic_used:
		if forage.magic_at(t) == id and (best.x < 0 or outdoor_pos.distance_to(Vector2(t)) < outdoor_pos.distance_to(Vector2(best))):
			best = t
	if best.x < 0:
		return false
	if is_indoors():
		location = ""
		location_changed.emit(location)
	var dirs: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
	var faces: Array[int] = [FACING_UP, FACING_LEFT, FACING_RIGHT, FACING_DOWN]
	for i in dirs.size():
		if not world.is_solid(best + dirs[i]):
			outdoor_pos = Vector2(best + dirs[i]) + Vector2(0.5, 0.5)
			facing = faces[i]
			break
	_last_tile = Vector2i(-9999, -9999)
	_update_trace()
	return true


# --- debug tools (also used by the tests) ---------------------------------

func debug_set_time(minute: int) -> void:
	clock.set_minute(minute)
	weather.check_change(clock.minute)


func debug_skip_block() -> void:
	var starts: Array = tuning.value("weather.blocks")
	var b := weather.block_index(clock.minute)
	if b + 1 < starts.size():
		debug_set_time(int(starts[b + 1]))
	else:
		debug_skip_day()


func debug_skip_day() -> void:
	clock.start_next_day()


func debug_skip_season() -> void:
	var target := (clock.season + 1) % 4
	while clock.season != target:
		clock.start_next_day()


func debug_fast(on: bool) -> void:
	clock.speed_multiplier = tuning.num("time.debug_fast_multiplier") if on else 1.0


func debug_force_weather(id: String) -> void:
	weather.force_now(clock.minute, id)
	weather.check_change(clock.minute)


func debug_set_next_weather(id: String) -> void:
	weather.set_next_block(clock.minute, id)


func debug_set_needs(energy: float, warmth: float) -> void:
	needs.set_values(energy, warmth)


func debug_drain(energy_on: bool, warmth_on: bool) -> void:
	needs.energy_drain_on = energy_on
	needs.warmth_drain_on = warmth_on


func debug_teleport(spawn_name: String) -> void:
	if is_indoors():
		location = ""
		location_changed.emit(location)
	outdoor_pos = world.spawn(spawn_name)
	_last_tile = Vector2i(-9999, -9999)
	_update_trace()


func debug_add_item(item: String, n: int = 1) -> int:
	return backpack.add(item, n)


func debug_cabin_step(step: String, complete: bool) -> void:
	if complete:
		structures.debug_complete_step("test_cabin", step)
	else:
		structures.debug_undo_step("test_cabin", step)


## Completes, or undoes, every repair step of a building.
## Opens trail along a baked route as a ranger with a shovel and saw
## would: fells the snags standing in a gap, clears what is in the way and
## digs where the trail is missing, three tiles wide.
func debug_open_route(route_name: String) -> void:
	for id: String in jobs.spot_ids():
		if bool(jobs.spot_row(id).get("blocks_dig", false)):
			jobs.spots_done[id] = true
	var pts := world.route(route_name)
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var n := maxi(1, ceili(a.distance_to(b) * 2.0))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var t := Vector2i(floori(p.x), floori(p.y)) + o
				if not obstacle_at(t).is_empty():
					debug_clear_obstacle(t)
				if world.ground_at(t) != "trail" and world.ground_at(t) != "boards":
					if (tuning.value("trail.boardwalk_on") as Array).has(world.ground_at(t)):
						_set_boardwalk(t, true)
					else:
						debug_dig(t)


## Puts up a sign naming a place on the nearest good spot by a point.
func debug_sign_near(at: Vector2, place: String) -> bool:
	for r in range(1, 9):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var t := Vector2i(at) + Vector2i(dx, dy)
				if place_problem(t, "trail_sign") == "" and debug_put_up(t, "trail_sign", place):
					return true
	return false


const PLAYTEST_SITES: Array[String] = ["old_cabin", "outlook", "kettle_pond", "static_tower"]
const PLAYTEST_ROUTES: Array[String] = ["cabin", "outlook", "pond", "tower"]
const PLAYTEST_TRAIL_JOBS: Array[String] = ["reopen_pond_trail", "stake_west", "stake_east"]
const PLAYTEST_SEEN := 10.0   # tiles of map seen either side of each trail walked


## A playtest start: a new game in which Get the Station Shipshape is done,
## and the old cabin, the scenic outlook, Kettle Pond and the static tower
## are found, mapped, joined by trail, repaired, signed and open. All of it
## is done in the world as a ranger would, so the park is as a player who
## got this far would find it. It ends on a fresh morning, the road to town
## open. Offered on the title screen of playtest (debug) builds.
func debug_sites_open_start(new_seed: int = -1) -> void:
	new_game(new_seed)
	# The playtest start skips the First Days opening: the old first job,
	# done, and the sites open.
	first.legacy_start()
	# Get the Station Shipshape.
	for id in ["station_papers", "station_shelf", "station_boots"]:
		jobs.work_spot(id)
	if backpack.count("axe") == 0:
		backpack.add("axe")
		structures.chests["ranger_station"].remove("axe", 1)
	jobs.work_spot("station_branch")
	jobs.work_spot("station_can")
	var m := Vector2i(jobs.spot_pos("gate_marker"))
	for t: Vector2i in [m, m + Vector2i(1, 0), m + Vector2i(-1, 0), m + Vector2i(0, -1)]:
		if park.place_problem(t) == "" and park.put_thing(t, "trash_can"):
			backpack.remove("trash_can", 1)
			break
	jobs.update(true)
	# The trail out to each site, and the map of what was seen walking it.
	for r: String in PLAYTEST_ROUTES:
		debug_open_route(r)
		for p: Vector2 in world.route(r):
			map.reveal_circle(p, PLAYTEST_SEEN)
	# Each site found, mapped, repaired, signed and opened.
	for id: String in PLAYTEST_SITES:
		var row := content.row("sites", id)
		sites_found[id] = true
		map.mark_landmark(row["landmark"])
		if str(row["structure"]) != "":
			debug_repair_all(row["structure"], true)
		debug_sign_near(site_door(id), row["landmark"])
		jobs.update(true)
		open_site(id)
	# The trail jobs on the way, done by the digging above.
	for k: String in PLAYTEST_TRAIL_JOBS:
		if not jobs.is_done(k):
			if not jobs.is_active(k):
				jobs.add(k, "playtest")
			jobs.debug_finish(k)
	jobs.update(true)
	location = ""
	outdoor_pos = door_front("ranger_station") + Vector2(0, 1)
	debug_skip_day()
	# Their "done" cards were for the ranger who did the work, not for the
	# player starting here.
	jobs.cards.clear()


func debug_repair_all(structure_id: String, complete: bool) -> void:
	for st: Dictionary in content.row("structures", structure_id)["repair_steps"]:
		if complete:
			structures.debug_complete_step(structure_id, st["id"])
		else:
			structures.debug_undo_step(structure_id, st["id"])


func debug_reveal_map() -> void:
	map.reveal_all()


func debug_wipe_map() -> void:
	map.wipe()


## Clears or restores the obstacle covering a tile.
func debug_clear_obstacle(t: Vector2i, on: bool = true) -> bool:
	if on:
		var ob := obstacle_at(t)
		if ob.is_empty():
			return false
		_set_cleared(ob["origin"], ob["id"], true)
		return true
	for dx in range(0, 3):
		var o := t - Vector2i(dx, 0)
		if cleared.has(o):
			_set_cleared(o, "", false)
			return true
	return false


## Digs, or undoes the digging of, one tile of trail.
func debug_dig(t: Vector2i, on: bool = true) -> void:
	if on and can_dig(t):
		_set_dug(t, true)
	elif not on and dug.has(t):
		_set_dug(t, false)


func debug_reload_tuning() -> bool:
	return tuning.reload()


# --- the park (phase 3) ------------------------------------------------------------

## Whether a building's bed and chest are a renter's tonight.
func bed_taken(structure_id: String) -> bool:
	return structure_id == "test_cabin" and park.cabin_booked()


func _dist_to_rect(r: Rect2i) -> float:
	var rf := Rect2(Vector2(r.position), Vector2(r.size))
	var closest := Vector2(clampf(outdoor_pos.x, rf.position.x, rf.end.x), clampf(outdoor_pos.y, rf.position.y, rf.end.y))
	return closest.distance_to(outdoor_pos)


## The pad in reach that the ranger can see: a stake, a kit or a facility.
func pad_in_reach(reach: float) -> String:
	if is_indoors():
		return ""
	var best := ""
	var best_d := reach
	for r: Dictionary in park.pad_rows():
		var id: String = r["id"]
		if not park.pad_shown(id) and not park.built(id):
			continue
		var d := _dist_to_rect(park.pad_rect(id))
		if r["facility"] == "tower_lookout":
			d = outdoor_pos.distance_to(door_front(r["site"] if not content.has("sites", r["site"]) else content.row("sites", r["site"])["structure"]))
		if d <= best_d:
			best_d = d
			best = id
	return best


func thing_in_reach() -> Vector2i:
	if is_indoors():
		return Vector2i(-1, -1)
	var front := ranger_tile() + facing_vector()
	if park.things.has(front):
		return front
	var best := Vector2i(-1, -1)
	var best_d := tuning.num("world.interact_reach_tiles")
	for t: Vector2i in park.things:
		var d := outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5))
		if d <= best_d:
			best_d = d
			best = t
	return best


## Something small X would pick up or open here: litter, a stone pile,
## forage (tracker #160: these come before an idle badger stone).
func pickup_in_reach() -> bool:
	return litter_in_reach().x >= 0 or pile_in_reach().x >= 0 or forage_in_reach().x >= 0 or object_forage_in_reach().x >= 0


func litter_in_reach() -> Vector2i:
	if is_indoors():
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var best_d := tuning.num("upkeep.litter_reach_tiles")
	var c := ranger_tile()
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var t := c + Vector2i(dx, dy)
			if not park.litter.has(t):
				continue
			var d := outdoor_pos.distance_to(Vector2(t) + Vector2(0.5, 0.5))
			if d <= best_d:
				best_d = d
				best = t
	return best


func fire_ring_in_reach() -> Vector2i:
	var t := thing_in_reach()
	if t.x >= 0 and park.things[t]["id"] == "fire_ring":
		return t
	return Vector2i(-1, -1)


func rent_sign_tile() -> Vector2i:
	var r := content.row("sites", "old_cabin")
	return Vector2i(int(r["rent_sign"][0]), int(r["rent_sign"][1]))


## X near something of the park's. Returns true if it did something.
func _park_interact() -> bool:
	var reach := tuning.num("world.interact_reach_tiles")
	# A lost party first: they are what matters most.
	var lp := park.lost_party()
	if not lp.is_empty() and outdoor_pos.distance_to(lp["pos"]) <= tuning.num("visitors.lost_find_reach_tiles"):
		jobs.event("talk", {"party": "lost"})
		var tip := park.find_lost()
		skills.act("find_lost_party")
		talking.on_event("lost_found")
		talking.flags["lost_found"] = true
		message.emit(content.text("msg_found_party", {"n": tip}))
		return true
	var bi := park.badger_near(outdoor_pos, tuning.num("badgers.reach_tiles"))
	if bi >= 0:
		shoo_badger(bi)
		return true
	# The scouts' troop leader, for their litter badge.
	if jobs.is_active("scouts_badge"):
		for p: Dictionary in park.parties:
			if str(p["kind"]) == "scout_troop" and outdoor_pos.distance_to(p["pos"]) <= tuning.num("visitors.lost_find_reach_tiles"):
				jobs.event("talk", {"party": "scout_troop"})
				message.emit(content.text("jt_talk_scouts"))
				return true
	var lt := litter_in_reach()
	if lt.x >= 0:
		pick_litter(lt)
		return true
	# Gate Campground: its fire, woodpile, board and pump.
	if gate_camp.interact():
		return true
	var th := thing_in_reach()
	if th.x >= 0:
		var id: String = park.things[th]["id"]
		if id == "trash_can":
			empty_can(th)
		elif id == "fire_ring":
			if int(park.things[th]["lit"]) <= 0:
				light_fire_ring(th)
		elif id == "bench":
			pass
		elif id == "free_library":
			message.emit(pastimes.use_library())
		return true
	if structures.is_open("test_cabin") and outdoor_pos.distance_to(Vector2(rent_sign_tile()) + Vector2(0.5, 0.5)) <= reach:
		pending_confirm = "rent_sign"
		confirm_requested.emit("rent_sign", content.text("msg_rent_sign", {"mode": content.text("rent_for_rent" if park.rent_mode == "rent" else "rent_ranger_only")}))
		return true
	var pad := pad_in_reach(reach)
	if pad != "":
		var fac: String = park.pad_row(pad)["facility"]
		var name := content.text(park.fac_row(pad)["name"]).to_lower()
		match park.pad_state(pad):
			"":
				message.emit(content.text("msg_pad_here", {"name": name}))
			"ordered":
				message.emit(content.text("msg_pad_ordered", {"name": name}))
			"kit", "building":
				message.emit(content.text("msg_build_progress", {"name": name, "done": int(park.pads[pad]["done"]), "total": int(park.fac_row(pad)["actions"])}))
			"built":
				if fac == "kiosk":
					open_gift_shelf()
				elif fac == "suggestion_box":
					read_box()
				elif fac == "bathroom":
					clean_bathroom(pad)
				else:
					message.emit(content.text(park.fac_row(pad)["name"]))
		return true
	return false


func open_gift_shelf() -> void:
	if park.gift_shelf.size() > 0 and not ideas_had.has("gift_shelf"):
		var empty := true
		for i in park.gift_shelf.size():
			if park.gift_shelf.item_at(i) != "":
				empty = false
		if empty:
			ideas_had["gift_shelf"] = true
			for rid: String in content.row("ideas", "gift_shelf")["recipes"]:
				learn_recipe(rid)
			message.emit(content.text("msg_gift_ideas"))
	storage_opened.emit(content.text("ui_gift_shelf"), park.gift_shelf)
	message.emit(content.text("msg_gift_shelf_how"))


func read_box() -> String:
	var got := park.read_cards()
	if got.is_empty():
		message.emit(content.text("msg_box_empty") + " " + content.text("msg_box_how"))
		return ""
	var texts: PackedStringArray = []
	for c: Dictionary in got:
		texts.append(str(c["text"]))
	var text := "\n\n".join(texts)
	box_offer = got.any(func(c: Dictionary) -> bool: return bool(c["asks"]) and not jobs.card_template(c).is_empty())
	note_read.emit(text)
	return text


## After reading the box: offers to pin cards that ask for something.
func offer_pins() -> bool:
	box_offer = false
	var opts := []
	var offered := 0
	for i in range(park.cards.size() - 1, -1, -1):
		var c: Dictionary = park.cards[i]
		if bool(c["asks"]) and not bool(c.get("taken", false)) and bool(c["read"]) and not jobs.card_template(c).is_empty() and offered < tuning.integer("jobs.cards_offer_most"):
			opts.append({"id": str(i), "label": content.text("ui_box_pin", {"text": c["text"]})})
			offered += 1
	if opts.is_empty():
		return false
	pending_confirm = "pin_card"
	choice_requested.emit("pin_card", content.text("ui_box_pin_title"), opts)
	return true


func clean_bathroom(pad: String) -> void:
	var bi := -1
	for i in park.badgers.size():
		if str(park.badgers[i].get("nap", "")) == pad and int(park.badgers[i]["away_until"]) <= clock.absolute_day():
			bi = i
	if bi >= 0:
		message.emit(content.text("msg_bathroom_badger"))
		shoo_badger(bi)
		return
	park.clean_bathroom(pad)
	jobs.event("clean", {"pad": pad})
	needs.spend(tuning.num("upkeep.clean_energy"))
	message.emit(content.text("msg_bathroom_cleaned"))
	work_minutes(tuning.integer("upkeep.clean_minutes"))
	_check_collapse()


func empty_can(t: Vector2i) -> void:
	if int(park.things[t]["trash"]) <= 0 and not bool(park.things[t]["tipped"]):
		message.emit(content.text("msg_can_empty"))
		return
	park.empty_can(t)
	jobs.event("empty", {"place": park.place_of(Vector2(t))})
	needs.spend(tuning.num("upkeep.empty_energy"))
	message.emit(content.text("msg_can_emptied"))
	work_minutes(tuning.integer("upkeep.empty_minutes"))
	_check_collapse()


func pick_litter(t: Vector2i) -> void:
	var found := park.pick_litter(t)
	_note_litter_picked()
	jobs.event("pick_up", {"pos": Vector2(t) + Vector2(0.5, 0.5)})
	needs.spend(tuning.num("upkeep.litter_energy"))
	if found != "":
		message.emit(content.text("msg_belonging", {"thing": found}))
	else:
		message.emit(content.text("msg_litter_picked"))
	_check_collapse()


func shoo_badger(i: int) -> void:
	var b: Dictionary = park.badgers[i]
	if not park.met_badger:
		park.met_badger = true
		park.add_note(content.text("note_first_badger", {"place": park.place_name(b["place"])}), "badger")
		message.emit(content.text("msg_badger_first"))
	park.shoo(i)
	jobs.event("shoo", {"place": str(b["place"])})
	needs.spend(tuning.num("badgers.shoo_energy"))
	if park.met_badger:
		message.emit(content.text("msg_badger_shooed"))
	work_minutes(tuning.integer("badgers.shoo_minutes"))
	_check_collapse()


func light_fire_ring(t: Vector2i) -> bool:
	if not backpack.remove("firewood", 1):
		message.emit(content.text("msg_fire_ring_cold"))
		return false
	park.things[t]["lit"] = int(park.things[t]["lit"]) + fire_minutes_per_firewood()
	park.changed.emit()
	message.emit(content.text("msg_fire_ring_lit"))
	return true


## Puts down the held bench, trash can, picnic table or fire ring in front.
func place_park_thing() -> bool:
	if is_indoors():
		return false
	var item := selected_item()
	var id := park.thing_for_item(item)
	var t := Vector2i(-1, -1)
	var why := ""
	for c: Vector2i in place_tiles():
		var w := "msg_place_bad_spot" if not camp.is_empty() and (camp["bed"] == c or camp["fire"] == c) else park.place_problem(c)
		if w == "":
			t = c
			break
		if why == "":
			why = w
	if t.x < 0:
		message.emit(content.text(why))
		return false
	if not backpack.remove(item, 1):
		return false
	var said := jobs.placed_feedback(t, id)
	park.put_thing(t, id)
	land_changed.emit(t)
	message.emit(content.text("msg_thing_placed", {"name": content.item_name(item).to_lower()}))
	for line in said:
		message.emit(line)
	work_minutes(tuning.integer("signs.put_up_minutes"))
	return true


func pick_up_park_thing(t: Vector2i) -> bool:
	var id: String = park.things[t]["id"]
	var item: String = content.row("placeables", id)["item"]
	if backpack.room_for(item) < 1:
		message.emit(content.text("msg_backpack_full"))
		return false
	park.pick_up_thing(t)
	backpack.add(item, 1)
	land_changed.emit(t)
	message.emit(content.text("msg_thing_picked_up", {"name": content.item_name(item).to_lower()}))
	return true


## The hammer at a pad: build its kit, or offer to take the facility down.
func hammer_pad(pad: String) -> Dictionary:
	var name := content.text(park.fac_row(pad)["name"]).to_lower()
	var st := park.pad_state(pad)
	if st == "built":
		if bool(park.pad_row(pad).get("built", false)):
			return {"ok": false, "reason": "fixed"}
		pending_confirm = "take_down:" + pad
		confirm_requested.emit(pending_confirm, content.text("msg_take_down_confirm", {"name": name, "n": park.refund_for(pad)}))
		return {"ok": true, "reason": "confirm"}
	if st != "kit" and st != "building":
		message.emit(content.text("msg_pad_here", {"name": name}))
		return {"ok": false, "reason": "no_kit"}
	var res := park.build_action(pad)
	needs.spend(tuning.num("facilities.energy_per_action") * skills.energy_for("repair"))
	skills.act("repair")
	if res["built"]:
		message.emit(content.text("msg_built", {"name": name}))
	else:
		message.emit(content.text("msg_build_progress", {"name": name, "done": res["done"], "total": res["total"]}))
	work_minutes(tuning.integer("facilities.minutes_per_action"))
	_check_collapse()
	return res


func _lower_first(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


## Old saves: a new piece built before any job asked for it comes down,
## and what it took goes back in the pack (tracker #131).
func _hand_back_unasked() -> void:
	var down := jobs.take_down_unasked()
	for id: String in down:
		var needs: Dictionary = down[id]
		for it: String in needs:
			var left := backpack.add(it, int(needs[it]))
			if left > 0:
				var pile := Vector2i(floori(outdoor_pos.x), floori(outdoor_pos.y))
				if not piles.has(pile):
					piles[pile] = Inventory.new(content, tuning.integer("storage.pile_slots"))
				piles[pile].add(it, left)
		var said := content.text("fx_piece_returned", {"what": jobs.piece_name(id), "needs": jobs.needs_text(needs)})
		message.emit(said.left(1).to_upper() + said.substr(1))


func _take_down_facility(pad: String) -> void:
	var name := content.text(park.fac_row(pad)["name"]).to_lower()
	var n := park.take_down(pad)
	message.emit(content.text("msg_taken_down_fac", {"name": name, "n": n}))


func open_catalog() -> void:
	if not jobs.unlocks.has("catalog"):
		message.emit(content.text("jt_catalog_locked"))
		return
	list_requested.emit("catalog", content.text("ui_catalog", {"wallet": park.money.wallet}), park.catalog_options())


func staff_options() -> Array:
	var out := []
	for st: Dictionary in park.staff:
		var pr := content.row("staff_people", st["person"])
		var role := content.text(content.row("staff_roles", st["role"])["name"])
		out.append({"id": "go:" + str(st["person"]), "label": content.text("ui_staff_hired", {"name": content.text(pr["name"]), "role": role, "status": content.text("ui_staff_off" if bool(st["off"]) else "ui_staff_working")})})
		if st["role"] == "custodian":
			out.append({"id": "assign:" + str(st["person"]), "label": content.text("ui_staff_assign", {"name": content.text(pr["name"]), "n": (st["assigned"] as Array).size(), "most": int(content.row("staff_roles", "custodian")["jobs"])})})
	for pid: String in park.board:
		var pr := content.row("staff_people", pid)
		var role := content.row("staff_roles", pr["suits"])
		out.append({"id": "hire:" + pid, "label": content.text("ui_staff_hire", {"name": content.text(pr["name"]), "role": content.text(role["name"]).to_lower(), "wage": int(role["wage"]), "line": content.text(pr["line"])})})
	if out.is_empty():
		out.append({"id": "", "label": content.text("ui_staff_none"), "enabled": false})
	return out


func open_staff_board() -> void:
	list_requested.emit("staff", content.text("ui_staff_board"), staff_options())


func assign_options(person: String) -> Array:
	var st := {}
	for o: Dictionary in park.staff:
		if o["person"] == person:
			st = o
	var out := []
	for j: Dictionary in park.jobs_for_custodian():
		var on := (st.get("assigned", []) as Array).has(j["key"])
		out.append({"id": str(j["key"]), "label": content.text("ui_assign_line", {"mark": content.text("ui_assign_on" if on else "ui_assign_off"), "name": j["label"]})})
	return out


## The stay-open lists (O3b b2): each verb's answer, what it shows and its
## title. An answer returns the next list's kind, "close", or "".
func _register_lists() -> void:
	var l := lists
	var wallet := func() -> String: return "  ·  %dg" % park.money.wallet
	l.add("shop", "shops", _ls_shop, func(q: Dictionary) -> Array: return shops.menu_options(q["arg"]),
		func(q: Dictionary) -> String: return content.text("shop_title", {"name": content.row("town_places", q["arg"])["name"]}) + wallet.call())
	l.add("buy", "shops", _ls_buy_sell, func(q: Dictionary) -> Array: return shops.buy_options(q["arg"]),
		func(q: Dictionary) -> String: return content.text("shop_title_buy", {"name": content.row("town_places", q["arg"])["name"]}) + wallet.call())
	l.add("sell", "shops", _ls_buy_sell, func(q: Dictionary) -> Array: return shops.sell_options(q["arg"]),
		func(q: Dictionary) -> String: return content.text("shop_title_sell", {"name": content.row("town_places", q["arg"])["name"]}) + wallet.call())
	l.add("fstall", "festivals", _ls_fstall, func(_q: Dictionary) -> Array: return festivals.stall_options(),
		func(_q: Dictionary) -> String: return content.text("fest_stall_title") + wallet.call())
	l.add("home", "home", _ls_home, func(_q: Dictionary) -> Array: return home.order_options(),
		func(_q: Dictionary) -> String: return content.text("home_menu") + wallet.call())
	l.add("yr_stall", "year", _ls_yr_stall, func(_q: Dictionary) -> Array: return year.stall_options(),
		func(_q: Dictionary) -> String: return content.text("town_saturday_title") + wallet.call())
	l.add("books", "shops", _ls_books, func(_q: Dictionary) -> Array: return shops.book_options(),
		func(_q: Dictionary) -> String: return content.text("books_title"))
	l.add("catalog_dest", "park", _ls_catalog_dest, func(_q: Dictionary) -> Array: return park.dest_options(),
		func(_q: Dictionary) -> String: return content.text("ui_catalog_dest_title"))
	l.add("catalog", "park", _ls_catalog, func(_q: Dictionary) -> Array: return park.catalog_options(),
		func(_q: Dictionary) -> String: return content.text("ui_catalog", {"wallet": park.money.wallet}))
	l.add("staff", "park", _ls_staff, func(_q: Dictionary) -> Array: return staff_options(),
		func(_q: Dictionary) -> String: return content.text("ui_staff_board"))
	l.add("assign", "park", _ls_assign, func(q: Dictionary) -> Array: return assign_options(q["arg"]), _ls_assign_title)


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


## Phase 4, step 5: the shops. "close" asks the list to shut.
func _ls_shop(q: Dictionary, o: String) -> String:
	var place: String = q["arg"]
	match o:
		"talk":
			var who := shops.keeper(place)
			if MooseBeaver.is_staff(who):
				mb.talk(who)
				return "close"
			# 0.10.29: "Talk" picked from the counter's menu talks; it
			# never gives what's in hand.
			_talk_to(who, true)
			return "close"
		"buy":
			return "buy:" + place
		"sell":
			return "sell:" + place
		"catalog":
			if not jobs.unlocks.has("catalog"):
				message.emit(content.text("jt_catalog_locked"))
				return "close"
			return "catalog"
		"home":
			return "home"
		"tip":
			mb.tip()
			return ""
		"postcard":
			send_postcard()
			return "close"
		"skillbooks":
			_say("hester", quill.skill_pointer())
			return "close"
	return ""


func _ls_buy_sell(q: Dictionary, o: String) -> String:
	var place: String = q["arg"]
	if o == "back":
		return "shop:" + place
	var how := o.get_slice(":", 0)
	var item := o.get_slice(":", 1)
	if how == "sell":
		shops.sell(place, item)
	else:
		shops.buy(place, how, item)
		# 0.10.31: a meal taken in plays as a vignette; the list closes.
		if how == "here" and pastimes.is_active():
			return "close"
	return ""


func _ls_fstall(_q: Dictionary, o: String) -> String:
	if o == "back":
		return "close"
	festivals.buy(o.get_slice(":", 1))
	return ""


func _ls_home(_q: Dictionary, o: String) -> String:
	if o == "back":
		return "shop:carpentry"
	var up := o.get_slice(":", 1)
	var why := home.order(up)
	if why == "home_cant_afford":
		message.emit(home.order_problem_text(up))
	elif why != "":
		message.emit(content.text(why))
	else:
		message.emit(content.text("home_ordered", {"name": content.text("home_" + up)}))
		structures.changed.emit(Home.STATION)
	return ""


func _ls_yr_stall(_q: Dictionary, o: String) -> String:
	if o == "back":
		return "close"
	year.stall_sell(o)
	return "yr_stall"


func _ls_books(_q: Dictionary, o: String) -> String:
	var text := shops.read_book(o)
	if text != "":
		note_read.emit(text)
		# Hester and Books: the reading room rests a little.
		if town_inside == Archive.PLACE:
			archive.on_read()
	return "close"


func _ls_catalog_dest(_q: Dictionary, o: String) -> String:
	park.deliver_to = "" if o == "station" else o
	return "catalog"


func _ls_catalog(_q: Dictionary, o: String) -> String:
	if o == "dest":
		return "catalog_dest"
	var why := park.order(o)
	if why != "":
		message.emit(content.text(why, {"name": ""}))
	else:
		var r := content.row("catalog", o.split("@")[0])
		message.emit(content.text("msg_ordered", {"name": content.text(r["name"])}))
	return ""


func _ls_staff(_q: Dictionary, o: String) -> String:
	if o.begins_with("hire:"):
		var pid := o.substr(5)
		if park.hire(pid):
			message.emit(content.text("msg_staff_hired", {"name": content.text(content.row("staff_people", pid)["name"])}))
	elif o.begins_with("go:"):
		var bye := park.let_go(o.substr(3))
		if bye != "":
			note_read.emit(bye)
	elif o.begins_with("assign:"):
		return o
	return ""


func _ls_assign(q: Dictionary, o: String) -> String:
	park.toggle_assign(q["arg"], o)
	return ""


func _ls_assign_title(q: Dictionary) -> String:
	var pr := content.row("staff_people", q["arg"])
	return content.text("ui_assign_title", {"name": content.text(pr["name"]), "most": int(content.row("staff_roles", "custodian")["jobs"])})


## The rough circle on the map around a lost party, or {}.
func lost_hint() -> Dictionary:
	if park.lost.is_empty():
		return {}
	return {"center": park.lost["center"], "radius": tuning.num("visitors.lost_rumor_radius"), "text": content.text("msg_lost_hint")}


# --- park debug tools (also used by the tests) -------------------------------------

func debug_money(n: int) -> void:
	if n >= 0:
		park.money.earn(clock.absolute_day(), "budget", n)
	else:
		park.money.spend(clock.absolute_day(), "catalog", mini(-n, park.money.wallet))


## Skips to the morning of the next seventh day.
func debug_skip_to_week_end() -> void:
	clock.start_next_day()
	while park.week_day() != tuning.integer("money.week_days"):
		clock.start_next_day()


func debug_spawn_party(kind: String) -> Dictionary:
	var r := content.row("visitor_types", kind)
	var size := int(r["party"][0])
	var nights := int(r["nights"][1])
	var home := ""
	if nights > 0:
		var homes := park.camp_homes().keys()
		if homes.is_empty():
			return {}
		home = homes[0]
	return park.spawn(kind, size, home, nights)


func debug_set_clean(pad: String, v: float) -> void:
	if park.pads.has(pad):
		park.pads[pad]["clean"] = v
		park.changed.emit()


func debug_set_can(t: Vector2i, n: int) -> void:
	if park.things.has(t):
		park.things[t]["trash"] = n
		park.changed.emit()


func debug_send_badger(place: String) -> bool:
	return park.send_badger(place)


func debug_lose_party() -> bool:
	for p: Dictionary in park.parties:
		if p["state"] == "walk":
			var t := park._cur_tile(p)
			if t.x >= 0 and park.lose(p, t):
				return true
	return false


## Builds a facility at a pad at once, kit and all.
func debug_build(pad: String) -> void:
	park.pads[pad] = {"state": "kit", "done": 0, "clean": 100.0}
	for i in int(park.fac_row(pad)["actions"]):
		park.build_action(pad)


## Runs the park for a number of days with the ranger doing nothing, and
## reports what happened.
func debug_run_unattended(days: int) -> String:
	var start_wallet := park.money.wallet
	var visitors := 0
	var low := park.money.wallet
	for i in days:
		park.advance_to(float(tuning.integer("time.day_end_minute")))
		visitors += int(park.week["visitors"]) if park.week_day() == tuning.integer("money.week_days") - 0 else 0
		clock.start_next_day()
		low = mini(low, park.money.wallet)
	park.morning_lines = []
	return ContentDB.lab("lab_ran_days") % [days, start_wallet, park.money.wallet, low, park.parties.size(), park.badgers.size(), park.litter.size(), park.unread_cards().size(), park.letters.size()]


# --- Phase 4b: a life there ----------------------------------------------------------

## After the station's upgrades change: the second room's extra footprint is
## solid outside, and the room is rebuilt.
func _after_home() -> void:
	var p: Dictionary = world.structure_placement(Home.STATION)
	var w := int(p["size"][0])
	var most := int(home.upgrade("second_room").get("outside_width", 4))
	for x in range(w, w + most):
		for y in int(p["size"][1]):
			world.set_blocked(Vector2i(int(p["pos"][0]) + x, int(p["pos"][1]) + y), x < w + home.extra_width())
	# The living wing on the station's left (0.9.3) is always there.
	var wing := int(content.row("structures", Home.STATION).get("wing_tiles", 0))
	for x in range(-wing, 0):
		for y in int(p["size"][1]):
			world.set_blocked(Vector2i(int(p["pos"][0]) + x, int(p["pos"][1]) + y), true)
	structures.changed.emit(Home.STATION)


## The Home of the room the ranger is in: the station's, or a shelter's (6c).
func home_here() -> Home:
	return shelter_homes.get(location, home)


func _shelter_homes_dict() -> Dictionary:
	var out := {}
	for sh: String in shelter_homes:
		out[sh] = (shelter_homes[sh] as Home).to_dict()
	return out


## C in the station (or a shelter, 6c) with furniture held, or an empty hand.
func decorate(item: String) -> void:
	var args := {"what": content.text("home_way_door")}
	var h := home_here()
	var room := h.room_id
	if not h.carrying.is_empty() or item == "" or not content.has("furniture", item):
		var r0 := h.use_empty_hand()
		structures.changed.emit(room)
		if r0 != "" and r0 != "picked" and r0 != "lifted":
			message.emit(content.text(r0, args))
		return
	var why := h.place_held(item)
	structures.changed.emit(room)
	if why != "":
		message.emit(content.text(why, args))
		return
	var key := "home_surface" if bool(content.row("furniture", item).get("surface", false)) else "home_placed"
	message.emit(content.text(key, {"item": content.item_name(item).to_lower()}))


## C on the garden plot with seeds, the watering can or the shovel.
func use_in_garden(item: String) -> void:
	var gt := garden.faced()
	var kind := str(content.row("items", item)["kind"])
	var res := ""
	if kind == "seed":
		res = garden.plant(gt, item)
	elif item == "watering_can":
		res = garden.water(gt)
		if res == "garden_watered":
			tool_landed.emit(item, gt, "water")
	else:
		res = garden.dig(gt)
		if res == "garden_dug" or res == "garden_cleared":
			needs.spend(tuning.num("trail.energy"))
			tool_landed.emit(item, gt, "dirt")
	if res == "":
		return
	var cid := garden.crop_for_seed(item)
	var season := content.text("season_" + str(garden.crop(cid)["season"])) if cid != "" else ""
	message.emit(content.text(res, {"item": content.item_name(item).to_lower(), "season": season}))


## After Esme's line at her open caravan: a reading, as a yes or no.
func offer_reading() -> bool:
	if not _reading_offer:
		return false
	_reading_offer = false
	if fortune.read_today():
		message.emit(fortune.line("already"))
		return false
	pending_confirm = "fortune"
	confirm_requested.emit("fortune", fortune.line("offer"))
	return true


func read_fortune() -> void:
	weird.on_reading()
	var r := fortune.reading()
	if r.is_empty():
		message.emit(fortune.line("already" if fortune.read_today() else "shut"))
		return
	if bool(r.get("cant_afford", false)):
		message.emit(content.text("fortune_cant_afford"))
		return
	fortune_read.emit(r)


## The Social page: a sweetheart's row asks about just being friends.
func ask_just_friends(person: String) -> void:
	if not life.dating.has(person):
		return
	pending_confirm = "friends:" + person
	confirm_requested.emit(pending_confirm, content.text("romance_friends_ask", {"name": shops.first_name(person)}))


## X at the festival's spots: the activity, the stall or the supper table.
func _interact_festival() -> bool:
	var spot := festivals.spot_here(town_pos)
	match spot:
		"activity":
			var a := festivals.activity()
			if a.has("text"):
				note_read.emit(str(a["text"]) + "\n\n" + festivals.whats_next())
			elif not a.is_empty():
				choice_requested.emit(str(a["kind"]), str(a["title"]), a["options"])
			return true
		"stall":
			list_requested.emit("fstall", content.text("fest_stall_title") + "  ·  %dg" % park.money.wallet, festivals.stall_options())
			return true
		"supper":
			note_read.emit(festivals.supper())
			return true
		"apples":
			var ap := festivals.apples()
			if ap.has("text"):
				note_read.emit(str(ap["text"]))
			else:
				choice_requested.emit(str(ap["kind"]), str(ap["title"]), ap["options"])
			return true
	if spot.begins_with("sweets:"):
		message.emit(festivals.sweets(int(spot.get_slice(":", 1))))
		return true
	return false


## The festival's activity answered: the judges, the wish, the winner, the
## fire. A lantern's colour asks for the wish next.
func answer_festival(kind: String, option: String) -> void:
	var text := festivals.choose(kind, option)
	# Once the activity's done, say what's left to do (tracker #113).
	if text != "" and kind != "fest:colour" and kind != "fest:apples":
		text += "\n\n" + festivals.whats_next()
	if text != "":
		note_read.emit(text)
	if kind == "fest:colour":
		var a := festivals.activity()
		if a.has("kind"):
			choice_requested.emit(str(a["kind"]), str(a["title"]), a["options"])


# --- 4b debug tools (also used by the tests) -------------------------------------------

func debug_set_hearts(person: String, hearts: int) -> void:
	town.met[person] = true
	town.friendship[person] = mini(hearts * tuning.integer("friendship.points_per_heart"), town.cap(person))


func debug_play_event(id: String) -> void:
	if content.has("spoiler_heart_events", id):
		var who := str(life.row(id)["person"])
		if town.hearts(who) < int(life.row(id)["hearts"]):
			debug_set_hearts(who, int(life.row(id)["hearts"]))
		life.start(id)


## Phase 6a debug tools (F1): mend the bridge; put the ranger in the canoe
## at the landing or the cart at the camp; jump to the melt, low water or
## the freeze.
func debug_far_bank(what: String) -> String:
	match what:
		"bridge":
			jobs.spots_done["bridge_mend"] = true
			jobs.mark_dirty()
			vehicles.update()
			return ContentDB.lab("lab_bridge_mended")
		"canoe", "cart":
			jobs.unlocks[what] = true
			vehicles.riding = ""
			vehicles.place_new()
			if in_town:
				leave_town()
			if is_indoors():
				leave_building()
			if what == "canoe" and clock.season == 3:
				clock.season = 2
				_apply_seasons()
			outdoor_pos = (vehicles.canoe_pos if what == "canoe" else vehicles.cart_pos)
			vehicles.board(what)
			return ContentDB.lab("lab_in_the") % what
		"melt", "summer", "freeze":
			clock.season = {"melt": 0, "summer": 1, "freeze": 3}[what]
			clock.day = {"melt": 2, "summer": 10, "freeze": 20}[what]
			_apply_seasons()
			return ContentDB.lab("lab_season_set") % [clock.season_name(), clock.day]
	return ""


## Phase 6b debug tools (F1): go to a far-bank site or open it; set dawn,
## day, dusk or night; jump to the season's turning day (the Ring of Nine).
## Phase 6c's F1 tools: journal pages, a wandering sign, the review now,
## park status, a creature settled, the hidden things' days.
func debug_year(what: String, arg: int = 0) -> String:
	match what:
		"page":
			year.take_page(arg)
			return "Page %d." % arg
		"pages":
			for n in range(1, tuning.integer("year.pages")):
				year.pages[str(n)] = clock.absolute_day()
				year.clue("ranger", "page_%d" % n)
			_refresh_spot_rooms()
			far.changed.emit()
			return "Pages 1 to 8."
		"sign":
			year.wander_week = -1
			var was := year.wandered.size()
			year.call("_wander")
			return ContentDB.lab("lab_sign_wandered") if year.wandered.size() > was else ContentDB.lab("lab_no_sign_wandered")
		"review":
			clock.season = 3
			clock.day = tuning.integer("year.review_day")
			clock.set_minute(tuning.integer("year.review_minute"))
			year.reviews.erase(str(clock.year))
			year.deliver_review()
			return ContentDB.lab("lab_chief_review")
		"status":
			year.status = clampi(arg, 0, 4)
			year.status_day[str(year.status)] = clock.absolute_day()
			far.changed.emit()
			return "Status: %s." % year.status_name()
		"midsummer":
			clock.season = 1
			clock.day = tuning.integer("year.midsummer_day")
			clock.set_minute(tuning.integer("year.heron_from") + 5)
			_apply_seasons()
			far.ledge_done = true
			far.changed.emit()
			return ContentDB.lab("lab_midsummer_night")
		"bigfoot":
			clock.season = 3
			clock.day = tuning.integer("year.bigfoot_from_day")
			clock.set_minute(1320)
			_apply_seasons()
			facts.erase("bigfoot")
			outdoor_pos = year.bigfoot_pos() + Vector2(0, 8)
			far.changed.emit()
			return ContentDB.lab("lab_deep_winter")
		"solstice":
			far.shadows_read["midwinter"] = true
			_refresh_spot_rooms()
			return ContentDB.lab("lab_midwinter_shadow")
	return ""


## Settles a creature at once (its creature job finished), for F1 and tests.
func debug_settle(c: String) -> String:
	if not content.has("creatures", c):
		return ContentDB.lab("lab_no_creature") % c
	var key := str(creatures.row(c).get("job", ""))
	if key == "":
		return ContentDB.lab("lab_no_job")
	if not jobs.known.has(key):
		jobs.add(key, "given")
	jobs.known[key]["finished"] = true
	jobs.mark_dirty()
	return "%s settled." % c


func debug_far_site(site: String, what: String) -> String:
	match what:
		"go":
			if in_town:
				leave_town()
			if is_indoors():
				leave_building()
			jobs.spots_done["bridge_mend"] = true
			vehicles.update()
			outdoor_pos = site_door(site) + Vector2(0, 1.5)
			sites_found[site] = true
			jobs.mark_dirty()
			return "At %s." % site
		"open":
			sites_found[site] = true
			debug_open_site(site)
			return "Opened %s." % site
		"dawn", "day", "dusk", "night":
			var sun: Array = tuning.value("light.sun." + clock.season_name())
			var m: int = {"dawn": int(sun[0]) + 10, "day": 720, "dusk": int(sun[1]) + 10, "night": 1380}[what]
			clock.set_minute(m)
			wildlife.refresh_creatures()
			return "It's %s." % what
		"turning":
			clock.day = tuning.integer("far_sites.turning_day")
			var sun2: Array = tuning.value("light.sun." + clock.season_name())
			clock.set_minute(int(sun2[0]) + 10)
			return ContentDB.lab("lab_turning_day")
	return ""


func debug_start_festival(id: String) -> void:
	var r := festivals.row(id)
	clock.season = int(r["season"])
	clock.day = int(r["day"])
	clock.set_minute(int(r["start"]))
	town_open = true
	if not in_town:
		enter_town()
	if town_inside != "":
		leave_town_room()
	festivals.attended.erase("%s:%d" % [id, clock.year])
	festivals.joined.erase("%s:%d" % [id, clock.year])
	var c: Array = r["center"]
	town_pos = Vector2(float(c[0]) + 0.5, float(c[1]) + 0.5)
	festivals.update()


func debug_finish_upgrade() -> void:
	if home.building == "":
		for u: Dictionary in home.upgrades_in_order():
			if not home.has(str(u["id"])):
				home.building = str(u["id"])
				break
	home.finish_now()
	_after_home()


## Puts a townsperson where their routine has them now, without the walk.
func debug_person_to_routine(person: String) -> void:
	if not town.people.has(person):
		town.place_everyone()
	var at := town.routine_place(person)
	var t: Vector2i = town.places.get(at, town.places["square_green"])
	town.people[person] = {"pos": Vector2(t) + Vector2(0.5, 0.5), "path": [], "facing": FACING_DOWN, "goal": at}


func debug_grow_crops() -> void:
	garden.grow_all()


func debug_set_weekday(day: String) -> void:
	var want := Town.DAYS.find(day)
	while want >= 0 and town.weekday() != day:
		clock.start_next_day()


# --- Phase 5b debug ---------------------------------------------------------------------

## Jumps to the next full moon's dusk.
func debug_next_full_moon() -> void:
	clock.start_next_day()
	while not creatures.is_full_moon_day():
		clock.start_next_day()
	var sun: Array = tuning.value("light.sun." + clock.season_name())
	clock.set_minute(int(sun[1]) + 20)
	wildlife.morning()
	creatures.morning()
	wildlife.refresh_creatures()


func debug_creature_hearts(c: String, n: int) -> void:
	creatures.points[c] = n * tuning.integer("creatures.points_per_heart")
	creatures.changed.emit()
	jobs.mark_dirty()


## Finishes the current step of a creature's job (adding the job first if
## it hasn't appeared). Returns what happened.
func debug_creature_step(c: String) -> String:
	var key := str(creatures.row(c).get("job", ""))
	if not jobs.known.has(key):
		jobs.add(key, "given")
		return "Added " + key
	var f := creatures.current(c)
	if f == "":
		return ContentDB.lab("lab_no_step")
	var i := jobs.next_step(key)
	var stp: Dictionary = jobs.def(key)["steps"][i]
	var want := int(stp.get("n", 1))
	if f == "trail":
		creatures.trail_laid = creatures.trail_spots().size()
		want = creatures.trail_laid
	if f == "burrows_filled":
		for t: Vector2i in creatures.burrows:
			creatures.filled[t] = true
		want = maxi(1, creatures.burrows.size())
	if str(stp["kind"]) == "have":
		backpack.add(str(stp["item"]), 1)
	if f == "bell_hung":
		creatures.bell_hung = true
	if f == "badgers_terms" and creatures.terms == "":
		creatures.terms = "beans"
	facts.put(f, maxi(creatures.fact(f), want))
	jobs.mark_dirty()
	jobs.update(true)
	return "Done: " + f


# --- Site Jobs Rework (0.11.3) ------------------------------------------------------------

## A site opens by itself once all its work is done: there's no separate
## "declare it open" step any more.
func _auto_open_sites() -> void:
	if jobs == null:
		return
	for id: String in sites_found.keys():
		if sites_open.has(id) or not content.has("sites", id) or not site_ready(id):
			continue
		if open_site(id):
			message.emit(content.text("sj_site_opened", {"name": content.text(str(content.row("sites", id)["name"]))}))


## A supply crate in reach hands the ranger what a building's next repair
## step needs, when the pack alone falls short.
func _crate_to_pack_for(sid: String) -> void:
	var near := park.crates_near(outdoor_pos, tuning.num("site_jobs.crate_reach_tiles"))
	if near.is_empty() or structures.choose_step(sid, backpack) != "":
		return
	for st: Dictionary in structures.row(sid)["repair_steps"]:
		if structures.step_done(sid, str(st["id"])):
			continue
		var mats: Dictionary = structures.step_materials(sid, str(st["id"]))
		var ok := true
		for it: String in mats:
			var n := backpack.count(it)
			for inv: Inventory in near.values():
				n += inv.count(it)
			if n < int(mats[it]):
				ok = false
		if not ok:
			continue
		for it: String in mats:
			var short := int(mats[it]) - backpack.count(it)
			for inv: Inventory in near.values():
				if short <= 0:
					break
				var k := mini(short, inv.count(it))
				if k <= 0:
					continue
				var moved := k - backpack.add(it, k)
				inv.remove(it, moved)
				short -= moved
		return


## #172: the station always; every place in the area the ranger is in; and in
## each other area only the place nearest the station.
func _travel_short_list(opts: Array, places: Dictionary) -> Array:
	var here := regions.area_at(outdoor_pos)
	var home: Vector2 = places.get("ranger_station", door_front("ranger_station"))
	var best := {}   # area -> option
	var out := []
	for o: Dictionary in opts:
		var id := str(o["id"])
		var at: Vector2 = places[id]
		var area := regions.area_at(at)
		if id == "ranger_station" or area == here:
			out.append(o)
			continue
		if not best.has(area) or at.distance_to(home) < (places[str(best[area]["id"])] as Vector2).distance_to(home):
			best[area] = o
	for area: String in best:
		out.append(best[area])
	return out


## #173: picking up a lot of litter in a few days brings the Chief's note
## about the trail crew, once.
func _note_litter_picked() -> void:
	var day := clock.absolute_day()
	var log: Dictionary = facts.value("litter_days", {})
	log[str(day)] = int(log.get(str(day), 0)) + 1
	var days := tuning.integer("site_jobs.crew_nudge_days")
	var n := 0
	for k: String in log.keys():
		if int(k) <= day - days:
			log.erase(k)
		else:
			n += int(log[k])
	facts.put("litter_days", log)
	if bool(facts.value("crew_nudged", false)) or n < tuning.integer("site_jobs.crew_nudge_litter"):
		return
	for st: Dictionary in park.staff:
		if str(st["role"]) == "trail_crew":
			return
	facts.put("crew_nudged", true)
	note_read.emit(content.text("msg_crew_nudge"))


## The trail crew's repair (each morning): one ordinary repair at a site whose
## crate holds what it needs, a building's step or a piece to build. Returns
## the place's name, or "".
func crew_repair() -> String:
	for site: String in park.crates.keys():
		var crate: Inventory = park.crates[site]
		if crate.is_empty() or not content.has("sites", site):
			continue
		var row := content.row("sites", site)
		var name := content.text(str(row["name"]))
		var sid := str(row.get("structure", ""))
		if sid != "" and not structures.is_open(sid):
			for st: Dictionary in structures.row(sid)["repair_steps"]:
				var step := str(st["id"])
				if structures.step_done(sid, step) or int(structures.progress[sid][step]) > 0:
					continue
				var mats: Dictionary = structures.step_materials(sid, step)
				if crate.has_all(mats):
					crate.remove_all(mats)
					structures.debug_complete_step(sid, step)
					jobs.mark_dirty()
					return name
		for sp: Variant in row.get("repair_spots", []):
			var id := str(sp)
			var r := jobs.spot_row(id)
			if r.is_empty() or not jobs.spot_open(id) or str(r.get("action", "")) != "hammer":
				continue
			var needs: Dictionary = r.get("needs", {})
			if needs.is_empty() or not crate.has_all(needs):
				continue
			crate.remove_all(needs)
			jobs.spots_done[id] = true
			jobs.mark_dirty()
			jobs.spots_changed.emit()
			return name
	return ""


## How many of an item the ranger has anywhere: the pack, every building's
## chests, shelves and boxes, the supply crates and the vehicles' storage.
## (The railcar's plan counts the pieces got, wherever they're kept.)
func owned_anywhere(item: String) -> int:
	var n := backpack.count(item)
	var seen := {}
	for group: Dictionary in [structures.chests, structures.shelves, bench_boxes, park.crates]:
		for k: Variant in group:
			var inv: Inventory = group[k]
			if inv != null and not seen.has(inv):
				seen[inv] = true
				n += inv.count(item)
	for vk: String in ["cart", "canoe", "railcar"]:
		n += regions.storage_of(vk).count(item)
	return n
