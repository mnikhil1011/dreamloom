# Decisions made during the build

SPEC.md says to ask when something is unclear. The owner gave Claude Code
full authority to decide, so each call is written down here instead, with
the reason, so it can be reviewed and changed.

## Balance
| Spec value | Used | Why |
|---|---|---|
| Moonstone divisor 1e9 | **7e7** (`Balance.moonstoneDivisor`) | With 1e9 the first Dawn gave 1–2 moonstones, too little to feel. 7e7 gives about 10 at the first Dawn. |
| Moonstone bonus +2% each | **+10%** (`Balance.moonstoneBonus`) | With +2% the second night was barely faster, failing the "each Dawn sooner" target. |
| — | Start with loom 1 at level 1 and 0 dreamlight | The first tap pays at once, which the tutorial needs. |
| Loom upgrade cost factors 2500, 250000, 25e6 × base cost | **1000**, 250000, 25e6 | The tutorial's last step ("buy an upgrade") came at 5.5 min; at 1000 it comes at 4.4 min, inside the spec's "first five minutes". |
| — | Global upgrade costs 1e14 and 1e20; offline cap upgrades 5e4…5e10 | Placed by the simulator so something is always affordable. |

Simulator result (`dart run tool/simulate.dart`): 3 looms at 3.1 min, first
helper at 4.2 min, nights of 79.3, 54.5, 44.9, 36.4 and 31.2 min, never more
than 15 min without something to buy. Also checked with a player who taps
every 1, 2 and 4 s.

## Game rules the spec left open
- The tutorial has 5 steps (tap, level up, second loom, hire, upgrade) and can be skipped. No nightmares during it.
- Offline-cap upgrades ("Deeper sleep") are kept through Dawn; they are a convenience, not power.
- Rewards that pay "N minutes of income" (nightmares, time warps, ad bonus) use the income of every owned loom as if automated, so they stay useful before helpers.
- Invite ladder boosts (24 h) may go above the 12 h boost cap: they are gifts.
- Restoring the starter pack (reinstall) restores the purchase but not its 150 stars, which were spent.
- Ad unit IDs come from build settings; debug builds always use Google's test IDs (`AdUnitIds.forPlacement`).

## Invites
- Codes look like `DREAM-7K2Q` (no 0/O/1/I/L), 4 characters, longer if the space gets crowded.
- The server counts the 7-day window from the player's first call to the server (first launch with a connection).
- The 10-per-day cap uses UTC days. Friends over the cap wait and are promoted the next time the inviter's game asks for its rewards.
- The server records how many rewards were granted, so restoring an old backup never pays stars twice.
- "A reinstall on the same account doesn't count": a player can be linked to an inviter only once, and the restored save remembers that its code was already used, so the app won't send it again. A player who wipes the app gets a new anonymous ID, and the server can't tell them apart without a device ID, which the privacy policy promises not to collect. The first-Dawn gate (an hour or more of play per fake friend) and the 10-a-day cap keep this costly, and rewards are in-game only.

## Art direction: a living modern town (art v2)
- Feedback on v1 (pixel art): "not that pixelated ... a mix between pixel
  and modern, mainly modern, visually very very pleasing", and "a lot of
  things happening on screen". v2 keeps the map, the layout and every
  gameplay hook of v1 and replaces the look.
- Style: smooth 2.5D isometric vector art at night. Soft gradients, rounded
  forms, ambient shadows, rim light on roofs and additive glows for light.
  The only pixel touch left is the crisp, flat-shaded readability of the
  small townsfolk. All art is drawn in code (`lib/ui/town/town_art.dart`),
  so it is original and has no licences to track. Busy tycoon towns
  informed only the feel; no layout, art or characters were taken from any
  game.
- Crisp on every screen: at start the art is baked once into one texture
  at the phone's own resolution (`TownArt.bake`, 2 to 6 texture pixels per
  world unit). The camera no longer needs whole-pixel steps. The hills,
  meadow and cobbled paths never move, so they are drawn once per screen
  size into an image.
- What moves, all the time:
  - Loom wheels turn on every workshop wall, faster when working and
    boosted; working workshops breathe gently and puff dream smoke.
  - Windows flicker like candlelight; more cottages light up as the town
    grows. Lamps (global upgrades) glow, with moths circling them.
  - Dream carriers (in the loom's colour) walk cottage → workshop → well
    with swinging legs and a bob, carrying a glowing dream. Up to 4 per
    loom (more at milestones).
  - Sleepwalkers wander the ring road with drifting Zzz: 2 to start, one
    more per loom, up to 10.
  - Dreams float on glowing trails from the cottages to the workshops
    (twice as many once 5 looms are built). Dream bubbles rise from the
    cottages and pop.
  - The well shimmers. Sheep graze. Trees and banners sway. The cat naps on
    a different roof every 25 seconds, tail swishing.
  - Sky: twinkling stars, a soft crescent moon (brighter when boosted),
    shooting stars every few seconds, night birds, drifting clouds at two
    depths, aurora ribbons with the aurora upgrade, and fireflies.
- What changes on the map, as in v1:
  - Buying a loom: scaffolding, then the workshop springs up with an
    elastic bounce, dust and confetti.
  - Level 25, 100 and 300: the workshop rebuilds bigger (hut, hall, hall
    with tower, grand hall with gold trim and pennants). The old building
    shrinks away as the new one springs up.
  - Other milestones: a jump, confetti and two rings. Each level: a hop and
    sparkles. Tapping: a squash and a ring.
  - Hiring a helper: the helper drops in and works busily at the door.
  - Loom upgrades 1-3: lanterns, a flower bed, then a golden banner.
  - A glowing pin marks idle manual looms and the next affordable plot,
    whose outline pulses gold.
- Tapping a workshop spins its loom. Tapping the next plot buys it when
  affordable. Taps follow each building's outline (walls and roof); where
  buildings overlap, the one in front wins.
- Motion is pure: every position is a function of the scene clock, so the
  painter keeps no per-frame state and the tests can check it.
- Performance: one baked texture, sprites drawn as image rectangles, the
  background as one cached image, light as an additive glow sprite. It
  repaints on a 30 fps clock without rebuilding widgets.
- Reduced motion (the system's "remove animations" setting) freezes the
  scene. Purchases still change the map, without effects.

## Packages beyond the stack table
- `share_plus` for the share sheet (the spec's Share button).
- `in_app_purchase_android` to consume star packs explicitly after granting them (so a crash between payment and grant never loses stars).
- Links and the Play Install Referrer use two tiny Kotlin bridges (`MainActivity.kt`) instead of packages.

## Firebase setup
Firebase settings are passed at build time (`--dart-define`), not with a
committed `google-services.json`. Without them the game runs fully, with
analytics logged on the device and invites offline. This keeps project
settings out of git and lets CI build without them.

## Not done here
- No Android SDK was available in the build container, so the first real
  `flutter build appbundle` runs in GitHub Actions (CI). All Dart, widget,
  and server tests ran here.
