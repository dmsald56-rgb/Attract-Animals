# Architecture — Attract an Animal

> Also serves as the **Roblox Implementation** note from the [[Master Prompt (M1 brief)]]. Sections marked **(planned)** are not built yet; update them to **(built)** with the verified date as code lands. Hub: [[Attract an Animal]] · Design: [[GameDesign]] · Plan: [[Roadmap]]

## 1. Current state (built through M1.4, 2026-12-01 — M1.1–M1.3 Studio-tested by the owner; M1.4 static + Lune verified, Studio playtest pending)
| Disk | Studio |
|---|---|
| `src/shared` | `ReplicatedStorage.Shared` (Folder) |
| `src/server` | `ServerScriptService.Server` (Folder) |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` (Folder) |
| `tests` | `ServerStorage.Tests` (Folder) — added M1.1 |

Explorer tree (from `rojo sourcemap`):
```
ReplicatedStorage.Shared
  Config/ Items · Features · Palette · Tuning      Net/ Remotes
  Grid · PlotSlots · Reachability · PlacementRules · BushGrowth · Ecology/Predicates   (pure, Lune-tested)
  ItemModels (primitive items + features, ghosts, cframeFor)       Hello (template placeholder)
ServerScriptService.Server
  Main (Script)
  Data/ DataService · MemoryAdapter · ProfileSchema
  Net/  Guard · NetService
  Plots/ PlotService      World/ WorldBuilder      Placement/ PlacementService
  Ecology/ EcologyService · RabbitBrain (pure)      Economy/ EconomyService · Ledger (pure)
  Tutorial/ TutorialService · TutorialFlow (pure)
  Sim/ SimulationService  Dev/ TestRunner
ServerStorage.Tests
  Runner · BushGrowth · Grid · Guard · Ledger · MemoryAdapter · PlacementRules · PlotSlots · Predicates · ProfileSchema · RabbitBrain · Reachability · TutorialFlow (.spec)
StarterPlayerScripts.Client
  Main (LocalScript)      UI/ Hud · Theme · Scale · Tray      Placement/ PlacementController
  Animals/ AnimalView · RabbitModel      Tutorial/ ClueController
Workspace.World (generated at runtime)
  Trail · RangerKiosk · VisitorSpawn · Trees
  Plots/Plot_1..4: Bank, Ground, StarterPatch, Fence, AnimalEntry, SignBoard, Items/P_<id>, Features/F_<id>, Animals/rabbit (Configuration)
Workspace.PlacementPreview (client-only while placing: ghost, footprint plate, grid lines)
Workspace.AnimalViews (client-only animal models built from Animals/* state)
```
Rule: no `init.*` files in these folders (D-003). Each `Main` script is the single bootstrap for its side. The project file also sets Workspace `Baseplate` (recoloured at runtime by WorldBuilder), `Lighting` and `SoundService.RespectFilteringEnabled`.

**Replicated state:** Player attributes `PlotId`, `Coins`, `DataStatus` (`loading/ready/locked/failed/newer/corrupt/lost`), `DataAdapter`, `Inv_<itemId>` (M1.2). Plot folder attributes `PlotId`, `Origin` (CFrame), `OwnerUserId`, `OwnerName`. Placed item models `P_<id>`: `PlacementId`, `ItemId`, `OwnerUserId`, `X`, `Z`, `R`, `PlacedAt` (server time), and for bushes `Stage` (`sprout/young/full`) and `Ripe`.
**Live remotes:** `ReturnToPlot`, `PlaceItem`, `MoveItem`, `StoreItem` (C→S), `PlacementResult` (S→C). **Save version:** 1 (`ProfileSchema`); placements saved as `{id, itemId, x, z, r, placedAt}` in plot-local cells.
**Activation:** PlacementService activates a player when both the profile is loaded (`DataService.onLoaded`) and a plot is assigned (`PlotService.onAssigned`), whichever comes last: grants starters once, re-validates saved features and placements (invalid placements return to inventory), builds models, then fires `onActivated` (EcologyService creates the rabbit).
**M1.3 additions:** Player attributes `Journal_rabbit` (`seen`/`resident`), `EcologyHint` (`no_dig_cell` while the rabbit has nowhere to dig). Feature models `F_<id>`: `FeatureId`, `Kind`, `X`, `Z`, `MadeBy`, `OwnerUserId`. Animal state `Animals/rabbit` (Configuration): `Species`, `OwnerUserId`, `Phase`, `Present`, `Path` (`"x,z;x,z"`, entry row z = 12), `PathStart`, `HopTime`, `Action` (`peek/hop/eat/graze/sit/nap/twitch/dig`), `ActionStart`, `LookX/LookZ` (cell units), `Resident`.
**Profile fields used (still version 1):** `plot.features` `{id, kind, x, z, filled, lily, madeBy}`, `residents.rabbit` `{since, homeId, hollowId}`, `journal.rabbit`, `flags.reward_rabbit_first_residency`, `flags.rabbit_hollow_dug`, `grants.starter_reed`, `ledger` (last 50 coin changes; new default, filled in by `repair` for older v1 saves).
**Ecology loop:** SimulationService 4 Hz → EcologyService builds `PlacementService.getSnapshot` (bush ripeness at that time) → `RabbitBrain.step` → events (`appeared/seen/settled/dug/blocked/left`) applied to the profile through EconomyService (Ledger, one-time flag) and PlacementService (`addFeature`, `grantItem`) → attributes replicated only when the brain's `version` changes.
**M1.4 additions:** Player attributes `ClueStep`, `ClueText`, `ClueIcon`, `ClueDismissed` (TutorialService, re-evaluated 1×/s from real facts; step saved in `profile.tutorial`). Remotes `ClueAction` (`dismiss/resume/showme`), `Inspect` (featureId) C→S and `ShowMe` (`"x,z;x,z"` plot cells) S→C. Flag `flags.hollow_inspected`. Client-only instances: `Workspace.ShowMe` (pulsing cell markers + arrow, 3.5 s), `Workspace.InspectNote` (speech note above a feature, 4 s).

## 2. Principles
- **Server authoritative.** Server assigns plots, validates edits, evaluates ecology, advances residency, grants rewards, saves. Client = input, previews, highlights, field-guide presentation, cosmetic effects.
- **Intent, not results.** Client sends “place item X at local cell (x, z) rotation r”. Server resolves cost, inventory, ownership, cooldowns, adjacency, occupancy, reachability.
- **Data-driven.** Species, items, prices, tutorial steps are tables. Adding a species = data entry + model + its one distinctive interaction.
- **Pure core.** Grid math, reachability, ecology predicates, economy rules and migrations are pure Luau (no `game`), so they run in unit tests and are shared by server eligibility, client hints and tests.
- **One authoritative representation** per habitat feature (e.g. a pond record); visuals and tags are derived from it.
- **Runnable between milestones.** Every checkpoint plays from a clean Play session with no asset IDs.

## 3. Planned file layout (planned)
```
src/shared/                         → ReplicatedStorage.Shared
  Config/Items.luau                 item ids, footprints, kind, grantable, price
  Config/Species.luau               species ids, arrival/residence predicate names, interaction, clue ids
  Config/Tuning.luau                timers, tick rate, rewards, limits (playtest defaults)
  Config/Clues.luau                 clue text/icon ids, tutorial steps
  Grid.luau                         cell<->local/world, footprint, rotation, keys, orthogonal adjacency
  Reachability.luau                 BFS over a plot's occupancy from the animal entry strip / gate
  Ecology/Predicates.luau           named predicates: isRipe, isReachable, isBeside, hasGrassBeside, isEligibleDigCell, isPondFilled, hasReedBeside, hasReachableBank
  Ecology/PlotSnapshot.luau         read-only view of a plot used by predicates
  Types.luau                        shared types (Profile, Placement, Feature, AnimalState…)
  Net/Remotes.luau                  single list of remotes + payload types (server creates, client waits)
src/server/                         → ServerScriptService.Server
  Main.server.luau                  bootstrap: require services, Init all, Start all
  Data/DataService.luau             load/lock/save, autosave, BindToClose, canMutate
  Data/ProfileSchema.luau           version, defaults, migrations (pure)
  Data/DataStoreAdapter.luau        UpdateAsync with lease + session token
  Data/MemoryAdapter.luau           in-memory store for Studio/tests (clearly labelled)
  Net/Guard.luau                    per-player per-remote rate limit + type/range/NaN validators
  World/WorldBuilder.luau           generates trail, kiosk, 4 plots, banks, fences from primitives
  Plots/PlotService.luau            assign/release plots atomically, spawn facing patch, plot origin CFrame
  Placement/PlacementService.luau   place/move/rotate/store; occupancy; reachability; starter grants
  Economy/EconomyService.luau       ledger: grant/spend with reason + one-time flags (only path to coins)
  Ecology/EcologyService.luau       per-plot evaluation on habitat change; species state machines
  Ecology/Species/Rabbit.luau       rabbit behaviour + dig interaction
  Ecology/Species/Frog.luau         (M2)
  Ecology/FeatureService.luau       hollow/pond/lily records → derived models
  Sim/SimulationService.luau        shared 4 Hz tick; staggered per-plot updates
  Tutorial/TutorialService.luau     server-owned objective state, auto-advance, Show me targets
  Dev/TestRunner.server.luau        Studio-only, runs specs when Workspace attribute RunTests = true
src/client/                         → StarterPlayerScripts.Client
  Main.client.luau                  bootstrap controllers
  Placement/PlacementController     ghost, footprint, touch tap-confirm, mouse click, reasons
  Animals/AnimalView                builds primitive animal models from replicated state; cosmetic poses; one render loop + distance LOD
  Plot/PlotView                     highlights, “Show me”, qualifying-cell overlay
  UI/Theme.luau                     palette + type tokens
  UI/Hud                            coins, pinned clue card, tool tray, contextual action
  UI/FieldGuide                     notebook UI (M2)
  FX/Effects                        leaves/ripples, sounds; honours ReducedMotionEnabled
tests/                              pure specs (*.spec.luau) for Grid, Reachability, Predicates, Economy, ProfileSchema, Rabbit state machine
```
Rojo mapping `tests/` → `ServerStorage.Tests` added in M1.1 (Studio runner only; never replicated). `tools/run-tests.luau` (Lune entry) is not synced.
**Pure-module rule:** modules tested by Lune (`Grid`, `PlotSlots`, `ProfileSchema`, `MemoryAdapter`, `Guard`, later `Reachability`, `Ecology/Predicates`) never `require` other modules; dependencies are passed in. This keeps them loadable both in Studio and in Lune without path-require differences.

## 4. Runtime ownership
| Concern | Server | Client |
|---|---|---|
| Plot assignment | Assigns first free slot synchronously on join (no yields → two joins never get the same plot); releases on leave | Reads `Player:GetAttribute("PlotId")` |
| Placement | Validates and commits; builds item models in `Workspace.Plots.<plot>.Items` | Ghost, overlay, input |
| Ecology | Predicates, state machines, reservations of anchors/cells | — |
| Animals | Logical state (species, state, cell, target, start time) as attributes on a `Configuration` per animal | Builds and animates the model; poses are cosmetic |
| Coins, flags, journal, tutorial | Profile in memory, mutated only via services, saved by DataService | Display from a `StateSync` event |
| Effects/sound | Fires a cue event with position | Plays effect (scaled by distance, reduced motion) |

## 5. Networking (planned)
All RemoteEvents (no server→client RemoteFunctions). Created by the server in one folder from `Net/Remotes`. Every handler: rate-limit first, then type/range/NaN checks, ownership, then service call.

| Remote | Dir | Payload | Server checks | Rate limit |
|---|---|---|---|---|
| `PlaceItem` | C→S | itemId: string, x: int, z: int, r: 0–3 | owns plot, has item, in bounds, free, keeps route, not too fast | 6/s burst |
| `MoveItem` | C→S | placementId: int, x, z, r | owns placement, same checks | 6/s |
| `StoreItem` | C→S | placementId: int | owns placement; essential features recoverable | 4/s |
| `BuyOffer` | C→S | offerId: string | offer available (defer rule), coins ≥ price, canMutate | 2/s |
| `UseTool` | C→S | toolId: string, featureId: int | owns tool + feature, valid target (e.g. dry hollow) | 2/s |
| `Inspect` | C→S | targetKind: string, targetId: int | target exists and is visible to player (any plot) | 4/s |
| `ClueAction` | C→S | "dismiss" / "resume" / "showme" | — | 2/s |
| `StateSync` | S→C | coins, inventory, journal, objective, adapter label | — | on change |
| `Notify` | S→C | kind, payload (discovery, reward, reason) | — | on event |
| `Cue` | S→C | cueId, position, plotId | — | on event |
| `ShowMe` | S→C | cells / target ref | — | on request |

Repeat clicks and stale placements are safe because every request is re-validated against current server state and payouts are guarded by one-time flags.

## 6. Grid and reachability
- Plot local cells: `x` 0–11 left→right seen from the gate, `z` 0–11 front (gate) → back (woodland). Cell = 4 studs. Plot origin CFrame from the plot slot; **never save world positions**.
- Gate opening: cells `x = 5, 6` on the front edge. Animal entry: back edge, from a reserved 2-cell-deep strip outside the grid.
- Reachable = BFS over free cells (4-neighbour). Items block cells; ponds block; grass tufts and reeds **do not block animals** (proposed).
- Placement rejected if it disconnects the gate from any essential feature or the animal entry from any ecology anchor.
- Animal movement: straight hops between BFS waypoint cells (no PathfindingService, no Humanoid).

## 7. Ecology simulation
- **Re-evaluate on habitat change** (place/move/store/feature change) for that plot only, plus a shared **4 Hz** tick for scheduled activity (ripening, arrivals, dig timers), staggered across plots.
- Rabbit state machine: `Absent → Arriving(bushId) → Visiting → Settling(grassId) → Resident → Digging → Resident`. Move/remove of the bound bush → re-evaluate; no valid bush → `Leaving` (returns later).
- Anchors (entry, feeding, resting, digging) are reserved per animal and released on removal/leave.
- Blocked route → visible clue + bounded retry (max 3, back-off).
- Budget: 4 plots × up to 6 residents; no per-animal per-frame remote or pathfinding.

## 8. Player data (planned, version 1)
```lua
{
  version = 1,
  coins = 0,
  inventory = { [itemId] = count },
  grants = { starter_bush = true, starter_grass = true, starter_reed = true },   -- one-time
  plot = {
    nextId = 1,
    placements = { { id = 1, itemId = "berry_bush", x = 4, z = 3, r = 0, placedAt = 0 } },
    features   = { { id = 1, kind = "hollow", x = 6, z = 7, filled = false, lily = false, madeBy = "rabbit" } },
  },
  residents = { rabbit = { since = 0, homeGrassId = 2, featureId = 1 } },
  journal = { rabbit = "resident", frog = "seen" },              -- unknown = absent
  flags = { reward_rabbit_first_residency = true },              -- idempotent payouts
  tutorial = { step = "place_grass", dismissed = false },
  meta = { createdAt = 0, savedAt = 0 },
  _unknown = {},                                                 -- preserved fields from newer/older data
}
```
- Stored outside the profile document: session lease `{ jobId, token, expiresAt }` inside the same `UpdateAsync`.
- Never persist a server plot number or world position.

## 9. Saving
Following LihFolk vault *Session Locking and Profile Libraries*, *DataStore Fundamentals*, *Saving Correctly - Autosave and BindToClose*:
- Load + lease in one `UpdateAsync`; result is `ready` / `locked` / `failed`. `locked`/`failed` never write defaults over real data; player sees a retry message.
- Every save is fenced by the session token; if the lease is lost, all writes stop (`canMutate = false`).
- Autosave interval (60 s) < lease (5 min) and renews it; leave-save releases it; `BindToClose` saves all in parallel.
- Unknown fields preserved; migrations run step by step from the saved version.
- Coherent transactions: a multi-part change (e.g. pour = spend 15 + pond filled + tutorial advance + flag) is one in-memory mutation of one profile, so it saves atomically.
- **Adapters:** `DataStoreAdapter` (live; test store name prefix in Studio) and `MemoryAdapter` (Studio without API access, tests). The adapter in use is printed at boot and shown as a small “TEST DATA” badge.

## 10. Performance (targets until measured)
Four active plots, ≤ 6 visible residents each; 30 FPS on a low-quality mobile profile. Client: one render loop for all animals, distance LOD for idle motion/particles; clue visibility never reduced. Measure in M3 with device and numbers recorded here.

## 11. Testing and verification
| Layer | Tool | Runs where |
|---|---|---|
| Static | `rojo build` (project validity) | Claude, every change |
| Pure unit specs | `lune run tools/run-tests` (Lune 0.11.2, approved D-011) + same specs in Studio: set Workspace attribute `RunTests = true`, press Play, read Output | Claude (Lune) / owner (Studio) |
| Syntax | Every `.luau` compiled with Lune's Luau compiler | Claude |
| Playtest | Checklists in [[First Playable]] | Owner in Studio (Claude cannot run Studio) |
| Data | Save/rejoin on a separate test experience with Studio API access | Owner (M2) |

## 12. Studio-only setup path (fallback if Rojo is unavailable)
Generated from `rojo sourcemap` at the end of M1.4 (2026-12-01). Preferred alternative: `rojo build -o "Attract an Animal.rbxlx"` and open that file (no plugin needed).

**Manual steps (Studio only):**
1. In Explorer create the Folders shown below (exact names, exact parents).
2. For each file, insert the listed object type with the listed **Name** (the file name without `.luau`, `.server`, `.client`; spec files keep `.spec`) and paste the file's full contents into it.
3. File suffix → object: `*.server.luau` = **Script**, `*.client.luau` = **LocalScript**, every other `.luau` = **ModuleScript**.
4. Optional: `ServerStorage.Tests` is only needed for in-Studio tests.
5. Press Play. No asset ids or plugins are required; the world is generated by `WorldBuilder`.

```
ReplicatedStorage
  Shared (Folder)
    BushGrowth · Grid · ItemModels · PlacementRules · PlotSlots · Reachability   (ModuleScript, src/shared/*.luau)
    Config (Folder):  Features · Items · Palette · Tuning                       (ModuleScript, src/shared/Config/)
    Ecology (Folder): Predicates                                                 (ModuleScript, src/shared/Ecology/)
    Net (Folder):     Remotes                                                    (ModuleScript, src/shared/Net/)
ServerScriptService
  Server (Folder)
    Main (Script)  <- src/server/Main.server.luau
    Data (Folder):      DataService · MemoryAdapter · ProfileSchema
    Dev (Folder):       TestRunner
    Ecology (Folder):   EcologyService · RabbitBrain
    Economy (Folder):   EconomyService · Ledger
    Net (Folder):       Guard · NetService
    Placement (Folder): PlacementService
    Plots (Folder):     PlotService
    Sim (Folder):       SimulationService
    Tutorial (Folder):  TutorialFlow · TutorialService
    World (Folder):     WorldBuilder                       (all ModuleScripts, src/server/<Folder>/)
ServerStorage
  Tests (Folder): Runner + BushGrowth.spec · Grid.spec · Guard.spec · Ledger.spec · MemoryAdapter.spec ·
                  PlacementRules.spec · PlotSlots.spec · Predicates.spec · ProfileSchema.spec ·
                  RabbitBrain.spec · Reachability.spec · TutorialFlow.spec     (ModuleScript, tests/)
StarterPlayer
  StarterPlayerScripts
    Client (Folder)
      Main (LocalScript)  <- src/client/Main.client.luau
      Animals (Folder):   AnimalView · RabbitModel
      Placement (Folder): PlacementController
      Tutorial (Folder):  ClueController
      UI (Folder):        Hud · Scale · Theme · Tray        (all ModuleScripts, src/client/<Folder>/)
```
Keep this list in step with the sourcemap whenever modules are added.

## V6 · A1 pure core (2026-12-02)
All pure (no requires; dependencies passed in), Lune-tested, usable by server and UI alike so previews match server results.
| Module | Path | Job |
|---|---|---|
| BigNum | `src/shared/Core/BigNum.luau` | Exact non-negative integers as canonical decimal strings (base-1000 limbs inside): parse/isCanonical, add, sub (nil if negative), compare, mulSmall, mul, divSmall, ceilDivSmall |
| NumberFormat | `src/shared/Core/NumberFormat.luau` | K…No short display (truncate, 2 decimals, trim zeros, grouped beyond No), long names, exact, `$…/s` |
| Dice | `src/shared/Core/Dice.luau` | `forTier(n)` → gold/white/draws/faces (gold first) |
| Quality | `src/shared/Core/Quality.luau` | `new(QualityConfig)`: drawOdds with bait bump, chanceAtLeast, roll(rng, ctx, guaranteeState) with Legendary-by-6 and Divine-on-12 floors |
| Traits | `src/shared/Core/Traits.luau` | `new(QualityConfig)`: size + independent flags roll, collection benchmark, variant badge |
| Income | `src/shared/Core/Income.luau` | `new{BigNum, Quality}`: resident cash/s in integer hundredths, one floor |
| RangeCurve | `src/shared/Core/RangeCurve.luau` | `new{BigNum, Biomes, Gear, Economy}`: bandFor, catchGain, trainGain, apply (cap 1No), nextGate |
| Config | `src/shared/Config/Quality.luau`, `Economy.luau`, `Catalog/{Biomes,Species,Gear}.luau` | V6 tables; probabilities in per-mille, cash factors in hundredths, amounts as decimal strings |
Not yet used by any service (A2+ wires them in). M1 modules are untouched.

## V6 · A2 six-plot world (2026-12-02)
| Piece | Path | Notes |
|---|---|---|
| World config | `src/shared/Config/World.luau` | Map contract numbers: 6 plots × 56 studs, 4-stud gaps, front edge Z = 0, 24-stud plaza, 40 × 14 platform, 100-wide lane, 120-stud bands, top heights, shop x positions, band colours, plot zones |
| MapLayout (pure) | `src/shared/Core/MapLayout.luau` | `build(config, bandCount)` → plot rects/centres/gates, plaza, platform, lane, 15 band rects, shop rects; `overlaps`, `gateToPlatform`. Tested in `tests/MapLayout.spec.luau` |
| WorldBuilder | `src/server/World/WorldBuilder.luau` | Rewritten for V6: plaza + visitor spawn, casting platform (deck, step, rail, sign), 5 striped-awning stalls (Rod Shop, Plant Shop, Sell Stall, Index, Leaderboard), 15 band grounds each with a Range marker (“Woodland · 120 Range”), stepped cliffs + block trees on bands 1–2, six plots (bank, grass, crop area, resident area, low fence with front gate, training pad + sign, owner/income sign, capacity pad). Returns `{ plots, visitorSpawn, layout }` |
| PlotService | `src/server/Plots/PlotService.luau` | 6 slots; sign “<Name>'s habitat / 0/4 animals”; spawn inside the gate facing the plaza; 7th player = visitor on the plaza |
| Workspace tree | `Workspace.World` → `Plaza`, `Lane/BandNN_<biome>`, `Plots/Plot_1..6`, `Trees` | Folder attributes: plot `PlotId`, `Origin`, `OwnerUserId`, `OwnerName`; band `Band`, `BiomeId` |
**Retired from the bootstrap (D-022):** server `PlacementService`, `EcologyService`, `TutorialService`; client `PlacementController`, `AnimalView`, `ClueController`. Modules and their tests remain until A3–A6 replace them.

## V6 · A3 carrot + bait (2026-12-02)
| Piece | Path | Notes |
|---|---|---|
| Crop rules (pure) | `src/shared/Core/Crops.luau` | `new{bait, bedCount}`: grant, plant (unlocks + auto-equips better bait), store (bait kept), equip (unlocked only), bestUnplaced, equippedTier, sanitize. Tested in `tests/Crops.spec.luau` |
| Bed layout | `MapLayout.beds(config)`, `Config/World.CROP_BEDS` | 3 × 2 beds (5 × 4 studs) inside the crop area; bed 1 = front-left |
| Crop models | `src/shared/CropModels.luau` | Graybox carrot (orange block, stepped tip, 3 stepped leaves); coloured fruit block for other plants |
| CropService | `src/server/Crops/CropService.luau` | Starter carrot grant (`grants.starter_carrot`), sanitize on load, handlers, bed models `Items/Crop_<n>`, bed attribute `Plant`, Player attributes `EquippedBait`, `BaitName`, `BaitTier`, `PlantToPlace`, `PlantToPlaceName`, `Hint`; `equippedTier(player)` for casting (A4) |
| CropController | `src/client/Crops/CropController.luau` | ProximityPrompt per own bed (tap / click / E / gamepad X): “Plant Carrot” or hold “Store”; gold pulsing Highlight on empty beds while a plant waits; pop-in scale (off with reduced motion); toast for refusals |
| HUD | `src/client/UI/Hud.luau` | Hint line (top centre) and Bait pill (bottom centre) |
| World | `Plot_n/Beds/Bed_1..6` | Attribute `BedIndex` |
**Remotes (all validated + rate-limited):** `PlantCrop(bed 1–6, plantId?)`, `StoreCrop(bed)`, `EquipBait(plantId)` C→S; `CropResult(action, ok, reason?)` S→C. Server checks: int range, string length, profile writable, own plot, character within 40 studs of the bed.
**Save v2** (`ProfileSchema`): `cash` and `range` as exact decimal strings (v1 coins → cash), `crops { owned, beds, baitUnlocked, equipped }`; invalid strings reset to "0". Loading twice is idempotent (tested).

## V6 · A4 wildlife + cast (2026-12-02)
| Piece | Path | Notes |
|---|---|---|
| Tuning | `src/shared/Config/Wildlife.luau` | Animals per band (8 Meadow, 6 Woodland), ≥ 3 carrot species per band, wander speeds, feeding region (radius 4, 1.5–9 studs above the animal), cast timers (notice 0.4 s, bite 1.2 s, eat 0.8 s, lose 1 s, reserve 10 s), platform margin 8, bag 60 |
| Wander (pure) | `src/shared/Core/Wander.luau` | Walk legs: position(t), hold, nextLeg(rng, area), heading |
| CastFlow (pure) | `src/shared/Core/CastFlow.luau` | aiming → interested → eating → commit / lost; `inRegion` (same check on client cue and server) |
| Catch (pure) | `src/shared/Core/Catch.luau` | eligibility text (“Woodland · 120 Range  ·  Strawberry bait · tier 2”), bag count/full, roll (Quality + Traits with guarantees), repeat-safe `apply(profile, txn, record, guarantee)` → animal id, cash (25 / +75 first discovery), catch Range |
| WildlifeService | `src/server/Wildlife/WildlifeService.luau` | Spawns/refills per band, walks on the 4 Hz tick, reserve/release/remove/alternative. Replicates `Workspace.World.Wildlife/Wild_<id>` Configurations (WildId, Species, SpeciesName, Band, GroundY, From/To X/Z, LegStart, LegDuration, State, LureUserId) |
| CastService | `src/server/Cast/CastService.luau` | Validates StartCast (platform, target, reservation, bait from CropService, eligibility, bag), snapshots rod/bait, steps CastFlow on the 4 Hz tick, rechecks before the bite, commits with a GUID transaction id, removes + respawns the animal, `DataService.sync` |
| WildModels | `src/shared/WildModels.luau` | Graybox block animals for all 24 Meadow/Woodland species (bird/quad builders, square eyes, ears, beaks, horns) |
| WildView | `src/client/Wildlife/WildView.luau` | Builds models + name tags, one RenderStepped loop: walk hop, facing, head looks up (interested), eating bob, ears swivel; far animals skip cosmetic motion; reduced motion = small hops |
| CastController | `src/client/Cast/CastController.luau` | Mouse click / touch tap / R1+R2 pick; lure cube + leaf on a line from the hand; mouse follows a plane at feeding height (snaps above the target when pointing at it), touch auto-glides (drag to steer), right stick nudges; Next/Cancel buttons; ready glow, “It noticed!”, “Crunch!”, catch toast |
| Toast | `src/client/UI/Toast.luau` | Shared short messages (crops + casting) |
**Remotes:** `StartCast(wildId)`, `MoveLure(x, y, z)` (finite, inside the playfield), `CancelCast()` C→S; `CastUpdate(event, data)` S→C. Rate limits in `Tuning.RateLimits`.
**Save v3:** `animals`, `nextAnimalId`, `index`, `receipts` (last 50 txn → animal), `rod { equipped, owned }`, `guarantee`. HUD now shows Cash and Range (attributes `Cash`, `Range`).

## V6 · A5 reveal + place + income (2026-12-02)
| Piece | Path | Notes |
|---|---|---|
| Habitat (pure) | `src/shared/Core/Habitat.luau` | placedCount, bagCount, rateOf, totalRate, settle (whole seconds, max 120 s per settlement), place (pen full message), store (bag full message), settles before each change |
| HabitatService | `src/server/Habitat/HabitatService.luau` | PlaceAnimal / StoreAnimal handlers; income settled every second on the 4 Hz tick (no offline earnings: `incomeAt` reset on load); residents = `Plot_n/Animals/Res_<id>` Configurations (leg attributes + AnimalId, Scale capped at 2.2 for display); attributes `IncomeRate`, `PenCount`, `Capacity`, `BagCount`, `AnimalsJson`; plot sign “<Name>'s habitat / n/4 animals · $x/s”; `describe` + `refresh` for the reveal |
| Reveal | `src/client/UI/Reveal.luau` | Dice pop (gold ★ / white ●, greyscale-distinct) → square egg grows to the size cue, shakes, cracks along a square seam → card: name, grade badge (rarity colour), size, traits, variant badge, $/s at home, rewards, **Place at home** / **Keep in bag** (Pen full disables Place). Skip button / B / Esc; reduced motion = plain card |
| BagPanel | `src/client/UI/BagPanel.luau` | “ANIMALS” sheet: header Pen n/4 · Bag n/60, cards in rarity colours with Place / Store; X / B / Esc closes; controller selection set on open |
| Style + Theme | `src/client/UI/Style.luau`, `Theme.luau` | Folk Stud blocks: white sheets with 5 px black outline, title on the top border, X overhanging the corner, chunky lipped buttons with pop (centre-anchored UIScale), gold controller selection ring, bevel-stroked text, fixed rarity colours. Stud texture not applied (needs an approved / own image id) |
| HUD | `src/client/UI/Hud.luau` | Cash, +$/s income and Range on the left edge (above the thumbstick zone), hint at top centre, Bait pill bottom centre, Home + Bag on the right |
| WildView | `src/client/Wildlife/WildView.luau` | `track(folder)` renders wild animals and residents in every plot (residents scaled by size) |
**Remotes:** `PlaceAnimal(animalId)`, `StoreAnimal(animalId)` C→S; `HabitatResult(action, ok, reason?, animalId?)` S→C. CastUpdate “caught” now carries `rate`, `penFull`, `variant`, `dice`.
**Save v4:** `capacity` (4).

## V6 · A6 first-session guide (2026-12-02)
| Piece | Path | Notes |
|---|---|---|
| FirstSession (pure) | `src/shared/Core/FirstSession.luau` | `step(facts)` plant → walk → aim → place → goal; `nextGoal(profile)` = next rod + its dice, affordable or “Save $x”, and exact catches to the next biome (Range amount in late bands, “All biomes unlocked” at the cap) |
| FirstSessionService | `src/server/Tutorial/FirstSessionService.luau` | Once a second on the shared tick: facts from the profile + platform presence → Player attribute `Hint`. Owns the hint line (CropService no longer sets it). Nothing saved: resumes from real state |
| HUD hint | `src/client/UI/Hud.luau` | Wraps at 62 % width so the goal line fits phones |

## V6 · B1 rod shop (2026-12-02)
| Piece | Path | Notes |
|---|---|---|
| RodShop (pure) | `src/shared/Core/RodShop.luau` | buy (earned cash, any affordable rod, auto-equip if better), equip (owned only), cards (state, dice, Range per catch in your band, affordability), sanitize (starter rod always owned). Tested in `tests/RodShop.spec.luau` |
| RodService | `src/server/Shop/RodService.luau` | `BuyRod(tier)` / `EquipRod(tier)` → `ShopResult(action, ok, reason, tier)`; attributes `RodTier`, `RodName`, `RodsOwned` |
| RodShopPanel | `src/client/UI/RodShopPanel.luau` | Folk Stud sheet “ROD SHOP”; cards from the same pure module fed by attributes; Buy / Equip / flat Equipped; HUD Shop square + prompt at the plaza `rod_shop` stall |
| EggHatch | `src/client/UI/EggHatch.luau` | 3D voxel egg reveal (ViewportFrame + WorldModel), rays, flash, confetti, animal on the card |

## V6 · B2 plant shop + bait switch (2026-12-02)
| Piece | Path | Notes |
|---|---|---|
| PlantShop (pure) | `src/shared/Core/PlantShop.luau` | buy (earned cash; grants a placeable plant; Carrot is free/not rebuyable), cards (owned / planted / bait unlocked / equipped, example animal reached). Tested in `tests/PlantShop.spec.luau` |
| PlantService | `src/server/Shop/PlantService.luau` | `BuyPlant(plantId)` → `ShopResult("plant", …)`; refreshes CropService attributes |
| CropService | `src/server/Crops/CropService.luau` | new attributes `BaitsUnlocked`, `BaitIcon`, `PlantsOwned`, `PlantsPlanted`; `refresh(player)` |
| Shop panel | `src/client/UI/RodShopPanel.luau` | “SHOP” with **Rods / Plants** tabs (LB/RB), Plant Shop stall prompt opens Plants |
| HUD | `src/client/UI/Hud.luau` | bait line is a button: tap → next unlocked bait (`EquipBait`); Plant card shows the waiting plant's icon |
| Config | `Config/Catalog/Gear.luau` | bait plants have an `icon` (emoji) |

## V7 · B3 training station (2026-12-02)
| Piece | Path | Notes |
|---|---|---|
| Training (pure) | `src/shared/Core/Training.luau` | start, settle (whole 1 s ticks, max 3 per settlement, band re-read every tick), gainPerTick = `RangeCurve.trainGain(band, rod, station)`, buyStation (earned cash, upgrade only), info (gain, station, next biome, remaining, progress), sanitize. Tested in `tests/Training.spec.luau` |
| TrainingService | `src/server/Training/TrainingService.luau` | `StartTraining` (own circle, not casting), `StopTraining`, `BuyStation(tier)` (settles first) → `TrainingResult`; `TrainingUpdate(gain, ticks)` per payout; stops when leaving the circle, on respawn/death/leave; attributes `Training`, `StationTier`, `TrainInfo` (JSON); recolours the station pad per tier |
| TrainingController | `src/client/Training/TrainingController.luau` | Train/Leave prompt on your pad, Folk Stud “TRAINING” panel (Range, +Range/cast, station ×mult, progress bar to the next biome, Upgrade, Leave; B/Esc leaves), carrot arc to the practice target + floating “+N Range” |
| World | `WorldBuilder` | `Plot_n/PracticeTarget` (post + square rings) in front of the station pad |
| Exclusion | `CastService` / `TrainingService` | attributes `Casting` / `Training`: can't cast while training or train while casting |
| Catchability glow | `client/Cast/CastController.luau` | client runs the server's pure `Catch.eligibility` (Range attribute + `BaitTier`): pointer/selection glows gold if catchable, **red with the lock reason** if not; tapping a locked animal glows red + toast, no cast sent |
| Display | `Config/Wildlife.WILD_DISPLAY_SCALE = 1.5`, `FEED_RADIUS 5`, `FEED_MAX_HEIGHT 11`; `CastCamera` 24 up / 9 back | bigger wild animals, closer top-down camera |
**Save v5:** `station` (1).

## V7 · B4 cow, lane, pen upgrades (2026-12-02)
- **Cow model:** `src/shared/Voxel/Models/CowData.luau` + `CowClips.luau` (generated by the stud-voxel pack from `assets/source/animals/meadow/cow.py`), registered in `Voxel/Registry` (`cow`: height 3.6, Idle / Walk / Moo / Graze).
- **Tools:** `tools/showcase_render.py` (headless Blender: grey studio showcase from an exported `.blend`) and `tools/showcase_sheet.py` (Pillow sheet). Recipe in [[Animal Blueprint]].
- **Lane (D-041):** `Config/World` `BAND_TOP = -16` (sunken lane), `BAND_LENGTH = 64`, `LANE_WALL_HEIGHT = 19`, `DENS_PER_SIDE`, `DEN_DEPTH/HEIGHT/WIDTH`; `Config/Wildlife` `PER_BAND {4,3}`, `NEAR_CLEAR`, `LIFETIME_MIN/MAX` (replaced by crossings, see below), `DEN_SPEED`. Pure `Core/MapLayout.wildArea(band, index, inset, nearClear)` and `.dens(band, area, perSide)` (shared by `WorldBuilder` visuals and `WildlifeService`); pure `Core/Wander.toward/arrived/nearest`. `WorldBuilder`: `LaneCliff` strata, per-band `Shoulder` slabs, `DenHole`/`DenLintel`/`DenPost`/`DenMound`, lower range markers.
- **Wildlife lifecycle:** `Wild.leaveAt`; states `wander` → `leaving` (walking into the nearest burrow) → removed + respawn; spawns walk out of a random burrow. Node attribute `State` may now be `"leaving"`.
- **Rarity tag (client):** `CastController` BillboardGui `RarityTag` (species name + grade-scale rarity of its bait tier) on the hovered animal and on the cast target.
- **First catch:** `Catch.new` optional dep `QualityConfig` enables the `FIRST_CATCH_ONE_IN` redraw (server passes it; the client's eligibility-only copy does not).
- **Pen upgrades:** `Core/Habitat.capacityPrice/upgradeCapacity` (dep `Economy`), `Config/Economy.CAPACITY_PRICES`. Remote `UpgradeCapacity` (C→S, no args; rate limit 2 burst / 1 per s; result via `HabitatResult` action `"capacity"`). `ProximityPrompt` `UpgradePen` on each plot's `CapacityPad` (owner only). Player attribute `CapacityPrice` (next price, `""` at max). No save-schema change (existing `capacity`).

## V7 · Canyon lane, crossing animals, atmosphere, simple HUD (2026-12-02, D-045)
- **Wildlife:** `Config/Wildlife` `CROSS_STEPS`, `CROSS_SPEED_MIN/MAX`, `CROSS_PAUSE_MIN/MAX`, `DEN_SPEED`, `VOXEL_ONLY` (replaces `LIFETIME_MIN/MAX`); pure `Core/Wander.crossRoute(rng, fromX, toX, area, steps)`. `WildlifeService` keeps a `route` per animal (waypoints, last = exit burrow on the far side); state `leaving` on the last leg; spawn pool filtered by `Voxel/Registry` when `VOXEL_ONLY`.
- **WildView:** voxel models get a `Hitbox` Part (Transparency 1, `CanQuery = true`, WeldConstraint to the root) so `CastController.wildIdAt` hits them (B-006).
- **WorldBuilder:** `canyonWall` (per band and side: `CanyonFace` checker blocks, `CanyonBody`, `CanyonTop` checker tiles, `CanyonRim` + `CanyonRimCap`, decor, trees) replaces `themedWall` and the `Shoulder` slabs; `HubGround` is a green checker at `PLAZA_TOP` (plaza path tiles removed); hub front walls replaced by `HubFrontBarrier` (invisible); `CapacityBoard` model (`UpgradeBoard` panel holds the ProximityPrompt, labels `PenText` / `PriceText` updated by `HabitatService.publish`); plot fences orange.
- **Atmosphere** (`src/server/World/Atmosphere.luau`, called after `WorldBuilder.build()`): searches `ClockTime`/`GeographicLatitude` for `Config/World.SUN.ELEVATION` toward +Z; Sky (`SunAngularSize`), Atmosphere, Bloom, SunRays in `Lighting` (reuses existing instances of each class).
- **Camera:** `Tuning.Camera.MAX_ZOOM` applied to `StarterPlayer` and every Player in `Main.server.luau`.
- **Hud:** left `LeftMenu` (Shop, Index); `Pets` square on the right (opens BagPanel); `RangeRow` with the `Settings` small gear button.

## V7 · Dice-driven chances, carry home, auras, Advent Calendar (2026-12-02, D-048, D-049)
- **Traits** (`Core/Traits`): `luckX(luck)`, `sizeTails(x)`, `mutationChance(x)`, `chances(x, lucky?)` → `{ sizes, flags, none }`, `average(diceValueLists)` (exact average over every roll, equal products merged), `roll(rng, luck, lucky?)`, `benchmark`, `variantBadge`. Config: `Quality.SIZES` (7, `mult`/`cash`/`scale`), `SIZE_ANCHORS`, `FLAGS` (4 exclusive mutations with `share`), `MUTATION_ANCHORS`, `LUCKY`, `VARIANT_PROFILE_X`. `Dice.valueLists(tier)`, `Dice.bestLuck(tier)`.
- **Catch:** `profile.luckySnipes > 0` → Lucky tables, record field `lucky = true`; `apply` spends one (repeat-safe through receipts).
- **Save v6:** `luckySnipes: number` (+ size/flag remap). **Save v7:** `advent = { year, opened, lastDay }`.
- **Remotes:** `DropCarry` (C→S, none; 2 burst / 1 per s), `ClaimAdvent` (C→S, none; 2 / 0.5 per s), `AdventResult` (S→C `ok, reason?, door?, cash?, lucky?`). Client now fires `ReturnToPlot` after the hatch.
- **Player attributes:** `LuckySnipes`; `Carrying`, `CarryName`; `AdventActive`, `AdventOpened`, `AdventReady`, `AdventNextAt`, `AdventNextCash`.
- **Server:** `Habitat/CarryService` (begin/clear/sync; model `CarriedPet` welded to the HumanoidRootPart), `Events/AdventService` (publish every 60 s for the midnight rollover), `RodService.holdRod` (model `HeldRod`, Weld `RodGrip` to RightHand / Right Arm; rebuilt on equip, respawn and `Carrying` change).
- **Shared:** `Config/Products` (Lucky Snipe, `productId = nil`), `Config/Auras` (rods by tier, plants by id; tag `AuraSpin`), `Config/RodLooks`, `Config/Advent`, `Core/Advent` (pure), `Effects/Aura.attach(part, spec, radius, ringAxis?)`, `HeldRodModel.build(tier)`; `CropModels` adds auras to late plants.
- **Client:** `UI/ChancesPanel` (Luck button), `UI/CarryBar`, `UI/AdventPanel` (Advent button + alert), `Effects/AuraSpinner` (rotates tagged ring centres: anchored by CFrame, welded by `AuraWeld.C0`; skips > 160 studs). `DiceRoll` is centre-anchored and scales motion with the dice count.

## B5 · Visitors, inspect, phone pass (2026-12-02, D-050)
- **Remotes:** `VisitPlot` (C→S, `slot: int`; 2 burst / 0.5 per s), `VisitResult` (S→C `ok, reason?, ownerName?`). `ReturnToPlot` / `GoToPlatform` / respawn end a visit.
- **Player attributes:** `Visiting` (owner UserId), `VisitingName`; client-only `Hatching` (LocalPlayer, set by CastController during the hatch + trip home).
- **Plot folder attributes:** `OwnerUserId`, `OwnerName` (existing), `AnimalCount`, `IncomeRate` (new, HabitatService.publish; cleared on release).
- **Resident node attributes:** + `Grade`, `Size`, `Mutation` (flag id or ""), `Rate` (digits $/s).
- **Shared:** `Core/Visit` (pure: `canVisit(owners, plotCount, from, slot)`, `strandedBy(visiting, leaving)`).
- **Client:** `UI/VisitPanel` (window + banner), `UI/InspectCard`, `Scale.safeSize()` and `Scale.fitWindow(uiScale, box, lo, hi)` used by every menu window; Hud left rail `layoutRail()` (1 or 2 columns).

## C1 · DataStore adapter (2026-12-02, D-051)
- `Data/DataStoreAdapter` (`new(storeName)`, `available(storeName)`, `load/save/release` with the Adapter contract). Store `PlayerData_v1`, key `player_<UserId>`, value `{ data: Profile, lease: { token, expiresAt }? }`.
- `Tuning.Data.ADAPTER = "auto" | "memory" | "datastore"`, `STORE_NAME`. Player attribute `DataAdapter` = `datastore` or `memory` (HUD badge).
- `ProfileSchema.storable(value)` guards every save. `Windows.select(obj)` replaces direct `GuiService.SelectedObject` writes (gamepad only).
- Cast: target reserved (state `aiming`) from StartCast; StartCast with a different target during a cast is refused; MoveLure accepted only inside the target's band rect (±1).

## Leaderboard, save v8, polish P2–P4 (2026-12-02, D-055, D-056)
- **Save v8:** `playtime` (seconds, number). `Core/Leaderboard` (pure: `top`, `playtime`, `rarest`) + server `Social/LeaderboardService` (SurfaceGui on the plaza board part `Face`, 5 s refresh). `Config/World.SHOPS`: `shop`, `sell_stall`, `leaderboard` (`kind = "board"`).
- `Config/Hatch` (hatch pacing, egg / animal max scale); `UI/Restyle` + `Theme.Soft`; client `Effects/RodMotion` (`throw()`, `reel()` on the HeldRod `RodGrip` weld), `Effects/RewardPop` (Cash attribute jumps), WildView `bornAt` hop.

## THROW! meter, Target Practice board, music (2026-12-02, D-052 – D-054)
- **Remote `Throw`** (C→S, `clickAt: number` server time; 3 burst / 2 per s). Server clamps the time (`Core/ThrowMeter.clampTime`) and judges the zone. `CastUpdate` events added: `meter` (data = server start time), `thrown` (`{ zone: int, id: string, mult: number }`); `caught` carries `throwMult`.
- CastService `Session` + `thrown`, `meterStart`, `throwMult`; MoveLure ignored and CastFlow not stepped until thrown; TIMEOUT throws as the last zone. `Catch.roll(rng, profile, species, rod, bait, now, throwMult?)`.
- Shared: `Config/ThrowMeter` (PERIOD, ZONES {id, name, halfWidth, mult, color}, MAX_LAG, TIMEOUT), `Core/ThrowMeter` (pure: position, zoneAt, clampTime, judge, timeoutZone; tests `tests/ThrowMeter.spec.luau`). Client `Cast/ThrowMeterUI` (show / press / predict / result / hide); CastController stage `throwing`.
- **Target Practice:** WorldBuilder `upgradeBoard(x, z, parent, opts?)` also builds `TargetBoard` (labels `TierText`, `PriceText`) beside `PracticeTarget`; TrainingService adds ClickDetector `UpgradeTarget` on plot assignment (owner only → `onBuy(station + 1)`) and rewrites the labels in `publish()`.
- **Music:** `Config/Music` (VOLUME, FADE, GAP, CREDIT, TRACKS {name, id, volume}); client `Audio/MusicController` (SoundGroup `Music` in SoundService; `toggle`, `setMuted`, `hasMusic`; player attribute `MusicMuted`). HUD left rail button 6 "Music".

## P5 cutscenes (2026-12-02, D-057)
- Shared: `Config/Hatch` LAUNCH_* (times, heights, sky layers), pure `Core/HatchLaunch` (`plan`, `counterAt`, `heightAt`, `layerAt`; tests `tests/HatchLaunch.spec.luau`).
- Client: `Cast/Cutscene` (letterbox ScreenGui `Cutscene`: bars, caption, counter, tint, stars, flash; `skipControl()`; `path(shots, skipped)`), `Cast/IntroShots` (`laneFlyover`, `firstPen`, `wantsFlyover`, `isPlaying`; started from Main), `EggHatch:launch(duration, height, altitude, onStep)` + `land()`, `CastCamera.look(from, at, instant?)`. WorldHatch runs the launch between the build-up and the burst; CastController triggers the fly-over and ignores input while an intro shot plays.

## P6 world look (2026-12-02, D-058)
- Shared: `Config/Decor` (STYLE_KINDS, lane clump counts, plaza lantern spacing, GRADE, CLOUDS), pure `Core/Scatter` (`clusters(rng, area, opts)`, `along(a, b, step, inset, skip)`, `inside`; tests `tests/Scatter.spec.luau`).
- Server: `World/Decor` (`lane(layout, parent)` → `World/LaneDecor/BandNN/Decor_<kind>` models; `plaza(layout, parent)` → `World/PlazaDecor` lanterns, bunting, flower boxes, benches), called at the end of `WorldBuilder.build`. `Atmosphere.apply` adds `ColorCorrectionEffect` "WarmGrade" and Terrain `Clouds`.

## C2 durable catches + video extras (2026-12-02, D-059 – D-062)
- **Save v9:** `unseen { string }` (≤ 10 animal ids, ≤ 20 chars each) and `indexClaimed { [biomeId]: true }`; migration `[8]` no-op, `repair` fills and cleans both. `Catch.apply` appends to `unseen`; `Catch.ack(profile, id | "all")`.
- **DataService:** `saveSoon(player)` (`Tuning.Data.CATCH_SAVE_DELAY` 2 s, `SAVE_MIN_GAP` 15 s), `beforeRelease(callback)` (runs before the leave save and in BindToClose). CastService commits an eating cast with `leaving = true` from both `beforeRelease` and its own `PlayerRemoving`.
- **Remotes:** `AckCatch` (C→S `animalId | "all"`; 6 burst / 2 per s), `ClaimIndexReward` (C→S `biomeId: string`; 3 / 0.5 per s), `IndexRewardResult` (S→C `ok, reason?, biomeId?, cash?, lucky?`).
- **Attributes:** `UnseenJson` (list of `{id, n, g, sz, f}` at load), `IndexClaimed` (comma list), `IndexReady` (int).
- **Shared:** pure `Core/IndexRewards` (`progress`, `state`, `rewardFor`, `readyCount`, `claim`; tests `tests/IndexRewards.spec.luau`), `Config/IndexRewards`, `Tuning.Trail`.
- **Server:** `Habitat/IndexRewardService` (started after CarryService; refreshes on the `IndexList` attribute), RodService `setTrail` (Trail `RunTrail` + attachments on HumanoidRootPart).
- **Client:** `UI/MissedCard`, `UI/PenFullBar` (both started from Main), IndexPanel reward button, Hud Index badge; CastController fires `AckCatch(id)` after each hatch.

## C3 selling (2026-12-02, D-063)
- **Shared:** pure `Core/Sell` (`priceOf`, `valuable`, `sell(profile, id, confirmed)`, `sellAllPlan(profile, keepId?)`, `sellAll`, `setFavorite`; tests `tests/Sell.spec.luau`); `Economy.SELL_SECONDS` 60, `SELL_MIN` "5".
- **Remotes:** `SellAnimal` (C→S `animalId, confirmed?`; 6 burst / 3 per s), `SellAll` (C→S `confirmed: true`; 2 / 0.5 per s), `SetFavorite` (C→S `animalId, on`; 6 / 3 per s). Results via `HabitatResult` actions `sell` (reason `"confirm"` = ask first), `sellall`, `favorite`.
- **Server:** HabitatService handlers (`sellOne`, `sellAll`, `setFavorite`); sales save soon and `CarryService.sync`. `AnimalsJson` entries gain `fv` (favourite), `vl` (valuable), `v` (sell price).
- **Client:** `UI/ConfirmDialog` (reusable yes / no card, `blocking()` so one B press closes only the dialog), BagPanel Sell / ♥ / SELL ALL and the Sell Stall ProximityPrompt (`Plaza/sell_stall/Counter`), `UI/BagFullBar` (started from Main).
- No save version change (`favorite` in records since v3).

## C4 Index (2026-12-02, D-064)
- **Save v10:** `indexLog { [speciesId]: { n: int, s: {[sizeId]=true}, f: {[flagId]=true}, b: { sz, f?, o }?, nw: true? } }`, `indexLogBackfill: boolean` (migration `[9]` sets true; repair cleans entries).
- **Shared:** pure `Core/IndexLog` (`record`, `backfill`, `markViewed`, `newCount`, `variantsFound`, `variantsPerSpecies`; tests `tests/IndexLog.spec.luau`); `Catch.new` takes optional `IndexLog` and records inside `apply`; `Config/IndexClues`.
- **Server:** IndexRewardService also backfills on load, publishes `IndexLogJson` ({ id: { n, s: [..], f: [..], b, nw } }) and `IndexNew`, handles `IndexViewed`, and exposes `refresh(player)` (CastService calls it after each catch).
- **Remote:** `IndexViewed` (C→S `biomeId: string`; 4 burst / 1 per s).
- **Client:** IndexPanel rewritten (tabs, NEW stickers, variant rows, odds via `Traits.average(Dice.valueLists(RodTier))`, clues, totals; window 960 × 680); Hud Index badge also on `IndexNew`.
