# Dreamloom

A cosy idle game for Android about a sleeping town whose dreams have gone
dim. Built with Flutter.

> **In testing, not released yet.** The first row of pictures is from 1.3,
> the second from 1.6; details may still change.

| Luma's story | The guide | The town | Nightmare Run | Bottle the Nightmare | A companion wakes |
|---|---|---|---|---|---|
| ![](docs/screens13/intro_1.png) | ![](docs/screens13/guide_well_1.png) | ![](docs/screens13/world_demo.png) | ![](docs/screens13/minigames_run.png) | ![](docs/screens13/minigames_bottle.png) | ![](docs/screens13/nook_hatch_reveal.png) |

| The world map | The Sleepsea | A dive | The Stargarden | The Hourglass Dunes | The ride there |
|---|---|---|---|---|---|
| ![](docs/screens16/world_map.jpg) | ![](docs/screens16/sleepsea.jpg) | ![](docs/screens16/dive.jpg) | ![](docs/screens16/stargarden.jpg) | ![](docs/screens16/dunes.jpg) | ![](docs/screens16/ride.jpg) |

## The game
- **Luma**, a small lantern-moth who keeps the dream looms lit, tells the
  story in a short, skippable intro and then guides you. A pointing finger
  shows exactly where to tap, and Luma explains each new thing as it
  unlocks.
- **The dream loop:**
  - Tap the **Moon Well** to draw moonlight.
  - The **looms** spin it into dreams.
  - The **Dream Post** delivers dreams to the sleeping houses for
    dreamlight.
  - Hire keepers and each step runs on its own, even while you're away.
- **A big night map** you can pan and zoom, with **nine districts** that open
  one by one from under the mist: Lantern Square, the Loomworks,
  Sleepwalk Boulevard, Market Square, Stargazing Hill, Nightmare Edge and
  the Moon Gate, then **Harbour City** and the **Sky Isles** beyond the
  gate.
- **Minigames** in Nightmare Edge:
  - **Nightmare Run:** fly Luma past nightmares; a few plays a day.
  - **Bottle the Nightmare:** trace a loop to catch them; play any time,
    with a short cooldown.
- **Companions:** a tamed nightmare sleeps a night in the Companion Nook and
  wakes as a dream pet, a friendly ghost or, rarely, a guardian. Each gives
  the town a small boost.
- **Three islands (1.6)**, found by boat as the game goes on, each with its
  own play, story and currencies, and gifts that travel home:
  - **The Sleepsea** (from Town Level 12): dive for lost dreams, plant a reef, send
    a crew.
  - **The Stargarden** (from Town Level 18): grow and cross stars, light the
    night sky.
  - **The Hourglass Dunes** (from Town Level 25): plan caravan routes, watch
    prices and storms, wake the Sandman.
- **Festivals** every two weeks, in the town and on each island in turn.
- **Town Levels:** the town grows with everything you buy and never starts
  over. Each level opens something new to build, with builders who take
  their time (or a few gems). Missions, requests, rare dreams and events
  keep each night fresh.

More 1.3 art: [docs/art3d](docs/art3d) (the map, districts, Luma and the
townsfolk). The 1.2 town is in [docs/town](docs/town).

## Install a test build (Android)
1. Download the APK only from this repo's
   [Releases page](https://github.com/mnikhil1011/dreamloom/releases).
   Test builds are marked "Pre-release". Don't install Dreamloom APKs from
   anywhere else.
2. Open the file on your phone. Android asks once to allow installs from
   your browser or file app.
3. **If you have 1.2.1 or older installed:** uninstall it once before
   installing 1.3. Older test builds were signed with a different key, so
   Android won't update them. This one uninstall loses the old progress,
   unless cloud save was on.
4. **From 1.3 on:** install each new build over the old one. Your progress
   is kept.
5. Going back to an older build isn't supported.

Test builds are not the Play Store version. When the game is on the Play
Store, uninstall the test build once to switch. Details are in
[RELEASE.md](RELEASE.md).

## Run it
```
flutter pub get
flutter run                 # debug: test ads, no Firebase needed
```

## Check everything (what CI runs)
```
dart format --output=none --set-exit-if-changed lib test tool integration_test
flutter analyze
flutter test --coverage
dart run tool/check_coverage.dart coverage/lcov.info lib/game/ 90
dart run tool/simulate.dart          # balance targets
dart run tool/simulate_world.dart 180 --check   # 180 days with the islands
cd functions && npm ci && npm test   # invite server (npm run test:emulator for Firestore)
```

On a phone or emulator: `flutter test integration_test`.

## Layout
| Path | What |
|---|---|
| `lib/config/balance.dart` | every number in the game |
| `lib/game/` | pure-Dart engine and state (no Flutter, no clock) |
| `lib/services/` | save, ads, billing, analytics, audio, consent, invites: interface + fake, real ones in `real/` |
| `lib/app/` | controller (Riverpod), theme, app shell |
| `lib/ui/` | screens, widgets, town painter |
| `functions/` | invite server: Cloud Functions + Firestore |
| `tool/` | balance simulator, asset generators, coverage check, site builder |
| `store/` | listing text, screenshots, icon, feature graphic, Play Console answers, privacy policy |
| `docs/` | website: privacy policy and app-ads.txt |
| `test/` | unit, widget, play-through and screenshot tests |

Regenerate assets: `python3 tool/gen_svgs.py`, `python3 tool/gen_sounds.py`,
`node tool/render_icons.js`, `CAPTURE_SCREENSHOTS=1 flutter test test/screenshots`,
`python3 tool/build_site.py you@example.com`.

See [RELEASE.md](RELEASE.md) to ship, [ROADMAP.md](ROADMAP.md) for what comes
next and how releases are branched, and [DECISIONS.md](DECISIONS.md) for
choices made during the build.
