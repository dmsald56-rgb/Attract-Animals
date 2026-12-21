# First Playable — Milestone A (V6)

> Plan approved 2026-12-02. **A1 built** (automated). **A1–A6 built — Milestone A complete in code** (automated tests; Studio sign-off pending, see the latest [[Progress]] entry). Next: Milestone B. Brief: [[Attract_an_Animal_Master_Prompt_V7#3. First session from the player's point of view]] · Steps: [[Roadmap#Milestone A split (one sub-milestone per session)]] · Old M1 note: [[First Playable (M1 brief)]] (archived)

## Goal
From a fresh test profile, a player gets a resident earning cash **without waiting or editing values**. Build is labelled “Test data (memory)”.

## First session flow
| Moment | Player does | Sees | Tutorial step |
|---|---|---|---|
| Spawn | Stands at the front of own habitat | Meadow across the plaza with ≥ 2 moving animals; sign “0/4 animals”; rod + free carrot owned | `look_meadow` |
| Plant | Taps the highlighted empty bed | Chunky orange carrot with 3 stepped leaves pops in; carrot bait equipped; “Aim above an animal” | `plant_carrot` |
| Cast | Walks to the platform, picks a chick or rabbit, moves the lure above it | Cube carrot on the line; cue when high enough; head turns (noticed); reach up; crunch (bite) | `cast` |
| Reveal | Watches or skips | Rod dice → voxel egg grows (size cue) and cracks → name, grade, size, traits, cash/s | `reveal` |
| Place | Taps **Place at home** (or Keep in bag) | Animal appears in the habitat; sign shows income/s; cash rises | `place` |
| Next choice | Picks a goal | Next-upgrade hint (bait/rod/training/catch) and Woodland marker in view | `next_goal` |
Steps resume from actual state (planted early, placed from bag, reconnect, skipped reveal).

## Starting values (configurable)
$0 start · $25 per valid catch · +$75 first discovery · chick $2/s base · first Meadow catch +20 Range · capacity 4 · ~6 catches to Woodland (120 Range).

## Test checklist (filled in per sub-milestone)
| # | Test | Pass when | Verified |
|---|---|---|---|
| 1 | Pure core (A1) | Lune: dice tiers 1–16, odds rows = 100 %, guarantees, $480/s and $1,920/s, BigNum + display one below each gate | ✅ automated (Lune 132/132, 2026-12-02); no Studio part |
| 2 | Six plots (A2) | 6 plots in a row, own-plot spawn, 7th player refused | ◐ built 2026-12-02; layout Lune-tested (5 tests); Studio check pending |
| 3 | Carrot (A3) | Plant, move, store → carrot bait stays unlocked | ◐ built 2026-12-02; rules Lune-tested (7 crop + 2 save tests); Studio check pending |
| 4 | Cast (A4) | Mouse, touch and controller each catch a chick; miss consumes nothing | ◐ built 2026-12-02; timing/commit rules Lune-tested; Studio check pending |
| 5 | Contest (A4) | Two players, one animal: one gets it, other sees another target | ◐ built (reservation + suggestion); Studio 2-player check pending |
| 6 | Reveal (A5) | Skip and reduced motion still show the plain card; reward granted once | ◐ built 2026-12-02 (reveal is presentation only); Studio check pending |
| 7 | Income (A5) | Placed resident raises cash/s; store settles once; empty habitat earns 0 | ◐ rules Lune-tested (5 tests); Studio check pending |
| 8 | Full bag | Bag full blocks feeding before the bite | ◐ refused at start and before the bite (Lune-tested rule); Studio pending |
| 9 | Phone layout | Lure and animal stay central, nothing under top bar/joystick/jump | ☐ |
| 10 | Acceptance shots | Six plots across plaza; carrot over rabbit | ☐ owner Studio captures |
| 11 | First-session guide (A6) | Prompts: Plant → Walk → Aim → Place → next goal; reconnect resumes | ◐ Lune-tested (3 tests); Studio pending |
