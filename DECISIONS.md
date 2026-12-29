# Decisions made during the build

SPEC.md says to ask when something is unclear. The owner gave Claude Code
full authority to decide, so each call is written down here instead, with
the reason, so it can be reviewed and changed.

## 2.0: gems, ads, clocks and taps (rounds 2 to 5)

- A free player gets 10 to 12 gems a day in the pacing run (`tool/simulate.dart`),
  50 to start with. Pier stars come every 12 hours and a landmark gives 3.
- A price that is too high turns purple and shows its gems. It opens the short
  sheet (gems, an ad when little is missing, or the wait) instead of spending
  gems at once, so nobody spends them by mistake.
- The dream jar opens only when it is full: its price always buys all of it.
- In a wait of more than three minutes a small mission fills in. Money still
  goes to the main one, and the small one leaves when nobody began it.
- One construction shows its two buttons, the others only their clock.
- A tap on a building of the flow never opens its card. Its price tag comes
  out: tap to buy, hold to go on buying, "…" for the card. The best buy has a
  smaller tag. Tags go where they hide the fewest buildings.
- A held button buys first after 450 ms, not on the press: a finger that only
  wanted to drag the map must not spend anything. A new helper is never hired by
  a held finger.
- "Next star" stops one level before a new look, since a builder makes that one.
- Long press on a price still says what the currency is; on the big Upgrade
  button and on the tags a hold buys.
- Unattended for 20 seconds far from the square, the view eases back.

## 2.0: the game in view (round 1)

- The lessons are the only gate left. Right after them the strip, the gem and
  dreamlight +, the Journal, the Shop, the Night Pass, the starter pack and
  Opening Night are all there, on the first evening. News and the second story
  still wait for Town Level 6.
- The strip has a step per chip. Each fades in when it first makes something,
  the slowest is amber, and a tap opens its building. A tap on the dreamlight
  says where it comes from; a long press explains it.
- Side icons: money and gifts left, things to play right, at most four a side.
- The mission sits right above the dock. An offer takes its place, and the
  mission comes back 1.5 s after the offer so that a late tap never hits it.
  A finished mission also drops a parcel into the town.
- One line of news (`banners.dart`) for messages, discoveries, achievements and
  places. An answer to a tap goes first. Nothing shows under a sheet, over
  Luma's finger or over the Town Level glow: it waits, three at most.
- The town keeps about two thirds of a 360 x 800 screen (it was 70%): the side
  icons are what a player looks for.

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
- Daily ad limits reset only when a later local day starts, like the chest: moving the clock or time zone back a day keeps today's counts. A lucid bonus is never longer than a fresh one, whatever the clock does.
- Ad unit IDs come from build settings; debug builds always use Google's test IDs (`AdUnitIds.forPlacement`).

## Invites
- Codes look like `DREAM-7K2Q` (no 0/O/1/I/L), 4 characters, longer if the space gets crowded.
- The server counts the 7-day window from the player's first call to the server (first launch with a connection).
- The 10-per-day cap uses UTC days. Friends over the cap wait and are promoted the next time the inviter's game asks for its rewards.
- The server records how many rewards were granted, so restoring an old backup never pays stars twice.
- "A reinstall on the same account doesn't count": a player can be linked to an inviter only once, and the restored save remembers that its code was already used, so the app won't send it again. A player who wipes the app gets a new anonymous ID, and the server can't tell them apart without a device ID, which the privacy policy promises not to collect. The first-Dawn gate (an hour or more of play per fake friend) and the 10-a-day cap keep this costly, and rewards are in-game only.
- A referral qualifies no sooner than 20 minutes after the friend's first server call, so a script with fresh accounts can't farm gifts. An earlier first-Dawn report waits, and the inviter's next reward check promotes it.
- Applying the same inviter's code again gets the same "ok", so a retry after a lost answer is safe. Any call error (App Check not ready, busy, quota) keeps the code queued instead of dropping it.
- Purchases: Play is told the purchase is done (acknowledge or consume) only after the grant is saved to disk. Otherwise the next launch's restore grants it, exactly once.
- Known gaps for later: refunds and revoked purchases aren't taken back (that needs server-side purchase checks), there's no per-player rate limit, and App Check tokens aren't limited-use.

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
- Each town looks different (only the current town's art is baked, to save
  memory):
  - Village: lavender plaster, pastel roofs, sheep in the meadow.
  - Harbour City: whitewashed walls and sea-blue and red roofs. A live sea
    fills the front corners and rises and falls with the tide. The water
    sparkles gold while the high-tide bonus can be caught. Boats bob at
    their moorings, gulls wheel, and a lighthouse sweeps its beam.
  - Floating Isles: cream stone and garden-bright roofs. The town floats on
    an island with a rocky underside, among bobbing islets and far-off
    islands. Kites fly from the edges, and wind streaks grow with the
    number of helpers (the winds twist).
  - Each loom has its own rooftop emblem (gull, chowder, lighthouse,
    mermaid, treasure, ferry, teacup storm, anchor; cloud, kite, whale,
    upside-down flower, comet, aurora, gentle giant, moon picnic).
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

## Content depth (engine)
Twelve systems that give players something new in every session for weeks.
The engine and its tests are done; most screens for them are not yet built
(see "Not done here"). Every number is in `lib/config/` (`towns.dart`,
`moon_tree.dart`, `content.dart`, `collections.dart`, `events.dart`,
`murmurs.dart`, `achievement_list.dart`). Each system has its own rules
file in `lib/game/engine/`, and `Engine` calls into them. Refused actions
return the same state object, as before.

- **Towns.** There are three towns: the Village, Harbour City and the
  Floating Isles. Each has 8 looms with unique ids (`harbour_gull`,
  `isles_cloud`, ...). Harbour numbers are the Village's ×8 and the Isles'
  are ×80. The player chooses the town at each Dawn (`Engine.dawn(s, now,
  town: t)`); `Engine.dawnTowns(s)` lists the choices.
  - Unlocks need both Dawns and days since install, so a binge can't skip
    weeks. Harbour opens at 14 Dawns and day 1; the Isles at 30 Dawns and
    day 6. Moon Tree charters lower the Dawns needed.
  - Village: shards from Dawn ×1.5. This keeps the first town worth
    revisiting.
  - Harbour: the tide multiplies income from 0.6 to 1.8 on a 10-minute
    sine wave. When the tide is above 1.6, a "high tide" bonus can be
    collected once per tide, Dawn or not. It pays 45 s of income (×3
    with Tide reader).
  - Isles: each helper on a neighbouring loom adds +25% to a loom (+50%
    with Trade winds).
- **Dream shards and the Moon Tree.** Shards come from Dawns, missions,
  commissions, achievements and duplicate rare dreams.
  - A Dawn pays by night length: 1 shard per 6 minutes, capped at 60
    minutes, so very short Dawns pay nothing extra. Paying by moonstones
    made the whole tree buyable on day 1.
  - The tree has 37 nodes in 5 branches (income, automation, lucid,
    helpers, Dawn) over 7 tiers. Tier costs are 8 / 20 / 40 / 75 / 125 /
    250 / 400; about 5,240 shards for all of it. It opens after the first
    Dawn.
  - Perks are data (`Perk(effect, value)`), and `Perks.value` reads them
    with a cache. Completed rare-dream sets also count as perks.
- **Helper cards.** Each loom's helper collects cards. A common card gives
  1 copy, rare 4, epic 12, legendary 40.
  - The first card makes the helper level 1. More copies buy levels: 2, 2,
    3, ... up to 70 copies per level.
  - Each level is ×1.15 income for that loom.
  - Max level by rarity is 5 / 10 / 15 / 20. At the max, copies promote
    the helper to the next rarity (12 / 30 / 75 copies).
  - Cards and levels are permanent across Dawns.
  - Cards come from:
    - missions and the daily chest (rare on day 7);
    - commissions (to that commission's own loom);
    - lucid moments (2 cards to the helper closest to a level);
    - the dream jar (one rare card);
    - event goals.
- **Missions.** There are 3 daily and 5 weekly missions, picked from 11
  and 12 templates by a hash of the day or week number. Everyone gets the
  same set on the same day.
  - Days are the chest's days. Weeks start on Monday.
  - Counter missions count from when the mission was set. Value missions
    remember the highest value reached, so a Dawn never undoes them.
  - A clock moved backwards keeps the current missions.
  - A value mission the player has already reached when it is set (a
    loom past level 50 at midnight) asks for the next step instead: the
    next milestone level, one more loom, or the next 1-2-5 amount. Only
    when there is no next step (all 8 looms owned) is the next template
    in the seeded order used. No mission is done the moment it appears,
    and everyone else still gets the same set. (Skipping every such
    template instead took day-to-day rewards from active players and
    left some of their week-2 sessions with nothing new in the 30-day
    simulation.)
  - The "earn in one night" target is half the best night so far, rounded
    down to 1, 2 or 5 × 10ⁿ.
- **Achievements.** There are 234: the 30 classic ones plus 204 in tiered
  ladders. Stars go 5→50 by tier; from the third tier, an achievement
  also pays tier × 2 shards. Ladder ids must never change, so new tiers
  go at the end of a ladder.
- **Rare dreams and collections.** There are 36 dreams in 6 sets of 6.
  - Each second a loom spins fills a hidden meter. The first drop needs
    900 loom-seconds; after that 40,000 per drop, rising 4% each drop.
  - 60% of drops are picked only from dreams not yet found. A duplicate
    gives 1 shard.
  - A long absence banks at most one extra drop. Offline time counts
    at 10%.
  - Each completed set grants a permanent perk.
- **Commissions.**
  - Slots and timing: 1 slot (up to 3 with perks). A new offer every 12
    minutes, the first after 2. After declining, the next offer comes in 3
    minutes.
  - "Produce X": X is 6 minutes of that loom's output at ×1.3.
  - "Reach level N": 10 minutes, and about 4 minutes of income in levels
    (at least 3).
  - Reward: 2-6 shards and 2 cards (common 70%, rare 25%, epic 5%). Every
    third commission also gives 3 stars.
  - Targets are sized again when the offer is accepted.
  - Offline production counts only up to the deadline.
- **Lucid moments.** A sparkle appears every 6-12 minutes of play for
  20 s. Tapping it gives ×7 income for 60 s, 2 helper cards and dream-jar
  points. Offline earnings handle a lucid bonus or boost that ends partway
  through exactly, by splitting the time at its end.
- **Dream jar.** The jar fills while the player plays:
  - 1 point per hand-spun payout, 8 per nightmare and 15 per lucid moment.
  - 25 points make a star, up to 60 stars.
  - From 20 stars, the `dream_jar` consumable empties the jar into the
    player's stars and adds a rare card. `grantPurchase` handles it, with
    the usual purchase-token check.
- **Events.** The event framework runs its own small loom economy, with no
  moonstones, perks or boosts, so new and veteran players compete on the
  same terms. Goals pay out the moment they are reached.
  - Time away is credited up to 8 h. An event that ended while the player
    was away is settled up to its end.
  - The sample event is the Lantern Festival, 15-18 January 2027 (UTC),
    with 4 looms and 7 goals (10³ to 4×10⁸ lanterns). The last goal gives
    a legendary card.
  - The casual simulator player finishes every goal without paying (day
    16 of the run).
- **Morning Murmur.** There are 66 headlines with conditions (in a town,
  after the first Dawn, boosted, ...) and placeholders for the player's
  own helper, loom, town and counts. The headline changes every 3 hours.
- **Short sessions.** Offline earnings are calculated exactly however
  short the absence. Forty 15-second absences pay the same as one
  10-minute absence in every town, tides included. Tests cover this, plus
  a millisecond away, a clock moved back, boost or lucid ends partway
  through, and the cap.
- **Save schema 2.** Migration 1→2 sets up the new counters from the old
  save:
  - town 0;
  - levels bought = the sum of levels;
  - helpers hired;
  - chests = best streak;
  - Village nights = Dawns;
  - Village best owned and best level.

  A town index outside 0-2 in a save loads as the Village.
- **Damaged saves.** Loading never throws on a JSON object and never
  loads NaN or infinity (an infinite number would make every later save
  fail to encode). Non-numbers and infinities fall back to the default;
  counts and levels are at least 0; indexes (chest streak, upgrades,
  card levels, event goals) are clamped to their tables; unknown skill,
  rare dream and achievement ids are dropped; event looms are padded or
  trimmed to the event's; mission and commission targets are at least
  1. Text that isn't a save object is a FormatException.
- **Number formatting fixes.** `log10` of exact powers of ten (10⁶ gave
  5.999...) broke two things: mission targets were rounded one step too
  low, and descriptions read "10.0e5". In addition, an integer `pow`
  overflowed for 10⁵⁰. All three are fixed.

### 30-day pacing (tool/simulate_long.dart)
The two simulated players:
- **Active:** 5 sessions of 30 minutes a day, tapping every 2 s.
- **Casual:** 3 sessions of 7 minutes a day, with the middle one skipped
  every third day; tapping every 4 s.

Both buy greedily, do every chore and greet Dawn when it adds 25% more
moonstones. `test/balance_long_test.dart` checks the targets (both runs
take about 40 s under `flutter test`):
- at most one session on days 1-14 unlocks nothing (since the first helper stays after Dawn: active 1, on day 13 at 21:30; casual 0). Exactly 0 is sensitive to timing, so the target allows one;
- Harbour opens on day 2 for the active player and day 4 for the casual
  one;
- the Isles open on day 7 for both;
- the event is finished;
- plenty is left after day 30.

| Day | Player | Dawns | Town | Shards earned | Moon Tree | Card levels | Rare dreams | Sets | Achievements | Missions | Commissions |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | active | 34 | village | 280 | 13/37 | 37 | 2/36 | 0 | 67/234 | 3 | 6 |
| 1 | casual | 1 | village | 44 | 5/37 | 9 | 1/36 | 0 | 26/234 | 3 | 2 |
| 2 | active | 66 | harbour | 579 | 18/37 | 70 | 5/36 | 0 | 100/234 | 6 | 15 |
| 2 | casual | 6 | village | 163 | 10/37 | 23 | 2/36 | 0 | 41/234 | 6 | 4 |
| 3 | active | 75 | harbour | 805 | 20/37 | 95 | 7/36 | 0 | 113/234 | 9 | 25 |
| 3 | casual | 12 | village | 242 | 12/37 | 27 | 3/36 | 0 | 51/234 | 9 | 4 |
| 4 | active | 81 | harbour | 1078 | 22/37 | 116 | 11/36 | 0 | 123/234 | 12 | 37 |
| 4 | casual | 23 | harbour | 379 | 15/37 | 47 | 3/36 | 0 | 72/234 | 12 | 5 |
| 5 | active | 85 | harbour | 1211 | 23/37 | 126 | 13/36 | 0 | 128/234 | 14 | 42 |
| 5 | casual | 39 | harbour | 528 | 17/37 | 66 | 3/36 | 0 | 88/234 | 15 | 7 |
| 7 | active | 91 | isles | 1583 | 25/37 | 166 | 18/36 | 0 | 149/234 | 20 | 57 |
| 7 | casual | 50 | isles | 768 | 20/37 | 83 | 6/36 | 0 | 113/234 | 21 | 10 |
| 10 | active | 100 | isles | 2092 | 28/37 | 211 | 25/36 | 0 | 160/234 | 29 | 83 |
| 10 | casual | 56 | isles | 1021 | 22/37 | 113 | 12/36 | 0 | 122/234 | 30 | 16 |
| 14 | active | 106 | isles | 2644 | 30/37 | 249 | 30/36 | 2 | 171/234 | 41 | 106 |
| 14 | casual | 61 | isles | 1317 | 24/37 | 147 | 19/36 | 0 | 134/234 | 40 | 23 |
| 21 | active | 115 | isles | 3596 | 32/37 | 292 | 36/36 | 6 | 186/234 | 59 | 156 |
| 21 | casual | 66 | isles | 1721 | 26/37 | 179 | 29/36 | 3 | 148/234 | 53 | 32 |
| 30 | active | 121 | isles | 4442 | 35/37 | 326 | 36/36 | 6 | 195/234 | 78 | 210 |
| 30 | casual | 73 | isles | 2231 | 28/37 | 201 | 36/36 | 6 | 161/234 | 71 | 47 |

Notes:
- The active player's 34 Dawns on day 1 come from quick, cheap early
  Dawns. They give moonstones but almost no shards, because shards pay by
  night length. Dawns slow to 1-2 a day once each one needs a much bigger
  night.
- Reviewed (engine review, December 2026) and kept. Once a few Moon Tree
  nodes are bought, nights last 2-5 minutes, so the simulated player's
  "Dawn at +25% moonstones" rule fires about every 4 minutes. That is
  the simulated player being over-eager, not Dawns being too cheap: an
  active player who waits until a Dawn doubles their moonstones greets
  15 Dawns on day 1 and ends the day with more moonstones (400,000
  against 230,000), and still opens Harbour City on day 2 and the
  Isles on day 7. Spamming Dawns can't skip content (towns also need
  days since install) or farm the tree (shards pay by night length).
  So no numbers changed; if day 1 feels busy in playtests, the fix is a
  hint on the Dawn screen, not a new gate.
- The rest of the game is spread across the remaining systems: card
  levels, promotions, rare dreams, sets and achievements keep coming every
  day through day 30.
- After 30 days the active player still has 2 tree nodes, 39 achievements
  and most helper promotions to go. The casual player has 9 nodes and 73
  achievements left.
- Pacing reacts strongly to small tuning changes, so rerun the simulator
  after any change to these numbers. The simulator itself is
  deterministic: seed 7, install on 1 January 2027.

## Content depth (screens)
- **Navigation.** The five bottom tabs stay. The top bar's trophy became a
  **Journal** button (badge: missions plus achievements ready, a dot when
  a Moon Tree node can be bought). The Journal opens Missions,
  Achievements, Rare dreams, the Card album and the Moon Tree. Town is
  badged for a finished commission, Helpers for a card level-up.
- **Home.** A one-line Morning Murmur sits under the top bar (hidden during
  the tutorial, crossfades, static with reduced motion). Over the town, in
  its own layer in `home_screen.dart` (never inside the town widget): the
  lucid bubble, the lucid chip, Harbour's tide gauge with Collect, and
  reveal pop-ups. Reveals (helper cards, rare dreams, festival goals) are
  non-blocking toasts that fade after about 3 s, so they never interrupt
  play or steal taps; at most 6 wait in line.
- **Town tab.** The event banner and the commission panel sit above the
  looms. **Dawn tab:** shards for this Dawn, a town picker with each
  town's twist and what still locks it, and the Moon Tree. **Helpers
  tab:** rarity, level, copies and Level up / Promote per helper, plus the
  Card album. **Shop:** the dream jar after the star packs.
- **Moon Tree** is a full screen: tier 1 at the bottom by the trunk, the
  moon above tier 7, vines lit for owned prerequisites; a node's sheet
  shows its effect, cost and why it can't be grown yet.
- **Achievements** are grouped into 5 categories, each ladder shown as its
  current rung, with Ready and Done filters, Claim all, and a lazy list.
- **Events.** Debug builds have a "Preview festival" switch in the
  Journal. It runs the next event on a clock shifted into its dates, on a
  throwaway copy of the event progress: the real progress is kept aside,
  is what gets saved, and comes back when the preview ends. Rewards earned
  in a preview stay (debug only).
- Analytics names for the new actions live in `ContentEvents`
  (game_controller.dart), because the service's own list is in
  lib/services.

## Not done here
- No Android SDK was available in the build container, so the first real
  `flutter build appbundle` runs in GitHub Actions (CI). All Dart, widget,
  and server tests ran here.
- The dream jar's price and the event's real-date run are only tested with
  fakes; real prices come from Play.

## Android 15, 16 and 17
- The launch check that gates every test and release APK runs on Android 7, 11, 14, 15, 16 and 17 (API 24, 30, 34, 35, 36, 37). Ordinary pushes check the oldest and newest (7 and 17) to save Actions minutes, and test and release APKs always get the full six before publishing. If CI has no image yet for a new version, it checks the newest one there is and says so in the run summary, so the gate never silently shrinks.
- `targetSdk` and `compileSdk` are 36 (Android 16). That's what Play requires now, and Android 17 runs the app with Android 16 behaviour. Moving to target 37 is a deliberate step for later: it removes the large-screen orientation opt-out entirely.
- Behaviour that matters on 15+ and how the game meets it:
  - **Edge to edge (forced from target 35):** Flutter draws under the system bars, and every screen pads with SafeArea or MediaQuery insets.
  - **Large screens ignore `screenOrientation="portrait"` (target 36, sw ≥ 600 dp):** tablets and foldables can show the game in landscape. Layouts are tested at tablet and landscape sizes.
  - **Predictive back (on by default at target 36):** Flutter's embedding handles it. Routes use Navigator pops and never intercept `onBackPressed`.
  - **16 KB memory pages:** `tool/check_apk.sh` fails the build if any arm64 or x86_64 native library isn't 16 KB aligned.
  - **Notification, exact-alarm and foreground-service rules:** they don't apply. The game posts no notifications, sets no alarms and runs no foreground services.

## Visual overhaul for 1.3 (owner feedback on test build 1.2)
The owner played 1.2 on his phone and said it looks very bad. He asked for: a tutorial that shows exactly where to tap; a story intro with a guide; art and animation about 10× better. The "before" shots are in docs/before_1.2/.

What's wrong with 1.2 (our own read of the screenshots):
- The town is a thin strip, about 35% of a 20:9 screen, with 8 tiny buildings. The loom list takes the rest, so the game reads as a spreadsheet.
- Code-drawn flat shapes: no real light, shadow or material. Lots of tiny bars, badges and pins add noise.
- No story or character, and a text-only tutorial banner.

Targets for 1.3 ("after"):
1. **Art.** Pre-rendered 3D sprites from CC0 models (licences in assets/3d/LICENSES.md), lit at night: moonlight key, warm window and lantern lights, soft shadows, ambient occlusion. A separate glow layer makes windows flicker. Fallback if no suitable CC0 set is reachable: higher-detail 2D with Flutter fragment shaders for light and bloom.
2. **Layout.**
   - The town fills about 65% of the screen with fewer, bigger buildings in view, and the camera can pan.
   - Looms move into a draggable bottom sheet with a compact row each.
   - Pins and progress bars appear only on the selected or affordable building.
3. **Animation.**
   - Idle motion on every building and character.
   - Squash and stretch on taps; juicy number pops; particles for coins and dreams.
   - Smooth sheet and tab transitions.
   - All of it respects reduced motion.
4. **Story intro.** A short, skippable opening, shown once. Luma, a small lantern-moth who keeps the dream looms lit (an original character), explains the world: the town's dreams have gone dim, so weave dreams and grow the town until it glows at dawn. Luma then stays as the tutorial guide, speaking in short bubbles.
5. **Tutorial.** An animated pointing finger plus a pulsing circle on the exact target for every step, with the rest of the screen dimmed. Tapping the target advances the step. Steps show only where they can be done.
6. **Acceptance.** Before and after screenshots at 1080×2400 for the first minute, mid-game and Harbour go in the 1.3 report. 1.3 ships only if it is clearly better side by side, and only after the six-version launch check.

## Core loop redesign for 1.3: the town is the game
Owner feedback: "we just tap one button? We should tap different things for different things to happen, and it should also have automated stuff and many more things."

### The loop in plain words
At night the town makes dreams in three steps, and each step is a place on the map that you tap:
1. **Moon Well (gather).** Tap the well to draw moonlight. Moonlight is the raw material, and it fills a bucket at the well.
2. **Looms (weave).** Each loom workshop spins moonlight into one kind of dream. Tap a loom to spin. Dreams stack on the workshop's porch.
3. **Dream Post (deliver).** Carriers walk the lanes and take dreams from the porches to the Post. Tap the Post to send a delivery round into the sleeping houses. Each delivery pays dreamlight, the money.

Each station has its own tap, animation and sound: buckets splash, wheels spin, letters fly. The whole town earns only as fast as its slowest step, so the player has to look at the map and fix the bottleneck. More buckets, faster looms, more carriers or a bigger Post: that's the decision-making.

### Automation the player earns and can see
- **Keepers.** Every station can hire a keeper, who then runs it without taps and while the player is away:
  - a Well-keeper at the Moon Well;
  - loom helpers at the looms (the existing helpers);
  - a Postmaster at the Dream Post.
  Keepers are visible characters doing the job: hauling buckets, working the loom, sorting letters.
- **Carriers.** Visible walkers on the lanes between stations. Upgrades add carriers, speed and load size.
- **Keeper skills.** Each keeper type has an active skill on a cooldown: a Well surge (×3 gather for 30 s), a Loom rush and a Post express. Tapping a keeper uses it, which is something to do on every visit. The helper cards' rarity and level now feed these skills.

### Varied progression in the first hours
New places and mechanics unlock in order, not just bigger numbers. Target times are for the active player in the simulation:
- **Minute 0:** the Moon Well and loom 1 (Flying dreams). Luma's intro.
- **About 1 min:** the Dream Post (first deliveries pay).
- **About 3 min:** the Well-keeper. **About 5 min:** the first loom helper. **About 8 min:** the Postmaster.
- **About 10 min:** the **Lantern Workshop**, a new station. Tap it to light lanterns, which give a short boost to one station. It becomes the home of lucid moments.
- **About 20 min:** the **Dream Library**, a new station. Research runs over real time (minutes to hours): permanent upgrades and new mechanics. This replaces the flat global upgrades list.
- **About 40 min:** the **Request Board**, the home of commissions. Townsfolk ask for specific dreams, and fulfilling them pays stars and cards.
- **About 1-2 h:** the **Moon Gate**, a new station. Dawn happens here, and events and the next towns open from it.
- **Day 2+:** the Harbour's **Tide Dock**, which replaces the Post (ships carry dreams; the tide sets ship capacity). The Isles' **Wind Lift** (kites carry dreams; wind sets speed).
Looms 2-8 still unlock with dreamlight, spread across this timeline.

### What stays
These all stay, tied to stations: towns and their twists, Dawn, moonstones and the Moon Tree, helper cards, missions, achievements, rare dreams, commissions, lucid moments, the dream jar, events, ads, the shop and cloud save.

### Engine shape (for the implementation)
- **Stations:** well, looms[8], post, plus the unlockable lantern, library, board and gate. Each station has a level, a keeper (bool or level), stock and its own upgrades.
- **Production per second:**
  - gather = wellRate(level, keeper, perks);
  - each loom converts at most spinRate(level) moonlight into dreams of its value;
  - deliver = postRate(level, carriers, speed, load).
  - Income is computed from the steady state of this flow; stocks have caps, so idle time saturates. Offline earnings use the same flow, automated stations only.
- **Taps:** a tap does one manual cycle of that station (draw, spin or send), as looms do now.
- **Save:** schema v3 with a migration that gives existing players stations matching their progress, so no one loses value.
- **Balance:** the 30-day simulation is updated for the pipeline. Pacing targets: the unlock times above; the first Dawn on day 1; Harbour by day 2-4; the Isles by day 7; the Moon Tree takes weeks; no dull sessions.

### More from the owner, folded into the redesign
"the tutorial should explain everything what does what, and the game should have many dimensions, not just tapping a button, we should tap and interact with passive and active things ... upgrades should be done more properly like clicking something and something happening"

1. **Luma explains every system as it unlocks.** This covers each station, keeper, keeper skill, upgrade kind, carrier, the Library, the Board, the Gate, Dawn, the Moon Tree, cards, missions, rare dreams, events, towns and the shop.
   - Each unlock in the engine's schedule has an id, and the UI keys a short guided moment to it: Luma appears, the camera pans to the new thing, a finger and circle point at it, and there are 1-3 speech bubbles on what it does and why it matters. The player then does it once.
   - Each lesson is shown once (a set of seen ids in the save) and can be replayed from a "Ask Luma" help list.
2. **Many dimensions: active and passive.**
   - Passive:
     - keepers running stations;
     - carriers on routes;
     - Library research on real-time timers;
     - idle and offline income;
     - tides and winds;
     - lanterns that burn down.
   - Active, on the map:
     - tapping each station;
     - keeper skills on cooldowns;
     - **map moments** that appear and wait to be tapped: a falling star to catch (a burst of moonlight), a lost sleepwalker to guide home (a tip), a jammed loom to un-stick (it slows its station until tapped), nightmares to chase off, lucid bubbles, a passing dream merchant with a timed offer, and request-board townsfolk with speech bubbles.
     - The engine owns the rules and timers for map moments; the UI draws and animates them.
   - Choices: which bottleneck to upgrade, what to research, which requests to take, which town to go to at Dawn.
3. **Upgrades feel physical.**
   - Every upgrade is done on the thing itself: tap the station on the map to open its card with Upgrade, Hire and Skill buttons.
   - Upgrading plays an animation on the map: scaffolding, a bounce, the building growing a floor or a bigger wheel, a keeper getting a new hat, a carrier added walking out of the Post.
   - A floating "+N/s" shows on that station, and the bottleneck indicator moves.
   - Tier milestones change the building's look.
   - Numbers are secondary to what you see.

### The big map and its districts (owner: "the map is also v small ... scroll up down right left ... factories and sleep walks ... different different things ... progression should happen faster")
The night town becomes a large world, about 4×3 screens.
- **Navigation:** drag to pan, pinch to zoom (0.6-1.6×), double-tap to recentre, and a mini-compass that points to the next goal.
- **Districts:** different districts sit in different places. Each has its own look, its own tap mechanic, its own keeper (automation) and its own visual upgrades. All of them feed the same money, dreamlight.
- **Locked districts** are visible under drifting mist, with a silhouette and a "?" sign that hints at what's inside ("You hear machines humming…"). Unlocking plays a reveal: the mist rolls back, the camera flies in and Luma explains.

Districts, in unlock order. Target times are for the active player; the casual player can be up to 2× slower.

| # | District | When | Tap / active | Automation | What you see grow |
|---|---|---|---|---|---|
| 1 | **Lantern Square** (start) | 0 min | Moon Well: draw moonlight. Looms: spin. Dream Post: send deliveries. | Well-keeper, loom helpers, Postmaster | buckets, bigger wheels, extra floors, more carriers |
| 2 | **Loomworks** (factory) | about 6 min | Dreams ride conveyor lines through machines (Polisher ×value, Bottler ×batch, Ribboner ×cards chance). Tap a machine to run a cycle; clear jams. | Foremen run lines | belts lengthen, new machines bolt on, chimneys puff |
| 3 | **Sleepwalk Boulevard** | about 12 min | Sleepwalkers wander. Tap one, then a house, to guide them home for a tip. Every few minutes a sleepwalker parade passes: tap floats for prizes. | Night Usher guides automatically | lamp posts, banners, longer parades |
| 4 | **Market Square** | about 20 min | Stalls sell dream kinds at prices that drift with demand: pick what to sell. The Request Board (commissions) and the travelling merchant live here. | Stallkeepers sell at the best price | more stalls, awnings, crowds |
| 5 | **Stargazing Hill** | about 35 min | The Observatory's Library researches over real time, so you choose what to research. Catch falling stars with the telescope. | Astronomer queues research | telescope grows, domes open |
| 6 | **Nightmare Edge** | about 60 min | Mist creatures creep from the edge. Tap to light ward-lanterns and chase them off, for shards and stars. If ignored, they dim nearby stations. | Wardens keep lanterns lit | the wall of light grows, the mist recedes |
| 7 | **Moon Gate** | about 90 min | Dawn (the prestige reset) happens here as a sunrise show. Events open here too. | — | the gate's runes light up |
| 8 | **Harbour City**, **Sky Isles** | day 2+ / day 7 | Towns reached through the Moon Gate at Dawn, each with its own districts and twist (tide dock, wind lift) | per town | per town |

Each district introduces one or two map-moment types:
- falling stars (Hill);
- a jammed machine (Loomworks);
- a lost sleepwalker and the parade (Boulevard);
- the merchant (Market);
- mist creatures (Edge).

So the map keeps offering something to tap everywhere.

### Pacing targets for 1.3 (owner: "progression should happen faster")
- **Unlock cadence:** something genuinely new about every 2-5 min in the first 30 min, and every 10-15 min through the first 2 hours. "New" means a station, district, mechanic, keeper, map-moment type or feature.
- **Long term:** at least one new thing per session for the first two weeks (the simulation's dull-session check).
- The 30-day simulation logs every unlock with its time, and test/balance_long_test.dart checks these gaps. The 1.3 report includes the unlock timeline.

### 1.3 pacing: what the simulations give (feature/pipeline)
The station pipeline is tuned against these targets. `tool/simulate.dart` prints the first-two-hours timeline and `test/balance_simulation_test.dart` checks it (each unlock between 0.5x and 1.6x its target time; at most 5 min without something new in the first 30 min and 15 min up to hour 2).

| Unlock (`lib/config/stations.dart`) | Needs | Target | Simulated (tap every 2 s) |
|---|---|---|---|
| Dream Post | 40 woven | 1 min | 1.3 min |
| Loom helpers | 250 earned | 2.5 min | 2.8 min |
| Well-keeper | 400 | 3.5 min | 3.5 min |
| Postmaster | 900 | 4.5 min | 4.5 min |
| Loomworks (district) | 3,000 | 6 min | 6.0 min |
| Lantern Workshop | 12,000 | 10 min | 8.3 min |
| Sleepwalk Boulevard (district) | 40,000 | 12 min | 10.6 min |
| Market Square (district) | 250,000 | 20 min | 16.0 min |
| Commission Board | 3e6 | 27 min | 21.0 min |
| Stargazing Hill / Library (district) | 2.5e7 | 35 min | 31.0 min |
| Nightmare Edge (district) | 8e8 | 60 min | 55.0 min |
| Moon Gate (district) | first possible Dawn | 90 min | 91.0 min |

Other new things in the timeline: first nightmare 3.8 min, first jammed loom 8.0, parade 16.6, lucid 17.3, merchant 29.1, falling star 49.5, Nightmare Lab built 62.7, Lantern Watchtower built 73.1. Nights: 91, 26, 20, 20, 14 min. Later nights of non-stop play shrink to about 7-18 min (night 15), because keepers, research and town buildings stay through Dawn; `test/balance_checks_test.dart` now allows 5-60 min (was 15-60).

Tuning that got there: Market price cap 1.4 (1.8 halved the first night), well and Post cost growth 1.32, machine cost growth 2.2 and Polisher +5% a level, Postmaster 800 dreamlight, lanterns 30 s every 3 min, first loom upgrade 300x base (the tutorial asks for it), Nightmare Run 1/3/6 shards, one shard on every other mist, tier-7 Moon Tree nodes 600 shards, moonstones capped at 1e18.

30 days (`tool/simulate_long.dart`; the active player also plays the limited minigames daily at a silver average, Bottle the Nightmare once a session, and keeps companions):

| Day | Player | Dawns | Town | Moonstones | Shards earned | Moon Tree |
|---|---|---|---|---|---|---|
| 1 | active | 18 | village | 1,742 | 231 | 12/38 |
| 1 | casual | 0 | village | 0 | 9 | 0/38 |
| 2 | active | 56 | harbour | 1.5e9 | 648 | 19/38 |
| 2 | casual | 1 | village | 14 | 52 | 5/38 |
| 7 | active | 79 | isles | 2.3e12 | 1,936 | 27/38 |
| 7 | casual | 20 | harbour | 1.1e9 | 629 | 18/38 |
| 14 | active | 96 | isles | 1.8e14 | 3,590 | 32/38 |
| 14 | casual | 36 | isles | 1.4e12 | 1,331 | 24/38 |
| 30 | active | 109 | isles | 3.9e15 | 6,280 | 36/38 |
| 30 | casual | 48 | isles | 3.1e13 | 2,200 | 28/38 |

First reached: active: every district, first companion and 5 research on day 1, Harbour day 2, Isles day 7. Casual: first Dawn and every district on day 2, Harbour day 5, Isles day 11. Dull sessions in days 1-14: active 0, casual 1. **Changed target:** the casual player's first Dawn moves from day 1 to day 2-3. A 60-120 minute first night can't fit into three 7-minute sessions and a 2-hour offline cap.

### Must-haves from the fun-gap research ("Dreamloom feature research" doc), also in 1.3
1. **Tap feedback:** every tap gets a sound, a haptic, a squash, particles and a number pop within 0.1 s.
2. **Music and night ambience:** a lullaby that gains layers as the town grows, plus crickets and wind chimes. Original or CC0 / commercial-OK with no attribution, licences recorded in assets/audio/LICENSES.md. Separate music and sound toggles.
3. **Dawn feels like a win:** a sunrise scene, moonstones fly to the Moon Tree, and the next night starts with the first keeper already hired.
4. **A living town:** sleepers are visible in windows, and dream bubbles rise from houses when deliveries land.
5. **One next goal on screen:** a "Tonight's wish" chip from Luma. Tapping it pans the camera to the place.
6. **Mystery plots:** misty "?" plots and districts for things not yet open.
7. **Welcome back as a show:** the camera sweeps over porches full of dreams; one tap collects everything.
8. **Fair automation:** keepers are always buyable with dreamlight. Cards only boost keepers. The player chooses research.
9. **A humour pass** on Luma's lines, station text and upgrade names.
10. **Smooth on cheap phones:** walkers and particles are capped by device speed, with a frame-rate check on the Android 7 emulator.

For the update after 1.3, in ROADMAP.md:
- a 30-second Night Flight mini-game;
- timers of different lengths (minutes, hours, days);
- cosy decorations that raise house pay;
- 5-step resident stories that end in postcards;
- later: weather and seasons.

### Minigames in buildings (owner: "minigames in specific building which we can build ... like a 3 times a day thing ... some unlimited ... we make nightmares in one, in one we dodge nightmares")
Each minigame lives in a building that you build in a district and then upgrade. Upgrades raise rewards and add plays.
- A play is 30-90 s, done with one thumb.
- Rewards feed the economy: dreamlight, stars, shards, cards, keeper-skill charges and rare dreams.
- Each game has its own play limit. Plays recharge over real time.
- Results never depend on luck alone: a score sets the reward tier (bronze, silver, gold).
- Original designs. All of them respect reduced motion (slower speed, no screen shake).

| Minigame | Building / district | Plays | How it plays | Rewards |
|---|---|---|---|---|
| **Nightmare Run** | Lantern Watchtower, Nightmare Edge | 3 a day (+1 per tower level, max 5) | Luma flies along the mist edge. Swipe up and down to dodge nightmares and catch dream-sparks; the speed rises. | big: shards, stars, a card at gold |
| **Bottle the Nightmare** | Nightmare Lab, Nightmare Edge | unlimited, 4-minute cooldown | Nightmares float about a jar. Trace a loop round one to catch it. Catch three of a kind to brew a "tamed nightmare", which powers a 10-minute station boost. | station boosts, dreamlight, a small chance of a rare dream |
| **Night Flight** | Luma's Perch, Stargazing Hill | 5 a day | Tap to flap through the night sky, collecting lost dreams between star arches. | dreamlight, lucid-moment charges |
| **Conveyor Sort** | Sorting Hall, Loomworks | unlimited, 2-minute cooldown | Dreams slide down a belt; swipe each into the right bottle before it falls. | factory multiplier for 15 minutes, dreamlight |
| **Constellation Trace** | Observatory, Stargazing Hill | 1 a night | Trace star patterns from memory. | research speed-up, shards |
| **Haggle** | Merchant's Stall, Market Square | 3 a day | Stop a swinging price needle in the sweet spot for 3 rounds. | better market prices for an hour, stars |

**In 1.3:** Nightmare Run and Bottle the Nightmare, the owner's own two examples. Both live in Nightmare Edge, and the district is about them.

**Next updates:** Night Flight, then Conveyor Sort, Constellation Trace and Haggle. They are listed in ROADMAP.md.

Engine side: each minigame has a definition (building, unlock, plays, recharge, reward table by tier) and state (plays left, recharge time, best score). `finishMinigame(id, score)` pays out once per play; double-finish is guarded. The simulation's active player plays the limited games daily at an average score, so rewards are balanced against the 30-day targets.

### Workers and companions (owner: "we also have workers and pets and all right")
**Workers** are the people of the town, and every one of them is visible on the map with its own look and level badge:
- keepers at the stations;
- carriers on the lanes;
- foremen in the Loomworks;
- the Night Usher on the Boulevard;
- stallkeepers in the Market;
- the astronomer;
- wardens on the Edge.

Helper cards are their portraits: card rarity shows as a coloured scarf, and the level shows on a badge over their head. A keeper's look changes at levels 5, 10 and 25: a new hat, a tool, then a glowing trim.

**Companions** (owner: "not compulsory pets ... unique stuff like ghosts and angels ... which increases dreams/nightmares"). Companions are unique dreamy beings, all original and family-friendly, in three families:
- **Dream pets**, cosy creatures that boost dream production: Puddlemoth (+moonlight), Snorebat (+1 per Post delivery), Glimmerling (+rare-dream luck).
- **Friendly ghosts**, shy and giggly, that boost nightmare work: Boo-Hum (+tamed-nightmare yield in Bottle the Nightmare), Sheetling (+Nightmare Run sparks), Lantern Shade (wards on the Edge last longer).
- **Guardians**, gentle winged spirits made of moonlight (not religious figures), that boost both or the whole town: Halo Drift (+dreams and +nightmares), Starwing (keeper skills recharge faster), Dawnfeather (+Dawn shards).

How it works:
- **Getting one:** a tamed nightmare from Bottle the Nightmare sleeps a night in the **Companion Nook**, a building in Nightmare Edge. It wakes as a companion: a pet, a ghost, or rarely a guardian. Repeat copies become feed.
- **Nightmares as a resource:** "nightmare essence" from the minigames and the Edge brews boosts and feeds ghosts. Dreams feed pets, and guardians eat both.
- **Choosing:** you choose one active companion; a second slot comes from the Moon Tree. Active companions drift after the camera on the map, and the rest rest in the Nook.
- **Levelling:** feeding raises a companion from level 1 to 5, and its bonus grows with it.
- **Optional:** the town works fine without any.
- **In 1.3:** the 9 companions, hatching, 1 active slot, feeding and levels, and a simple Nook screen.
- **Next update:** cosmetic variants (colours and accessories from events and rare sets), more companions from the other minigames and towns, interaction animations, and companions helping at stations.

## 1.4: owner feedback round (feedback14)
The owner's notes on the 1.3 build asked for fewer early spins, something to watch while a station works, a signal when it can be tapped again, closable mission chips, buildings that grow fancier with upgrades, a way to hide the station card, and an explanation of the currencies ("what happens if I spin a house?"). The plan's M1-M8 items are all in. What follows records where the build differs from the plan, and why.

### 1.4 pacing (M4)
The simulator (`dart run tool/simulate.dart`, and `--playtest` for a slower player who taps every 3 s and reads each card for 2 s) and the scripted UI runs (test/ui/first_minutes_test.dart, test/ui/playthrough_test.dart) measured:

| Moment | Plan target | Sim (active) | Sim (playtest) | UI run |
|---|---|---|---|---|
| Dream Post opens | about 4 spins | 0.1 min (4 dreams) | 0.2 min | 4 spins |
| First upgrade | by 1:00 | 0.2 min | 0.3 min | 22 s |
| First keeper | by 3:00 | 1.5 min | 3.3 min | 108-118 s |
| First new look | by 5:00 | 3.4 min | 4.3 min | - |
| 6 looms | by 30:00 | 18.8 min | 20.3 min | - |
| First Dawn | 60-90 min | 74.7 min | 76.6 min | 72.4 min |
| Later nights | shorter each time | 26.7, 20.2, 18.1, 15.5 | 27.4, 18.9, 18.3, 15.9 | - |

The UI playthrough's Dawn (72.4 min) is within 25% of the playtest simulator's (76.6 min), as the plan asks. Changes that got there:
- The Dream Post opens at 4 woven dreams (the plan said about 4 spins; one spin is one dream at the start).
- Unlocks moved earlier: loom helper 300, well keeper 150 (plan: 450; at 450 the first keeper came at 4.1 min in the sim), Postmaster 1,500, Loomworks 8,000.
- Well keeper costs 100. Well and Post levels give x1.2 each, with cost growth 1.34.
- Loom milestones are at 10, 25, 50, 100, 200, 300 and 400; the first four are the looks.
- `moonstoneDivisor` is now 3e8, so the first Dawn pays about 10 moonstones at the new pace.
- Research times are shorter, so the Library pays off inside the first night.

Deviations from the plan's rules:
- **"+20% per early upgrade"** is checked for well and Post levels (x1.2 each). A loom level adds a flat share of its base, so its first levels are worth more than +20% and its later ones less; the loom milestones (x2) make up the difference.
- **Look windows** are checked up to 50 minutes. After that, upgrades buy whatever is slowest and the looks drift with it.
- **Night-to-night rule:** each night must be at most 30% shorter than the one before (plan: 25%). At 25% the second night had to stay above 56 min, which undid the early pacing.
- **Late nights** (8-14 min each in the 15-night simulation) may also grow by up to 4 minutes over the night before. A night that crosses a tier level runs a few minutes quicker than its neighbours, so the night after looks long next to it.
- **First-hire rule:** the simulator counts the first keeper or helper of any kind, since the well keeper now comes first.
- **The playtest simulator's first keeper (3.3 min) is just over the 3:00 target.** Its player taps every 3 s and reads for 2 s before each purchase. The active simulator (1.5 min) and the scripted UI run (under 2 min) meet the target.
- **The UI playthrough** shops with the simulator's payback ranking, and also catches moments, plays the minigames and uses keeper skills, like the simulator. A greedy "cheapest first" shopper is kept as a second test with a looser limit (under 2.5 h), because without those extras a Dawn took 140-220 min.

### Station taps and the card (M1)
- A tap on a station does its job only. The card opens from the arrow badge over the building (gold when an upgrade is affordable) or from a long press.
- Stations with no tap job (the Library, the Market, an empty plot) still open their card on a tap; otherwise a tap there would do nothing.
- A tap on a keeper uses its skill and opens no card.
- The card has three sizes: full, peek (a 76 dp strip showing the name, level, Upgrade and an X) and closed. Change size with the chevron, a swipe on the card, or by pulling a scrolled-to-top card down. The size is kept for the session.
- At peek size the camera moves only if the strip would cover the station.
- Luma's upgrade and hire steps point at the badge, and grow a peek card back to full when she needs its button.

### Queued taps and signals (M2)
- Up to 3 taps wait in a queue per station, shown as pips; a fourth says "queue full".
- A free station shows a ready bubble with its icon and a bounce. The bubble's clock starts on the frame the station becomes free.
- A station that cannot start shows a grey bubble naming what it needs ("Needs moonlight", "Needs dreams"), with an arrow toward the station that makes it.
- Ready or blocked stations off screen get a 48 dp arrow at the screen edge; a tap on it glides the camera there.
- Under a keeper the bubbles hide, and a ring glows when the keeper's skill is ready.

### Working animations (M3)
- Each station gets a progress ring.
- The well: a water swirl, its turning crank layer (from the tier art, about its manifest pivot) and a bucket gauge. Looms: a thread from the well with travelling motes, plus the turning wheel layer. The Post: envelopes flying.
- With reduced motion, the turning parts run at 0.3x, and there is no blur and no shake.
- Everything is drawn in one extra pass per frame with no allocations in the loop: TextPainters for the icons are cached.
- The working sound reuses the existing splash and send sounds, played once when a cycle starts and quietly on a queued tap. No new audio files.

### Chips (M5)
- Every map chip has a 48 dp X and a horizontal swipe. A closed chip folds into the goals button, which shows a dot when a folded chip has news.
- A chip comes back by itself only when its content changes: a new next unlock, a new wish or a new event. A countdown ticking down does not count.
- Settings has "Show goal chips on the map".
- Short toast banners (level-ups, tier-ups, Luma's resource lines) disappear after about 3 s and ignore taps, so they have no X.
- Luma's speech bubble can be closed in the tutorial. Her finger stays, and a small button brings the bubble back.

### Resources explained (M6)
- A flow strip under the top bar shows moonlight, dreams and dreamlight with their amounts and rates. A tap opens a one-screen explainer that ends with "What happens if I spin a house?".
- The dreamlight and star counters open an info sheet for that currency.
- Ask Luma has a glossary of all seven resources.
- Every pop names its resource, for example "+6 moonlight", "Queued dream 2/3" or "Shoo! +120 dreamlight". test/home/feedback14_test.dart reads the pop calls in the source to keep it so.
- Each card has a "Takes X, makes Y" line.
- Luma names each resource the first time it is earned. She says one line at a time, and waits until the tutorial's first steps are done.

### Building looks (M7)
- The well, the looms and the Post change look at levels 1, 10, 25, 50 and 100. Each new look is worth x2. For the looms this is their existing milestones, so the looms gain no extra multiplier.
- The art is `<base>_t1..t5` from assets/3d/sprites/showpieces. A missing sprite falls back to the old one, drawn 8% bigger per tier.
- The art's own sizes differ a lot between tiers; at native size the t3-to-t4 step of the loom and the Post overlapped the neighbouring plots. So each tier is drawn at a fixed width per station that grows by 12% per tier. Tap areas follow the drawn size.
- The tier-up show lasts about 2 s: a scaffold, dust, the new look popping in with a bounce, sparkles, a banner such as "Moon Well: Stone Well, x2 moonlight" and a 15% camera lean. Luma explains the first one.
- The card's "Next look" line shows an icon silhouette, not the next sprite, so that the next look stays a surprise.
- Props every 5 levels (S1) are not in this update.

### QA round 7 (M8) and the smaller items
- Welcome back now shows before any lesson, and the lesson waits until it is closed.
- At font scale 2.0 the HUD chips use two lines and a narrower maximum width, so the goal pill is no longer cut off.
- A Settings button sits beside "Skip" in Luma's tutorial overlay.
- The bottleneck tip's button now says "Fix it" and opens the slowest station's card at full size (S5).
- No ad offers during the tutorial or in the first 10 minutes after install.
- The haptics switch (S7) already existed as "Vibration".
- S3 and S4 are partly covered by the flow strip and the explainer. S2 and S6 were skipped, as the plan allows.

### Saves
No schema change. The new fields (queued taps, the goal-chip setting) default when missing. test/fixtures/saves/save_v3_1_3.json is a 45-minute 1.3 save; test/services/save_service_test.dart checks that it loads with every level, keeper, unlock and currency intact.

### Screenshots
They are in docs/screens14/; docs/screens13/ stays as the "before". To regenerate them, run `CAPTURE_SCREENSHOTS=1 flutter test test/home/home_screens14_test.dart`. moon_well_tiers.png draws the real tier art to scale.

## 1.4.1: the final 1.4 test build (QA round 9)
It is numbered 1.4.1 (versionCode 10401) because Android only installs an update over 1.4 when its version code is higher.

- **First loom helper (finding 32):** unlocks at 130 dreamlight earned (was 300) and Pip costs 18x the first loom's price, 90 dreamlight (was 200x, 1,000). The other seven helpers keep 200x. Pip is the tutorial's guided first hire.
- **Well-keeper:** now comes second: 180 earned (was 150), cost 40 (was 100).
- **The quiet stretch from minute 15:** Market Square opens at 3e6 earned (was 1e7) and Stargazing Hill at 1e8 (was 1.5e8). The Request Board stays at 3e7.
- Measured in QA's scripted run (test/qa/playtest_capture_test.dart, which now fails if these slip):

| Milestone | 1.4 | 1.4.1 | Target |
|---|---|---|---|
| First loom helper | 11:14 | 2:17 | about 2:30 |
| Well-keeper | 2:43 | 3:48 | 3:00 |
| Postmaster | 8:44 | 8:18 | 4:00 |
| Market Square | 21:25 | 17:45 | 18:00 |
| 6 looms | 21:14 | 20:33 | 30:00 or less |
| Longest gap, first 30 min | 6:30 | 4:59 | 5:00 or less |
| First Dawn | 75:08 | 75:57 | 60-90 min |

- **Town news and the "Rare dream" chip close (finding 33)** with an X or a swipe. The news changes every few hours, so unlike a goal chip it stays closed until "Town news" is switched on in Settings. It shows on the Town tab only, and not on screens under 640 dp tall, because its 48 dp row takes room from the map.

## 1.5: calmer screens and 30 days of new things

### UX
- The Journal stays in the top bar and the goals button sits bottom right. Tapping empty ground closes a building's card.
- X on the town news turns it off until it is switched on again in Settings.
- Undo also covers swapping companions.
- Holding a building worked by hand repeats its tap and shows "Open card"; holding one run by a keeper opens its card.
- **Languages:** every text is keyed on its English wording. `Txt` and `tr()` (lib/ui/widgets/txt.dart, lib/core/i18n.dart) look it up, and `dart run tool/i18n.dart` rebuilds assets/i18n/en.json from the code. To add a language: copy en.json, translate the values, and add the code to `I18n.languages`. English is the only one so far. test/i18n_test.dart fails when the file is out of date, and opens the main screens in a made-up language to catch text that skips it.

### Fun
- Gaps between map moments are 1 to 10 minutes, mostly short.
- Notifications use a small Kotlin bridge with inexact alarms, so no extra package. They are lost when the phone restarts, until the game is next opened. They need a yes, come at most twice a day, and never between 22:00 and 08:00. "Storage full" means the time-away limit is reached.
- After the sixth, building props come round again, gilded.

### Content
- **Events** come every 14 days for 3 days, alternating Star Shower and Lantern Festival (lib/config/events.dart). Each has 10 goals, so it lasts past its first day.
- **Moonlit ranks:** a finished Moon Tree branch can be ranked up for shards without end, +2% a rank. **Dawn ranks:** every 10 Dawns, +3% income. Both exist so late shards and Dawns keep a use.
- 9 dream sets (54 dreams); the last ones open with the later towns.
- One missed chest day a week is forgiven.
- A new long-term achievement may only ask for something the game can reach; two ladders were trimmed for that.

### Pacing
- The Postmaster unlocks at 350 earned and costs 100; Stargazing Hill opens at 6e7 (was 1e8). In the scripted first run the Postmaster now comes at 4:41 (1.4.1: 7:41 in the same script), the longest gap in the first 30 minutes is 4:25, and the first Dawn is at 74:56 (was 75:57). The Postmaster moves by more than the plan's 10% on purpose.
- test/balance_long_test.dart plays 90 days: never more than 2 days in a row without something new up to day 30, and a finished goal every week up to day 90.

### Saves and checks
- No schema change. test/fixtures/saves/save_v3_1_4_1.json is six days of play written by the 1.4.1 code; the test compares every field.
- The smoke test on emulators now ignores crashes of other apps (finding 34) and also looks for native crashes of ours.
- Not checked by any test: frame rate, sound and the feel of the animations on a real phone.

### The launch freeze (fixed before release)
The first two builds of 1.5 killed the Android 11 to 17 emulators seconds after launch, while Android 7 was fine. Building the commits one by one on CI led to `01e5d46`, and testing its halves apart led to the dreamlight icon drawn from its SVG at 17 dp in the top strip: without that change the game opened, with it the emulator died. Why that small see-through gradient crashes the emulator's graphics is not known, nor whether a real phone would have been affected. The icon is now a picture everywhere (`GameIcon.pictures`, assets/icons, tool/render_icons.js), and test/ui/icon_pictures_test.dart keeps gradient icons from being drawn live again.

## 1.6: islands

### The shared base
- An island stays out of sight until `built` is true in lib/config/islands.dart, so main can always be shipped while the next island is in the making.
- One Welcome back card for every place: it shows wherever the player is, and its Collect also empties the reef and unpacks the divers.
- An island's own money never leaves it. What travels is a bonus to every loom, stars, shards and cards.

### The Sleepsea
- **Dives** are worked out by a plain-Dart engine (lib/game/engine/dive.dart) with a seed, so the balance simulators play the same dives as the screen. Leaving the app during a dive saves it as if the Bell had surfaced at that moment.
- Finds lie between the edges of a phone-shaped strip of water; wider screens see more water, not more finds.
- Going down a layer costs hull levels. The later hulls cost less than the first plan so that no stretch without news lasts longer than a few days (dart run tool/simulate_sea.dart).
- A Dawn sends a tide: one dive with a full tank, whatever the air. At most a few are kept.
- The dive draws its glow with plain see-through discs, not blurs, for cheap phones.
- Hold the version number in a test build for the tester menu: skip days and Dawns, and pay for the next hull.

### The Stargarden
- Plots, gardeners, crosses and Ondo's runs are worked out from the moment each started, so one long absence pays exactly what many short ones do.
- Every star left alone still pays: a harvest gives its seed back, the two first kinds never run out of seeds, and planting over a growing star returns its seed.
- A new kind waits in the Pollinator for its own show; Collect on the Welcome back card opens only crosses of kinds already known.
- Constellations use up the stars placed in them, so the garden always has something to grow for.
- Pacing for a regular player (dart run tool/simulate_garden.dart): a greenhouse at 14 minutes, then on days 1.5, 4, 8, 16 and 27; all 96 kinds around day 54.
- The bulk of the ride (vehicle, guide, one interactive stretch) is shared with the next island: lib/ui/islands/island_ride.dart.

### The Hourglass Dunes
- Caravans, wells, prices, storms and contracts are worked out from the moment each started and from a seed, so nothing depends on the app being open.
- A route is planned on the map itself: tap an oasis, then another. "Best sale" and "Sleep sand" fill in a good route for players who don't want to compare.
- A load is sold by hand; a caravan master repeats the route and keeps a few loads in the yard until the player comes by.
- A storm never takes a load. It makes the trip longer, and leaves something to dig up.
- The Great Hourglass fills only while the game is open, in any place. Turned over in the town it pays what the town would earn in that time with every keeper at work.
- Waking the Sandman needs all eight clues (five from oases, three from Grain's letters) and 180 saved minutes: day 50 for a casual player. Wishes go on after that without an end.
- Pacing (dart run tool/simulate_dunes.dart 180): something new on every day of 180 for both players.
- Every currency's card scrolls, so it fits a small phone with double-size text.

### Links between the places, and 180 days
- Festivals take turns: the town's Lantern Festival, the Star Shower (Stargarden), the Pearl Regatta (Sleepsea) and the Caravan Fair (Dunes), three days every two weeks. Everyone can play all four. Whoever has been on the host island also earns about 20 minutes of that island's money with every goal. A save in the middle of a festival from the old rotation keeps it.
- Once an island is known, one daily and one weekly mission are set on it, each island in turn. Its achievements appear only then, so nothing is given away.
- Six weekly missions, any five open the whole chest. A mission that can't be done is never drawn (hand spins with a keeper everywhere, Dawns in a night that lasts days, hires in a full house); one already on the list is swapped.
- Moonstones grow with the square root of the night's light as before, and more slowly past 1e15. Without that they reached their cap on day 90 and Dawns stopped.
- The last Moon Tree rings cost less: the tree fills around day 50 for a regular player (66 in 1.5) and day 140 for a casual one.
- Targets, checked in CI (tool/simulate_world.dart 180 --check): Sleepsea by day 6, Stargarden by 24, Dunes by 50; something new on 90 of the first 100 days; at most two quiet days in a row until day 100 and three after; weekly chests in 80% of weeks. A day is quiet when only small steps came (card levels, star looms, sleepers, wishes, depth records). Measured: Sleepsea on day 3 (casual 6), 25 of 26 weekly chests (casual 21), 19 quiet days out of 180 (casual 23), one three-day lull each, after day 117.
- Sleep sand for the town goes to 80 sleepers and gets dearer a little faster: with QA's contract fix a regular player ran out of uses for it by day 49.

### From the 1.5 playtest
- The town shows how far its pictures are while they load, and loads a few packs at a time instead of all at once.
- Before the keepers the top bar says "Tap to earn" instead of a rate nothing earned by itself.

## Page changes and emulator crashes (1.6)

- Full pages open with `CalmRoute`: the new page fades in and the one below is left alone. Android's standard change draws both through extra layers on every frame, which is slow over a living scene. Over the Sleepsea it also crashed the Android 11, 14 and 16 emulators nearly every time (QA finding 66). The water and the travel wipe also clip to rectangles now, which is cheaper; whether the wavy clip played a part was not proven (QA's run without it never reached the map). With the new page change all eight emulator runs that completed (Android 11, 14, 16) went to the map and back four times without a crash.
- The Android 7 emulator now and then crashes inside its own graphics driver (`libEGL_emulation.so`: its list of textures is changed by two threads at once). It did so in 1.5 (1 of 69 first starts) and 1.6 (3 of 69), always at the same place. Phones don't have that file, so `tool/apk_smoke.sh` reports it and only fails when it is more than about one start in ten, or when a crash is anywhere else.
- The game handles every change of the phone itself (`configChanges`). On Android 14 the emulator closed and reopened the game's screen once, seconds after the first start, and in one run Android's WebView (opened by the ads library) crashed right after. The change was `assetsPaths` (0x80000000), which a new theme or wallpaper colour causes on phones; not the SIM, as first thought. The fix is in Test build 1.6.1, not in 1.6; QA forced the change on Android 14 and 16: 23 of 24 starts restarted without it, none of 24 with it. `tool/apk_smoke.sh` prints every such restart with what changed.
- Test build 1.6.2's first check failed on Android 14: the game was gone seconds after a first start, with no crash. Android's own record says why: Google Play services restarted itself, and Android closes every app that is reading a font from it at that moment; the ads library's WebView does. 1.6.1 does it too (1 of 19 starts). It can happen on a phone while Play services updates; play is saved, and the game opens again. Two changes: the ads library now starts after 20 s of a new player's first game (it used to open a browser and load four videos just while the town's pictures load), and `tool/apk_smoke.sh` reports this one cause as a warning, at most 1 + 10 % of starts, and prints who ended the game for any other.

## The launch plan and the earning plan (1.6.3)

### Ads and purchases
- Every ad is asked for by the player. The gift is named first, "Not now" is as big as "Watch", one offer shows at a time, none in the first 30 minutes, at most 20 a day. Only the Welcome back card opens by itself. With Remove ads the gift comes at once. No banners, no ads between screens, none at start.
- What watching is worth, in the 180-day simulation: a player who takes every offer reaches the islands on the same days as one who takes none, is about 10 to 25% further in the town, and has 18% more stars on day 90. (Measured before QA's #60; since then the Dawn blessing's moonstones also stay after the next Dawn, about 10% more a Dawn.)
- Island packs are only in the Shop, for 48 hours after the first arrival. They never open by themselves.
- The Night Pass costs ₹49 for a season of 30 days (Nikhil: a cheap offer, not free). It holds the 30 gifts that were free in 1.6.3. Steps count for everyone from the season's first day, so buying late pays every step reached at once. The game never pushes it: a tile in the Shop and in the Journal, no chip and no badge until it is bought. A season is each player's own, so nobody joins one that is nearly over. Gifts taken in 1.6.3 stay taken.
- The Midnight Pass (Nikhil's wish) is ₹149 and holds the Night Pass and a second row of 30 gifts, with 640 stars, 120 shards, five epic cards and a legendary one. Whoever has the Night Pass upgrades for ₹99, so nobody pays for the first row twice. Outfits and other looks can join the row when they are drawn.
- The daily chest waits when a day is missed; the streak is not lost.

### Pacing
- These are for players without the Night Pass. The Moon Tree is full on day 46 for a regular player and day 134 for a casual one (QA finding 52 asked why it took until day 141).
- 23 of 26 weekly chests are opened in 180 days, 24 by a casual player (finding 51); 28 quiet days for both. With the pass's gifts it was 25 of 26 and 22 to 26 quiet days.
- The dream library opens at 6e7. At 2.2e7 the first night had a stretch of 12.5 minutes with nothing new; the check allows 10. That check moves by a minute or two with any small change to the first hour, so a small failure there is worth a second look before a big answer.
- About a quarter of a regular player's sessions between days 2 and 60 (78 of 295, at five a day) bring nothing new. That is the number to watch in the closed test.

### Safety nets
- Remote values (store/remote_config.md) are clamped to a safe range in the game and start at the next launch, never in the middle of play.
- The review window is asked for after the first island or the third Dawn, once the player has paused for 15 seconds, and at most every 30 days. Play decides whether it shows.
- Surveys are five taps on days 3 and 10, from a chip the player can close. Answers are sent with the last tap.

### Battery
- A scene nobody has touched for ten seconds draws every other frame (`IdlePace`); a touch wakes it at once. Travel, camera moves and dives stay smooth.

### Findings 51 to 57
51 and 52 are answered above. The repo and QA's branches hold no text for 54 to 57 under those numbers; the five fixes QA asked for after 1.5 are in 1.6. If one is still open, QA is asked to name it again.

### Icon
- Luma, because a face with big eyes is the clearest of the three at 48 dp. The whale and the town are kept in store/ for a store test.

## Social (1.7, on branch social-1.7)

- Everything is behind `--dart-define=SOCIAL=true`. Without it the game is the 1.6 one: 1.6 invites, no call to the social server.
- One callable function, `social`, serves every action (functions/src/api.ts). The phone never reads the database, so the rules stay "deny everything". The plan had phones read profiles and lists directly; one door is easier to keep safe, and blocks can't be read around.
- Rewards wait in an inbox on the server. The game pays them into the save, saves, and only then has them struck off; it keeps their ids until the server confirms. A lost answer never pays twice.
- 1.6 invites already on the server keep their 1.6 rewards. New ones follow the four steps. The ladder's perks count whichever number is higher.
- Play time is measured by the server from the gaps between "still playing" calls (at most 7 minutes each). The first time zone a phone reports stays, so changing it makes no extra days.
- A person who is refused or blocked is not told. Last seen is "today", "this week" and so on, never a time.
- Avatars are nightcaps in eight colours: nothing to moderate.
- Any phone's camera reads the friend QR code (it holds the invite link). A scanner inside the game would need the camera permission, so there is none.
- "One phone counts once" is not checked yet: it needs Play Integrity's device recall, or an id that has to be declared. The limits (10 friends a day, 50 in all, days of real play) hold without it.
- In a test build without a server a few Dreamfolk stand in as friends, and the screen says so.
- Gifts hold dream dust (2 minutes of the town's income, 4 at weekends) instead of island materials: useful to everyone, and 30 a day stay below an hour of income.
- A watered tree gives 6 minutes of income at once. That is what the planned "+10% for an hour" is worth, without a second kind of boost to explain.
- Kindness buys nightcaps for the profile card. Looks only.
- Visits are for friends. Clanmates and league rivals follow with those features.
- The picture of a town holds buildings, looks, Dawns and islands reached; no stars, no purchases, no ids. A visit shares the pictures already loaded for the player's own town.
- League: points come from running totals the phone reports; the server pays only what they grew by, at most 90 an hour and 240 a day. Weeks settle when a player comes back, so nothing runs on a clock and it costs nothing.
- Dreamfolk seats are worked out from the group's name and the hour. They are labelled on every row and are skipped when the five places that move up are given.
- Clans: a goal grows when somebody joins, a tier once reached stays. Leaving means the next clan's chest starts next week.
- Help: a clanmate gives one of their own (pearl, starfruit, sleep sand), at most two to a request.
- Chat is kept in Firestore and read again every 7 seconds while open, not in the Realtime Database as planned: one path for every rule (block, mute, age), nothing readable by the phone. Move it when global chat gets busy (about 1,000 players a day), since each look is one function call.
- Under 16: the birth month and year stay on the phone, only "under 16" is sent, and it can't be taken back by answering again.
- The rules and the age question come before the first look at the room for everyone (Nikhil's choice, #72), so there are no ready-made phrases there until they are answered. The privacy page stays as it is.
- The review page asks for the Firebase web settings once and keeps them in the browser, so no key goes into git. Who may review stands in Firestore, config/admins { emails: [...] }.
- Deleting the account switches the social side off until the player taps "Start anew"; otherwise the next start would make a new account at once.
- Notifications about friends: opt-in, at most one a day from the server, and the phone's own plan then keeps to one, so two a day in all. Quiet from 22:00 to 08:00 and while playing; a missed one isn't sent later, the gift waits in the game anyway.
- The clan's notifications: a request goes to clanmates who have reached that island (the server doesn't know what is in their save); a new chest tier goes to everyone who put points in this week. They share the one place a day with gifts and friend requests, and the one switch in Settings ("Friends, clan and league").
- "The league ends soon" is planned by the phone, so it costs no server call: six hours before the end. Where that is at night (India: 23:30) it comes the evening before at 21:00, and a late alarm is dropped once the league is over.
- A dot for help shows only when the player has something to give, and goes once they looked at the clan; it comes back with a new request. League and Chat have no dot, as in the plan.
- They go to the Firebase installation ID (`fid`), not the older token, which Firebase is phasing out.
- The Friends button comes onto the map after the first Dawn; before it, the Journal has the same page, so the first minutes stay calm.

### QA's top 5 from the 1.7 preview
- **Nightcaps are tinted with a colour matrix.** `BlendMode.modulate` left a thin line around the cap on Android 11 to 17. Seen side by side on Android 7, 14 and 16 emulators: old way framed on 14 and 16, matrix clean on all three.
- **A stopped line says why** in three plain kinds: links, numbers and addresses; unkind words; the same line twice. Never which word.
- **Practice clans have as many members as their line says**, and their chests hold what the members brought.
- **The practice note stands on the Friends page only.**

### Easy to understand (1.8)
- **Everyone's work is visible.** Keepers, helpers and carriers walk rounds and hold what they make over their heads; it is dropped where it goes next. Piles by the well and the Post show stock, a small sign shows what a building makes.
- **Nothing shows before it is of use** (`lib/ui/home/calm.dart`): the first minutes have the town, dreamlight and Luma. Upgrades and Keepers come after her five steps, Dawn, the Shop, news and stock numbers with the Loomworks. Anyone past a Dawn has everything.
- **Looms 1 to 4, the well and the Post fit the opening view**, on a 360 x 640 phone too. Looms moved for that; saves are not affected.
- **A new game starts with an empty bucket and the first draw fills it**, so the first tap shows what the well is for. Skipping the tutorial fills it too.
- **Luma says one short line a step**, and the first cards show pictures (pail, arrow, dream), one Upgrade and one Hire.
- **Missions** (`lib/config/goals.dart`, `GoalRules`): one at a time on the town, with a picture, a bar and a reward; a tap goes there, or takes the reward. 37 in a chain for the first night, then three kinds for ever. The save keeps a position: only add at the end. A player from an older version starts at the first thing not done yet; past a Dawn, at the endless ones. The card keeps one place and never moves for an ad offer.
- **One big arrow with a hand** marks what to buy now (`GoalRules.bestBuy`): the mission, else what slows the flow if it costs under a third of the mission. Other arrows are small. The same thing is first in Upgrades, "Best buy now!".
- **Tapping someone at work cheers them on**: they jump, hurry and pay 0.2 seconds of income, at most three times a second.
- **Venues** (`lib/config/venues.dart`, `VenueRules`): places with something to do, kept through Dawn. First the Dream Theater: a tap starts the puppet show, a crowd comes, a tap takes the money. The nightmare play comes at level 3, the opera at 6. The next kind of place is one entry, its art and its spot in `TownMap.venues`.
- **The start is faster.** Helpers cost 12, 8, 5, 12, 20, 30, 40 and 50 times their loom (was 18, then 200 for all), the first after 70 dreamlight earned. Measured for a player who follows the screen: first helper 1:04 (was 1:44), third loom under 5:00 (was 7:22), 15 or more missions in 15 minutes. The simulator's first night stays 60 to 90 minutes; it does not count missions, shows and cheers, so a real first night is shorter.
- **One text at a time over a place**, and "x2 moonlight!" over the building replaces the big tier-up banner.

### QA's suggestions from the 1.6.5 playtest (1.6.7)
- **The map's own buttons (goal chip, Goals, Islands, Games) end 80 dp above the dock** once the tutorial is over (no offer comes before), so where an offer's buttons were there is only the map. They don't jump when an offer comes or goes.
- **"Not now" is an outline**, as big as the yellow button beside it.
- **A garden with more than 14 planted beds shows one ripe label for each star family**, on its fullest bed nearest the middle. A tap still takes that bed only; the button below has the total.
- **When Google Play sends no prices the Shop says so at once**, again beside the paid items further down, and in the Night Pass. The 8 seconds are only for a store that never answers.
- **Welcome back** shows the total and how long the keepers can work; more than three lines about who made what are folded behind "Who made what".

### QA's suggestions from the 1.6.2 and 1.6.4 playtests (1.6.5, 1.6.6)
- **In a season's last three days a pass payment counts for the next season** (1.6.6; in 1.6.5 the last day sold nothing). The page says so above the prices. The upgrade is offered only to those who paid the next Night Pass, so nobody gets both rows for its lower price. A cash payment that clears in those days counts for the next season too, except an upgrade, which joins the Night Pass it was sold for.
- **The Journal's, the pass's and "Skip 30 minutes"'s pictures load right after the town**, one after the other, and stay loaded (about 5 MB), so the tiles are full at once.
- **"Take all" shows every card it brought**, the best first. A single gift keeps its small pop-up.
- **"The same again" waits until the haul is closed**, and its 45 seconds start then.
- **A diver says "brings N% more" only above zero.**
- **With more than 14 stars planted, a bed keeps its label only if the player is needed**: its barn is full, or it is dry. The glow and the harvest button show the rest. No label hangs over the screen's edge.

## 1.8 round A: see it, and know what's next

Nikhil's wish: a zero-brain game, always something to do, with missions, places and character. What was decided:

- **One mission, always on top.** One card, not a list of three: a picture, a few words, a bar, the reward. It replaces the goal chips, the goals button, the news ticker, the flow strip and the info button. Narrow phones and large text get a slimmer card, so that the town stays in view.
- **Missions are chapters.** 37 missions in six chapters. The end of a chapter opens a storybook page, and one chapter opens one place on Dream Street (chapter 1: the Dream Theater). Places the player can't build yet are not shown.
- **One Upgrade button.** A station's card shows what goes in, what comes out and the next best step (a level, a keeper, a carrier or the night's boost). The old, full card waits behind "More", once the Loomworks stands.
- **The map says it all.** Signs show what a building makes each second; the big arrow says what the step brings; whoever could be hired waits at their workplace with a price; tapping a worker cheers them on. In Luma's intro only the building she points at takes taps.
- **The first days stay calm.** Day 2 brings the Night Pass, the starter pack, offers and Opening Night; the Nightmare Edge brings nightmares; chapter 3 brings lucid bubbles; day 3 brings cards. A Dawn, a later town or a purchase opens them all.
- **Pace.** The first Dawn comes after 50 to 90 minutes (was 60 to 90): players follow the missions and lose less time.

## 1.8 round B: more places, a steady pace

- **Dream Street has five places, each with its own use.** The Dream Theater (start a show, take the money), the Wish Fountain (a wish every 5 minutes, and the daily chest), the Pillow Bakery (fresh buns: everyone hurries for a minute), the Lullaby Bandstand (the town earns more, always) and the Moon Clock Tower (more while away). A place that works by itself (`VenueKind.steady`) asks for no taps. All are kept through Dawn. Past the first Dawn their plots come one after another.
- **Missions point at what holds the town up.** Played through the screen, "Grow the third loom" left 10,000 light on the porch, because the Post and the well were too slow. "Make the Post faster" and "Make the well even bigger" took their place, and the town earns about eight times more after ten minutes.
- **A story reward pays part of the next mission** (40% of its price in the first four chapters, 10% after), so its bar never starts empty.
- **The first fifteen minutes are measured through the screen** (`test/ui/first_minutes_test.dart`): at least 25 missions, never more than two and a half minutes between two of them.
- **The night jar holds 8 hours, at a lower rate than playing** (Nikhil, 25 December; it was a full day in full for a while). Away earns 35% of playing, rising towards 70% with everything that helps (helper cards, clock tower, clan), never more. Welcome back shows the jar with a bar and says "Full!" at 8 hours. Festival looms earn 60% while away and the last two goals are lower, so three short visits a day still finish one without paying.
- **Longer waits near the first Dawn.** Something new at least every 12 minutes there (was 10), and up to four quiet days in a row after day 100 (was 3), since a full day away brings things sooner.
- **Later nights** of non-stop play take 4 to 15 minutes; the check wants none under 3½ and an average over 7 (it was: none under 5).
- **The phone check closes another app's "has stopped" box** (Messenger on Android 7) that lay over the game. The game's own crash still fails it.
- **Little stars** (`VenueRules.drop`): five places on the square each have a small winged star that waits for a tap, back 45 seconds after it was caught. One pays 1.5 seconds of income; the fifth, and then every fifteenth, is golden and pays 25. They never run away, so there is always something to do and nothing to miss.
- **A lucid moment no longer multiplies shows, missions, wishes and stars**, and a place's level adds 5% (was 10%), the opera pays 240 seconds (was 360). A level 22 theater paid 20 minutes of income for one show, and a lucid moment on top made one night 42 seconds long. Later nights now take 5 to 26 minutes, whether the player taps every second or every four.
- **One word for everyone who works: helper.** "Keeper" stays only in job names (Well-keeper, Stallkeeper).
- **A worker tapped directly is cheered on**, even with Luma or a star beside them; only a map moment goes first.
- **Luma stops the game only for new places**, with one sentence. Fourteen of her 28 lessons (upgrades, carriers, skills, lanterns, requests, research, cards, stars...) no longer come up: the town shows those things. All can be read in full under "Ask Luma".
- **The last loom costs 160M** (was 230M): between minute 24 and 30 there was nothing but saving.
- **Every wait is short, all the first night** (QA's zero-brain player waited 4 to 8 minutes, then 20): 28 more missions in 13 chapters, cheaper loom helpers, and a third of a mission's price as a head start. `follow_the_hand_test` plays someone who only does the mission and what the hand points at: never over 230 s up to the clock tower, never over six minutes to Nightmare Edge.
- **No mission waits on a show**: with the 20-minute opera on, "put on two shows" stopped everything. Cheering can always be done.
- **A wait says "in 3 min"**, not two big numbers. When it is five minutes or more, the game says once per visit that all is cosy and to rest well. Never a nudge to come back.
- **Coming back is about the helpers**: they hop in one by one, one number counts up. A limit is only mentioned when it was reached.
- **No rates over the buildings**: a picture of what each makes is enough; the number is on its card.
- **The meadow has colour**: patches of moss, lavender and moonlight, wildflowers. Pictures are wide enough for their shadows; arrows and rings follow the building, not its shadow.
- **A red badge over nine is a dot**: "78" reads as a chore.
- **The Loomworks has one Upgrade button** like every building: it betters the cheaper of the Polisher and the Bottler. The Ribboner stays under "More".
- **Cards come into the daily chest on day 3**, when cards come into the game. Before that it gives stars only.
- **Nothing stays over the town after a rare dream**: the pop-up says it is new in the collection, and goes.
- **Weekly goals fit one Dawn-a-few-days players:** 2 Dawns (was 3) and 10 hires (was 15).
- **Nothing speaks of the slowest step any more.** The lesson, the orange tag and the "Fix it" banners are gone. The best-buy arrow and the missions still use it behind the scenes; the arrow is the only thing to follow.
- **Lilac dusk.** Menus were navy on navy. Now warm violet panels with a gold rim, cream words, honey only for what can be tapped, and every card in the colour of what it holds (`cardColors` keeps cream words readable on all of them). The Night Pass opens with a night-sky banner and has a blue row and a rose row, each matching its price card.

## 1.8 round C: depth without thinking

- **Dream Street has twelve places.** Seven more, one every few Dawns (`VenueDef.dawns`), so there is always a next building in sight: the Keepers' Tea House (taps on helpers earn more, up to twice), the Nightmare Menagerie (giggles are light, every 20 minutes), the Sleepy Inn (a guest an hour leaves a gift, eight at most, also while away), the Star-fishing Pier (a star at a time), the Dream Mender (a shard at a time), the Keepsake Museum (every rare dream found helps the town) and the Nightmare Fairground (three rides). Each has at most one thing to do, and one tap does it.
- **The Dream Diary.** Each new day the player comes back, one of the 24 helpers tells what they dreamed: a name, a trait, one line, and +1% for the whole town, for good. A missed day loses nothing.

## 1.9 round 1: fixes and feel

- **Sound with the ringer off.** The game's music and sounds follow the media volume, and never take the sound away from another app.
- **"Good morning, town" plays once** and its layer is gone after it, whatever tab or island comes next.
- **Go, everywhere the same.** Missions and requests fly to the place, open its card and show the hand (`goTo`). A place that is not open says what it needs.
- **A request is never a question.** It starts when it arrives, has no clock and can't be lost. A knock and a letter over the Request Board say it is there. One for a loom that is gone asks for another dream.
- **Small arrows.** A badge of 18 dp, at most three of them, dots for the rest, dots only when zoomed out. The hand is for the first chapter and after Go.
- **Every mini game is limited** and shows tokens: Nightmare Run 3 (one back every 4 h), Bottle 4 (3 h), and so on. None left says "Back soon", no clock.
- **Taps make a building faster**, they pay nothing: +10% for 10 s, up to +50%, one tap counts every 2 s, so there is no point in rapid tapping. It stops when the player leaves. A dream mote comes every ten minutes of play and waits: 3x for 30 s.
- **The 3x rush is for an ad**, three minutes, six a day, each building every ten. It glows only on the slowest building when the next buy is one to five minutes away. Not in the first half hour.
- **No clock on what opens by itself.** "In 3 min" stays for things to buy.
- **First things first.** The well, then the loom, then the story. Cards after a break come one at a time, each after two things done. The question about notifications comes with the first show. Eight ads in a sitting, then none until a break of 30 minutes.
- **An hour of 2x after twenty minutes of play**, once. With it and the taps the first Dawn comes at 28 to 35 minutes in the simulator (it was about 50). Left so on purpose: round 2 takes the Dawn reset out and sets the pace anew.
- **Art**: three looks for the Moon Well and the Dream Theater (`docs/concepts/look_1.9.jpg`, `tool/blender`). Nikhil picked B, Paper lanterns, on 27 December; round 4 builds the town in it.
- **Later in 1.9**: a 2x ad of one hour with four banked, the reward when no ad comes within five seconds, extra plays for gems, a Recommended row.

## 1.9 round 2: Town Level, builders, gems

- **No Dawn any more.** The town never starts over. `growth.town` (1 to 60) fills with what is spent, measured in seconds of the town's own full income, so it can't be rushed by saving or by a boost. One purchase never gives more than one level; missions, new buildings and new looks add a little.
- **Everything opens by Town Level and has a price** (`Roster`): looms, stations, venues, games. The map shows the next plot; the Build tab shows all of them. The order is one list, so nothing opens in a place the player can't reach.
- **Builders.** Two at the start, a third free at Town Level 20, two more for gems. The first three buildings take five seconds; under a minute is always free to finish. A video takes 30 minutes off, twice a building, four times a day. New looks take a builder from Town Level 8.
- **Seven looks** at levels 1, 10, 25, 50, 100, 200 and 300. Looks six and seven use the picture of the fifth until round 4. x10 and Max stop just before a look.
- **Levels cost more the higher they are and end at 300** (support buildings at 30, each +3%). Milestones keep some levels special.
- **Gems** are the old stars under a new name and picture; the save keeps the field `stars`. New players begin with 250. Every gem reward was cut, because gems now also buy builders and time. A purchase or a gift of 2x always counts in full; only the ones for a video or gems stop at four hours.
- **Old saves** are converted (`migrateV3ToV4`): every building and helper ever owned stands, the Town Level comes from them and from the Dawns greeted, levels and dreamlight are set to what fits that level, moonstones are counted on a new scale (+5% each), a letter from Luma says so and brings 250 gems. Tested with real saves written by older versions.
- **What others see**: the Town Level travels in the field that held the number of Dawns, so 1.8 and 1.9 can be friends. The league and clans open at Town Level 8.
- **The hand looks ahead.** It takes the loom that gives most for its price, not the cheapest; never points at a building the builders are busy with; and buys something dear when that brings the mission closer. Someone who only follows it, one tap every three seconds and no boosts, has the bakery at minute 36 and the fifth loom at minute 51. The simulator's player needs half of that.
- **Pace, simulator, free player**: Town Level 5 after 5 minutes, 10 after 26, 15 after an hour, 20 on day 2, 30 on day 7, 40 on day 14, 45 on day 21.
- **Harbour tides 0.7 to 1.5, Isle winds 6% a neighbour, the Village always 1.1**: all three are worth about the same, so moving is a matter of taste.

## 1.9 round 3: buildings and choices

- **Four plots with a choice, and the machine of the Loomworks**: the Theater's troupe, the Second Well, the second Post and the Dye House. Three big picture cards, one tap picks. The first choice is for tapping, the second for looking in now and then, the third for rare finds; the badge "Suits you" goes by cheers and rare dreams per minute of play. No choice is a trap: a test holds the ones that pay in light within 2.7 times of each other at levels 1, 10 and 30.
- **A choice is a whole place of its own** in the settings, with the id of its plot, so level, shows and saves work without knowing about choices. A town from before has the first choice (the puppets), and loses nothing.
- **A rebuild** keeps the level, takes a builder two minutes, and the old one works on until it is done. One a day is free, the next cost 30 gems.
- **The Loomworks machine** counts four levels more for the machine picked, instead of a second machine: nothing new to learn.
- **Ten new places** from Town Level 5 to 20. Homes lift the whole town; the Builders' Lodge shortens every build by 1% a level, down to 70%; the Dream Net fills while the player is away.
- **Six kinds of buildings** (Homes, Gather, Weave, Deliver, Fun, Helpers) are pinned over both menus, so anything is two taps away. A dot means something there can be built now, and it goes once looked at. Three misty shapes per kind, never the whole list.
- **Upgrades is by building**, not by kind of upgrade: one card with its level, hire, training and machines. The three best stand on top. They are weighed once a second, not each frame.
- **Moon Tree and town rank** moved from Build to Upgrades, under "Whole town".
- **Pacing**: the puppets' twenty-second show made the first evening quicker, so the tables were calibrated again. The first ten levels are set by hand: the calibrator plays by the minute and made the start too dear for someone who only follows the hand.
- **The new places are drawn in Blender** (`tool/blender/town.py`, `icons.py`, exported by `sprites.py`) in the Paper lanterns look. The old ones follow in round 4.
- **A request that sits unfinished for 20 minutes gets easier by itself.** Without Give up, a late "reach level N" could hold the only slot for over an hour. After 20 minutes it turns, quietly, into two minutes of dreams from the best loom: same person, same present, nothing lost. A level that can be bought right now is left alone, and dreams already spun still count.

## 1.9 round 5: islands and story

- **A trade ring**: town thread, Sleepsea pearls, Stargarden starlight and Dunes hour sand each light the landmark of the next place, and the sand mends the Great Loom, which feeds the town. Playing anywhere helps somewhere else, and no landmark is ever quite done (100 levels).
- **Goods are counted, not collected.** `TradeRules` compares what the islands already count (dives, trips, harvests, loads) with what it last saw, so no island rule changed. The sum grows ever slower: a player with quick harvests doesn't run off with it.
- **A level gives 4% to its own island and 1% to the town; the Great Loom gives the town 3%.** Side by side, not multiplied. The 180-day check still meets every target.
- **No menu for it.** A round picture on the landmark itself fills up; the first tap says what it is, after that a tap lights the next lamp. Each level is one more light to see: ropes and windows in the Sleepsea, pearls in the old tree, lanterns up the dunes, a brighter thread on the world map.
- **A game from before** gets up to 45 of each good for what it had already done. "Hour sand" and not "sleep sand": the Dunes have that already.
- **Five folk with a bubble** (Dewey the Well-keeper, Pell the Postmaster, Mossback, Ondo, Grain): two chapters of four favours each, then a small one a day for as long as the game is played. A favour only counts what the player does anyway; nothing is handed over or runs out.
- **Favours cross places** (Grain's tea needs water from the Sleepsea), so each one is a reason to sail. One that needs a place nobody has seen waits quietly, without a bubble.
- **A chapter leaves something in the world for good**: ten keepsakes in Blender (`tool/blender/keepsakes.py`), in the scene of whoever asked. Five hours of rest between favours, eighteen between the small ones.
- **Rewards are small on purpose** (2 shards; at a chapter’s end 5 gems and 5 shards): the thing in the scene is the reward.
- **The season's story**: fourteen scenes of two to four lines, told in order by whoever saw it. A golden balloon with a book waits over the teller's head, so nothing ever interrupts play. Skip and Back end a scene; the Dream Diary tells it again. Each pays 3 gems, the last 20.
- **Scenes open with the Town Level, a first visit or a landmark's level**, so lighting the landmarks is what moves the story on. The last one comes with the Great Loom at level 20.
- **Nib** is the nightmare who only wanted to be dreamt about (`tool/blender/nib.py`). Until the Sandman says the name, Nib is only a dark shape. The end asks for a stage: the Nightmare Theater of round 6.
- **Notifications speak in a character's voice** and name one thing: Luma for a finished building, Mossback, Ondo or Grain for their island, and whoever has a new favour to ask. A tap opens that place, except an island not visited yet. The limits stay: opt-in, two a day, never at night.
- **Three new switches, off for old saves**: whoever said yes to other kinds has not said yes to these. New players get all of them with "Yes please", on a card that shows what one looks like.
- **The daily chest** has its own switch, comes last in line and is told at 10:00, only to somebody who opened today's. Special nights use the events' switch.
- **Badges**: somebody with a story or a thank-you counts in the Islands badge, and the map says who it is.

## 1.9 round 7: events

- **The real moon, worked out on the phone** (`config/moon.dart`): within minutes of the published times, no internet, no list to keep. A full moon brings rare dreams three times as often from noon to noon; a new moon brings Nightmare Night, twice as many.
- **A night is a look, a bonus and six treats**, nothing to learn: a light comes by the town every 10 to 20 seconds, tap it. Treats wait at 0, 3, 8, 15, 25 and 40 lights, so the first is a present and all of them are about ten minutes of play. No currency, no shop, no missed streak.
- **Festivals of the year** (`config/nights.dart`, 2027 and 2028 built in): lights, flowers, food and colours, never gods, prayer or religious symbols. Where calendars differ by a day, the festival lasts long enough for both. New dates can come through Remote Config (`event_calendar`, see `store/remote_config.md`) without an update.
- **Two ads, both asked for**: ten lights at once (twice a day), and the last treat once more (that one went in 2.0). They count towards the 20 a day and 8 a sitting. Every treat is reached without them.
- **Never on the first day**, nor while the hand is teaching. A festival goes before a moon night on the same date, so there is one thing at a time.
- **The big festivals are weekends**: Friday to Sunday, every 14 days from 5 February 2027, in the order of `GameEvents.order`. Their id is the theme and its first day, so another calendar from Remote Config never mixes up what a save holds. Ids from before 1.9 keep their old dates.
- **Dream Theater Night** is the fifth theme: sock puppets, shadow plays, moonlight bands and the grand show, for roses. Like the lanterns it comes once in sixteen weeks.
- **Half an hour of a festival for an ad**, three times a day, once a helper works there. Every goal is still reached without it.
- **Notifications**, under the switch for events: a special night at 19:00 on its evening, and "ends soon" for a festival with goals left. Still two a day at most, never at night.
- **Homecoming** (`config/homecoming.dart`): after three days away, a dream was kept for them. It pays once in 14 days at most, so staying away never pays. Time away still earns what it did.
- **The 30-minute glow** pays online dreamlight a second time in the tick, and never while away, so it can't be wasted by closing the game. It isn't the 2x boost: both count.
- **Five missions, one a day**, with a Go button. A day not played is no day lost, nothing runs out. What can't be done here (no Request Board yet, nothing left to buy) becomes "Earn N dreamlight", which always can.
- **On the fifth day one of three**: 15 gems, 25 moon shards or an epic helper card.

- **The bedtime dream** (`config/bedtime.dart`), from Town Level 5: three pictures in the evening, one tap; one tap in the morning opens it. Its day brings 10% more dreamlight, whatever was picked, and that kind of building goes up 1.5 times as fast, so no pick is a wrong one. It waits as long as it takes: no streak, nothing lost.
- **Its button** stands in the town only when there is something to do (from 18:00, and in the morning); the Journal has it all day. No pop-up of its own: the morning has enough of those.
- **The Dream Postcard** is drawn from a few saved facts, not kept as a picture: 30 fit in the album at no cost. The one shared is the one on screen, with the store link. The Postcard Office gives it a golden frame.
- **The home-screen widget** (`JarWidget.kt`): the town and a jar that fills for the eight hours helpers earn. Written without the `home_widget` package: one small file does it. It is told once, on leaving, from when to when; it never starts the game and wakes no phone. `tool/apk_smoke.sh` builds it on every Android version, as a home screen would.

## 1.9 round 6: Grand Works, a full town, the Dream Market

- **Grand Works**: finished buildings merge into eight landmarks. Everything the parts made is kept for good and still flows, the plots are free again, and the next loom on them is 40 times as strong and as dear. So a merge never sets anyone back, and there is no second currency to understand. 5 moonstones, 10 gems, a present every four hours, 300 small levels.
- **The last landmark is called the Dreamloom**: the islands already have a "Great Loom".
- **20 late buildings** (Town Level 22 to 58) stand now with the pictures of a relative; `looksLike` in `config/venues.dart` is removed as each gets its own. Landmarks the same: add the id to `TownMap.landmarksPainted`.
- **Shows, wishes and guests were paying 37 times the town's own income** late in the game, because their level bonus never ended and every new place added its own. The bonus stops at double and more than four places share the crowd (square root). They stay a treat beside the town, not a replacement for it.
- **Well rested**: hours away after the third save up part of a level (0.05 an hour, at most 0.4), and until it is used the bar fills twice as fast. It helps the player of three short visits most, and an all-day player hardly. Two small arrows on the Town Level badge are all there is to see.
- **Decorations**: ten for each kind of building, in a fixed order, one a day: something new every morning for two months, also on days without a new level. One button puts up the next one beside its buildings; nothing to choose, place or arrange. +0.5% for the town each.
- **Pacing now** (simulated): Town Level 15/30/40/50/60 on day 1/6/13/30/69 for the free player, something new on every one of the first 50 days. Six ads a day are 1.4 times as fast, every ad there is 1.45 times, bought gems not at all; three short visits a day 0.66 times. An all-day player with ads needs 44 days. `tool/simulate.dart` fails when any of this slips.
- **Gems**: festivals pay half of what they did and one endless mission in four brings one: about 110 a day in the first week, 60 after.
- **Dream Market**: every Wednesday, not every second one: a rhythm people can remember. Paid with dreamlight, no market coins, each stall once. It hides nothing behind money.
- **No ad came within five seconds?** The reward is given anyway, three times a day. The last ad of a sitting pays its gift too (it used to pay nothing on the offer strips).
- **One more play for gems** (10, then 20) once the day's ad play is used.
- **CI measures one phone's download** (70 MB at most), not the bundle with all three processors in it.
- **Two start-up crashes on CI's emulators, neither in the game's code**: once in the Android 7 emulator's own graphics library (`libEGL_emulation.so`, which no phone has), once in Android 14's WebView, opened by Google's consent check. The consent check stays at launch, as asking comes first. If the WebView one comes again, look at `webview`/`ads` library updates before anything else.

## 1.9.1: the way of the money, gems and gifts in reach

From Nikhil's play of 1.9.0 on 28 December: only the last currency was in sight, free gems were everywhere, the shop, the Night Pass and the ads were hard to find, and every build took five seconds.

- **The three steps stand under the top bar** (`ui/home/flow_strip.dart`): moonlight, dreams, dreamlight, with arrows, what waits and what comes each second. The slowest step is orange and says "Slowest", or "By hand" when it has no helper; a tap goes to its building. This replaces the 1.8 rule of never saying it. One dialog after the tutorial shows the order once. The strip is away during Welcome back, and lying down while a card is open.
- **Gems are rare for free**: about 17 a day in the first week and 15 after (they were 110 and 60). Most small rewards pay shards instead. New players start with 10. Prices of gem packs did not change.
- **Builds**: 15 seconds at Town Level 1, 6 minutes at 10, half an hour at 15, two hours at 30, nine at 60. An ad takes half an hour off, four for a build and twelve a day; under 30 minutes it finishes the build. Only the last ten seconds are free to skip.
- **Too little dreamlight or too few gems is never a dead end**: the button stays, and opens a sheet with gems for the missing dreamlight, an ad, and the shop. Dreamlight comes in bags of income time (`game/engine/light.dart`), so its price is fair at every level.
- **Shop in the dock from the end of the tutorial**, the gem counter with a green plus at the top, and three buttons in the town: the builder's ad, Gifts and the Night Pass. The pass begins at Town Level 3. Its price and Midnight's stay ₹49 and ₹149.
- **Ads**: still only when asked for, the gift named first. At most 60 a day and 20 a sitting (they were 20 and 8). A visitor with a gift comes every 4 to 6 minutes of play. The Gifts sheet lists every ad there is now, with how many are left. A player who watches 30 a day is 1.56 times as fast as one who watches none.
- **Planned rupee prices show only in test builds** (`config/planned_prices.dart`); the store build shows what Google Play sends.
- **Pacing** (simulated, free player): Town Level 10 after 25 minutes, 15 on day 1, 20 on day 3, 30 on day 7, 40 on day 14.

## 2.0, round 6: an event every day

From the approved plan. The first icon at the right of the town always says what is on and how long.

- **The week** (`config/events.dart`, `config/week.dart`), in the player's own time: Dream Rush on Monday and Tuesday, the Lantern Wheel on Wednesday, the main event from Thursday to Sunday, every week. Moon nights and festivals come on top. `test/week/week_test.dart` walks every hour of 2027 and finds something on in each.
- **The main events come in turn**, ten themes, ten weeks a round; Remote Config can change the order and send whole themes with pictures the app has, but no costs or goals. `festival_shift_days` is gone. Events of 1.9 keep their ids, so a festival that runs during the update goes on.
- **Relaxed is enough**: three sittings of ten minutes a day, no ads and no money, reach every goal the first time (`test/week/pace_test.dart` plays it out).
- **Badges, not ranks**: bronze, silver, gold and dream at 3, 5, 7 and 10 goals, the best one kept for each theme. Gold makes the same event harder next time, eight times a step, with more shards, three steps at most; the relaxed player still gets gold there. Nobody is compared with anybody.
- **Dream Rush**: six tasks of the normal game, other ones every week and for every player. Each pays by itself when it is done, and gives a wheel ticket. Three of them can always be done.
- **Lantern Wheel**: one free spin, one for an ad, the rest with tickets from the rush and the main event's goals, never for gems or money. The big prize is certain by the tenth spin, and the screen counts down to it. The prize is paid when the button is pressed, before the wheel stops, so closing the game loses nothing. Tickets keep.
- **Two ads for events**: the main event pays double for the next half hour of play (it waits while the game is closed), and the shower of lights. The half hour at once and the second last treat went.
- **Nothing is lost**: event looms go on while away, what is left at the end becomes dreamlight, and playing the town drops a little of the event's currency.
- **The banner on the Build tab and the Journal's tile went**: the button is the one way in.
- **Gold leaves something in the town**: each theme has one prize, a piece that stands on the Festival Lawn south of the town for good. A tap on it opens the badges. The plan spoke of building skins and outfits; pieces from pictures the game already has need no new art and stand in plain sight. Its first prize lays the lawn's stones.
- **Every month dresses the town**: its trees and every other lamp of the roads change, Winter Lights in January, blossom in spring, gifts in December. Swapped pictures only, so nothing new stands in the way.
- **Badges of a sent theme are kept** when Remote Config stops sending it, and its progress waits when the game starts before the config is there.

## 2.0: the first ten minutes and the Upgrades menu (round 7)

- **While Luma teaches hiring, the light is kept for it**: price tags sell only the first helper, the card's Upgrade button waits, and her finger points at the same tag that is lit, the cheapest one. "Skip" always ends it. Measured for a player who taps what is lit: first helper at 0:46, all three hand jobs done by themselves at 2:33 (tests allow 3 and 10 minutes).
- **The second loom comes at about two minutes** (QA's slow player waited 6:50): the first helper costs 20 instead of 40, the second loom half as much, and Town Level 2 comes a little sooner. Measured: 1:31 with a tap round every 2 seconds, 3:20 every 5, 6:15 every 10.
- **One "Best next" on top of Upgrades**, bought right there; two more under it show the way. Effects are said as "+20% dreams", and a machine that costs more than four times what is there stays hidden.
- **The counter shows four digits, everything else three**.
- **"Catch a loom right on time"** asks for 3, 10 and 25 instead of 10, 100 and 500: helpers do the tapping soon.
- **Price tags give way** to a nightmare or a little star: those won't wait.
- **Weekly events pay about 15 gems a week at most**: the fourth goal gives 5 gems instead of 8, since the main event now comes every week instead of every second one.
- **The Lantern Wheel shows the chance of every prize**, because a spin can be had for an ad.
- **The dreamlight gift grows with play**: 3 minutes of income at first, 15 after an hour. It slows a player who takes every ad only a little (Town Level 10 at 8 minutes instead of 7, others about 18), and that is fine: later on they are 1.3 times as fast as a free player, no more.
- **A minigame play for gems shows its odds on the card, above the button** (Google Play asks for them before a purchase that can win something random): which helper the card is for, which companion a tamed nightmare wakes as, and the chance of a rare dream. On the card, because a price of 10 gems is not asked about again. `play_odds_test` compares the words with thousands of plays.
