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
