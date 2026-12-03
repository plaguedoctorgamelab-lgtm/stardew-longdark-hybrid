# Strange Ranger: Talking and Favors Spec

Dec 3, 2026 · @Mark

This spec makes Humdrum's people feel like people: you can wave, be welcomed, ask and tell, spend slow time together, and choose the favors you do. It replaces the lab's draft of the same name (tracker #102 to #106) and is built before any polish.

## Goal and scope

The town must stop feeling like a list of errands and start feeling like neighbors. Today you can't get anyone's attention, nobody welcomes you, asking a question gets a random line, favors fail on the day off, and the clipboard fills with six favors for one person. After this work, talking is a pleasure, favors are chosen, and nothing ever breaks.

**The scene that proves it:** on a rainy day off, the ranger waves to Bev across Main Street, and she waits under the awning. She swears the old bridge went out in a storm in '72, and a big rumor circle goes on the map. In the crowded Percolator, Agnes says Bev has the year wrong, and her small circle overlaps Bev's. Wren laughs and asks the ranger to stay after close. On the back step, with the rain easing, she tells them something she has never told anyone. That evening the ranger takes one note from the town board, and leaves the rest.

**Done when:** you play two game weeks in both ways to play, including two days off. No favor fails, sticks or loses an item. You never chase anyone. You choose every favor you do. By the second week you're looking forward to someone's company, not their reward.

**In this spec:**

- Every fix in the lab's draft, plus favors working fully on the day off.
- The station's containers in reach, books read in place, and pickups that work like rocks.
- Dot Fairweather, a thirteenth townsperson, at the post office.
- Take it or Leave it on the town board, the station board and the radio, and one open favor per person.
- Waving, people coming to you, a proper welcome, and introductions.
- Two-way chat, Ask about and Tell about, the grapevine, and rumors that narrow as you ask around.
- Spend time with, invitations, friends on park trips, postcards, the Humdrum Gazette and the Humdrum Hour.
- Hearts drawn the same everywhere.
- The favors reworked: 26 in all, two per person, Dot's included.
- A hi and a question or two with park visitors.
- Fun oddities and slow-burn mysteries, designed in the spoiler file.

**Not in this spec:** romance and heart events beyond how hearts are shown, longer conversations with visitors (they stay a hi and a question or two for good), new townsfolk beyond Dot, new park land, and sound. The lab's draft is retired; where this spec and Phase 4 disagree about talking or favors, this spec wins.

## Design rules

Every system, favor and line in this spec is checked against these. They join the bible's standing rules and Phase 7's guiding rules.

1. **Talk like a person.** Some days you just want to say hi. A wave is a whole greeting, and a chat can be three beats long.
2. **Never chase anyone.** Anyone you've waved to waits for you. Anyone with something to say comes to you.
3. **Nothing is ever lost.** No item leaves the backpack unless a step really counts for it. No favor can become impossible.
4. **Choose, don't receive.** Anything someone asks of you is a Take it or Leave it. Anything you discover is simply yours.
5. **One favor per person.** A town to know, not a list to grind.
6. **People open up slowly.** Quick asks get quick answers. Time, place and friendship get the real story.
7. **The town is glad you came.** The reopened park is the best thing to happen to Humdrum in years, and people say so.
8. **The town remembers.** What you do in public spreads. What you tell someone stays with them. Nothing private is ever spilled.
9. **The ranger is chuffed.** They take quiet pride in the park and in their own life, and it shows when they talk.
10. **Weird is fun, never frightening.** Oddities delight. Nobody in town finds them strange. Nothing is fully explained.
11. **Stories don't agree.** Asking around builds the truth from pieces. Nobody's account is complete.
12. **No guilt, ever.** Missed invitations, ignored notes and left favors are met with understanding.
13. **Working before polish.** Every stage must be solid in play before any art or sound polish begins.

**Pip stays a child, in every system here.** Pip's friendship is a kid's with a grown-up ranger: encouraging, funny and innocent. Pip never has romance, romantic gifts, or secrets kept from family. On park trips Pip goes no further than the forest edge and is home before dusk, as Phase 4 already sets. Invitations, Spend time and the grapevine all follow these rules for Pip.

## Making it work

Stage one fixes everything broken today, so favors can be trusted before anything new is added. The lab's findings from Mark's saves (tracker #102 to #106) all stand.

### The fixes

| Broken now | The fix |
| --- | --- |
| On a day off, handing over an item takes it but the favor doesn't move (Teo's keys and notebook) | Favors work fully on the day off, rewards and all (see Choosing jobs) |
| On a day off, collecting a parcel doesn't count, so it becomes an ordinary gift | The same; and a favor item can never be given as an ordinary gift |
| Talking through a counter's Talk stamp skips favor steps, first names and journal moments | **One way to talk.** Street, shop, counter and doorway all go through the same path, and everything counts the same |
| "Ask Bev what she heard" gives a random line and never ticks | Asking is real: see Talking |
| A parcel is lost if you took the favor inside the post office, or your pack is full | Parcels wait on Dot's shelf until collected; see The post office |
| Hearts read differently in the talk box, People page and reward cards | Hearts drawn the same everywhere: see Hearts |
| Reading the board takes every note at once, so 14 to 18 jobs pile up | Take it or Leave it, and one favor per person |
| Tests never ran favors on a day off, at a counter, or with a full pack | All three are now tested for every favor |

**Nothing is taken for nothing.** An item leaves the backpack only if a step really counts for it. If it can't count (wrong person, a step before it not done yet), the person says why in their own voice and the ranger keeps it.

**Saves already being played** are repaired on load, as the lab proposed. Any favor item taken without its step counting goes back in the station chest, with a note: "Some things you meant to hand over turned up in the chest." Stuck favors reopen at the step they can still reach. Mark's current game is fixed this way.

### Everything at the station is in reach

While the ranger is inside the station, every container there counts as at hand: every chest, the supply closet and the backpack.

- Cooking, crafting, repairs and a job's "You'll need" count all draw on them, without moving anything.
- A book on the shelf is read where it sits.
- The backpack is for what the ranger carries outside. Giving something to a person still means carrying it to them.
- The same rule applies inside any cabin or tower: that building's own chest is in reach there.

### Picking things up

Anything lying in the world is picked up the way rocks are: the same key, the same small pop, and the same "+1" toast. That covers keys, notebooks, lost belongings, parcels on a counter, letters and odd finds.

- **Lost things glint** softly when the ranger is within a few tiles, so nothing needs pixel-hunting in grass.
- **A full backpack says so.** "No room in your pack." The item stays where it is, still glinting, until the ranger makes room.
- **Favor items ride in the backpack** like everything else, tagged with whose they are: "Teo's keys, for Teo".
- **Found before the favor still counts.** Keys found on the trail first show as "Someone's keys". Asking around town finds the owner, and the favor joins already part-done.
- **Favor items show up in conversation.** With Teo's keys in the pack, talking to Teo offers *"Teo, I found your keys!"* Choosing it hands them over and the step ticks. With a count, whatever is held is handed over and the rest is shown: "4 of 6 reeds".
- A favor item can't be sold, given as a gift, or dropped by accident.

### The post office and Dot

**Dot Fairweather** joins the cast as the thirteenth townsperson. She's the postmistress, in her 60s: precise, cheerful and humming. She knows everyone's business from the envelopes alone and never tells a soul. She has a stamp for every occasion. She's the only person in town who sees the Chief's handwriting regularly, and she has opinions about it, which makes her the natural person to ask about the Chief. She has a home, a routine, hearts, two favors and slow conversations like everyone else. Her best setting is the sorting room after closing. She is not romanceable.

How the post office works:

- Dot is behind the counter during the post office's hours (weekdays, 9:00 to 16:00). The mayor's office stays on the other side of the building.
- **Parcels for the ranger sit as real boxes on the shelf** behind her, so a waiting parcel can be seen from the door. She calls out when the ranger walks in: "One for you, Ranger!"
- The ranger picks a parcel up with the ordinary pick-up key at the counter, at any time while it's waiting, not only on walking in.
- **Outside hours,** a waiting parcel sits in a locked parcel cubby by the door. Dot gives the ranger its key at the first meeting. Collecting a parcel never depends on the clock.
- **Sending:** postcards and letters to townsfolk are posted at the counter or in the post box outside. They arrive the next morning.
- Catalog orders still arrive at the station next morning, as now.

## Choosing jobs

Everything someone asks of the ranger becomes a choice. Everything the ranger discovers is simply theirs. This changes the Jobs Spec's "no taking on" rule for asked jobs only.

| How the job arrives | What happens now |
| --- | --- |
| A townsperson's note on the town board | **Take it or Leave it** |
| Asked in person by a townsperson | "I'll see what I can do" takes it; "Not now" leaves it open for a week |
| A townsperson's letter in the station mailbox | **Take it or Leave it** |
| The Chief's letters and the upkeep and trail jobs on the station note board | **Take it or Leave it** |
| A lost party on the radio | **Take it or Leave it.** Left, the party still turns up at the gate by morning, as now |
| Visitor suggestion cards | "Take this on", as now |
| The last ranger's notes, found in cabins and towers | Joins at once, as now: reading it is the discovery |
| Noticed jobs | Join the Noticed tab at once, as now |
| Finding a site with no job for it | Its Exploring job joins at once, as now |

### The boards

- **The town board is a real cork board.** Each note is pinned with its writer's colored pin. The ranger reads notes one at a time.
- **Each note shows** who it's from, what it asks, and its rewards, then offers **Take it** or **Leave it**.
- **Taking a note unpins it**, and it moves to the clipboard. The board shows the gap.
- **A note left stays up for about a week.** Then its writer takes it down. Ask them about it and they're kind: "Oh, Rosa found her onions. No harm done."
- **The station note board works the same way.** A Chief's job left on it stays up until the season turns, then goes.
- The board refills slowly, a note or so a day, never past the limits below. In practice it holds three or four notes.

### One favor per person

- **Each townsperson has at most one open favor at a time.** While Teo is waiting on his keys, none of his other notes go up, and in person he says: "Once you've found my keys, I've got another thing."
- **There is no overall limit.** Thirteen people, one each, is limit enough. The play test may tune this.
- **A template favor never repeats an open hand-written favor's ask** for the same person.
- **Seasonal favors say on the note when they'll go.** A missed one is never a failure: "Next spring!"

### Favors on the day off

**Favors work fully on the ranger's day off, rewards and all.** Only park jobs wait, as Phase 7 sets. Favors are about people, and the day off is a great day to do them.

- **Some favors suit a day off best.** A Hand at the Percolator, or helping Gus in the workshop, gives a little extra on a day off: a shared lunch, or a longer chat afterward.
- **People make time on a day off.** Spend time with is easier: busy people say "It's your day off? Sit down, I'll make us something."
- Phase 7's rule that no jobs are given, finished or rewarded on a day off now reads: no *park* jobs. Townsfolk Favors are not park jobs.

## Meeting people

Getting someone's attention is easy, and people come to you. Nobody is ever chased around town.

### The wave

A new **Wave** key works from about half a screen away. The ranger raises a hand and calls "Hey!"

- **Whoever the ranger faces stops, turns and answers in character.** Pip sprints over. Marge lifts two fingers without looking up. Gus nods slowly and waits. Wren, at the counter, calls "Be right with you!" and finishes serving first.
- **Then they wait** for about 20 game minutes where they are. If the ranger doesn't come over, they shrug and carry on with their routine.
- **A wave is a whole hello.** It counts as a passing greeting, warm but not a chat for friendship. Some days that's all the ranger wants.
- **Friends wave first** when the ranger passes. Close friends call the ranger's name and walk over.
- The wave works on park visitors too (see Park visitors).

### People come to you

When a townsperson has something to say, a small sign shows above their head:

| Sign | Means |
| --- | --- |
| Speech bubble | News, often from the grapevine |
| Basket | A favor they'd like to ask |
| Heart | A thank-you, or a gift |
| Question mark | Something odd they want to tell you |

- **If the ranger is near and not busy, they walk over** and say the ranger's name. The ranger can talk, or wave them off kindly ("Later!"). The sign stays up the rest of the day.
- **They never interrupt** a menu, a conversation, a finishing card, or the moment the ranger arrives somewhere. They come over once, then wait where they are.
- **The busier the ranger looks, the less they approach.** A ranger running with a full pack of tools gets a wave. A ranger strolling, or sitting on the square's bench, gets company.

### The welcome

On the ranger's first walk through the gate into Humdrum, **Mayor Pruitt is waiting by the town sign**, a little out of breath; he's been watching for them. He shakes their hand and calls Humdrum "the most ordinary town you'll ever have the pleasure of." He's thrilled about the park: visitors mean customers, and it's the first thing to happen in years.

He gives the ranger a hand-drawn **Who's Who**: a sketch map of town with a blank frame for each resident. It lives in the notebook.

- As the ranger meets each person, their face and name fill in their frame.
- Once met, the map shows where each person usually is at this hour.
- It's a gentle invitation to meet everyone, never a job with a checklist.

### Introductions

Every first meeting is a proper introduction, never a random line.

1. They say who they are and what they do, and ask the ranger's name.
2. The ranger gives their first name or just "Ranger". That sets what this person calls them until they're close friends, who always use the first name.
3. They ask one small question in character, with two or three answers. Marge asks "Ever been up a real mountain?" Agnes asks "Did you know the last ranger?" No answer locks anything out. They remember it.
4. Most give a small **welcome token** that suits them: a free first coffee from Wren, a plate from Rosa, a library card from Agnes, a blank Cryptid Sighting Form from Pip, and the parcel cubby key from Dot.

Esme already knows the ranger's name before they say it, and nobody finds that strange.

### The town is glad you came

The whole town sees the reopened park as Humdrum's good fortune. Lines follow the park's growth: Rosa needs more tables, Bev stocks park souvenirs, the mayor plans a ribbon-cutting, and the Percolator gets busy on weekends. The lab writes these as park-event lines, which Phase 4 already allows for.

### Where they are now

A favor's pinned note and map marker always say where its person is at this moment: "Teo, in Casa Luna's kitchen until 10 pm." If they're between places: "Teo, walking home along Main Street." Hovering over a met person's frame on the Who's Who says the same.

### Weather moods

The town is ruled by the weather, as the park is. Weather changes where people are, how they talk, and what's on offer.

| Weather | The town |
| --- | --- |
| Rain | Everyone crowds into the Percolator. The best day for gossip; the board gets an extra note |
| Fog | The oddities come out. People speak quietly and say stranger things; more question-mark signs |
| First snow of winter | Everyone goes sentimental. The best day for Spend time; people open up a step further |
| Clear summer evening | People linger outside. The square's bench and the creek are full |
| Storm | Shops close early. Whoever is out shelters together, and gets talking |

These are routine and line conditions in content data, so the lab can add more.

## Talking

Talking to someone opens a small choice, never a dialogue tree. Every option is in the person's own voice, and none has a wrong answer.

| Choice | What it does | Shown when |
| --- | --- | --- |
| Chat | A quick two-way exchange | Always |
| Ask about… | A short answer about a topic in the notebook | Always |
| Tell about… | Share a park story or a piece of the ranger's life | The ranger has something to tell |
| Give… | Hand over a favor item or a gift | The ranger holds one; a favor item appears as its own line, "Teo, I found your keys!" |
| Spend time with… | A longer conversation (see Slow time) | From the first meeting |
| Invite… | Make a plan together (see Slow time) | From 2 hearts |

### Chat

Chat is how a normal person talks: a few seconds, sometimes a reply.

- **They say something, and often the ranger gets a quick reply** of two choices, such as *"Same here"* or *"Really?"*. The reply gets a line back. Three beats at most.
- **What they say comes from what's going on:** season and weather, the park's progress, grapevine news, something the ranger told them, their own story at their heart level, and what they're doing right now. Rosa in the lunch rush says "Can't stop, plate up!" Rosa at closing has time.
- **Sometimes a chat opens a door:** a new topic, a hint that they'd like to spend time ("Come by after close sometime"), or an oddity mentioned in passing.
- No line repeats within a week, as Phase 4 sets. Chat counts once a day for friendship.

### Topics

The notebook gains a **Topics** page. Topics are collected as the ranger plays:

- **Places** the ranger has found or heard of: "the Static Tower", "the old bridge".
- **People:** every townsperson met, the Chief, the last ranger.
- **Odd things** seen or heard: anything strange in the park or town.
- **Things mentioned** by someone: "the '72 flood", "Gus's birthday".

A topic joins with a small toast: "New in your notebook: the old bridge." Topics are content data with a condition for when they appear, so favors, sites, rumors, heart events and festivals can all add them.

### Ask about…

- **Anyone can be asked about any topic the ranger has.** Each person has their own take, in a line or two. Agnes knows the history. Bev has gossip, mostly wrong. Pip has a theory involving a cryptid. Gus says "Hm," and a few days later tells the ranger something true.
- **Most people answer most topics briefly.** Only the people who really know something give a fuller answer. A person with nothing to say still says it in character: "Never been up that way. Ask Marge."
- **Stories don't agree.** Asking around builds a picture from pieces.
- **An answer can give** a new topic, a rumor on the map (see Rumors that narrow), a gift hint, a tip, or a piece of a town mystery.
- **Three questions are always there:** *"How are you?"*, *"What's good around here?"*, and *"Seen anything odd lately?"* The last is the reliable way into the weird.
- **Favor talk steps are Ask about.** "Ask Bev about the bridge" means asking Bev that topic. The favor's own exchange plays, the step ticks ("Wren's Rumor Run · 1 of 3"), and the last line points onward: "Ask Agnes, she'll tell you I'm wrong."
- Asking costs nothing and isn't limited to once a day. A person asked the same topic twice in a day says so kindly.

### Tell about…

The mirror of Ask about. The ranger is **chuffed** about what they're doing, in the park and in their own life, and loves to tell people.

- **Park stories:** each site found or opened, a creature seen, an odd thing in the park, a lost party found, a storm camped through, a trail mended. Each becomes a story to tell in the notebook.
- **The ranger's own life:** a first summer swim, a recipe learned, a book finished, a new friend, a letter from "my folks". Kept vague about family, as Phase 7 asks.
- **Each person reacts their own way.** Pip writes it in their cryptid log. Agnes checks it against the archive and sometimes says "That's not the first time." Wren adds it to the rumor mill. Sol asks what the light was like.
- **Telling the right person gives something back:** a new topic, an extra memory, a hint, or a piece of a mystery. That's how the park and the town feed each other.
- **The ranger's voice** is warm and a little wry, like the field notebook. When choices come up, the player picks what to say, never how the ranger feels.

### The grapevine and memory

- **News travels.** Opening a site, finding a lost party, helping someone, or saying something memorable spreads through town over a day or two. It usually starts at the Percolator, and Bev gets it slightly wrong. People bring it up unprompted: "Heard you got the tower radio going. Gus says it was a loose valve. Bev says it was a ghost."
- **People remember what they're told.** Each person keeps a short list of things they know about the ranger: introduction answers, stories told, choices made in long conversations, kindnesses. Their lines draw on it. Told Marge you'd never climbed a mountain? She invites you up to the outlook "to start you small."
- **People talk to each other.** Being kind to Teo means Rosa hears of it, and feeds the ranger extra.
- **Nothing private is spilled.** What's shared in Spend time never spreads. The grapevine carries only what happened in public.

### Rumors that narrow

What people say about places and oddities goes on the map. Asking around triangulates the truth.

1. **When someone tells the ranger about a place or an odd thing,** a rumor circle is drawn on the map, labeled with their name.
2. **Its size depends on how reliable they are about that kind of thing.** Agnes on history: small. Marge on the backcountry: small. Bev on anything: very large. Pip: often in the wrong place, but sometimes exactly right.
3. **When two circles about the same thing overlap,** the overlap becomes a new, smaller circle, drawn with a pencil sound. A third account narrows it further.
4. **Circles that don't overlap stay apart.** Someone is wrong, and the ranger finds out which by going to look.
5. **Finding the thing clears its circles,** and the people who were right are glad when told: "Told you!"

Rumor circles from people never give an exact spot, never point beyond land the ranger can reach, and follow the Jobs Spec's rule that the map never gives away a place before it's found. Each person's reliability by kind of thing is content data.

### The Humdrum Gazette

A weekly one-page paper, edited by Mayor Pruitt, delivered to the station mailbox on Sundays with the Chief's report, and pinned on the town board.

- **Its news is aggressively ordinary:** "Bench Repainted", "Percolator Muffin Of The Week Is Bran".
- **The ranger's park deeds appear as small items:** "Kettle Pond Open To Public; Mayor Approves".
- **The town's oddities hide in plain sight** in the classifieds, lost and found, and letters page, written as if perfectly normal. A sharp reader finds clues there, and any odd item can be asked about.
- **Old issues are kept** in the notebook.
- Its contents are built from the week's events and content rows, with the odd items in the spoiler file.

## Slow time

Quick asks get quick answers. Time, place and friendship get the real story.

### Spend time with…

A longer conversation, played as a small scene rather than a dialogue box.

**Getting one.** The ranger asks "Got a minute?" Someone free says yes. Someone busy names a time and place: "Come by after close, I'll put the kettle on." That goes on the calendar like an invitation.

**Each person has places they open up best.** Elsewhere they still talk, just less deeply.

| Person | Best setting |
| --- | --- |
| Wren | The Percolator's back step, after closing |
| Rosa | Casa Luna's kitchen table, after the dinner rush |
| Teo | The creek footbridge, late |
| Marge | Walking, anywhere |
| Nell | The outfitters' roof, at dusk |
| Agnes | The library reading room, among the archive boxes |
| Bev | Over tea in the gift shop's back room |
| Gus | In the workshop, while he works wood |
| Sol | By the creek, at the easel |
| Mayor Pruitt | On the bandstand steps, surveying "his" ordinary square |
| Esme | On the caravan steps, under the willow |
| Pip | On the station porch, before dusk |
| Dot | The post office sorting room, after closing |

**How it plays.**

1. The scene uses Phase 7's passing-time rhythm: a still picture of the two of them, one or two small moving touches, and the clock running faster. It lasts half an hour to an hour of game time, and can be skipped to its result.
2. It comes in **beats**. They say something, then the ranger chooses a way to respond: *listen*, *ask more*, *share something of your own*, or *lighten it up*.
3. **There is no wrong choice,** but each person warms more to some than others. Marge likes plain listening. Pip loves it when the ranger shares. The lab sets these per person in the voice sheets.
4. **They open up as it goes.** Each conversation has depths. A good conversation goes a step deeper, and higher hearts start deeper. Their best setting adds a step, and so do a day off and the first snow.
5. **It ends with something.** At the shallow depths, a fuller answer to a topic, or a new topic. Deeper, something personal, a memory of the last ranger, a piece of a mystery, or the person's own strange side (kept in the spoiler file).

**What it's worth.** About two daily chats' friendship, a journal moment for the evening, and, in A full life, real time with people for Heart. At most one Spend time per person per day.

### Invitations

From 2 hearts, the ranger can **Invite…** someone.

- **Choose what and when:** supper at Casa Luna, coffee at the Percolator, a walk by Dusk Creek, fishing off the footbridge, or the square's bench at dusk. They say yes, or suggest a better time: "Thursday? I close early."
- **It goes on the calendar,** with a small reminder that morning.
- **It plays as Spend time, in that place,** with a bit extra. A shared meal counts as a proper meal, and a walk counts as time outdoors.
- **If the ranger misses it,** they understand: "Figured the forest got you. Next time." No friendship is lost.
- **They invite the ranger too,** more often on the ranger's day off, as Phase 7 plans.

### Friends in the park

At higher hearts, friends come into the park with the ranger. This changes Phase 4, where only Pip entered.

- **From 6 hearts, an invitation can be a park trip:** a walk with a friend to one open site joined by trail. Marge to the outlook, Pip to the forest edge, and Sol, who has never quite dared go in.
- **The friend walks with the ranger** at the ranger's pace, on trail only, and comments on what they pass. The trip is a Spend time at the site, with a depth step added for being out there together.
- **Park trips are where the best talks happen,** and where some oddities show themselves.
- **A friend never comes to harm, and never gets lost.** If the weather turns, they say so cheerfully and the trip ends with trail travel home together.
- **Each person has their own sites they'd like to see.** Some won't go far. That's in the voice sheets.
- **Pip goes no further than the forest edge, home before dusk.**

### Postcards from the park

- **Each site gives a postcard when it opens,** with a small picture of the site. Festivals give one too.
- **The ranger sends it through Dot** to any townsperson met. It arrives the next morning.
- **It turns up pinned where they live or work:** on Wren's counter, Marge's mirror, Teo's fridge, the wall of Esme's caravan. Over a year, the town fills with the ranger's park. You can see at a glance who you're close to.
- **They mention it,** in chat and on the grapevine: "Teo's had your pond postcard on the fridge for a month."
- **A postcard counts as a small gift,** worth more to someone who loves that kind of place. Each person can pin up to eight; after that, the oldest goes in a drawer, and they say so fondly.

### The Humdrum Hour

A small evening radio show, hosted by Wren from the Percolator, **on Friday evenings from 19:00 to 20:00.**

- **The ranger can hear it on any radio:** the station's, the tower's once it works, and a new **camp radio** sold at the outfitters ($80) for nights out. The town stays with the ranger in the backcountry.
- **It carries:** the week's grapevine news, the ranger's own deeds, the weather "as Marge sees it", a call-in or two from townsfolk, a song (silent for now; sound comes later), and Wren's sign-off.
- **It plays like a vignette:** a still picture of the ranger by the radio or the fire, with the show's lines drifting up. It can be stopped any time.
- **Calling in.** Once the tower radio is talking, the ranger can call in from the tower and Tell about something. The whole town hears it at once, so it spreads without the grapevine's delay.
- **Odd calls come in now and then,** and nobody minds. They're in the spoiler file.
- **Missing it is fine.** Wren mentions the best bits on Saturday.

## Hearts

Hearts are drawn the same way everywhere they appear: as hearts, never as numbers.

- **Counted out of the person's limit.** Eight heart slots before dating for romance candidates, with a small lock drawn on slots 9 and 10. Ten slots for everyone else, and for a dating partner.
- **The next heart fills in parts:** a quarter, a half, or three quarters. No numbers, anywhere the player can see.
- **The talk box** shows the person's name and the same row of drawn hearts, in the corner beside the portrait. The words "0 of 10 hearts · halfway to the next heart" are removed.
- **The People page** shows the same row, the same size relative to the page, and the same part-filled heart.
- **Reward cards** show a part-filled heart sized to the gain, with plain words: "about half a heart with Teo", "a heart with Agnes".
- **A heart completing is a small moment.** If one fills during a conversation, it fills with a soft chime as the conversation closes, never in the middle of it.

**Pace** stays as today for now. A heart is 125 points and a daily chat is 20, about six chats a heart. A favor gives 80 to 250, about one or two days' extra. The new things fit between:

| Thing | Friendship |
| --- | --- |
| A wave | None; a passing hello |
| Chat | 20, once a day |
| Ask about or Tell about | None by itself; telling the right person a story they care about gives 15, once per story |
| Spend time, or an invitation kept | 40 |
| A park trip | 60 |
| A postcard | As a liked gift (45), or loved (80) if it's a place they love |
| An introduction | 20 |

Friendship still never decays, as Phase 4 sets.

## Favors reworked

The hand-written favors are reworked so they're about people, not fetching. There are two per person, thirteen people, so **26 favors: 13 errands, 7 asking around, and 6 company.** Today 23 of 26 are "bring an item."

| Kind | What it is | Share |
| --- | --- | --- |
| Errand | Bring, find, collect or help; sometimes Rosa just needs onions | Half |
| Asking around | Find something out by asking several people, whose stories don't agree | A quarter |
| Company | Done through Spend time, an invitation or a park trip | A quarter |

The lab keeps what works in today's favors and reshapes the rest to fit this list. Rewards follow the Jobs Spec's sizes, with friendship first. Two or three of the favors also hand the ranger a piece of a town mystery; which ones is in the spoiler file.

| Person | Favor | Kind | The ask |
| --- | --- | --- | --- |
| Wren | Wren's Rumor Run | Asking | Find out what really happened to the old bridge: ask Bev, Agnes and Marge, then tell Wren |
| Wren | Mint for the Menu | Errand | Bring wild mint from the park for a summer drink |
| Rosa | Wild Onions for Rosa | Errand | Bring wild onions in spring |
| Rosa | Sunday Supper | Company | Supper at the kitchen table with Rosa and Teo, after the rush |
| Teo | Teo's Missing Notebook | Errand | Find his song notebook, dropped along the park road |
| Teo | First Listener | Company | Sit with Teo on the footbridge while he plays a song for someone for the first time |
| Marge | Soup for Marge | Errand | Bring Marge something hot when she's laid up with a cold |
| Marge | Marge's Old Route | Company | A park trip: walk part of the route Marge used to guide |
| Nell | Pitch for the Ropes | Errand | Bring pine pitch for her climbing ropes |
| Nell | Somewhere Else | Asking | Ask around what the town would say if she left, then tell her honestly |
| Agnes | What the Archive Doesn't Say | Errand | Bring the last ranger's first journal page to copy |
| Agnes | The Tower Keeper | Asking | Find out who remembers the old tower's keeper |
| Bev | Something for the Window | Errand | Bring three handsome stones for her window display |
| Bev | Settle It | Asking | Bev and Agnes disagree about the year of the flood; find out who's right |
| Gus | Good Cedar | Errand | Bring cedar from the park for a special piece |
| Gus | Who Ordered the Chair? | Asking | A chair order came with no name; find out who it's for |
| Sol | A Sketch of the Pond | Errand | Survey the pond on a clear day and bring Sol the sketch |
| Sol | The Edge of It | Company | A park trip: take Sol into the park for the first time |
| Mayor Pruitt | Bunting for the Square | Errand | Collect the bunting parcel from Dot and hang it before a festival |
| Mayor Pruitt | Who Took the Weathervane? | Asking | The bandstand's weathervane is gone; ask around |
| Esme | Willow Water | Errand | Bring water from Kettle Pond, collected at dawn |
| Esme | Cards at Dusk | Company | Sit with Esme on the caravan steps for a reading of the ranger, free |
| Pip | Proof! | Errand | Bring Pip a feather or a track from the park, for the cryptid log |
| Pip | Pip's Ranger Test | Company | Walk with Pip to the forest edge and back before dusk, and show them a survey |
| Dot | Pressed and Posted | Errand | Bring a pressed flower from three different open sites |
| Dot | Return to Sender | Asking | A letter with a smudged name; ask around whose it is |

**Rules for favors.**

- **Asking-around favors** list who to ask as steps, in any order. Each person's exchange is written for that favor. Their stories disagree, and the last step is telling the giver what the ranger found. Each favor also puts rumor circles on the map where it fits.
- **Company favors** finish when the Spend time, invitation or park trip they name is done. They can't be rushed or skipped to the end.
- **Every favor can always be finished.** A test runs each one start to finish in both ways to play, on a day off and not, with a full backpack.
- **Template favors** keep the board topped up as now, giving their asks in shared lines with the person's name, plus a few flavor lines per person from the voice sheets.

## Park visitors

With visitors it is only ever a hi and a question or two. Greeting them and answering their questions is part of the ranger's job, and the Chief notices.

- **The wave works on visitors.** They wave back; kids wave harder. A wave from the ranger makes their visit a little better.
- **Visitors with a question** show the question-mark sign and come over, the way townsfolk do, with the same rules about never interrupting or swarming.
- **Their questions are ranger questions,** from a small set:

| Question | A good answer needs |
| --- | --- |
| Which way to \[site\]? | The site mapped and joined by trail |
| How far is it? | The site mapped |
| Where's the bathroom, or the campground? | One open, mapped nearby |
| What's the weather doing? | A forecast heard today (station or tower radio) |
| What's that bird, or that tree? | The species in the field guide, once it exists; until then, a friendly guess |
| Is it safe to swim here? | The ranger at a mapped lake or pond |

- **The ranger answers from what they actually know.** With a good answer, the visitors head off happily, and their visit's satisfaction rises a little. Without one, the ranger says so honestly ("Not sure yet, I'm still learning that bit"), with no penalty.
- **One question, one answer and a thank-you.** Over in seconds, never a queue, never a full conversation.
- **Now and then a visitor mentions something odd** while asking. That adds a topic, so visitors are one more source for the mysteries.

**The Chief notices.** Greetings and good answers are counted quietly. A good week earns a line in the Chief's Sunday report, "Visitors keep mentioning a helpful ranger," and the yearly review says so in the Chief's words. Suggestion cards sometimes thank the ranger by name.

## The weird

Humdrum is quietly strange, and nobody there thinks so. This section sets how the weird works; every specific oddity, secret and mystery is written in the lab's spoiler file, `docs/spoilers/talking_SPOILERS_addendum.md`, and never appears in documents Mark reads.

### Three sizes of weird

| Size | What it is | How many in year one | How it's found |
| --- | --- | --- | --- |
| Small oddities | Things the ranger can witness in town, which everyone shrugs at | About 20 | Seen in passing; some only in fog, at night, in a season or on one day of the week |
| Strange sides | One odd habit or secret per townsperson, nothing sinister | 13, one each | Spend time, at the deeper depths |
| Town mysteries | Slow-burn puzzles solved by asking around | 3 | Pieces from Ask about, Tell about, the Gazette, the Humdrum Hour, visitors, favors and the park |

### Rules

- **Nothing is frightening and nothing is dangerous.** The weird delights or puzzles. It never threatens.
- **Nobody in town finds it strange.** Ask about an oddity and you get a perfectly reasonable answer that explains nothing.
- **Magic is never explained.** A mystery's ending is always delightful, and sometimes it's never fully explained.
- **Every oddity can be asked about.** Seeing one adds it as a topic, and the question-mark sign often follows.
- **Mysteries are built from pieces.** Each mystery has five to eight pieces spread across people, places and channels. No single source holds more than two. Pieces sometimes disagree.
- **Rumors narrow.** Where a mystery points into the park, its pieces put rumor circles on the map that narrow as more are found.
- **A mystery clicks when its key pieces are held.** The ranger's notebook lines up the pieces in their own words, and one final moment resolves it: a Spend time, a place in the park, or a festival.
- **Solving one is its own reward:** a journal page, a story for Tell about, a grapevine moment, and sometimes an odd object for the station.
- **The weird ties into what's already hidden.** It respects the spoiler files for the last ranger, the Chief and the forest, and never contradicts them.
- **Nothing is missable for good.** An oddity tied to a day or season comes round again. A mystery can be finished in any later year.

Oddities, strange sides and mysteries are content rows with spoiler marks, so status emails and sample sheets never show them.

## Words

This spec runs on writing: likely well over a thousand lines across introductions, chats, topic answers, Spend time beats, grapevine news, reactions to stories, the Gazette and the Humdrum Hour. It uses the Phase 7 method, without an approval step: play finds the lines that don't work.

- **The Townsfolk Voice Sheets tab,** beside the Phase 7 Voice Guide, gives each of the thirteen a sheet: how they talk, what they care about, what they never say, how they open up, their best settings, and sample lines. It follows the Phase 7 voice: plain, warm and a little wry.
- **The lab writes the rest from the sheets,** into the content tables, marked as drafts.
- **Hand-written favors** get their own exchanges in each giver's voice. Template favors use shared lines, with a few flavor lines per person.
- **Sampling.** Each status email includes 30 random townsfolk lines. Mark flags any that sound wrong, which tunes the sheets.
- **Variety.** No chat line repeats within a week for the same person; no topic answer repeats within a season.
- **Secrets stay secret.** Strange sides, oddities, mysteries, mystery pieces, odd Gazette items and odd radio calls are written in the spoiler file, marked as spoiler rows, and never appear in sample sheets or status emails.

## Data and tuning

Everything is content data and every number is in the tuning file, as usual. New townsfolk, topics, oddities and favors are new rows, never new code.

### Content tables

| Table | Holds |
| --- | --- |
| townsfolk (extended) | Dot's row; each person's best settings, favored responses, park sites they'd visit, reliability by kind of thing |
| introductions | Each person's introduction, their one question and its answers, and their welcome token |
| chat\_lines (extended) | Lines with conditions, plus optional two-choice replies and their answers |
| topics | Id, kind (place, person, odd thing, mentioned), condition it joins under, its notebook text |
| topic\_answers | Person, topic, lines, conditions, what the answer gives (topic, rumor, hint, mystery piece, step), rumor size |
| stories | Things to tell: id, what earns it, each person's reaction, what telling gives |
| ranger\_memory | What each person can know about the ranger: id, how it's learned, lines that use it |
| grapevine | Public events that spread: event, who hears first, spread time, lines |
| spend\_time | Per person: depths, beats per depth, lines, what each depth's end gives |
| invitations | Activities, places, times, who likes which |
| park\_trips | Per person: sites they'd go to, lines along the way |
| postcards | One per site and festival: picture, who loves it |
| gazette | Ordinary items, deed items, and spoiler-marked odd items |
| humdrum\_hour | Segments, call-ins, sign-offs, and spoiler-marked odd calls |
| visitor\_questions | Question, what a good answer needs, lines |
| weather\_moods | Weather, routine changes, line conditions, board extras |
| oddities, strange\_sides, mysteries, mystery\_pieces | Spoiler-marked; loaded from `docs/spoilers/` |
| favors (reworked) | The 26 hand-written favors, with favor\_talk exchanges per step |

### Tuning values

| Value | Start | Notes |
| --- | --- | --- |
| Wave reach | Half a screen (about 15 tiles) |  |
| Wait after a wave | 20 game minutes |  |
| People-come-to-you reach | About 10 tiles | Only when the ranger is not busy |
| Open favors per person | 1 | Play test may tune |
| Open favors in all | No limit |  |
| New board notes | About 1 a day | Rain adds 1 |
| A left note stays up | 7 days | Station board: until the season turns |
| "Not now" keeps an in-person ask open | 7 days |  |
| Friendship: chat / introduction | 20 / 20 | Chat once a day |
| Friendship: Spend time or invitation kept | 40 | One Spend time per person per day |
| Friendship: park trip | 60 |  |
| Friendship: a story told to the right person | 15 | Once per story |
| Spend time length | 30 to 60 game minutes | Skippable |
| Spend time depths | 4 |  |
| Invitations from | 2 hearts |  |
| Park trips from | 6 hearts |  |
| Grapevine spread | 1 to 2 days | Humdrum Hour call-in: at once |
| Rumor sizes | Small 8 tiles, medium 16, large 30 radius | By person and kind of thing |
| Overlap shrink | The overlap's own size, never below 6 tiles |  |
| Postcards pinned per person | 8 |  |
| Humdrum Hour | Fridays, 19:00 to 20:00 |  |
| Camp radio price | $80 |  |
| Chief's visitor line | A good week of greetings and answers | Counted quietly |

## Build order

Five stages, fix first, then build up. Each stage is playable on its own and ends with a short designer play test before the next begins. All of it comes before any polish: it makes no sense to polish until it works. If testing shows stages four and five are too much for now, they can slip without leaving anything half-done.

1. **Make it work.** Every fix in the lab's draft; one way to talk; nothing taken for nothing; favors fully on on the day off; parcels on Dot's shelf and the cubby; save repair. Everything at the station in reach; books read in place; pickups like rocks; a full pack that says so; favor items offered in conversation. Dot and the post office. Take it or Leave it on every asking board, and the radio; one favor per person. Hearts drawn the same everywhere.
   - *Gate:* a week of favors in both ways to play, including a day off. None fails, sticks or loses anything. The clipboard holds only what Mark chose.
2. **Meeting people.** The wave; people coming to you with signs; the mayor's welcome and the Who's Who; introductions and welcome tokens; where they are now; the town glad of the park; weather moods.
   - *Gate:* Mark never chases anyone, and meeting the town feels like being welcomed.
3. **Talking.** Two-way chat; Topics; Ask about and Tell about; favor exchanges; the grapevine and memory; rumors that narrow; the Humdrum Gazette; park visitors' hi and questions, and the Chief's notice.
   - *Gate:* does asking someone something feel like talking to them? Did a rumor narrow to something real?
4. **Slow time.** Spend time with, and its best settings; invitations; friends on park trips; postcards; the Humdrum Hour and the camp radio. The 26 reworked favors.
   - *Gate:* by week two, is Mark looking forward to someone's company?
5. **The weird.** The small oddities, the townsfolk's strange sides and the three town mysteries, built from the spoiler file, including the odd Gazette items and radio calls.
   - *Gate:* did something in town make Mark smile and wonder?

Each stage's status email includes screenshots, the 30-line sample sheet, and no spoilers.

## Art

The lab builds with placeholders and doesn't wait for art. The prompts come as a Talking Art Request tab in the Art Style Guide, in its usual format and style block. Dot's sprite and portrait join the pixel artist's list with the rest of the cast.

| Piece | Count | Notes |
| --- | --- | --- |
| Dot Fairweather | Sprite sheet and portrait | Matched to the cast |
| Post office interior | Counter, parcel shelf, sorting room, parcel cubby, post box | Interior Art Guide rules |
| Parcels | 3 sizes | Read from the door |
| Wave poses | Ranger, and a wave-back for townsfolk and visitors | Short animation |
| Head signs | 4 | Speech bubble, basket, heart, question mark |
| Who's Who | 1 map, 13 frames | Hand-drawn, cream paper |
| Welcome tokens | 6 icons | Coffee voucher, plate, library card, sighting form, cubby key, and a spare |
| Cork board and pins | 1 board, 13 pin colors | Town and station boards |
| Topics page and Gazette | 1 page frame, 1 newspaper layout | Notebook style |
| Spend time vignettes | 13, one per best setting, plus a park-trip one | One moving touch each; good pixel-artist candidates |
| Postcards | One per site and festival | Small, shown pinned in homes |
| Radio vignette and camp radio | 1 vignette, 1 icon |  |
| Heart row | Full, quarter, half, three-quarter, locked | Used everywhere |
| Rumor circles with names | Label style | Pencil on the map |
| Oddities | As the spoiler file needs | Mixed among ordinary pieces so nothing is given away |

## Automated tests

| Area | Must be true |
| --- | --- |
| Every favor | Each of the 26 favors and every template finishes and pays, in both ways to play, on a day off and not, with a full backpack |
| Nothing taken | No item leaves the backpack unless its step counts; a favor item is never sold, gifted or dropped |
| One way to talk | Street, shop, counter and doorway count the same for steps, hearts, first names and journal moments |
| Parcels | Wait on the shelf with a full pack; collected with the pick-up key any time; the cubby works outside hours |
| Station in reach | Cooking, crafting, reading and "You'll need" counts see every station container |
| Choosing | Asked jobs join only when taken; discovered jobs join at once; left notes come down on time |
| One per person | No person ever has two open favors |
| Day off | Favors work fully; park jobs don't |
| Wave | The person waits the tuned time; nobody walks away mid-wait |
| Coming to you | Never during a menu, conversation, card or arrival |
| Hearts | Drawn the same in the talk box, People page and reward cards, for a person at their limit, before and after dating; no digits shown |
| Topics and asking | Every topic answer loads; every favor talk step ticks through Ask about |
| Rumors | Overlaps shrink correctly, never below the minimum; no circle ever reveals an unfound place exactly |
| Grapevine | Public events spread; nothing from Spend time ever spreads |
| Pip | Never past the forest edge, always home before dusk, never in any romance line |
| Park trips | A friend never leaves the trail, never gets lost, and always gets home |
| Visitors | Never more than a hi and a question or two |
| Saves | Mark's four saves from #102 to #105 load, are repaired, and every stuck favor can then be finished |
| Secrecy | No status email, sample sheet, commit message or debug screen shows a spoiler row unless "show spoilers" is ticked |
| Repetition | Over 14 simulated days, no person repeats a chat line within a week |

## Play checklist

- [ ] Did you ever chase anyone? Where?
- [ ] Did walking into Humdrum the first time feel like a welcome?
- [ ] Did any favor fail, stick or lose something? (It must never.)
- [ ] Did you choose every favor you did? Did you leave one, and was that fine?
- [ ] Does asking someone a question feel like talking to them?
- [ ] Did a rumor narrow as you asked around, and was it right in the end?
- [ ] Did a Spend time with someone tell you something you didn't expect?
- [ ] Did someone mention something you'd told them days before?
- [ ] Was a day off in town a great day?
- [ ] Did you hear the Humdrum Hour from the backcountry? Did it feel like company?
- [ ] Do you see your postcards around town?
- [ ] Did something odd make you smile and wonder?
- [ ] Do the hearts make sense, wherever you look?
- [ ] Did visitors' questions feel like part of the job, and never a chore?
- [ ] By week two, were you looking forward to someone's company rather than their reward?
- [ ] Write down anything that felt wrong, and any conversation you wished you could have.
