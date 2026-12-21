# Dreamloom

Spin dreams for a sleeping town. An idle game for Android, built with
Flutter from [SPEC.md](SPEC.md).

## The town

| Start | First minutes | Mid game | Late game |
|---|---|---|---|
| ![](docs/town/grow_1_start.png) | ![](docs/town/grow_2_first_minutes.png) | ![](docs/town/grow_3_mid.png) | ![](docs/town/grow_4_late.png) |

| Harbour City (high tide) | Floating Isles |
|---|---|
| ![](docs/town/town_harbour.png) | ![](docs/town/town_isles.png) |

All town art is original vector art drawn in code
(`lib/ui/town/town_art.dart`). `CAPTURE_SCREENSHOTS=1 flutter test
test/screenshots` re-renders these pictures and the store screenshots.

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
