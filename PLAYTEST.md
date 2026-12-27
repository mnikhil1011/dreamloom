# Playtest: 1.8 again, as a brand-new player (27 Dec 2026)

**Verdict: the first hour is now easy to follow, and the waits of the last
round are gone. What was left came later in the evening: a button that didn't
move the mission, and a loom hidden behind the theater. Each problem has its
own fix, #97 to #110.**

Played from an empty save to the first Dawn and one night away, on
`intuitive-1.8` (636ad38, then d06f322). Same way as before: by script on the
game's real screens in a test, so without sound and not on a phone.

## What works
- **Always a next thing.** The sixth loom, the seventh loom and the clock tower
  no longer take 4 to 8 minutes.
- **The Loomworks card** has one button like every other building.
- **Coming back in the morning**: the helpers hop in, the light counts up, one
  tap. After the first Dawn the theater still stands there. Lovely.
- **"in 3 min"** says more than two big numbers.

## Where it went wrong
Worst first.

| | What happened | Fix |
|---|---|---|
| 1 | "Make the Post a wonder, 50/60": the Post's only button says "Train Postmaster". I paid, the mission stayed at 50. Another one stood at 20/25 for five minutes. | #104 |
| 2 | "Hire a helper for loom six": there is no loom six. It stands behind the theater, and its price of 6.40M hangs on the theater's roof. | #102 |
| 3 | A wait of three minutes, no hand anywhere, while the theater was ready for a show worth a third of the mission. | #103 |
| 4 | I upgraded the Loomworks for its mission, and the "+/s" under my light didn't move. It leaves out the Loomworks, the Market and the buns: +149M/s shown, 443M/s made. | #108 |
| 5 | "All cosy! Rest well" can come while the hand still points at something to buy. | #97 |
| 6 | The wait for the Moon Gate is the longest of the evening, and the only one without a time. | #105 |
| 7 | "End the night?" says that looms and buildings start again. Not that the theater stays. | #106 |
| 8 | Every building stands at the left edge of its picture. | #98 |
| 9 | "Earn light to hire your first helper!": the bar jumps back from nearly full. | #99 |
| 10 | "Tap a worker": everywhere else they are helpers. | #101 |

## The night jar (came at the end of this round, 74698d8)
It works as planned: 8 hours and 20 hours away pay the same, the jar says
"Full!", and a night pays 16 to 42 % of the same hours played. The clock tower
and the Moon Tree still promised the old, bigger bonus (#107), and on a small
phone with large text the jar's line was cut (#109).

## Dream Street's second half and the Dream Diary (50345e5)
Read and tested, not played through: the last of these places comes after 18
Dawns. The diary's page is a lovely thing to come back to. One fault: a full
Tea House went on selling upgrades that change nothing (#110).

## Not there yet
- The clock tower doesn't show the real time.

## Smaller things, not fixed
- The mission's reward falls by itself when the fresh buns wear off.
- "Greet your first Dawn": the hand still points at a loom, not at the gate.
- "x1.00 → x1.05" on the Loomworks card doesn't say of what.

---

# Playtest: 1.8 as a brand-new player (25 Dec 2026)

**Verdict: a different game from 1.7.1. You can see what the workers do, and
there is one thing to do at a time. What was left: the hand and the mission
didn't always agree, and some words lagged behind the pictures. Each of those
has its own fix, #83 to #94.**

Played from an empty save for about 14 minutes of game time on the branch
`intuitive-1.8` (0a1530d), by script on the game's real screens in a test: so
without sound and not on a phone. A simulated player that only follows the
hand and the mission played on to 30 minutes.

![finger on the loading card, send dreams without any, hire them to do what, tap a worker with a picture of a house, two next steps, done without saying so, a page I liked](qa/playtest/sheet18.jpg)

## What works
- **You see the work.** The well-keeper carries buckets, Pip carries dreams,
  the Postmaster takes letters. This was the first point of the 1.7.1 list.
- **One card, one button**, with before and after ("2.16/s → 2.59/s").
- **One mission on top**, always there, with how far you are.
- **The theater, the fountain and the bakery** explain themselves. The page of
  a finished chapter makes you want the next.
- Three tabs instead of five at the start.

## Where I didn't know what to do, or what someone does
Worst first.

| | What happened | Fix |
|---|---|---|
| 1 | The hand said "buy" and the mission said "save up". I followed the hand and the mission's bar ran back from 514 to 329. | #83 |
| 2 | "Tap a worker" and "Catch the little stars": the hand sat on the Post's upgrade instead, off the screen. | #88 |
| 3 | "Send dreams, earn light!" with no dream to send, and nothing pointing at the loom. | #93 |
| 4 | A finished mission still read "Upgrade the loom". I upgraded it again. | #87 |
| 5 | Every helper "works without your taps"; the Helpers tab doesn't say what they do or what "Train" gives. | #89 |
| 6 | "Tap a worker" had a picture of a house. I tapped the house. | #90 |
| 7 | Six lessons in a row, 75 seconds, when the Loomworks opened, over a mission I could do. | #85 |
| 8 | Luma's first finger points at the loading card. | #94 |
| 9 | "Tap a helper to use the special move": tapping only cheered. | #84 |
| 10 | "Helpers spin a loom on their own", right after I had hired one. | #91 |
| 11 | Ask Luma gave another next step than the mission. | #92 |
| 12 | Tapping the well-keeper next to Luma opened Ask Luma (3 of 8 taps). | #86 |

## Always something to do?
Following only the hand and the mission (with #83): 28 missions in the first
11 minutes, never more than 2.5 minutes between two. After that it gets slow:

| Waiting for | Wait |
|---|---|
| the sixth loom | 4 min 12 s |
| the seventh loom | 7 min 48 s |
| the Moon Clock Tower | 4 min 6 s |

I tried 120 other rules for the hand; none helps. It is the prices, so that is
for the builder: cheaper there, or a small mission in between.

## Smaller things, not fixed
- The Loomworks card is still the old control panel ("x1.00 per round"), with
  no hand on the Polisher's row that the mission asks for.
- "Show me!" at the end of a chapter goes to the Bakery, the next mission is
  the Polisher.
- The purple "Rare dream ×" covers the building's sign and is never explained.
- Missions such as "20/25" don't show how much light is missing.
- The daily chest gives a card on day 1; cards are meant for day 3.
- Luma's close button still covers the end of her text.
- "A wish comes true every few minutes" has no countdown.

## The 1.7.1 list again
Of its ten points, 1, 2, 4, 5, 6 and 7 are solved, with the fixes above. 3
was fixed in #79. 8, 9 and 10 are much better: fewer words, tabs and numbers;
the Loomworks card is what remains.

## Top 5 suggestions
1. **Fill minutes 11 to 29**: the waits above are the only long ones left.
2. **Give the Loomworks the one-button card** of the other buildings.
3. **Take the ×-tag of the rare dream off the building's sign**, and say once
   what a rare dream is.
4. **Let a chapter's "Show me!" end at the next mission.**
5. **Watch someone who has never seen it play for ten minutes** on a phone,
   without helping. A script can't be surprised.

---

# Playtest: the 1.7.1 preview, and the first half hour as a new player (24 Dec 2026)

**Verdict: 1.7.1 is stable, and no crash came from the game's own code. But a
new player is lost: see the list below, which matters more than this page.**

The published preview, played by script on emulators with Android 7, 11, 14,
15, 16 and 17. Test builds have practice players and no Play Store.
Smoothness, sound, payments and messages from the server need a phone.

![reminder on 11, a stopped line, invite steps at larger text, the clan, faces that come late, the guide over the loading card](qa/playtest/sheet171.jpg)

## The 1.7.1 preview
- **Nightcaps:** the thin frame is gone on all six, on friends and on keepers
  (the friend's own page on 17 was still without its picture).
- **Stopped chat lines:** "No links, numbers or addresses here" and "You just
  said that" appear on top of the page.
- **Invite steps:** two by two, one by one with double-size text. All fits.
- **Practice clans:** Quiet Owls has 12, and 13 once you join.
- **Red dot on Clan:** comes with a request and goes once you look. It came
  back after every restart: #77.
- **"The Dream League ends soon":** came on 7, 11, 15, 16 and 17 in the morning
  of the last day. On 14 it was planned, but had not come 40 seconds after its
  time; Android may take up to an hour. Lost after a start without internet:
  #78.
- **"Tell me when the clan needs me"** can't show in a test build (no
  messages from a server there). A test covers it.
- **Practice league:** paid 8 for a mission, the page says 10. Only in test
  builds: #81.
- **Update from 1.6.7:** the town and its stars are kept on all six.
- **5,000 random touches:** no game crash on any version. On 14 the emulator
  itself hung the first time (Android's own screen stopped answering); the
  second run passed.

## Top 5 suggestions
1. **Show what each keeper does, one lesson at a time, and the next step:**
   points 1, 2 and 4 of the list below.
2. **Load the friends' faces before the page opens.** On Android 14 to 17 the
   first screenshot had empty places; on 17 a friend's page too.
3. **Let the guide wait for the town.** Luma's finger points at the card
   "Luma is lighting the lamps" while the town still loads.
4. **Move the close button off Luma's text.** It covers the end of the line.
5. **Mend the keepers' hats.** In the big picture a dark patch below the tip
   looks like a hole.

## New player confusion (1.7.1, for 1.8)

**Verdict: the game explains a lot and shows too little. After 28 minutes I
had earned 13,000 dreamlight and still couldn't point at my keepers.**

Played from a fresh save for about 28 minutes of game time, by script on the
game's real screens in a test, so without sound and not on a phone.

![just hired one, what do they do, one of seven lessons, a loom I could buy, a goal without words](qa/playtest/newplayer171.jpg)

Worst first:

1. **You can't see what a keeper does.** After the first hire (about minute 7)
   a tiny figure stands by the well and looks like the villagers. No name, and
   the well looks much the same as before. The Keepers tab says
   "Well-keeper, Moon Well" and "Pip, Flying Dreams Loom", not what they do;
   tapping the picture does nothing. The one line that explains it is at the
   bottom of the well's card. "Train" doesn't say what it gives. I couldn't
   find Pip on the map. *Idea: face and name over the building, the job in
   words ("Draws moonlight for you: +3 a second"), and the work visible.*
2. **Seven lessons in a row** after that hire, each dimming the screen, a few
   seconds apart: keepers, skills, helpers, missions, rare dreams, things that
   pop up, the shop. *Idea: one lesson when it is needed.*
3. **"Hire your first keeper!" right after hiring one**, with no Hire button
   there. Bug, #79.
4. **No clear next step.** From minute 13 the only goal was "Loomworks in
   40m": not what it is or why to want it. It looks like waiting but is money:
   it fell to 11m after a few upgrades, and "Lantern Workshop" went up from
   19m to 21m. *Idea: "Earn 7,600 more: opens the Loomworks, dreams get worth
   more", and a button to the best thing to buy now.*
5. **A second loom for 75, and nobody says so.** With 890 saved there was only
   a grey ghost house: no sign, price or arrow, and no entry in Upgrades.
6. **The Postmaster can be hired, silently.** The goal jumps to the next one.
7. **The chain can't be seen.** Moonlight, dreams and dreamlight are a tiny row
   of symbols. Tapping the full well changes nothing. 385 dreams waited and no
   pile was visible. After spinning, the big number still says 0.
8. **Words before meaning:** loom, dreamlight, keeper, helper, carrier, storey,
   Glimmerlings, moonstones, shards, Opening Night. "Get every window glowing
   by dawn" from the intro never comes back. Jokes stand where the explanation
   should be.
9. **Too much, too early:** five tabs, stars, the Journal with a red 1, info,
   settings and goals in the first minute. Dawn wants 29.9B, the Shop sells time
   warps. The pins on the buildings have symbols only.
10. **The cards read like a control panel:** "Draws 3.11 moonlight/s" (also when
    nobody draws), "The Dream Post is the slowest step", x1, x10, Max. What you
    get for your money is small and grey. The loom boost said x2 on the card and
    x3 in Upgrades (it is x3): #80.

Smaller things: Luma's close button covers the end of her text. Hints such as
"You spun a dream!" come a minute late. The same goal is shown twice at once.
"6 dreams sent" when there were 4.

---

# Playtest: Test build 1.6.5, 1.6.6 and the 1.7 preview (24 Dec 2026)

**Verdict: 1.6.6 is good. 1.7 is good with the fixes #67 to #75, which came
after the preview was published. No crash came from the game's own code.**

Played by script on emulators with Android 7, 11, 14, 15, 16 and 17, using
the published APKs and a late town. The 1.7 fixes were played in a build made
from the 1.7 branch. Test builds have no Play Store, so nothing could be
bought, and friends, clans and chat had practice players instead of the
server. Smoothness, sound, prices and payments still need a phone.

![the pass in its last days, the Journal in 1.6.5 and 1.6.6, the chat before and after the keyboard fix](qa/playtest/sheet166.jpg)

## 1.6.6
- **Last three days of the pass:** right on all six. With 3 days or more left
  the pass is for this season. Below that the page says "For the next season,
  which begins in …" above the prices, also when it stayed open in the
  background over that moment. A pass paid ahead is named, only what can still
  be bought is offered, and the next season began with the right passes.
- **Pictures:** in 1.6.5 the Journal opened with empty tiles on Android 11 and
  15, and "Skip 30 minutes" without its picture on 17. In 1.6.6 they were
  there in the first screenshot of the open page. The Journal on Android 16
  could not be compared: the tap missed in both builds. The pass opened with
  its pictures on five; on 15 a launcher message covered it.
- **Quick taps on an offer (#65):** quick taps no longer open Opening Night.
- **5,000 random touches:** no game crash on any version.

## 1.7
- **Update:** a 1.6.6 town keeps its progress.
- **Friends, gifts, visits, league, clans, chat:** work, also with double-size
  text, on a small screen and in airplane mode.
- **Safety (#67 to #72):** the age question comes before the room for everyone;
  under 16 that room stays shut and the clan has phrases and stickers only;
  report, block, delete the account and start anew work.
- **4,000 to 5,000 random touches** in the chat and friends pages: the game
  was still running on all six. One Android 14 emulator died in its first run
  and passed the second.

## Bugs found on the emulators, fixed and checked again on all six
- **The keyboard hid the chat's text box** and its send button. #73
- **An empty gap where the keyboard was** after leaving and coming back, seen
  once on Android 17. #74
- **Answers stood behind the open page:** "That message wasn't sent", "Friend
  request sent" and others were never seen. #75

## Seen, not the game's own code
- **Crash soon after a cold start** in the emulator's graphics driver: again
  on Android 7, and for the first time on Android 11 (1.6.5). Watch the crash
  reports from real phones.

## Top 5 suggestions
1. **Remove the thin frame around the nightcaps.** On Android 11 to 17 a fine
   line in the cap's colour runs around the hat, even across the face. The
   picture is clean; it comes from the tint in `HelperPortrait`. Try a colour
   matrix or tinted pictures. The keepers use the same portrait. Look at a
   real phone too.
2. **Say why a line was stopped.** "That message wasn't sent" leaves people
   guessing. "No links or addresses here" helps without teaching tricks.
3. **Tidy the invite steps.** The fourth stands alone under three; two by two
   fits. "They: 2x for 12 h" breaks before the "h".
4. **Make the practice clans add up.** The list says "12 of 30", and the
   clan then shows 3 members. Testers will take it for a bug.
5. **Shorten the practice note.** It takes two lines on every page; once, on
   the Friends page, is enough.

---

# Playtest: Test build 1.6.4 (24 Dec 2026)

**Verdict: good. The game did not crash or freeze in any run.**

Played by script on emulators with Android 7, 11, 14, 15, 16 and 17, using
the published APK and a late town (day 13). Test builds have no Play Store,
so prices show as "–" and nothing could be bought: what a purchase gives was
checked with saves that already own a pass, and with tests. Smoothness,
sound, real prices and real payments still need a phone and the Play Store.

![the pass without a purchase, both rows ready to take, What's next, the island packs, Opening Night, a free offer](qa/playtest/sheet164.jpg)

## The paid passes
The saves came out the same on all six versions.
- **Night Pass on step 8:** "Take all" gave the 8 gifts of the upper row.
- **Midnight Pass on step 8:** "Take all" gave the 16 gifts of both rows.
- **Season over, next one already paid:** the 16 gifts not yet taken arrived
  by themselves, and the new season began with its pass.
- **No pass:** both passes are shown with what they hold, the gifts are
  locked, and the town, sea, event and chest go on as before.
- **Late buyer and payment order:** eight orders of payments were tried in
  code; none was lost, and a late buyer gets every step already reached.
- **Card odds:** they stood below the prices, so on a small screen with large
  text they could be missed. Fixed in #64, which came after 1.6.4.

## The rest
- **Dawn blessing (#57, #60):** six quick taps with Remove ads paid once. "Not
  now" and airplane mode paid nothing; in airplane mode the offer stayed open.
- **Test ads:** one played and paid on Android 7 and 14. On 11, 15, 16 and 17
  the slow emulator got no ad in time; the game said "No ad right now, try
  later" and kept the offer.
- **Clock (#58):** 400 days ahead and back again; season, packs and event
  counted from the right day afterwards.
- **Daily chest:** after two missed days the streak went on, on all six. The
  day after that was only reached on Android 7 with 1.6.3 (40 stars, right);
  in this round the "Welcome back" card covered it.
- **Sea:** 30 minutes less took 30 minutes off, and "The same again" gave the
  same pearls again. On Android 14 the first was missed this time (an emulator
  pop-up was in the way); it worked there with 1.6.3.
- **Opening Night, What's next, island packs, star pack:** opened and read.
- **5,000 random touches** on each version, and 20 cold starts on Android 7
  and on 17: no crash. With 1.6.3 Android 7 crashed once, inside the
  emulator's own graphics driver.
- **#59** (the Dawn chorus number) and **#61** (the Android build) were not
  looked at apart: a test covers the first, and this APK is the second.

## Bug found
- **A quick extra tap on an offer opened Opening Night**, on all six versions.
  The strip shrank at once, so the next tap hit the button behind it. Fix:
  the pull request "Quick taps on an offer no longer open what lies behind".

## Top 5 suggestions
The first three are still open from the 1.6.2 round.
1. **Don't sell a pass that is about to end.** In the last three days of a
   season, let the payment count for the next one.
2. **Show the cards from "Take all".** It is the best moment of the pass and
   nothing is shown.
3. **Wait with "The same again"** until the haul is closed. On all versions
   the offer lies half hidden behind it.
4. **Load the pictures before the page opens.** On the newer Androids the
   Journal, the pass and "Skip 30 minutes" first opened with empty tiles.
   Emulators are slow, so look at a cheap phone first.
5. **Say long absences in days.** "Welcome back" said "959h 54m". "39 days"
   reads better.

---

# Playtest: Test build 1.6.2 (24 Dec 2026)

**Verdict: good. No crash and no freeze in any run.**

Played by script on Pixel 6 emulators with Android 11 and 16, using the
published APK: a real 1.5 town (day 13) that repairs the boat and sails for
the first time, and a late town with every layer open. The Stargarden, the
Dunes and the picture-card menus were looked at in rendered screenshots, not
played on a device. Emulators can't show smoothness, sound or touch feel, so
those still need a real phone.

![three dives, the Reef and the world map](qa/playtest/sheet162.jpg)

## What was tried
- **Painted dive:** all six layers, from the Shallows to the Sleeping Heart.
  Closing the game in the middle of a dive keeps what was found. A new day in
  the middle of a dive is fine.
- **Reef, Bell, Station, Finds:** opened and scrolled; the reef's gifts and
  prices are readable.
- **World map:** opened five times, and five trips between town and sea.
- **Rough use:** clock a month back with divers out, sideways, double-size
  text, a small screen, airplane mode, low memory, 5,000 random touches.
  Memory stayed under 200 MB.

## What felt great
- Each layer of the dive has its own light and its own creatures, and the
  Sleeping Heart is a real reward at the bottom.
- The world map shows at a glance what is ready, and "Go to what's ready"
  saves the search.
- The three islands look like three different places.

## Bugs found in the launch work on main
All fixed and merged: #56 wrong coin on the Dunes pack, #57 offers paid more
than once by quick taps, #58 seasons and offers stuck after a wrong clock,
#59 "more to go" too high with the Dawn chorus perk, #60 the Dawn blessing was
taken back at the next Dawn, #61 the Android build, #62 a second Night Pass
payment gave nothing. Details are in QA_REPORT.md, rows 69 to 75.

## Top 5 suggestions
1. **Don't sell a pass that is about to end.** The Night Pass can be bought
   on the last day of its season, for a few hours. In the last three days,
   let the payment count for the next season; since #62 the save can hold that.
2. **Show the cards from "Take all".** One gift taken by itself shows its
   card; "Take all" on the Night Pass shows nothing, so the best moment of
   the pass passes unseen.
3. **Wait with "The same again".** After a dive the offer already lies behind
   the haul, half covered. Show it when the haul is closed.
4. **Say something better than "brings 0% more".** Every new diver at the
   Station says it. Leave the line out until it is more than zero.
5. **Give the late Stargarden more air.** With every plot full, the small
   labels ("x13", "6h") lie on each other, on the flowers and off the screen
   edge. Show a label only on plots that are ripe or dry.

---

# Playtest: build 9823f8c (main, 22 Dec 2026)

Played as a first-time player: new install, tutorial, first night to the
first Dawn, a few minutes of night 2, then 3 hours away. Sources:
- **Emulator** (release APK, Pixel 6, API 34 and 26, QA device runs 3–4):
  the first minutes, every tab, small, tablet and large-font screens.
- **Scripted player in the real UI** (`test/qa/playtest_capture_test.dart`,
  real font and town art, fake clock), so the full first night fits in
  20 seconds. Screenshots are in `qa/playtest/`; rerun them with
  `CAPTURE_PLAYTEST=1 flutter test test/qa/playtest_capture_test.dart`.
  Device run 5 was blocked: GitHub Actions stopped starting jobs (a billing
  or spending-limit message on the repository's account).

Timeline of the scripted player (a greedy but not perfect player):
3 looms at about 1 min, 6 looms and 4 helpers at 21 min, all 8 looms at
about 60 min, first Dawn at **81 min** (+10 moonstones, +100%). The
simulator says the same: 3 looms 3.1 min, first helper 4.2 min, first
Dawn 79 min. **The pacing is on target.**

![first launch, tutorial, 21 min, Upgrades](qa/playtest/sheet1.jpg)
![Helpers, Shop, Dawn at 21 min, end of night 1](qa/playtest/sheet2.jpg)
![Dawn tab, after Dawn, night 2, back after 3 h](qa/playtest/sheet3.jpg)

## What felt great
- The town is lovely: a busy, soft night scene with lit windows,
  helpers and scaffolding that grows. It already looks like a real game.
- The tutorial banner with a progress bar ("Hire Pip… 0 / 1.00K") makes
  the goal clear.
- The dream request card ("Mallow asks for 23.4K sweet dreams, 6 minutes")
  is exactly the short goal the mid-game needed.
- The Dawn tab explains itself: "+10 moonstones, new bonus +100%", and the
  choice of town for the next night is shown up front.
- Morning Murmur lines are charming ("Pigeon dreams of a whole uneaten
  sandwich, weeps with joy").

## Ranked improvements (player's view)

1. **After the first Dawn, leaving the game pays nothing.** Dawn removes
   every helper, so a player who does Dawn and goes to bed comes back
   3 hours later to 0 dreamlight and no Welcome back (screenshot 12). This
   is the moment a new player is most likely to quit ("I lost everything").
   Fix ideas: the Dawn confirm says "Your helpers go home. Hire Pip again
   before you leave", or the first Dawn grants the Moon Tree's
   `startHelpers` perk for loom 1 for free.
2. **Step 1 of the tutorial didn't respond to taps on the card text**
   (fixed by PR #12, merged). On the emulator five minutes of tapping the
   words earned nothing, and that is where a real player would have quit.
   A pulsing ring on the icon in step 1 would make it impossible to miss.
3. **The rare-dream banner covers the town for the whole night.** "Rare
   dream: The lighthouse keeper's tea, 1 of 6" sat over the scene from
   minute 21 to the end of the night, on every tab. Show it for a few
   seconds, then collapse it to a small chip.
4. **The achievement badge climbs to 22 with no nudge**, and stars stay
   at 0 for the whole first night. Players won't find the rewards waiting
   in the trophy sheet. Pop "Achievement! +N stars" once, or pulse the
   trophy the first time.
5. **The shop shows "…" for every price, for ever, with no network** (or
   no Play Store), and the step-1 tutorial banner shows on Shop and Dawn,
   where it can't be done and covers the list on 320 dp phones. Show "Store
   unavailable, try again", and only show a tutorial step on the tab where
   it can be done.
6. **Floating text collides at the left edge**: "Output x2!" and "+$215M"
   overlap each other and are cut off by the screen edge on the Flying
   dreams card (screenshot 8). Anchor them inside the card.
7. **Big fonts and tablets:** at font scale 2.0 the loom cards wrap to
   4 lines and the list shows about one card. On a 10" tablet everything is
   tiny (shop text about 9 pt). See QA_REPORT finding 12.
8. **The API 26 emulator still showed the loading screen 8 s after a cold
   start.** Worth timing on a cheap real phone. If it's slow there too,
   show the town first and load the rest after.
9. **Daily chest pop-up**: in the test render the day rewards read "50"
   and "100" for 5★ and 10★ (Baloo 2 seems to have no ★ glyph). Check it on
   a phone. If the ★ falls back to another font or shows as a box, use the
   star icon as the top bar does.

## Top 5 for the builder
1. Don't let a Dawn followed by time away pay nothing (warn, or keep one helper).
2. A pulsing ring on the loom icon for tutorial step 1 (tap area fixed in #12).
3. Collapse the rare-dream banner after a few seconds.
4. Nudge achievement rewards (a toast or a pulse) so stars start flowing in night 1.
5. "Store unavailable" instead of "…", and tutorial steps only on the tab where they can be done.
