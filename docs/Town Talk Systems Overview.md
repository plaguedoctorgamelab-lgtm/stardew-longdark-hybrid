# Strange Ranger: Town Talk Systems Overview

8 December 2026 · written for a fresh look at the problem. It describes what is there and where it conflicts. It proposes no solution.

## Why this document

Talking to townsfolk has had eleven builds of fixes in four days (0.10.27 to 0.10.38), and play testing says it is getting worse, not better. The latest reports:

- **#146, #147:** a "..." sign over Bev. Pressing X gave news, never the favor she seemed to promise. Then the sign never came down.
- **After 0.10.38:** Bev had "..." again and talked about a cat that no one had mentioned, while standing on the street.
- **#148, #149:** in the grocery, X at the counter started a first meeting with Dot, who gave the cubby key. The player took her to be Agnes, the old lady from the historical society.
- **#150:** "I could not help Hester." The favor can't be finished at all right now.

The town's talk is made of three specs, built one on top of the other, plus later patches and other features that add their own lines. This overview lays them out side by side.

## The three systems

### 1. Talking and Favors (spec by Mark; built 0.10.11 to 0.10.13, 3 Dec)

The foundation. Its goal: the town should feel like neighbors, not errands.

- **Meeting people:**
  - Wave (F) from half a screen away; the person stops and waits about 20 minutes.
  - People with something to say show a head sign and walk over to you: speech bubble (news), basket (a favor to ask), heart (thanks or a gift), "?" (something odd).
  - Friends wave first.
  - The mayor's welcome at the gate, and the Who's Who.
  - Introductions: name, then a small question, then a welcome token (the cubby key is Dot's).
- **Talking:** a menu of six: Chat (with a quick reply), Ask about… (topics in the notebook), Tell about… (park stories), Give…, Spend time with…, Invite….
- **The grapevine:** news spreads person to person over days. What each person knows is tracked. Rumor circles narrow on the map. There's the Gazette and the Humdrum Hour.
- **Slow time:**
  - Spend time is a scene in beats with four ways to respond, held in each person's best setting.
  - Invitations: supper, a walk, a park trip. Postcards.
- **Favors:**
  - Take it or Leave it. One open favor per person. Three kinds: errand, asking around, company.
  - Company favors finish only through Spend time, an invitation or a park trip.
  - Rule 3: "No favor can become impossible."
- **The weird:** odd things people have seen, on a "?" sign.

### 2. Town Engine (spec by Mark; built 0.10.22, 5 Dec)

New machinery under system 1, written after play-test failures (a supper booked at a closed restaurant, a map marker pointing at a closed shop).

- **One owner for every fact:** a town ledger owns events, favor progress, plans, waits, what each person knows, and talk history.
- **One answer to "where is this person now":** it drives bodies, the map, notes, the Who's Who and shop hours. Shops open only when their keeper is in.
- **Plans** hold their place and person. When a plan can't happen, the person tells you to your face and offers another day.
- **Choosing what to say:**
  - Lines are picked by rules: candidates, then conditions, then the most specific, then no repeats, then a safe fallback.
  - People only say what they know.
  - Lines that mention a time, weather, place or person must carry a matching condition.
- **The sign promise:** the first line delivers what the sign showed.
- **One thing per conversation:**
  - Each person keeps a queue: plan change, thanks or gift, favor ask, news, odd.
  - A talk delivers only the top item. Then you choose "Anything else?" or "See you later."
- **Checks:** a content checker, a live guard, a two-week town simulation, and a flag key.

### 3. Dialog Rework (spec by Mark; built 0.10.27, 6 Dec)

A new way of presenting system 1's talk, aiming for "Stardew: one press, they talk, you're done".

- **They speak first.** No menu opens on X.
- **The opening line is chosen by priority:** first meeting, then head sign, then a waiting favor step, then the first chat today, then a short "again" line.
- **A row of three choices at most:** a favor action (highlighted), Ask… (three lines), then one "situational" choice (Tell / Got a minute? / Invite) or Bye. Answers return to the row.
- **Replies** have two answers, the light one highlighted.
- **One real chat a day.** Later talks get a short line.
- **Gifts** are given by holding the item and pressing X.
- **Balloons** float over heads: people coming over call your name in a balloon, waves are answered in balloons, and there is overheard chatter between townsfolk.

## The layers on top (lab builds, 7 to 8 Dec)

| Build | What changed | Why |
| --- | --- | --- |
| 0.10.29 | Talk fixes (tracker) | Play-test reports |
| 0.10.32 | Favor reminders; nobody gossips to a person about themselves | #146: Bev's "..." hid that her favor was already open |
| 0.10.33 | News: one piece a day, then the sign comes down | #147: the "..." never came down |
| 0.10.34 | A one-time tip explaining the signs | "How on earth is the player to know that" |
| 0.10.35 | **Overrides Town Engine:** a sign means "everything comes out at once", not one thing per conversation | The sign kept switching between "..." and "?" |
| 0.10.36 | Townsfolk Talk Spec (lab, approved) | The whole thing was confusing |
| 0.10.37 | Mark's "!" sign art | |
| 0.10.38 | Simple Talk: most of systems 1 to 3 switched off behind one setting (`talk.simple`) | Still confusing (the cat) |

**Townsfolk Talk Spec (0.10.36):**

- Two signs: "!" (they need you) and "..." (news, odd or a plan). Only "!" walks over.
- X only talks; it never gives. C on a person gives nothing and says to use Give….
- A fixed row: favor step, Shop (at a counter), Ask…, Give…, Spend time (with walk, plan and tell inside), Bye.
- Favors shown as a card with "I'll do it" / "Not now". The first favor comes at 1 heart.
- A shorter first meeting, with "You'll usually find X at Y"; the personal question waits until a later day.
- Waves earn friendship and nobody waits after one.
- X at a shop counter talks to the keeper.

**Simple Talk (0.10.38), behind the switch:**

- Only "!", and only for favors.
- One thing said a day, in this order: favor ask, thanks, favor reminder, big news, ordinary chat.
- Row: favor step, Shop, Give…, Bye (plus Agnes's Research).
- Switched off: odd things, the news queue, Ask…, Spend time, invitations, waves, walking over, chatter, and the later question.

So the game now holds three specs' worth of rules. Two of them have been overruled by later layers, and most of it sits behind a switch that is currently on.

## How a talk actually runs today (code path)

Pressing X on a townsperson goes through one function in `game_session.gd`, `_talk_to`. It branches as follows:

1. **The counter.** If the ranger is at a shop counter, the talk goes to the keeper (since 0.10.36). Moose & Beaver staff and an absent keeper are exceptions.
2. **Not met yet:** the first-meeting path (`_chat`):
   - who they are, and where to find them;
   - the Dot cubby key (First Days);
   - the name choice;
   - the welcome token, the first-ever sign tip, then their welcome.
3. **Simple Talk on:** `_simple_chat`, one line, then the short row.
4. **Simple Talk off:**
   - a plan that must move (Town Engine) comes first;
   - then a plan for here and now (Spend time);
   - else, if they've already talked today, `_again`, which may still drain their queue;
   - else `_chat`.

**The full `_chat` gathers its text from about twenty sources.** Each source was added by a different spec or patch, and each has its own rule for when it speaks:

- **Greeting and chat line:**
  - the greeting (Phase 4 `people`);
  - the day's chat line (`town.talk`), with an optional quick reply;
  - the ranger's name rule (Phase 7c: "Ranger" or the first name).
- **Thanks and Phase 7 extras:**
  - thanks lines (`people.on_talk`);
  - pastime moments, and gift tips when the Heart is bright (Phase 7).
- **Favors:**
  - a favor note that came down, and "another favor waiting";
  - the favor ask itself;
  - the favor reminder (0.10.32).
- **News and the grapevine:**
  - news (the grapevine, once a day);
  - a memory line (the grapevine).
- **Plans and Spend time:** missed-plan lines and postcard lines.
- **The weird:**
  - Gus's weird line;
  - every odd thing they've seen (`talking.odd_lines`, 0.10.35).
- **Hester and Books:**
  - Hester's gossip;
  - Agnes's research folder;
  - Hester's errands;
  - borrowed books going back.
- **First meeting only:** the cubby key and "where to find me".
- **Special people:**
  - Esme's reading offer;
  - Gord, who goes to the creature system;
  - Moose & Beaver staff, who have their own talk.

After the line, `after_talk` decides the next step. It checks, in this order:

1. a plan-move choice;
2. a Spend time beat;
3. "See you then";
4. an invitation OK;
5. the intro steps, the welcome and the tip;
6. the later question;
7. the quick reply;
8. the favor card;
9. Esme's reading;
10. the row;
11. "Anything else?".

## Where talk state lives

The Town Engine's rule is "one owner for every fact". Today the state of a single conversation is spread across at least nine places:

| Place | What it holds |
| --- | --- |
| `ledger` (Town Engine) | The per-person queue (plan, thanks, favor, odd, news, small), and plans that must move |
| `meeting` | Signs, thanks pending, last talk, waits, who is coming over, who came today, "later", waves, wave days, the intro in progress, welcome due, the later question |
| `talking` | News, who heard what, news told today, odd things, topics, rumors, flags (the sign tip) |
| `convo` (Dialog Rework) | The current conversation, chatted today, used choices, the counter, balloons, overheard chatter |
| `favors` | Offers, open favors, the one-per-person rule, cards |
| `slow` | Spend time, plans, invitations, postcards |
| `game_session` | `favor_offer`, `_pending_reply`, `_more_person`, `_move_choice`, `_spend_choice`, `_inv_choice`, `_later_choice`, `_favor_reminded`, `_met_day`, `_counter_next`, `_reading_offer` |
| `town` | Friendship points, met, gifts known, the line picker |
| `quill`, `archive`, `weird`, `people`, `pastimes`, `wellbeing`, `year`, `creatures` | Their own talk extras |

## Conflicts

Each conflict below is stated with where it comes from and what the player sees.

### A. Three different answers to "what does one talk deliver?"

| Rule | Says |
| --- | --- |
| Talking and Favors | Talking opens a choice of six; Chat is three beats at most |
| Town Engine | One thing per conversation, then "Anything else?" |
| Dialog Rework | They speak first, then a row; one real chat a day |
| 0.10.35 | A sign means everything comes out at once |
| Simple Talk | One thing a day |

The code still contains all of these, chosen by branches and the switch. The Town Engine's queue is still filled and drained by the non-simple path. "Anything else?" (`_offer_more`) is still reachable.

### B. Signs: what they mean has changed five times

Talking and Favors had four signs: bubble, basket, heart and "?". The Town Engine and the patches added more (a gift parcel, a plan sign). At their peak, seven kinds of picture could show over heads. Then 0.10.36 cut it to two, and 0.10.38 to one.

- **Sign versus first line.** The sign is worked out by one function (`meeting.sign_reason`). The first line is assembled by a different one (`_chat` / `_again` / `_simple_chat`), with a different order of priority. When the two orders disagree, the sign promises one thing and the talk delivers another. That's what happened in #146 and #147.
- **Whose news.** News comes from the grapevine (system 1). Whether it raises a sign has been changed three times: all news, then big news only, then none.

### C. Lines without their context

The Town Engine requires every line that mentions a place to carry a place condition. The "odd things" lines (system 1's weird) don't. Some are written for inside a shop ("A grey cat nobody owns is curled on a chair here"). Since 0.10.35 they are played in any talk, anywhere. That's the cat on the street.

### D. Favors depend on talk features that later layers removed

The favor steps in data (47 favors) are:

- 30 "talk to" steps with a topic (Ask about);
- 29 "give to" steps;
- 4 "spend" steps (Spend time);
- 3 "trip" steps (a park trip, started from an invitation);
- a few others.

Talking and Favors made company favors finish only through Spend time or an invitation. Simple Talk switched Spend time and invitations off, but the favors still need them. So 7 favors can't be finished right now:

- Rosa's Sunday Supper;
- Teo's First Listener;
- Esme's Cards at Dusk;
- Hester's Delivery (#150);
- Marge's Old Route;
- Pip's Ranger Test;
- Sol's Edge of It.

That breaks Talking and Favors rule 3, "no favor can become impossible". The "talk to with a topic" steps survive only because the favor action surfaces them in the row.

### E. Giving: four rules in a row

1. Talking and Favors: Give… in the menu.
2. Dialog Rework: hold the item and press X.
3. 0.10.36: X never gives; Give… is in the row.
4. C on a person: a message saying to use Give….

In #150 the player pressed C on Hester and was told "To give Hester something, talk to them (X) and choose Give…". The favor they were trying to do wasn't a giving favor at all.

### F. Counters, keepers and first meetings collide

- **Keepers.** The Town Engine opens a shop only when its keeper is in. Dot keeps both the post office and the Corner Grocery.
- **Counters.** Since 0.10.36, X at a counter talks to the keeper. So the first meeting can happen at a counter, in a shop that isn't the keeper's main role. That's #148 and #149: the postmistress's introduction ("Letters, parcels, stamps…") and the post office cubby key, given in the grocery.
- **Portraits.** Dot's portrait looks very like Agnes's: both are grey-haired older women in glasses. So the player believed the wrong person had the shop.

### G. Closing time cuts across favors

- **Opening hours.** The Town Engine opens shops from their keepers' hours, so a keeper sees you out at closing ("Hester sees you to the door: it's getting late", #150).
- **Never fail silently.** Its rule says that if something can't happen, a person should say so and offer another way.
- **The conflict.** Nothing in the closing path checks whether an open favor with that person needs the ranger there now. It doesn't tell the player when the step can be done instead.

### H. First meetings are assembled from five features

1. Talking and Favors' introduction: name, then a question, then a token.
2. First Days' cubby key.
3. The mayor's welcome at the gate.
4. 0.10.36's "where to find me" and the question moved to a later day.
5. The 0.10.34/0.10.36 sign tip.

Plus portraits and a Who's Who entry. Each has its own state: `meet.intro`, `welcome_due`, `ask_later`, `_met_day`, `tokens`, `whos_who`, and `talking.flags`. When they're cut short (walking away, the cancel key), each has its own "finish quietly" rule.

### I. People coming to you versus never being interrupted

- **Coming over.** Talking and Favors: people with a sign walk over. Dialog Rework: they call in a balloon and wait for you to press X.
- **Who comes.** 0.10.36: only "!" comes. 0.10.38: nobody comes.
- **Leftover state.** The waits, "later" and arrivals state is still kept and saved.
- **Balloons.** Balloons from waves, greetings, "busy" and chatter share the space over heads with the signs.

### J. Friendship has many sources with different limits

Chat (once a day), waves (0.10.36: once a day; 0.10.38: off), Spend time, gifts, introductions, stories told, favors, and invitations. The player is told none of these limits except through the How to talk page, which has been rewritten twice.

### K. Teaching the player has been chasing the rules

Each layer added explanation:

- the sign tip (0.10.34, reworded 0.10.36 and 0.10.38);
- words under the name;
- the How to talk page (0.10.36, rewritten 0.10.38).

The play tests say a new player still can't tell what is going on.

### L. Tests lock in every layer

About 880 automated tests. Many check behavior from systems 1 to 3 that later layers overruled. Each new layer has had to edit older tests or switch Simple Talk off inside them. Tests pass while play testing fails: they prove each layer does what its spec said, not that the whole thing makes sense to a player.

## What each spec promised that still matters

- **Talking and Favors:**
  - never chase anyone;
  - nothing is ever lost;
  - choose, don't receive;
  - one favor per person;
  - no favor can become impossible;
  - no guilt.
- **Town Engine:**
  - one owner for every fact;
  - people only say what they know;
  - a sign is a promise;
  - nothing fails silently;
  - a missing remark beats a wrong one;
  - not confusing.
- **Dialog Rework:**
  - they speak first;
  - three choices at most;
  - the work comes first;
  - pressing on is always fine;
  - never start over;
  - leaving costs nothing;
  - one real chat a day.
- **Townsfolk Talk Spec and Simple Talk:**
  - X only talks;
  - one sign for "they need you";
  - favors as one card;
  - a short row.

## Files

| Area | File |
| --- | --- |
| The talk entry, first line, after-line steps | `scripts/game/game_session.gd` (`_talk_to`, `_chat`, `_again`, `_simple_chat`, `after_talk`, `answer_row`, `cancel_talk`) |
| Signs, waves, coming over, introductions | `scripts/town/meeting.gd` |
| Grapevine, news, odd things, topics, rumors | `scripts/town/talking.gd` |
| The conversation, row, balloons, chatter | `scripts/town/convo.gd` |
| Queue and plans (Town Engine) | `scripts/town/ledger.gd` |
| Favors, offers, cards | `scripts/town/favors.gd`, `data/content/town_favors.json` |
| Spend time, invitations | `scripts/town/slow_time.gd` |
| Friendship, chat lines | `scripts/town/town.gd` |
| Signs drawn | `scripts/town/town_view.gd` |
| Specs | `docs/Talking and Favors Spec.md`, `docs/Town Engine Spec.md`, `docs/Dialog Rework Spec.md`, `docs/Townsfolk Talk Spec.md` |
| Switch | `data/tuning/tuning.json` `talk.simple` (set by `tools/gen_simple_talk.py`) |
