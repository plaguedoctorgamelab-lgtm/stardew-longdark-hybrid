class_name MessageFeed
extends RefCounted
## 0.10.28 (tracker #138, #142): one way for lines to reach the screen, used
## by the message plate at the bottom and by the job toasts at the top left.
##   In order: a new line never cuts in front of one already waiting.
##   Prompt: up to a few lines are up at once; while others wait, a line
##     that has had its moment (min_seconds) makes room.
##   Never late and lost: a line still waiting when the ranger has gone
##     somewhere else, or long after it was said in game time, is let go
##     rather than shown in the wrong place. Too many waiting: the oldest
##     goes. Every line and what became of it is kept in history (the F9
##     report carries it).
##   Held: while a talk is up nothing counts down and nothing new comes up;
##     it all carries on, in order, once the talk closes.

var most_shown := 3            # lines up at once
var min_seconds := 2.5         # up at least this long before a waiting line may push it off
var most_waiting := 6
var stale_minutes := 20        # game minutes a line may wait before it is let go
var drop_on_move := true       # let a waiting line go once the ranger has moved on
var leave_seconds := 0.35      # how long a line pushed off takes to fade
var name := ""                 # "msg" or "toast", for the history
## The plate steps aside under a talk: a line already up this long when the
## talk starts counts as read and goes; a newer one comes back after.
## Below zero: lines stay (the toasts, which stay in view).
var read_seconds := -1.0
var _was_held := false

var shown: Array = []          # [{id, text, data, place, minute, left, up}]
var waiting: Array = []
## Shared with the session (GameSession.message_log): the last lines, each
## {t, where, text, feed, outcome}.
var history: Array = []
const HISTORY_MOST := 60
var _next_id := 0


## A line said now, at place, at the game's minute; life is how long it
## stays up when nothing is waiting behind it.
func push(text: String, place: String, minute: int, life: float, data: Dictionary = {}) -> void:
	if text.is_empty():
		return
	for e: Dictionary in shown:
		if e["text"] == text:
			# Said again while up: it stays up longer, nothing new.
			e["left"] = maxf(float(e["left"]), life)
			return
	for e: Dictionary in waiting:
		if e["text"] == text:
			return
	_next_id += 1
	waiting.append({"id": _next_id, "text": text, "data": data, "place": place, "minute": minute, "life": life, "left": life, "up": 0.0})
	while waiting.size() > most_waiting:
		_note(waiting.pop_front(), ContentDB.lab("lab_dropped_too_many"))


## Each frame. held: a talk is up (nothing counts down, nothing new shows).
## Returns true when what is shown changed.
func update(delta: float, held: bool, place: String, minute: int) -> bool:
	var changed := false
	if held:
		if not _was_held and read_seconds >= 0.0:
			for e: Dictionary in shown.duplicate():
				if float(e["up"]) >= read_seconds:
					shown.erase(e)
					changed = true
		_was_held = true
		return changed
	_was_held = false
	# Let waiting lines go that belong somewhere else or to long ago.
	for e: Dictionary in waiting.duplicate():
		if drop_on_move and str(e["place"]) != place:
			waiting.erase(e)
			_note(e, ContentDB.lab("lab_dropped_moved_on"))
		elif minute - int(e["minute"]) > stale_minutes:
			waiting.erase(e)
			_note(e, ContentDB.lab("lab_dropped_too_late"))
	for e: Dictionary in shown:
		e["left"] = float(e["left"]) - delta
		e["up"] = float(e["up"]) + delta
	# Lines up long enough make room for those waiting, oldest first.
	if not waiting.is_empty() and _room() < waiting.size():
		var need := waiting.size() - _room()
		for e: Dictionary in shown:
			if need <= 0:
				break
			if float(e["up"]) >= min_seconds and float(e["left"]) > leave_seconds and not bool(e.get("leaving", false)):
				e["left"] = leave_seconds
				e["leaving"] = true
				need -= 1
	for e: Dictionary in shown.duplicate():
		if float(e["left"]) <= 0.0:
			shown.erase(e)
			changed = true
	while not waiting.is_empty() and shown.size() < most_shown:
		var e: Dictionary = waiting.pop_front()
		e["up"] = 0.0
		e["left"] = float(e["life"])
		shown.append(e)
		_note(e, "shown")
		changed = true
	return changed


## Room on screen not already promised to a line on its way out.
func _room() -> int:
	var r := most_shown - shown.size()
	for e: Dictionary in shown:
		if bool(e.get("leaving", false)):
			r += 1
	return r


func clear() -> void:
	shown.clear()
	waiting.clear()


func _note(e: Dictionary, outcome: String) -> void:
	history.append({"t": int(e["minute"]), "where": str(e["place"]), "text": str(e["text"]), "feed": name, "outcome": outcome})
	while history.size() > HISTORY_MOST:
		history.pop_front()
