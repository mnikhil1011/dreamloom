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
| 1 | High | Save / offline | Leaving or being killed with **Welcome back** open loses the whole absence: `lastSeenMs` moves to now while the earnings live only in memory. 1 h away → 0 after reopen. | Fixed in #1 (`qa/fix-welcome-back-lost-on-kill`) |
| 2 | High | Purchases | A **starter pack paid while the app was closed** (slow UPI payment, or app died before granting) comes back through restore unacknowledged and only sets the owned flag: 0 of 150 stars, no 12 h boost, then acknowledged so Play won't refund. | Fixed in #2 (`qa/fix-unacknowledged-restore`) |
| 3 | High | Purchases | `restorePurchases()` reports purchases **still waiting for payment** as restored, so Remove ads / Golden loom were granted for free on the next launch. | Fixed in #3 (`qa/fix-pending-restore-granted`, stacked on #2) |
| 4 | Medium | Ads / rapid taps | No guard against a second rewarded ad: double tap on Collect x2 shows **two ads**; Collect tapped while the x2 ad loads pays x1 then plays an ad that **pays nothing**; two ad buttons → two ads. | Fixed in #4 (`qa/fix-double-ad-on-rapid-taps`) |
| 5 | Medium | Invites / offline | First Dawn reached **offline** is marked reported but never sent: offline Functions calls return an error map, not null, so `reportFirstDawn` counted as success. Inviter never gets credit. | Fixed in #5 (`qa/fix-first-dawn-report-offline`) |
| 6 | Low | Ads / lifecycle | If the Collect x2 ad keeps the app away > 60 s, the returning report is merged into the open one; the ad's x2 is then dropped ("already collected") and the pop-up stays. Earnings aren't lost. | Open |
| 7 | Low | Save | If loading fails completely (every file unreadable, or the save folder can't be read), a fresh game is saved at once and the next saves rotate the unreadable files away, so nothing is left to recover by hand. Consider moving unreadable files to `save.json.corrupt-<time>` first. | Open |
| 8 | Low | Save | `deleteSave` can race the 30 s autosave: an autosave of the old town queued during `deleteAll` can leave the old game in `save.json.bak`. | Open |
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
Results: see below.
