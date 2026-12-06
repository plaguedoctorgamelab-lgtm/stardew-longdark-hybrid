# Strange Ranger: Town Engine Spec

Dec 5, 2026 · @Mark

The town engine gives every fact about Humdrum one owner, so where people are, what they say and what's open can never disagree. It rebuilds the machinery under the Talking and Favors Spec and Phase 4's routines, and is built before any more town content or polish.

## Goal and scope

Talking to people and setting things up must stop being hit or miss. Today the same fact lives in several places, and the copies drift apart.

Two play-test failures show the problem:

- **The date.** Supper at Casa Luna was booked, but the restaurant was closed, and the date finished work and went home. The restaurant's hours, the date's routine and the invitation each had their own idea of the evening.
- **The mayor.** A delivery favor's map marker put Mayor Pruitt in the Percolator, but the Percolator was closed. The map read his routine; the shop read its own hours; nothing compared them.

The same cause gives wrong words: a person mentions something they can't know yet, a line meant for one favor answers another, news a month old is still "news", and someone with a speech bubble talks about the weather first.

**The scene that proves it:** on a rainy Thursday the ranger invites Wren to supper at Casa Luna. Wren says "Saturday? I close early." On Saturday morning a storm is forecast; at noon Rosa sends word the kitchen is shut, and Wren comes to the station porch with a heart over her head: "Storm's closed Rosa's. Monday instead?" On Monday the restaurant is open, Rosa is in the kitchen, Wren is at the table, and the map, the calendar and the Who's Who all said so all day.

**Done when:** you play two game weeks, including two days off and a storm. Every person is where the map, the favor note and the Who's Who say. Every shop is open exactly when its keeper is in it. Every plan happens or is rescheduled to your face. No line mentions something the speaker can't know, and every sign is kept by the first line.

**In this spec:**

- The town ledger: one owner for every fact, and what each person knows.
- One answer to "where is this person now", which drives bodies, the map, notes, the Who's Who and shop hours.
- Plans that hold their place and person, and never fail silently.
- Lines chosen by rules against what the speaker knows, the sign promise, and one thing per conversation.
- Triple checks: when content loads, while you play, and in a two-week simulation; plus a flag key for you.

**Not in this spec:** new townsfolk, new lines, new favors or new places. The Talking and Favors Spec's design stands; this spec changes how it is built. Where they disagree about machinery, this spec wins. A real database is not needed: the content stays in the plain text tables confirmed on 14 November 2026, and the ledger lives in memory behind one module, so SQLite can replace the storage later without changing anything else.

## Design rules

Every system and line is checked against these. They join the Talking and Favors Spec's design rules.

- **One owner for every fact.** Each fact is kept in exactly one place. Every system asks that owner and keeps no copy of its own.
- **Worked out, not remembered.** Where someone is, whether a shop is open, and whether a plan can happen are worked out from the clock and the ledger whenever asked, never stored and left to drift.
- **People only say what they know.** A line can mention something only if that person saw it, heard it, or was told it.
- **A sign is a promise.** The first line of a conversation delivers what the sign showed.
- **Nothing fails silently.** If something can't happen, a person tells the ranger in their own voice and offers another way.
- **A missing remark beats a wrong one.** When in doubt, people fall back to safe small talk, and the engine reports the doubt to the lab.
- **Checked three times.** When content loads, while the game runs, and in simulation. A mistake should be impossible, not merely caught in play testing.
- **Not confusing.** Short conversations, one thing at a time, and the map always tells the truth.

## The town ledger

The ledger is one module that owns every changing fact about the town. Favors, talk, the map, the grapevine, plans and the save file all go through it.

### What it owns

| Fact | Examples |
| --- | --- |
| World events | The tower radio was fixed on day 12 at 14:20; Kettle Pond opened |
| Favor progress | Wren's Rumor Run is at step 2; Teo's keys are in the pack, tagged for Teo |
| Plans | Supper with Wren at Casa Luna, Monday 18:00 |
| Waits | Teo was waved to at 10:40 and is waiting until 11:00 |
| What each person knows | See below |
| Talk history | Lines said and when, for no-repeat rules; news already delivered |
| Relationships | Hearts, first name or "Ranger", introduction answers |

The clock, weather, season and the day off are read from their existing owners. The ledger never copies them.

### What each person knows

Each person keeps a list of facts they know, each with how and when they learned it.

- **Saw it:** they were present when it happened.
- **Heard it:** the grapevine reached them, with who told them. A garbled version, such as Bev's, is stored as her version of the fact, and only her lines use it.
- **Told it:** the ranger told them, through Tell about, an introduction or Spend time. What's told in Spend time is marked private and never spreads.

The grapevine is the only thing that adds "heard it" facts. It moves a public event from person to person over the spread time the Talking and Favors Spec sets (one to two days, or at once through a Humdrum Hour call-in).

### How news ages

Every known fact has an age, and lines follow it.

| Age | What the person does |
| --- | --- |
| Fresh, about 7 days from learning it | Brings it up unprompted, in chat and by coming over |
| Known, after that | Never raises it, but answers if asked about it, and it can still colour lines ("Since the pond opened, I've had more customers") |
| Big moments | Stay fresh about a season: a site opening, a mystery solved, a festival |

The lengths are tuning values.

## Where people are

There is one answer to "where is this person right now, and until when?" It is worked out from the clock and the ledger whenever something asks.

### The answer, in a fixed order

The first rule that applies wins:

1. **A plan:** a festival, an invitation, a Spend time in progress, a park trip.
2. **A wait:** they've been waved to, or came over to the ranger, and are waiting the tuned time.
3. **The weather:** a weather mood's routine change, such as everyone in the Percolator in rain.
4. **Their day:** their routine for this weekday and season.
5. **The fallback:** home, or their set outdoor spot, if every rule above gives a place they can't be.

The answer is a place, a spot in it, an activity and an end time: "Teo, Casa Luna's kitchen, cooking, until 22:00."

### Everything reads the one answer

- Where the person's body is drawn, and where they walk to.
- The favor note and map marker: "Mayor Pruitt, at home until 9:00, then the bandstand."
- The Who's Who.
- Any line that says where someone is ("Gus? He's in the workshop till noon").
- Whether a shop is open.

### Shops open from their keepers

A shop or service is open when its keeper's answer puts them at work there. The Percolator is open because Wren is behind the counter, and closed because she isn't. Shops have no separate hours table to drift from the routines. The post office and Dot work the same way; the parcel cubby still works outside hours, as the Talking and Favors Spec sets.

### Places people can't be

- Nobody is placed inside a closed building unless they live or work there.
- Nobody is placed in the park unless a plan takes them (a park trip), or in a place their rules forbid (Pip is never past the forest edge or out after dusk).
- If any rule gives a forbidden place, that is an error: the person uses the fallback, and the engine reports it to the lab.

### Walking

- **Off-screen people don't walk.** They are simply where the answer says. Nothing is simulated step by step, so nothing can drift, and loading a save or sleeping puts everyone right at once.
- **On-screen people walk** a hand-placed path network for the town and each interior: sidewalks, crossings, doorways and standing spots, with doors joining maps. It is a small point graph, not a baked navigation mesh, so paths are predictable and never hug walls. Godot's tile-based navigation, which leaves no gap between path and wall, is not used for townsfolk.
- **People enter and leave through doors.** Nobody appears or vanishes in view.
- **Late or stuck.** If someone falls behind their answer, or hasn't covered the expected distance for a few seconds, they try once more along the network. If that fails, they are moved to where they should be the moment the camera isn't on them, and the engine reports it to the lab.
- **Arriving** counts within half a tile of the spot, so nobody shuffles back and forth at a point.

The rules in this section are the lab's call to tune; play tests set the numbers.

## Plans

A plan is anything set for a time and place: an invitation the ranger makes or receives, a Spend time someone names for later ("Come by after close"), a park trip, a festival.

### Booking only what works

- The invite menu offers only times when the place can be open and the person can be free, worked out from the same answer as everything else.
- When the ranger's choice doesn't fit, the person suggests one that does, in their voice: "Thursday? I close early."

### A plan holds what it needs

- A booked plan is rule 1 in the person's answer, so it beats their routine for that slot.
- It also holds its place open: if supper is at Casa Luna at 18:00, Rosa's answer keeps her in the kitchen, so the restaurant is open.
- The plan goes on the calendar, with the small reminder that morning, as the Talking and Favors Spec sets.

### Never failing silently

- Each plan is checked again on the morning of the day and an hour before it starts.
- If it can no longer happen (a storm closes the shops, a festival moves, a heart event takes the person), the person comes to find the ranger with the heart sign, or leaves a note at the station if the ranger is in the park.
- They explain in their own voice and offer a new time: "Storm's shut the kitchen. Saturday instead?" The ranger can accept or let it go.
- No friendship is lost, and the moved plan replaces the old one on the calendar.
- If the ranger misses a plan, the person understands, as the Talking and Favors Spec sets.

## Choosing what to say

Every line is picked the same way, on the street, at a counter or in a doorway: by rules checked against the ledger. This is the method Valve built for Left 4 Dead and Firewatch and Hades borrowed: each line lists what must be true, and the best match plays.

### How a line is picked

1. **Gather candidates** for this person and this kind of moment: chat, an Ask about answer, a favor step, a reaction to a story, a come-over.
2. **Drop any line whose conditions fail.** Conditions can test only the ledger, the clock, the weather, the season, the day off and the person's own answer. A line that refers to a fact needs that person to know it.
3. **Prefer the most specific.** A line needing more true conditions beats a general one. Lines can also carry a priority, for moments that must win.
4. **Skip repeats,** under the no-repeat rules the Talking and Favors Spec sets.
5. **Fall back** to safe small talk about the weather, their work or the season if nothing is left. The fallback is never empty: every person has fallbacks for every weather, season and time of day.

### Lines that fit the moment

A line that mentions time of day, weather, season, the day off, a place or a person must carry a matching condition. "Lovely morning!" can't play at dusk or in a storm. The content checker rejects any line that mentions these without the check.

### Favor lines stay with their favor

Every favor line carries its favor and its step. It can play only for that favor at that step, so one favor's line can never answer another. Favor talk steps still run through Ask about, as the Talking and Favors Spec sets.

### The sign promise

- **The sign says what comes first.** A speech bubble's first line is the news, a basket's is the favor ask, a heart's is the thank-you or gift, a question mark's is the odd thing. No small talk comes before it.
- **Broken promises are removed first.** If the news goes stale or the ranger has heard it elsewhere, the sign comes down before the ranger arrives, never after.
- The sign shown is always the top item in the person's queue, below.

### One thing per conversation

- Each person keeps a short queue of things to tell the ranger, in this order: a plan change, a thank-you or gift, a favor ask, news, something odd.
- A conversation delivers the top item only. Then the ranger chooses "Anything else?" for the next, or "See you later."
- Each item takes at most three beats unless the ranger chooses to hear more.
- Small news that waits past its fresh week leaves the queue quietly. Nothing piles up and comes out at once.
- Nothing is told twice: once delivered, an item is marked in the talk history.

## Triple checks and the flag key

The engine is checked at three separate points, each catching what the others miss. Mark's flag key is a fourth, for anything that slips through.

| Check | When | What it does when something's wrong |
| --- | --- | --- |
| 1. Content checker | Every time the content tables load, and before every build | Stops the build with a list of errors |
| 2. Live guard | Before anything is shown in play | Falls back safely and reports to the lab |
| 3. Town simulation | In the lab's test run, before every status email | Fails the test with the day, time and person |
| 4. Flag key | When Mark hears or sees something off | Saves the moment for the lab to replay |

### 1. The content checker

- Every place, spot, door and person named in a routine, line, favor or plan exists.
- Every routine stop is somewhere that person may be at that hour: never a closed building they don't live or work in, never somewhere their rules forbid.
- Every shop has a keeper whose routine opens it during the hours the town expects.
- Every fact a line tests is a real fact id.
- Every line that mentions time, weather, season, day off, a place or a person carries a matching condition.
- Every favor line names a real favor and step; every favor's person can be reached during the hours it allows.
- Every person has a fallback line for every weather, season and time of day.
- No spoiler row appears where it could reach a sample sheet or status email.

### 2. The live guard

Before the game shows a map marker, a favor note, a Who's Who entry, a sign or a line, it checks it agrees with the one answer and the ledger.

- A disagreement never reaches the screen: the map shows the true answer, the line becomes a fallback, the sign comes down.
- Each disagreement is written to a guard report with the full state, sent with the next status email. Mark never needs to notice.

### 3. The town simulation

A headless run of two game weeks, repeated across every season and every kind of weather, with a few days off and a storm in each. Every ten game minutes, for every person:

- Body, map marker, favor note and Who's Who agree.
- A shop is open exactly when its keeper is in it.
- Nobody is inside a closed building they don't belong in, or anywhere forbidden.
- Every open favor can be delivered.

Across the run: every possible invitation for every person, at every allowed time and in every weather, either happens or is rescheduled to the ranger. Every sign is kept by the first line. No news is told twice. No line mentions something its speaker doesn't know.

### 4. The flag key

In play builds only.

- **One key flags the last line,** or the last thing that looked wrong on the map. It saves the line's id, who said it, time, weather, place, the facts that person knew, why this line beat the others, and the full ledger. Mark can add a few words or skip it.
- **The lab gets every flag** in a report, replays the moment from the saved state, and lists the fixes in the next status email.
- **A "Why?" view** in the debug panel shows the same details live. It is off by default, and anything behind "show spoilers" stays hidden.
- The 30-line sample sheet in each status email stays as it is, for how lines sound; flags are for lines that are wrong.

## Data and tuning

Everything stays content data in the plain text tables, and every number is in the tuning file, as usual.

### Content tables

| Table | Holds |
| --- | --- |
| places (new) | Every place and spot people can stand: id, map, kind (home, shop, outdoor), keeper or residents |
| path\_network (new) | Points and links for the town and each interior, with doors joining maps |
| routines (reworked) | Per person: stops by weekday and season, each a place, spot, activity and start time; fallback place |
| weather\_moods (reworked) | Routine changes as overrides on top of routines, never edits to them |
| facts (new) | Every fact id a line or favor can test, its kind, and whether it is public, private or a big moment |
| knowledge (save data) | Per person: fact, how learned, from whom, when, and their own version if garbled |
| plans (save data) | Who, where, when, what it holds open, and its state |
| talk\_queue (save data) | Per person: items to tell, their kind and the fact behind each |
| lines (all line tables) | Each line gains its conditions, the facts it needs, a priority if any, and its favor and step if a favor line |
| fallback\_lines (new) | Safe small talk per person, by weather, season and time of day |

The shops' separate opening-hours data is removed; hours come from keepers' routines.

### Tuning values

| Value | Start | Notes |
| --- | --- | --- |
| News fresh | 7 days | From the day the person learns it |
| Big moment fresh | 1 season | Site openings, mysteries solved, festivals |
| Plan re-check | Morning of, and 1 hour before |  |
| Items per conversation | 1, then "Anything else?" |  |
| Beats per item | 3 | More only if the ranger chooses |
| Stuck check | No progress for 3 seconds | Then one retry, then moved out of view |
| Arrival distance | Half a tile |  |
| Simulation run | 14 game days per season and weather | Checked every 10 game minutes |

Wave reach, wait times, grapevine spread and everything else stay as the Talking and Favors Spec sets.

## Build order

Four stages. Each is playable on its own and ends with a short designer play test. The checks are built first, so every later stage is held to them from day one.

1. **Checks first.** The content checker, the town simulation harness, the live guard's report and the flag key, run against the game as it is today. The first status email lists everything they find.
   - Gate: the lab can show Mark the list of today's mix-ups, including the date and the mayor.
2. **Where people are.** Places, the one answer and its order, shops opening from keepers, forbidden places, the path network, doors, late and stuck handling. Map, notes and Who's Who read the one answer. Plans that hold their place and person, re-checks and rescheduling.
   - Gate: two game weeks with no one in the wrong place, and an invitation that is moved to Mark's face by a storm.
3. **What people say.** The ledger's knowledge and ageing, the grapevine adding "heard it" facts, lines picked by rules, fallbacks, favor lines tied to their step, the sign promise and the one-thing queue.
   - Gate: talking to people is never confusing; no line mentions something the speaker can't know.
4. **Save repair.** Existing saves are converted on load: knowledge is rebuilt from past events (everyone is treated as having heard public events), plans are re-checked, and anyone in a wrong place is moved to their answer. Mark's current game is converted this way.
   - Gate: Mark's saves load and play cleanly.

Each status email includes the guard report, any flags and their fixes, and the 30-line sample sheet, with no spoilers.

## Art

None needed. The flag key and "Why?" view are plain debug screens; signs, notes and the Who's Who already have art requested in the Talking and Favors Spec.

## Automated tests

| Area | Must be true |
| --- | --- |
| Content checker | Every rule in the checker runs on every build; a planted error of each kind stops the build |
| One answer | Body, map marker, favor note, Who's Who and "where is" lines agree for every person every 10 game minutes |
| Shops | Open exactly when the keeper is in them; no separate hours exist |
| Forbidden places | Nobody in a closed building they don't belong in; Pip never past the forest edge or out after dusk |
| Plans | Every invitation for every person, time and weather happens or is rescheduled; a plan holds its place open and its person free |
| Walking | Nobody appears or vanishes in view; a person blocked on purpose retries, then is moved out of view; nobody shuffles at a point |
| Knowledge | Nobody mentions a fact before learning it; private facts never spread; garbled versions stay with their teller |
| Ageing | Fresh news is raised unprompted only within its fresh time; known facts still answer Ask about |
| Fitting the moment | No line about time, weather, season or the day off plays when it doesn't fit |
| Favor lines | No favor line plays outside its favor and step |
| Sign promise | The first line always matches the sign; a stale sign comes down before the ranger arrives |
| One thing | One item per conversation unless "Anything else?" is chosen; no item over 3 beats unless chosen; nothing told twice |
| Fallbacks | Every person has a fallback for every weather, season and time of day |
| Live guard | A planted disagreement never reaches the screen and appears in the report |
| Flag key | A flag replays to the same line from its saved state |
| Saves | Mark's existing saves convert, load, and pass the simulation's checks |
| Secrecy | No report, flag view or sample sheet shows a spoiler row unless "show spoilers" is ticked |

## Play checklist

- Was anyone ever somewhere other than where the map or a note said? Where?
- Was a shop ever closed when someone was meant to be in it, or open with nobody there?
- Did a plan ever fail without someone telling you?
- Did anyone get stuck, walk through a wall, or pop into place?
- Did anyone mention something they couldn't have known yet?
- Did anyone still treat old news as new?
- When someone had a sign over their head, did they get straight to it?
- Did a conversation ever feel like too much at once?
- Did talking to people and setting things up feel clear, every time?
- How many times did you use the flag key, and for what?
