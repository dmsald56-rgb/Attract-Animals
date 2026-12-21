> [!warning] **Archived 2026-12-02** — superseded by [[Master Prompt V6]] (D-017). Kept for history; do not build from it. Current notes: [[Attract an Animal]].

# Asset List — Attract an Animal

> Provenance and status of every asset. Source pack: LihFolk Asset Pack at `%LIHFOLK_ASSETS%`. Use only shippable rows, **never `Dataset/`**, never invent asset IDs (`rbxassetid://REPLACE_ME` until the owner uploads). Hub: [[Attract an Animal]] · Style: [[Art Direction]]
> Status: `graybox` (primitives in code) → `candidate` → `chosen` → `imported` → `uploaded (owner)` with ID.

## Licence (LihFolk pack, `LICENSE.txt`)
Use and modify in this game, including commercially; upload to Roblox as **private** assets. Do not redistribute, sell, or publish to the Creator Store with Distribute enabled. `Dataset/` is study-only.

## First playable (M1–M2): all graybox from Roblox primitives, built in code
| Asset | Needed by | Plan | Status |
|---|---|---|---|
| Plots, banks, soil edges, trail, ranger kiosk, split-rail fences | M1.1 | `WorldBuilder` parts in palette colours | graybox (planned) |
| Berry bush (3 growth poses, coral berries) | M1.2 | Spheres/cylinders; berries as coral balls | graybox (planned) |
| Grass tuft | M1.2 | Wedge/cone cluster | graybox (planned) |
| Bramble Rabbit (folded leaf ear, coral tips, white tail) | M1.3 | Part model, CFrame-animated | graybox (planned) |
| Hollow (dark soil rim) | M1.3 | Cylinder disc + ring | graybox (planned) |
| Water pail, pond water, reed, lily | M2 | Parts | graybox (planned) |
| Pebble Frog (wedge head, dark back, pale chin) | M2 | Part model | graybox (planned) |
| Clue icons, journal stamps, silhouettes | M1.4–M2 | Frames + text first; image assets later | graybox (planned) |
| Field-guide notebook UI | M2 | Canvas `#FFF1D4` frames, leaf-shaped tabs from UICorner | graybox (planned) |

## LihFolk candidates for M3 dressing (exact rows; gate/status checked 2026-12-01)
| Asset | Catalogue row | Path (relative to pack) | Tris / size (studs) | Permitted use | Status |
|---|---|---|---|---|---|
| Split-rail fence 8-stud | Models `Fence_02` (gate A1-A18 pass, score 10.0) | `Models/Kits/Modular/Fence_02.glb` | 336 / 8.0×0.7×4.0 | Private upload, in-game | candidate |
| Split-rail fence 8-stud | Models `Fence_03` (pass, 10.0) | `Models/Kits/Modular/Fence_03.glb` | 140 / 8.0×0.7×3.7 | Private upload, in-game | candidate |
| Split-rail fence 4-stud (corners) | Models `Fence_10` (pass, 10.0) | `Models/Kits/Modular/Fence_10.glb` | 140 / 4.0×0.7×3.7 | Private upload, in-game | candidate |
| Split-rail fence 8-stud | Models `Fence_11` (pass, 10.0) | `Models/Kits/Modular/Fence_11.glb` | 336 / 8.0×0.7×4.0 | Private upload, in-game | candidate |
| Boulders (woodland edge) | Models `Boulder_01`, `Boulder_09` (pass, 8.7) | `Models/Kits/Nature/Boulder_0x.glb` | 308–348 / ~5–6 | Private upload, in-game | candidate |
| Rocks (banks, flat landing stone later) | Models `Rock_02`, `Rock_05`, `Rock_13` (pass, 8.7) | `Models/Kits/Nature/Rock_xx.glb` | 224–328 / ~3 | Private upload, in-game | candidate |
| Background conifers (far woodland only) | Models `PineTree_03`, `PineTree_08` (pass, 8.7) | `Models/Kits/Nature/PineTree_0x.glb` | 1,536 / ~5×5×8.5 | Private upload, in-game | candidate |
| Grass ground | Material `grass_meadow_001` (family pass, base Plastic) | `Materials/grass/grass_meadow_001` | — | Private upload, in-game | candidate |
| Lush grass variant | Material `grass_lush_000` (pass, Plastic) | `Materials/grass/grass_lush_000` | — | Private upload, in-game | candidate |
| Trail | Material `cobble_mossy_005` (pass, Cobblestone) | `Materials/cobble/cobble_mossy_005` | — | Private upload, in-game | candidate |
| Kiosk / signs | Material `planks_oak_000` (pass, Plastic) | `Materials/planks/planks_oak_000` | — | Private upload, in-game | candidate |
| Pond water | Material `water_caustics_lagoon_005` (pass, Glass) | `Materials/water_caustics/water_caustics_lagoon_005` | — | Private upload, in-game | candidate |
| Sky | Sky `clear_day_cumulus_003` (pass, no sun/moon shown) | `Skies/clear_day_cumulus_003` | — | Private upload, in-game | candidate |

**Fit notes:** LihFolk meshes have baked colours; check each against the palette before choosing. The pack's pines do not match the brief's leaf-mass trees, so use them only as distant woodland. Its R15 animations and combat VFX are not suitable.

## Stud skills: licensing (checked 2026-12-02)
| Source | Status | Use |
|---|---|---|
| `lihfolk-stud-voxel` scripts + `roblox_square_studs.png` | Owner-supplied LihFolk pack; no separate licence file inside | Use the workflow to make **original** models; examples (bosses, critters) are references, not shipped as-is |
| Models we build with it | Our own work | Private upload by the owner; record each here |
| `folk-stud-ui` kit code | Owner-supplied LihFolk skill | Adapt into `src/client/UI` |
| Kit image IDs (studs 3014551673, rays 101267161684975, shop/rebirth/gift/star/quest icons) | Public Roblox assets by other creators; licence not stated | **Ask the owner before shipping any of them**; prefer our own uploads |
| FOLK Icon Pack (not on this PC) | Only `Ranks` and `Keyboard Keys` are CC0 (RhosGFX); the rest has no licence | Do not ship other folders |

## Missing (not in the LihFolk pack)
| Need | First appears | Plan |
|---|---|---|
| Rabbit, frog, dragonfly and later species | M1 / M2 / M4 | Graybox now; original models later (Blender via `roblox-blender-modeling`, or owner-made) |
| Berry bush, grass tuft, reed, lily, flowering plant | M1–M4 | Graybox now; original models later |
| Leaf-mass broadleaf trees (3–5 masses) | M1.1 (graybox) | Primitive clusters; original models later |
| Hollow/pond/bank geometry | M1–M2 | Code-generated parts (authoritative feature → derived visual) |
| Ranger kiosk, plot sign, water pail | M1–M2 | Primitives; optional LihFolk planks material |
| Sounds: bush rustle, 2 soft thumps, low plop, pour | M2–M3 | Owner picks Roblox-licensed audio and supplies IDs (R4) |
| Field-guide art: sketches, stamps, leaf tabs, icons | M2 | UI primitives first; original image assets later (owner uploads) |

## Uploads needed (owner)
_None yet._ (Table: asset · local path · placeholder in code · uploaded ID.)
