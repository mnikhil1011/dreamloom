# Play Store listing

Paste these into Play Console > Grow users > Store presence > Main store listing.

| Field | Value |
|---|---|
| App name (max 30) | Dreamloom: Idle Dream Town |
| Short description (max 80) | Spin dreams for a sleeping town, then dive, farm and trade on three islands |
| Full description | contents of `store/description.txt` |
| App icon | `store/icon_512.png` (512 x 512): Luma. `icon_whale.png` and `icon_town.png` are for a store test later |
| Feature graphic | `store/feature_graphic.png` (1024 x 500) |
| Phone screenshots | `store/screenshots/1_town.png` … `8_world_map.png` (1080 x 1920), in that order |
| App category | Game > Simulation |
| Tags | Idle, Casual, Relaxing, Single player, Offline |
| Contact email | your support email (fill in) |
| Website | your GitHub Pages address, for example `https://YOUR-GITHUB-NAME.github.io` |
| Privacy policy | `https://YOUR-GITHUB-NAME.github.io/privacy.html` |

The name still waits for Nikhil's OK.

## Screenshots

All eight are taken from the running game with example progress, and carry
their caption in the picture (under a fifth of it, as Google asks for games
it features).

| File | Shows | Caption |
|---|---|---|
| 1_town.png | the town, busy at night | Spin dreams for a sleeping town |
| 2_sleepsea.png | a dive | Dive to the bottom of all dreams |
| 3_stargarden.png | ripe stars | Grow wishing stars above the clouds |
| 4_dunes.png | caravans on the road | Send caravans through the sleep sand |
| 5_companions.png | the companions' nook | Take in companions of every kind |
| 6_new_look.png | a building's looks | Watch every building grow up |
| 7_welcome_back.png | what the night made | It keeps dreaming while you’re away |
| 8_world_map.png | the map | One town, three islands |

To make them again after a change:

```
CAPTURE_SCREENSHOTS=1 flutter test test/screenshots/store_screenshots_test.dart
```

The icons and the feature graphic come from the game's own models:

```
node tool/render3d/store_art.js --app
```

## Video (25 seconds, to be recorded on a phone)

The first three seconds decide. No talking, the game's own music, no phone
frame around it.

| Seconds | Shows |
|---|---|
| 0–3 | a finger taps the well, dreams fly up |
| 3–10 | the town fills: lights, keepers, a building changing its look |
| 10–18 | the boat ride and the first dive, the whale coming by |
| 18–23 | ripe stars harvested, a caravan coming home |
| 23–25 | the feature graphic with the name |
