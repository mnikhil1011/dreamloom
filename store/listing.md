# Play Store listing

Paste these into Play Console > Grow users > Store presence > Main store listing.

| Field | Value |
|---|---|
| App name (max 30) | Dreamloom: Idle Dream Town |
| Short description (max 80) | Spin dreams for a sleeping town. It keeps dreaming even while you’re away. |
| Full description | contents of `store/description.txt` |
| App icon | `store/icon_512.png` (512 x 512) |
| Feature graphic | `store/feature_graphic.png` (1024 x 500) |
| Phone screenshots | `store/screenshots/1_town.png` … `6_welcome_back.png` (1080 x 1920), in that order |
| App category | Game > Simulation |
| Tags | Idle, Casual, Relaxing, Single player, Offline |
| Contact email | your support email (fill in) |
| Website | your GitHub Pages address, for example `https://YOUR-GITHUB-NAME.github.io` |
| Privacy policy | `https://YOUR-GITHUB-NAME.github.io/privacy.html` |

## Screenshot captions

Play doesn't show captions on screenshots; use these if you add text to the
images later or for a promo post.

1. **1_town.png**: Spin dreams for a sleeping town
2. **2_first_minutes.png**: Tap a loom to weave your first dream
3. **3_helpers.png**: Hire sleepy helpers to keep the looms spinning
4. **4_upgrades.png**: Upgrades that make every dream sweeter
5. **5_dawn.png**: End the night with Dawn and grow stronger
6. **6_welcome_back.png**: The town keeps dreaming while you're away

To regenerate the screenshots after UI changes:

```
CAPTURE_SCREENSHOTS=1 flutter test test/screenshots
```
