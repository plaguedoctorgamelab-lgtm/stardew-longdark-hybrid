# Strange Ranger: Townsfolk Talk Spec

Dec 8, 2026 · approved, all suggested answers accepted

Talking to the people of Humdrum has grown piece by piece: Phase 4 routines, Talking and Favors, the Town Engine and the Dialog Rework. Each piece made sense when it was built. Together they confuse a new player. This spec reviews every way the ranger deals with a townsperson and cuts it down to a few rules a player can learn in their first hour.

## What's wrong today

From the play tests (#139, #141 to #147) and a walk through the code:

1. **Too many signs, and they don't say what they mean.** Four signs float over heads (basket, "…", heart, purple "?"), plus a gift parcel, a wave and speech balloons with words. In a Day 9 save, 11 of the 14 townsfolk had a "…" at once. The basket and the heart almost never show, so a player only ever sees "…" and "?".
2. **A sign doesn't lead where it promises.** Until today it was "one thing per conversation": a "…" gave you gossip, then turned into a "?", then back into a "…". A favor could wait behind the gossip.
3. **The same key does different things.** Pressing X with a giftable item in hand sometimes gave it away instead of talking (#141, #143). C or left-click on a person also gives. At a shop counter, X opens the shop list, and "talk" is hidden inside it.
4. **Favors arrive four ways:** asked in person (22), notes on the town board (22), letters in the mail (3), and asking-around steps inside other favors ("Ask Marge about the flood"). Each looks different. Nothing in a talk tells you what you're already doing for that person.
5. **The talk menu hides things.** The row is Ask about… / Got a minute? / Bye, and the useful buttons come and go: Tell, Invite, Research, Report, Give. "Ask about…" opens a second list where the favor topic is one choice among three. "Got a minute?" doesn't say that it spends time.
6. **People walk over and wait.** Anyone with a sign walks up, calls "Ranger!" and stands there. If you walk off, they say "Later, then" and the sign stays up all day. It reads as a bug.
7. **The first meeting is long.** A welcome line, "What should I call you?", then a personal question with three answers, all before you know who this is.
8. **The leftovers.** "Anything else?" after a talk; the "Got a minute?" scenes; waving (F); someone waiting where you waved; the heart for a plan that has to move.

## The rules after this spec

A new player should be able to say all of these after an hour:

1. **X talks to anyone. Always.** X never gives, buys or does anything else first.
2. **A "!" over someone's head means they want you.** It covers a favor to ask, a favor you can finish with them right now, or a thank-you. Press X and that comes first.
3. **A "…" means they have something to tell you.** That's news, something odd they saw, or a plan that has to move. Press X and you hear all of it, then the "…" goes away until tomorrow.
4. **Everything else is in the talk menu,** with the same buttons in the same places every time.
5. **Your clipboard says what you owe whom,** and that person reminds you when you talk to them.

## 1. Signs: two, not seven

| Sign | Means | Shows when |
|---|---|---|
| **"!"** (gold) | "I need you" | They have a favor to ask; you can finish a favor step with them now (hand something over, report what you found, ask them the favor's question); or they want to thank you. |
| **"…"** (white) | "I've got something to tell you" | They have news, something odd they've seen, or a plan you made together has to move. At most once a day per person. |
| nothing | Just a chat | |

- "!" beats "…". You never see both.
- The basket, heart, purple "?" and gift parcel go away. **Mark draws one new "!" sign.** The "…" stays as it is.
- The wave stays only as a quick animation when you wave (F). It isn't a sign.
- Speech balloons with words stay. They are what people say as you pass; they don't need you.
- The label under the name says the sign in words, as now: "Bev Kowalski · has a favor to ask", "· has news for you", "· wants to thank you".
- **Fewer "…".** Small gossip (who did what for whom) no longer raises a sign; it comes out in an ordinary chat. A "…" goes up only for big news (a site you opened, a lost party found, a mystery), for something odd they saw, or for a plan that has to move.

## 2. One talk: what happens when you press X

Every talk is the same three beats:

1. **What they want you for (the sign), first.** No greeting or weather in front of it.
   - Favor to ask: "Ranger! Could I ask you something?" and the favor card (section 4).
   - Favor step ready: "Did you find out about the flood?" The row's first button is the step ("Tell Bev what Marge said").
   - Thank-you: their thanks, said once.
   - "…": all their news and odd things in one box, most important first (built in 0.10.35, not yet committed).
2. **Otherwise, a chat line.** The first talk of the day gets a real line in their voice. Later talks that day get a short "again" line ("Back again? Good."), as now.
3. **The row** (section 3).

If you're doing a favor for them, one line is added, once a day: "Any luck with that favor? Settle It." (built in 0.10.32).

Gone:
- "Anything else?" after a talk. There's nothing left over now, because everything is said at once.
- The hidden rule that talked through a sign before giving a gift (`sign_first`). It isn't needed once X never gives.

## 3. The row: four fixed slots

Under the talk box there's always the same row, left to right. A slot with nothing in it doesn't show.

| Slot | Button | Shows when |
|---|---|---|
| 1 | **The favor step** (highlighted), named exactly as on the clipboard: "Give Bev the stones", "Ask Marge about the flood", "Tell Bev the whole story" | You can move a favor or job on with this person now. |
| 2 | **Ask…** | Always. Opens their topics, with the newest and most useful first, and "Seen anything odd?" last. |
| 3 | **Give…** | You carry something they'd take as a gift. It opens your pack, filtered to what they'd take. |
| 4 | **Spend time** | Once a day, when they're free. Renames "Got a minute?". Invite and Tell move inside it: Spend time → *Walk together / Make a plan / Tell them about…* |
| | **Bye** | Always last. Esc also ends the talk. |

- At a shop counter there's one more button, **Shop**, in slot 1 (highlighted unless a favor step is waiting). X at the counter talks to the keeper like anywhere else. The separate shop list with "talk" inside it goes away.
- Agnes's Research goes inside Ask… as "Research something".
- At most five buttons. Usually you'll see three: Ask… / Give… / Bye.

## 4. Favors: one card, one way to say yes

All favors use the same **favor card**, however they come:

> **Settle It** · for Bev Kowalski
> "Agnes says the flood was '71. It was '72. Find out who's right. It's me."
> 1. Ask Marge about the flood
> 2. Ask the mayor about the flood
> 3. Tell Bev the whole story
> 4. Tell Agnes the whole story
> For your trouble: friendship with Bev and Agnes
> **[I'll do it]**  **[Not now]**

- **Asked in person:** the "!" sign and the card. If you say "Not now", they won't ask again for a week, as now.
- **The town board:** the same card. A note up there has its owner's name. Taking it is the same as being asked.
- **Letters:** the same card, read at the station desk.
- **One open favor per person**, as now. While you're doing one, that person shows no "!" for a new one. Today the basket stays hidden with nothing to say why.
- **The first favor from each person comes at 1 heart** instead of 2. That way the first week has favors and you meet the "!" early. Bigger favors stay at 3 and 6 hearts.
- When you take a favor: a toast, "New favor: Settle It · Ask Marge about the flood", and it's pinned top-left like a job (as now).
- **Asking-around steps** ("Ask Marge about the flood") put a "!" over Marge and are the first button in her row. You don't have to find the topic inside Ask….
- **Handing over** the item for a favor is the first button ("Give Bev the stones") whenever you carry it. Clicking an item on a person (C) no longer gives anything. Gifts only go through Give…, so nothing is ever given by accident.
- **When it's done:** if you finish a favor away from them, they get a "!" to thank you (it used to be a heart). If you finish it in front of them, the thanks is part of that talk.

## 5. Jobs from townsfolk

Park jobs that come from a townsperson (Lyle's "open the pond", Pip's lost-and-found, and the like) follow the favor rules above: the same card, the same "!", and the same first button for a step with that person. The clipboard stays the one list of everything you've agreed to.

## 6. First meeting: short and clear

1. They introduce themselves in one box: name, what they do, where you'll find them. Example: "I'm Bev. I run Gifts & Notions, so I hear everything. Mostly at the shop, ten to six."
2. **One** choice: what they'll call you (your first name, or Ranger). The personal question ("Do you hum?") moves to the second talk that day or later, so the first meeting is quick.
3. The first time ever, a tip: "Talk to anyone with X. A "!" means they need you; a "…" means they have news."
4. The row, as always.

A name on the town map shows once you've met them (as now).

## 7. People coming over, and waving

- **Only a "!" walks over.** Someone with a favor or a thank-you comes to you and calls "Ranger!". Someone with a "…" stays where they are. You go to them when you like.
- If you walk away from someone who came over, they go back to what they were doing. The "!" stays up (it's still true), and they won't walk over again that day.
- **Waving (F)** is kept as a friendly gesture: a balloon, a small friendship point once a day, and Pip still sprints over. Nobody waits for you after a wave.
- Friends still call "Morning, Ranger" in a balloon as you pass.

## 8. Teaching it

- The tip in 6.3, shown once.
- A **Townsfolk** page in the field guide (or the jobs clipboard) with the two signs and the five rules, so the player can look them up.
- The label under the name always says what the sign means.

## What stays

Friendship and hearts, gift tastes and birthdays, Spend time scenes, invitations and plans, the grapevine (it just shows up less often as a sign), the Gazette, Wren's and Bev's early news, Esme's readings, Hester's books, the town board, the clipboard and the favor reminders.

## Build order

1. **Signs:** two signs; "!" and "…" chosen as in section 1; fewer "…"; only "!" walks over. Needs Mark's "!" (a placeholder until it comes).
2. **One talk and the row:** sections 2 and 3; the Shop button at counters; X never gives; C no longer gives to people.
3. **Favor card:** section 4, for all four ways favors come; first favors at 1 heart.
4. **First meeting and teaching:** sections 6 and 8.

Each stage is a version with its own tests and a play-test note. The 0.10.35 work (everything said at once, odd before news) is the first piece of stage 2 and stays.

## Questions, with suggested answers

1. **Two signs, or keep the purple "?" for odd things as a third?** Suggested: two. Odd things are news too, and the player has already learned the "?".
2. **Should "…" (news) walk over too?** Suggested: no. Only "!" walks over, so the town doesn't chase you.
3. **First favors at 1 heart?** Suggested: yes, so the "!" turns up in the first week.
4. **Remove click-to-give (C on a person)?** Suggested: yes. Give… in the row is the only way, and nothing goes by accident. Leaving a gift on a friend's doorstep still uses C.
5. **The personal question at the first meeting: move it to a later talk, or drop it?** Suggested: move it to the second talk. The answers already feed their lines.
6. **"Spend time" with Invite and Tell inside it?** Suggested: yes. Fewer buttons that come and go.
7. **Art:** one "!" sign, 16×16, to match the others. Suggested: gold on the same white balloon as "…".
