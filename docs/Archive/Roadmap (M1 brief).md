> [!warning] **Archived 2026-12-02** — superseded by [[Master Prompt V6]] (D-017). Kept for history; do not build from it. Current notes: [[Attract an Animal]].

# Roadmap — Attract an Animal

> Milestones follow the [[Master Prompt]] (M1–M4); M0 was project foundation. Each sub-milestone is independently testable, ends runnable, and gets a local Git checkpoint. Hub: [[Attract an Animal]]

| # | Milestone | Status |
|---|---|---|
| M0 | Project foundation (Rojo, CLAUDE.md, docs, Git, tools verified) | ✅ Done 2026-12-01 |
| M1 | **Rabbit** — plot, placement, rabbit visits, settles, digs | 🔨 Built — M1.1–M1.3 owner-tested; M1.4 built, M1 sign-off pending |
| M2 | **Pond** — buy pail, fill hollow, frog, reed, lily, field guide, verified save/rejoin | Planned |
| M3 | **Shared habitat playtest** — four plots, visits, phone layout, performance, first LihFolk dressing | Planned |
| M4 | **Expand after observation** — 3 unguided playtests, fix top confusion, dragonfly + one woodland branch | Planned |

## M1 — Rabbit (one sub-milestone per session; ~4 sessions)
| Step | Deliverable | Test that proves it | Checkpoint |
|---|---|---|---|
| **M1.1 Framework + world** ✅ done 2026-12-01 (Lune 40/40; Studio playtests #1–#2 fixed spawn, flicker) | Bootstrap; `Net/Remotes` + `Guard`; Config tables; `Grid`; `ProfileSchema` v1; `DataService` with `MemoryAdapter`; `WorldBuilder` (trail, kiosk, 4 graybox plots, fences, banks); `PlotService` (assign, spawn at gate facing patch); coins HUD stub | Unit: Grid, ProfileSchema, plot assignment. Studio: Play → you spawn inside your gate; 2-client local server → two different plots | `feat: M1.1 framework, world and plots` |
| **M1.2 Placement** ✅ done 2026-12-01 (Lune 58/58; owner Studio test passed) | Starter grants (bush, grass); `PlacementService` (place/move/rotate/store, occupancy, reachability, reasons); `PlacementController` (touch tap→preview→confirm, mouse); tool tray; berry bush growth poses + ripening | Unit: placement validation, Reachability. Studio: checklist #2, #10, #11 | `feat: M1.2 grid placement` |
| **M1.3 Rabbit encounter** ✅ done 2026-12-01 (Lune 84/84; owner Studio test passed) | `Ecology/Predicates`; `EcologyService`; Rabbit state machine (arrive → visit → settle → dig); `EconomyService` ledger + one-time +20; `FeatureService` hollow; `AnimalView` primitive rabbit (folded ear, coral tips, hop + double tail bob, ear twitch) | Unit: predicates, state machine, payout idempotency. Studio: checklist #3–#9, #12 | `feat: M1.3 rabbit encounter` |
| **M1.4 Clue + tutorial polish** ✅ built 2026-12-01 (Lune 93/93; M1 sign-off playtest pending) | `TutorialService` steps `plant_bush`→`inspect_hollow`; pinned clue card with Show me, dismiss/resume; journal states Unknown/Seen/Resident + stamp toast; inspect hollow; phone layout pass; Studio-only setup notes | Full M1 checklist in [[First Playable]] | `feat: M1 complete` + tag `m1` |

## M2 — Pond (~3 sessions)
- M2.1 Pail offer at plot sign (defer rule), pour tool, water fill animation, pond record derived from hollow.
- M2.2 Frog (eyes surface → bank hop), reed residency, lily interaction, dragonfly clue, frog reward.
- M2.3 Field guide notebook UI (two entries); `DataStoreAdapter` with lease; save/rejoin across the whole chain — two consecutive rejoins and switching plot slots — on a test experience.

## M3 — Shared habitat playtest
Four plots populated, neighbour visits and inspect, owner-only edits/payouts, return-to-plot action, phone layout polish, one optional arrangement choice with visible payoff, mobile FPS measurement, LihFolk fences/rocks/sky/materials after owner uploads, full acceptance table from the master prompt.

## M4 — Expand after observation
Observe three first-time players (no coaching); record pauses, what they think attracted the rabbit, whether they can explain the pond. Fix the largest confusion. Then dragonfly and one woodland branch.

## Requirements and blockers
| # | Item | Needed by | Owner action | Status |
|---|---|---|---|---|
| R1 | **Lune** (pure-Luau test runner) via Aftman, so Claude can run unit tests | M1.1 | Approve install | ✅ Approved and installed (0.11.2) |
| R2 | Studio playtests after each sub-milestone (Claude cannot run Studio) | Every step | Run checklist, report results | Ongoing |
| R3 | Separate **test experience** published with *Enable Studio Access to API Services* for DataStore save/rejoin | M2.3 | Publish test place, enable setting | Not started |
| R4 | Sounds (rustle, thumps, plop, pour) from Roblox-licensed audio | M2–M3 | Choose sounds and give IDs (never invented) | Not started |
| R5 | Upload chosen LihFolk meshes/textures as private assets | M3 | Upload, record IDs in [[AssetList]] | Not started |
| R6 | Phone for FPS measurement | M3 | Test device | Not started |
| R7 | Three first-time playtesters | M4 | Recruit | Not started |
