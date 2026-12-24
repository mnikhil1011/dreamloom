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
  Remote Config, with no release at all: store/remote_config.md). Every balance change must keep the
  simulator and the first-ten-minutes test green and is written down in
  DECISIONS.md.

## The way to launch (approved by Nikhil on 24 December 2026)

| Version | What | Who plays it |
|---|---|---|
| **1.6** | Everything built so far: the town, three islands, the Night Pass, the optional ad offers | closed test, 12 or more testers for 14 days in a row |
| **1.7** | Social features | closed test |
| **1.8** | Easy to understand: the town shows how it works | open test |
| **1.9** | What the open test asks for, no new systems | public launch |

### 1.6: closed test
- Test builds 1.6.x go to QA first. A build goes to the closed test when QA
  has no open finding that costs a player progress or money.
- What only a phone can tell: frame rate, warmth, sound, battery. Fifteen
  minutes on a real phone before the first tester gets it.
- Watch the funnel (`milestone` events), the day 3 and day 10 surveys, and
  crashes. **1-day retention under about 30%: the first ten minutes come
  before anything in 1.7.**

### 1.7: social features
Built on branch `social-1.7`, behind the switch `SOCIAL`: friends, staged
invites, gifts, visits, the weekly league, clans, chat with filter, reports
and review, account deletion, notifications. It needs the server
(`functions/`), so Firebase must be set up first (RELEASE.md).

Left for later: chat rooms by language, a "family friendly" mark on clans,
one phone counting once for invites, Play Games accounts.

### 1.8: easy to understand, and the open test

The only focus (Nikhil, after playing): a new player understands the game by
looking at it. Keepers carry what they make, the first four looms, the well
and the Post share one screen, and buttons come when they are of use.
Co-op events, planned here before, wait for a later version.

### 1.9: public launch
- Staged: 20%, then 100% after 2 to 3 quiet days.
- **Opening Night** runs for everyone who starts in the first 60 days; its
  last day is a remote value (`opening_until_day`).

## Left out of 1.6 on purpose
- Looks 7 and 8 of the buildings, two more minigames and
  the Tide Turn.
- Hindi, a two-column tablet layout, a photo mode, companions that grow up.

## After launch, when the numbers ask for it
- **Dreamkeeper's Club** (a subscription), event packs and an event booster.
- **iPhone version** from the same code. Needs a Mac and Apple's yearly fee.
- **Purchase verification on a server** if refund abuse shows up.
- **Stronger invite checks** (Play Integrity) if fake friends show up.

## Engineering upkeep
- Keep Flutter, plugins and the Play Billing Library current; Play requires
  new Billing Library versions on a yearly schedule.
- Raise targetSdk every August, as Play requires.
- Keep the emulator job in CI green; add an Android 7 (API 24) emulator run
  before each minor release.
- Regenerate store screenshots after any visible UI change
  (`CAPTURE_SCREENSHOTS=1 flutter test test/screenshots`).
