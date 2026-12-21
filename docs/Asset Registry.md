# Asset Registry — Attract an Animal

> Central list of every asset source, its licence, and its status in the game. Replaces [[AssetList (M1 brief)]]. Workflow rule: [[Decisions#D-018 — Vault-first asset workflow (2026-12-02, owner requirement)]]. Hub: [[Attract an Animal]] · Look: [[Art Direction]]
> **Audit 2026-12-02:** files and previews below were opened and inspected, not just their notes. Nothing here has been imported into Studio or uploaded yet.

## Sources and licences
| Short name | Path | Licence (read 2026-12-02) |
|---|---|---|
| **VOX** — Stud Voxel skill | `~/.claude/skills/lihfolk-stud-voxel` (copy from `Downloads/LihFolk-Stud-Voxel-Pack-Full`) | Owner-supplied LihFolk skill; no licence file inside. Covered by the LihFolk vault licence for skills: use in our games OK, no redistribution. Treat example **models** as references; ship our own builds made with the workflow |
| **VAULT** — owner's LihFolk vault | `%USERPROFILE%\OneDrive\Documents\LihFolk Vault V2\LIH.FOLK.VAULT.V2.FULL\LihFolk Vault V2` (`000 Home.md`) | `LICENSE.md`: notes, renders, section 45 + rig `.blend/.fbx`, skills code usable in our game (incl. commercial); no redistribution or re-selling |
| **PACK** — LihFolk Asset Pack | `$LIHFOLK_ASSETS` | `LICENSE.txt`: use + modify in our games, upload as **private** assets; no redistribution. `Dataset/` never |
| **UI** — Folk Stud UI skill | `~/.claude/skills/folk-stud-ui` | Owner-supplied; code adaptable into our game |
| **RBX** — public Roblox images used by the UI kit | ids in `folk-stud-ui/references/asset-ids.md` | Third-party, licence unknown → **owner approval per id before release**; prefer our own uploads |
| FOLK Icon Pack | not installed — ignored (owner, 2026-12-02) | — |

Status keys: **Reuse** ready to reuse · **Minor** minor modification · **Major** major modification · **Ref** reference only · **New** requires original creation.
Implementation: ☐ not started · ◐ in progress · ✅ in game and verified.

## Animals (180 species)
| Asset | Category | Source path | Preview | Licence | Use | Status | Modifications | Blender source | Roblox export | Impl |
|---|---|---|---|---|---|---|---|---|---|---|
| Rabbit | Animal · Meadow | VOX `examples/bunny.py` | `assets/export/animals/rabbit/sheet.png` (inspected 2026-12-02) | VOX | Meadow Rabbit | **Minor** — done: dark left-ear tip (asymmetric marking) | `assets/source/animals/meadow/rabbit.py` + `Rabbit.blend` | `assets/export/animals/rabbit/` → `src/shared/Voxel/Models/Rabbit{Data,Clips}.luau` (Parts, no upload) | ◐ in game, Studio check pending |
| Duck | Animal · Meadow | VOX `examples/duck.py` | `assets/export/animals/duck/sheet.png` (inspected 2026-12-02) | VOX | Meadow Duck | **Minor** — done: white palette, orange bill (paddle clip later) | `assets/source/animals/meadow/duck.py` + `Duck.blend` | `src/shared/Voxel/Models/Duck{Data,Clips}.luau` | ◐ in game, Studio check pending |
| Pig | Animal · Meadow | Built live in Blender (MCP, `tools/live_stud.py`) from [[Animal Blueprint]]; base = project Cow rig; vault/pack searched 2026-12-02: no pig model, animation or V7 brief | `assets/export/animals/pig/showcase/showcase.png` (inspected 2026-12-02) | VOX (own build) | Meadow Pig: pink barrel, light square snout, floppy forward ears, corkscrew tail, split hooves, mud splash; clips Idle/Walk/Root/Happy | **Original** (two live fidelity passes) | `assets/source/animals/meadow/pig.py` + `Pig.blend` | `assets/export/animals/pig/` → `src/shared/Voxel/Models/Pig{Data,Clips}.luau` | ◐ in game, Studio check pending |
| Cow | Animal · Meadow | Built from [[Animal Blueprint]]; base = project Fox (VOX `arctic_fox.py`); vault/pack searched 2026-12-02: no cow model or animation | `assets/export/animals/cow/sheet.png` + `showcase/showcase.png` (inspected 2026-12-02) | VOX (own build) | Meadow Cow: white body, 5 black patch clusters, pink muzzle, sideways ears (right black), cream horn nubs, red collar + gold bell, split hooves, tufted tail; clips Idle/Walk/Graze/Moo | **Original** (one fidelity pass: smaller head patch) | `assets/source/animals/meadow/cow.py` + `Cow.blend` | `assets/export/animals/cow/` → `src/shared/Voxel/Models/Cow{Data,Clips}.luau` | ◐ in game, Studio check pending |
| Chick | Animal · Meadow | VOX `duck.py` (biped bird) | `assets/export/animals/chick/sheet.png` (inspected 2026-12-02) | VOX | Meadow Chick | **Major** — step 1 done: short stepped wedge beak; still duck-shaped body (squatter body + peck clip later) | `assets/source/animals/meadow/chick.py` + `Chick.blend` | `assets/export/animals/chick/` → `src/shared/Voxel/Models/Chick{Data,Clips}.luau` | ◐ in game, Studio check pending |
| Owl / Snowy Owl | Animal · Woodland, Tundra | VOX `examples/owl.py` | `assets/export/animals/owl/sheet.png` | VOX | Owl (done, example palette); Snowy Owl later | **Minor** | `assets/source/animals/woodland/owl.py` + `Owl.blend` | `src/shared/Voxel/Models/Owl{Data,Clips}.luau` | ◐ Owl in game |
| Arctic Fox / Fox | Animal · Tundra, Woodland | VOX `examples/arctic_fox.py` | `assets/export/animals/fox/sheet.png` (inspected) | VOX | Fox done (orange, cream underside, white tail tip, dark paws); Arctic Fox + variants later | **Minor** | `assets/source/animals/woodland/fox.py` + `Fox.blend` | `src/shared/Voxel/Models/Fox{Data,Clips}.luau` | ◐ Fox in game |
| Red panda | Animal · base | VOX `examples/red_panda.py` | `assets/export/animals/raccoon/sheet.png` (inspected) | VOX | Raccoon done (grey, dark mask marks, ringed tail); Badger, Skunk later | **Major** → palette pass for Raccoon | `assets/source/animals/woodland/raccoon.py` + `Raccoon.blend` | `src/shared/Voxel/Models/Raccoon{Data,Clips}.luau` | ◐ Raccoon in game |
| Penguin | Animal · Tundra | VOX `examples/penguin.py` | `Penguin_sheet.png` | VOX | Penguin | **Minor** | Palette | planned | planned | ☐ |
| Axolotl | Animal · base | VOX `examples/axolotl.py` | `Axolotl_sheet.png` | VOX | Base for Newt, Salamander, Gecko | **Major** | Remove gills, new tails | planned | planned | ☐ |
| Big quadrupeds (Rhino, Mammoth, …) | Animal · Savanna/Prehistoric | VOX `examples/brick/war_rhino_brick.py`, `frost_mammoth_brick.py` | `examples/previews/WarRhino_sheet.png`, `FrostMammoth_sheet.png` | VOX | Construction method only (bosses are menacing, not our cute style) | **Ref** | Use box rig instead; take tusk/hide-fold methods | — | — | ☐ |
| Dragons, griffin, kraken | Animal · late biomes | VOX `examples/brick/ember_dragon_brick.py`, `storm_griffin_brick.py`, `kraken_brick.py` | previews `*_sheet.png` | VOX | Wing/tentacle construction for Lava/Grove/Geode/Aether/Nova/Celestial Dragon, Reef Dragon | **Ref** | Cute proportions, box rig | — | — | ☐ |
| Quadruped rig | Rig | VAULT `18 Rigs and Skeletons/Quadruped_Wolf/{.blend,.fbx,.glb}` | `19 Concept Sheets/Rig Sheets/Quadruped_Wolf - Rig Sheet.png` | VAULT | Bone naming/pivots for quadrupeds | **Ref** | VOX box rig is primary | — | — | ☐ |
| Bird rig | Rig | VAULT `18 Rigs and Skeletons/Bird_Winged/*` | `Bird_Winged - Rig Sheet.png` | VAULT | Wing bones for birds/moths | **Ref** | | — | — | ☐ |
| Serpent / spider rigs | Rig | VAULT `Serpent_Chain`, `Spider_8Leg` | rig sheets | VAULT | Vine Serpent; crab/lobster legs | **Ref** | | — | — | ☐ |
| Remaining species | Animal | none | — | — | All other species | **New** | VOX box rig from the closest example | planned | planned | ☐ |
| Voxel egg | Reveal prop | none | — | — | Catch reveal, square crack seam | **New** | VOX brick | planned | planned | ☐ |

## Plants, bait, rods, stations
| Asset | Source | Preview | Status | Notes | Impl |
|---|---|---|---|---|---|
| Carrot crop + held carrot + lure | none | — | **New** | Big orange cube + 3 stepped leaves; same model family for crop, held bait and lure | ☐ |
| Other 14 bait plants | VOX `props_brick.py` `bush()` (berries) as method | `Props_sheet.png` | **New** | One readable fruit/leaf each | ☐ |
| Rods (16) | VOX `props_brick.py` weapon/`traced()` methods | `Ranged_sheet.png`, `Blades_sheet.png` | **New** | Squared reel, visible tip, tier profile | ☐ |
| Dice (white, gold) | none | — | **New** | Ivory + gold with rim/emblem (greyscale-distinct); UI icon + 3D | ☐ |
| Training stations (12) | VOX `props_brick.py` `gym()` | `examples/previews/Gym_sheet.png` | **Major** | Practice target + circle; tier materials | ☐ |

## World
| Asset | Source | Preview | Status | Notes | Impl |
|---|---|---|---|---|---|
| Oak, Pine, Bush, Rocks | VOX `examples/brick/props_brick.py` (`out_*/<Name>_rig.glb` exist) | `Props_sheet.png`; Oak re-rendered 2026-12-02 ✅ | **Minor** | Method reused: code-built stepped voxel oaks/pines in `WorldBuilder` (no mesh upload); GLB versions need owner upload later | ◐ code version in game |
| Picket fence | VOX `props_brick.py` Fence (`out_Fence/Fence_rig.glb`) | `Props_sheet.png` | **Minor** | Low habitat fence modules, wood #C58C48 | ☐ |
| Well, Cart, Lamp | VOX `props_brick.py` | `Props_sheet.png` | **Minor** | Plaza dressing; cart → sell stall | ☐ |
| Shop / stall | VOX `examples/brick/shop_brick.py` | `Shop_sheet.png` | **Major** | Striped awnings, rod/plant shops | ☐ |
| Cliffs, waterfall | VOX `examples/brick/terrain_brick.py` | `Terrain_sheet.png` | **Minor** | Lane framing; per-band palettes | ☐ |
| Watchtower, castle gate, walls | VOX `tower_brick.py`, `gate_brick.py` | `Watchtower_sheet.png`, `CastleGate_sheet.png` | **Ref** | Possible band markers | ☐ |
| PACK Nature/Props/Modular kits (815 models) | PACK `Models/Kits/` | `_sheets/*.jpg` (Nature inspected) | **Ref** | Faceted low-poly, smooth shading — wrong style for V6 | — |
| PACK Skies (48) | PACK `Skies/` (`clear_day` azure/cobalt/cumulus/teal, `golden_hour`, `night_stars`, `underwater`) | `Skies/_sheets/` | **Reuse** | Skybox per band (clear_day for Meadow) — style-neutral | ☐ |
| PACK Materials (204) | PACK `Materials/` (`water_caustics`, `planks`, `tiles`…) | `Materials/_sheets/` | **Ref** | Mostly realistic; maybe water caustics for Wetlands/Ocean | ☐ |
| PACK Animations (9, R15 Idle/Walk/Run/Jump/Sprint) | PACK `Animations/` | `<Clip>_sheet.png` | **Ref** | Avatar only; animals use VOX clips | — |
| PACK VFX (3 combat presets) | PACK `VFX/` | previews | **Ref** | Not needed | — |

## UI
| Asset | Source | Status | Notes | Impl |
|---|---|---|---|---|
| Folk Stud UI kit (HUD rail, shop, quests, backpack, index, settings) | UI `scripts/FolkStudUI.lua`, `references/style-spec.md`, `references/images/*` | **Major** — ◐ rules adapted in `src/client/UI/Style.luau` (A5: reveal, bag, HUD); no stud texture yet | Adapt into `src/client/UI` modules: HUD, rod shop, bait shop, bag/habitat cards, index, training, settings, reveal. Drop rebirth/gifts/paid crates | ☐ |
| LihFolk house UI kit | VAULT `skills/lihfolk-ui/src/*` + `21 LihFolk UI Design System` | **Ref** | Controller focus/navigation patterns (vault *Gamepad and Console UX*) | — |
| Square stud texture (UI) | RBX image 3014551673 (public) | **Reuse** — owner-approved 2026-12-02 (D-028) | `Config/UIAssets.STUDS`; tiled on sheets, buttons, HUD rail squares | ◐ in game, Studio check pending |
| Light rays, shop/rebirth/gift icons | RBX ids in `asset-ids.md` | **New** | Draw original icons; ask before using any public id | ☐ |
| Rarity / grade / mutation badges, dice icons | none | **New** | Original | ☐ |

## UIverse HUD kit (owner-provided, 2026-12-02, D-035)
| Asset | Source | Licence | Use | Status |
|---|---|---|---|---|
| UIverse Ready to Use HUD Kit Free.rbxm | owner's Downloads (shared on Discord by UIverse) | README: free to use in games incl. paid; credit “UI by UIverse, icons by @gvesster”; do not resell the pack; do not extract the icons to make/sell an icon pack | Visual templates only: square / wide / small buttons, cash counter, toast, window shell → `src/shared/UI/UIverseKit.rbxm` (92 instances, **0 scripts**; all scripts, remotes, sounds, DataStores, Robux shop, spin wheel removed) | ◐ in game, Studio check pending |
| Kit images (public ids referenced by the templates, e.g. 6927295847 button face, 112234904981076 body studs, 107162305967952 shine, icon sheet 80802791043649) | kit creator's public uploads | under the kit licence above; owner chose to use the kit (2026-12-02) | buttons, windows, icons | ◐ |
Audit (2026-12-02): kit inspected with Lune's Roblox reader (no code run). Scripts used DataStores, MarketplaceService (ProcessReceipt, Robux products/passes), HttpService for JSON only; no remote `require(id)`, `loadstring`, `getfenv` or obfuscation found. None of its scripts are shipped.

## Systems and code references
| Reference | Path | Use |
|---|---|---|
| Server modules (Currency, Inventory, Shop, Receipts, PlayerData, Leaderboard…) | VAULT `skills/lihfolk-systems/src/Server/*.luau` | **Ref**: compare before writing Shop/Inventory/Receipts; our DataService/NetService stay |
| Tutorial modules | VAULT `skills/lihfolk-tutorial/src` | **Ref** for guide arrows/stuck hints (we already have the clue card) |
| Procedural Blender scripts | VAULT `45 Procedural Blender Assets/scripts` | **Ref** |
| Vault notes | *Voxel Characters - Proportions Joints and Rigging*, *MagicaVoxel Goxel and Blockbench Workflows Compared*, *Gamepad and Console UX*, *Virtualized Lists and Large Inventories* | Method references |

## Items (plants + rods), owner prompt 2026-12-02
Built live in Blender with `tools/item_models.py` (original models; the owner's sheets are design targets). Source: `assets/source/items/Attract_an_Animal_Models.blend` (scene `AAA_Items`). Manifest: `assets/export/items/manifest.json` (sizes, tris, rod grip/tip points). Palette: `assets/export/items/items_palette.png` (32 × 32 swatches, embedded in each FBX).
- **All 31 built and exported** (2026-12-02): `plants/Plant_01_Carrot.fbx` … `Plant_15_World_Tree.fbx`, `rods/Rod_01_Twig_Caster.fbx` … `Rod_16_Infinity_Rod.fbx`, icons `icons/<same name>.png` (512 px, transparent). Every FBX passed the Blender re-import check. Tris: plants 202–1160, rods 738–3512 (Infinity).
- **Late-game detail (D-049):** rods 9–16 and plants 11–15 carry unique features and aura geometry in their `<Item>_Neon` mesh (set Material = Neon in Studio).
- **Status:** awaiting owner review in Studio; meshes and icons need **private uploads by the owner** (`rbxassetid://REPLACE_ME` until then). Until then the game uses part-built stand-ins (held rod: `Shared/HeldRodModel` + `Config/RodLooks`; crops: `Shared/CropModels`).
- **Aura particles** use Roblox's built-in engine textures `rbxasset://textures/particles/sparkles_main.dds`, `fire_main.dds`, `smoke_main.dds` (shipped with every client; no upload, no asset id).
- **Lucky Snipe** developer product: to be created by the owner (Creator Dashboard), id into `Config/Products.LUCKY_SNIPE.productId`; clover shown as the 🍀 emoji for now.

## Audio
Owner request 2026-12-02: background music / ambience from six YouTube links. YouTube rips are never used (no licence to the upload; Roblox requires rights to every uploaded sound).

| Track | Source | Licence | Status |
|---|---|---|---|
| Bassa Island Game Loop | Kevin MacLeod, incompetech.com | CC BY 4.0 (credit required) | **Usable**: owner downloads from incompetech.com, uploads privately → id here |
| Pixelland | Kevin MacLeod, incompetech.com | CC BY 4.0 | **Usable** (same steps) |
| Call to Adventure | Kevin MacLeod, incompetech.com | CC BY 4.0 | **Usable** (same steps) |
| Grow a Garden Main Theme | another Roblox game's soundtrack | copyrighted | **Rejected**: not ours to use |
| Grow a Garden Classic Easter Theme | another Roblox game's soundtrack | copyrighted | **Rejected** |
| Yoshi's Island "Athletic" | Nintendo | copyrighted | **Rejected** |

**Owner-provided Roblox audio ids (2026-12-02, in `Config/Music`):** names and creators read from Roblox's public asset details; not test-played yet.

| Id | Track | Roblox creator | Status |
|---|---|---|---|
| 460937772 | Kevin MacLeod - Pixelland | iiau (third-party upload) | In playlist; CC BY credit; may not play if the upload isn't public |
| 1846088038 | Morning Mood | APMOfficial | In playlist (Roblox licensed library) |
| 9045766074 | The Four Seasons - Spring | APMOfficial | In playlist |
| 1836009208 | Classic Easter | APMOfficial | In playlist |
| 1842150151 | Turkish March | APMOfficial | In playlist |
| 9045766377 | Gymnopedie No. 1 | APMOfficial | In playlist |
| 1838457617 | Clair De Lune | APMOfficial | In playlist |
| 112791021679473 | Candyland | DistrokidOfficial | In playlist |
| 99445078556609 | Hope | DistrokidOfficial | In playlist |
| 79451196298919 | Infectious | DistrokidOfficial | In playlist |
| 111531789034719 | Life | DistrokidOfficial | In playlist |
| 7024220835 | Nitro Fun - Easter Egg | Monstercat | In playlist |
| 7024233823 | Nitro Fun feat. Danyka Nadeau - Safe & Sound | Monstercat | In playlist |
| 160714423 | (Removed for copyright) | Azotemia | **Rejected**: removed by Roblox |

Wired 2026-12-02 (D-054): `src/shared/Config/Music.luau` holds the three tracks (`REPLACE_ME` until upload; the player skips them), played by `src/client/Audio/MusicController.luau`. Engine texture `rbxasset://textures/particles/sparkles_main.dds` is also used for the THROW! PERFECT burst (built-in, no upload).

Credit line (in-game credits / description): “Music by Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0.” Ids stay `rbxassetid://REPLACE_ME` until uploaded. Alternatives: Roblox's licensed Creator Store music library.

## Folders (created 2026-12-02)
`assets/source/<category>/<name>.py` (+ `.blend` when edited via Blender MCP) · `assets/export/<category>/<name>/` (`.glb`, `_rig.json`, `Data/Clips.luau`, preview sheet). Exports are committed; large renders are not. Uploaded ids recorded here (never invented; `rbxassetid://REPLACE_ME` until the owner uploads).
