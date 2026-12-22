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
| `sheet_props.jpg`, `sheet_helpers.jpg` | Cottages, nature, lamps, Harbour, Isles and Loomworks sprites; helper walk and idle frames |
| `layers_demo.jpg` | One workshop: colour, glow layer, roof mask, and runtime tints |

## 1. Survey: what is reachable and what fits

Only GitHub and package registries are reachable from here. kenney.nl,
quaternius.com, poly.pizza, polyhaven.com and itch.io are blocked, so only
creator-published GitHub mirrors could be used.

| Source (GitHub) | Licence (checked in repo) | Fit for a cosy night dream town |
|---|---|---|
| **KayKit Medieval Hexagon Pack** (Kay Lousberg) | CC0 | **Excellent.** Timber cottages, a watermill (a turning wheel, so a natural "loom"), a windmill, well, market, church, blacksmith, lumbermill, trees, rocks, clouds, fences and flags. Soft gradient atlas; four team-colour variants show that the roof is one palette cell, so the game can retint it. |
| **KayKit Halloween Bits** | CC0 | Good, used sparingly: lanterns, lamp posts, path stones. Avoid the skulls and graves. |
| **KayKit Character Pack: Adventurers** | CC0, **rigged** with 70+ clips | Good. The Mage's floppy hat reads as a nightcap, so it makes a sleepy helper. It has Walking_A, Idle, Cheer, Sit and Lie animations. |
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
| Helper (rigged) | `helper_walk_0..7` (Walking_A, 8 frames), `helper_idle_0..1` | 192×170 |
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
6. **Motion.** Helpers cycle `helper_walk_0..7` at 10–12 fps along paths and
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
