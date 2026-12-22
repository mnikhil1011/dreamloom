# 3D source assets: licences

Every third-party file in `assets/3d/src/` is listed here. All of it is
**CC0 1.0 Universal** (public domain dedication): commercial use is allowed
and no attribution is required. Each licence was checked in the source
repository itself (its `LICENSE.txt` and `README.md`), not from memory. A copy
of each pack's `LICENSE.txt` sits next to its files.

The rendered sprites in `assets/3d/sprites/` and `assets/3d/webp/` are made
from these models plus original procedural geometry
(`tool/render3d/procedural.js`: boats, lighthouse, dock, floating rock,
banners, kites, conveyor belts, dream machines, chimney stacks, "?" sign,
meadow ground, water) and, for 1.3, everything in `tool/render3d/kit.js`,
`buildings.js`, `creatures.js` and `story.js`: the Moon Well, loom workshops,
Dream Post, Moon Gate, all district buildings and props, the townsfolk and
keepers, Luma, the nine companions, mist creatures, map moments, district
grounds, the intro story frames, and the mist overlay (`make_mist.py`). The
procedural geometry and textures are original work for Dreamloom, written in
this repository, so they have no third-party licence. No new third-party files
were added for 1.3. (The 1.3 townsfolk replace the KayKit Mage look; the Mage
file stays only because the 1.2 `helper_*` sprites still use it, and can be
deleted together with them.)

| Pack (folder) | Author | Licence | Source (creator-published GitHub mirror) | Licence text | Files used |
|---|---|---|---|---|---|
| KayKit Medieval Hexagon Pack 1.0 (`src/kaykit_medieval/`) | Kay Lousberg (kaylousberg.com) | CC0 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0 (commit 84fa4e91af6a88989be7c99e0891cede11f2ca38) | [LICENSE.txt in repo](https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0/blob/main/LICENSE.txt), https://creativecommons.org/publicdomain/zero/1.0/ | barrel, building_blacksmith_blue, building_home_A_blue, building_home_B_blue, building_lumbermill_blue, building_watermill_blue, building_well_blue, building_windmill_blue, cloud_big, crate_A_big, crate_B_small, fence_wood_straight, fence_wood_straight_gate, flag_blue, hex_grass, rock_single_A/C/D, sack, tree_single_A/B, trees_B_medium, wheelbarrow (.gltf + .bin) and the shared texture hexagons_medieval.png |
| KayKit Halloween Bits 1.0 (`src/kaykit_halloween/`) | Kay Lousberg | CC0 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Halloween-Bits-1.0 (commit 6dc69bf6b2fa766a985754f35ec6a0324090e6c6) | [LICENSE.txt in repo](https://github.com/KayKit-Game-Assets/KayKit-Halloween-Bits-1.0/blob/main/LICENSE.txt), https://creativecommons.org/publicdomain/zero/1.0/ | lantern_standing, post_lantern, path_A, path_C (.gltf + .bin), halloweenbits_texture.png |
| KayKit Character Pack: Adventurers 1.0 (`src/kaykit_adventurers/`) | Kay Lousberg | CC0 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 (commit 672074b73ba276876a19e8816ecdc5241817ab47) | [LICENSE.txt in repo](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/blob/main/LICENSE.txt), https://creativecommons.org/publicdomain/zero/1.0/ | Mage.glb (rigged, with Walking_A and Idle clips) |

What the licence files say (quoted from each repo's `LICENSE.txt`):

> License: (Creative Commons Zero, CC0)
> http://creativecommons.org/publicdomain/zero/1.0/
> This content is free to use in personal, educational and commercial projects.
> Support me by crediting Kay Lousberg, www.kaylousberg.com (this is not mandatory)

Each README also says: "Free for personal and commercial use, no attribution
required. (CC0 Licensed)".

**Provenance.** The `KayKit-Game-Assets` GitHub organisation is the creator's
own distribution channel. The READMEs are written in the first person and link
to Kay Lousberg's itch.io pages and Patreon. kaylousberg.itch.io itself is
blocked from this environment, so the GitHub repositories are the source.

**Credit (optional).** Credit isn't required. A line in CREDITS.md such as
"3D models: KayKit by Kay Lousberg (CC0)" would be a kind gesture.

**Checked and not used:**
- `KenneyNL/Starter-Kit-City-Builder`. Its models are CC0, but the repository
  as a whole is MIT, and the style is a modern city.
- `KayKit-City-Builder-Bits-1.0`. CC0, but a modern city with cars and
  traffic lights.
- `KayKit-Dungeon-Remastered`, `KayKit-Restaurant-Bits` and
  `KayKit-Furniture-Bits`. CC0, but they don't suit the town.
- Kenney, Quaternius, Poly Pizza, Poly Haven and itch.io directly. Blocked
  from this environment, so not used.
