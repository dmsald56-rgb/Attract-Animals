# Roadmap — Attract an Animal! (V7)

> **Status:** V6 plan **approved 2026-12-02**. **A1 · Pure core built** (Lune-verified). **A2 · Six-plot world**, **A3 · Carrot + bait**, **A4 · Wildlife + cast** **A5 · Reveal + place + income** and **A6 · First-session guide built** — **Milestone A complete in code**, awaiting the owner's Studio sign-off; **Milestone B · First upgrade** split below; **B1 · Rod shop**, **B2 · Plant shop + bait switch** and **B3 · Training station built** (Studio checks pending); **B4 · Cow, lane, pen space built** (Woodland focus deferred); **B5 · Visitors + mobile HUD built** — **Milestone B complete in code** (Studio checks pending); **C1 DataStore adapter built** (owner: publish + enable Studio API access); polish P2–P6 built; **C2 durable catches + reconnect card built** (save v9) with the video extras (Pen full bar, speed trail, Index area rewards); **C3 selling + favourites + Sell Stall built** (no save change); **C4 Index built** (area tabs, variant record, odds, clues, NEW; save v10); next **C5** Settings or P1 (icon uploads). Old plan: [[Roadmap (M1 brief)]] (archived; M1 built, M1.1–M1.3 owner-tested).
> Brief: [[Attract_an_Animal_Master_Prompt_V7]] · Design: [[GameDesign]] · First milestone: [[First Playable]] · Assets: [[Asset Registry]] · Decisions: [[Decisions]]


## V7 implementation plan — proposed 2026-12-02, awaiting owner approval
Brief: [[Attract_an_Animal_Master_Prompt_V7]] · Research: [[Reference Research]] · Assets: [[Asset Registry]]

### Where we are
- Built in code (Lune 174/174, compile + `rojo build` clean, **not yet Studio-verified**): A1–A6 first playable, B1 rod shop, B2 plant shop + bait switch, art pass (stud world, Folk Stud HUD, 3D/in-world egg hatch, top-down cast camera).
- Voxel pets: **6 / 180** (Rabbit, Chick, Duck, Fox, Owl, Raccoon). Others are graybox blocks.
- Data: Studio memory adapter only (no live saves yet).

### Remaining milestones (one sub-milestone per session; each ends with owner Studio checks)
| Milestone | Steps |
|---|---|
| **B · First upgrade** | B3 training station (circle, Train/Leave, ~1 tick/s, floating “+N Range”, 12 tiers) · B4 voxel cow + large-quadruped base rig, Woodland focus from the platform, pen capacity +2 to 20 · B5 visiting other habitats, mobile HUD pass |
| **C · Reliable ownership** | C1 DataStore adapter + private test place (owner publishes) · C2 durable catch acknowledgement + reconnect reconciliation · C3 Sell Stall (confirm valuable sales, favourites) + Place Best · C4 Index (15 biome tabs, silhouettes, clues, discovered variants, odds) · C5 Settings (sound, reduced motion, particles, labels, skip reveals) |
| **D · Population and art** | D1 base-rig library from the Stud Voxel Pack (small quad, large quad, bird, aquatic, reptile/long, insect/moth, winged, serpent) · D2 remaining 9 Meadow pets · D3 remaining 9 Woodland pets · D4 six-player test + phone profiling → choose the model strategy (Parts vs owner-uploaded meshes, LOD proxies) |
| **E · Full catalogue** | E1–E13: one biome band per batch — 12 voxel species (rarity detail ladder), its bait plant model, rods/stations that unlock there, band terrain + props, band sky/atmosphere, economy check through that gate |
| **F · Presentation and fidelity** | F1 GUI (unlock popups, dice luck counter, “1 in N” odds on the egg, floating gains, Index polish) · F2 VFX + audio (licensed/original), including **ambience (planned, owner 2026-12-02):** a looping bed per biome (meadow birds/wind, woodland leaves…), a hub bed, soft music and UI/catch stingers so the game never sounds dry; needs licensed or owner-made audio uploaded privately (no invented ids) · F3 lighting, sky, terrain, buildings per band · F4 animation polish · comparison captures each pass until V7 §5B conditions pass |
| **G · Launch readiness** | G1 security / anti-exploit review · G2 device performance audit (30 FPS phone, 60 desktop) · G3 monetization decision (optional; no paid rolls) · G4 analytics funnels · G5 publishing checklist + owner sign-off |

### Asset production totals
180 voxel animals (6 done) · 16 rods · 15 bait plants (crop + held + lure) · 12 training stations · 5 hub buildings · 15 band dressings + skies · egg, dice, icons. Pipeline per asset: vault search → closest Stud Voxel base → headless Blender build (Blender MCP for fixes) → preview sheet to the owner → export → registry row. Batches ≤ 12 species.

### Performance strategy (decided at D4 with measurements)
A voxel Part model is 60–90 parts. Six full pens (6 × 20) plus wild animals could reach ~10k+ parts — too many for phones. Options: bounded wild counts per active band + distance LOD to a low-part proxy, and/or exporting the voxel models as meshes (the pack writes GLBs) for the owner to upload privately (a few MeshParts per animal).

### Owner dependencies
Studio playtests and sign-offs (Milestone A still pending) · a private test place for DataStore (C1) · private uploads of meshes/audio · reference screenshots in `docs/References/` · monetization choices (G3).

### Risks
Scale of art (180 species) → batches + shared rigs · no in-Studio automation here (Studio MCP not configured) → owner checks every step · reference-copying risk → V7 §1A policy · phone performance → D4 decision before E.

## Owner video references — feature plan (proposed 2026-12-02, awaiting approval)
The owner's gameplay videos (frame sheets reviewed 2026-12-02) and screenshots set the target for these features. They are a look and feel benchmark only; every screen, model and effect is our own. Each line is one session; each ends with owner Studio checks.
| # | Feature | Scope (planned) |
|---|---|---|
| V1 | **Item models** (owner prompt) | **Done 2026-12-02:** all 31 models (15 plants, 16 rods), FBX + icon each (`tools/item_models.py`); late rods 9–16 and plants 11–15 have unique features and auras (D-049). Next: owner uploads, then MeshParts in game |
| V2 | **Rod + Plant shop cards** | Horizontal scrolling cards like the reference: name, rarity, item icon (uploaded PNG, `REPLACE_ME` until then), dice row, colour background by tier, Buy / Equip / Equipped |
| V3 | **Training, live** | Shooting the target dummy from the station: shot animation, "+N Range" pops, a purple **tap ×2** bubble that appears now and then; tapping it doubles training speed for a short time and tints the player purple (server-timed, rate-limited). A wooden station upgrade board ("Wooden > Stone $500"), click to buy |
| V4 | **Cast cutscene** | Stepping over the white line: rod toss and catch (vault *Procedural Weapon Motion*, *Equip Draw and Flourish Systems*), then a scoped view that zooms down the lane with rarity labels |
| V5 | **Catch reveal** | Dice slide in a row with speed lines, multiplier count-up, "[1 in N]" stamp, the animal rises out of light rays. **Partly done 2026-12-02:** centred dice that move more with more dice; the "Caught!" card replaced by carrying the animal home (D-049) |
| V8 | **Chances + Lucky Snipe** | **Done 2026-12-02 (D-048):** dice-driven mutations (Silver/Gold/Ruby/Rainbow) and 7 sizes, Luck & Chances panel. Robux sale waits for the owner's developer product + DataStore receipts (C) |
| V9 | **Advent Calendar** | **Done 2026-12-02 (D-049):** 24 daily doors, cash scaled to the next rod + Lucky Snipes, save v7 |
| V6 | **Menus** | Index with "???" silhouettes and per-biome progress; Settings (Music, SFX sliders, toggles); Robux shop sections (needs owner-created dev products and passes: ids are never invented) |
| V7 | **Animals** | Mouse next, then the remaining Meadow and Woodland species, live in Blender |

## Milestones (V6 §10)
| Milestone | Deliverable | Owner's quick test |
|---|---|---|
| **A · First playable** | 6 plots + plaza + first two bands graybox; plant carrot; cast at a chick or rabbit; skippable reveal; place; visible income. In-memory data, labelled. | Fresh test profile → resident earning without waiting or editing values |
| B · First upgrade | Cow model, personal training, first two paid rods, bait upgrade, Woodland focus, returning visitors, mobile HUD | W → G → G+W; higher bait at a Meadow chick; Woodland from both row ends |
| C · Reliable ownership | Durable transactions, DataStore adapter, save migration, store/sell safeguards, index, responsive inputs | Interrupt before/after a bite, skip reveal, change slot, rejoin twice; each catch exists once |
| D · Population and art | All 12 Meadow models, second biome proven, 6-player test, filled-pen profiling | Two players target one animal; phone readability |
| E · Full catalogue | Later bands in batches; exact arithmetic through 1No; 180 species, 16 rods, 15 plants, 12 stations; tuning + performance | Catalogue counts/IDs, reachability, all 15 bands |

### Milestone A split (one sub-milestone per session)
| Step | Player-visible result | Main work |
|---|---|---|
| **A1 · Pure core** | Nothing new in Studio; Lune tests green | `BigNum` (exact integers), `NumberFormat` (K…No), `Dice`, `Quality` (grades, guarantees), `Traits` (size, flags, variant rarity), `Income`, `RangeCurve`, catalogue tables (biomes, Meadow + Woodland species, rods, bait, stations). Verify $480/s and $1,920/s, one-below-gate display, 16 rod tiers |
| A2 · Six-plot world | Spawn in your own plot in a row of six; plaza, casting platform, Meadow + Woodland bands graybox; sign “0/4 animals” | Rebuild WorldBuilder layout; PlotSlots → 6 in a row; PlotService max 6 |
| A3 · Carrot + bait | Tap the highlighted bed → carrot pops in, carrot bait equipped, “Aim above an animal” | Crop placement on the existing grid/PlacementRules; bait unlock state; profile v2 |
| A4 · Wildlife + cast | Meadow chicks/rabbits wander; pick one, lure hangs above it, head turns, bite → catch committed | WildlifeService (bounded per band, reservations), CastService state machine, catch receipts, mouse/touch/controller targeting |
| A5 · Reveal + place + income | Dice → voxel egg → card; Place at home / Keep in bag; cash/s on the sign; cash rises | Reveal UI (skip/reduced motion), Bag + Habitat (capacity 4), IncomeService (settle-on-change), Folk Stud HUD (cash, Range, tray) |
| A6 · First-session polish | Clue steps for the V6 first session; next-upgrade hint; Woodland marker in view | Retarget TutorialFlow/ClueController; acceptance shots 1–2 |

Art for A uses **graybox primitives first**, then the first VOX models (rabbit, chick, carrot, fence, oak/bush/rocks) once the loop works — one model per approved task, preview sheet to the owner first.

### Milestone B split (one sub-milestone per session)
| Step | Player-visible result | Main work |
|---|---|---|
| **B1 · Rod shop** ✅ code | Shop square / Rod Shop stall → 16 rod cards with dice, Range per catch here, price; Buy / Equip / Equipped; W → G → G+W | `Core/RodShop` (pure, tested), `Shop/RodService`, `UI/RodShopPanel` |
| **B2 · Plant shop + bait switch** ✅ code | Buy Strawberry etc. → plant it → bait unlocked; switch bait from the tray | Plant shop rules + UI, `EquipBait` tray |
| **B3 · Training station** ✅ code | Stand in your station circle → Train → rod arcs ~1/s, Range ticks; station upgrades; Leave | Training rules (pure), TrainingService, station UI |
| **B4 · Cow, lane, pen space** ✅ code (Woodland focus deferred) | Voxel cow (first [[Animal Blueprint]] pet); sunken lane seen from above with thinner bands, fewer animals, burrows where animals come and go, rarity tags; first catch ≥ 1 in 50; buy +2 pen capacity | `cow.py` + showcase tools, D-041 lane, D-042, `Habitat.upgradeCapacity` + `UpgradeCapacity` |
| **B5 · Visitors + mobile HUD** ✅ code | Visit other habitats, inspect residents; phone layout pass | `Core/Visit`, `VisitPlot`, `UI/VisitPanel`, `UI/InspectCard`, `Scale.fitWindow` (D-050) |

### B5 plan · Visitors + mobile HUD (approved and built 2026-12-02, D-050)
**Player-visible result:** open **Visit** → see every other player's plot (name, animal count, cash/s) → tap one → arrive at their gate; walk around, tap a resident to inspect it (name, rarity, size, mutation, $/s); a "Visiting Sam's habitat · Go home" banner. On a phone the HUD fits without overlaps, every button is ≥ 44 px and nothing hides under the top bar or the jump button.

**Visitors (server-authoritative, brief §6: visitors inspect; edits, sales, training and income stay owner-only)**
1. Remote `VisitPlot(slot: number)` (C→S; type/range check, slot must be owned by another player, 1 per 2 s) → server teleports to that plot's gate `spawnCFrame`; sets player attribute `Visiting = <owner UserId>` (cleared on ReturnToPlot, cast, or when the owner leaves → sent home).
2. Plot info for the list comes from attributes the server already owns (owner name, `AnimalCount`, `IncomePerSec`) on each plot folder: no new data, **no save change**.
3. Guard audit: every owner-only remote (PlaceAnimal, StoreAnimal, Sell, PlantCrop, Train, UpgradeCapacity, upgrade board clicks) re-checks that the plot belongs to the caller — add tests where a pure check exists.
4. Inspect: tap/click (or controller select) a resident → small read-only card from the resident's node attributes (species, rarity, size, mutation, $/s). Works for your own pen too.
5. Client UI: **Visit** button (left rail) → `UI/VisitPanel` (Folk Stud cards, one per occupied plot, "No one else here yet" when solo); `UI/VisitBanner`.

**Mobile HUD pass (layout only; emulator check is the owner's)**
6. Audit every ScreenGui (Hud, Tray, shop, Bag, Index, Luck, Advent, CarryBar, Toast) at 375 × 812, 812 × 375 and 768 × 1024: Scale sizes, `UIAspectRatioConstraint`, `CoreUISafeInsets` (already set), min 44 px targets via `UISizeConstraint`, keep the bottom-right clear for the touch jump button, left rail scrolls if it does not fit (it has 6+ buttons now).
7. Panels on small screens: full-height with a close button reachable by thumb; text sizes clamp (`TextScaled` + `UITextSizeConstraint`).
8. Controller: Visit panel initial selection, B closes, focus restored (vault *Gamepad and Console UX*).

**Tests:** pure `Core/Visit` (who can visit which slot, owner-left handling) in Lune; Guard ownership specs. **Owner Studio checks:** 2-player local server (visit, inspect, try to place/sell in another pen → refused), device emulator at the three sizes.
**Out of scope:** likes/gifts/trading, visitor rewards, Woodland focus (still deferred), DataStore (C).

### Owner polish request (2026-12-02, proposed, awaiting approval)
The owner asked for a polish pass "in step E". In this Roadmap that work is **Milestone F · Presentation and fidelity** (E is the species catalogue), so it is planned here as F-steps that can run before E. One step per session, Studio checks after each.
| Step | Player-visible result | Main work |
|---|---|---|
| **P1 · Shop item art** | Shop cards show the real rod and plant pictures instead of emojis | Owner uploads the 31 icons privately (`assets/export/items/icons/*.png`) → ids into a `Config/ItemIcons` table; until then each card shows a live 3D preview (ViewportFrame of the part-built rod / crop) so it never shows an emoji |
| **P2 · Hatch and egg** (built, D-056) | A slower, more dramatic hatch; a better egg; sizes clearly bigger | Hatch timing ~1.5× longer (each size step held longer, skippable), new stud-voxel egg per rarity (preview sheet first), size scales raised (e.g. BIG 1.5×, LARGE 2×, HUGE 2.6×, MASSIVE 3.4×, GIGANTIC 4.2×, COLOSSAL 5×) with the pen display cap raised to match |
| **P3 · UI restyle** (built, D-056) | Menus look hand-made, not blocky: softer shapes, real icons, depth | Rework Kit/Style: rounded panels with inner shadow and gradient, consistent icon set, title ribbons, hover/press animations, fewer heavy black outlines; one window at a time (Shop first) with a before/after shot to the owner |
| **P4 · Animations** (built 2026-12-02, D-056) | Characters cast with a throw, pets react, buttons and rewards animate | Cast throw / reel animation, pet idle variety and happy hop when placed, number pop-ups, reward bursts (vault *Procedural Weapon Motion*, *Equip Draw and Flourish Systems*) |
| **P5 · Cutscenes** (built 2026-12-02, D-057: egg launch, lane fly-over, first pet) | A short camera move for the first cast, a rare catch and the first pen | Camera rails with skip, letterbox, reduced-motion fallback; rare (≥ Epic) catches get a longer reveal |
| **P6 · World look** (built 2026-12-02, D-058: lane + plaza dressing, grade, clouds) | The map looks richer | Lighting/atmosphere pass, props and foliage along the lane, plaza dressing, shop stall model |

## Reuse map (existing code → V6)
| Existing | Verdict | Change |
|---|---|---|
| `Net/NetService`, `Net/Guard`, rate limits, `Net/Remotes` | **Reuse** | New intent remotes (PlantCrop, StartCast, MoveLure, ConfirmBite, CancelCast, PlaceAnimal, StoreAnimal, SellAnimal, Buy, Equip, Train) |
| `Data/DataService`, `MemoryAdapter` (session lease) | **Reuse** | DataStoreAdapter in C |
| `Data/ProfileSchema` v1 | **Modify** | v2 migration: keep coins → cash (string bigint), keep tutorial/settings, drop features/bush placements. v1 only ever ran in Studio MemoryAdapter, so no live player data exists (D-019) |
| `Economy/Ledger` | **Modify** | BigNum amounts; catch receipts with transaction IDs |
| `Sim/SimulationService` (4 Hz shared tick) | **Reuse** | Wildlife, income settlement, training ticks |
| `Plots/PlotService`, `shared/PlotSlots` | **Modify** | 6 slots in one row; slot ≠ identity; 7th player rejected/teleported |
| `shared/Grid`, `PlacementRules`, `Reachability`, `PlacementController` | **Modify** | 56×56 plot = 14×14 cells of 4 studs; items become crops/decor/resident spots |
| `World/WorldBuilder` | **Modify heavily** | New layout (row, plaza, platform, lane, bands); keep template-neutralising and no-shared-faces rules |
| `UI/Hud`, `Theme`, `Scale`, `Tray` | **Modify** | Folk Stud style; V6 HUD layout; controller focus |
| `Tutorial/TutorialFlow`, `TutorialService`, `ClueController` | **Modify** | Keep facts-not-clicks engine, clue card, Show me; new V6 steps |
| `Dev/TestRunner`, Lune runner, compile-check | **Reuse** | |
| `Ecology/RabbitBrain`, `EcologyService`, `shared/Ecology/Predicates` | **Retire** (archive in git) | Passive-arrival loop is retired by V6 §1; brain pattern informs resident behaviours |
| `shared/BushGrowth`, `Config/Features` (hollow), `ItemModels` bush/grass/reed | **Retire** | Crop timers and hollow/pond tutorial retired |
| `Animals/RabbitModel`, `AnimalView` | **Modify** | Client renderer pattern (server attributes → client model) kept; VOX models replace primitives |
| `shared/Hello.luau` | **Remove** (template placeholder; needs owner OK) | |

## Missing systems (new)
BigNum · NumberFormat · Catalog (biomes, species, rods, bait, stations) · Dice/Quality/Traits/VariantRarity · RangeCurve + payout · WildlifeService (spawn, wander, LOD proxies, reservations) · CastService + lure physics (client) · CatchReceipts · Bag/HabitatService + capacity · IncomeService · Shops (rod, plant, station, capacity, sell) · TrainingService · IndexService · Reveal UI · Leaderboard (exact ordering) · Settings · Controller navigation · DataStoreAdapter + migration · balance simulator (Lune).

## Dependencies
| Need | Status |
|---|---|
| Rojo 7.7.1, Lune 0.11.2, Python 3.12 + numpy/Pillow | ✅ installed |
| Blender 5.3 headless (Store launcher) + VOX skill | ✅ test render passed |
| Blender MCP | ✅ add-on answers on port 9876; MCP tools not loaded in the desktop app session (works in CLI sessions where configured) |
| Roblox Studio MCP | ◐ installed (`%LOCALAPPDATA%\Roblox\mcp.bat`) but not configured for Claude Code — optional, needed only for in-Studio captures/automation |
| DataStore test experience | ☐ owner publishes a private test place (Milestone C) |
| Asset uploads | ☐ owner uploads VOX exports privately (from Milestone A art pass) |
| ffmpeg | optional (preview videos only) |

## Performance plan
Bounded wildlife per active band (start 6–8 in Meadow), simple collision boxes, one client render loop with distance LOD, animate nearby subjects first, static thumbnails on phone instead of live ViewportFrames, pooled effects, one mesh per bone ≤ 20k tris (small animals ≪ 2k), event-driven UI. Profile a 6-player scene with full pens in D; targets 30 FPS low-end phone, 60 desktop (device measurement required).

## Testing
Lune: every pure module (dice table, odds sums, guarantees with fixed seeds, trait stacking, $480/$1,920 examples, BigNum ops and formatting incl. one below each gate, Range payout bounds 0.75–1.25, migration loaded twice, regression list in V6 §10). Studio: owner checklists per sub-milestone; multiplayer via local server with 2+ clients; phone via emulator (layout only).

## Risks
| Risk | Mitigation |
|---|---|
| Scope (180 species) | Data-first catalogue; models per batch; one VOX base per body type with palettes |
| Exact big numbers in Luau | BigNum is pure + heavily tested before any economy code |
| Lure input on touch/controller | Same feeding region for all; generous target snapping; test early in A4 |
| Store-installed Blender logs not captured | Judge runs by output files; optional: set `BLENDER_EXE` to a portable Blender later |
| Style mismatch with PACK models | PACK used for skies only; world props from VOX |
| No live data yet | DataStore adapter + test experience in C before any real players |
| Reference screenshots missing | Owner to add to `docs/References/`; acceptance shots pending |

## Requirements and blockers (carried)
R3 test experience with Studio API access (C) · R4 sounds (licensed) · R5 owner uploads · R6 phone FPS measurement · R7 playtesters.
