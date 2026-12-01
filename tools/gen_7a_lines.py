"""Writes the Phase 7a content tables from the lines below:
data/content/wellbeing_lines.json and data/content/weekly_quotes.json.

The lines follow docs/Phase 7 Voice Guide.md. Every line is a draft
("draft": true) for the designer to sample. Lines are keyed by kind and
slot; the game picks one that hasn't shown in two game weeks, or stays
quiet.

Run: python -I tools/gen_7a_lines.py
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# kind -> slot -> lines. Slots are joined to the kind with a dot.
LINES = {
    # One line on waking, second person, by the face.
    "morning": {
        "bright": [
            "You wake before the alarm, and the day looks good from here.",
            "The light through the window is the color of honey. You feel ready for anything.",
            "You stretch, and nothing creaks. A good sign.",
            "You're humming before your boots are on.",
            "You take the porch steps two at a time.",
            "Even the coffee tastes better than usual.",
            "The day has that clean, rinsed feeling. So do you.",
            "You catch yourself whistling at the kettle.",
            "Up with the birds, and not even grumpy about it.",
            "Some mornings just fit. This is one.",
            "You feel like you could walk to the far ridge before lunch.",
            "Your hat goes on at a jaunty angle all by itself.",
        ],
        "content": [
            "A good night's sleep. The kettle's already calling.",
            "You feel steady this morning, like the lake before the wind gets up.",
            "Nothing special about this morning, and that's fine by you.",
            "The stove ticks, the kettle hums. An ordinary good morning.",
            "You lace your boots without hurrying.",
            "A plain sort of morning. You like those.",
            "The day's waiting outside, patient as a dog.",
            "Coffee, boots, hat. The usual order of things.",
            "You wake easy, and lie there a moment just because you can.",
            "The window's gone pale gold. Time to see what's out there.",
            "Somewhere a woodpecker has already started work. You can catch up.",
            "You feel about right. Not every day needs to be more than that.",
        ],
        "okay": [
            "You're up. Coffee first, then the world.",
            "Not your best morning, not your worst.",
            "The day can't decide what it wants yet. Neither can you.",
            "You find one sock straight away. The other takes longer.",
            "A middling sort of morning. The coffee will help.",
            "You blink at the window for a while before it blinks back.",
            "The kettle takes its time. So do you.",
            "You get there. Slowly, but you get there.",
            "One boot on, a pause, then the other.",
            "The morning's a bit gray round the edges.",
        ],
        "tired": [
            "You feel a bit flat this morning.",
            "Your boots feel heavier than they did last week.",
            "You lie there a minute longer than usual, listening to the stove tick.",
            "The coffee works, eventually.",
            "You yawn at the kettle. It doesn't yawn back.",
            "Your shoulders are still carrying yesterday.",
            "Getting your hat on feels like a small project.",
            "The bed makes a good case for staying put.",
            "You stand at the window a while before the day lets you in.",
            "Everything's a little slower this morning, you included.",
        ],
        "low": [
            "Getting up takes longer than it should.",
            "The morning feels gray, whatever the sky says.",
            "You'd rather stay under the blanket today. Maybe go easy.",
            "The kettle boils and you watch it, not quite ready to move.",
            "It's one of those mornings. They pass.",
            "You sit on the edge of the bed for a long while.",
            "The quiet in the station feels very big this morning.",
            "You make the coffee strong. It's that kind of day.",
            "Even the birds sound far away.",
            "A heavy sort of morning. Go gently.",
        ],
    },
    # When one thread stands out, its line instead.
    "morning_thread": {
        "body.low": [
            "You woke up stiff and foggy. Maybe head home earlier tonight.",
            "Your back has a few things to say about the last few days.",
            "Your stomach growls before you're fully awake.",
            "Your legs feel like they walked somewhere without you.",
            "Everything aches a little. Nothing in particular, just everything.",
            "You're running on porridge and stubbornness.",
        ],
        "body.bright": [
            "Your legs feel like they could walk to the far ridge and back.",
            "You feel strong this morning, wood-splitting strong.",
            "You slept like a stone and woke like a sparrow.",
            "There's a spring in your step before you've even stepped.",
            "Well fed, well slept, well everything.",
            "You feel solid as a fence post this morning.",
        ],
        "mind.low": [
            "Your head's still full of yesterday's to-do list.",
            "Your thoughts keep wandering back to the clipboard.",
            "It's hard to think past the next job this morning.",
            "Your head feels like a drawer that won't quite close.",
            "You can't remember when you last looked at the sky properly.",
            "The days have been running together lately.",
        ],
        "mind.bright": [
            "Your thoughts feel clear and quiet, like after rain.",
            "Your head's as clear as the lake on a still day.",
            "You notice the frost patterns on the window, every one.",
            "Your mind's rested and curious this morning.",
            "Everything looks sharper this morning, the trees especially.",
            "You feel unhurried, all the way down.",
        ],
        "heart.low": [
            "The station feels very quiet lately.",
            "You catch yourself talking to the kettle.",
            "It's been a while since anyone said your name out loud.",
            "You set out one mug, and notice it.",
            "The radio's the only voice you've heard in a while.",
            "You wonder what everyone in Humdrum is up to.",
        ],
        "heart.bright": [
            "You're still smiling about supper with {friend}.",
            "You wake with a bit of last night's laughter still in you.",
            "You think of the town and feel lucky to know it.",
            "Someone's joke is still rattling round your head.",
            "You feel warm, and not just from the stove.",
            "The station feels like part of something bigger this morning.",
        ],
    },
    # Fresh focus, after a real break.
    "fresh": {
        "any": [
            "You feel sharp this morning, like the day off sharpened you.",
            "Rested and itching to get started.",
            "Your hands are ready for work before your boots are on.",
            "You feel like you could fix three bridges before lunch.",
            "The break did its job. Now you can do yours.",
            "Back at it, and glad to be.",
            "Your head's clear and the tools feel light.",
            "You look at the clipboard and actually want to start.",
        ],
    },
    # Warning lines before a possible slow day (stage two uses them).
    "warning": {
        "any": [
            "You've been running on empty a few days now.",
            "Something in you is asking for a quieter day soon.",
            "You feel worn thin, like an old map.",
            "A quiet day soon would go down well.",
        ],
    },
    # The check-in page, first person, by thread and what happened.
    "checkin": {
        "body.sleep_good": [
            "Slept well most nights. It shows.",
            "Good nights lately. The bed and I are friends again.",
            "Proper sleep this week. Everything works better.",
        ],
        "body.sleep_poor": [
            "Late nights are catching up with me.",
            "Not much sleep lately. My eyes feel sandy.",
            "Haven't had a real night's sleep in a while.",
            "That wasn't really sleep, out there. My back agrees.",
        ],
        "body.regular": [
            "Bed at the same time most nights. It suits me.",
            "Turning in at a decent hour lately. Feels good.",
        ],
        "body.meals_good": [
            "Eating properly this week. Hot food does wonders.",
            "Three square meals most days. Who knew.",
            "Good food lately. I can feel it in my legs.",
        ],
        "body.meals_missed": [
            "Haven't had a proper meal since {day}.",
            "Didn't stop for lunch much this week.",
            "Lunch at three again.",
            "I've been eating like a raccoon lately. Odd hours, odd things.",
            "Beans from the tin, standing up, again.",
        ],
        "body.walked": [
            "Lots of walking this week. My legs know it, in a good way.",
            "Covered a lot of ground lately. Feels right.",
            "My boots have been busy. So have I.",
        ],
        "body.sat_around": [
            "Mostly sat around in town. A walk wouldn't hurt.",
            "Not much moving about lately. My knees are getting ideas.",
        ],
        "body.cold": [
            "Been cold through more than once this week.",
            "Can't quite get warm lately. The stove's working overtime.",
        ],
        "body.fair": [
            "Body's ticking along. No complaints.",
            "Feeling about as sturdy as usual.",
            "Nothing hurts much. That counts.",
        ],
        "mind.day_off": [
            "The day off felt like a real day off.",
            "Took my day off and did nothing useful. Perfect.",
            "A whole day without the clipboard. My head thanks me.",
        ],
        "mind.no_day_off": [
            "Haven't stopped all week. My head's buzzing.",
            "Can't remember my last day off.",
            "Every day's been a work day lately.",
        ],
        "mind.long_days": [
            "Long days lately. The clipboard follows me to bed.",
            "Working till dark most days. I keep forgetting to look up.",
        ],
        "mind.nature": [
            "That afternoon by the {place} did me good.",
            "Took the slow way home and watched the light change.",
            "Some time out there with nothing to do. Just right.",
            "Stopped a while and listened to the trees. Should do that more.",
        ],
        "mind.no_nature": [
            "I keep forgetting to look up.",
            "Out in the park all day and hardly saw it.",
        ],
        "mind.fair": [
            "Head's clear enough. Things are ticking along.",
            "Nothing much on my mind. That's nice, actually.",
            "Steady in the head lately.",
        ],
        "heart.friends": [
            "Saw a lot of {friend} this week. Lucky me.",
            "Good company lately. The town feels like home.",
            "Plenty of talk this week. My face hurts from smiling.",
        ],
        "heart.friend_meal": [
            "Supper with {friend} this week. Lucky me.",
            "Shared a meal with {friend}. Best part of the week.",
            "Ate with friends. Food tastes better that way.",
        ],
        "heart.festival": [
            "The {festival} was wonderful. I'm glad I went.",
            "The whole town at the {festival}. What a day.",
        ],
        "heart.quiet": [
            "It's been a while since I talked to anyone who wasn't a visitor.",
            "Quiet week. The radio's been my best company.",
            "Haven't been into town much lately.",
        ],
        "heart.missing": [
            "Haven't seen {friend} in a week. I should stop by.",
            "Wonder how {friend} is getting on.",
        ],
        "heart.fair": [
            "Getting along with folks fine.",
            "A few good chats this week. Enough to go on.",
            "The town's friendly. That helps.",
        ],
    },
    # Which way things are heading.
    "trend": {
        "up": [
            "Things have been getting better this week.",
            "Better than last week, which is something.",
            "Things are looking up lately.",
            "On the mend, I think.",
        ],
        "steady": [
            "Pretty steady lately.",
            "Holding about level. Fair enough.",
            "Much the same as last week. That's alright.",
            "Even keel, more or less.",
        ],
        "down": [
            "I've been running a bit low lately. Maybe a quiet evening?",
            "Things have been slipping a little this week.",
            "Not quite myself lately.",
            "A bit worn down this week.",
        ],
    },
    # A gentle look ahead, only when something is slipping.
    "ahead": {
        "meals": [
            "If I keep skipping supper, I'll feel it by the weekend.",
            "A proper hot meal soon wouldn't go amiss.",
            "Maybe I'll stop for lunch tomorrow, sit down and everything.",
        ],
        "sleep": [
            "A few more nights like these and I'll be dragging.",
            "An early night soon would do me good.",
            "My bed's been lonely. Maybe tonight.",
        ],
        "people": [
            "I'd like to see a friendly face before the week's out.",
            "Maybe I'll head into town for supper.",
            "Humdrum's only down the road.",
        ],
        "rest": [
            "A day off soon would go down well.",
            "The clipboard can wait a day. Probably.",
            "Maybe a quiet day by the water this week.",
        ],
    },
    # Waking, by where the ranger slept.
    "wake_place": {
        "own": [
            "Your own bed. Nothing beats it.",
            "You wake in your own bed, the quilt just so.",
            "The station's quilt. Best sleep in the park.",
            "Home bed, home pillow, home dent in the mattress.",
        ],
        "cabin": [
            "The cabin was snug all night.",
            "A borrowed bed, but a good one.",
            "The cabin creaked all night, the way old cabins do. You slept anyway.",
            "Warm walls and a roof. That's all a ranger needs.",
        ],
        "bedroll": [
            "A good night under the stars. The ground was kinder than expected.",
            "You wake to birdsong and a pine cone under your hip.",
            "The fire's down to embers, and the morning smells of smoke and pine.",
            "A fair night out. The stars kept you company.",
        ],
        "bedroll_poor": [
            "A cold, damp night in the bedroll. You're glad of the coffee.",
            "Rain found its way into the bedroll. Of course it did.",
            "Not the best night out. Your boots are still damp.",
            "The ground was hard and the night was long.",
        ],
    },
    # After collapsing.
    "collapse": {
        "any": [
            "You woke up stiff and foggy. Maybe head home earlier tonight.",
            "That wasn't really sleep. Your back has opinions about it.",
            "You came to in a borrowed bed, feeling like a wrung-out sock.",
            "Not your finest night. Tonight can be better.",
            "Everything aches, and your hat's somewhere under you.",
        ],
    },
    # Finishing a proper meal (A full life only; sometimes silent).
    "meal": {
        "breakfast": [
            "Porridge and coffee on the porch. A good start.",
            "Breakfast, hot and on time. The day can begin.",
            "You eat at the window and watch the light come up.",
            "A proper breakfast. The trail can wait ten minutes.",
        ],
        "hot": [
            "{meal}, still hot. Exactly right.",
            "{meal}, and a second helping of quiet.",
            "Warm all the way down.",
            "You scrape the bowl clean.",
        ],
        "outdoors": [
            "Lunch on a log with a view of the park. Best table there is.",
            "A packed lunch tastes better after a long climb.",
            "You eat with your boots off and your face in the sun.",
            "Lunch with the chipmunks. They want the crusts.",
        ],
        "town": [
            "The diner's pie is as good as everyone says.",
            "Somebody else did the cooking. Wonderful.",
            "You eat slowly, listening to the town go by.",
        ],
        "friend": [
            "Supper with {friend}. You stayed long after the plates were empty.",
            "{friend} tells a story with their mouth full. You laugh anyway.",
            "Good food, better company.",
        ],
        "plain": [
            "Not fancy, but it'll do the job.",
            "That hit the spot.",
            "Food. Good.",
            "You eat standing at the counter. It still counts.",
        ],
    },
    # The weekly page's look back, second person, only what went well.
    "lookback": {
        "suppers": [
            "You had supper with friends and slept well most nights.",
            "Suppers with friends, more than once. That's a good week.",
        ],
        "slept": [
            "A week of early nights. It suited you.",
            "You slept well most nights last week.",
            "Your bed saw a lot of you last week, in the best way.",
        ],
        "day_off": [
            "You took your day off and actually rested. That's harder than it sounds.",
            "A proper day off last week. The park managed fine.",
            "You let the clipboard rest a day. So did you.",
        ],
        "walks": [
            "Long walks and fresh air most days.",
            "You covered a lot of the park last week, and saw some of it too.",
        ],
        "meals": [
            "You ate well most days last week.",
            "Hot meals, most days. Your legs noticed.",
        ],
        "people": [
            "You saw plenty of {friend} last week.",
            "Good company last week. Humdrum's glad of you.",
        ],
        "festival": [
            "The {festival} was the best part of the week, and you were there for all of it.",
            "You were at the {festival}. That's what the week will be remembered for.",
        ],
        "nature": [
            "That time by the water was a good idea.",
            "You found time to look up last week.",
        ],
        "mixed": [
            "Busy, but you still found an evening for yourself.",
            "Not every day went to plan, but {day} was a good one.",
            "Some ups, some downs, and a few good suppers.",
        ],
        "hard": [
            "A busy week. This one could be gentler.",
            "Last week asked a lot of you. Here's a fresh one.",
            "Some weeks are like that. This one's new.",
        ],
    },
    # The day off: notes, the gate, turning back.
    "day_off": {
        "staff_note": [
            "A note on the table: \"We've got this, enjoy your day.\"",
            "Staff left a note: \"Park's covered. Go do nothing.\"",
            "A note under the mug: \"Day off, boss. We mean it.\"",
            "The staff have it in hand. Today's yours.",
        ],
        "closed_note": [
            "Your day off. The park's closed today, and the gate says so.",
            "No visitors today. The sign's up on the gate, and the park's resting too.",
            "A day off. The park can mind itself for once.",
            "The CLOSED TODAY sign is up. Nobody's expecting you anywhere.",
        ],
        "turn_back": [
            "It's your day off. The park can wait till tomorrow.",
            "The trail will still be there tomorrow.",
            "Not today. Today's yours.",
            "You stop at the edge of the meadow. Work can wait.",
            "The woods will keep. Home's the other way.",
            "You turn round. It's a day off, after all.",
        ],
        "no_work": [
            "Not today. It's your day off.",
            "That can wait till tomorrow.",
            "Your tools are taking the day off too.",
        ],
        "wake_away": [
            "Your day off, and you're out in the park. Time to wander home.",
            "No work today. The walk home can be slow.",
            "Day off. You pack up the bedroll and head home the long way, or the short way.",
        ],
    },
    # The face dropped: a nudge toward the check-in page.
    "nudge": {
        "any": [
            "Maybe I should check in with myself.",
            "Might be worth a look at the journal.",
            "Time for a quiet moment with the journal, maybe.",
        ],
    },
}

# Public-domain writers, and a few words from the game's own world.
# unlock: "" (always) or a condition the game checks.
QUOTES = [
    # spring
    ("spring", "To me every hour of the light and dark is a miracle.", "Walt Whitman", ""),
    ("spring", "Come forth into the light of things, / Let Nature be your teacher.", "William Wordsworth", ""),
    ("spring", "If we had no winter, the spring would not be so pleasant.", "Anne Bradstreet", ""),
    ("spring", "Hope is the thing with feathers / That perches in the soul.", "Emily Dickinson", ""),
    ("spring", "Heaven is under our feet as well as over our heads.", "Henry David Thoreau", ""),
    ("spring", "To the attentive eye, each moment of the year has its own beauty.", "Ralph Waldo Emerson", ""),
    ("spring", "I go to nature to be soothed and healed, and to have my senses put in order.", "John Burroughs", ""),
    # summer
    ("summer", "In every walk with nature one receives far more than he seeks.", "John Muir", ""),
    ("summer", "The mountains are calling and I must go.", "John Muir", ""),
    ("summer", "A lake is the landscape's most beautiful and expressive feature. It is earth's eye.", "Henry David Thoreau", ""),
    ("summer", "To make a prairie it takes a clover and one bee, / One clover, and a bee, / And revery.", "Emily Dickinson", ""),
    ("summer", "Now I see the secret of the making of the best persons, it is to grow in the open air and to eat and sleep with the earth.", "Walt Whitman", ""),
    ("summer", "I believe a leaf of grass is no less than the journey-work of the stars.", "Walt Whitman", ""),
    # autumn
    ("autumn", "Season of mists and mellow fruitfulness.", "John Keats", ""),
    ("autumn", "October is the month for painted leaves.", "Henry David Thoreau", ""),
    ("autumn", "Delicious autumn! My very soul is wedded to it.", "George Eliot", ""),
    ("autumn", "Loss is nothing else but change, and change is Nature's delight.", "Marcus Aurelius", ""),
    ("autumn", "As long as you live, keep learning how to live.", "Seneca", ""),
    ("autumn", "Nature always wears the colors of the spirit.", "Ralph Waldo Emerson", ""),
    # winter
    ("winter", "If Winter comes, can Spring be far behind?", "Percy Bysshe Shelley", ""),
    ("winter", "The woods are lovely, dark and deep, / But I have promises to keep.", "Robert Frost", ""),
    ("winter", "Live in each season as it passes; breathe the air, drink the drink, taste the fruit.", "Henry David Thoreau", ""),
    ("winter", "Very little is needed to make a happy life.", "Marcus Aurelius", ""),
    ("winter", "We suffer more often in imagination than in reality.", "Seneca", ""),
    ("winter", "We need the tonic of wildness.", "Henry David Thoreau", ""),
    ("winter", "Forever is composed of nows.", "Emily Dickinson", ""),
    # the game's own world, any season, once the town is known
    ("any", "Leave the trail a little better than you found it. That goes for you, too.", "The Chief", "town_open"),
    ("any", "My father always said: leave every campsite better than you found it.", "Dad, as I remember it", "town_open"),
    ("any", "Mom always said a cup of tea fixes most things, and the rest can wait till morning.", "Mom, as I remember it", "town_open"),
    ("any", "Rangers who rest are rangers who last.", "The Chief", "town_open"),
]


def main():
    # Phase 7b's lines join these (tools/lines_7b.py).
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import lines_7b
    for kind, slots in lines_7b.LINES.items():
        LINES.setdefault(kind, {}).update(slots)
    # Phase 7c's (tools/lines_7c.py): the surprises are marked spoiler, and
    # never go in the designer's sample sheets.
    import lines_7c
    for kind, slots in lines_7c.LINES.items():
        LINES.setdefault(kind, {}).update(slots)
    LINES["drift"].update(lines_7c.MORE_DRIFT)
    spoiler = {}
    for kind, slots in lines_7c.LINES_SPOILER.items():
        LINES.setdefault(kind, {}).update(slots)
        spoiler[kind] = True
    rows = []
    for kind, slots in LINES.items():
        for slot, lines in slots.items():
            for i, text in enumerate(lines):
                r = {"id": "%s.%s.%d" % (kind, slot, i + 1), "kind": kind, "slot": slot, "text": text, "draft": True}
                if kind in spoiler:
                    r["spoiler"] = True
                rows.append(r)
    out = {"note": "Phase 7 lines (docs/Phase 7 Voice Guide.md): kind and slot pick where a line shows. Drafts by the lab, for the designer to sample. Written by tools/gen_7a_lines.py.", "rows": rows}
    with open(os.path.join(ROOT, "data", "content", "wellbeing_lines.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(out, f, indent=1, ensure_ascii=False)
        f.write("\n")
    qrows = []
    for i, (season, text, by, unlock) in enumerate(QUOTES):
        qrows.append({"id": "quote_%02d" % (i + 1), "season": season, "text": text, "by": by, "unlock": unlock})
    # Family sayings, after the first letter from home (Phase 7c).
    for i, (by, text) in enumerate(lines_7c.FAMILY_SAYINGS):
        qrows.append({"id": "family_%02d" % (i + 1), "season": "any", "text": text, "by": by, "unlock": "family"})
    q = {"note": "The weekly page's quotes: public-domain writers by season, and words from the game's world once unlocked. Never repeated within a year. Written by tools/gen_7a_lines.py.", "rows": qrows}
    with open(os.path.join(ROOT, "data", "content", "weekly_quotes.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(q, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print("wrote %d lines and %d quotes" % (len(rows), len(qrows)))


if __name__ == "__main__":
    main()
