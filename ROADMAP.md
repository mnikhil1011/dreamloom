# Dreamloom roadmap

What comes after 1.0, and how releases are cut. The plan follows SPEC.md
"Updates after launch": small updates every 3–4 weeks, chosen by what the
analytics say. One rule outranks everything below: **if 1-day retention is
under about 30% after launch, fix the first ten minutes before adding any
new content.**

## Release branches

```
main ──●──●──●──●──●──●──●──●──●──────●──●──▶   (always green; next minor)
        \                \             ↑
         \                \     merge fix back
          release/1.0 ─●──●──●(v1.0.1)
                       ↑
                    v1.0.0
```

- **main** is always green (format, analyze, every test, coverage, simulator,
  server tests, the bundle build, emulator tests). New work lands here
  through short-lived branches: `feature/<name>`, `fix/<name>`.
- **release/X.Y** is cut from main when a version goes to the closed test.
  It only takes fixes: no features, no balance changes. Each fix goes in
  through a `fix/` branch into the release branch, then is merged back to
  main the same day so nothing is lost.
- **Tags** `vX.Y.Z` on a release branch build the signed bundle (the
  "Release bundle" workflow). The workflow refuses a tag that doesn't match
  `pubspec.yaml`.
- **Version codes** are `major*10000 + minor*100 + patch` (1.0.0 → 10000,
  1.0.1 → 10001, 1.1.0 → 10100). They only ever go up, whatever the branch,
  and `tool/check_version.sh` enforces the rule in CI.
- **Play tracks:** a tag goes to internal testing first, then closed
  testing, then production as a staged rollout (20%, watch crashes and
  reviews for 2–3 days, then 100%). Halt the rollout in Play Console if the
  crash rate rises; fix on the release branch and tag a patch.
- **Hotfixes** for a version in production: branch `fix/<name>` from
  `release/X.Y`, tag `vX.Y.(Z+1)`, merge back to main.
- **Balance changes** go in minor versions only (or, from 1.1, through
  Remote Config, with no release at all). Every balance change must keep the
  simulator and the first-ten-minutes test green and is written down in
  DECISIONS.md.

## 1.0.x: first two weeks after launch
Fixes from crash reports, the pre-launch report and reviews only.
- Watch Crashlytics daily; any crash affecting more than 0.5% of players is
  a patch.
- Check the tutorial funnel (`tutorial_step` events): where do players stop?
- Check the first-session numbers against the tests: 3 looms by minute 10,
  first helper by minute 20, first Dawn at 60–120 minutes.

## 1.1: about a month after launch
- **Nightmare Hunt**: a short grid puzzle where the player clears
  nightmares from a board for shards and cards. It reuses the nightmare
  art and gives the daily session a skill-based extra.
- **Remote balance tuning** with Firebase Remote Config: the numbers in
  `lib/config/balance.dart` become defaults that the server can override,
  with the simulator run against any new values before they go live.
- **"Storage full" notification** when offline earnings hit the cap (asks
  permission first, off by default).
- **Interstitial test** on a small share of players, measured against
  retention, removed if day-7 retention drops.
- **Hindi** translation, then other top-market languages.
- **First-session funnel event**: seconds to each tutorial step, to tune
  the first ten minutes with real data.

## 1.2: month 2
- **Towns and content screens.** The engine for Harbour City, the
  Floating Isles, the Moon Tree, helper cards, missions, commissions,
  collections, the dream jar and events is done (see DECISIONS.md,
  "Content depth"). This release ships their screens.
- **Monthly Night Pass**: a free track and a paid track of rewards for
  missions and Dawns, reset monthly.
- **Weaver outfits and charm slots**: cosmetic outfits, and charms that
  hold small perks, bought with stars or earned from events.
- **Full Moon weekend**: an event with double earnings.
- **Music**: one licensed or CC0 night-time track. The Music toggle in
  Settings comes back with it (hidden until then; the saved setting is
  already kept).

## 1.3: month 3
- **Cloud save and achievements** through Play Games Services.
- **Weekly dream leagues** of about 30 players at a similar stage,
  ranked by event-style points, with promotion and relegation. These
  replace the plain weekly leaderboard.

## 1.4: month 4
- **Cosmetic town themes** (lantern festival, snowy night) for stars or
  money.
- **Preview video** for the store listing.

## 2.0: when Android earnings justify it
- **iPhone version** from the same code. Needs a Mac and Apple's yearly
  developer fee.

## Ideas waiting for data
Not scheduled; each needs a reason from analytics or player feedback first.
- **Prestige upgrades for moonstones** (spend moonstones on permanent
  perks) if late-game nights get repetitive after Dawn 10.
- **Helper personalities**: small idle animations and lines per helper, to
  give the town more life.
- **Tablet layout**: two columns on wide screens.
- **Purchase verification on a server** if refund abuse shows up (1.0
  checks purchases on the phone, as the spec decided).
- **Stronger invite abuse checks** (for example Play Integrity device
  verdicts on the server) if fake friends show up in the invite numbers.
- **Accessibility pass** with TalkBack users beyond the automated labels.

## Engineering upkeep
- Keep Flutter, plugins and the Play Billing Library current; Play requires
  new Billing Library versions on a yearly schedule.
- Raise targetSdk every August, as Play requires.
- Keep the emulator job in CI green; add an Android 7 (API 24) emulator run
  before each minor release.
- Regenerate store screenshots after any visible UI change
  (`CAPTURE_SCREENSHOTS=1 flutter test test/screenshots`).

## After 1.3 (from the fun-gap research)
- More minigames, each in its own building (the design is in DECISIONS.md, "Minigames in buildings"). 1.3 ships Nightmare Run and Bottle the Nightmare; next come:
  - Night Flight (Luma's Perch, 5 a day);
  - Conveyor Sort (Sorting Hall, unlimited with a cooldown);
  - Constellation Trace (Observatory, 1 a night);
  - Haggle (Merchant's Stall, 3 a day).
- Companions, part 2 (pets, friendly ghosts and guardians): cosmetic variants (colours and accessories from events and rare sets), more companions from other minigames and towns, interaction animations, and companions helping at stations. 1.3 ships 9 companions, hatching, one active slot, feeding and levels.
- Timers of different lengths: some actions take minutes, others hours or days.
- Cosy decorations placed by the player that raise house pay.
- Resident stories: 5 steps each, ending in a postcard collection.
- Later: weather and seasons.
