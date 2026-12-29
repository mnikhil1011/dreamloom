# QA report

Running list of findings from the QA pass (code review, emulator bug hunt,
tests). Each fix lives on its own `qa/...` branch with a failing test, the
fix, and a pull request. Severity: **High** = players lose progress or
money; **Medium** = wrong reward / wasted ad / broken feature in a
realistic case; **Low** = edge case or polish.

Baseline (main @ 2c6173c): format, analyze and all 353 tests green.

## Round 1 (2026-12-21)

| # | Severity | Area | Finding | Status |
|---|---|---|---|---|
| 0 | **Critical** | Release build | **The release APK crashes at start-up on every cold start** (API 34 emulator): `Unable to get provider androidx.startup.InitializationProvider: Failed to create an instance of androidx.work.impl.WorkDatabase`. WorkManager (from the ads SDK) builds its Room database by reflection; R8 full mode strips the constructor. Debug-mode device tests can't see it. Store bundles and the "Test APK" builds use the same R8 settings. | Found independently by the builder and fixed on main in b29fff6 (with the `apk-smoke` workflow on API 24/30/34); my duplicate #9 was closed |
| 1 | High | Save / offline | Leaving or being killed with **Welcome back** open loses the whole absence: `lastSeenMs` moves to now while the earnings live only in memory. 1 h away → 0 after reopen. | Fixed in #1 (`qa/fix-welcome-back-lost-on-kill`) |
| 2 | High | Purchases | A **starter pack paid while the app was closed** (slow UPI payment, or app died before granting) comes back through restore unacknowledged and only sets the owned flag: 0 of 150 stars, no 12 h boost, then acknowledged so Play won't refund. | Fixed in #2 (`qa/fix-unacknowledged-restore`) |
| 3 | High | Purchases | `restorePurchases()` reports purchases **still waiting for payment** as restored, so Remove ads / Golden loom were granted for free on the next launch. | Fixed in #3 (`qa/fix-pending-restore-granted`, stacked on #2) |
| 4 | Medium | Ads / rapid taps | No guard against a second rewarded ad: double tap on Collect x2 shows **two ads**; Collect tapped while the x2 ad loads pays x1 then plays an ad that **pays nothing**; two ad buttons → two ads. | Fixed in #4 (`qa/fix-double-ad-on-rapid-taps`) |
| 5 | Medium | Invites / offline | First Dawn reached **offline** is marked reported but never sent: offline Functions calls return an error map, not null, so `reportFirstDawn` counted as success. Inviter never gets credit. | Fixed in #5 (`qa/fix-first-dawn-report-offline`) |
| 6 | Low | Ads / lifecycle | If the Collect x2 ad keeps the app away > 60 s, the returning report is merged into the open one; the ad's x2 is then dropped ("already collected") and the pop-up stays. Earnings aren't lost. | Fixed in #7 (`qa/fix-x2-dropped-after-long-ad`, stacked on #4) |
| 7 | Low | Save | If loading fails completely (every file unreadable, or the save folder can't be read), a fresh game is saved at once and the next saves rotate the unreadable files away, so nothing is left to recover by hand. Consider moving unreadable files to `save.json.corrupt-<time>` first. | Open |
| 8 | Low | Save | `deleteSave` can race the 30 s autosave: an autosave of the old town during `deleteAll` writes it back, and it ends up in `save.json.bak`. | Fixed in #8 (`qa/fix-delete-save-race`) |
| 10 | Medium | Share / crash rate | A double tap on **Share** (Friends) makes share_plus throw `Share callback error` for the second call; the uncaught error is sent to Crashlytics as **fatal**, inflating the crash rate the release rules watch. | Fixed in #10 (`qa/fix-double-share-tap`), merged |
| 11 | Low | Performance | New town art: the cached ground image is keyed on the widget size, and the town's height animates (46% ↔ 22%) for 250 ms on every tab switch, so the ground is re-rasterised (`toImageSync`, full width) on each animation frame. Likely jank on low-end phones during tab switches. Suggest keying on width/dpr only, or caching at the tall size and clipping. Builder's area, not changed. | Open (reported) |
| 12 | Low | Layout | At font scale 1.6–2.0 on a 360 dp phone the tutorial banner grows to ~4 lines and, with the town at 46% of the height, the list shows about one card; the nav label "Upgrades" is cut to "Upgrade". Playable, but cramped. | Open (reported) |
| 13 | Medium | Save / content | After the content engine: the save written while Welcome back is open credited only dreamlight, so a kill before Collect lost the offline part of **commission and rare-dream progress**. The save now uses `Engine.collectOffline`. | Fixed in #11 (`qa/fix-welcome-back-save-content`), merged |
| 14 | **High** (first minutes) | Tutorial / input | Device run 3: step 1 says "Tap Flying dreams to spin your first dream." and the card reads "tap to spin", but **only the 56 dp icon** spins. Five minutes of tapping the card's name and text on the emulator earned **0** and the tutorial stayed on step 1. A real first-time player would likely quit here. | PR #12 (`qa/fix-loom-card-tap-area`) |
| 15 | Medium | Commissions | `accept()` regenerated the offer from the current board, so after buying a new loom an offer for one loom became a **commission for a different loom** (and card reward) when accepted. | PR #13 (`qa/fix-commission-accept-loom`) |
| 16 | Medium (latent) | Events | Once an ended event was settled, `EventRules.tick` returned early and **never joined the next event**. It hits every player who joined the Lantern Festival, as soon as a second event is added. | PR #14 (`qa/fix-event-next-join`) |
| 17 | Low | Shop / offline | With no network (or no Play Store) every price stays "…" forever, with no message. | In TODO.md (#9), builder |
| 18 | Low | Tutorial | The step-1 banner ("Tap Flying dreams…") shows on Shop and Dawn too, where it can't be done, and covers the bottom of the list on 320 dp screens. | In TODO.md (#8), builder |
| 19 | Low | Accessibility / input | The top bar's Journal, Friends and Settings buttons were 40 × 40 dp (compact density), below the 48 dp guideline, side by side in the corner. No overlapping tap targets on any tab. | PR #17 (`qa/fix-top-bar-tap-targets`) |
| 20 | Medium (latent) | 1.3 world / memory | `SpriteBank`: a sprite that fails to decode (missing or corrupt asset, or out of memory) made `ensure()` throw an uncaught error (fatal in Crashlytics), and the images already decoded for that pack leaked. | PR #19 (`qa/fix-sprite-pack-load-failure`) |
| 21 | Low | 1.3 audio / Settings | The Music switch was shown, but no `MusicService` is created anywhere, so it does nothing. Hidden until music is wired in, with a test that keeps them in step. | PR #20 (`qa/fix-music-toggle-does-nothing`) |
| 22 | Low (latent) | 1.3 intro | Luma's intro restarted its picture drift on every MediaQuery change (bars or keyboard under edge-to-edge), so the picture snapped back mid-pan. | PR #21 (`qa/fix-intro-kenburns-restart`) |
| 23 | Medium | Minigames / companions | Bottle the Nightmare (every 4 min) pays a tamed nightmare at silver and gold, but the Companion Nook holds 3 (8 h each). When it's full the engine drops the reward, and the result card silently left it out. It now says the Nook is full. Builder's choice: turn the overflow into essence, or warn before a play. | PR #23 (`qa/fix-bottle-nook-full`) |
| 24 | Medium (fixed by builder in 8b5d5df) | Minigames / exploit | The running score isn't saved. Killing the app mid-run and choosing "continue" within 30 min starts a fresh run on the same spent play, so a limited Nightmare Run (3 a day, the big rewards) can be retried until gold. Fix needs the score (or a "finished at kill" marker) in the save: builder's engine and model. | Reported to builder |
| 25 | Low | 1.3 guide | After Dawn, Luma's Moon Tree lesson stays up over the Welcome-back card (playtest after 5 min and after 3 h away): the finger points at the Dawn tab while Collect sits dimmed behind. New lessons already wait for Welcome back; one already playing doesn't. | Reported to builder |
| 26 | Low | 1.3 HUD | At font scale 2.0 the HUD goal pill truncates ("Dream Post: spin 40 m..."). | Reported to builder |
| 27 | Medium | 1.3 tutorial | Luma hovers inside the tutorial circle round the Moon Well. A tap on the circle's middle hit her and opened Ask Luma instead of drawing moonlight; she then asked for the well again, so a player could loop (8 min on the emulator). | PR #25 (`qa/fix-luma-steals-tutorial-tap`) |
| 28 | Low | 1.4 chips | Closed map chips are kept in memory only, so they all come back after the app restarts. The 1.4 plan says a closed chip returns only when its content changes. | PR #26 (`qa/fix-closed-chips-return`) |
| 29 | Medium | 1.4 wishes | "Wish: Finish a dream commission" showed from about 8 min, but the Request Board opens at about 25 min. Same for lucid moments before the Lantern Workshop. | PR #27 (`qa/fix-locked-wish`) |
| 30 | Medium | 1.3 and 1.4 tutorial | Luma's hint bar had Flutter's yellow double underline, and in 1.4 it covered the small upgrade card and its button. | PR #28 (`qa/fix-luma-hint-bar`) |
| 31 | Medium | 1.4 tutorial | Luma says "Tap any building to open its card", which 1.4 no longer does. Also "The looms is slowing you". | PR #29 (`qa/fix-upgrade-lesson-text`) |
| 32 | Medium | 1.4 pacing | First loom helper at 11:14 in the scripted run (target 2:30), and 6:30 with nothing new between 14:44 and 21:14 (target 5:00 or less). | Reported to builder |
| 33 | Low | 1.4 banners | No X on the town-news line or the "Rare dream" chip (stays 90 s). | Reported to builder |
| 34 | Low | CI | `tool/apk_smoke.sh` fails on any app's crash: Google's Digital Wellbeing crashed on API 37 and failed PR #21. | Reported to builder |
| 35 | Unknown | Android 14 emulator | The emulator itself dies after about half an hour with the town on screen (5 of 5 such runs, 1.3 and 1.4), at tablet or phone size. No Dreamloom crash logged first. | Needs a real Android 14 phone |
| 36 | **High** (first minutes) | 1.5 tutorial | Luma's hire step says "Tap the arrow badge", but arrows looked at upgrade prices only. With the well at Lv 8 its keeper costs 40 and a level 62, so there may be no arrow and the step stalls. | PR #30 (`qa/fix-hire-arrow`) |
| 37 | Medium | 1.5 close rule | Scrolling a sheet's list back up past its top closed the sheet; the full station card shrank the same way. | PR #31 (`qa/fix-scroll-up-closes-sheet`) |
| 38 | Medium | 1.5 tutorial | Luma's hint bar covers the goal chip, its X and the goals button in their new place. Seen on Android 8 too. | PR #32 (`qa/fix-luma-bar-over-goals`) |
| 39 | Low | 1.5 buttons | "Need 0 more" when less than 1 dreamlight short. | PR #33 (`qa/fix-need-0-more`) |
| 40 | Medium | 1.5 cards and breakdown | Small rates lose their decimals: a new well "Draws 1 moonlight/s" (it is 1.5), its first upgrade offers "+0 moonlight/s", and the breakdown's lines don't multiply up to the total. | PR #34 (`qa/fix-breakdown-decimals`) |
| 41 | Low | 1.5 names | Tide Dock and Wind Lift are still "Dream Post" in the explainer, the info sheets and the map's screen-reader label. | PR #35 (`qa/fix-post-name-per-town`) |
| 42 | Low | 1.5 icons | Dreamlight is a glowing orb in the counter but sparkles in the strip right below it. | Reported to builder |
| 43 | Medium | 1.5 settings / accessibility | With Settings open the sheet was rebuilt on every tick and its volume sliders sent 10 screen-reader updates a second. Android's own accessibility reader timed out. | Fixed, PR #37 |
| 44 | Medium | Settings (all versions) | A switch that is on had no visible knob (gold on gold). | Fixed, PR #36 |
| 45 | Low | 1.5 map | On a short screen (320 x 570 dp), and after a full card closes, the "off this way" arrows also point at buildings that are already in view. | Fixed by the builder (01e5d46) |
| 46 | Medium | 1.5 weekly chest | "Level up helpers 2 times with cards" is still set once every card is maxed (77 of 200 simulated weeks). It can't be done, so the chest's last step can't be reached. | Fixed, PR #38, merged |
| 47 | Low | 1.5 rare dreams | Long dream names are cut at 2x text on a 320 dp phone. | Fixed, PR #39, merged |
| 48 | Medium | 1.5 notifications | The alarms are inexact and wait for the phone to wake, so one planned for 21:30 can show at 01:00 despite "never at night". | Fixed, PR #40, merged |
| 49 | Medium | Harbour City | The tide gauge (and its own "Collect" button at high tide) covers part of "Collect" on Welcome back and the corner of an open station card. | Fixed, PR #42, merged |
| 50 | Medium | 1.5 events | A closed event chip is remembered by the event's name. Events repeat now, so closing one Lantern Festival's chip hides it for all later ones. | Fixed, PR #43, merged |
| 51 | Balance | 1.5 weekly chest | Late players rarely finish it: 3 whole chests in 13 weeks (active simulation), 4 (casual). Missed most: 3 Dawns (5 of 7 weeks set, both players), the next loom level step (4 of 6, 5 of 6), 1,500 hand spins (2 of 3, 3 of 3; the simulated player barely spins by hand late), 15 helpers hired (3 of 4, 1 of 4). | Reported to builder |
| 52 | Balance | 1.5 Moon Tree | The tree is full on day 66 for the active simulation (plan: about day 50) and not by day 90 for the casual one, so the first Moonlit rank comes on day 67, or never. The simulator buys the cheapest skill first; filling one branch first opens its ranks sooner. | Reported to builder |
| 53 | To watch | Android 8 emulator | Two crashes with a late town, in the emulator's own graphics driver (`libEGL_emulation`, deleting textures), soon after launch. Not seen on Android 14, and not looked into further (the builder has the launch freeze). | Reported to builder |
| 54 | Medium | Dawn tab | Late in the game it shows raw numbers: "+1407819865511 moonstones", "New bonus: +27141066877836%". Also in the question before Dawn and on the Moon Gate's card. | Fixed, PR #44 |
| 55 | Medium | 1.5 goals | "Spin looms by hand" (daily and weekly) counts only hand taps, and a building with a keeper takes none. With keepers everywhere the goal can't move until the next Dawn. | Design choice: reported to builder |
| 56 | Medium | First minutes | "Loom helpers in 1m 14s" never counts down before the first keepers, because the time comes from the hand-worked rate. | Fixed, PR #45 |
| 57 | Low | First minutes | The top bar shows "+1/s" while nothing earns unless the player taps (1.4.1 said "Tap for up to 1/s"). | Reported to builder |
| 58 | Medium | Launch | The town is empty at first and buildings pop in one by one, with nothing to say it is loading: still incomplete about 8 s after opening on the Android 14 and 16 emulators. The 1.5 plan (U8) asked for a progress bar. | Reported to builder |
| 59 | **High** | 1.6 dives | Back in the app on a new day in the middle of a dive, the daily chest opened over it. The air ran out behind it, then the dive closed the chest instead of itself and froze: Surface and Back did nothing until the app was closed. | Fixed, PR #47, merged |
| 60 | Medium | 1.6 divers | After sending a diver with the phone's clock ahead and then correcting it, the diver stayed away until the wrong date came round. | Fixed, PR #46, merged |
| 61 | Low | 1.6 divers | A diver's card that can level up put a badge on the town's Keepers tab, where nothing could clear it. | Fixed, PR #48, merged |
| 62 | Low | 1.6 stories | A finished bedtime story paid 15 stars without a word. | Fixed, PR #50, merged |
| 63 | Low | 1.6 memory | The first ride's big pictures were never dropped from memory. | Fixed, PR #49, merged |
| 64 | Medium | 1.6 Dunes contracts | Claiming one contract threw away any other with less than 3 hours left, with the loads already brought for it. | Fixed, PR #53, taken into main in 545f52b |
| 65 | Medium | 1.6 Dunes clock | After the phone's clock ran ahead once and was put right, Grain's weekly request, storm finds and dream crates stayed stuck until that far date. Without the requests the Sandman can't be woken. | Fixed, PR #54, taken into main in 545f52b |
| 66 | Low for players, High for testing | 1.6 world map | Going from the Sleepsea to the world map crashes the Android 11, 14 and 16 emulators nearly every time (never from the town, never on Android 8). A debugger on two of them stopped at the same instruction, in code made by the emulator's software graphics card (SwiftShader), reading a picture at a nonsense address. Phones don't run that code, but this wasn't tried on a real phone. | Fixed by the builder in 6ae6683 (new page change). Checked on Android 11, 14 and 16: 5 runs, 20 trips to the map, no crash; a sixth run was stuck behind an emulator pop-up and does not count. Which part of the water sets it off was not proven: the "no clip" run (5021965 refers to it) never reached the map |
| 67 | Medium | 1.6 Sleepsea | On screens 411, 412, 430 and 800 wide the water stops short of the right edge and leaves a dark wedge. Rounding skipped the last point of the surface line. | Fixed, PR #55, taken into main in 9ce1b68 |
| 68 | High | 1.6, any screen | A theme or wallpaper colour change closed and reopened the game's screen. Forced on Android 14 and 16: 23 of 24 starts without the fix, 0 of 24 with it. One earlier Android 14 run crashed in WebView right after such a restart; none of the 23 forced restarts crashed, so the crash itself was not reproduced. | Restart fixed by the builder in 7c19ace and checked. Crash seen once; watch for it |
| 69 | High | Android build, main since fb5204e | The Android app doesn't compile (`MainActivity.kt:65`, review prompt), so no test build can be made from main. The Dart tests can't see it. | Fixed, PR #61, merged |
| 70 | Medium | Launch: ad offers | A strip still takes taps while it fades away. Four quick taps on a Dawn blessing of 12 moonstones paid 36 with Remove ads, and started three ads without it. | Fixed, PR #57, merged |
| 71 | Medium | Launch: Dawn blessing | The next Dawn paid exactly as many fewer moonstones as the blessing had given, so the ad gave nothing in the long run (408 with it, 408 without). | Fixed, PR #60, merged |
| 72 | Medium | Launch: phone clock | After a clock that ran 400 days ahead was put right: Night Pass 430 days long, Opening Night 400 days away, a pack on sale and an ad offer open for that long, and no review question. | Fixed, PR #58, merged |
| 73 | Medium | Launch: Shop | The Dunes pack (real money) shows the sleep sand icon but pays glimmer sand. | Fixed, PR #56, merged |
| 74 | Medium | Dawn tab | With the Dawn chorus perk, "Earn X more dreamlight first" asked for 1.5 times the lifetime earnings really needed. | Fixed, PR #59, merged |
| 75 | Medium | Launch: Night Pass (paid) | A second payment in one season was taken and gave nothing. The game forgets a waiting payment after a restart, so a slow cash payment and a new purchase could both go through. Not tried against the real Play Store. | Fixed, PR #62, merged |
| 76 | Medium | Night Pass (paid) | The odds of the cards stood below the prices, so with large text on a small screen, or on a tablet, a pass could be bought without seeing them. | Fixed, PR #64, merged |
| 77 | Low | Offers | After taking an offer, one more quick tap went through the shrinking strip and opened Opening Night. Seen on Android 7, 11, 14, 15, 16 and 17. | Fixed, PR #65, merged |
| 78 | To watch | Android 7 emulator | One crash about 9 seconds after a cold start (Test build 1.6.3), in the emulator's own graphics driver (`libEGL_emulation`, deleting textures); same as row 53. None in 20 cold starts of 1.6.4. | Nothing to fix in the game |
| 79 | To watch | Pictures | On slow emulators the Journal, the Night Pass and "Skip 30 minutes" open with empty tiles for a moment. Not checked on a phone. | Suggested in PLAYTEST.md |
| 80 | High | 1.7: chat filter | Bad words with a sign after them, a star or a hidden sign inside, and "foo dot com" passed the filter. | Fixed, PR #67, merged |
| 81 | Medium | 1.7: reports | A message the owner had found fine was hidden for everybody when the same three reported it again. | Fixed, PR #68, merged |
| 82 | Medium | 1.7: strikes and names | "Remove" pressed twice gave two strikes; a replaced name stayed on old lines; a deleted player got a new profile. | Fixed, PR #69, merged |
| 83 | Medium | 1.7: deleting the account | Lines in old clan rooms, visitor names and some player IDs stayed on the server. | Fixed, PR #70, merged |
| 84 | Medium | 1.7: deleting the account | A sync still running could make a new account right after the deletion. | Fixed, PR #71, merged |
| 85 | Medium | 1.7: age question | The room for everyone could be read before the age was asked. The owner chose to ask first. | Fixed, PR #72, merged |
| 86 | High | 1.7: chat, clan search | The keyboard covered the text box and the send button on all six Android versions. | Fixed, PR #73, merged |
| 87 | Low | 1.7: chat | An empty gap stayed where the keyboard was after leaving and coming back (once, Android 17). | Fixed, PR #74, merged |
| 88 | Medium | 1.7: friends, clans, chat; Restore purchases | Answers such as "That message wasn't sent" appeared behind the open page. | Fixed, PR #75, merged |
| 89 | Low | Portraits | A thin frame in the cap's colour around every nightcap, Android 11 to 17. The picture is clean; the tint draws it. | Fixed in 1.7.1, checked on six versions |
| 90 | To watch | Android 11 emulator | One crash about 3 seconds after a cold start (1.6.5), in the emulator's own graphics driver; like rows 53 and 78. | Nothing to fix in the game |
| 91 | Medium | 1.7.1: Clan tab | The red dot for a request already seen came back after every restart. | Fixed in #77, merged |
| 92 | Medium | 1.7.1: league reminder | A start without internet dropped the planned "The Dream League ends soon". | Fixed in #78, merged |
| 93 | Medium | 1.7.1: guide | "Hire your first keeper!" was told again right after hiring one, with no Hire button there. | Fixed in #79, merged |
| 94 | Low | 1.7.1: loom card | The boost said x2 on the card and x3 in Upgrades; it is x3. | Fixed in #80, merged |
| 95 | Low | 1.7.1: test builds | The practice league paid 8 points for a mission, the page says 10. The real server is right. | Fixed in #81, merged |
| 96 | High | First half hour | A new player can't see what keepers do, gets seven lessons in a row and has no clear next step. | Solved on the 1.8 branch, with rows 97 to 108 |
| 9 | Info | Cheats | Moving the clock forward (or back, then forward) credits up to the offline cap, and boosts end by wall-clock time. Usual for offline idle games; chest is protected against going backwards. | Accepted |

### Checked and fine
- Number overflow: values clamp at 1e300; `totalMoonstonesFor(1e300)` clamps to int max; Dawn adds without overflow; save round-trips; `maxAffordable` at the cap is finite.
- Purchase tokens are never granted twice (repeat events, restore + purchased, kill mid-purchase).
- Ad rewards only on the earned callback; late-reward grace on dismiss.
- Clock moved back: no offline credit, chest not re-opened, ticker ignores negative steps.
- Save writes are serialised; temp/backup fall-backs load in order.

### Device bug hunt
Emulator runs (release APK, API 34 and API 26) through
`.github/workflows/qa-device.yml` on `qa/device-bughunt`: first launch,
tutorial taps, rapid taps, every tab and sheet, kill/reopen, 75 s in the
background, clock +3 h / −6 h, airplane mode (ads, restore, share),
rotation, font scale 1.6 and 2.0, 320 dp and tablet screens, trim-memory,
process death, two monkey runs; logcat checked for crashes and ANRs.
Run 1 (main @ 2c6173c): every cold start crashed (finding 0).

Run 2 (main @ 253e930, with the crash fix): **no crashes, no ANRs from the
app, empty crash buffer** on API 34 and API 26, through kill/reopen, 75 s
background, clock +3 h and −6 h, airplane mode (shop, ads, restore, share),
rotation, font scale 1.6/2.0, 320 dp and tablet sizes, trim-memory, process
death and 7,000 monkey events. The emulator's own launcher showed an ANR
dialog during the first minutes, so the gameplay steps of that run were
blocked; run 3 dismisses system dialogs, uses a Pixel 6 screen and plays to
the first helper to check Welcome back and kill-before-Collect on device.

Run 3 (main @ 58d2f1a, Pixel 6): no app crashes or app ANRs and an empty crash buffer on both API levels. The tutorial taps landed on the middle of the loom card and earned nothing, which is how finding 14 was found. The ANRs in logcat are the emulator's own `com.google.android.as` and the keyboard. Frame stats are meaningless on the software-rendered emulator (GPU 4950 ms).

Run 4 (main @ 101d306): again no app crashes or app ANRs. The second monkey stopped at event about 1,270 because the system keyboard stopped responding, not Dreamloom. On API 26 the "The town is drifting off…" loading screen was still up 8 s after a cold start, so run 5 waits for the town and logs how long it takes.

### Round 2 (content engine, main @ 58d2f1a → 101d306)
Reviewed `lib/game/engine/**` (commissions, events, lucid moments, dream jar, missions) and the v1→v2 save migration. Findings 13–16 above. Checked and fine: migration seeds counters from v1 saves and drops other towns' commissions at Dawn; the lucid scheduler and commission timers repair a schedule that a clock jump broke; the dream jar caps points at capacity and grants on a confirmed purchase whatever the fill; event offline credit is capped and stops at the event end. Balance simulator: 3 looms 3.1 min, first helper 4.2 min, first Dawn 79 min, all targets met.

Gap analysis against the top idle games: `TODO.md` (PR #15).

### Round 3 (22 Dec)
- **Test build 1.1** (tag `test-build-1.1` = 253e930): the published APK contains `WorkDatabase_Impl`, so the R8 fix is in. That commit passed the release-APK launch check on API 24/30/34 and QA device run 2 (API 34 and 26, no crashes).
- Tap targets: a semantics walk on every tab found no overlaps; the top bar's buttons were too small (finding 19).
- Screen sizes: every tab lays out without overflow at 320×568, landscape 860×411 and an 800×1280 tablet (the app is portrait-locked; landscape is a guard). On the device, rotation kept the process alive.
- Saving during the town's build animations: animations are UI only; saving mid-animation keeps every purchase and a reopen doesn't replay them (PR #18, tests only).
- Playtest of the modern art: PLAYTEST.md (PR #16).
- GitHub Actions has refused to start jobs since about 02:40 UTC (billing or spending-limit annotation), so device run 5 and PR CI are blocked; local checks are green.

### Round 4 (22 Dec, 1.3 start; main @ 4078f8c)
- PRs #13–#18 are merged. GitHub Actions works again.
- Main's API 24 launch-check failure on 4078f8c was a **flake**: that commit only changes DECISIONS.md and ROADMAP.md, d210884 passed on API 24, and a re-run passed.
- The 1.3 pieces on main so far are plans (DECISIONS.md: visual overhaul, core loop, districts) plus **edge-to-edge and predictive back** (d210884). Reviewed: Scaffold and sheets use SafeArea and the M3 NavigationBar pads itself. On API 26 (3-button nav) nothing sits under the bars. Nothing to fix.
- Device run 6 (release APK): no crashes, no app ANRs, empty crash buffer on API 34 and 26. API 26 played the tutorial (3.96K dreamlight in 5 min) and kept it through a kill. The builder's "Store unavailable / Retry" and "Next step is on the Town tab" fixes work on the device. API 34's gameplay steps were blocked by the emulator's own launcher ANR dialog; the script now taps "Close app" and taps Pip's Hire button at the row's right edge (helper rows are one merged node).
- Next: review each 1.3 code piece as it lands (pipeline engine and schema v3 migration, districts and map, Luma lessons, finger tutorial, audio). Playtest the first 1.3 build as a new player.

### Round 5 (22 Dec, 1.3 pieces on main @ 59aa16e)
Reviewed the world sprite system (SpriteBank, budgets, FrameBudget), Luma's intro and guide, and music and ambience. Findings 20–22. Checked and fine: the per-district memory budgets (the builder's perf test holds the low-quality budget); FrameBudget steps quality slowly, so one hiccup doesn't change it; the intro evicts its 4 frames on dispose. Still to wire (not bugs yet): the world, intro, guide and MusicService aren't used by the app yet, and nothing chooses `SpriteQuality` from the phone's RAM, so it defaults to `normal`. Check again when they're integrated, then playtest 1.3 as a new player.

### Round 6 (22 Dec, minigames and companions, main @ f2c6c54)
Reviewed `MinigameRules` (build and upgrade, plays and recharge, clock moved back, pay-once, forfeit after 30 min), the play session and result card, and `CompanionRules` (hatch, duplicates to levels or essence, active slots, feeding, waking at Dawn). Findings 23–24. Checked and fine: finish pays exactly once (double tap, back, close); recharge restarts when the clock moves back; feeding checks both costs; duplicates at max level become essence. README refreshed for 1.3 (PR #22). The repo is public on purpose for now (owner).

### Round 7 (22 Dec, release candidate test-build-1.3, main @ 8b5d5df)
- **Device runs (API 34 and 26, release APK):** no crashes and no app ANRs through first launch, kill and reopen, clock forward 3 h and back 6 h, airplane mode, font 1.6 and 2.0, small screen, tablet, trim-memory, process death, and 7,000 monkey events. Cold start 0.6 s on API 26. Memory 235 MB PSS (1.2: about 200–208 MB). Jank numbers match 1.2 on the software-GPU emulator, so they say nothing about phones.
- The device script still taps 1.2 labels, so on device it stopped at Luma's first step. It needs a 1.3 update (tap the guide circle). The full first night was played in the widget playtest instead: 65 min to 6 looms, 2.6 h to the first Dawn, and the welcome back after 3 h worked.
- Main's CI failure on 8b5d5df (API 24 "first screen never appeared") passed on re-run, so it was a flaky emulator. The Test APK smoke passed on all six versions.
- Checked: welcome-back collect (double-tap and ad guard), research rush (one-tap star spend, consistent with the Shop), and the builder's fixes for 23 and 24. A keyboard left over after the monkey run didn't reproduce: closing Settings by back or by tapping outside hides it.

### Round 8 (22 Dec, device script for 1.3+, start of 1.4 review, main @ 9f5b9cc)
- `tool/qa/device_bughunt.sh` plays 1.3+ as a new player: it taps through the story, follows Luma's circle (found in the screenshot by `tool/qa/ring.py`, since the circle has no accessibility node), and logs her lines (`tool/qa/luma.py`). On API 26 it reached the Dream Post at 3:20 and the first upgrade step, and it found finding 27.
- The QA playtest logs the 1.4 plan's pacing milestones (PR #24). 1.3 baseline: Post 1:20 (81 taps), Well-keeper 7:24, first loom helper 20:25, 6 looms 63:25, first Dawn 2:35, longest gap 4:42. (Corrected in round 9: this first said "first keeper 20:25" and "gap 6:35". The log had counted loom helpers as keepers and left looms and keepers out of the gap.)
- 1.4 review so far: the tap queue (well, loom, Post; at most 3; saved and clamped on load; pips hidden once a keeper takes over), no ad offers in the tutorial or the first 10 minutes, the tier x2 for the well and the Post, and chip closing (keyed by stable content). Finding 28.

### Round 9 (23 Dec, Test build 1.4, main @ 9f5b9cc)
- **Scripted new player (PR #24):** Post 0:08 (12 taps), first dreamlight 0:13, first upgrade 0:18, Well-keeper 2:43, first loom helper 11:14, 6 looms 21:14, first Dawn 75:08, longest gap 6:30.
- **Emulators:** Android 8 completed every step twice with no crash or ANR, 7,000 random taps included. Android 14 completed low memory, process death and both random-tap runs, then the emulator died (finding 35). On both, the script reached the first upgrade and the Post opened after about 4 spins. It did not get further on a device; the scripted run covers the rest.
- **Not measured:** frame rate, sound, and how the animations feel. Only stills were checked.

### Round 10 (23 Dec, 1.5 UX work, main @ 4d4f019)
- **Android 8 emulator:** no crash or ANR. Journal, Friends and Settings close by X, tap outside, swipe down and Back. Goals closes by X, tap outside and Back; the swipe there missed the short sheet (script mistake). Back on another tab returns to the Town, and Back on the Town asks "Leave Dreamloom?".
- **Android 8, second run** (main @ 021c93b with PRs #30 to #35): Goals also closes by swipe; Leave quits the game; a long press on the Moon Well opens its card; a closed goal chip stays closed after the app is killed. The X, outside, swipe and Back checks on Settings could not be read in this run (finding 43); they passed in the first.
- **Third run, Android 8 and 14** (main @ 1a8ef2e with all eight fixes): no crashes. Journal, Friends, Settings and Goals each close by X, tap outside, swipe down and Back on both versions; Back from Shop returns to Town, Back on Town asks, Leave quits. A long press on a hand-worked building now works it and offers "Open card" (new design); the script did not press that button in this run, so the card and the closed chip after a kill were not re-checked. A fourth run covers them.
- **Fourth run, Android 8 and 14** (main @ 9833783 with PRs #34, #36 and #37): 0 problems, 0 crash lines. All 16 close checks pass on both; holding the Moon Well and pressing "Open card" opens its card, which now reads "Draws 1.5 moonlight/s" and "+0.3 moonlight/s"; a closed goal chip stays closed after a kill.
- **Merged:** PRs #30 to #37, and #21 from an earlier round. **Open:** finding 45 (no fix yet).
- **To check in the 1.5 playtest:** findings 36 to 45, sound and frame rate, and 30 minutes on a real Android 14 phone (finding 35).

### Round 11 (23 Dec, 1.5 fun and content, main @ 7531d25)
- **Rules, played in tests:** both events for three days (three 5-minute visits a day reach all ten goals), time away in an event, an event ending while away, the weekly chest over Mondays, 40 days of the daily chest with missed days, all 54 rare dreams, achievement limits, Moonlit and Dawn ranks at extremes. No problem beyond findings 46 and 51.
- **Screens at 320 x 570 dp, 1x and 2x text:** event, Moon Tree, ranks, missions, weekly and daily chest, notification question, albums, achievements. Nothing overflows or is cut, apart from finding 47.
- **Notifications on Android 14** (with the fix for 48): the question comes after Welcome back, then Android's own prompt; all three switches turn on. Alarms made late on purpose showed nothing at 01:00 and both notifications by 14:00; a tap opens the game and clears them.
- **Simulation (90 days):** all rare dreams by day 29 (active) and 51 (casual); findings 51 and 52.
- **Small, not fixed:** if an unfinished event is only paid when the next one has begun (11 days or more away), its last goals pay out without a message.

### Playtest of Test build 1.5 (23 Dec, 9a7fbd4, the published APK)
**Verdict: good to go on, no blockers found. Fix 54, 56 and 58 before a store release, and play it on a real phone first.**
- **Launch:** 30 of 30 cold starts opened (ten each on Android 8, 14 and 16). The launch freeze is gone.
- **Update over 1.4.1:** a save about 5 minutes old was kept on all three versions (dreamlight, levels, unlocks, tutorial step).
- **New player on Android 8, 14 and 16:** story and tutorial play through. Journal, Friends, Settings and Goals close by X, tap outside, swipe and Back (48 of 48). Kill and reopen, clock changes, airplane mode, font 2.0, a small screen, low memory and 7,000 random taps on each: no crash or freeze of the game. On Android 14 the second random-tap run stopped at 2,904 of 3,000 when an Android system app stopped responding.
- **Pacing (scripted first game):** first helper 1:40, Postmaster 4:41, 6 looms 19:11, first Dawn 74:56, longest gap 4:25.
- **Text:** all 1,663 lines are in the translation file, the English is unchanged, and no line is missing a value.
- **Late town (83 Dawns, main before the freeze fix plus QA's fixes):** no crash on Android 8 this time (finding 53). Missions, weekly chest, rare dreams, Moon Tree and Dawn rank were seen on Android 14.
- **Not tested:** frame rate, sound and animation feel (emulators draw in software); the event screens and buying a Moonlit rank on a device (tests only); a long 1.4.1 save updated on a device by the published APK.
- **Script mistake:** after the first upgrade the scripted player left the well dry, so the device runs didn't get past the first few minutes of progress.

**Top 5 suggestions**
1. Show the town as loading: a progress bar until the buildings are drawn (58).
2. Make early numbers honest: no "+1/s" until something earns by itself (57), no frozen countdown (56).
3. Fix "Spin looms by hand": skip it when everything has a keeper, or let taps help a keeper (55).
4. Make the weekly chest reachable late: fewer Dawns and an easier loom level step (51).
5. Speed up the end of the Moon Tree, so the endless ranks start near day 50 as planned (52).

### Round 12 (23 Dec, 1.6: Sleepsea, islands, Dunes rules; main @ 0da02b6)
- **Read:** island rules and saves, the Sleepsea (rules, dives, goals, screens), the testers' menu, the "i" button and guide against the rules, card odds, the Hourglass Dunes' rules and page, festivals and missions on the islands. The Stargarden and the Dunes' art were not reviewed in depth.
- **Old saves:** 18 saves written by the 1.3, 1.4 and 1.5 code open with every field the same. Six stay in the project as a test (PR #51).
- **Random play:** 60,000 moves in the Sleepsea and 80,000 in the Dunes, with clock jumps and a save after each move: nothing negative, nothing stuck, nothing lost.
- **180 days simulated:** the Sleepsea's layers open on days 5, 13, 22 and 32 for a regular player and 6, 17, 31 and 42 for a casual one.
- **Screens:** the Sleepsea and the world map in 16 combinations of screen size and text size, nothing cut or too small to tap (PR #52).
- **On Android 8, 11 and 16 (a real 1.5 save, day 13):** the save opens, the boat is repaired, the first ride goes on after leaving the app, the first dive works. A dive cut off by closing the app keeps its finds. A new day in the middle of a dive no longer freezes it (59).
- **On Android 8, a late Sleepsea:** all sheets, deep dives, the clock set back, sideways, small screen, double-size text, airplane mode, low memory, ten trips between town and sea, 5,000 random touches, reopening. No crash. Not finished on Android 11 and 16 because of finding 66.
- **Tester menu:** only in test builds. Card odds are shown before anything random is bought.
- **Not tested:** a real phone, frame rate, sound, the Dunes and the Stargarden on a device.
- **Small, not fixed:** while filling the sail on the first ride, quick taps carry on into the Sleepsea and can open the reef page.

### 1.9 round 1 (27 Dec, town-1.9 @ 5c6c71b)

Played as a new player from the first tap through the first evening and the
next morning (screen by screen in a scripted player with the real pictures),
and as a 1.8 save opened in 1.9. Read the whole change. Findings: rows 128 to
133. The full test suite is green on the build and with the five fixes merged.

Works as planned: the story after the first dream, one pop-up at a time, Go on
missions and requests, a request that starts by itself and pays out, at most
three arrows, taps that hurry a building, the dream mote (x3 for 30 s), the 3x
rush for an ad, the free 2x hour after 20 minutes, the night jar, limited
plays, old saves with a request under way.

Not checked: the APK on the emulator was only started by CI (Android 24 and
37), not played. Sound in silent mode, smoothness and real ads need a phone.

### Test coverage added
- #6: randomized engine invariants (5 seeds × 3,000 random actions incl.
  clock jumps both ways; state sanity and exact save round trips).
- Regression tests for every fix above (controller, billing mapping,
  invites client, loom card tap area, commissions, events).

### Late Sleepsea on emulators (main at 5021965)

Android 11, 14 and 16, no game crash or freeze: world map and back, town and back five times, a dive to the Sleeping Heart, phone clock a month back with divers out (trips went on and paid out), sideways, double-size text, small screen, airplane mode, a low-memory signal, 5000 random touches, close and reopen. Memory stayed level. A second run (main at ebe0123, Android 11 and 16) picked and dived in all six layers and opened the reef sheet: no problems. How smooth it runs can't be judged on these emulators. Cosmetic: at double-size text the red counts cover part of the Bell, Reef and Station icons.

The Test APK check at 5021965 failed on Android 14: the app died two seconds after opening, in Android's WebView, just after Android closed and reopened the game's screen (row 68).

### Notes for the build session (1.6)

- DECISIONS.md says QA found that clipping to the wavy water line was half of the emulator crash (66). That is not proven: the run behind it never reached the map. Valid runs show that it survives with no page change animation and with the whole water painter off, and still crashes without the rays, sand, silhouettes or sway. The rectangle clip looks harmless; only the reason is unsupported. Please also check that "all eight emulator runs" counts only runs that reached the map.
- Dunes pacing: 545f52b loosened "at most two quiet days in a row" from day 150 to day 100. In QA's 180-day runs, 80 sleepers with the old price growth of 1.13 met the day 150 rule. 80 at 1.145 was not run, and 80 at 1.13 has not been put through the "still wanted after two months" test.
| 97 | High | 1.8: hand | The hand said to buy while the mission said to save; its bar ran backwards. | Fixed in #83, merged |
| 98 | Medium | 1.8: helpers | "Tap a helper to use it" only cheered them. | Fixed in #84, merged |
| 99 | Medium | 1.8: lessons | Six in a row over a mission that could be done. | Fixed in #85, merged |
| 100 | Medium | 1.8: map | A tap on the well-keeper beside Luma opened Ask Luma (3 of 8). | Fixed in #86, merged |
| 101 | High | 1.8: mission card | A finished mission didn't say that it was done. | Fixed in #87, merged |
| 102 | High | 1.8: hand | For "Tap a worker" and "Catch the stars" the hand sat on an upgrade. | Fixed in #88, merged |
| 103 | High | 1.8: helpers | The cards didn't say what each one does or what training gives. | Fixed in #89, merged |
| 104 | Medium | 1.8: mission card | Missions about a helper showed a house. | Fixed in #90, merged |
| 105 | Low | 1.8: lessons | A helper was explained right after being hired. | Fixed in #91, merged |
| 106 | Medium | 1.8: Ask Luma | Named another next step than the mission. | Fixed in #92, merged |
| 107 | High | 1.8: tutorial | "Send dreams" with none to send, and nothing pointing at the loom. | Fixed in #93, merged |
| 108 | Medium | 1.8: tutorial | Luma's first finger pointed at the loading card. | Fixed in #94, merged |
| 109 | Medium | 1.8: balance | Minutes 11 to 29: waits of 4 to 8 minutes for the sixth and seventh loom and the clock tower. | Solved by the builder in round B (451d9e5) |
| 110 | High | 1.8: Upgrade button | A mission counts a building's levels, but the building's one button buys training, carriers or a boost first: light gone, mission stands still (20/25 for five minutes). | PR #104 |
| 111 | High | 1.8: map | Loom six stands 50 to 100 % behind the Dream Theater. Its price hangs on the theater's roof, a tap on it opens the theater. | PR #102 |
| 112 | Medium | 1.8: hand | During a wait of minutes the hand shows nothing, with a show worth a third of the mission ready. | PR #103 |
| 113 | Medium | 1.8: rest well | "Rest well" came while the hand still had something to buy, and at once on coming back in the morning. | PR #97 |
| 114 | Medium | 1.8: mission card | The longest wait (Moon Gate, about half an hour) has no time and no "Rest well". | PR #105 |
| 115 | Medium | 1.8: Dawn | "End the night?" doesn't say that the theater and the other places stay. | PR #106 |
| 116 | Medium | 1.8: pictures | Since the wider sprites, buildings and people stand at the left edge of their pictures. | PR #98 |
| 117 | Low | 1.8: tutorial | The bar to the first helper jumps back from full to a fifth. | PR #99 |
| 118 | Low | 1.8: words | "Worker" in two texts, "helper" everywhere else. | PR #101 |
| 119 | Low | 1.8: mission card | The reward falls by itself (258K to 95K) when the fresh buns wear off. | For the builder |
| 120 | High | 1.8: top bar | "+N/s" leaves out the Loomworks, the Market and fresh buns: +149M/s shown, 443M/s made. Upgrading the Loomworks seems to change nothing. | PR #108 |
| 121 | Low | 1.8: away earnings | After the night jar (74698d8) the clock tower and the Moon Tree still promise the old, bigger bonus. | PR #107 |
| 122 | - | 1.8: away earnings | The night jar, reviewed and tested: 8 h and 20 h away pay the same, a night pays 16 to 37 % of the same hours played, a clock set back pays nothing, "Full!" shows. | OK |
| 123 | Low | 1.8: welcome back | On a 320 dp phone at 1.5x text the line "The night jar holds 8 hours" is cut after "8". | PR #109 |
| 124 | - | 1.8: clock tower | Its face is a picture, not the real time. | Not there yet |
| 125 | Medium | 1.8: Dream Street | The Tea House goes on selling "taps earn +10%" after level 10, where its bonus is full, for six times the light each time. The Pier, the Mender (24) and the Bakery (19) too. | PR #110 |
| 126 | Low | 1.8: Bandstand | Its button says "+3% more", a level gives 2 %. | PR #110 |
| 127 | - | 1.8: Dream Diary | Reviewed: one page per day, never on the first day, a missed day loses nothing; its page fits 360 dp and scrolls at 320 dp with 1.5x text. | OK |
| 128 | Medium | 1.9 round 1: small games | After the update from 1.8, Bottle the Nightmare (it was unlimited) starts with 0 or 1 of its 4 plays. | PR #111 |
| 129 | Medium | 1.9 round 1: ads | After the last ad of a sitting (8), "Collect x2" still shows and pays x1; two shop tiles still say "Watch ad" and do nothing. | PR #112 |
| 130 | Low | 1.9 round 1: words | The guide, Library and Moon Tree still explain the clock on requests, helper skills, the big arrow and "commissions". | PR #113 |
| 131 | Medium | 1.9 round 1: first minutes | The mission "Hire a Well-keeper" and a hand with "Hire!" come before the Well-keeper can be hired: the card has no Hire button until 180 light was earned. The Postmaster (350) too. | PR #114 |
| 132 | Medium | 1.9 round 1: missions | One of the five little stars floats behind the Dream Theater. "Catch the little stars" points at it, and the tap opens the shows. | PR #115 |
| 133 | - | 1.9 round 1: requests | No Give up and no clock: a "reach level N" request late in a night can hold the only slot for over an hour (80 min in the simulator for +3 levels). | Note for the builder |
| 134 | High | 1.9 round 2: payments | The star packs have new product names; a 1.8 purchase that comes through after the update (slow UPI) gave nothing and was still closed as delivered. | PR #118, merged |
| 135 | Medium | 1.9 round 4: merges | After the first loom went into a landmark, each restart put a free level 1 loom on its plot (or wasted one paid for). | PR #120, merged |
| 136 | High | 1.9 round 2: old saves | A 1.8 town with loom eight just built got no helper for it: 1,800 years of income to hire one, 98 % of the town's income standing still, the Town Level bar about 40 times too slow. | PR #121, merged |
| 137 | High | 1.9 round 3: missions | "Hire a helper" while builders give that building its new look: its card had only the timer and no Hire button (minutes early on, hours later). | PR #123, merged |
| 138 | Low | 1.9 round 2: achievements | Shards from a Town Level reached by hiring a helper weren't counted. | PR #124, merged |
| 139 | Medium | 1.9 rounds 3, 4: shows | A finished show that wasn't collected was lost when its building was changed or merged. | PR #125, merged |
| 140 | Medium | 1.9 round 6: Dream Market | A stall says "3 moonstones" and gives 3 moon shards. | PR #126, merged |
| 141 | Low | 1.9 round 5: folk | After a favour with the clock ahead, that person asked nothing for days once it was right again. | PR #127, merged |
| 142 | Low | 1.9 round 6: places | From level 21 on a place still promised "+5%" that no longer comes. | PR #128, merged |
| 143 | Low | 1.9 round 3: choices | The building site of a picked plot still said "You pick which!". | PR #130, merged |
| 144 | - | 1.9 round 2: old saves | Saves with 1 to 50 Dawns simulated for 14 days: they start poor for their Town Level, catch up within two days, longest wait with nothing to buy 5 minutes. Huge, damaged and half-empty saves load. | OK |
| 145 | - | 1.9 round 7: festivals | Dates checked against the calendar for 2027 and 2028. Onam 2028 (about 1 September) was missing. | Added by the builder (7168b3f) |
| 146 | Medium | 1.9: CI | "180 days with the islands" was red from round 4 (f53a11e) to c3537b2: too few weekly chests opened. While it is red the APK is never opened on the Android versions. | Green since d67c71a; 4e11697 opened on all six Android versions |
| 147 | Medium | 1.9 round 7: Homecoming | Someone who comes by every four days was put back to the first mission just before the last reward ("a day not played is no day lost"); a mission collected with the clock ahead blocked the next one until that date. | PR #133, merged |
| 148 | Medium | 1.9 round 7: Homecoming | The 30 minutes of double income didn't show: "+N/s", its breakdown and the missions' waits stayed as before. | PR #134, merged |
| 149 | Low | Since 1.8: Journal | Every festival's tile stood there without a picture. | PR #135, merged |
| 150 | Medium | 1.9 round 5: notifications | A tapped notification changed the place under whatever was left open (a sheet, the Shop), so nothing seemed to happen. | PR #136, merged |
| 151 | Low | 1.9: CI | The `device` job always fails: its play-through still waits for the first Dawn. | PR #137, merged |
| 152 | Medium | Phone clock | A 2x boost that had run out came back when the clock was set back ("2x 41h 22m"), as often as one liked. | PR #138, merged |
| 153 | - | 1.9: start on Android 14 | WebView crash seen a second time (CI, #132's branch), at the consent check four seconds after opening, right after the emulator changed its system theme (as row 68). Android 7: one crash inside the emulator's own graphics library, which phones don't have. | Not the game's code; watch for it |
| 154 | Low | 1.9 round 4: art | The Wish Fountain hides the lower half of the cottage behind it. | For the builder |
| 155 | - | 1.9 rounds 4 to 7 on screen | Played: a new player on 360x640 to Town Level 8 in the new art; a 1.8 save; a Level 30 town back after three days on a festival weekend (Homecoming, Great Sleep-In, Opening Night); favours, a keepsake, the first story scene; Sleepsea and Dunes at 320x570 with double-size text (a story bubble can cover a diver there). | OK |
| 156 | - | 1.9: start on Android 7 | The crash in the emulator's own graphics library again (CI, be6e1fe): two threads loading pictures at once break its list of textures. Seen in 2 of the runs since 27 Dec; no phone has that library. A second try of the job is fair when the top line of the crash is `libEGL_emulation.so`. | Not the game's code |
| 157 | - | 1.9 round 5: story, landmarks | All 14 story scenes at 360x760 and at 320x570 with double-size text, the world map, the Stargarden and the Dunes with their landmarks; Opening Night played by hand and after a night away. "An invitation" still shows the old town (`map_town`) beside the lantern art. | OK; the picture is for the builder |
| 158 | P3 | 1.9: a lesson over the loading card | A big town and a lesson due: Luma's spotlight came at once, over "Luma is lighting the lamps…", pointing at something not drawn yet. The first steps already waited for the pictures; the lessons now do too. | PR #143, merged |
| 159 | - | 1.9 round 5 and 6: festival and new pictures | Dream Theater Night (16 April 2027) after five weeks away, the late buildings' own pictures at Town Level 38, new menus and mark, the dream chest's opening. A phone downloads 56 MB at 14e4c25 (limit in CI 70); the pictures went from 21 MB (1.8) to 49.5 MB (art-1.9). | OK; size to keep an eye on |
| 160 | P2 | 1.9: bedtime dream after midnight | The Bedtime button calls until 04:00, but the dream's day turned at midnight: tucked in at 00:30 it did not open that morning but a day late, and tucked in at 23:50 it said "Good morning!" at 00:00. The night now ends at 04:00 everywhere. | PR #144, merged |
| 161 | P3 | 1.9: Bedtime sheet on a small phone | 320x570 with the largest text: "Gath/er", "Wea/ve", "Deliv/er" broke in two; a tapped old postcard opened out of sight above. | PR #145, merged |
| 162 | - | 1.9 round 7 at 4997eed | Bedtime dream from evening to morning, change of pick, postcard and album; Star Shower, Lantern Festival, Pearl Regatta, Caravan Fair; code of the dream jar widget read. CI builds the widget on Android 7, 11, 14 to 17: drawn on all. Android 14: no WebView crash in these runs. Android 7: 4 of 11 later starts in one run crashed in the emulator's own library, just within the limit of 4. A phone downloads 62.3 MB (limit 70). | OK; the widget on a real home screen and the share sheet still need a phone |
| 163 | P2 | 1.9: a card cut off in the Upgrades tab | Upgrades, a building, "More": the sheet did not scroll, and on a small phone the last 32 to 226 pixels could not be reached. | PR #148, merged |
| 164 | P3 | 1.9: Town Level sheet, big text | "Level 15 brings …" ran off a 320x570 screen with the largest text. | PR #147, merged |
| 165 | P3 | 1.9: landmark sheet, big text | "+N% for the town" ran off the same screen. | PR #149, merged |
| 166 | - | 1.9 full test on a7fd467 | **Random play**: 14 starts (new, four 1.8 saves, nine 1.9 saves) on 4 screens (411x860, 320x570 with double text, 360x640 with 1.3, tablet 800x1280): taps, rapid taps, drags, back, days forward and back, killed and reopened; four passes of 56 runs, the last two after the fixes and one of those with no ads, shop or cloud. Rows 163 to 165 came from it; in the last pass no error, no damaged number. **1.8 saves** opened after 0, 10 and 100 hours and with the clock 2 days back: gems, looms and level kept, pay for 8 hours at most, Homecoming after 100. **New player**, 25 minutes: Town Level 6, no dead end. Suite with the three fixes: 2176 passed, 1 skipped. | OK |
| 167 | - | 1.9: floating words in the Stargarden | Opacity reaches 1.0000000000000002 (`garden_scene.dart`, `(1 - t) / 0.3`): stops debug builds and tests now and then, nothing in a release build. | Fixed by the builder (`fadeOut`) |
| 168 | - | 1.9 final: af8d3a3 | What changed since a7fd467: last pictures, world map, widget pictures, the moved cottage (free of the Fountain), `fadeOut`: looked at, OK. Suite 2178 passed, 1 skipped. Random play 56 of 56 clean (ads, shop and cloud off). CI: app, six Androids, device play-through green; 62.7 MB for one phone. The published test APK 1.9.0 is built from this commit, has the same signing key as 1.8.0 and a higher version code (10900 after 10800), so it installs over it. | OK. Real phone still needed: widget on a home screen, share sheet, sound, smoothness, payments, push, real ads |
| 169 | P2 | 1.9.1: more gems taken than asked for | "Spend 80 gems?" for missing dreamlight took 140 when a 2x boost ended while the question was open; a Shop bag that promised 30.2K gave 15.3K. | PR #151 |
| 170 | P3 | 1.9.1: map arrows on the new buttons | The row of the three steps pushed the bars down, the "this way" arrows did not move: they lay on Gifts and Pass, and under the mission bar on a phone with a notch. | PR #152 |
| 171 | P3 | 1.9.1: "More tomorrow" when a break is enough | After the 20th ad of a sitting, Dreamlight and cards said "More tomorrow", the slowest building "Back soon", the builder "30 min less" on a dead button. | PR #150 |
| 172 | - | 1.9.1 test on aae62d4 | New player, 25 minutes, and to Town Level 3 again with the first loom's helper hired: no dead end. 1.8 save at 320x570 with double text, 1.9 save at Level 38, all new pages at 320x570, 568x320, 640x320 and 1280x800: nothing cut off. Double taps on "Get it now" charge once. Visitors come every 4.3 to 5.9 minutes, the first after about 11. Free gems: 17 a day in week 1, 16 after (`tool/simulate.dart 14`). Random play 56 of 56 clean. Suite with the three fixes: 2198 passed, 1 skipped. CI: Android 7 failed one smoke run in the emulator's own library and passed another. | OK |
| 173 | - | 1.9.1: ads in the first minutes | The simulated player who takes every ad is at Town Level 10 after 5 minutes (17 to 25 for the others): the dreamlight gift is 15 minutes of what every building would earn with helpers. | For the builder: a smaller gift, or a later one, below about Level 5 |
| 174 | P3 | 1.9.1: "1 gems", "+0 gems" | The daily chest says "Claim 1 gems" on most days; achievements that pay shards alone showed "0" with a gem on the button and "+0" in the pop-up. | PR #154 |
| 175 | - | 2.0 events (PR #153, 1449c3e) | **Rules**: 12 simulated years of play, 52 main events each: no lost goal, ticket or gem, the big prize by the 10th spin at the latest; six tasks on every one of 40 Mondays for 18 saves from Town Level 1 to 38 (but while Opening Night runs, as planned). The week also right on the clocks of India, Egypt, New York and Chile. **Screens** at 360x760: Dream Rush, wheel (stops on the prize it pays), main event, Opening Night, week strip. Random play 56 of 56 clean. Suite with PRs #150 to #152 and #154 merged in: 2219 passed, 1 skipped, no conflicts. CI green on six Androids. | OK |
| 176 | P3 | 2.0 events: arrows on the event button | The event button sits under Pass, 64 points lower than the 1.9.1 buttons: the "this way" arrows lie on it, also with PR #152. | Done in town-2.0: the arrows keep clear of both columns of icons |
| 177 | P2 | 2.0: finished mission hidden | A small mission that fills a wait stayed on the card, not begun, after the story's building was done: its reward could not be taken. | PR #155 |
| 178 | P2 | 2.0: grey Upgrade buys when held | In the hiring lesson the grey button ("First hire a helper!") bought upgrades when held, and spent the savings. | PR #156 |
| 179 | P2 | 2.0: gems paid, nothing bought | Gems to finish an upgrade at a loom without a helper bought nothing when the light then also paid for a helper. | PR #157 |
| 180 | P3 | 2.0: tiny 2x line | With 2x running the line under the dreamlight was drawn at 6 to 9 points on phones 400 to 430 wide. | PR #158 |
| 181 | P3 | 2.0: two best things | The town's price tag said Hire, "Best next" said Upgrade, for the same loom. | PR #159 |
| 182 | - | 2.0 rounds 1 to 5 and 7 (town-2.0 3fbeba6e with events-2.0 a0a1de72 and PRs #155 to #159) | Suite 2283 passed, 1 skipped; random play 56 of 56 clean. New player: first helper at 3:20, second loom at 6:50, Town Level 3 at 8:45. PRs #150, #151, #152, #154 are in. Seen at 411x860 and 360x640: lessons, strip, chest, 2x, price tags, card, Build, Upgrades, Shop, gifts, build timer, visitor; at 320x570 with double text the town. Not seen by hand: welcome back x3, the pass card, the left-hand setting (the suite covers them). | OK |
| 183 | P3 | 2.0: wide, low windows | In a landscape window (split screen, some tablets; phones are locked to portrait) the Friends button covers part of a price tag. | Open, rare |
| 184 | P2 | 2.0: event pictures vanish on dark | The Lullaby Concert's music note showed as two dots on the event button, week strip, badge and page; the anchor of "Faraway ports" (Treasure Tide) as one. | PR #161 |
| 185 | - | 2.0 combined (town-2.0 62636d47: #153, events part 2, PRs #155 to #159 all merged) | Suite 2292 passed, 1 skipped; random play 56 of 56 clean. Seen: wheel page, Treasure Tide's page and goals, the week strip with the month's name, ten badges, the Festival Lawn with ten prizes and its tap. The Dream Rush page was last seen before this merge. The fixes of rows 177 to 181 are checked by their tests in the suite. | OK |
| 186 | P2 | 2.0.0 test build: an event ends without a word | After a full Treasure Tide the unspent doubloons were gone. They become dreamlight, but nothing said so. Goals reached in the last hours away were silent too if the next event had begun. | PR #162 |
| 187 | - | 2.0.0 test build (d3c40095) over 1.9.0 | The two published APKs on Android 8, 11 and 15 emulators (branch qa/20-upgrade-check, never merged), with a new town, a Town Level 12 and a Town Level 30 town: installs over it, levels, gems and earnings kept, no crash, saved again after the next start. The first Android 15 run used a save file the game could not read (written wrongly by the test), so it was repeated. | OK |
| 188 | - | 2.0.0 test build: first hour as a new player | By script on the real screens: first helper 3:06, Town Level 5 at 16, 8 at 39, 9 at 53 minutes. The script taps slowly: its second loom came at about 4 minutes; the game's own quick-tap test has it within 2. No dead end. | OK |
| 189 | - | 2.0.0 test build: one full event | Treasure Tide, Thursday to Sunday, four visits of 4 minutes a day by a steady buyer: bronze by the second visit, gold and its Star Chest on Thursday evening, all ten goals by Saturday morning. Welcome back x3 seen (20 gems, price shown). | OK |
| 190 | P3 | Slow emulators: Luma speaks over the loading card | On the emulators the town's pictures take a minute or more, and a lesson's bubble can show over "Luma is lighting the lamps…". Same in 1.9.0. Not seen on a quick start; worth a look on a slow phone. | Fixed by the builder in e61ddff6, rest in #164 |
| 191 | - | With #162 | Suite 2296 passed, 1 skipped; random play 56 of 56 clean. Night Pass card stays closed after the X, Back and a tap beside it. | OK |
| 192 | P2 | "Retry" did nothing | When the town's pictures can't be loaded the game offers Retry, but the map's own tap area lay over the button, and Luma's first lesson too for a new player. The only way on was to close the game. The button's old test showed it alone. | PR #165 |
| 193 | P3 | Leaving while the town loads | Luma's 20-second limit counted time in another app: back from a call, the loading card was gone and she spoke over an empty meadow. Shown by a test with slow pictures; on the emulator loading ended in the background, so it did not show there. | PR #164 |
| 194 | - | Luma on a slow device | Android 15 emulator, first start, e61ddff6 and #164: over about 100 seconds of loading the card stays and Luma is quiet; she starts once the town is there. | OK |
| 195 | - | Event-over banner | Quiet when all was spent and nothing more was earned; its tests pass. | OK |
| 196 | - | 30-day pacing, e61ddff6 | All targets met. Free player: Town Level 15 on day 1.0, 30 on day 6.0, 40 on day 12.5, 45 on day 20.0, 50 on day 28.9; no day without news. Six ads a day: 1.33x as fast; three short visits: 0.66x; heavy player: 2.29x, level 56 after 30 days. | OK |
| 197 | - | What gems buy, for the owner | The script's payer only buys builders. Players who put gems into the 24-hour dreamlight bags (300 gems): 4,500 gems from day one (the largest pack, 15 bags) reach level 45 on day 19.7 instead of 20.0; 20,000 gems on day 15.9. Money buys hardly any lead, as planned, but such a buyer may feel the pack did little. One way of spending only. | For the owner |
| 198 | - | Random play and suite | Suite on e61ddff6: 2298 passed, 1 skipped. Random play on e61ddff6 with #164 and #165, pictures failing or hanging at random: 56 of 56 clean. The timestamps of finished research drop to 0 on reload; harmless. | OK |
| 199 | - | Odds before a play is bought (29a0e567) | Read against the draw: the numbers match. Its tests and those of #164 and #165 pass together; the full suite was not run on it here. | OK |
