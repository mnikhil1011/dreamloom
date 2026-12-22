# Art v3 prototype: pre-rendered 3D sprites

**Question.** Can free, commercial-OK 3D models, rendered offline into
sprites, make Dreamloom look about ten times better than the code-drawn
vector town?

**Short answer.** Yes for polish and readability, with caveats; see the
honest assessment below. Everything here is a working pipeline, not a
paint-over: three.js renders real models in headless Chromium, and a 2D
compositor builds the mock-ups the way Flutter would draw them.

| File | What it shows |
|---|---|
| `mock_home.jpg` | Village home screen, 1080×2400: town in the top 65%, compact loom sheet |
| `mock_harbour.jpg` | Harbour home: water, dock, boats, lighthouse with beam |
| `mock_loomworks.jpg` | Loomworks district (conveyor lines, three machines, factory hall), with the locked Sleepwalk Boulevard under mist |
| `mock_map.jpg` | The whole map (2880×1920, zoomed out): Lantern Square unlocked, six districts under mist with "?" signs |
| `compare_village.jpg`, `compare_harbour.jpg`, `compare_town_crop.jpg` | Current build next to the prototype |
| `sheet_workshops.jpg` | 4 tiers × 3 towns |
| `sheet_props.jpg` | Cottages, nature, lamps, Harbour, Isles and Loomworks sprites |
| `layers_demo.jpg` | One workshop: colour, glow layer, roof mask, and runtime tints |

## 1. Survey: what is reachable and what fits

Only GitHub and package registries are reachable from here. kenney.nl,
quaternius.com, poly.pizza, polyhaven.com and itch.io are blocked, so only
creator-published GitHub mirrors could be used.

| Source (GitHub) | Licence (checked in repo) | Fit for a cosy night dream town |
|---|---|---|
| **KayKit Medieval Hexagon Pack** (Kay Lousberg) | CC0 | **Excellent.** Timber cottages, a watermill (a turning wheel, so a natural "loom"), a windmill, well, market, church, blacksmith, lumbermill, trees, rocks, clouds, fences and flags. Soft gradient atlas; four team-colour variants show that the roof is one palette cell, so the game can retint it. |
| **KayKit Halloween Bits** | CC0 | Good, used sparingly: lanterns, lamp posts, path stones. Avoid the skulls and graves. |
| **KayKit Character Pack: Adventurers** | CC0, **rigged** with 70+ clips | Used in 1.2 for the Mage helper (a floppy hat as a nightcap). Removed in 1.3: the procedural townsfolk replaced it. |
| KayKit City Builder Bits, Restaurant, Furniture, Dungeon, Prototype, Space Base, Skeletons | CC0 | Same style family but wrong theme (modern city, dungeon). Useful later for interiors or the Market. |
| Kenney Starter Kits (City Builder, Racing, Platformer…) | Models CC0, repo MIT | A cleaner, more toy-like style that clashes with KayKit. Not used. |
| Quaternius | (no creator GitHub mirror found) | — |

**Chosen:** the KayKit family only. One author, one gradient-atlas
texture style, one scale, so every sprite matches. The packs had no boat,
lighthouse, dock, floating rock, kite, conveyor or machine, so
`tool/render3d/procedural.js` builds those as original low-poly geometry
in the same flat-faceted style.

**Fallbacks, if 3D is rejected:**
- (a) An improved 2D vector style: bigger buildings, fewer of them, real
  shading and baked lighting, using the same layout lessons as these
  mocks.
- (b) Flutter fragment shaders, used only for sky, bloom, mist and water on
  top of the current art.

Option (b) also works *together with* the 3D sprites; see section 5.

Licences, sources and commits are in `assets/3d/LICENSES.md`.

## 2. The renderer

```
cd tool/render3d && npm install          # three@0.170 from npm (Playwright/Chromium are preinstalled)
node tool/render3d/render.js sprites [regex]   # render sprite specs -> assets/3d/sprites/ (+ manifest.json)
node tool/render3d/render.js webp              # encode all PNGs to WebP -> assets/3d/webp/
node tool/render3d/render.js mock [village|harbour|loomworks|map]   # -> docs/art3d/mock_*.png (committed as .jpg)
node tool/render3d/render.js all               # all of the above (~6 min on CPU/SwiftShader)
node tool/render3d/render.js look <specs.js> [regex]   # quick preview sheet -> tool/render3d/out/look.png
node tool/render3d/render.js contact <regex>   # contact sheet of raw source models (survey aid)
python3 tool/render3d/make_sheets.py           # rebuild the sheets/comparisons in docs/art3d/
```

| File | Role |
|---|---|
| `scene.html` | three.js scene. It sets up the camera and lights, recolours palette cells, and runs the colour, glow and roof passes, plus crop and anchor. |
| `sprites.js` | Every sprite spec: the parts, their positions, and the town styles |
| `procedural.js` | The original procedural props |
| `layouts.js` | The mock-up layouts (world positions) |
| `mock.html` | The 2D compositor and the UI sketch |
| `render.js` | A local HTTP server, Playwright, and the commands above |

**Camera.** Orthographic 3/4 view: 30° elevation, 45° azimuth, camera at
+X+Z. A fixed **240 px per world unit** keeps every sprite in scale. One
KayKit hex is 2 units; a cottage is about 1 unit tall, about 300 px.

**Lighting.**
- Moonlight key: cool lavender directional light with soft VSM shadows.
- Sky/ground hemisphere fill and a violet back light.
- A Fresnel rim term in the shader.
- Warm point lights placed automatically just outside every cluster of
  window faces. They are found from the palette cell, so windows spill
  candle-light onto walls and steps.
- GTAO ambient occlusion.
- ACES tone mapping.
- 2× supersampling.
- Transparent background with a shadow-catcher plane, so each sprite
  carries its own soft contact shadow.

**Palette-cell tricks.** KayKit colours everything from one 8×4 swatch
atlas. The shader knows each fragment's swatch ("cell") and can:
- recolour it, which gives the per-town styles (lavender Village,
  whitewashed and navy Harbour, cream and teal Isles);
- mark it emissive (windows are cell 14, lantern glass cell 26);
- isolate it into a mask (the roof and flag colour is cell 24).

**Outputs per sprite:**
- `name.png`: colour, RGBA. The roof is rendered lit in a neutral light grey.
- `name_glow.png`: warm-coloured window and lantern layer, alpha = mask. Draw it
  additively.
- `name_roof.png`: roof/banner mask (workshops only), for the loom tint.
- `manifest.json`: size, **anchor** (the pixel where the model's ground origin
  sits), ppu, and which layers exist.

## 3. Sprites

There are 55 sprites (111 files with their layers). Sizes are at 240 ppu.
In the mock the phone draws them at 150 ppu (×0.625).

| Group | Sprites | Typical size (px) |
|---|---|---|
| Workshops, 4 tiers × Village/Harbour/Isles | `{town}_workshop_t1..t4` (+ glow + roof) | t1 432×324 → t4 802×645; Isles on floating rock up to 1080×1000 |
| Cottages | `{town}_cottage_a/b` | 425×312, 444×397 |
| Nature, props | `tree_pine`, `tree_pine_small`, `tree_blossom`, `tree_grove`, `rock`, `crates`, `path_stones_a/b`, `fence_wood`, `fence_wood_gate` | 140–580 wide |
| Lights | `lamp_post`, `lamp_standing`, `well` (the Moon Well, with a blue glow) | 106–320 |
| Harbour | `harbour_boat`, `harbour_boat_small`, `harbour_lighthouse`, `harbour_dock` | up to 725×934 |
| Isles | `isles_rock_base`, `isles_cloud`, `isles_kite` | up to 957×742 |
| Loomworks | `loomworks_hall`, `machine_polisher`, `machine_bottler`, `machine_ribboner`, `conveyor_x`, `conveyor_z`, `conveyor_x_empty` | 490–950 wide |
| Locked plots | `mist_sign` (glowing "?" signpost) | 335×391 |

**Tiers.** Tiers are composed from pack parts:
1. A hut with a water-wheel loom.
2. A two-storey house with a bigger wheel, a banner and a lamp.
3. A watermill hall with an annex and flags.
4. A grand compound: windmill, watermill hall, house, banners and crates.

The Isles versions sit on a floating rock and, from tier 3, fly a kite.

## 4. Size budget (APK)

| What | WebP size |
|---|---|
| Everything rendered now (111 files, WebP q90 colour / q80 masks) | **1.2 MB** (the PNG masters are 7 MB and stay out of the APK) |
| Remaining districts at full detail (Boulevard, Market, Hill, Edge, Gate), about 6–10 sprites each | +1.5–2.5 MB |
| Ground backdrops: one 4×3-screen map per town at 150 ppu, about 4300×4700 px, cut into tiles | about 1.2 MB per town, so +3.6 MB |
| Helper tints and extra animation clips (cheer, carry) | +0.5 MB |
| **Estimated total** | **≈ 7–8 MB**, well under the 15 MB limit |

Roofs are tinted at runtime, so the 8 loom colours cost nothing extra. Lower
the 240 ppu render to 180 ppu and the size falls by about 40% again.

## 5. How Flutter should use it

1. **Atlas.** Pack `assets/3d/webp/**` into one or two texture atlases per town,
   for example with a small `tool/` script. Load each atlas once with
   `decodeImageFromList` and draw with `Canvas.drawAtlas`, or `drawImageRect`
   per sprite. Use `FilterQuality.medium`.
2. **Placement.** Each building has a world position (x, z on the ground).
   Screen = camera transform of the world point, using the same projection
   as the renderer:
   - `sx = ppu*(x - z)*0.7071`
   - `sy = ppu*(x + z)*0.7071*0.5`

   Draw the sprite at `screen - anchor*scale`, with
   `scale = screenPpu/240 × zoom`.
3. **Depth.** Sort by `sy` of the anchor, back to front, every frame (it is
   cheap). The static ground is one pre-rendered backdrop per town: meadow,
   paving and the tree line, with the lamp light-pools baked in. Render it
   with the `mock` backdrop code, tile it in 1024² pieces, and draw only the
   tiles that are visible.
4. **Roof tint.** Draw the sprite, then draw it again through the roof mask,
   multiplied by the loom colour: draw the `_roof` image with
   `BlendMode.dstIn` into a saveLayer, then `BlendMode.multiply` with the
   colour. Cache the tinted result per (sprite, colour) in a `Picture` or
   image. It changes only on level-up.
5. **Glow layer.** Draw `_glow` with `BlendMode.plus`:
   - once sharp, at about 60%;
   - once through `ImageFilter.blur(σ≈8–16)` for bloom.

   Animate its opacity per building with a little noise for candle flicker.
   For "sleepers in windows", turn single windows off and on, which needs
   per-window masks (a renderer option to add later).
6. **Motion.** Townsfolk cycle their 6 walk frames at 10–12 fps along paths and
   mirror the sprite horizontally for the other direction. Wheels, boats
   and kites need a few extra frames; the renderer can already set node
   rotations (`spin`) and animation time (`t`). Fireflies, dream trails,
   mist, the lighthouse beam and water glints stay as cheap 2D effects or
   fragment shaders, as in `mock.html`.
7. **Locked districts.**
   - Draw the district's sprites as flat dark silhouettes, using a
     `ColorFilter` with `srcIn` and #2a2458.
   - Cover them with mist: a few big blurred radial blobs, or a
     fragment-shader noise, drifting slowly.
   - Put the "?" sign and its label on top.
   - On unlock, fade the mist and swap the silhouettes for the real sprites.

**Built in 1.3: `lib/ui/world/`.** `SpriteBank` loads the manifest and
packs sprites into runtime atlases per pack (an animation family, one big
building, or a folder of small props), at a decode scale chosen per device
(`SpriteQuality`: 0.625 / 0.8 / 1.0), with mirrored walker frames and a
baked half-resolution bloom, and frees least-recently-drawn packs over a
byte budget. `WorldCamera` is the projection above plus pan, pinch zoom
(0.6-1.6), fling, bounds and fly-to. `WorldView` draws grounds (feathered
into one big night meadow), depth-sorted `drawAtlas` batches, additive
glow with flicker, fireflies, particles, tap squash and mist over locked
districts. `lantern_square_demo.dart` lays out the village mock-up.
Screenshots: `docs/screens13/`.

## 6. Honest assessment

The `compare_*.jpg` images show the current build and the prototype side by
side.

**What is clearly better:**
- **Form and light.** Real 3D volumes with consistent moonlight, contact
  shadows, AO, rim light and warm window spill. The current art is flat
  vector shapes with painted shading. Next to it the prototype looks like a
  "real" mobile game; the KayKit style is close to the cosy diorama look of
  top idle and town games.
- **Readability.** Fewer, larger buildings with a clear silhouette per tier.
  Tier growth (hut → mill → compound) is obvious at a glance, which it is
  not today.
- **Scale to the new design.** The same pipeline produced a believable
  factory district, a harbour and a world map in hours. Adding a district
  means a few spec lines, not hand-drawing.
- **Cost.** About 1.2 MB for everything so far. Runtime cost is low: blitting
  sprites is cheaper than today's per-frame vector drawing.

**What is not better yet (be careful before calling it "10×"):**
- **Charm and busyness.** The current screen has more going on: bubbles,
  a cat, sheep, a mascot, pastel variety. The static mock looks calmer and a
  bit emptier. In the real game, the moving layer (helpers walking, wheels
  turning, glows flickering, dream trails) must be brought back on top, or
  it will feel less alive.
- **Generic risk.** KayKit is popular. Players who know asset stores may
  recognise the windmill and houses. The recolours (lavender/plum, roof
  tints), procedural dream props and night lighting help, but a few custom
  hero pieces (the Moon Well, a real "loom" workshop with spinning threads,
  the Moon Gate) would make it feel ours.
- **Weak spots in this prototype:**
  - The lamp posts (a Halloween "gallows" post) read a bit spooky.
  - Window glow is subtle at phone scale.
  - The Moon Well is plain.
  - The procedural machines and boats are simpler than the KayKit pieces.
  - The meadow is flat teal.
  - Harbour shore tiles are ragged.
  - The helpers are all one model (wizard hats), with no loom-colour cloaks
    yet.

  All of these are fixable in the specs.
- **Wizards are not townsfolk.** The Mage reads as "cute little wizard".
  That works with the dream-magic theme, but it is a change of character
  design.

**Verdict.** A big step up in polish, depth and readability: about
"3–5× better" on a static screenshot, and plausibly the asked-for "10×"
once animation, glow flicker and a few custom hero buildings are in. It is
the strongest available route within the licence and network limits.
Recommended: go ahead, starting with the Village and the Loomworks, and add
hero props before launch.

## 7. Integration checklist

- Add `assets/3d/webp/` (and later the atlases and backdrops) to
  `pubspec.yaml`. Do not ship `assets/3d/src` or the PNG masters.
- Add a `SpriteTown` painter:
  - manifest loader;
  - projection;
  - y-sort;
  - tint cache;
  - additive glow with flicker;
  - silhouette and mist for locked districts.

  Keep the current gameplay hooks: tap targets come from sprite bounds.
- Map each loom to a workshop tier sprite, plus the loom colour for its roof
  tint.
- Render the town backdrops at full map size with the `layouts.js` approach,
  then tile them.
- Add a CREDITS line for KayKit. It is optional, since the packs are CC0.
- `tool/render3d/node_modules` and `out/` are ignored through
  `tool/render3d/.gitignore`.

## 8. The 1.3 sprite set (phase 2)

Everything in this section is **original procedural geometry** written for
Dreamloom (no new third-party files; see `assets/3d/LICENSES.md`). It uses the
same camera, lights and **240 ppu**, so it shares one scale with the 1.2
sprites, and every sprite has a manifest anchor (ground origin).

New tooling:

| File | Role |
|---|---|
| `kit.js` | Shared helpers: rounded boxes, the night palette, house shell, windows, lanterns, flowers, crescent and star shapes |
| `buildings.js` | Showpieces, district buildings, props and map-moment props |
| `creatures.js` | Townsfolk and keepers (with walk/idle/lost/cheer poses and outfit levels), Luma, companions, mist creatures |
| `specs13.js` | Every 1.3 sprite spec (appended to `sprites.js`) |
| `story.js` | Luma's intro story scenes (`render.js story`) |
| `make_mist.py` | The tileable mist overlay and a mist puff |

`render.js sprites @13` renders just the 1.3 set (about 12 minutes on
SwiftShader). `scene.html` gained a camera override (`spec.cam {elev, azim}`)
for front-facing portraits, mood light colours (`hemiColor`, `moonColor`,
`backColor`), `emissiveK`, extra point lights, and it now frees GPU memory
between renders. Without that, long runs ran out of memory.

### Sprite list (WebP, colour + `_glow` + `_roof` layers)

| Group (folder) | Sprites | WebP |
|---|---|---|
| Showpieces (`showpieces/`) | `moon_well`, `moon_well_basic` (glowing pool, crescent arch, bucket winch), `loom_workshop_1..4` (1-4 storeys; big window with a visible loom frame and wheel, plus an outer loom wheel; **roof mask for the loom tint**), `dream_post` (letter chutes, balloon mast), `moon_gate_0..3` (runes and portal glow brighter with power) | 570 KB |
| Villagers (`folk/`) | `villager_{blue,pink,mint,lavender}_walk_0..5` and `_idle`: nightcaps, pyjamas and slippers, eyes closed | 137 KB |
| Keepers (`keepers/`) | `{wellkeeper,postmaster,foreman,usher,stallkeeper,astronomer,warden}_l{1,5,10,25}_walk_0..5` and `_idle`. Lv 1 is the role outfit with its item (bucket, satchel, goggles and wrench, lantern pole, apron, star robe, ward-lantern); **Lv 5 adds a hat, Lv 10 a tool, Lv 25 a glowing trim** | 1.02 MB |
| Card portraits (`portraits/`) | `portrait_{role}_l1`, `portrait_{role}_l25`, `portrait_villager_{palette}` (front view, 560 ppu) | 254 KB |
| Luma (`luma/`) | `luma_idle_0..7` (hover loop), `luma_talk`, `luma_point`, `luma_happy`, `luma_portrait`, `luma_portrait_happy` (1100 ppu) | 221 KB |
| Story (`story/`) | `story_1_dim_town`, `story_2_luma_wakes`, `story_3_looms_glow`, `story_4_dawn` (1080x1350, full frames; the caption text is in the manifest and is not baked in) | 435 KB |
| Companions (`companions/`) | `{puddlemoth,snorebat,glimmerling,boohum,sheetling,lanternshade,halodrift,starwing,dawnfeather}_idle_0..5` and `_portrait`. The guardians are round moonlight spirits with feather wings, a light ring and a comet tail; no religious motifs | 437 KB |
| Loomworks (`loomworks/`) | `loomworks_hall_1..3` (sawtooth factory: more chimneys, and a dream tank at tier 3), `machine_{polisher,bottler,ribboner}_1..3` (gauges at 2, a glowing core at 3), `conveyor_x_1..3` (1-3 jars) | 645 KB (with the 1.2 set) |
| Sleepwalk Boulevard (`boulevard/`) | `lamp_post_friendly`, `lamp_post_double`, `lamp_post_banner_pink/_blue` (curly posts with round lamps, replacing the gallows-like 1.2 post), `bunting`, `parade_float_{moon,sheep,star}` | 139 KB |
| Market Square (`market/`) | `market_stall_1..3` (jars / fruit / cloth; striped awnings, then lanterns and a sign, then crates), `market_awning`, `request_board` | 115 KB |
| Stargazing Hill (`hill/`) | `observatory_closed`, `observatory_open` (the dome splits and the telescope looks out), `telescope`, `luma_perch` | 102 KB |
| Nightmare Edge (`edge/`) | `watchtower_1..3` (the ward-lantern grows, then banners, then ward stones), `nightmare_lab_1..3` (more jar shelves, a sign, then a glass dome with a napping nightmare), `companion_nook`, `ward_wall`, `mistling_{wisp,puff,kitten}_0..3` (cute-spooky) | 317 KB |
| Map moments (`moments/`) | `moment_falling_star`, `moment_lost_sleepwalker_0..3` (a "?" bubble, one per palette), `moment_jam_sparkle_0..2`, `moment_merchant_cart`, `moment_nightmare_0..3` (a grumpy storm-puff) | 100 KB |
| Grounds (`ground/`) | `ground_{meadow,loomworks,boulevard,market,hill,edge}`: a meadow disc per district with flower patches, paths and plazas, at **160 ppu** (scale ×1.5 to match) | 298 KB |
| FX (`fx/`) | `mist_tile` (512² tileable, for locked districts; scroll it slowly), `mist_puff` | 74 KB |

**Totals.** 452 sprites in the manifest (462 before the 1.2 Mage helper was
deleted), 905 WebP files, **5.66 MB** (1.2
and 1.3 together; the PNG masters are 34 MB and stay out of the APK). That
leaves about 2.3 MB of the ~8 MB budget. The keepers are the largest group
(4 levels × 7 roles × 7 frames). If size gets tight, render keeper walks
only at Lv 1 and Lv 25, which saves about 0.5 MB.

### Using them in Flutter

- **Facing.** Walkers face +Z: on screen they walk down-left. Flip
  horizontally for down-right. For up-left and up-right, reuse the frames
  flipped; at this size the back view is barely noticeable. Luma, the
  companions and the mist creatures face the camera.
- **Frames.** Walk cycles run at about 8–10 fps. Luma's hover is 8 frames at
  about 10 fps; companion floats are 6 frames at about 6 fps. Add a small
  sine bob in code for extra float.
- **Rarity scarf and level badge** are left to the UI layer (DECISIONS):
  draw a coloured scarf strip over the neck of the portrait or sprite, and the
  level badge above the head.
- **Roof tint.** `loom_workshop_*` have `_roof` masks and are tinted per loom
  exactly like the 1.2 workshops. Every other new building has a fixed roof
  colour.
- **Glow.** Additive, as in 1.2. Pulse `moon_gate_*_glow` and
  `watchtower_*_glow` slowly. Swap `moon_gate_0..3` as the gate powers up.
- **Story.** Show the four story frames full-screen, with the captions from
  `manifest.json` in Baloo2.
- **Mist.** Tile `fx/mist_tile` over locked districts at 50–70% opacity,
  drifting about 8 px/s. Put `mistling_*` and `moment_nightmare_*` on top.

### Mock-ups and sheets

- `mock_home.jpg`: the Village with the Moon Well, the loom workshops (tiers
  1–4, tinted), the Dream Post, the friendly lamps, Luma's Perch, Luma,
  a Snorebat, villagers and keepers.
- `sheet_showpieces`, `sheet_townsfolk`, `sheet_portraits`, `sheet_luma`
  (with the story frames), `sheet_companions`, `sheet_districts`,
  `sheet_moments` and `sheet_grounds` (with the mist tile).
- `mock_harbour`, `mock_loomworks` and `mock_map` are unchanged from 1.2.

### Honest notes on phase 2

- **Strongest:** Luma (big-eyed and readable even at 160 px), the companions
  and ghosts, the Moon Gate power states, the Dream Post, the market stalls
  and the story frames. The new curly lamp posts fix the "gallows" look.
- **Townsfolk:**
  - They are small (about 130 px tall at 240 ppu, about 80 px on the phone).
  - The walk cycle is a gentle 6-frame waddle. It reads as sleepy, but it is
    not a crisp run.
  - Identity comes mostly from colour and hat, and the hand items are tiny at
    phone size.
  - The portraits carry the detail.
- **`luma_point`:** the pointing arm is mostly hidden by the fuzzy ruff. It
  needs a longer arm, or a version mirrored by the UI with an arrow.
- **Glow colours:**
  - Strong emissives wash towards white under the tone mapper, so glowing
    parts were toned down and the bloom is left to the glow layer.
  - In the mock, the Moon Well crescent still blooms large; lower its glow
    alpha in code if it distracts.
- **Procedural pieces vs KayKit:** the procedural buildings are cleaner and
  more "toy-like" than the KayKit parts. They sit together fine, but the
  village now leans procedural. The 1.2 KayKit workshops are still rendered
  for the Harbour and the Isles.
- **Still from 1.2:**
  - `helper_*` (the Mage) was superseded by the townsfolk and deleted in 1.3,
    with `src/kaykit_adventurers/`.
  - The old `lamp_post`, `loomworks_hall` and `machine_*` are superseded by
    the 1.3 versions.

## 1.4 building looks (tiers)

`tool/render3d/tiers.js` builds five looks each for the Moon Well, the loom
workshop and the Dream Post (levels 1/10/25/50/100, per the 1.4 plan), plus
the between-tier props. Specs are in `specs13.js`; the sheet is
`sheet_tiers.jpg` (`python3 tool/render3d/make_tier_sheet.py`).

| Sprites (in `showpieces/`) | Layers | Notes |
|---|---|---|
| `moon_well_t1..t5` | glow | + `moon_well_tN_crank` (glow) |
| `loom_workshop_t1..t5` | glow, roof | neutral: roof, awnings, smoke, ribbons tint per dream; + `loom_workshop_tN_wheel` (glow) |
| `dream_post_t1..t5` | glow | |
| `prop_flag`, `prop_lamp`, `prop_flowerbox`, `prop_weathervane`, `prop_bunting`, `prop_bench`, `prop_scaffold` | glow | placed round a base; scaffold for the tier-up show |

Each tier is about 10% bigger around the same ground origin, so a sprite
swaps in place at the same world point. The `_crank`/`_wheel` layers face the
camera square-on so they can be rotated in 2D: draw them with their
`anchor` at the building's ground point (it lies outside the layer, so it
can be negative) and rotate about `pivot`, the hub pixel the manifest records.
