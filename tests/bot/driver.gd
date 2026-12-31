class_name BotDriver
extends RefCounted
## Player Bot Spec, Stage 2: the one place the bot touches the game. Every
## verb a player has (walk, X, C, pick an item bar slot, answer a box) goes
## through here to today's GameSession calls, so when the O2/O3 overhauls
## reshape GameSession only this file changes, not the suites.
##
## It also stands in for the screens: what a screen would do on the player's
## choice (close a note, answer the sleep question, name the park on the
## carving card, end a scene) is done here, and only here.
##
## Every call is counted by name. A name starting "debug_" is never allowed
## once the run has started: the test checks `calls`.

const DT := 1.0 / 60.0

var s: GameSession
var calls := {}            # session call name -> count
var started := false       # set when the run starts: setup is over
var debug_calls: Array[String] = []
var real_seconds := 0.0    # time spent at normal speed (what a player would spend)

## What the screens are showing, as the signals said.
var pending_choice := {}   # {kind, title, options}
var pending_list := {}     # {kind, title, options}
var storage := {}          # {title, inventory}
var notes: Array[String] = []
var said: Array[Dictionary] = []    # townsperson_spoke
var scene := ""
var night_due := false
var naming := false
var workbench := false
var cooking := false
var messages: Array[String] = []


func _init(session: GameSession) -> void:
	s = session
	s.choice_requested.connect(func(k: String, t: String, o: Array) -> void: pending_choice = {"kind": k, "title": t, "options": o})
	s.list_requested.connect(func(k: String, t: String, o: Array) -> void: pending_list = {"kind": k, "title": t, "options": o})
	s.storage_opened.connect(func(t: String, inv: Inventory) -> void: storage = {"title": t, "inventory": inv})
	s.note_read.connect(func(t: String) -> void: notes.append(t))
	s.townsperson_spoke.connect(func(t: Dictionary) -> void: said.append(t))
	s.scene_started.connect(func(id: String) -> void: scene = id)
	s.workbench_opened.connect(func() -> void: workbench = true)
	s.cooking_opened.connect(func() -> void: cooking = true)
	s.message.connect(func(t: String) -> void:
		messages.append(t)
		if messages.size() > 60:
			messages = messages.slice(-60))
	if s.first != null and s.first.has_signal("night_due"):
		s.first.night_due.connect(func() -> void: night_due = true)
		s.first.naming_requested.connect(func() -> void: naming = true)


func _count(name: String) -> void:
	calls[name] = int(calls.get(name, 0)) + 1
	if started and name.begins_with("debug_"):
		debug_calls.append(name)


# --- the player's hands --------------------------------------------------------

## One frame of holding a direction (Vector2.ZERO stands still).
func step(dir: Vector2, dt: float = DT) -> void:
	_count("move")
	real_seconds += dt
	s.move(dir, dt)
	_count("process")
	s.process(dt)


## X: interact with what's in reach.
func x() -> void:
	_count("interact")
	s.hands.interact()


## C: use the held item.
func c() -> void:
	_count("use_item")
	s.hands.use_item()


## A number key: hold an item bar slot.
func pick_slot(i: int) -> void:
	_count("selected_slot")
	s.selected_slot = i


## The backpack screen: drag a thing into the item bar, so a number key holds
## it. Returns the bar slot, or -1 if it isn't in the pack.
func to_bar(item: String) -> int:
	if s.backpack.item_at(s.backpack.peg_of(item)) == item:   # Q, and its number
		return s.backpack.peg_of(item)
	var bar := s.crafting.bar_slots()
	for i in bar:
		if s.backpack.item_at(i) == item:
			return i
	var at := -1
	for i in s.backpack.size():
		if s.backpack.item_at(i) == item:
			at = i
			break
	if at < 0:
		return -1
	# Swap it with the last bar slot (as a drag on the backpack screen does).
	_count("backpack.swap")
	var dest := bar - 1
	_swap(s.backpack, at, dest)
	return dest


func _swap(inv: Inventory, a: int, b: int) -> void:
	inv.swap(a, b)


## Eat something from the pack (the backpack screen's Eat).
func eat(item: String) -> bool:
	_count("eat")
	return s.hands.eat(item)


## Answer the yes/no box (sleep, and the like).
func confirm(yes: bool) -> void:
	_count("answer_confirm")
	s.answer_confirm(yes)


## Pick an option on the choice screen that's up.
func choose(option_id: String) -> void:
	var k := str(pending_choice.get("kind", ""))
	pending_choice = {}
	_count("answer_choice")
	s.answer_choice(k, option_id)


## Pick an option on a list screen (catalog, shop, staff).
func choose_list(option_id: String) -> String:
	var k := str(pending_list.get("kind", ""))
	_count("answer_list")
	var nxt := s.answer_list(k, option_id)
	if nxt == "" or nxt == "close":
		pending_list = {}
	return nxt


## A talk's row: pick a choice.
func talk(person: String, option_id: String) -> void:
	_count("answer_talk")
	s.talking.answer_talk(person, option_id)


func talk_row(person: String) -> Array:
	_count("convo.row")
	return s.convo.row(person)


## The talk box's line has been read (a click): the next beat comes.
func read_line() -> void:
	said.clear()
	_count("after_talk")
	s.talking.after_talk()


func bye() -> void:
	_count("cancel_talk")
	s.talking.cancel_talk()


## Close whatever box is up (Escape).
func close_all() -> void:
	pending_choice = {}
	pending_list = {}
	storage = {}
	notes.clear()
	said.clear()
	workbench = false
	cooking = false


## The storage box: move all of one thing from the pack into it, or out.
func store(item: String, n: int = -1) -> int:
	var inv: Inventory = storage.get("inventory")
	if inv == null:
		return 0
	_count("storage.put")
	var have := s.backpack.count(item)
	var k := have if n < 0 else mini(n, have)
	var put := k - inv.add(item, k)
	s.backpack.remove(item, put)
	return put


func take(item: String, n: int = -1) -> int:
	var inv: Inventory = storage.get("inventory")
	if inv == null:
		return 0
	_count("storage.take")
	var have := inv.count(item)
	var k := have if n < 0 else mini(n, have)
	var got := k - s.backpack.add(item, k)
	inv.remove(item, got)
	return got


## The Make sheet (K): make something. Anywhere, as the sheet allows.
func craft(recipe: String) -> bool:
	_count("craft")
	return s.crafting.craft(recipe)


## The map: walk the trail to a place in one go.
func travel(id: String) -> bool:
	_count("travel_to")
	return s.travel.travel_to(id)


## The carving card: the park's name.
func carve(name: String) -> String:
	naming = false
	_count("first.carve")
	return s.first.carve(name)


## The night-one scene ends when the player has watched it.
func watch_night() -> void:
	if night_due:
		night_due = false
		_count("first.after_night")
		s.first.after_night()


## A heart event or vignette plays to its end.
func watch_scene() -> void:
	scene = ""


## Quit to the title (saves), and Continue.
func quit_and_continue() -> GameSession:
	_count("quit_save")
	s.save_game()
	var again := GameSession.new()
	again.save_path = s.save_path
	_count("load_game")
	again.load_game()
	return again
