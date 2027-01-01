class_name UpNext
extends RefCounted
## What comes up by itself when play is free: a magical first's scene, then a
## journal page, then the finishing cards, then the map with what they changed,
## then a first-days lesson card.
## Each waits for the one before it to close. Split from main.gd in M2 piece 2;
## main.gd says when play is free, the owners say what is due.

var session: GameSession
var scene: FirstSceneScreen
var journal: JournalScreen
var card: JobCardScreen
var map: MapScreen
var _map_changes: Array = []     # changes from finished jobs, for the map's flourish
var _map_lines: PackedStringArray = []


func setup(s: GameSession, first_scene: FirstSceneScreen, journal_screen: JournalScreen, job_card: JobCardScreen, map_screen: MapScreen) -> void:
	session = s
	scene = first_scene
	journal = journal_screen
	card = job_card
	map = map_screen
	card.finished.connect(_on_card_closed)


func clear() -> void:
	_map_changes = []
	_map_lines = PackedStringArray()


## Play is free: the next thing waiting, if any, comes up.
func show_next() -> void:
	var first := session.first.take_scene()
	if not first.is_empty():
		scene.open_scene(first)
		return
	# Phase 7: the weekly page, on a week's first morning. Phase 7c: a new
	# season's page first, and the ranger's year after the review.
	var page := session.people.page_due()
	if page != "":
		if page == "weekly":
			journal.open_weekly()
		else:
			journal.open_page(page)
		return
	# Several cards show one after another, then one map.
	var c := session.jobs.take_card_to_show()
	if not c.is_empty():
		card.open(c)
	elif not _map_changes.is_empty():
		map.open_flourish(_map_changes, " ".join(_map_lines))
		clear()
	else:
		var lesson := session.first.take_lesson()
		if lesson != "":
			session.show_note(lesson)


## A finishing card closed: its map changes wait for the flourish.
func _on_card_closed(c: Dictionary) -> void:
	if str(c.get("kind", "")) != "done" or not Settings.flag("show_unlocks_on_map"):
		return
	for ch: Dictionary in c.get("map", []):
		_map_changes.append(ch)
		var line := session.content.text({"rumor": "jt_map_rumors", "sight": "jt_map_sights", "reveal": "jt_map_reveal", "travel": "jt_map_travel"}[str(ch["kind"])])
		if not _map_lines.has(line):
			_map_lines.append(line)
