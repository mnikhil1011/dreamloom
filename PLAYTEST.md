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
