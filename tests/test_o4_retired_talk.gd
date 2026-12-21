extends RefCounted
## O4a piece a1 (docs/O4 One Conversation Pipeline Spec.md), D9: Town Talk
## is the only talk rule set, and retired talk code is deleted, not kept for
## tests. This is D9's check: it lists every retired function, field, table
## and tuning value, and finds none of them left in the game.

## [file, name]: a function, constant or field that must not be declared in
## that file any more, nor called on its owner anywhere.
const RETIRED := [
	# T1, the six-choice menu
	["scripts/town/talking.gd", "menu"],
	["scripts/town/talking.gd", "ask_options"],
	["scripts/town/talking.gd", "ASK_GROUPS"],
	# T3, Tell about
	["scripts/town/talking.gd", "tell_options"],
	["scripts/town/talking.gd", "tell"],
	["scripts/town/talking.gd", "right_about"],
	# T4, asking from the notebook's Topics page
	["scripts/game/game_session.gd", "topics_for_asking"],
	["scripts/town/town_visit.gd", "ask_from_notebook"],
	# T5, Spend time and invitations from talk
	["scripts/town/slow_time.gd", "ask_time"],
	["scripts/town/slow_time.gd", "later_line"],
	["scripts/town/slow_time.gd", "book_later"],
	["scripts/town/slow_time.gd", "busy"],
	["scripts/town/slow_time.gd", "invite_options"],
	["scripts/town/slow_time.gd", "trip_sites"],
	["scripts/town/slow_time.gd", "invite"],
	["scripts/town/slow_time.gd", "plan_here"],
	["scripts/town/slow_time.gd", "keep"],
	["scripts/town/town_visit.gd", "invite_days"],
	# T6, the moved-plan path that gets stuck
	["scripts/town/ledger.gd", "moving"],
	["scripts/town/ledger.gd", "answer_move"],
	# T10, the personal question at introductions
	["scripts/town/meeting.gd", "answers"],
	# T12, the old signs
	["scripts/town/talking.gd", "told_news_today"],
	["scripts/town/talking.gd", "news_day"],
	# T16, memory lines in talk
	["scripts/town/talking.gd", "memory_line"],
	["scripts/town/talking.gd", "memory_said"],
	# T22, three choices at most
	["scripts/town/convo.gd", "MAX_CHOICES"],
	["scripts/town/convo.gd", "_one_default"],
	# T24, the old queue order
	["scripts/town/ledger.gd", "LIST_ORDER"],
	# T2 (O4a a2): a favor's talk step is not an Ask about
	["scripts/town/talking.gd", "ask"],
	["scripts/town/talking.gd", "_answer"],
	["scripts/town/talking.gd", "_again_line"],
	["scripts/town/talking.gd", "said"],
	["scripts/town/weird.gd", "on_ask"],
	["scripts/town/weird.gd", "asked_twice"],
	["scripts/town/talking.gd", "odd_line"],
	["scripts/town/talking.gd", "odd_lines"],
	["scripts/town/talking.gd", "has_odd"],
]

## The owner's name in the session, for "<owner>.<name>" calls.
const OWNERS := {"scripts/town/talking.gd": "talking", "scripts/town/slow_time.gd": "slow", "scripts/town/ledger.gd": "ledger",
	"scripts/town/meeting.gd": "meet", "scripts/town/town_visit.gd": "visit", "scripts/town/convo.gd": "convo", "scripts/game/game_session.gd": "session",
	"scripts/town/weird.gd": "weird"}

## T16, T21: tables loaded at every start and never read.
const RETIRED_TABLES := ["ranger_memory", "overheard_chatter", "invite_first", "row_choices"]

## T3, T11, T5: tuning values nothing reads any more.
const RETIRED_TUNING := ["meet.come_reach_tiles", "meet.busy_seconds", "meet.busy_free_slots", "meet.arrival_quiet_seconds", "talk.story_points",
	"slow.invite_hearts", "slow.plan_early", "slow.plan_late", "talk.no_repeat_days",
	# T21, T23 (O4a a2): chatter, walking off, invitations and the gift icon
	"dialog.chatter_reach_tiles", "dialog.chatter_group_tiles", "dialog.chatter_repeat_minutes", "dialog.chatter_gap_seconds",
	"dialog.walk_off_tiles", "dialog.gift_reach_tiles", "dialog.invite_soon_minutes", "dialog.never_gift"]

## T22: the talk kinds the choice screen no longer offers.
const RETIRED_KINDS := ["ask", "tell", "invite", "invday", "askl", "spendlater", "invl", "invok", "move", "spendm", "intro_q"]


func _gd_files(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_gd_files(dir.path_join(d), out)


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func test_no_retired_talk_function_is_left(t: TestCase) -> void:
	var files: Array[String] = []
	_gd_files("res://scripts", files)
	_gd_files("res://tests", files)
	var left: Array[String] = []
	for r: Array in RETIRED:
		var owner_file := "res://" + str(r[0])
		var name := str(r[1])
		var decl := RegEx.create_from_string("(?m)^(static )?(func|const|var|signal) " + name + "\\b")
		if decl.search(_read(owner_file)) != null:
			left.append("%s declares %s" % [r[0], name])
		var call := RegEx.create_from_string("\\b" + str(OWNERS[r[0]]) + "\\." + name + "\\b")
		for f in files:
			if f.ends_with("test_o4_retired_talk.gd"):
				continue
			if call.search(_read(f)) != null:
				left.append("%s uses %s.%s" % [f, OWNERS[r[0]], name])
	t.check(left.is_empty(), "no retired talk code left (D9): %s" % [left])


func test_no_retired_talk_table_or_tuning_is_left(t: TestCase) -> void:
	var left: Array[String] = []
	for tb: String in RETIRED_TABLES:
		if FileAccess.file_exists("res://data/content/%s.json" % tb):
			left.append("table " + tb)
	var tuning: Dictionary = JSON.parse_string(_read("res://data/tuning/tuning.json"))
	for k: String in RETIRED_TUNING:
		var sec: Dictionary = tuning.get(k.get_slice(".", 0), {})
		if sec.has(k.get_slice(".", 1)):
			left.append("tuning " + k)
	t.check(left.is_empty(), "no retired talk table or tuning value left: %s" % [left])


func test_the_choice_screen_offers_no_retired_talk_kind(t: TestCase) -> void:
	var kinds: Array = ChoiceScreen.TALK_KINDS
	var left := RETIRED_KINDS.filter(func(k: String) -> bool: return kinds.has(k))
	t.check(left.is_empty(), "retired talk kinds in the choice screen: %s" % [left])
