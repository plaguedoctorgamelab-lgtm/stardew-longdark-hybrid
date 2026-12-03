# Strange Ranger: Talking and Favors Spec (draft for Mark)

Dec 3, 2026 · drafted by the lab from tracker #102 to #106, for @Mark to rework

This is a **draft for Mark to work on**, not a spec to build. It sets out what's broken with townsfolk favors, talking and hearts, why it's broken, and a first idea of how it should work. Every place where the design needs Mark's call is marked **Mark to decide**, with the lab's suggestion beside it. Mark rewrites it, and the lab builds from his version.

## Goal

Townsfolk favors are the heart of the town: small, personal asks that bring the ranger closer to people. Today they fail often and quietly, and they don't feel like talking to anyone. After this work:

- **Every favor can always be finished**, and the game never takes something from the ranger without the favor moving on.
- **Asking someone something is a real exchange.** The person answers the question, in their own voice.
- **Hearts look and read the same everywhere.**
- **The ranger always knows where a favor stands** and what's next.

**The scene that proves it:** on a day off, the ranger takes Wren's Rumor Run from the board. At the gift shop, they ask Bev about the old bridge. Bev leans over the counter and tells a story about the planks going out in the '72 flood. At the library, Agnes says Bev has it backwards. Back at the Percolator, Wren laughs and marks the bridge on the ranger's map. Each step ticks off as it happens, and Wren's hearts on the People page match what her talk box says.

**Done when:** Mark plays a week of favors, in both ways to play and including a day off, and none of them fails, sticks or loses an item.

---

## What's wrong now (the lab's findings)

These come from Mark's saved games in tracker reports #102 to #105, loaded and stepped through by the lab.

### 1. On a day off, favors silently do nothing (#102, #103)

Phase 7 made the day off set work aside: "no jobs given, finished or rewarded." The code applies that to every job, townsfolk favors included. On a day off:

- **Handing over an item takes it and says so ("You hand Teo the keys"), but the favor doesn't move on.** The item is gone and the favor can never be finished. This is what happened to Teo's keys and notebook in #103.
- **Picking up a parcel gives the parcel, but the "pick up" step doesn't count**, so Teo won't take it later. It goes to him as an ordinary gift instead (#102).

### 2. Talking at a counter doesn't count (#104)

Shopkeepers are talked to through the counter's Talk stamp. That path shows their line but skips everything else talking does: favor steps, first names, the journal's moments. So "Ask Bev what she heard" can never tick off while Bev is at her counter, which is most of the day.

### 3. Asking isn't asking (#104, #106)

When a favor says "Ask Bev what she heard", talking to Bev gives one of her ordinary lines. Nothing she says is about the bridge, and nothing says the step is done. Mark's note says it well: *"there is no way to ask people questions."*

### 4. Parcels can vanish

A parcel is handed over only at the moment the ranger walks into the post office. If the ranger took the favor while already inside, or the backpack is full, the parcel is lost with no word.

### 5. Hearts disagree from screen to screen (#105, #106)

The same person, at the same moment:

| Where | What it says for Nell |
| --- | --- |
| Talk box | "0 of 10 hearts · halfway to the next heart" |
| People page | 0 hearts drawn out of **8** (her limit until dating), and "60 of 125" to the next heart, in numbers |
| A favor's rewards | A heart picture with no words at all |

### 6. Too many favors at once

Reading the notice board takes every note on it at once, and the board refills each morning. By the second week Mark had 14 to 18 jobs on the clipboard, with four of Teo's favors open together (a parcel, seeds, his lost keys and his notebook). That's a list to grind, not a town to know.

### 7. Nothing tested this

The tests run favors in Just the job, never on a day off, never through a counter, and never with a full pack.

---

## The favors we have now

26 hand-written favors and 5 templates (a template fills in a person and an item: "A Parcel for Teo", "Teo's Lost Keys").

| Step kind | How many | What the ranger does |
| --- | --- | --- |
| Give | 23 | Bring someone an item (C with it held, near them) |
| Talk | 9 | Talk to someone (in 7 favors: Wren's Rumor Run, Soup for Marge, Marge's Old Route, Somewhere Else, A Sketch of the Pond, Pip's Ranger Test) |
| Survey / go to | 4 | Go somewhere in the park |
| Help | 3 | Spend time helping in a shop |
| Collect | 2 | Pick up a parcel at the post office |
| Find | 2 | Find something lost on a trail |

They reach the ranger three ways: **the notice board** (read to take them), **asked in person** (when talking to someone), and **the mailbox** (a letter). Rewards are friendship points (80 to 250; a heart is 125, a daily chat is 20), money, and sometimes a recipe, a rumor on the map or a thing.

---

## The proposal

### 1. Favors and the day off

**Mark to decide.** The lab suggests **option A**.

- **A. Favors work fully on a day off**, rewards and all. They're about people, not the park: the spec's "kindness, both ways." Only park jobs wait. This also answers Mark's #93 ("I can't forage for townsfolk stuff on my day off").
- **B. Favor steps count on a day off, but the reward waits for the next morning** ("Teo left something on the porch for you").
- **C. Favors wait too**, but the game says so clearly ("It's your day off. Teo says it'll keep till tomorrow") and never takes the item.

Whichever is chosen, the next rule holds.

### 2. Nothing is ever taken for nothing

- An item leaves the backpack only if a favor step really counts for it.
- If it can't count (wrong person, wrong time, the step before isn't done yet), the person says why and the ranger keeps the item.
- A favor item (a parcel, someone's keys) can never be given away as an ordinary gift.

### 3. One way to talk

Talking to someone is the same wherever it happens: in the street, in their shop, at the counter, or at their door. The counter's Talk stamp, X near a person, and a favor's "talk" step all go through one path. Favor steps, hearts, first names, journal moments and invitations all count the same way.

### 4. Asking (a small conversation system)

**Mark to decide how far to go.** Three levels, from small to large:

- **Level 1 (the lab's suggestion for now): favor exchanges.** When a favor wants a word with someone, talking to them gives that favor's own exchange, not a random line. Bev tells her story about the bridge, the step ticks off on screen ("Wren's Rumor Run · 1 of 3"), and the person's next line points onward ("Ask Agnes, she'll tell you I'm wrong"). Each talk step gets a short exchange of one to three lines, written per favor: 9 to write now, and one for each new talk favor after.
- **Level 2: topics.** Talking opens a small choice: *Chat*, *Ask about…* (any favor or rumor they're part of), and *Give…* (when they want something the ranger holds). The answers come from a table of topics, so favors, rumors, heart events and festivals can all add things to ask about. This is the "conversation engine" Mark mentioned, kept simple and cozy (no dialogue trees, no wrong answers).
- **Level 3: conversations.** Short branching talks with a choice or two, remembered by the person. A big job, and the lab suggests it belongs in Phase 8 or later if at all.

Open questions for Mark:
- Should favor exchanges be in the person's own voice (written per favor), or should templates use shared lines? The lab suggests own voice for hand-written favors and shared lines with the person's name for templates.
- Should asking ever cost anything (time, or only once a day)? The lab suggests no cost, and not limited to once a day.

### 5. Giving and collecting

- **Give:** C with the item held, near the person, anywhere they are (street, shop, counter, doorway). With a count ("6 reeds"), whatever is held is handed over and the rest is shown ("4 of 6").
- **Collect:** a parcel can be picked up with X at the post office counter, any time the favor is on, not only by walking in. With a full backpack it waits at the counter, and the clerk says so.
- **Lost things:** the lost item shows on the map once the favor is taken, and stays until found.

### 6. Fewer favors, each one clearer

**Mark to decide.** The lab suggests:

- Reading the board shows the notes, and **the ranger takes one at a time** (like the jobs clipboard), rather than all at once.
- **At most two open favors per person**, and **at most six open favors in all** in year one. The board doesn't refill past that.
- A template favor doesn't repeat a hand-written favor's ask for the same person (no "Teo's Lost Keys" while "Teo's Missing Notebook" is open).
- Seasonal favors say on the card when they'll go, and a missed one is never a failure: "Rosa found some onions herself. Next spring!"

### 7. Where a favor stands

- Each step that ticks shows a small note on screen: "Wren's Rumor Run · 1 of 3".
- The pinned note and the map arrow point to the next step's person or place, with where that person is now ("Bev, at Gifts & Notions until 6 pm").
- When a favor is done, the person says thanks in their own words, and the rewards appear the same way as for other jobs.

### 8. Hearts, one way everywhere

**Mark to decide the wording.** The lab suggests:

- **Hearts are always counted out of the person's limit:** "2 of 8 hearts" before dating, "of 10" after, the same in the talk box and on the People page.
- **The way to the next heart is always in words, never numbers:** "a little way", "halfway", "nearly".
  - The People page uses the same words.
  - The partly filled heart on the People page matches them: a quarter, a half, three quarters.
- **A favor's friendship reward says roughly what it's worth**, in hearts: "about half a heart with Teo", "a heart with Agnes". The heart picture on the reward card shows the same.
- The talk box shows the same row of hearts as the People page, not only words.

**Mark to decide: pace.** Today a heart is 125 points, a daily chat 20 (about six chats a heart), and a favor 80 to 250. The lab suggests keeping it, so a favor is worth about one to two days' extra friendship. Mark may want favors to count for more.

### 9. Fixing games already being played

When a save from 0.10.9 or earlier loads, any favor item taken without the step counting is put back in the station chest, with a note: "Some things you meant to hand over turned up in the chest." Favors stuck on a step that can no longer happen are reopened. Mark's current game is fixed this way.

---

## Data and tuning

- A **favor talk** table: favor, step, person, lines (own voice), and an optional "next" line pointing onward.
- If Level 2 is chosen, a **topics** table: id, who can be asked, the condition it shows under, the answer lines, and what asking does (ticks a step, adds a rumor, notes a taste).
- Tuning: open favors per person, open favors in all, board notes per morning, and whether favors work on a day off.
- Text: every new message (steps ticking, "keeps the item", the parcel waiting, heart words, reward words).

## Tests

- **Every favor and every template, start to finish**, in both ways to play, on a day off and not, finishes and pays its rewards (or, under option C, waits and says so).
- **Talking counts the same everywhere:** street, shop, counter, doorway.
- **No item is ever taken without its step counting.** A favor item is never given as a gift.
- A parcel with a full pack waits at the counter, and can be collected by X there.
- **Hearts read the same** in the talk box, on the People page and on reward cards, for a person at their limit, before and after dating.
- No more open favors than the limits allow.
- Mark's four saves from #102 to #105 load, are repaired, and each stuck favor can then be finished.

## Play checklist

- [ ] Does asking someone a question feel like talking to them?
- [ ] Do you always know what a favor wants next, and where to find that person?
- [ ] Did any favor fail, stick or lose something? (It must never.)
- [ ] Do the hearts make sense, wherever you look?
- [ ] Does the clipboard feel like a few people you're helping, not a list to grind?
- [ ] On a day off, do favors feel like kindness rather than work?

## Not in this work

- New favors (beyond rewriting the 9 talk steps' lines).
- Romance and heart events, except where they show hearts.
- Level 3 conversations, unless Mark wants them now.
