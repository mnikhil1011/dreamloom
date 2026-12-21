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
| 10 | Medium | Share / crash rate | A double tap on **Share** (Friends) makes share_plus throw `Share callback error` for the second call; the uncaught error is sent to Crashlytics as **fatal**, inflating the crash rate the release rules watch. | Fixed in #10 (`qa/fix-double-share-tap`) |
| 11 | Low | Performance | New town art: the cached ground image is keyed on the widget size, and the town's height animates (46% ↔ 22%) for 250 ms on every tab switch, so the ground is re-rasterised (`toImageSync`, full width) on each animation frame. Likely jank on low-end phones during tab switches. Suggest keying on width/dpr only, or caching at the tall size and clipping. Builder's area, not changed. | Open (reported) |
| 12 | Low | Layout | At font scale 1.6–2.0 on a 360 dp phone the tutorial banner grows to ~4 lines and, with the town at 46% of the height, the list shows about one card; the nav label "Upgrades" is cut to "Upgrade". Playable, but cramped. | Open (reported) |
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

### Test coverage added
- #6: randomized engine invariants (5 seeds × 3,000 random actions incl.
  clock jumps both ways; state sanity and exact save round trips).
- Regression tests for every fix above (controller, billing mapping,
  invites client).
