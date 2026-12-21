# Art Direction — Attract an Animal (V6 stud voxel)

> Approved 2026-12-02 (D-015 resolved). Replaces the soft warm-paper direction ([[Art Direction (M1 brief)]], archived). Brief: [[Attract_an_Animal_Master_Prompt_V7#5. Pixel art you can recognize during gameplay]] · Assets: [[Asset Registry]] · Hub: [[Attract an Animal]]

## Target
A chunky, bright Roblox toy world: visible square studs, square shadows, intentionally stepped silhouettes, flat colour blocks, crisp pixel textures. Inspiration (never copied): Grow a Garden for crop/plot readability, Snipe for Animals for reading wildlife down a long lane, Throw Food For Animals for the reveal, Viva Piñata for living habitats. Faces, branding, UI layouts, silhouettes and animations are original.

**Reference screenshots:** the owner's own reference images are not in the project yet. Add them to `docs/References/` (planned) and link them here; until then judge against the brief and the approved previews below.

## Look benchmarks (inspected 2026-12-02)
- Animals: `lihfolk-stud-voxel` box-rig critters — `examples/previews/Bunny_sheet.png` (chunky boxes, square eyes with 2 white shines, blush, black silhouette outline, square stud texture). This is the quality bar.
- Props: `examples/previews/Props_sheet.png` (oak, pine, bush, mossy rocks, well, cart, lamp, picket fence).
- Terrain: `examples/previews/Terrain_sheet.png` (stepped cliffs, waterfall).
- **Not the look:** the LihFolk Asset Pack kits (faceted low-poly, smooth shading) and the vault's section-45 chibi chicken (smooth, glossy). Use them only for construction methods.

## In the game now (art pass 1, D-027)
- Studs: Roblox built-in **Studs** top surfaces on Plastic parts (world, crops, graybox animals) and on every box of the voxel models — no textures or ids needed.
- Checkerboard grass on plots (8 studs), plaza tiles, bands 1–2 (10 studs); stepped voxel oaks/pines with mossy bases.
- Voxel **rabbit** and **chick** from the stud-voxel pack (sheets in `assets/export/animals/`); other species are graybox until their models are approved.

## Rules for every model
| Rule | Detail |
|---|---|
| Geometry | Few big stepped boxes on a 0.25–0.5 stud grid; merge hidden faces; no smooth/rounded meshes, no realistic fur |
| Studs | Default Roblox **square** stud as a texture (`assets/roblox_square_studs.png`), one continuous world-aligned grid; never modelled or round studs; studs on broad readable surfaces only |
| Colour | Bright, saturated; one hue in 4 tones with fixed jobs (light top, main ~70 %, side, dark underside); small saturated accents; ≤ 16 colours per model |
| Faces | Square features: dark block eye + iris + 2 white shines, sitting 0.01–0.03 proud; blush blocks; oversized signature traits |
| Outline | One black silhouette outline (`Highlight` in Roblox, post-outline in previews); never per-part strokes |
| Shading | Flat, sharp edges; textures `ResampleMode = Pixelated` so edges stay crisp |
| Budget | ≤ 20k tris per mesh piece (skill splits by bone); small animals far below; check mobile budget per band |
| Rig | Box rig (bones + clips → `<Name>Data.luau` / `<Name>Clips.luau`) for all animals; Idle, Walk, Eat (bite), one emote; ears/tails get their own bones |

## Rarity and mutation read
Higher grades and later biomes get **more** voxel detail (layered ledges, crests, horns, glowing cores), stronger silhouettes and richer palettes — same blocky rules.
| Trait | Visual (predictable regions) |
|---|---|
| Shiny | Light outline + star glint |
| Silver | Silver edging on ears/horns/paws |
| Gold | Gold marking layer |
| Diamond | Voxel crystal facets |
| Cosmic Finish | Star field on shaded areas |
| Size | Uniform scale from the size table; preview camera fits the pen |

## Palette (starting material sheet, from V6)
| Role | Hex |
|---|---|
| Grass | #79D92B / #94E83B (checkerboard) |
| Dirt | #8C5839 (stepped) |
| Leaves | #42AD28 |
| Wood | #C58C48 |
| Sky | #39B8F4 |
| Gold (dice, rewards) | #FFC83D |
Each biome band adds its own ground palette and silhouette (defined per band when built).

## Species briefs (first wave)
| Animal | Build | Test shot |
|---|---|---|
| Chick | Squat yellow body, separate cube head, stepped orange wedge beak, square feet; quick head tilt + two-step peck | Beak readable on Meadow grass behind the lure, on a phone |
| Rabbit | Low body, big back paws, two tall rectangular ears, one asymmetric ear marking; compress-hop-land; ears swivel to food | Rabbit vs chick identifiable by silhouette alone |
| Cow | Long pale body, broad muzzle, irregular square patch clusters, short legs; weight shift + chew | Markings visible in a full habitat beside an avatar |
| Bear / elephant / mammoth | Block ears + pale muzzle / flat ears + segmented trunk / high shoulder, fur ledges, stepped tusks | Side-view silhouette sheets before polish |

## Plants, tools, world
- Crops: one big readable fruit or leaf; held bait = planted crop = lure (carrot cube with three stepped leaves).
- Rods: squared reel, visible tip, tier-specific profile; dice are gold and ivory, gold has a rim/stamped emblem so they differ in greyscale.
- World: checkerboard grass, stepped brown dirt, oversized block foliage, low wooden fences, striped stall awnings, clear rectangular silhouettes. At spawn the lane reads before shop signs; at the gate the resident reads before the fence.
- Effects: restrained ripples, crunch particles, highlights; pooled.

## UI
Folk Stud UI: white studded sheets, thick black outlines, burning vivid colours, chunky lipped buttons, heavy readable type (`UIStroke` 3.7 Bevel), consistent rarity colours, simulator layouts, animated buttons. PC, phone, tablet and controller. Layout per [[Attract_an_Animal_Master_Prompt_V7#9. UI, content and runtime contract]].

## Acceptance shots (before mass production)
1. Six plots seen across the plaza. 2. Carrot hovering over the rabbit. 3. Chick, rabbit and cow together in one habitat. Compare silhouette, subject size, stud density and UI coverage; record one correction per failed shot. Pending until Studio captures exist.
