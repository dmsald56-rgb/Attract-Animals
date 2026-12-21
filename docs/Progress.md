# Progress Log — Attract an Animal

> **Build Log** (see D-005). Newest first. Each entry: dated changes, files touched, tests actually run, manual tests pending, next playable milestone. Record proposed ideas as proposed.

## 2026-12-01 — M1.4 Clue + tutorial polish (completes the M1 build)
**Done**
- `TutorialFlow` (pure): steps `plant_bush → watch_berries → place_grass → follow_rabbit → inspect_hollow → hollow_clue`, advanced only from real facts (never backwards, skips what already happened, unknown step restarts and fast-forwards), clue = short sentence + icon + Show me target, explicit hint after 45 s stuck on the grass step, “needs a free patch of ground” when the rabbit can't dig.
- `TutorialService`: 1×/s evaluation per player, step saved in `profile.tutorial`, clue published as attributes, `ClueAction` (dismiss/resume/showme) and `Inspect` remotes (rate-limited), Show me targets: valid bush spot, the bush, woodland edge behind it, valid grass cells beside the bush, the rabbit, a 2×2 area to clear, the hollow. `EcologyService.getRabbitCell`.
- Client `ClueController`: clue card on the left edge (28% down: below PC chat, above the phone thumbstick), Show me + Hide, “Clue” button to resume, nudge animation on a new objective (off with reduced motion), pulsing paper markers + ▼ arrow on Show me cells, field-guide stamp card (“Field guide · Bramble Rabbit · SEEN/RESIDENT”, tilted ink stamp) at top centre on journal changes during play.
- Inspect: tapping/clicking the hollow shows “This dip could hold water.” above it and completes the inspect step (owner only; visitors just read the note).
- Phone layout review (by reasoning, not on a device): coins top centre; TEST DATA top right; clue card left edge 28%; stamp top centre under coins; Home right edge 42%; tray bottom centre; inspect/Show me in world. Moved the stamp off the right edge (it could overlap Home on a 375 px tall screen) and the card off the top-left (PC chat window).
- Architecture §12 Studio-only setup path written from the sourcemap. First Playable checklist updated with verified rows and new rows 13–15.

**Files touched:** `src/server/Tutorial/{TutorialFlow, TutorialService}.luau`, `src/server/{Main.server, Ecology/EcologyService, Dev/TestRunner}.luau`, `src/shared/{Config/Features, Config/Tuning, Net/Remotes}.luau`, `src/client/{Main.client, Tutorial/ClueController, Placement/PlacementController}.luau`, `tests/TutorialFlow.spec.luau`, `tools/run-tests.luau`, docs.

**Tests actually run (automated):** Lune **93 passed, 0 failed** (new: 9 TutorialFlow incl. ≤ 8-word check on every clue); compile check 54 files, 0 errors; `rojo build` OK. **No Studio run by Claude.**

**Manual tests pending (owner, Studio) — M1 sign-off:** [[First Playable]] rows 1, 4, 5 (stamp), 6, 8, 9, 11, 13, 14, 15:
1. Fresh Play: card on the left reads 🌱 “Plant a berry bush”; **Show me** pulses the soil patch with an arrow. Plant → card changes to “Wait for the berries to ripen” → “Something stirs at the woodland edge” (Show me marks the strip behind the fence).
2. Rabbit arrives → stamp “Bramble Rabbit · SEEN”; card “It keeps looking for cover”; Show me marks the free cells beside the bush. Put the grass far away first (row 4: no payout), wait 45 s → hint becomes “Put the grass tuft right beside the bush”.
3. Move the grass beside the bush → stamp RESIDENT, +20 coins; card “Follow the rabbit” (Show me marks the rabbit).
4. Hollow dug → card “Look at what the rabbit dug”; tap/click the hollow → note “This dip could hold water.” → card “This dip could hold water”.
5. **Hide** → small “Clue” button; tap it → card back.
6. Row 6: move the bush while the rabbit visits. Row 8 (optional): fill the middle with items before it digs → card “The rabbit needs a free patch of ground”, Show me marks an area to clear.
7. Row 9: Local Server, 2 players: B sees A's rabbit and hollow; B's coins stay 0. Row 14: leave and rejoin in the same session → same clue.
8. Phone emulator (landscape): card, tray, Home and stamp don't overlap each other, the top bar, the thumbstick or the jump button.

**Next:** after the M1 sign-off, tag `m1` and start M2.1 (water pail offer at the plot sign, pour, pond).

## 2026-12-01 — M1.3 owner playtest: passed
**Owner result:** “it works as intended”. Output log (Studio, memory adapter), consistent with D-013 and the simulated timeline:
- 22:47:44 plot 1 assigned; starter bush + grass granted; all client modules ready.
- 22:48:16 rabbit peeks → 22:48:21 Seen → (no cover) leaves → 22:49:09 peeks again (second chance).
- 22:49:30 settled → `+20 … -> 20`.
- 22:49:48 hollow dug at 5,5 → reed granted.
- Only warning: N-001 (`rbxassetid://203785492`, not from project code).
**Verified live:** checklist rows 1, 3, 4/5 (settle once), 7 (dig). **Not individually reported:** rows 6, 8 (edits mid-visit / crowded plot — covered by Lune scenarios), 9 (two players), 11, 12 (phone, muted). Revisit in the M1 complete check (M1.4).

## 2026-12-01 — M1.3 Rabbit encounter
**M1.2 status:** owner reported the M1.2 Studio checks “worked perfectly fine”.

**Done**
- Pure: `Reachability.path` (BFS shortest path), `Config/Features` (hollow), `Ecology/Predicates` (ripe reachable bushes, grass beside, entry/exit paths, dig spot choice), `Economy/Ledger` (one-time grants, spends, last-50 log), `Ecology/RabbitBrain` (arrive → peek → approach → visit → settle → twitch → dig; leave/return; resident persistence). `PlacementRules` now treats features as occupied.
- Server: `EcologyService` (4 Hz brain step, events → journal, +20 once, hollow feature, reed grant, attribute replication), `EconomyService`, `PlacementService` features (`addFeature`, `grantItem`, `getSnapshot`, `onActivated/onDeactivated`), hollow model (sunken dark disc + soil lip).
- Client: `RabbitModel` (pear body, upright + folded leaf ears with coral tips, white tail) and `AnimalView` (one render loop: hop arcs, peek in shaking grass, eat bob, ear twitch, dig rock + soil specks, double tail bob, reduced-motion and distance LOD). Placement preview respects the hollow.
- Simulated timeline (bush ripe at 20 s, grass placed at 30 s): peek 20.0 s → at the bush 24.8 s (Seen) → settled 31.5 s (+20) → twitch 43.5 s → hollow at cell 5,5 at 50.0 s.
- D-013 recorded; B-004 (rabbit clips the back fence rails) deferred.

**Files touched:** `src/shared/{Reachability, PlacementRules, ItemModels, Config/Features, Config/Tuning, Ecology/Predicates}.luau`, `src/server/{Main.server, Data/ProfileSchema, Placement/PlacementService, World/WorldBuilder, Dev/TestRunner, Ecology/EcologyService, Ecology/RabbitBrain, Economy/EconomyService, Economy/Ledger}.luau`, `src/client/{Main.client, Placement/PlacementController, Animals/AnimalView, Animals/RabbitModel}.luau`, `tests/{Predicates, RabbitBrain, Ledger}.spec.luau` + additions to Reachability/PlacementRules specs, `tools/run-tests.luau`, docs.

**Tests actually run (automated):** Lune **84 passed, 0 failed** (new: 12 RabbitBrain, 7 Predicates, 4 Ledger, 2 Reachability.path, 1 PlacementRules features); compile check 50 files, 0 errors; `rojo build` OK. **No Studio run by Claude.**

**Manual tests pending (owner, Studio)** — [[First Playable]] checklist #3–#9, #12:
1. Plant the bush (patch near-left). ~20 s later the tall grass behind your back fence shakes and ears peek out; the rabbit hops to **your** bush and eats. Output: `[EcologyService] … saw the Bramble Rabbit`.
2. Bush alone: it grazes, leaves after ~30 s, returns ~15 s later.
3. Grass far away: still only visits. Move the grass **beside** the bush: it hops into the grass; coins go **0 → 20** once.
4. ~12 s later its folded ear twitches toward a spot, it hops there, digs (soil specks), and a dark hollow with a soil lip appears in the middle of the plot. The tray now offers a **Reed (1)**.
5. Try placing something on the hollow → “Something is already there”.
6. Move the bush mid-visit → the rabbit follows it. Put the grass away after it settled → it waits by the woodland edge; place grass again → it returns.
7. Two players (local server): player B sees A's rabbit and hollow; B's coins stay 0.
8. Leave and rejoin in the same local server session (memory data): the rabbit hops back to its grass; no second +20; hollow still there.
9. Phone emulator with sound off: the peek (grass shaking) and dig are noticeable.

**Next:** M1.4 Clue + tutorial polish (pinned clue, Show me, journal stamps, inspect the hollow).

## 2026-12-01 — M1.2 Placement
**M1.1 status:** playtest #2 log showed plot assignment, arrival at the gate and `Hud ready`; kiosk flicker fixed (`31d09ae`). Owner then said “continue Attract an Animal” without reporting further issues, so M1.1 is treated as done. HUD visibility (B-001) was not explicitly confirmed.

**Done**
- Pure modules: `Reachability` (flood fill + footprint touch), `PlacementRules` (bounds, overlap, gate, rotation, player + animal reachability with readable reasons), `BushGrowth` (sprout → young → full, ripe at 20 s).
- `ItemModels`: primitive berry bush (soil mound, 3 poses, 9 berries green → coral when ripe, invisible collider), grass tuft, reed; ghost styling; `cframeFor`.
- Server: `PlacementService` (starter grants once, saved-placement re-validation, place/move/store handlers with Guard + rate limits, `PlacementResult` replies, inventory attributes), `SimulationService` (shared 4 Hz tick; bush growth), `PlotService.onAssigned/onReleased`.
- Client: `Tray` (bottom-centre tool tray, hint, reason flash), `Scale` helper, `PlacementController` (touch tap→preview→Confirm, mouse follow + click, R/Esc, grid lines, footprint plate valid/invalid + reason billboard, select own item → Move / Rotate / Put away / Close).
- Decision D-012 (placement rules) recorded.

**Files touched:** `src/shared/{Reachability, PlacementRules, BushGrowth, ItemModels, Config/Items, Config/Tuning, Net/Remotes}.luau`, `src/server/{Main.server, Placement/PlacementService, Sim/SimulationService, Plots/PlotService, Dev/TestRunner}.luau`, `src/client/{Main.client, Placement/PlacementController, UI/Tray, UI/Scale}.luau`, `tests/{Reachability, PlacementRules, BushGrowth}.spec.luau`, `tools/run-tests.luau`, docs.

**Tests actually run (automated):** Lune **58 passed, 0 failed** (new: 10 PlacementRules, 4 Reachability, 4 BushGrowth); compile check 39 files, 0 errors; `rojo build` OK. **No Studio run by Claude.**

**Manual tests pending (owner, Studio)** — [[First Playable]] checklist #2, #10, #11:
1. Play: tray at the bottom shows **Berry bush (1)** and **Grass tuft (1)**; hint “Pick something to plant”.
2. Mouse: pick Berry bush → grid lines + see-through bush follow the cursor; over the soil patch the plate is light; click → bush appears as a soil mound, opens in ~2.4 s, green berries turn coral after ~20 s.
3. Invalid spots: on the gate cells → dark plate + “Keep the gate clear”; over another item → “Something is already there”.
4. Click your bush → outline + **Move / Put away / Close**; Move it elsewhere; Put away returns it to the tray (count back to 1).
5. Grass tuft: **R** rotates; place it beside the bush.
6. Spam-click Confirm/click quickly with one item left → only one item is placed.
7. Phone emulator (landscape): tap Berry bush → tap a cell → **Confirm**; the tray stays clear of the thumbstick and jump button.
8. Copy any red Output lines and the `[PlacementService]` lines.

**Next:** M1.3 Rabbit encounter.

## 2026-12-01 — M1.1 playtest #1 fixes
**Owner playtest result:** world visible (trail, kiosk, fences, trees); **no HUD**; spawned at the template SpawnLocation, not the plot gate; ground shimmer when moving the camera; warning `rbxassetid://203785492 ... Asset type does not match (x2)`.
**Changes:** see [[Bugs]] B-001–B-003, N-001. Files: `src/server/World/WorldBuilder.luau`, `src/server/Plots/PlotService.luau`, `src/server/Main.server.luau`, `src/client/Main.client.luau`, `docs/Bugs.md`.
**Tests run:** Lune 40/40, compile check 27 files 0 errors, `rojo build` OK. No Studio run by Claude.
**Manual retest pending:** Play and copy every Output line starting with `[Attract an Animal]`, `[WorldBuilder]`, `[PlotService]`, `[DataService]`, `[Client]`, plus any red lines.

## 2026-12-01 — M1.1 Framework + world
**Done**
- Owner approved the M1 plan (D-006, D-007, D-008, D-009) and Lune (D-011). Installed Lune 0.11.2 via Aftman.
- Graybox world generated from code: bending trail, ranger kiosk + visitor spawn, 4 raised plots (soil bank edge, grass top, starter patch near-left of the gate, split-rail fence with 2-cell gate, gate steps + path, plot sign), woodland entry strip with tall grass behind each plot, leaf-mass trees (3–5 masses).
- Plot assignment on join (synchronous, no shared plots), spawn just inside own gate facing the patch, sign shows owner, release on leave; full server → visitor at the kiosk.
- Data: `ProfileSchema` v1 (migrate/repair/newer/corrupt), `MemoryAdapter` with lease + fenced saves + release, `DataService` (ready/locked/failed, autosave 60 s < lease 300 s, BindToClose, never writes defaults over stored data).
- Net: `Remotes` list, `NetService` with per-player token-bucket limits, `Guard` validators. Live remote: `ReturnToPlot`.
- HUD stub: coins (shape + number + word), TEST DATA badge, status line (loading/save problems/visitor), Home button; inside the safe area.
- Rojo mapping added: `tests/` → `ServerStorage.Tests`.

**Files touched:** `aftman.toml`, `default.project.json`, `src/shared/{Grid, PlotSlots, Config/Items, Config/Palette, Config/Tuning, Net/Remotes}.luau`, `src/server/{Main.server, Data/*, Net/*, Plots/PlotService, World/WorldBuilder, Dev/TestRunner}.luau`, `src/client/{Main.client, UI/Hud, UI/Theme}.luau`, `tests/*`, `tools/run-tests.luau`, docs.

**Tests actually run (automated, by Claude)**
- `lune run tools/run-tests` → **40 passed, 0 failed** (Grid, PlotSlots, ProfileSchema, MemoryAdapter, Guard); runner verified to report a deliberate failure.
- All 26 `.luau` files compile (Lune Luau compiler) → 0 syntax errors.
- `rojo build` succeeds; Explorer tree checked via `rojo sourcemap` (see [[Architecture]]).
- **Not run:** any Studio playtest (Claude cannot run Studio).

**Manual tests pending (owner, Studio)**
1. `rojo serve` → Connect → Play: Output shows `[Attract an Animal] Server ready - 4 plots, data adapter: TEST DATA (memory…)`; you stand just inside your gate facing the soil patch (near-left) and the woodland; sign reads “<you>'s habitat”; HUD shows `0 coins` and `TEST DATA`.
2. Walk out of the gate to the trail, press **Home** → you return to your gate.
3. Test tab → Clients and Servers → Local Server, 2 players → each client is in a different plot; both signs show names.
4. Optional: in Edit mode select Workspace, add attribute `RunTests` (boolean, true) → Play → Output shows `Tests: 40 passed, 0 failed`.
5. Phone emulator (landscape): coins and Home button clear of the top bar, thumbstick and jump button.

**Next:** M1.2 Placement (starter grants, grid placement with touch/mouse, berry bush growth).

**Open questions**
- `src/shared/Hello.luau` is the Rojo template placeholder; delete it? (needs owner OK).
- Server max players should be 4 in Experience Settings when published (owner step, later).

## 2026-12-01 — Master prompt received; M1 plan (no gameplay code)
**Done**
- Master prompt saved as [[Master Prompt (M1 brief)]]. Read CLAUDE.md and all docs.
- Consulted LihFolk vault: *Case Study - Grow a Garden*, *Grid Placement and Player Building Systems*, *Session Locking and Profile Libraries*, *DataStore Fundamentals* (Studio access), *Wildlife and Ambient Creature AI*, *Tycoon Plots and Droppers End to End*, *Onboarding and FTUE*, *Responsive UI for Phone Tablet Console and PC*, *Accessibility*, *Automated Testing with TestEZ and Jest-Lua*.
- Wrote [[GameDesign]] (full concept), [[Art Direction]], [[First Playable]], [[Architecture]] (planned), [[Roadmap]] (M1.1–M1.4 + requirements), [[Asset Registry]] (exact LihFolk rows + missing assets), [[Decisions]] D-005–D-011. Hub renamed to [[Attract an Animal]]; links converted to wikilinks.

**Files touched:** `docs/*` only. **Tests run:** none (docs session). **Manual tests pending:** none.

**Next**
- Owner approves the plan (and Lune, R1) → M1.1 Framework + world.

**Open questions for the owner**
- Approve D-006 (defer rule), D-007 (in-house data), D-011 (Lune).

## 2026-12-01 — Final readiness check (M0 complete)
**Verified**
- Rojo 7.7.1 builds; tree: `ReplicatedStorage.Shared` (Folder) › `Hello`; `ServerScriptService.Server` (Folder) › `Main` Script; `StarterPlayerScripts.Client` (Folder) › `Main` LocalScript. No `init.*` files (D-003 done).
- LihFolk plugin 2.5.0 enabled; `vault.py` search works via `py`.
- `LIHFOLK_ASSETS` set; asset catalogues readable (815 models, 204 materials, 48 skies, 9 animations, 3 VFX); sample GLBs and previews present.
- `CLAUDE.md` and all docs reviewed and consistent.

**Done**
- `docs/` set up as an Obsidian vault: added [[Attract an Animal]], converted note references to links, git-ignored `.obsidian/` and `.trash/` (D-004).

**Next**
- Receive the master prompt → fill [[GameDesign]], update [[Roadmap]] and [[Architecture]], then start M2 after owner approval.

**Non-blocking notes**
- `python` alias still opens the Store stub; `py` works (see below).
- The asset pack lives in OneDrive; if OneDrive frees up space ("online-only" files), imports need a connection. Optionally mark that folder "Always keep on this device".
- Git shows LF→CRLF warnings on Windows; harmless.

## 2026-12-01 — Python and vault tools verified
**Done**
- Python 3.12.10 installed by the owner; `py` launcher resolves to it.
- Verified LihFolk `vault.py` search, `--sections`, `--read`, `--api`, and `eval.py` (test split hit@3 93%, matching the vault README).
- Updated `CLAUDE.md` with the `py` commands.

**Known issue (owner's machine setting)**
- System PATH lists `%LOCALAPPDATA%\Microsoft\WindowsApps` before the user PATH, so `python` opens the Microsoft Store stub in new shells. Fix: Settings → Apps → Advanced app settings → App execution aliases → turn off `python.exe` and `python3.exe`. Until then, use `py`.

## 2026-12-01 — D-003: Server/Client folders
**Done**
- Renamed `src/server/init.server.luau` → `Main.server.luau` and `src/client/init.client.luau` → `Main.client.luau` (owner-approved).
- Verified with `rojo build`: `Server` and `Client` are now Folders containing `Main`.
- Updated [[Architecture]], [[Decisions]] (D-003 approved), `CLAUDE.md`.

**Next**
- Owner provides the master game prompt.

**Note**
- If `rojo serve` was running during the rename, reconnect the Studio plugin once and check that the old `Server`/`Client` Scripts were replaced by Folders.

## 2026-12-01 — Project foundation (M0)
**Done**
- Confirmed Rojo 7.7.1 sync to Studio with a temporary `RojoTest.server.luau`; removed it afterwards.
- Added `CLAUDE.md` with the permanent development rules.
- Created `docs/` (GameDesign, Architecture, Roadmap, Progress, AssetList, Decisions, Bugs).
- Surveyed the LihFolk Asset Pack for habitat assets (see [[Asset Registry]]).
- First Git checkpoint commit.

**Next**
- Owner provides the master game prompt → fill in [[GameDesign]], then plan M2.

**Open questions**
- ~~Whether to rename the init scripts~~ → resolved, D-003 approved.
- Where animals, bushes, flowers and broadleaf trees will come from (not in the LihFolk pack).

## 2026-12-02 — Stud voxel + Folk Stud UI skills installed; V6 brief recorded
**Runnable milestone:** unchanged (M1.4). No gameplay code touched.
**Done**
- Inspected both packages (SKILL/INSTALL/BRIEF, all scripts). No network calls; scripts only drive Blender, Pillow/numpy, optional ffmpeg. Neither skill was installed before.
- Installed: `~/.claude/skills/lihfolk-stud-voxel` (262 files) and `~/.claude/skills/folk-stud-ui` (17 files). Both appear in Claude Code's skill list.
- Recorded [[Master Prompt V6]]; CLAUDE.md, [[Decisions]] D-015/D-016, [[Asset Registry]] licensing table, hub updated.
**Verified (automated/static)**
- Rojo 7.7.1 ✅ · Python 3.12 via `py` ✅ · Blender 5.3 (Store) headless via `blender-launcher.exe` ✅ (wrote version 5.3.0 from `--python-expr`) · Blender running with MCP add-on listening on port 9876 ✅ · `blender` MCP configured in Claude Code (`uvx mcp-for-blender`) but its tools are not loaded in this desktop session ◐ · Roblox Studio installed; Studio MCP (`%LOCALAPPDATA%\Roblox\mcp.bat`) exists but is **not configured** in Claude Code ◐.
**Missing**
- `numpy` + `Pillow` for `py` (needed by voxel sheets/tracing and UI background tool) — awaiting owner OK to `py -m pip install numpy pillow`.
- Skill test render (`props_brick.py -- render Oak`) not run: needs the above, and the skill's `run*.ps1` look for Blender in Program Files (use `BLENDER_EXE` = the launcher; logs are not captured).
- ffmpeg (video mode only), FOLK Icon Pack (optional).
**Next:** V6 gap analysis + milestone plan for owner approval.
- **Follow-up (same day):** owner approved; installed `numpy` 2.5.5 + `Pillow` 13.0.0 (`py -m pip install --user`). Skill test passed: `props_brick.py -- render Oak` via `blender-launcher.exe` wrote `Oak_rig.glb`, `Oak_rig.json`, `Oak_tex.png`, `Oak_rigrest.png`, `Oak_posed.png` in ~6 s; render inspected, correct studded oak.

## 2026-12-02 — V6 approved: conflicts resolved, vault audit, asset registry, V6 plan
**Runnable milestone:** unchanged (M1.4 prototype, now retiring). No gameplay code touched.
**Done**
- Owner approved [[Master Prompt V6]] + stud-voxel look → D-017 (resolves D-015, D-016). Superseded notes moved to `docs/Archive/` with banners (nothing deleted).
- New/rewritten: [[GameDesign]] (V6 summary), [[Art Direction]] (stud voxel), [[First Playable]] (Milestone A), [[Roadmap]] (V6 plan, reuse map, risks), [[Asset Registry]], hub; D-018 vault-first workflow, D-019 profile migration scope; CLAUDE.md permanent asset-priority rule.
- Vault audit (files opened, not just notes): owner vault `000 Home`, rigs (Quadruped_Wolf, Bird_Winged, Serpent_Chain, Spider_8Leg .blend/.fbx/.glb), section-45 renders, `skills/lihfolk-systems` + `lihfolk-ui` code, Asset Pack catalogues (815 models all gate-pass; Nature sheet inspected = faceted low-poly, wrong style), skies/materials/animations/VFX lists, both licences; VOX previews (Bunny, Props) = target style.
**Verified**
- Blender MCP: add-on on port 9876 answered `get_scene_info` (scene: Cube, Light, Camera) ✅. MCP tools are not loaded in the desktop session.
- VOX test render (Oak) ✅ (earlier today). numpy/Pillow ✅. Rojo/Lune/Python ✅ (see checks below).
- Roblox Studio installed; Studio MCP present but not configured for Claude Code ◐.
- Owner reference screenshots: not found in the project → pending (`docs/References/`).
**Next:** owner approves the V6 plan → A1 · Pure core.

## 2026-12-02 — A1 · Pure core (V6)
**Runnable milestone:** no Studio change (M1 prototype still runs). A1 is logic only.
**Files:** new `src/shared/Core/{BigNum,NumberFormat,Dice,Quality,Traits,Income,RangeCurve}.luau`, `src/shared/Config/{Quality,Economy}.luau`, `src/shared/Config/Catalog/{Biomes,Species,Gear}.luau`; specs `tests/{BigNum,NumberFormat,Catalog,Dice,Quality,Traits,Income,RangeCurve}.spec.luau`; runners `tools/run-tests.luau`, `src/server/Dev/TestRunner.luau`. Docs: Architecture, Decisions D-020, First Playable, Roadmap, hub.
**Tests actually run:** `lune run tools/run-tests` → 132 passed, 0 failed (39 new). `lune run tools/compile-check src tests tools` → 74 files, 0 errors. `rojo build` → OK.
**Checked against the brief:** dice for all 16 tiers; odds rows = 100 %; Divine late with tier 16 = 1 − 0.96^16; Legendary-by-6 and Divine-on-12 guarantees; trait stacking; Shiny+Diamond = 1.2 %; variant badges; $480/s and $1,920/s; display 999.99K / 1M / 4.99Qd / 1,000No; first Meadow catch +20 Range; 6 catches to Woodland; reference route within 1,120–1,134 catches; starter rod within ±15 of 1,494; Range cap 1No.
**Manual checks pending:** none for A1 (optional: Workspace `RunTests = true` → same specs in Studio).
**Next:** A2 · Six-plot world.

## 2026-12-02 — Renamed to Attract an Animal; A2 · Six-plot world
**Rename (D-021):** game name, hub note (`docs/Attract an Animal.md`), README, `default.project.json` name, server log prefix, all live notes and links. Verbatim briefs keep the old name (V6 has a banner). The project folder on disk is still `Grow a Habitat!` — owner may rename it with every app closed.
**A2 runnable milestone:** V6 graybox world, no gameplay. M1 services/controllers no longer started (D-022).
**Files:** new `src/shared/Config/World.luau`, `src/shared/Core/MapLayout.luau`, `tests/MapLayout.spec.luau`; rewritten `src/server/World/WorldBuilder.luau`; changed `src/server/Plots/PlotService.luau`, `src/server/Main.server.luau`, `src/client/Main.client.luau`, `src/shared/Config/Palette.luau`, test runners. Docs: hub, Architecture, Decisions D-021/D-022, First Playable, Roadmap.
**Tests actually run:** Lune 137 passed, 0 failed (5 new: six plots in a row with equal front edges and 4-stud gaps, plot 1/6 mirror distances to the platform, plaza → platform → lane order, no overlapping areas, shops clear of the lane). Compile check 77 files, 0 errors. `rojo build` OK. **Not run in Studio.**
**Owner Studio checks (A2):**
1. Play: Output shows `[WorldBuilder] Built 6 plots, plaza, platform, 15 lane bands`, `[PlotService] <you> -> Plot 1`, `[PlotService] <you> is at their gate`, no red lines.
2. You stand inside your gate facing the plaza; the sign right of the gate shows your name and “0/4 animals”.
3. Walk to the Casting Platform (step up at the front), look down the lane: Meadow, then the Woodland · 120 Range marker; cliffs and block trees on both sides of the first two bands.
4. Nothing floats, nothing flickers when you move the camera (signs, posts, stalls, fence, platform).
5. Test → Clients and Servers → 2 players: they get Plot 1 and Plot 2, side by side in the row.
6. Optional: Game Settings → Places → Max Players = 6.
**Next:** A3 · Carrot + bait.

## 2026-12-02 — A3 · Carrot + bait
**Runnable milestone:** plant the free carrot on a glowing bed → carrot bait equipped → “Aim above an animal”.
**Files:** new `src/shared/Core/Crops.luau`, `src/shared/CropModels.luau`, `src/server/Crops/CropService.luau`, `src/client/Crops/CropController.luau`, `tests/Crops.spec.luau`; changed `ProfileSchema` (v2) + spec, `Config/World` (CROP_BEDS), `Core/MapLayout` (beds) + spec, `WorldBuilder` (Beds folder), `Net/Remotes`, `Config/Tuning` (rate limits), `Main.server`, `Main.client`, `UI/Hud`, test runners. Docs: hub, Architecture, Decisions D-023, First Playable, Roadmap.
**Tests actually run:** Lune 147 passed, 0 failed (10 new: crop rules incl. the V6 “plant twice, store, still equip carrot” regression, sanitize; save v1 → v2 and load-twice; beds inside the crop area). Compile check 82 files, 0 errors. `rojo build` OK. **Not run in Studio.**
**Owner Studio checks (A3):**
1. Play: Output shows `[CropService] ready`, `[CropService] Granted <you> the free carrot`, `[Client] Crops ready`, no red lines.
2. Hint at top: “Plant your free carrot”; the six beds left of your gate pulse gold.
3. Use the **Plant Carrot** prompt (tap/click/E): carrot pops in; Output `planted carrot in bed N (bait unlocked)`; bottom pill “Bait: Carrot”; hint “Aim above an animal”; beds stop glowing.
4. Hold **Store** on it: carrot disappears, beds glow again, Bait still “Carrot”. Plant it on a different bed (= move).
5. Try a bed from far away / spam the prompt: nothing breaks, no double carrots.
6. Phone emulator: prompt tappable, hint and bait pill clear of the top bar, thumbstick and jump.
7. Leave and rejoin (same Studio server): the carrot is still planted where you left it.
**Next:** A4 · Wildlife + cast.

## 2026-12-02 — A4 · Wildlife + cast
**Runnable milestone:** wild Meadow/Woodland animals; cast from the platform, hold the carrot above one, it notices, bites, and the catch is committed to the bag with cash + Range.
**Files:** new `Config/Wildlife`, `Core/{Wander,CastFlow,Catch}`, `WildModels`, `server/Wildlife/WildlifeService`, `server/Cast/CastService`, `client/Wildlife/WildView`, `client/Cast/CastController`, `client/UI/Toast`, `tests/Cast.spec`; changed `ProfileSchema` (v3) + spec, `DataService` (Cash/Range attributes), `Net/Remotes`, `Config/Tuning`, `Main.server`, `Main.client`, `UI/Hud` (cash + Range), `Crops/CropController` (shared toast), runners. Docs: hub, Architecture, Decisions D-024, First Playable, Roadmap.
**Tests actually run:** Lune 157 passed, 0 failed (10 new: wander legs, feeding region, cast timing incl. lose/reset, eligibility texts, first catch $100 + 20 Range, $250 first-session budget, repeat transaction grants once, full bag refuses, 6 starter catches reach Woodland). Compile check 93 files, 0 errors. `rojo build` OK. **Not run in Studio.**
**Owner Studio checks (A4):**
1. Play: Output shows `[WildlifeService] ready - 14 wild animals in 2 bands`, `[CastService] ready`, `[Client] Wildlife ready`, `[Client] Cast ready`, no red lines.
2. Animals with name tags walk and hop around Meadow and Woodland; none walk off their band.
3. Plant the carrot, walk onto the platform: “Click an animal to cast”. Click a chick/rabbit → carrot on a line. Point at the animal: carrot glows → “It noticed!” (head up, ears swivel) → “Crunch!” → catch toast. Output `[CastService] <you> caught …`. Cash/Range at the top rise ($100 + 20 Range for a first discovery).
4. Click a Woodland animal at 0 Range → “Woodland · 120 Range”; a Sheep → “Strawberry bait · tier 2”. Catch 6 animals → Woodland foxes/squirrels become catchable.
5. Cast without planting → “Plant your carrot first - it's your bait”. Cast from the plaza → “Cast from the Casting Platform”. Cancel / Q works before the bite.
6. Touch (emulator): tap an animal, carrot glides over it, catch completes; drag steers. Controller (if available): R1 cycles a gold outline, R2 casts, B cancels.
7. Two players (Test → 2 clients): both lure the same animal → one gets it, the other is told and shown another one.
**Known limits:** catches only go to the bag (A5 places them); no reveal card yet (A5); durable save acknowledgement is Milestone C; no per-band camera focus yet.
**Next:** A5 · Reveal + place + income.

## 2026-12-02 — A5 · Reveal + place + income (+ V6 setup re-verified)
**Runnable milestone:** catch → dice + egg reveal → Place at home / Keep in bag → resident wanders the pen and earns cash per second; Bag panel; Folk Stud-style HUD.
**Files:** new `Core/Habitat`, `server/Habitat/HabitatService`, `client/UI/{Style,Reveal,BagPanel}`, `tests/Habitat.spec`; changed `ProfileSchema` (v4) + spec, `Cast/CastService` (reveal payload), `Net/Remotes`, `Config/Tuning`, `Main.server`, `Main.client`, `UI/{Theme,Hud}`, `Cast/CastController`, `Wildlife/WildView`, runners. Docs: hub, Architecture, Decisions D-025, First Playable, Roadmap, Asset Registry.
**Tests actually run:** Lune 162 passed, 0 failed (5 new: empty habitat earns 0, chick $2/s in whole seconds, storing settles once, pen full vs bag full, bounded settlement). Compile check 99 files, 0 errors. `rojo build` OK. **Not run in Studio.**
**Setup re-verified today (owner's V6 setup request):** Python 3.12.10, NumPy 2.5.5, Pillow 13.0.0, Rojo 7.7.1, Lune 0.11.2 ✅; both skills present ✅; vault `000 Home` ✅; Asset Pack INDEX ✅ (via the user env var; this app session predates it); voxel Oak render present ✅; Blender running and its MCP add-on answered `get_scene_info` ✅; Studio MCP launcher present, not configured for Claude Code, Studio not running ◐.
**Owner Studio checks (A5):**
1. Play: Output shows `[HabitatService] ready`, `[Client] Reveal ready`, `[Client] Bag ready`, no red lines.
2. Catch a chick: dice pop, egg grows/shakes/cracks, card shows name, grade colour, size/traits, “$2/s at home” (Common, normal), rewards. Skip jumps to the card.
3. **Place at home** → walk home: the chick wanders the light-green area; sign “1/4 animals · $2/s”; HUD left shows +$2/s and Cash rising by 2 each second.
4. Bag → Store it: income stops (cash stops rising), card shows “Place”. Place again.
5. Fill the pen (4) and catch a 5th: card shows “Pen full”; Keep in bag works; Bag shows Pen 4/4.
6. Reduced motion (Roblox settings): the reveal shows the plain card immediately.
7. Phone emulator: card and bag fit, buttons tappable, HUD clear of thumbstick/jump. Controller: B closes, selection ring visible.
**Next:** A6 · First-session polish (closes Milestone A).

## 2026-12-02 — A6 · First-session guide → Milestone A complete in code
**Runnable milestone:** the full V6 first playable: plant → cast → reveal → place → income, guided by one prompt at a time, then the next goal.
**Files:** new `Core/FirstSession`, `server/Tutorial/FirstSessionService`, `tests/FirstSession.spec`; changed `Crops/CropService` (hint moved out), `Main.server`, `UI/Hud` (wrapping hint), runners. Docs: hub, Architecture, Decisions D-026, First Playable, Roadmap.
**Tests actually run:** Lune 165 passed, 0 failed (3 new: step order from facts incl. out-of-order play, next-goal text with exact catches to Woodland, late-band and cap fallbacks). Compile check 102 files, 0 errors. `rojo build` OK. **Not run in Studio.**
**Milestone A sign-off (owner, Studio):**
1. Fresh test profile (new Play session): get a resident earning **without waiting or editing values**. Expect: Plant your free carrot → Walk to the Casting Platform → Aim above an animal → reveal → Place at home → the top line switches to “Save $250 for the Bamboo Rod: 1 gold die · N more catches to Woodland” (or “You can afford…”).
2. Out of order: keep the first catch in the bag → line says “Place your animal at home (Bag)”; place it from the Bag → goal line.
3. Six catches → Woodland animals catchable; goal line now counts toward Wetlands.
4. Leave and rejoin (same server): the right line comes back.
5. Acceptance shot 1: six plots seen across the plaza. Shot 2: carrot hovering over a rabbit. Note one correction for anything that reads badly (silhouette, size, UI coverage).
6. Run the earlier A2–A5 checks if not done yet; send Output red lines and the `[CastService]`, `[HabitatService]`, `[CropService]` lines.
**Next:** tag `milestone-a` after sign-off; propose the Milestone B split.

## 2026-12-02 — Art pass 1: voxel rabbit + chick, stud world, Folk Stud HUD
**Runnable milestone:** Milestone A gameplay unchanged; looks upgraded.
**Done:** voxel Rabbit and Chick built with lihfolk-stud-voxel in headless Blender (sources `assets/source/animals/meadow/`, exports + `sheet.png` in `assets/export/animals/`), shipped as Part models via the pack's ModelBuild/ModelAnimator (`src/shared/Voxel/`), animated with their clips (idle, hop/walk, notice, eat); lure height follows each model's height; whole map studded (Studs surfaces), checkerboard plots/plaza/bands 1–2, voxel-style trees; Home/Bag HUD rail squares in Folk Stud style.
**Files:** new `src/shared/Voxel/{ModelBuild,ModelAnimator,Registry}.luau`, `src/shared/Voxel/Models/{Rabbit,Chick}{Data,Clips}.luau`, `assets/source/animals/meadow/{rabbit,chick}.py`, `assets/export/animals/{rabbit,chick}/*`; changed `WorldBuilder`, `CropModels`, `WildModels`, `client/Wildlife/WildView`, `client/Cast/CastController`, `client/UI/Hud`, `.gitignore`. Docs: Decisions D-027, Asset Registry, Art Direction.
**Tests actually run:** Lune 165 passed; compile check 109 files, 0 errors; `rojo build` OK; Blender exports produced Data/Clips + sheets (inspected). **Not run in Studio.**
**Owner Studio checks (art pass):**
1. Play: studs visible on grass tiles, plaza, platform, fences, trees; no flicker when the camera moves.
2. Meadow: rabbits and chicks are the studded voxel models (hop / waddle while walking, idle otherwise); other species still blocks.
3. Cast at a rabbit: the carrot hangs just above its ears; when it notices, it plays the ear wiggle; eating plays its clip; catch works as before.
4. Placed rabbit/chick at home animate too and are sized by their catch size.
5. HUD: green **Home** and blue **Bag** squares on the right pop when hovered/pressed.
6. Any Output warning `[WildView] animator failed` → send it.
**Next:** Milestone A sign-off, then Milestone B.

## 2026-12-02 — Folk Stud stud texture on the UI (owner-approved public id)
**Done:** `Config/UIAssets` (image 3014551673, approved by the owner, D-028); `Style.studs` overlay; studs on the reveal and bag sheets (faint), on every chunky button and the Home/Bag rail squares (stronger); X and read-only pills stay flat.
**Tests actually run:** Lune 165 passed; compile check 110 files, 0 errors; `rojo build` OK. **Not run in Studio** (the image loads from Roblox at runtime).
**Owner check:** catch an animal → the reveal sheet shows faint studs, Place/Keep buttons stronger studs; Bag panel and Home/Bag squares studded; X plain. Output must not show an asset load failure for 3014551673.

## 2026-12-02 — Carrot card fix (B-005) + simulator HUD (D-029)
**Done:** 🥕 Plant card plants the free carrot on your first free bed from anywhere (`PlantCrop(0)`); new HUD to the owner's reference: Index/Shop left rail, Bag/Home right rail with "!" badges, stroked Range/Cash/income stats, bottom tray; cast panel moved above the tray.
**Files:** `src/client/UI/Hud.luau` (rewritten), `src/shared/Core/Crops.luau` (firstEmptyBed) + spec, `src/server/Crops/CropService.luau` (bed 0, PlantToPlaceCount), `src/shared/Net/Remotes.luau`, `src/shared/Core/FirstSession.luau` + spec, `src/client/Cast/CastController.luau`. Docs: Bugs B-005, Decisions D-029.
**Tests actually run:** Lune 166 passed; compile check 110 files, 0 errors; `rojo build` OK. **Not run in Studio.**
**Owner check:** Play → bottom centre shows an orange 🥕 **Plant** square with “x1” and a red “!”; tap it → a carrot pops into a bed, the card disappears, “🥕 Carrot bait” shows, hint becomes “Walk to the Casting Platform”. Left: Index and Shop squares (tap → “opens in…” message) and 🎯 Range / 💵 $ stats; right: Bag and Home squares.

## 2026-12-02 — Better egg hatch
**Done:** `src/client/UI/EggHatch.luau`: 3D studded voxel egg in a ViewportFrame (stepped octagonal layers, rarity-coloured spots), drops in with a bounce, swells to cue the size, three harder wobbles with a square zig-zag crack spreading front → sides, spinning light rays in the rarity colour, white flash + stud confetti, top bursts off spinning; then the caught species (voxel model with its idle clip, or graybox) pops up and keeps turning on the card. `Reveal.luau`: card now shows the animal, name, badges, dice, $/s, rewards, buttons; Skip / B / Esc jumps to the card; reduced motion skips the egg and shows the animal + card.
**Tests actually run:** Lune 166 passed; compile check 111 files, 0 errors. **Not run in Studio.**
**Owner check:** catch a rabbit: dice pop → egg drops, bounces, grows, wobbles 3× with cracks → flash + confetti → the voxel rabbit appears turning, then the card fills in around it.

## 2026-12-02 — B1 · Rod shop
**Runnable milestone:** buy and equip rods with earned cash; W → G → G+W.
**Files:** new `Core/RodShop`, `server/Shop/RodService`, `client/UI/RodShopPanel`, `tests/RodShop.spec`; changed `Net/Remotes`, `Config/Tuning`, `Main.server`, `Main.client`, `UI/Hud` (Shop opens the shop, rod in tray), runners. Docs: hub, Roadmap (B split), Architecture, Decisions D-030.
**Tests actually run:** Lune 171 passed (5 new: W → G → G+W purchases, refusals without spending, equip rules, cards with real Range per catch, sanitize). Compile check 115 files, 0 errors. `rojo build` OK. **Not run in Studio.**
**Owner Studio checks (B1):**
1. Tap **Shop** (left) → “ROD SHOP” sheet: Twig Caster “Equipped” (flat green), Bamboo Rod $250 (grey until you can afford it), 16 rods with their dice.
2. Earn $250 (catches + income), tap **Buy $250** → toast “New rod: Bamboo Rod!”, card shows Equipped, tray shows “🎣 Bamboo Rod”, the next catch's reveal shows one gold die. Output `[RodService] … bought Bamboo Rod`.
3. Buy the Vine Caster ($1K) → reveal shows gold + white dice. Equip the Twig Caster again from its card, then back.
4. Walk to the Rod Shop stall on the plaza → prompt **Open Rod Shop** (E / X / tap).
5. Controller: B closes; phone emulator: cards readable, buttons tappable.
**Next:** B2 · Plant shop + bait switch.

## 2026-12-02 — Cast camera, in-world hatch, rarity names
**Done:** `client/Cast/CastCamera.luau` (top-down follow, fixed shot, release), `client/Cast/WorldHatch.luau` (egg hatches on the caught animal's spot, name in rarity colour + rarity above it), `UI/EggHatch.luau` (world mode, scalable rays, world confetti), `Cast/CastController.luau` (camera, throw arc, hatch → card), `UI/Reveal.luau` (noEgg, name in rarity colour), `Wildlife/WildView.luau` (no name tags). Decision D-031.
**Tests actually run:** Lune 171 passed; compile check 117 files, 0 errors. **Not run in Studio.**
**Owner check:** cast at a rabbit → the camera goes top-down and follows the carrot as it arcs out; hold it above the rabbit → bite → camera swings to the rabbit's spot, egg drops/wobbles/bursts with rays + confetti, the rabbit pops out with its name (rarity colour) and rarity above it → card opens → camera returns to you. Wild animals have no name tags.

## 2026-12-02 — B2 · Plant shop + bait switch
**Runnable milestone:** buy a Strawberry ($250) in Shop → Plants, tap the 🍓 Plant card to plant it → Strawberry bait unlocked and equipped; tap the bait line to switch between Carrot and Strawberry; Sheep (Strawberry tier) become catchable.
**Files:** new `Core/PlantShop`, `server/Shop/PlantService`, `tests/PlantShop.spec`; changed `Crops/CropService`, `Config/Catalog/Gear` (icons), `Net/Remotes`, `Config/Tuning`, `Main.server`, `UI/RodShopPanel` (tabs), `UI/Hud`, runners.
**Tests actually run:** Lune 174 passed (3 new: purchase ≠ unlock until planted, refusals spend nothing, cards keep states apart + example animal). Compile 120 files, 0 errors. `rojo build` OK. **Not run in Studio.**
**Owner check:** Shop → 🌱 Plants: Carrot “Using”, Strawberry “Buy $250 · Reaches: Sheep (Meadow)”. Buy → toast → 🍓 Plant card at the bottom → tap → strawberry pops into a bed, bait line “🍓 Strawberry bait ▸”; tap it → “🥕 Carrot bait ▸”. Plant Shop stall prompt opens the Plants tab.

## 2026-12-02 — Voxel pets batch 2 (Duck, Fox, Owl, Raccoon)
**Done:** four stud-voxel models built in headless Blender from the closest pack examples, sheets inspected, shipped via `src/shared/Voxel/Models` + `Registry` (heights 3.2–3.4; clips idle / walk / notice / eat). Now voxel: Rabbit, Chick, Duck (Meadow); Fox, Owl, Raccoon (Woodland).
**Tests actually run:** Lune 174 passed; compile check 128 files, 0 errors; `rojo build` OK. **Not run in Studio.**
**Owner check:** Meadow ducks and Woodland foxes/owls/raccoons are studded voxel pets that walk with their clips; catching one hatches it in the world.

## 2026-12-02 — Master Prompt V7 + V7 implementation plan (no gameplay changes)
**Done:** `docs/Attract_an_Animal_Master_Prompt_V7.md` (V6 tables + requirements verbatim, verified by diff; adds reference benchmark policy, vault-first, voxel pets for all species, fidelity passes, milestones F–G); V6 archived; live notes relinked; `CLAUDE.md` active brief + reference policy; `docs/Reference Research.md` (sources read, conventions → our original equivalents); V7 plan in Roadmap; Decision D-033 (confirms D-015/D-016 resolved).
**Research actually done:** web search + 4 public pages read (Roblox page, two third-party guides, one fan wiki). No videos watched (not possible here); no in-game screenshots yet.
**Tests:** no code changed (Lune 174/174 from the previous commit).
**Next:** owner approves the V7 plan → B3 · Training station.

## 2026-12-02 — B3 · Training station (+ red catchability glow, bigger wild animals)
**Runnable milestone:** stand in your station circle → Train → ~1 Range payout per second with a carrot arc and “+N Range”; upgrade the station; Leave. Locked animals glow red with the reason; wild animals are 1.5× bigger; the cast camera is closer.
**Files:** new `Core/Training`, `server/Training/TrainingService`, `client/Training/TrainingController`, `tests/Training.spec`; changed `ProfileSchema` (v5) + spec, `Cast/CastService` (Casting attribute, training check), `World/WorldBuilder` (practice target), `Config/Wildlife`, `Net/Remotes`, `Config/Tuning`, `Main.server`, `Main.client`, `Cast/CastController` (glow), `Cast/CastCamera`, `Wildlife/WildView`, `tests/Cast.spec`, runners. Docs: hub, Roadmap, Architecture, Decisions D-034.
**Tests actually run:** Lune 179 passed (5 new training tests: +2/tick in Meadow, bounded settlement, station purchase/refusals + faster training in later bands, per-player isolation, panel info). Compile 132 files, 0 errors. `rojo build` OK. **Not run in Studio.**
**Owner Studio checks (B3):**
1. Walk to the round pad left of your gate → prompt **Train** → “TRAINING” panel; every second a carrot flies at the red/white target and “+2 Range” floats up; Range at the left rises; progress bar fills toward Woodland.
2. Step off the pad → training stops (“You left the training circle”). **Leave** / B / Esc also stops.
3. With $500: **Upgrade** → Stone station, pad changes colour. Try casting while training → “Leave your training station first”.
4. On the platform: point at a Woodland animal at 0 Range → it glows **red** and the line says “🔒 Woodland · 120 Range”; a Sheep without Strawberry bait → red “Strawberry bait · tier 2”; a chick → gold outline. Touch: tap a locked one → red glow + toast, no cast.
5. Wild animals look bigger; the cast camera is closer to the lure.
**Next:** B4 · Cow, Woodland focus, pen capacity.

## 2026-12-02 — UIverse HUD, borders, smaller plots, themed areas
**Done:** HUD rebuilt from the owner's UIverse kit (script-free templates, D-035); toast restyled; `GoToPlatform` teleport. Map (D-036): plots 44 studs, hub stud walls with trees, lane barrier (players can't enter), lure clamped between the lane walls (client + server), themed floors + walls for all 15 bands, Baseplate hidden.
**Tests actually run:** Lune 181 passed (2 new: hub encloses everything, 15 complete band themes); compile 133 files, 0 errors; `rojo build` OK. **Not run in Studio.**
**Owner check:** HUD looks like the reference (top pills, left grid with Shop/Index/Bag/Settings/Platform/Home, green cash counter bottom-left); plots are smaller; walls surround the hub; you can't walk into the lane; the lure stops at the lane walls; every biome down the lane has its own floor colours and wall style.

## 2026-12-02 — Dice roll before the hatch
**Done:** `client/Cast/DiceRoll.luau` (smooth spin-down, flickering rarity faces, lands on the server's real per-die draws, best die glows + grade name) played by `WorldHatch` before the egg; `Quality.roll`/`Catch.roll` return per-draw grades; CastService sends them.
**Tests actually run:** Lune 182 passed (1 new: draws reported, best draw = grade unless a guarantee lifted it); compile 134 files, 0 errors; `rojo build` OK. **Not run in Studio.**
**Owner check:** catch an animal → dice drop in spinning, faces flicker and slow down, each die lands (Bamboo Rod: one gold die), the best die glows with the grade name → then the egg hatches.

## 2026-12-02 — Luck dice, rarer mutations, size-stepped egg hatch (D-038)
**Done:** `Core/Dice` (rolls 2–6, gold +1, luck product, effective tries), `Core/Quality` + `Core/Traits` (luck raises rare tails), `Config/Quality.FLAGS` (1/25…1/500, cash = odds), `Core/Catch` (rolls luck), CastService payload (`rolls`, `values`, `luck`); client `Cast/DiceRoll` (new luck animation), `Cast/WorldHatch` (egg drop, size steps with words + “[1 in N]”, mutation pops, burst), `UI/EggHatch` (species tint, drop/growTo/crackStage/shake), `WildModels.colorsOf`.
**Tests actually run:** Lune 181 passed (rewritten Dice/Quality/Traits/Income specs: owner ×210 example, 2–6 rolls with gold +1, luck raises tails in order, mutation odds = income factor, new $480K/s example). Compile 134 files, 0 errors; `rojo build` OK. **Not run in Studio.**
**Owner check:** catch with the Bamboo Rod (1 gold die): one gold die spins, lands on 2–6, shows ×(roll+1), LUCK ×N → the egg (tinted like the animal) drops with [1 in N]; a Big/Large catch grows the egg step by step with “BIG!”, “LARGE!” and higher odds; any mutation pops its word; then the animal appears with its name in the rarity colour.

## 2026-12-02 — One window at a time; Shop / My Animals / Index restyled (D-039)
**Done:** `UI/Windows` (closes other menus), `UI/RodShopPanel` on the kit window (section pills, gradient cards, orange Buy), `UI/BagPanel` rewritten as My Animals (🐾 counter, PLACE BEST), new `UI/IndexPanel`, `Core/Habitat.placeBest` + test, HabitatService `PlaceBest` + `IndexList`, Kit pink/magenta colours, Reveal closes menus.
**Tests actually run:** Lune 182 passed (1 new: Place Best ranks by income, settles first, stable ties). Compile 136 files, 0 errors; `rojo build` OK. **Not run in Studio.**
**Owner check:** open Shop then Bag then Index — only one stays open. Shop: orange header “Shop”, Rods/Plants pills, blue cards, orange Buy. My Animals: magenta header, 🐾 n/4 pill, cards, PLACE BEST. Index: purple header, ◀ Meadow ▶, 12 cards (your catches named, others ???), progress bar, preview on the right.

## 2026-12-02 — B4 · Cow, sunken lane with burrows, rarity tags, first-catch showpiece, pen upgrades
**Done:**
- **Cow** built from the new [[Animal Blueprint]] (D-040): `assets/source/animals/meadow/cow.py` (quadruped box rig from our Fox), exported with the stud-voxel pack to `assets/export/animals/cow/` (`Cow.blend`, `CowData/CowClips.luau`, rig sheet, `showcase/showcase.png` with the owner's render rules). Clips Idle (weight shift + chew), Walk, Graze, Moo. Registered in `Voxel/Registry` (height 3.6). One fidelity pass: smaller head patch (the first read as a hole in the side view).
- New `tools/showcase_render.py` + `tools/showcase_sheet.py` (grey studio showcase for every new animal).
- **Lane (D-041):** sunken valley (`BAND_TOP -16`), cliff under the platform, shoulders, thinner bands (64), fewer animals (4/3), band 1 keeps 20 studs from the platform, burrows in both walls, animals come out, roam 25–50 s, walk back in and are replaced. `Core/Wander.toward/arrived/nearest`, `Core/MapLayout.wildArea/dens`, `WildlifeService` lifecycle, `WorldBuilder` burrows/cliff/shoulders/lower markers.
- **Rarity tag** above the hovered animal and the cast target (`CastController`).
- **First catch ≥ 1 in 50** (D-042): `Catch.roll` redraw, `Config/Quality.FIRST_CATCH_ONE_IN`.
- **Pen upgrades** (D-043): `Habitat.capacityPrice/upgradeCapacity`, `Economy.CAPACITY_PRICES`, remote `UpgradeCapacity`, Capacity-pad prompt, **+2 Pen** button in My Animals, attribute `CapacityPrice`, Pen sign updates.
**Tests actually run:** Lune 186 passed (4 new: burrow legs, wild area + burrows, first catch ≥ 1/50 over 25 seeds while later catches use normal odds, pen upgrades 4→20 with prices and refusals). Compile 138 files, 0 errors; `rojo build` OK. Cow renders inspected (rig sheet + showcase). **Not run in Studio.**
**Owner Studio checks (B4):**
1. From the Casting Platform you look **down** into the lane; a cliff drops below the platform; the bands are shorter; only ~4 animals in Meadow and ~3 in Woodland; none walk right under the platform edge.
2. Watch a wall: a dark burrow with a stone frame; animals walk out, wander, and after about half a minute walk back in and vanish; new ones come out.
3. Point at an animal (or cast at it): its **name and rarity** (e.g. “Chick · Common” in grey, “Sheep · Uncommon” in green) float above its head.
4. New save: the **first catch** shows “[1 in 50]” or rarer on the egg.
5. A **Cow** (Meadow, Strawberry bait) is a white studded cow with black patches, pink muzzle and a gold bell; it walks, grazes and moos.
6. My Animals → **+2 Pen $250** (with $250) → toast “Your pen now holds 6 animals!”, 🐾 n/6; the gold pad in front of your plot shows a prompt “Upgrade $800” and the sign says Pen 6.
**Not done from B4:** Woodland camera focus from the platform (the raised view now shows both bands; revisit after the Studio check). **Planned:** ambience (see [[Roadmap]]).
**Next:** owner Studio check of B4; then B5 · visiting other habitats + mobile HUD pass.

## 2026-12-02 — Pig, built live in Blender (Blender MCP)
**Done:** Blender MCP verified (Blender 5.3.0, add-on 2.1, protocol 17). New `tools/live_stud.py` (D-044). **Pig** from [[Animal Blueprint]] built live in scene `AAA_Pig`: blockout → full build (64 boxes, 768 tris, 12 bones, clips Idle/Walk/Root/Happy) → 2 fidelity passes with live renders → export to `assets/export/animals/pig/` (`Pig.blend`, `PigData/PigClips.luau`, `pig.json`, `showcase/showcase.png`) → registered in `Voxel/Registry` (height 3.0). Showcase lights brightened in `tools/showcase_render.py` too.
**Tests actually run:** Lune (see commit), compile-check, `rojo build`. Pig renders inspected live (¾, front, side, back, Root frames). **Not run in Studio.**
**Owner check:** in Blender, the `AAA_Pig` scene holds the pig with its studio (your original `Scene` is untouched). In Studio: pigs wander Meadow (carrot bait): pink, light square snout, floppy ears, curly tail, mud splash; they walk, root in the dirt when eating and bounce when they notice the lure.
**Next:** the next undesigned animal (one per approved task), or B5 when the owner says so.

## 2026-12-02 — Owner fixes: catchable voxel pets, crossing animals, canyon lane, golden sun, simple HUD
**Changes**
- **Voxel pets can be hovered and caught again** (B-006): voxel parts are built `CanQuery = false`, so the hover/tap raycast never hit the cow, pig or other voxel animals. `WildView` now welds an invisible, queryable `Hitbox` (a little larger than the animal) to each voxel model's root; the Highlight outline still traces the animal.
- **Animals cross the lane:** each animal walks out of a burrow in one wall, crosses the band through 3 zig-zag waypoints (5.5–8 studs/s, short sniffs) and walks into the burrow on the other side, then a new one comes out (`Wander.crossRoute`, `CROSS_*` config). The first animals of a band come out 3 s apart.
- **One art style in the lane:** only species with a voxel model spawn (`Wildlife.VOXEL_ONLY`); the graybox species return one by one as their voxel models are built.
- **Canyon lane** (D-045): the thin walls and the flat shoulder slabs are gone. Each side is one thick canyon wall from the lane to the hub's side walls: a two-tone brown checker face toward the lane, a green checker top (themed per band), burrows, the style decor, voxel trees on top and an outer rim continuing the hub walls. The hub's front walls are gone (an invisible barrier keeps players out of the lane), so the plots look straight over the canyon.
- **Floors:** the whole hub is one bright green studded checker (12-stud tiles); the plaza path tiles are gone. Plot fences are bright orange.
- **Golden-hour sun** (`World/Atmosphere.luau`): searches ClockTime/latitude for a sun 14° above the far end of the lane, big sun disc (`SunAngularSize 32`), bloom on the sun only, sun rays, warm haze, lifted ambient.
- **Wooden pen upgrade board** replaces the gold pad: posts, wood frame, orange panel `🐾 4 > 6`, red price pill; the prompt moved to the board.
- **No flicker:** removed the hub ground that sat 0.05 under the plaza tiles (it fought at distance while orbiting), the hub front walls that shared a face with the canyon, and decor that sat 0.05 off the wall faces.
- **Simple HUD:** left = Shop + Index; **Pets** (🐾) on the right; Platform/Home squares removed (the top Platform and Plot pills stay); duplicate top Shop pill removed; Settings is a gear beside the Range counter.
- **Zoom limit:** camera max zoom 55 studs (`Tuning.Camera.MAX_ZOOM`).

**Files:** `src/client/Wildlife/WildView.luau`, `src/shared/Core/Wander.luau`, `src/shared/Config/{Wildlife,World,Tuning}.luau`, `src/server/Wildlife/WildlifeService.luau`, `src/server/World/{WorldBuilder,Atmosphere}.luau`, `src/server/Main.server.luau`, `src/server/Habitat/HabitatService.luau`, `src/client/UI/Hud.luau`, `tests/Cast.spec.luau`.

**Verified (automated):** `lune run tools/run-tests` 187 passed, 0 failed (new: crossing route) · compile-check 141 files, 0 errors · `rojo build` OK. **Not verified in Studio.**

**Manual checks (owner, Studio):**
1. Point at a cow or pig: yellow outline + name/rarity tag; dangle the carrot → it eats → hatch.
2. Animals pop out of a burrow, cross the lane and vanish into the burrow on the other side; new ones keep coming.
3. Orbit the camera around the hub and the lane: nothing flickers. (If tiny face details on a pet still shimmer far away, tell me: that is the pet's 0.05-stud eye layers.)
4. The lane reads as a canyon (checker dirt face, green tops, trees), the hub is bright green checker, fences orange, and a big golden sun sits at the end of the lane. Output: `[Atmosphere] golden hour - ClockTime …, sun match 0.9x`.
5. In front of your plot: the wooden `🐾 4 > 6` board with a red `$250` pill; E / ButtonX upgrades.
6. HUD: Shop + Index on the left, Pets on the right, gear next to Range; zoom stops at a sensible distance.
7. Performance: the canyon adds about 800 parts; check FPS on a phone emulator.

**Next:** voxel models for the remaining tuned species (Meadow: Mouse, Sheep, Goat, Pony, Goose, Hedgehog, Alpaca; Woodland: Squirrel, Deer, Badger, Skunk, Beaver, Wolf, Bear, Lynx, Moose), built live in Blender; then **B5 · Visitors + mobile HUD**. Background music: see [[Asset Registry#Audio]].

## 2026-12-02 — Click-to-upgrade, mountain canyon, casting strip, HUD gear, first item models
**Changes**
- **Pen board:** click or tap the wooden board to upgrade (ClickDetector, owner only, 40 studs); the hold-E prompt is gone. Controllers use Pets → +2 Pen.
- **Mountains:** each canyon side is now stepped blocky mountains: a flat checker cliff at the lane edge (burrows), then columns that climb higher going outward with random steps, green tops, trees on the peaks. Kept low next to the hub so the plots still see down the lane.
- **Casting strip** (owner reference): the raised platform and its sign are gone. A glowing orange checker strip runs across the whole lane edge at ground level, with a bright white line where casting starts. The shop stalls stand beside the strip.
- **HUD:** Settings gear moved to the top right.
- **Item models (owner prompt, `tools/item_models.py`):** samples Carrot, Twig Caster and Infinity Rod built live in Blender (scene `AAA_Items`), exported to FBX (`assets/export/items/plants|rods/`), icons (`assets/export/items/icons/`), `manifest.json`, source `assets/source/items/Attract_an_Animal_Models.blend`.
- **Videos reviewed** (frame sheets): cast toss + scope, training with the purple ×2 bubble, dice catch reveal, upgrade boards, Robux shop, index, settings. Plan: [[Roadmap#Owner video references — feature plan (proposed 2026-12-02, awaiting approval)]].

**Files:** `src/server/Habitat/HabitatService.luau`, `src/server/World/WorldBuilder.luau`, `src/shared/Config/World.luau`, `src/shared/Core/MapLayout.luau`, `src/client/UI/Hud.luau`, `tools/item_models.py`, `assets/export/items/**`, `assets/source/items/**`.

**Verified:** `lune run tools/run-tests` 187 passed, 0 failed · compile-check 0 errors · `rojo build` OK · item FBX round trip in Blender (each FBX re-imported into a throwaway scene: same size, palette texture embedded, the Infinity Rod's `_Neon` mesh separate). **Not verified in Studio** (FBX scale and axes in Roblox's importer are the owner's first check).

**Manual checks (owner):**
1. Click the wooden `🐾 4 > 6` board: it upgrades at once (no hold).
2. The lane sides read as stepped mountains; the plots still see down the lane.
3. The orange casting strip with its white glowing line sits where the platform was; standing on it lets you cast.
4. Gear at the top right.
5. Studio: import `assets/export/items/rods/Rod_01_Twig_Caster.fbx` with the 3D Importer: about 4 studs long, colours match the icon. If it is 100× off or rotated, tell me (export settings are in `manifest.json`).

**Next:** owner approves the three sample items → the other 28 models; then the features in the Roadmap plan, starting with the Mouse.

## 2026-12-02 — Dice-driven chances, Lucky Snipe, 31 item models, auras, carry home, Advent Calendar
**Changes**
- **Chances (D-048):** one mutation per animal (Silver ×1.5, Gold ×3, Ruby ×5, Rainbow ×10) and 7 sizes (Normal ×1 … COLOSSAL!!! ×30), driven by the rod's dice, rounded from the owner's reference tables. New **Luck** button (left) opens **Luck & Chances**: "Your dice now", Mutation and Size tables with Average / Best roll (all 6s) / Lucky Snipe columns, and the **Lucky Snipe** card (sale not live: "Coming soon").
- **Save v6 + v7:** `luckySnipes`, size/mutation remap; `advent` state.
- **Item models:** all 15 plants and 16 rods built in Blender (`tools/item_models.py`), FBX + icons + manifest; late rods (9–16) and plants (11–15) got unique features and aura geometry. Palette grown to 32 × 32.
- **Auras in game:** the equipped rod is held in the right hand (part-built stand-in per tier); rods 9–16 and planted Moonflower…World Tree glow with particles, light and spinning rune rings.
- **Catch flow (D-049):** no more "Caught!" card. After the hatch you are teleported home **carrying** the animal; a bar offers **Place in pen** or **Keep in bag**.
- **Dice roll:** centred on screen; spins, flies, shakes and bobs more the more dice your rod has.
- **Advent Calendar:** **Advent** button (left, red "!" when a door is ready): 24 doors, one per day you play; cash scaled to your next rod + Lucky Snipes on days 4, 10, 16, 21, 24.

**Files:** `src/shared/Config/{Quality,Products,Auras,RodLooks,Advent,Tuning}.luau`, `src/shared/Core/{Traits,Dice,Catch,Advent}.luau`, `src/shared/{HeldRodModel,CropModels}.luau`, `src/shared/Effects/Aura.luau`, `src/shared/Net/Remotes.luau`, `src/server/Data/ProfileSchema.luau`, `src/server/Cast/CastService.luau`, `src/server/Habitat/{HabitatService,CarryService}.luau`, `src/server/Shop/RodService.luau`, `src/server/Events/AdventService.luau`, `src/server/Main.server.luau`, `src/server/Dev/TestRunner.luau`, `src/client/Cast/{CastController,DiceRoll,WorldHatch}.luau`, `src/client/UI/{ChancesPanel,CarryBar,AdventPanel,Hud,Reveal,BagPanel}.luau`, `src/client/Effects/AuraSpinner.luau`, `src/client/Main.client.luau`, `tests/{Traits,Income,ProfileSchema,Cast,Advent}.spec.luau`, `tools/{item_models.py,run-tests.luau}`, `assets/export/items/**`, `assets/source/items/**`.

**Verified (automated):** `lune run tools/run-tests` 195 passed, 0 failed (new: reference tables, averages, Lucky Snipe, v5→v6 migration, Advent) · compile-check 155 files, 0 errors · `rojo build` OK · all 31 FBX re-imported in Blender (sizes, palette texture, `_Neon` meshes). **Not verified in Studio.**

**Manual checks (owner, Studio):**
1. **Luck** (left): your dice in the header; buy a better rod and the numbers change.
2. Catch an animal: the dice roll is centred and wilder with more dice; the egg hatch shows size steps (BIG!, LARGE!…) and at most one mutation; then you appear at your plot **holding the animal**. **Place in pen** puts it in; **Keep in bag** keeps it.
3. Your rod is in your right hand. With a Magma Rod or better (or a Moonflower or better planted) you see particles, a glow and spinning rings. Check FPS on a phone emulator with several late items around.
4. **Advent** (left, red "!"): open door 1; you get cash or a Lucky Snipe; the next door says "come back tomorrow" with a countdown.
5. Studio 3D Importer: `assets/export/items/rods/Rod_16_Infinity_Rod.fbx` is about 4 studs, colours match its icon; set the `_Neon` mesh to Material Neon.

**Next:** owner uploads (item FBX/icons, Lucky Snipe developer product) → swap the held rod and crops to MeshParts; then the Roadmap video features (shop cards with these icons, training ×2, cast cutscene), the Mouse and B5.

## 2026-12-02 — B5 · Visitors + mobile HUD (+ catch pop-up fix)
**Changes**
- **Visit** button (left, blue): lists every other player's habitat (name, animals, $/s) → **Visit** teleports you to their gate; a "Visiting <Name>'s habitat · Go home" banner shows while there. Sent home if the owner leaves. Visitors can only look (D-050).
- **Inspect:** tap or click any resident (yours or theirs) → card with name, rarity, size, mutation and $/s; controller ButtonY looks at the nearest one.
- **Phone layout:** every window fits inside the safe area (top bar inset), the left rail becomes two columns on short screens, the hatch Skip button no longer sits under the jump button, the carry bar fits narrow screens.
- **Fix B-008:** the carry bar and the tutorial clue no longer pop up over the dice roll; they appear once you are home.

**Files:** `src/shared/Core/Visit.luau` (new), `src/shared/Net/Remotes.luau`, `src/shared/Config/Tuning.luau`, `src/server/Plots/PlotService.luau`, `src/server/Habitat/HabitatService.luau`, `src/client/UI/{VisitPanel,InspectCard}.luau` (new), `src/client/UI/{Hud,Scale,CarryBar,AdventPanel,BagPanel,ChancesPanel,IndexPanel,RodShopPanel}.luau`, `src/client/Cast/{CastController,WorldHatch}.luau`, `src/client/Tutorial/ClueController.luau`, `src/client/Main.client.luau`, `tests/Visit.spec.luau`, `tools/run-tests.luau`, `src/server/Dev/TestRunner.luau`.

**Verified (automated):** `lune run tools/run-tests` 197 passed, 0 failed (new: visit rules, owner-left) · compile-check 159 files, 0 errors · `rojo build` OK. **Not verified in Studio.**

**Manual checks (owner, Studio):**
1. Catch an animal: no bar or clue over the dice; "Carrying your …!" appears after you land at home.
2. Test → Clients and Servers → 2 players. Player 1: **Visit** → Player 2's card → Visit. You arrive at their gate with the banner; **Go home** returns you. Try to plant, place or click their pen board → refused / nothing happens.
3. Tap an animal in their pen → the card shows its rarity, size, mutation and $/s. Same on your own pen.
4. Player 2 leaves while Player 1 visits → Player 1 is sent home with a toast.
5. Device emulator: iPhone landscape, iPhone portrait, iPad. The left rail switches to two columns on the phone landscape; nothing is under the top bar; the Skip button (during a hatch) is not under the jump button. Note any button that feels too small to tap.

**Next:** Milestone B sign-off in Studio → **Milestone C · Reliable ownership** (C1 DataStore adapter needs the owner's private test place). Before that, optional: owner uploads (31 item models, Lucky Snipe product).

## 2026-12-02 — Owner bug fixes, C1 DataStore saving, one Shop, polish plan
**Changes**
- **Saving (C1, B-013):** progress now saves to a Roblox DataStore (session-locked, autosave every 60 s, on leave and on shutdown). In Studio it only works on a **published** place with **Enable Studio Access to API Services** on; otherwise the HUD says "NOT SAVING - test data".
- **Casting fixes:** the carrot stays inside the target animal's area, never over locked areas (B-009); the target stands still while you aim and the carrot snaps over its head when close, so it notices reliably (B-010); you can't switch to another animal mid-cast (B-011).
- **No more navigation mode** with mouse/keyboard/touch (B-012).
- **One Shop:** the Plant Shop stall is gone; the stall is now just "Shop" (rods + plants).
- **Polish plan P1–P6** (shop item pictures, slower hatch + better egg + bigger sizes, UI restyle, animations, cutscenes, world look) written in [[Roadmap]] for approval.

**Files:** `src/server/Data/{DataStoreAdapter (new),DataService,ProfileSchema}.luau`, `src/server/Main.server.luau`, `src/shared/Config/{Tuning,World,Wildlife}.luau`, `src/server/Cast/CastService.luau`, `src/client/Cast/CastController.luau`, `src/client/UI/{Windows,AdventPanel,BagPanel,CarryBar,Reveal,RodShopPanel,VisitPanel,Hud}.luau`, `tests/ProfileSchema.spec.luau`.

**Verified (automated):** 198 tests passed, 0 failed (new: profile is DataStore-storable) · compile-check 160 files, 0 errors · `rojo build` OK. **Not verified in Studio; DataStore not tested live.**

**Manual checks (owner, Studio):**
1. **Saving:** File → Publish to Roblox (private), then Game Settings → Security → Enable Studio Access to API Services. Play: Output shows `[DataService] Adapter: datastore`; no "NOT SAVING" badge. Earn cash, buy something, stop, Play again → it's all still there.
2. Cast at an animal: it stops walking; move the carrot near its head → it notices every time. Try to drag the carrot into the next (locked) band → it stops at the band edge.
3. While casting, click another animal → "Cancel this cast first"; press Q / Cancel, then click it → works.
4. With a mouse, open Shop / Pets / Advent: no selection box appears and WASD still walks.
5. The plaza has one "Shop" stall (no Plant Shop); its prompt opens the shop.

**Next:** owner approves the polish plan (P1 first needs the 31 icons uploaded) or C2.

## 2026-12-02 — THROW! skill check, Target Practice opens areas, music player, polish P4
**Changes**
- **THROW! meter** on every cast (D-052): time your press, PERFECT ×2 luck (gold glow + sparkles), GOOD ×1, POOR ×0.5. Click / tap anywhere, the THROW! button or R2. The server judges the timing.
- **Target Practice** (D-053): rods no longer lock areas (reverted). The training station is renamed Target Practice; a blue upgrade board beside the target buys the next tier with one click; more Range per second → farther areas.
- **Music** (D-054): shuffled playlist of the owner's 13 Roblox audio ids (one removed-for-copyright id left out); tracks that don't load are skipped; HUD Music button mutes.
- **P4 animations:** rod throws and reels, "+$X" reward pops, placed pets hop in.
- Reviewed the owner's second benchmark video (notes in [[Reference Research]]).

**Files:** `src/shared/Config/{ThrowMeter (new),Music (new),Tuning}.luau`, `src/shared/Core/{ThrowMeter (new),Catch,RodShop,FirstSession}.luau`, `src/shared/Net/Remotes.luau`, `src/server/Cast/CastService.luau`, `src/server/Training/TrainingService.luau`, `src/server/World/WorldBuilder.luau`, `src/server/Dev/TestRunner.luau`, `src/client/Cast/{ThrowMeterUI (new),CastController}.luau`, `src/client/Audio/MusicController.luau` (new), `src/client/Effects/{RodMotion,RewardPop}.luau` (new), `src/client/Training/TrainingController.luau`, `src/client/UI/{Hud,RodShopPanel}.luau`, `src/client/Wildlife/WildView.luau`, `src/client/Main.client.luau`, `tests/{ThrowMeter.spec (new),Cast.spec,RodShop.spec,FirstSession.spec}.luau`, `tools/run-tests.luau`.

**Verified (automated):** 210 tests passed, 0 failed (new: ThrowMeter sweep/zones/multipliers/clamping/timeout; THROW! multiplier scales catch luck; rods never lock areas) · compile-check 173 files, 0 errors · `rojo build` OK. **Not verified in Studio.**

**Manual checks (owner, Studio):**
1. Stand on the casting strip, click an animal: the THROW! bar appears with a sweeping marker. Click when it's in the gold centre → "PERFECT! 2x luck", gold sparkles, the rod throws and the carrot flies out. Try GOOD and POOR too; wait 8 s without pressing → it throws as POOR.
2. Phone emulator: tap anywhere or the THROW! button. Controller: R2.
3. Walk to the circle left of your gate: the sign reads "Target Practice"; the blue board beside the target shows "🎯 Wooden > Stone $500". With $500, click it → toast "Target upgraded!", the board shows "Stone > Copper".
4. Shop: any rod can be bought at any Range.
5. Music starts a few seconds after joining and changes track with a fade; the left **Music** button mutes it. Any `[MusicController] skipped …` warning names a track that couldn't load.

**Next:** P5 cutscenes (egg-launch reveal, first cast), P6 world look; owner uploads music + item icons.

## 2026-12-02 — P5 cutscenes: egg launch, lane fly-over, first pet
**Changes** (D-057)
- **Egg launch:** before the egg bursts it rockets into the sky with a flame trail while "1 in N" climbs to the catch's odds; rarer catches fly higher through clouds, sunset and space (stars). It bursts up there; a flash cuts back to the animal on the ground. Letterbox bars, Skip / B / Esc; reduced motion keeps the ground burst.
- **Lane fly-over:** first time on the casting strip with no catches: the camera flies down the lane (Meadow → Woodland · 120 Range → Wetlands), then "Train at Target Practice to cast farther!". Skippable.
- **First pet:** placing your very first pet orbits the camera around it with its $/s.

**Files:** `src/shared/Config/Hatch.luau`, `src/shared/Core/HatchLaunch.luau` (new), `src/client/Cast/{Cutscene (new),IntroShots (new),WorldHatch,CastCamera,CastController}.luau`, `src/client/UI/EggHatch.luau`, `src/client/Main.client.luau`, `src/server/Dev/TestRunner.luau`, `tests/HatchLaunch.spec.luau` (new), `tools/run-tests.luau`.

**Verified (automated):** 214 tests passed, 0 failed (new: launch plan caps, counter climbs 1 → N, altitude easing, sky layers) · compile-check 177 files, 0 errors · `rojo build` OK. **Not verified in Studio** (camera motion, timing and look need a playtest).

**Manual checks (owner, Studio):**
1. New player (or a test account with no catches): walk onto the casting strip → black bars, the camera flies down the lane with area captions and comes back. Press Skip / B / Esc on a second try (rejoin) to check skipping.
2. Catch an animal: after the size words, the egg launches upward with a flame trail; "1 in N" counts up at the top; a rarer catch (big size or a mutation) goes on longer and the screen turns sunset / space with stars. It bursts in the sky, flashes, and the animal stands on the ground with its name.
3. Turn on Reduced Motion (Roblox settings) → no launch, the egg bursts on the ground.
4. Place your first pet → the camera circles it with "Your first pet! It earns $X/s".

**Next:** P6 world look (lighting/atmosphere, lane props and foliage, plaza dressing).

## 2026-12-02 — P6 world look: lane and plaza dressing, colour grade, clouds
**Changes** (D-058)
- Every lane area now has themed stud props in clumps along its edges (bushes and flowers in Meadow, pines, logs and mushrooms in Woodland, reeds in Wetlands, cacti and bones in the desert bands, glowing crystals further out), kept out of the animals' paths and burrow walkways.
- Plaza: lanterns with warm light and colourful bunting along the lane side, flower boxes by the stalls, benches with flower boxes in the free corners.
- Softer, warmer colour grade and drifting clouds over the golden-hour sky.

**Files:** `src/shared/Config/Decor.luau` (new), `src/shared/Core/Scatter.luau` (new), `src/server/World/{Decor (new),WorldBuilder,Atmosphere}.luau`, `src/server/Dev/TestRunner.luau`, `tests/Scatter.spec.luau` (new), `tools/run-tests.luau`.

**Verified (automated):** 219 tests passed, 0 failed (new: scatter inside/keep-out/spacing/determinism/big-first, row spacing) · compile-check 181 files, 0 errors · `rojo build` OK · lane prop count simulated with the real layout: 256 props (27–28 in each of the first three bands). **Not verified in Studio** (look, light, performance on a phone).

**Manual checks (owner, Studio):**
1. Output shows `[Decor] lane: N props in 15 bands` and `[Decor] plaza: N lanterns, 3 benches`.
2. From the casting strip, look down the lane: clumps of props line both edges; animals still walk out of the burrows and across freely; clicking an animal behind a bush still works.
3. Plaza: lanterns with bunting between them, flower boxes beside the Shop and Sell stalls, benches in the corners; you can walk from every gate to the casting strip without getting stuck.
4. Clouds drift in the sky; colours look a bit richer and warmer.
5. Phone emulator: frame rate stays smooth looking down the lane.

**Next:** polish plan done except P1 (shop item pictures, needs the 31 icons uploaded). Then Milestone C2 or the proposed extras (speed trail, Index silhouettes with area rewards, "Pen full!" quick-upgrade bar).

## 2026-12-02 — C2 durable catches + video extras (Pen full bar, speed trail, Index rewards)
**Changes** (D-059 – D-062)
- **C2:** a catch is saved about 2 s after it lands (at most one extra save per 15 s); leaving while the animal is eating keeps it; on the next join a **"While you were away…"** card lists catches you never saw hatch. **Save v9** (additive: `unseen`, `indexClaimed`; old saves load as before).
- **Pen full!** bar with a one-tap **+2 PEN** button when the pen is full and an animal is waiting.
- **Speed trail** behind every running player, in the colours of their rod.
- **Index rewards:** finish an area's 12 animals → gift button **CLAIM!** in the Index (Meadow $250, Woodland $1K + 1 Lucky Snipe…); red "!" on the Index square when one waits.

**Files:** `src/server/Data/{ProfileSchema,DataService}.luau`, `src/server/Cast/CastService.luau`, `src/server/Shop/RodService.luau`, `src/server/Habitat/IndexRewardService.luau` (new), `src/server/Main.server.luau`, `src/server/Dev/TestRunner.luau`, `src/shared/Core/{Catch,IndexRewards (new)}.luau`, `src/shared/Config/{Tuning,IndexRewards (new)}.luau`, `src/shared/Net/Remotes.luau`, `src/client/Cast/CastController.luau`, `src/client/UI/{MissedCard (new),PenFullBar (new),IndexPanel,Hud}.luau`, `src/client/Main.client.luau`, `tests/{Cast,ProfileSchema,IndexRewards (new)}.spec.luau`, `tools/run-tests.luau`.

**Verified (automated):** 225 tests passed, 0 failed (new: catch stays unseen until acknowledged, v8 → v9 migration, Index reward ready/claim once/Lucky from band 2/repair) · compile-check 187 files, 0 errors · `rojo build` OK. **Not verified in Studio** (saving timing, leave-mid-eat, UI layout, trail look).

**Manual checks (owner, Studio):**
1. Catch an animal: Output shows a save about 2 s later (`[DataService]` save line), not only at autosave.
2. Start a cast and leave the game while the animal is eating (Crunch!): Output says `left while it was eating: kept …`. Rejoin → after ~3 s a **While you were away…** card lists it; it is in your bag; OK closes it and it doesn't come back next join.
3. Fill the pen, then catch another animal: a green **Pen full!** bar with **+2 PEN $X** appears above the tray (above the carry bar while carrying); tap it to buy; "×" hides it.
4. Run around: a short coloured trail follows you (Twig Caster green → brown; buy Bamboo → it turns pale green); other players see yours.
5. Index: each area has a gift button at the end of its progress bar showing the reward; with all 12 Meadow animals found it turns gold **CLAIM!** and the Index square shows a red "!"; claiming adds $250 (toast) and the button turns green ✓ Claimed.

**Next:** P1 shop pictures (needs the 31 icon uploads); C3 Sell Stall + Place Best; tuning the next bands so more Index rewards become reachable.

## 2026-12-02 — C3 selling, favourites, Sell Stall, Bag full bar
**Changes** (D-063)
- **Sell:** bag cards in My Animals have **Sell $X** (60 s of the animal's income). Special animals (Uncommon+, BIG+, mutated, or your last of a kind) ask first.
- **Favourites:** a ♥ on every card; favourites never sell (no Sell button).
- **SELL ALL** next to PLACE BEST sells your plain duplicates after one confirmation (keeps favourites, special animals, residents, the one you carry and one of each kind).
- **Sell Stall** on the plaza: walk up and press E / X / tap to open My Animals.
- **Bag full!** red bar with SELL ALL and OPEN BAG when the bag holds 60.
- No save change (`favorite` already existed in every record).

**Files:** `src/shared/Core/Sell.luau` (new), `src/shared/Config/{Economy,Tuning}.luau`, `src/shared/Net/Remotes.luau`, `src/server/Habitat/HabitatService.luau`, `src/server/Dev/TestRunner.luau`, `src/client/UI/{BagPanel,ConfirmDialog (new),BagFullBar (new)}.luau`, `src/client/Main.client.luau`, `tests/Sell.spec.luau` (new), `tools/run-tests.luau`.

**Verified (automated):** 230 tests passed, 0 failed (new: price, plain sale + unseen cleanup, valuable needs confirm, residents/favourites never sell, Sell All keeps the right animals) · compile-check 191 files, 0 errors · `rojo build` OK. **Not verified in Studio** (window layout with the wider cards, dialog on controller, stall prompt).

**Manual checks (owner, Studio):**
1. Catch two plain Common chicks. My Animals: each bag card shows ♡, **Sell $120** and **Place**. Sell one → toast "Sold Chick for $120", cash goes up, the card disappears.
2. Sell the last chick → a confirmation card ("Sell your Chick? … You can't get this one back"); Cancel / B keeps it, **Sell** sells it.
3. Tap ♡ on an animal → it turns ♥ and its Sell button disappears; tap again to undo.
4. With a few duplicates, **SELL ALL** → "Sell N animals for $X?" → Sell All → toast "Sold N animals for $X"; favourites, BIG / mutated / Uncommon animals and one of each kind are still there.
5. Walk to the **Sell Stall** on the plaza → prompt "Sell animals" → My Animals opens.
6. (Optional, needs 60 animals) Bag full → red **Bag full! 60/60** bar above the tray with SELL ALL / OPEN BAG; catching is refused until there's room.
7. Controller: in the confirmation card the selection starts on Cancel; B closes only the card, a second B closes the window.

**Next:** C4 Index (clues, discovered variants, odds per area) or C5 Settings; P1 shop pictures after the icon uploads.

## 2026-12-02 — C4 Index: area tabs, variants found, odds, clues, NEW stickers
**Changes** (D-064)
- 15 **area tabs** with n/12, 🔒 + Range, 🎁, ✓ and a red NEW dot; LB / RB switch.
- Each discovered animal shows **caught ×n**, the **sizes and mutations you've found** (lit pips / gems) and your **best catch** with its collection label. Tap the Sizes or Mutations row for **your odds** of the missing ones with your rod.
- Missing animals show a **clue** (24 written for Meadow / Woodland) plus rarity, bait and Range; animals not in the lane yet say so.
- **NEW** stickers on fresh discoveries until you open their area; the Index "!" lights for them.
- Bottom line: Discovered n/180 · Variants n/1,980.
- **Save v10** (additive: `indexLog`, `indexLogBackfill`). Old saves are filled once from the animals owned.

**Files:** `src/shared/Core/{IndexLog (new),Catch}.luau`, `src/shared/Config/{IndexClues (new),Tuning}.luau`, `src/shared/Net/Remotes.luau`, `src/server/Data/ProfileSchema.luau`, `src/server/Cast/CastService.luau`, `src/server/Habitat/IndexRewardService.luau`, `src/server/Dev/TestRunner.luau`, `src/client/UI/{IndexPanel,Hud}.luau`, `tests/{IndexLog (new),ProfileSchema}.spec.luau`, `tools/run-tests.luau`.

**Verified (automated):** 235 tests passed, 0 failed (new: log counts / sizes / mutations / NEW, best by benchmark, markViewed, backfill without NEW, Catch.apply integration incl. repeated txn, v9 → v10 migration and repair) · compile-check 194 files, 0 errors · `rojo build` OK. **Not verified in Studio** (tab strip scrolling, panel layout at phone size, controller LB / RB).

**Manual checks (owner, Studio):**
1. Existing save: on join Output prints `Index log filled from the animals owned (N variants)` once; rejoin → it doesn't print again.
2. Open the Index: 15 tabs; Wetlands and beyond show 🔒 with their Range; Meadow shows n/12.
3. Catch a species you've never caught → the Index square gets a red "!"; open the Index → it opens on that area, the card has a **NEW** sticker and the tab a red dot. Close and reopen → the sticker is gone.
4. Click a discovered animal: "caught ×n", lit pips for the sizes / mutations you've had, "Best: … · Special (1 in 40)". Tap the **Sizes** row → "🎲 Twig Caster: BIG! 1 in 3 · …"; buy a better rod → the odds improve.
5. Click a "???" Meadow animal → a 💡 clue, its bait and rarity. A Wetlands animal → "Not in the lane yet".
6. Bottom line shows "Discovered n/180 · Variants n/2K".
7. Controller: LB / RB move between areas.

**Next:** C5 Settings (sound, reduced motion, particles, labels, skip reveals); P1 shop pictures after the icon uploads.
