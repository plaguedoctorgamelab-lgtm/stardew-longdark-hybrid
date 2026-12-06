# Strange Ranger: Dialog Rework Spec

Dec 6, 2026 · @Mark

Talking to someone should feel like Stardew: one press, they talk, and you're done in a press or two. This spec reworks how conversations play. It keeps everything the Talking and Favors Spec built underneath (topics, favors, hearts, Spend time, the grapevine) and changes only how it's presented.

## Goal and scope

Today talking opens a menu of six choices (Chat, Ask about, Tell about, Give, Spend time with, Invite). Several open a second list, and every choice ends the conversation, so you start over to do the next thing. It's thorough, and it's overwhelming.

After this work, talking is quick and clean. You right-click, they speak, and one more press ends it. Anything more you want is one press away, never more than three choices at once, and you never have to start a conversation over.

The scene that proves it: the ranger walks down Main Street on a foggy morning. Right-click Bev: she says the fog makes her bones ache and asks if the ranger feels it too. One press picks the easy answer, a second press picks Bye. Teo is next, and his keys are in the pack. Right-click, he says hello, and "Teo, I found your keys!" sits highlighted at the top of the row. One press. Wren calls "Ranger!" from the Percolator door, and her news is the first thing she says. Five people in under a minute, and none of it felt like a menu.

**Done when:** you can greet everyone on Main Street without thinking about the controls. You never start a conversation over. You never see more than three choices. The play test says talking is the easiest thing in town.

**In this spec:** the talk box and the row; Ask about trimmed to three lines; two-answer replies with a default; one real chat a day; gifts by holding; Spend time asked as a question; invitations tightened; people who come to you; floating balloons for quick lines; introductions in the new box; overheard chatter.

**Not in this spec:** new content, new townsfolk, or changes to favors, topics, hearts, the grapevine or rumors. Those stay as the Talking and Favors Spec sets them. Where this tab and that spec disagree about how talking plays, this tab wins.

### Design rules

- **They speak first.** A right-click never opens a menu. The person says something before any choice appears.
- **Three choices at most.** No list anywhere in talking shows more than three choices, except the notebook's Topics page, which you go to on purpose.
- **The work comes first.** A favor or job step is first in the row and highlighted.
- **Pressing on is always fine.** Something is always highlighted, and picking it is never wrong.
- **Never start over.** Answers bring you back to the row. Only Bye, the cancel key or walking away ends a conversation.
- **Leaving costs nothing.** Ending a conversation at any point loses nothing and offends no one.
- **Context, not menus.** What you hold and what they want decide what happens. Weather and time of day come up in their lines, never as choices.
- **One real chat a day.** After that, a short line. The town can't be farmed by clicking.

## How a conversation goes

Every conversation, on the street, in a shop, at a counter or in a doorway, runs the same way, through the one talk path the Talking and Favors Spec set up.

1. **Right-click** someone within reach. If a giftable item is selected, that's a gift instead (see Gifts).
2. **They speak.** The portrait box opens with their opening line.
3. **Maybe a reply.** Sometimes they ask something, and you pick one of two answers.
4. **The row.** Up to three choices. Pick one, and you come back to the row afterward.
5. **Bye**, the cancel key, or walking away ends it.

### The talk box

The portrait box stays, because it gives a conversation its weight. It shows less at each moment:

- The portrait, their name, and their row of drawn hearts in the corner, as the Talking and Favors Spec sets.
- One line of speech at a time. A line is at most about two short sentences; longer things are split into several lines.
- Text types out quickly. A press finishes the line at once; the next press shows the next line.
- Nothing else: no labels, no counts, no hint text.

### Their opening line

What they say first, in priority order:

| When | They open with |
| --- | --- |
| First meeting | The introduction (see Introductions) |
| They have a head sign | What the sign is for: the news, the favor ask, the thank-you or the odd thing |
| A favor step is waiting with them | Their part of it, briefly, then the favor action in the row |
| First talk today | Today's chat line, drawn from weather, season, time of day, park progress, grapevine news, what they remember about the ranger, and what they're doing |
| Already talked today | A short "again" line (see Once a day) |

Weather and time of day are never choices. They come up in what people say, the way real people open a conversation: Rosa in the rain says something about the rain.

### The row

After their line (and any reply), the row appears under the box. It never holds more than three choices, in this order:

1. **A favor or job action**, when there is one. It's highlighted, so one press does it.
2. **Ask about…**, always.
3. **One situational choice, or Bye.**

When there's no favor action, Bye is highlighted instead. When a favor action and a situational choice both show, Bye isn't in the row; the cancel key or walking away still ends the conversation.

**Favor and job actions** are anything that moves a favor or job forward with this person:

| Situation | The action |
| --- | --- |
| You carry their favor item | "Teo, I found your keys!" |
| A favor step says to ask them something | "Ask about the bridge" (plays the favor's own exchange straight away, no list) |
| An asking-around favor is ready to report | "Here's what I found out" |
| They're asking you a favor in person | "I'll see what I can do" (highlighted) and "Not now" fill the row instead of the usual choices |

Only one favor action shows at a time. With one open favor per person, there's rarely more than one; if there is, handing over an item comes first.

**The situational choice** is the single best of these, or nothing:

| Choice | Shows when | Priority |
| --- | --- | --- |
| Tell them about… | The ranger has a fresh story this person cares about ("Tell Sol about the aurora") | 1 |
| Got a minute? | You haven't spent time with them today | 2 |
| Invite… | 2 hearts or more, and they're off work or nearly | 3 |

The priorities are content data, so the play test can change them.

**No restarting.** After an Ask about answer, a story, or a favor step, the row comes back. Choices that are used up drop out (Got a minute? after a Spend time, a story already told). A gift, a finished Spend time, an invitation that was made, or Bye ends the conversation.

### Ask about…

Ask about opens a short list of three lines, never more:

1. **The best topic for this person right now.** A waiting favor topic, highlighted. Otherwise, the topic this person has the most to say about that the ranger hasn't asked them yet. Otherwise, the newest topic they have anything on.
2. **"Seen anything odd lately?"** The reliable way into the weird.
3. **"Something else…"** Opens the notebook's Topics page to pick any topic, for when you're digging into a mystery.

The answer plays in the box, and then you're back at the row. "How are you?" and "What's good around here?" are gone. The daily chat is the "how are you", and the lab folds the "what's good" answers into chat lines. Everything else about asking stays as the Talking and Favors Spec sets it: each person's own take, stories that don't agree, rumors on the map, no limit, and a kind line when asked the same topic twice in a day.

### Replies

When someone asks the ranger something mid-chat, there are two answers, never three. The warmer, easygoing one is first and highlighted, so pressing on picks it. It's always light ("Ha, not yet"), so pressing through never commits the ranger to anything big. There's no timer, and no answer is wrong. As before, the player picks what the ranger says, never how they feel, and people remember the answer.

### Once a day

- **The first talk of the day is the real chat:** their line for today, maybe a reply, then the row. It counts for friendship once, as now.
- **Every later talk that day is short:** one "again" line in their voice ("Back already?", "Still here, Ranger", "Forget something?"), then straight to the row, so you can still ask, hand something over or say bye.
- A head sign or a new favor step still gets its own opening line, whatever the time of day.

This keeps the day's chat special, and it tells the player plainly that there's nothing more to get from someone today. Spam-clicking the town gives nothing.

## Around the conversation

### Gifts

"Give…" leaves talking entirely. Gifts work the Stardew way.

- Select a giftable item in the hotbar. Near a townsperson, a small gift icon shows over their head.
- Right-click, and they take it. Their reaction plays in the box, and the conversation ends there.
- With nothing giftable selected, right-click is just talking.
- Tools and favor items never count as gifts. With a favor item selected, right-click opens the conversation with the favor action highlighted in the row, so Teo's keys are never handed over as a present by accident.
- A gift doesn't use up the day's chat. Right-click again with nothing giftable selected, and you get today's real chat.
- Gift limits and how much each person likes a gift stay as Phase 4 and the Talking and Favors Spec set them.

### Spend time

Spend time is asked as a question, then turns into the vignette.

- "Got a minute?" sits in the row like any other choice.
- **If they're free,** they answer in the box ("Sure, walk with me"). Then the box fades and the scene fades in: the still picture, its moving touch, the clock running faster. There's no menu between the question and the scene.
- **If they're busy,** they name a time and place in the box ("Come by after close, I'll put the kettle on"), with "See you then" highlighted and "Another time" beside it. Accepting puts it on the calendar.
- **Inside the scene,** each beat offers two ways to respond, not four. The beat chooses which two fit (from listen, ask more, share something of your own, lighten it up). The one this person warms to most is first and highlighted. Depths, best settings, what each depth gives, friendship, and skipping to the result all stay as the Talking and Favors Spec sets them.

### Invitations

- Picking "Invite…" brings up at most three activities that suit this person and today (supper at Casa Luna, a walk by Dusk Creek, the bench at dusk, a park trip from 6 hearts).
- Once you pick one, they suggest the time themselves: "Thursday? I close early." "Sounds good" is highlighted, with "Another day" beside it.
- The calendar, the morning reminder, missed plans met kindly, and park trips all stay as before.

### People coming to you

The head signs and the rules about never interrupting stay as the Talking and Favors Spec sets them. What changes is how they get your attention:

- They walk up, stop nearby, and call "Ranger!" (or your first name, if they're close) in a floating balloon.
- **The box never opens by itself.** It opens only when you right-click them.
- What they came to say is their opening line, so nothing has to be dug for.
- If you walk off, they say "Later, then" in a balloon, and the sign stays up the rest of the day.

### Floating balloons

Quick lines float in small speech balloons over the speaker's head, out in the world. The box is kept for real conversations.

| Balloon | When |
| --- | --- |
| Wave answers | They answer a wave in character ("Be right with you!") |
| Passing hellos | Friends greet the ranger as they pass |
| Calls | "Ranger!" when they come to you; "Later, then" when you walk off |
| Overheard chatter | Two or three townsfolk in the same place talk among themselves when the ranger is nearby |

- A balloon holds one short line and fades after a few seconds. It never asks for a press and never stops the ranger.
- **Overheard chatter** is a short exchange of two to four balloon lines between people standing together: at the Percolator counter, on the square's bench, outside the post office. It plays when the ranger comes within a few tiles, at most once per group per hour. It draws on the same things chat does: weather, the grapevine, the park's progress. Anything that touches a mystery is in the spoiler file, as usual.
- Balloon text follows the graphics rules: drawn at full resolution, in the game's text font.

### Introductions

First meetings keep everything the Talking and Favors Spec designed, played in the new box with the same rules:

1. They say who they are and what they do.
2. They ask the ranger's name: two choices, the first name (highlighted) or "Ranger".
3. They ask their one small question: two answers instead of three, the light one highlighted. They remember the answer.
4. Their last line hands over the welcome token, with the usual pick-up pop.
5. Then the row, so a first meeting ends like every other chat.

That's three or four presses for a whole introduction. Mayor Pruitt's welcome and the Who's Who stay as they are; Esme still knows the ranger's name already.

## What changes from the Talking and Favors Spec

| Talking and Favors Spec | Now |
| --- | --- |
| Talking opens a menu of six: Chat, Ask about, Tell about, Give, Spend time with, Invite | They speak first, then a row of at most three |
| Each choice ends the conversation | Answers return to the row; only Bye, a gift, a scene, an invitation made, the cancel key or walking away ends it |
| Give… in the menu | Gifts by holding the item and right-clicking; favor items through the highlighted favor action |
| Tell about… shown whenever there's something to tell | The single freshest story this person cares about, in the situational slot |
| Spend time with… always in the menu | "Got a minute?" in the situational slot; a yes fades into the vignette |
| Spend time beats offer four ways to respond | Two per beat, the person's favorite highlighted |
| Invite… picks what and when | Pick from up to three activities; they suggest the time |
| Three questions always in Ask about | Three lines: best topic, "Seen anything odd lately?", "Something else…" |
| Chat replies of two choices | Two answers, the light one highlighted and picked by pressing on |
| Every talk plays a chat | One real chat a day, then a short line |
| Introduction questions with two or three answers | Always two, one highlighted |
| People who come to you say the ranger's name | They call in a balloon and wait; the box opens only on your right-click |
| Wave answers and greetings | Shown as floating balloons |

**Unchanged:** topics and the Topics page, rumors that narrow, the grapevine and memory, hearts and how they're drawn, favors and the one-per-person rule, Take it or Leave it, Spend time depths and best settings, park trips, postcards, the Gazette, the Humdrum Hour, park visitors' hi and a question, and the weird.

## Data and tuning

Everything is content data and every number is in the tuning file, as usual. The rework is mostly presentation, so most existing tables stay as they are.

### Content tables

| Table | Holds |
| --- | --- |
| opening\_priority | The order for choosing an opening line (first meeting, head sign, favor step, first talk today, again) |
| row\_choices | Each situational choice, when it shows, and its priority |
| again\_lines | Per person: short second-talk lines, with conditions (time of day, weather, where they are) |
| balloon\_lines | Per person: wave answers, passing hellos, calls ("Ranger!", "Later, then") |
| overheard\_chatter | Groups of two or three people, the places they gather, conditions, and two to four lines each; spoiler-marked rows for anything touching a mystery |
| chat\_lines (extended) | Each optional reply's two answers, with the light one marked as the default |
| spend\_time (extended) | Per beat: which two responses it offers |
| invitations (extended) | Per person and day: which activities they'd suggest first |
| introductions (extended) | Their question's two answers, with the default marked |

The "What's good around here?" answers are folded into chat\_lines by the lab; "How are you?" lines become chat lines too. Nothing is thrown away.

### Tuning values

| Value | Start | Notes |
| --- | --- | --- |
| Choices in the row | 3 at most | Never raised |
| Lines in Ask about | 3 | Never raised |
| Answers in a reply | 2 |  |
| Responses per Spend time beat | 2 |  |
| Activities offered in Invite | 3 at most |  |
| Talk reach | About 1.5 tiles | As now |
| Gift icon reach | About 1.5 tiles | Same as talk reach |
| Text speed | About 60 characters a second | A press finishes the line at once |
| Longest line in the box | About 90 characters | Longer text splits into lines |
| Balloon length | About 30 characters |  |
| Balloon time on screen | 3 seconds, plus a little per word |  |
| Overheard chatter reach | About 6 tiles |  |
| Overheard chatter repeat | Once per group per game hour |  |
| "Ranger!" wait | The rest of the day | The sign stays; they don't follow |
| Friendship | As the Talking and Favors Spec | Chat once a day; again lines give nothing |

## Build order

Four stages. Each is playable on its own and ends with a short designer play test. Working before polish, as always. Stage four can slip without leaving anything half-done.

1. **The box and the row.** Right-click opens with their line; the trimmed box; the row of three with favor actions first and highlighted, Bye as the default otherwise; answers returning to the row; the cancel key; two-answer replies with a default; one real chat a day and again lines. Gate: Mark greets five people in a row without thinking about the controls, and never starts a conversation over.
2. **Asking and slow time.** Ask about's three lines; the situational slot (Tell, Got a minute?, Invite) and its priorities; Spend time asked as a question and fading into the vignette; two responses per beat; invitations from three activities. Gate: does asking someone something still feel like talking to them? Does a Spend time start without a menu?
3. **Gifts and getting your attention.** Gifts by holding, with the gift icon; favor items never gifted; floating balloons for waves, hellos and calls; people who come to you and wait; introductions in the new box. Gate: no accidental gifts, and nothing ever pops up in Mark's face.
4. **Overheard chatter.** Groups talking among themselves in balloons, from overheard\_chatter. Gate: did Mark stop to listen to someone else's conversation?

Each stage's status email includes screenshots, the 30-line sample sheet, and no spoilers.

## Art

Very little is new, and the lab builds with placeholders.

| Piece | Notes |
| --- | --- |
| Speech balloon | Small, cream with a one-pixel dark outline and a tail; stretches to fit a short line; drawn by the lab to the palette |
| Call balloon | The same balloon with a small bounce, for "Ranger!" |
| Gift icon | A tiny wrapped parcel over a person's head, 8 by 8, in the warm accents |
| Row highlight | A simple marker on the highlighted choice, matching the existing talk box |
| Fade into the vignette | Done in code with the existing vignettes; no new art |

No art request tab is needed; the lab draws these in the style of the existing menus.

## Automated tests

| Area | Must be true |
| --- | --- |
| They speak first | Every right-click on a townsperson, with nothing giftable selected, opens with a line before any choice |
| Three at most | No row, Ask about list, reply, Spend time beat or Invite list ever shows more than three choices |
| Always a default | Every row, list and reply has exactly one highlighted choice |
| Favor first | Whenever a favor action exists for that person, it's first and highlighted |
| No restarting | After an Ask about answer, a story or a favor step, the row returns |
| Leaving | The cancel key ends a conversation at any point, and nothing is lost or counted twice |
| Once a day | Friendship from chat counts once a day; later talks play an again line and give nothing |
| Gifts | A giftable item gifts; tools and favor items never do; a gift never uses up the day's chat |
| No pop-ups | The box never opens unless the ranger right-clicked |
| Spend time | "Got a minute?" with a free person always leads into the vignette with no menu between |
| Balloons | Never need a press, never stop the ranger, and always fit the length limit |
| Overheard chatter | Never repeats for a group within the tuned time; spoiler rows never show in sample sheets |
| Favors | Every favor still finishes and pays through the new row, in both ways to play, on a day off and not, with a full pack |
| One way to talk | Street, shop, counter and doorway behave the same |

## Play checklist

- Did you ever have to start a conversation over? When?
- Did you ever see a list that felt like too much?
- Could you greet someone in two presses?
- When you had a favor item, was the hand-over right there?
- Did pressing straight through ever pick something you didn't want?
- Did the second talk of the day feel right, or like being brushed off?
- Did you give a gift by accident?
- Did "Got a minute?" slide nicely into the scene?
- Did anyone's call ("Ranger!") feel pushy?
- Did you stop to listen to people talking among themselves?
- Did anything you used to be able to do in conversation go missing?
- Write down any moment talking felt like a menu.
