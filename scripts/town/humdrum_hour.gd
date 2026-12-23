class_name HumdrumHour
extends RefCounted
## The Humdrum Hour (split from talking.gd, M2 four townsfolk t4): Wren's
## radio show, Fridays 19:00 to 20:00, on any radio, the camp radio included;
## call in from the tower to tell the whole town at once. A part of the Talk
## owner: session.talking.hour, saved in its block.


var _s: WeakRef
var g: GameSession:
	get:
		return _s.get_ref() as GameSession
var hour_heard: int = -1          # the week the ranger last heard the Hour
var hour_called: int = -1         # the week the ranger last called in
var said_missed_hour: int = -1    # the week Wren last mentioned a missed Hour
var rng := RandomNumberGenerator.new()


func _init(session: GameSession) -> void:
	_s = weakref(session)


func week() -> int:
	return g.clock.absolute_day() / Town.DAYS.size()


## Whether the Hour is on now: Fridays 19:00 to 20:00.
func hour_on() -> bool:
	return g.clock.weekday() == g.tuning.integer("slow.hour_weekday") and g.clock.minute >= g.tuning.integer("slow.hour_from") and g.clock.minute < g.tuning.integer("slow.hour_to")


## The show as heard: Wren's opening, the week's news, the ranger's deeds,
## the weather as Marge sees it, a call-in, a song, and Wren's sign-off.
func hour_lines() -> PackedStringArray:
	hour_heard = week()
	rng.seed = hash([g.seed_value, week(), "hour"])
	var out := PackedStringArray([g.content.text("hh_open")])
	var news := 0
	for n: Dictionary in g.talking.town_news.news:
		if g.clock.absolute_day() - int(n["day"]) > g.tuning.integer("slow.hour_news_days") or news >= g.tuning.integer("slow.hour_news_most"):
			continue
		var line := g.talking.town_news.hour_news(n)
		if line != "":
			out.append(line)
			news += 1
	if news == 0:
		out.append(g.content.text("hh_no_news"))
	var weather := g.weather.tomorrow[0] if not g.weather.tomorrow.is_empty() else "clear"
	out.append(g.content.text("hh_weather", {"line": g.content.text("hh_marge_" + weather) if g.content.has("text", "hh_marge_" + weather) else g.content.text("hh_marge_any")}))
	var calls := g.content.rows("humdrum_hour").filter(func(r: Dictionary) -> bool: return str(r["kind"]) == "call")
	if not calls.is_empty():
		out.append(str(calls[rng.randi() % calls.size()]["text"]))
	var odd := g.weird.odd_call(week()) if g.weird != null else ""
	if odd != "":
		out.append(odd)
	out.append(g.content.text("hh_song"))
	out.append(g.content.text("hh_signoff"))
	return out


## Calling in from the tower: the whole town hears the story at once.
func call_in(story: String) -> String:
	hour_called = week()
	g.talking.town_news.on_event("callin:" + story, {"story": story}, true)
	for p: String in g.town.met:
		g.ledger.note_said("told:%s:%s" % [story, p])
	return g.content.text("hh_called_in", {"story": g.content.text(str(g.content.row("stories", story)["name"])).to_lower()})


## Saturday: Wren mentions the best bits of a missed Hour.
func missed_hour_line(person: String) -> String:
	if not g.town.marked(person, "hour_host") or g.clock.weekday() != g.tuning.integer("slow.hour_weekday") + 1:
		return ""
	if hour_heard == week() or said_missed_hour == week():
		return ""
	said_missed_hour = week()
	return g.content.text("hh_wren_missed")


func to_dict() -> Dictionary:
	return {"hour_heard": hour_heard, "hour_called": hour_called, "said_missed_hour": said_missed_hour}


func from_dict(d: Dictionary) -> void:
	hour_heard = int(d["hour_heard"])
	hour_called = int(d["hour_called"])
	said_missed_hour = int(d["said_missed_hour"])


func new_game() -> void:
	hour_heard = -1
	hour_called = -1
	said_missed_hour = -1
