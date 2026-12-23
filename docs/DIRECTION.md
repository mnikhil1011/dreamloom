# Art and play direction for the 1.6 rework

**The goal above all others: the game is extremely fun, and nice to watch.**
When two options are open, take the one that is more fun to play and watch.

Nikhil, on 1.6: only the first island looks good; every place must be very
scenic and unique, with a good background, and pull the player into the
story. The menus need better design. Fewer big menus with text.

## What was wrong

- The islands were props on matching saucers, in rows, over a flat colour.
  No ground, no distance, no landmark: a shop shelf, not a place.
- The world map was four boxes with captions.
- Each scene sat between two dark bands (counters above, buttons below), so
  the world got about half of the screen.
- Nearly every tap opened a sheet with a list to read.

## Rules

1. **The place is the screen.** The scene runs from edge to edge. Counters
   and buttons float over it, and there are few of them.
2. **Touch the thing.** What an object does happens at the object: tap it
   and a small bubble opens beside it with a picture, the gain ("+25%"), the
   cost, and one button. Sheets stay for the shop, settings and collections.
3. **Show it, don't write it.** Full, ripe, busy, asleep and locked are
   seen in the picture. A number may stand beside a picture. A sentence
   needs a good reason; the longer words are behind the "i".
4. **Every place has a landmark, a distance and a foreground**, one light
   and one weather. You can tell the place from a thumbnail.
5. **Something always moves**, and something rare happens now and then.
6. **Everything earned is seen**: it flies to its counter, the counter
   ticks, the thing that paid bounces.
7. One or two taps from the scene to anything done every day.
8. Readable from 320 dp and at 2x text; tap targets 48 dp; still when the
   phone asks for less motion; smooth on cheap phones.

## The places

| | Light | Landmark | Distance | Foreground | Always moving | Colours |
|---|---|---|---|---|---|---|
| **Dream town** | late evening, warm windows | the looms and the well | rooftops, mist | lanterns | townsfolk, fireflies | violet, moon gold |
| **Sleepsea** | moonlight falling through water | a sunken bell tower with one lit window | drowned rooftops, a sleeping whale | kelp and rock, out of focus | rays, bubbles, fish, kelp | teal to ink blue, pearl pink |
| **Stargarden** | clear night above the clouds | the oldest star tree, hung with lamps | Milky Way, a huge moon, cloud mountains | grass and star flowers | drifting cloud, falling stars, Ondo | plum, mint, star gold |
| **Hourglass Dunes** | golden hour; violet dusk at the far rings | a giant half-buried hourglass on the horizon | dune ridges with long shadows, ruins | reeds and rock | blown sand, caravans, birds | apricot, rose, indigo |
| **World map** | moonrise over one sea | Driftlight Station's light | all places in one view | clouds | boats on their routes, fog over what is unknown | blue, gold |

The sceneries are rendered in Blender (`tool/scenery/`), in layers, so they
shift against each other. Things that change with play stay sprites.
Beds, corals and oases stand on the ground of the scene, at uneven places
that follow it, never in a grid.

## The story

Told in single lines by whoever is there, never more than one at a time,
always skippable.

- **Why:** one night the town forgot how to dream. Its dreams drifted off
  and made places of their own. Luma and the player bring them home.
- **Chapter 1, The town that forgot.** The looms wake.
- **Chapter 2, The sleeping sea.** The oldest dreams sank. Someone still
  rings the bell in the drowned tower.
- **Chapter 3, The garden above.** Wishes nobody made any more went to seed.
- **Chapter 4, The hour that stopped.** The Sandman fell asleep on the
  job, and time ran out into a desert.
- Each arrival opens on the landmark, with the chapter's name and one line.
  Milestones change something in the scenery (a window lights, the tree
  gains lamps, the hourglass rises).

## Order of work

1. Sleepsea, Stargarden, Dunes: scenery, layout, bubbles instead of sheets
   for what is done daily, arrivals.
2. World map as one painted view.
3. One set of parts (panel, button, bubble, chip, bar) with sound, press and
   shine; then the town's top and bottom bars, then each sheet, the ones a
   new player meets first going first.
4. Loading picture, story lines, chapter cards, reward flights everywhere.
5. The full checks (all sizes, six Android versions, saves), then a build.

Before and after pictures go to `docs/rework/`.
