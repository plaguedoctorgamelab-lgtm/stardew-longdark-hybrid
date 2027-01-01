# Strange Ranger: Town Talk Spec

Dec 8, 2026 · @Mark

Talking to townsfolk runs on one set of rules, written here and nowhere else. This spec builds forward from Simple Talk (0.10.38) and replaces how talk plays in the Talking and Favors, Town Engine and Dialog Rework specs, the lab's Townsfolk Talk Spec, and the patches from 0.10.27 to 0.10.38.

## Goal and scope

Talking to someone must be simple, predictable and impossible to break. Eleven builds of fixes in four days (0.10.27 to 0.10.38) each added a rule on top, and none retired the rules beneath. Play testing found the results: a sign that promised one thing and delivered another (#146, #147), a cat mentioned on the street, the postmistress met in the grocery (#148, #149), and a favor that could not be finished (#150).

**The scene that proves it.** A rainy morning. A "!" shows over Bev across Main Street. The ranger presses F, and Bev waves back from under the awning and waits. Pressing X, the first thing she says is her favor: three handsome stones for her window. The ranger takes it and picks Bye. At the post office, Dot introduces herself at her own counter and hands over the cubby key. That night the ranger keeps an appointment on the creek footbridge, and Teo plays his song for someone for the first time.

**Done when** you play two game weeks, including a day off and a storm, and:

- every "!" is kept by the first line;
- you never chase anyone;
- every one of the 47 favors can be finished;
- nothing is ever given by accident;
- nobody is met at the wrong counter;
- a new player understands talking from the one tip and the How to talk page.

**In this spec:** the one talk path, each person's list, the one sign, the row, giving, the wave, first meetings, company favors and closing time, the grocery clerk, the station invite, what speaks, friendship, teaching, and how talk changes from now on.

**Not in this spec:**

- **Park visitor talk.** It stays exactly as it is, kept apart in code.
- **Systems outside talk.** The town board, the Gazette, the Humdrum Hour, heart events, festivals, the ledger and where people are stay as their own specs set them.
- **New townsfolk, lines or favors.**
- **Features left off for now**, listed under What speaks. Each can come back later as its own small step, once this plays well.

## Which document wins

This spec is the only document about how talking to townsfolk works. Where any other tab or lab document says something about how talk plays, this spec wins. The content those specs made is kept: lines, favors, topics, voice sheets and grapevine data are not thrown away.

| Earlier spec or patch | Retired for how talk plays | Still stands |
| --- | --- | --- |
| Talking and Favors Spec | The six-choice menu, the four signs, people walking over, Spend time and invitations from talk, Ask about and Tell about, the personal question at introductions | One favor per person, Take it or Leave it, nothing taken for nothing, "no favor can become impossible", hearts drawn the same everywhere, Dot and the post office, the mayor's welcome and the Who's Who, park trips as company-favor scenes |
| Town Engine Spec | One thing per conversation then "Anything else?", the queue's old order (plan change, thanks, favor ask, news, odd), people coming to find you with a sign about a plan | The ledger as the one owner of facts, its per-person queue (reworked here as each person's list), the one answer for where people are, shops opening from their keepers, plans holding their place, how lines are picked, people only say what they know, lines carrying conditions, the four checks |
| Dialog Rework Spec | Three choices at most, the Ask about slot and the situational slot, gifts by holding an item, the gift icon, "Ranger!" calls, passing hellos, overheard chatter | They speak first, something is always highlighted, answers return to the row, one real chat a day, "again" lines, the talk box with portrait and hearts |
| Townsfolk Talk Spec (lab, 0.10.36) | All of it. The lab writes no talk spec of its own | Its ideas kept here: X only talks, one "!" sign, the favor card, "You'll usually find me at…" |
| Simple Talk (0.10.38) and the talk.simple switch | The switch itself, and every rule it switched off | Its order for the day's one thing, and its row, extended here |
| Patches 0.10.29 to 0.10.35 | Everything: the "..." sign, "everything comes out at once", the old sign tips | Favor reminders, and nobody gossiping to a person about themselves |

The Working Rules still decide what the lab may do alone. This spec adds one rule to them, set out under How talk changes from now on.

## Design rules

Every system and line in town talk is checked against these. They join the Game Bible's standing rules.

- **Simple first.** Anything left off comes back later as its own small step, once the base plays well.
- **Nothing speaks unless this spec lists it.** Every source of talk is on the What speaks list, with where it goes.
- **One list drives the sign and the first line.** They can never disagree.
- **One sign, one meaning.** "!" means they want to ask you a favor, and nothing else.
- **Never chase anyone.** Wave, and they wait.
- **No favor can become impossible.** Before anything is switched off, the lab checks what needs it.
- **Pressing on is always safe.** Something is always highlighted, picking it is never a mistake, and it is never a gift.
- **The row never grows past four.** Anything added later replaces something.
- **No switches.** Old behavior is deleted, not hidden behind a setting.
- **Kept from earlier specs:** one owner for every fact; people only say what they know; a line that mentions a time, weather, season, place or person carries a matching condition; nothing fails silently; no guilt, ever.

## Pressing X

Every talk with a townsperson goes through one path, on the street, in a shop, at a counter or in a doorway. Pressing C on a person does exactly what X does.

### How a talk runs

The first step that applies wins:

1. **At a shop counter,** the talk is with the keeper, if they're in. Then the steps below apply to them.
2. **Not met yet:** the first meeting (see First meetings).
3. **First talk with them today:** the top item on their list, then the row.
4. **Already talked today:** a short "again" line in their voice, then the row. Again lines carry conditions like any line, so one can fit arriving for a booked appointment ("You came!").

Choices return to the row. Bye, the cancel key or walking away ends the talk, and ending it loses nothing. The Moose & Beaver staff, Gord and park visitors have their own talk (see What speaks).

### Each person's list

Each person keeps one list of things to tell the ranger. The ledger owns it. Its order:

1. A favor ask
2. Thanks
3. A favor reminder, including "another favor waiting" and "the note came down"
4. Big news from the grapevine, while it is fresh
5. Ordinary chat, with its optional two-answer reply

- **One thing a day.** The first talk of the day delivers the top item only. The rest waits for another day, and nothing is lost.
- **Nothing told twice.** A delivered item is marked in the talk history.
- **"Not now" means not this week.** A favor ask answered "Not now" leaves their list for 7 days. Its note stays on the town board.
- **Friendship.** The day's first talk counts for friendship once; again lines give none.
- **News** follows the Town Engine's ageing. Small news never comes up in talk.

### The sign

- **One sign: "!".** It shows when a favor ask is at the top of their list, and only then.
- **It comes down once they've asked,** whether the ranger takes the favor or says "Not now".
- **Worked out, not stored.** The sign is read from the list whenever it is drawn, so it can never promise what the first line won't deliver.
- **No sign before 1 heart,** since favor asks start there.
- **One thing over a head at a time.** A wave balloon shows over the sign, and the sign returns when the balloon fades.
- Park visitors keep their own "?" sign.

## The row and giving

### The row

After their line, the row shows up to four choices, always in this order. A choice simply doesn't appear when it doesn't apply, so the hand learns where everything is.

1. **The favor step**, highlighted, when there is one: handing over a favor item ("Teo, I found your keys!"), the favor's own exchange for a "talk to" step, reporting back, or starting a booked scene. One at a time; handing over an item comes first.
2. **One place choice:** Shop at a counter, Research with Agnes, or Esme's reading.
3. **Give…**
4. **Bye**, highlighted when there's no favor step.

When someone asks a favor, the favor card fills the row instead, as Simple Talk shows it now. For a company favor, the card also names the time and place (see Favors).

The row never shows more than four choices. Anything added later must replace something already in it.

### Giving

Gifts go only through Give… in the row. Three guards stop anything being given by accident:

1. **Pressing on never gives.** Give… is never the highlighted choice. Inside the pack, the highlighted entry is "Never mind".
2. **You always see who it's for.** The pack opens with "Give Rosa…" at the top, and her portrait stays on screen.
3. **Favor items can't go to the wrong person.** They never appear under Give…. Their hand-over is the favor step, which shows only in their owner's row, so there is no way to hand them to anyone else.

- **Only giftable items are listed:** no tools, favor items or job items.
- **Gift limits** stay as Phase 4 sets: two a week per person, plus one on their birthday. Give… leaves a person's row once their limit is reached.
- **The bouquet** is given through Give… like any gift, accepted only at 8 hearts, as Phase 4 sets.
- **Holding an item and pressing X** does nothing special; it is an ordinary talk.
- **Giving doesn't use up** the day's one thing.

## The wave and first meetings

### The wave

The wave is how the ranger gets someone's attention, so nobody is ever chased around town.

- **Press F** within about half a screen. Whoever the ranger faces stops, turns and answers in a short balloon, in character ("Be right with you!").
- **They wait where they are** for about 20 game minutes, or until the ranger talks to them or walks out of wave reach. Then they carry on with their day.
- **Someone due at work** within the wait doesn't stop. They wave back, keep walking, and their balloon says where they're headed ("Opening up, come by!"). A shop never opens late because of a wave.
- **A plan beats a wait,** as the Town Engine sets, so a wave never makes anyone miss a plan.
- **A wave is a hello, not a talk.** It gives no friendship and doesn't use up the day's chat.
- **The wait lives only in the ledger.**
- **Park visitors** answer the same key exactly as they do today.

**Nobody walks over to the ranger.** Balloons are used only for wave answers and the "on my way" line.

### First meetings

Every first meeting is three short beats, then the row:

1. **Who they are:** what they do, and "You'll usually find me at…", read from where they usually are.
2. **The ranger's name:** their first name, highlighted, or "Ranger". Esme skips this beat, since she already knows it.
3. **Their welcome token,** if they have one, with the usual pick-up pop.

- **The first meeting is that day's talk** with them. No favor is asked at a first meeting.
- **At a keeper's own counter,** the first meeting plays there, then the row with Shop.
- **Cut short** by walking away or the cancel key, it still counts. Their Who's Who frame fills in, the token is kept, and the name defaults to "Ranger". A full pack never loses a token: the lab keeps the existing full-pack rule for tokens and tests it.
- **The ledger owns** whether they've met and what they call the ranger. Every other piece of introduction state goes.
- **The mayor's welcome at the gate** and the Who's Who stay as they are. First Days' Meet the Mayor job depends on them.
- **The personal question stays off** for now. Hester's first Pick starts from mysteries, her own favorite, then follows the books the ranger finishes.

## Favors

### Company favors book their own appointment

Seven favors need the ranger's company: Rosa's Sunday Supper, Teo's First Listener, Esme's Cards at Dusk, Hester's Delivery, Marge's Old Route, Pip's Ranger Test and Sol's Edge of It. They have four Spend time steps and three park-trip steps. The person asking the favor names when and where, so these favors no longer depend on Spend time or invitations.

- **Asking:** the favor card names a time and place ("Come by the footbridge after nine"). Taking the favor books it as a plan in the ledger.
- **Tracking:** it shows on the clipboard and the map like any other step.
- **Being there:** at that time and place, the favor step in the row starts the scene. That is the favor's own written moment, played with the existing vignette art.
- **Park trips:** the three park-trip steps meet at the gate, and the walk works as the Talking and Favors Spec sets it.
- **When the plan can't happen,** for example a storm, the person leaves a note. The clipboard updates, and a short line pops up in their voice: "Note from Teo: rain's in. Tomorrow, same time?" No sign is raised.
- **Missed:** no guilt. At the next talk they offer a new time, as their favor reminder. The favor can never become impossible.
- **Holding the place:** a booked appointment holds its place open, as the Town Engine sets, so Rosa's kitchen after the rush counts as open for the ranger.
- **Pip:** appointments only before dusk, and no further than the forest edge. The content checker enforces both.
- **Spend time and invitations from talk stay off.** Only these favors use the scenes.

### Closing time

When a keeper closes up with the ranger inside:

- **A favor step the ranger can do now** is done first, then the keeper sees them out: "Before I lock up: is that my parcel?" Shop leaves the row at closing; the favor step stays.
- **A step that can't be done yet** gets a closing line saying when and where to find them next: "Closing up, darling. I'm back behind the counter at ten." The line reads the same answer as the map and the favor note.
- **Favor steps belong to the person, not the place.** Apart from booked appointments, any step can be done wherever the ranger finds them, on the street included.
- **Doing a favor at the door doesn't reopen the shop.** Nothing can be bought after closing.

## The grocery, the post office and the station invite

### The original grocery clerk returns

The Corner Grocery gets back the clerk who ran it before Dot took it over. The More Food Spec already says the grocery keeps whoever ran it, and Mark wants her back as she was.

1. **Find her.** Search the build history for the grocery's clerk as she was before Dot took over: her name, sprite, portrait, routine and lines.
2. **Restore her as she was.** Her original art and words. No redrawing, and no new character in her place.
3. **Report back.** The next status email says what was found and shows her portrait. If any of her art is missing, the lab stops and asks Mark, rather than drawing a replacement.

- **She is not a townsperson:** no hearts, favors, introduction or Who's Who frame. Talking to her gives her own lines and the row with Shop and Bye.
- **She gets a routine** for the grocery's hours, so the Town Engine opens the grocery from her, as it does every shop.
- **Her old lines** get whatever conditions the content checker needs. Her words stay as they were.

### Dot keeps only the post office

Dot works at the post office and nowhere else. Her introduction and the cubby key happen only at her own counter, where they were written for. Her portrait gets something unmistakable, so she never reads as Agnes (see Art).

### The station invite

The station's T menu "invite someone over" is kept, and it is the only place invitations live. Talk never offers an invitation, so the row stays at four.

- **The lab checks it still works,** turns it back on if Simple Talk switched it off, and reports in the status email.
- **A visit is a plan.** It holds the guest's time, and a visit that can't happen leaves a note, as company favors do.
- **Talking to a guest** at the station follows the same rules as anywhere: the day's one thing, then the row.
- **Pip** can only be invited for before dusk.
- **Friendship:** a visit counts as an invitation kept (40), once a day. If the invite gives a different amount today, the lab reports the current value, and Mark chooses.

## What speaks

Only the sources in this table speak in town talk. The content checker rejects a line from any source that isn't listed here.

| Source | Where it goes |
| --- | --- |
| The favor ask | Their list, 1st, with the "!" sign |
| Thanks lines | Their list, 2nd |
| The favor reminder, "another favor waiting", "the note came down" | Their list, 3rd |
| Big news from the grapevine, while fresh | Their list, 4th |
| The day's chat line and its two-answer reply | Their list, 5th |
| Book talk: Hester's "who else read it", and other readers' reactions | Their list, as chat. Hester names one more reader each day until all are named |
| Again lines | Every later talk that day |
| Introductions | First meetings |
| Favor exchanges and company-favor scenes | The favor step in the row |
| Shop | The row, at a counter |
| Agnes's Research: making a request and collecting a folder | The row, at the Historical Society |
| Esme's reading | The row, as her place choice |
| The grocery clerk's lines | At her counter |
| Wave answers and "on my way" lines | Balloons |
| Notes about moved plans | The clipboard, and a short pop-up line |
| A missed plan, mentioned kindly (Mark, 1 January 2027; built in M4) | Their list, as chat, once, the next time you talk |
| A borrowed book going back (Mark, 1 January 2027; built in M4) | The row, with the person who lent it |
| Wren's best bits of a Humdrum Hour you missed (Mark, 1 January 2027; built in M4) | Wren's list, as chat |
| Gord | The creature system's own talk, unchanged |
| Moose & Beaver staff | Their own talk, unchanged |
| Park visitors | Their own talk, unchanged |

The ranger's name rule ("Ranger" or their first name) applies to every line, from every source.

**Off for now:** odd things and Gus's weird line, memory lines, postcard lines, pastime moments and gift tips, Ask about and Tell about, Spend time and invitations from talk, friends' passing hellos, overheard chatter, people walking over, and the personal question at introductions. Each can return later as its own step, added to this table.

**The dependency check.** Before anything on the off list is removed, the lab lists every favor, job, heart event or other feature that needs it. If anything does, the lab stops and asks Mark. This is the check that would have caught the seven stuck favors.

**When the weird returns,** every odd line must carry a place condition, so a line written for inside a shop can never play on the street.

## Friendship and teaching

### Where friendship comes from

Friendship comes from five sources, and nothing else gives any: not waves, again lines, or anything on the off list.

| Source | Friendship | Limit |
| --- | --- | --- |
| The day's chat | 20 | Once a day per person |
| A gift | As Phase 4 sets (loved 80, liked 45, neutral 20) | Two a week, plus their birthday |
| A favor | Its reward | One open favor per person |
| A station visit | 40, as an invitation kept | Once a day |
| An introduction | 20 | Once |

- **No counting twice.** A company favor's scene gives friendship only through the favor's reward.
- **The Social page shows the limits.** It already marks "talked to today" and "gifts this week", as Phase 4 sets.
- **Hearts** are drawn as the Talking and Favors Spec sets, and friendship never decays.
- **Pace:** hearts fill a little more slowly than the Talking and Favors Spec planned. Every number is in the tuning file for the play test to adjust.

### Teaching talk

The design should mostly explain itself: one familiar sign, a row that never changes order, and something always highlighted. On top of that, there is one tip and one short page. Their exact words are set here, and change only when this spec changes.

**The tip** shows once, as a one-line prompt in the First Days style, the first time a "!" is on screen outside a conversation:

> ! means someone would like to ask you a favor. Press F to wave, and they'll wait for you.

**The How to talk page** reads exactly:

> Press X to talk. People tell you the most important thing first.
>
> A ! over someone means they'd like to ask you a favor.
>
> Press F to wave from a distance. They'll stop and wait for you.
>
> The highlighted choice is always safe to press.
>
> To give a gift, talk to someone and choose Give…
>
> Everyone has one real chat a day. Come back tomorrow for more.

- **The words under the name** in the talk box are removed.
- **Saves that saw an earlier tip** see this one once, since it says something different.

## How talk changes from now on

Talk changes only by editing this spec. That rule stops the layering that broke it.

- **This spec is the only authority on town talk.** The lab never writes its own talk spec again.
- **No switches.** The talk.simple setting and tools/gen\_simple\_talk.py are removed. Retired code paths are deleted, not left behind a setting.
- **A change starts as a proposal** in a status email. It names the line of this spec it would change, with a conflict check:
  - what it retires;
  - what it touches;
  - which favors, jobs, heart events or other features depend on it.
- **Mark makes the edit.** The lab builds from the spec as edited, never from the proposal.
- **Nothing new speaks** until it is added to the What speaks table.
- **The row never grows past four.** A new choice replaces an old one.
- **Fixes stay inside the rules.** A bug fix that doesn't change designed behavior is the lab's call, as the Working Rules set. Anything a player would notice is a proposal.

## Data and tuning

Everything stays content data and every number is in the tuning file, as usual.

### Content tables

| Table | Holds |
| --- | --- |
| talk\_queue (reworked, save data) | Per person: list items of the five kinds in the fixed order, the fact or favor behind each, and when a "Not now" ask returns. The sign is worked out from it, never stored |
| speakers (new) | Every source on the What speaks table and where it goes. The content checker reads it |
| again\_lines (kept) | Per person, with conditions, including lines for arriving at a booked appointment |
| balloon\_lines (trimmed) | Wave answers and "on my way" lines only |
| introductions (trimmed) | Who they are, where to find them, and the token. The question columns stay in the table, unused, for later |
| favors (extended) | Company-favor steps gain a time, a place, a scene and a moved-plan note line |
| shopkeepers (new) | The restored grocery clerk: name, art, routine and lines. Not a townsperson |
| talk\_text (new) | The tip and the How to talk page, exactly as this spec words them |

### State that goes

The lab removes every piece of state that served only retired behavior, and keeps one owner for everything that stays. The status email lists each item removed. Anything the station invite or the visitor talk uses stays.

Expected to go, from the overview of 8 December: stored signs; "who is coming over", "who came today", "later" and arrivals; wave days, and the meeting code's own copy of waits; the introduction's separate state (the intro in progress, welcome due, the later question, the met day); the "Anything else?" state; talk's own plan-move, Spend time and invitation choices; call balloons and overheard chatter. Thanks pending and the favor-reminder flag move into the ledger's list.

### Tuning values

| Value | Start | Notes |
| --- | --- | --- |
| Wave reach | About 15 tiles | Half a screen |
| Wait after a wave | 20 game minutes |  |
| Due at work | Within the wait | They wave back and keep walking |
| "Not now" keeps an ask off the list | 7 days | The note stays on the board |
| Favor asks from | 1 heart |  |
| Items delivered per person per day | 1 | Later talks get an again line |
| Choices in the row | 4 at most | Never raised |
| Talk reach | About 1.5 tiles | As now |
| Balloon time | 3 seconds, plus a little per word |  |
| Friendship: chat / introduction | 20 / 20 | Chat once a day |
| Friendship: station visit | 40 | Once a day; the lab confirms today's value |
| Gifts per person | 2 a week, plus a birthday gift | As Phase 4 sets |
| Big news fresh | As the Town Engine sets | 7 days; big moments a season |

## Old saves and build order

### Old saves

Mark's current game and every existing save are repaired when they load:

- **Each person's list** is rebuilt from the ledger, and the sign is worked out from it.
- **Removed state** is dropped without errors.
- **Dot** is moved back to the post office, and the grocery clerk is placed by her routine.
- **Open company favors** with no booked time get one offered at the next talk, as their favor reminder.
- **Favors stuck under Simple Talk**, including Hester's (#150), become finishable.
- **The new tip** shows once.

### Build order

Five stages. Each is playable on its own and ends with a short designer play test. Working before polish, as always.

1. **One path.**
   - Remove the switch and the retired code paths, so X and C share one path.
   - Each person's list drives the sign and the first line. Add "Not now" for a week, again lines, and the row of four.
   - Retire the old talk tests and write the new ones from this spec.
   - Run the dependency check on everything switched off.
   - Gate: Bev's sign and first line always match, and the game holds no "..." sign or talk switch anywhere.
2. **Giving, the wave and first meetings.** Give… with its three guards; the wave; the three-beat first meeting; nobody walking over.
   - Gate: nothing given by accident, nobody chased, and every first meeting is short and in the right place.
3. **The grocery and closing time.** Find and restore the grocery clerk; Dot at the post office only; the closing-time rules; the art request for Dot's new look.
   - Gate: Dot is met only at the post office, the clerk is back as Mark remembers her, and nobody is shown out without knowing when to come back.
4. **Company favors and the station invite.** Appointments named on the favor card, scenes at the right time and place, notes for moved plans, and the station invite checked and protected.
   - Gate: all 47 favors can be finished, Hester's included, and a storm moves an appointment with a note.
5. **Friendship and teaching.** The five sources and their limits, the tip, and the How to talk page.
   - Gate: someone new to the game can tell what's going on from the tip and the page alone.

Each stage's status email includes test results, what was removed, the dependency list, screenshots and the 30-line sample sheet, with no spoilers.

## Art

Very little is new. The lab builds with what exists and doesn't wait for art.

| Piece | Notes |
| --- | --- |
| Dot's new look | Sprite and portrait changed so she reads differently from Agnes at a glance, for example a postmistress's cap and a bright cardigan. The lab writes the prompt as a new tab in the Art Style Guide, in its usual format and style block |
| The grocery clerk | Her original art, restored from the build history. Nothing redrawn |
| The "!" sign | Mark's art from 0.10.37, unchanged |
| Wave balloons | The existing speech balloon, unchanged |

Nothing in art/raw/ is altered. Restoring the clerk's art uses copies from the build history.

## Automated tests

The old talk tests are retired: every test that checks behavior from the earlier talk specs or the patches on top goes. This spec gives the lab Mark's permission for that, as the Working Rules require, and the status email says how many went. The new tests come from this spec only. The Town Engine's content checker, live guard, two-week simulation and flag key all stay, now checking against this spec's rules.

### Play-test replays

Each play-test bug becomes a test that plays like a player and checks what is on screen:

| Report | Replayed as | Must be true |
| --- | --- | --- |
| #146, #147 | Bev with an open favor and fresh news, talked to over two days | Her sign and first line always match, and the sign comes down once she has asked |
| The cat | Every odd and place-bound line, tried in every place | No line written for one place ever plays somewhere else |
| #148, #149 | A new game; the ranger walks into the grocery first | The clerk is at the counter; Dot is never met anywhere but the post office |
| #150 | Hester's Delivery, started near closing time | The favor can be finished; at closing the ranger is told when and where to come back |
| The seven company favors | Each one taken, booked, kept, moved by a storm and missed | Each finishes, and a moved plan always leaves a note |

### Rules

| Area | Must be true |
| --- | --- |
| One path | X and C on a townsperson run the same path; no setting changes talk behavior |
| The sign | No sign but "!" ever shows over a townsperson; whenever it shows, the first line is that favor ask |
| One thing a day | The first talk of the day delivers exactly the top item; later talks play an again line; nothing is told twice |
| Not now | An ask answered "Not now" stays off the list for 7 days, and its note stays on the board |
| The row | Never more than four choices, always in order, exactly one highlighted, and never Give… |
| Giving | "Never mind" is highlighted in the pack; favor items, tools and job items are never listed; Give… leaves the row at the gift limit |
| Favor items | Handed over only through the favor step in their owner's row; no other person's row or pack screen ever offers them |
| The wave | They wait the tuned time; someone due at work keeps walking; a plan beats a wait; no friendship is given |
| Nobody walks over | No townsperson moves toward the ranger except by their routine, a park-trip walk or a favor scene |
| First meetings | Three beats; cut short, the meeting still counts, the token is kept and the Who's Who fills in |
| The grocery | The clerk opens it from her routine; Dot is never placed there |
| Closing time | A step that can be done is done before seeing the ranger out; otherwise the line names when and where, matching the map |
| Every favor | All 47 favors finish and pay, in both ways to play, on a day off and not, with a full pack |
| What speaks | No line from a source missing from the speakers table ever plays; the content checker rejects one |
| Visitors | Visitor talk and visitor waves behave exactly as before this spec |
| Station invite | It works, a visit holds its plan, and a moved visit leaves a note |
| Friendship | Only the five sources give friendship, each within its limit |
| The tip | Shows once per save, the first time a "!" is on screen, never inside a conversation |
| Old saves | Mark's saves load, drop removed state, put Dot at the post office, and pass every test above |

## Play checklist

- Did a "!" ever promise something the person didn't say first?
- Did you ever chase anyone? Did waving feel natural?
- Did you ever give something by accident?
- When you met someone, could you tell who they were and where you'd find them?
- Is the grocery clerk back as you remember her? Could you tell Dot from Agnes?
- Did any favor get stuck? Did the company favors' appointments feel natural?
- Were you ever shown out of a shop without knowing when to come back?
- Did the row ever feel like a menu?
- Did the second talk of the day feel right, or like being brushed off?
- Did the tip and the How to talk page tell you enough?
- Does the station invite still work as you liked it?
- Write down anything that felt confusing, and what you expected instead.
