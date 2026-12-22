# Dreamloom TODO: gap analysis against top idle games

QA compared what is **in the repo today** (main @ 9823f8c, 22 December 2026)
with Egg, Inc., AdVenture Capitalist, Idle Miner Tycoon, Idle Supermarket
Tycoon, Cookie Clicker and Gold & Goblins. Each idea below has a Dreamloom
twist rather than a copy of those games. The comparison covers visuals and
feel, systems, progression depth, retention, monetisation placement,
settings and quality of life.

**What 1.0 already does well:** the animated isometric town (three looks),
loom cards with milestones, helpers, Dawn prestige with moonstones, the
daily chest streak, nightmares to tap (some offer a rewarded ad), the 2x
boost, Welcome back with an ad for x2, invites, achievements, a careful save
(tmp/bak, migrations), cloud save through Play Games, and a smoke test that
launches the release APK.

**Update for 9823f8c:** the content screens have landed (commissions on
the Town tab, rare dreams, Morning Murmur, the card album, missions, the
Moon Tree, the journal, collections, the event screen, and a choice of town
at Dawn). Items that are now done are marked **done** below. What's still
missing is mostly feel and first-session polish, plus the return-to-nothing
trap after the first Dawn (playtest, PLAYTEST.md #1).

Effort: S = under a day, M = 1–3 days, L = a week or more.
Owner: **builder** (main session) or **QA** (tests, tools, reports).

## v1 must-have

| # | Item | Why (what the others do) | Effort | Owner |
|---|------|--------------------------|--------|-------|
| 1 | **Whole loom card spins** (PR #12, **merged**) and the tutorial points at the icon with a pulsing ring | A new player taps the words "Flying dreams" and nothing happens (seen on the emulator). Every comparison game makes the first tap impossible to miss: a giant cookie, a big egg button. | S | QA (fix), builder (ring) |
| 2 | **done in e8fe04d (check on device)**: **Lucid moments on screen**: a sparkle drifts over the town, tap it for the bonus | Golden cookies and Egg Inc's drones are the most-loved "look up from the list" moment. The engine already schedules them (`LucidMoments`), so this needs only a widget and a tap. It gives the town scene a reason to be watched. | S | builder |
| 3 | **done**: **Commissions panel** (one slot in 1.0): a townsperson card with a target, a timer and a reward | Idle Miner and Supermarket Tycoon keep sessions going with short timed goals. Dreamloom's mid-game (minutes 20–60) has only "buy the next level". The engine is done and fixed (PR #13). | M | builder |
| 4 | **done (missions sheet)**: **Daily missions strip** (3 dailies, no weeklies yet) | Every comparison game has a daily checklist. It is the main day-2 and day-7 retention hook, it costs nothing to run, and `MissionRules` is ready. | M | builder |
| 5 | **Upgrade feedback ("juice")** (a milestone float exists; it is clipped at the card edge, PLAYTEST #6): a number pops on buy, a milestone banner at 25/50/100 ("Speed x2!"), and the card shakes when a milestone is near | AdVenture Capitalist's milestone unlock banner and Egg Inc's research pop make buying feel good. Today the level text just changes. | S | builder |
| 6 | **Buy mode "Next milestone"** in addition to x1/x10/x100/Max | Standard in AdVenture Capitalist and Idle Miner. It saves taps and shows the next goal. | S | builder |
| 7 | **Offline cap shown on Welcome back** ("Your helpers worked 8h of your 14h away") and a "storage" bar on the Town tab | Idle Miner and Egg Inc show the cap plainly, so players know to come back, and the offline-cap upgrade gets a reason to exist. | S | builder |
| 8 | **The tutorial banner follows the tab**: hide or rewrite "Tap Flying dreams…" when it can't be done on the current tab (Shop, Dawn) | The device run shows the step-1 banner on the Shop tab, where it covers the bottom two items on a small screen. | S | builder |
| 9 | **Shop prices that never load** ("…" forever with no Play or no network): show "Store unavailable, try again" after 10 s | The device run showed "…" on every product in airplane mode and on an emulator without Play. The others show a clear error. | S | builder |
| 10 | **First-session pacing check on a device**: a tool that plays 60 minutes on the emulator and records the time to 3 looms, the first helper and the first Dawn | ROADMAP's own launch rule ("fix the first ten minutes first") needs a number from the real build, not just the simulator. | M | QA |
| 11 | **Notification "Your helpers' storage is full"** (opt-in, after the first Dawn) | Brought forward from 1.1. Egg Inc and Idle Miner rely on it for return visits, and Dreamloom has no reason to reopen the app other than memory. | M | builder |
| 0 | **Don't let the first Dawn lead to an empty return**: Dawn removes every helper, so Dawn followed by 3 h away pays 0 with no Welcome back. Warn at the Dawn confirm, or give the `startHelpers` perk for loom 1 at the first Dawn | Egg Inc and AdVenture Capitalist make the first prestige feel like a gain at once. Here it feels like losing everything (PLAYTEST.md #1). | S | builder |
| 12b | **Rare-dream banner collapses** to a chip after a few seconds, and achievements pop a toast so stars arrive in night 1 | In the playtest the banner covered the town for 60 minutes, and 22 achievements went unclaimed with 0 stars (PLAYTEST.md #3, #4) | S | builder |
| 12 | **Accessibility basics**: text scale up to 1.6 without clipping, and tablet text that isn't tiny | At font scale 2.0 the loom cards wrap to 4 lines. On a 10" tablet the shop text is about 9 pt (device run 3 screenshots). | M | builder + QA (golden tests) |

## v1 nice-to-have

| # | Item | Why | Effort | Owner |
|---|------|-----|--------|-------|
| 13 | **check**: **Dream jar as a visible jar** in the Shop that fills as you play, with the purchase once full | Gold & Goblins and Idle Miner "piggy bank" offers are the top-converting small IAP, and they are honest (you see what you get). The engine is ready. | S | builder |
| 14 | **done**: **Morning Murmur ticker** under the top bar (one line of town gossip, rotating) | Cookie Clicker's news ticker gives the game a voice for very little work, and the engine is ready. | S | builder |
| 15 | **Helpers animate in the town** (a helper sprite walks to its loom house when hired) | In Egg Inc and Idle Miner you *see* the managers and workers. In Dreamloom, hiring a helper changes only a card. | M | builder |
| 16 | **Stats page** in Settings (lifetime dreamlight, time played, Dawns, best night) | Cookie Clicker and Egg Inc players love stats, and the counters already exist in `stats`. | S | builder |
| 17 | **Haptic tick on manual spin and buy** (the setting exists) | Cheap feel. Check that the toggle covers every case. | S | builder |
| 18 | **"Dawn is worth it" hint** when a Dawn would at least double the bonus | AdVenture Capitalist and Egg Inc nudge prestige at the right moment, and new players often don't understand prestige. | S | builder |
| 19 | **Rewarded-ad placement audit**: at most 3 entry points, never during the tutorial, a daily cap on free stars, "no ad available" handled | Players trust Egg Inc's clear ad offers, and complaints about ad pressure top the reviews of Idle Miner and Gold & Goblins. | S | QA |
| 20 | **Golden tests** for every tab at 320 dp, 411 dp, 800 dp and font scale 1.0/1.6 | Catches the cramping found on the device. | M | QA |

## 1.1 and later

| # | Item | Why | Effort | Owner |
|---|------|-----|--------|-------|
| 21 | **Towns 2–3 travel screen** (Harbour City, Floating Isles) with their own art | This is the "new continent" moment that AdVenture Capitalist (Moon, Mars) and Idle Miner (mines) use for long-term goals. The engine and art are in progress. | L | builder |
| 22 | **done (screen)**: **Moon Tree** (shard skill tree) | Egg Inc's epic research and Gold & Goblins' upgrades give long-term goals between Dawns. | L | builder |
| 23 | **done (album, collections)**: **Helper cards and collections** (rarity, levels) | Idle Miner's manager cards and AdVenture Capitalist's angel investors. A gacha-lite that needs careful odds disclosure. | L | builder + QA (odds tests) |
| 24 | **done (screen)**: **Events screen** (Lantern Festival 15–18 Jan 2027, so the screen is needed by then if that date stays) | Limited-time events drive return visits in AdVenture Capitalist and Egg Inc. The engine is fixed for the second event (PR #14). | M | builder |
| 25 | **Nightmare Hunt** puzzle | Already on ROADMAP 1.1. It adds a skill-based extra to the daily session. | L | builder |
| 26 | **Night Pass** (free and paid track) | The main monthly revenue line in Gold & Goblins and Idle Miner. It needs missions to exist first. | L | builder |
| 27 | **Weaver outfits and charm slots** | Cosmetics and small perks. | M | builder |
| 28 | **Weekly dream leagues** (about 30 players) | Egg Inc's contracts and co-ops are its strongest retention. Leagues are a solo-friendly version. They need a server. | L | builder |
| 29 | **Remote Config balance** | Already on ROADMAP 1.1. | M | builder |
| 30 | **Clock-change guard**: today, setting the clock back and then forward credits offline time again (main game and events alike) | Most idle games accept this and cap it. Decide whether to add a server-time check once cloud save is live. | M | builder (decision), QA (tests) |

## How this list was made
- The repo was read directly: `lib/ui/**` (what a player can see),
  `lib/game/engine/**` (what's built), ROADMAP.md and SPEC.md.
- Release APK runs on the emulator (QA device bug hunt, runs 2–4, API 34
  and 26, Pixel 6, small, tablet and large-font profiles).
- Comparison games: common knowledge of their current feature sets (store
  listings and player reviews). No assets or names are copied.
