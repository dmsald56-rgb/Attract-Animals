# Attract an Animal

> **Pitch (V6):** Spot an animal down a lane of biomes, swing its favourite food above its nose, and see that same animal on your catch card — then watch it nose through the carrot patch at home while it earns you cash.

## Active brief
**[[Attract_an_Animal_Master_Prompt_V7]]** — adopted 2026-12-02 (D-033). Reference benchmark notes: [[Reference Research]]. Superseded: [[Master Prompt V6]], [[Master Prompt (M1 brief)]] (archive).

## Current milestone
**Milestone A · First playable** built in code (Studio sign-off pending). **Milestone B · First upgrade**: **B1** rod shop, **B2** plant shop + bait switch, **B3** training station built 2026-12-02 (Studio checks pending). **B4** cow, sunken lane with burrows, rarity tags, first-catch showpiece and pen upgrades built 2026-12-02 (Studio checks pending; Woodland focus deferred). New pets follow [[Animal Blueprint]]. **B5** visitors, inspect and phone layout pass built 2026-12-02 (Studio checks pending) — **Milestone B complete in code**. **C1 DataStore saving** built 2026-12-02 (owner: publish + enable Studio API access). Polish P2–P6 built. **C2 durable catches** (save v9) + video extras (Pen full bar, speed trail, Index area rewards) built 2026-12-02 (Studio checks pending). **C3 selling** (Sell, ♥ favourites, Sell All, Sell Stall, Bag full bar) built 2026-12-02 (Studio checks pending). **C4 Index** (area tabs, variants found, odds, clues, NEW stickers; save v10) built 2026-12-02 (Studio checks pending). Next: C5 Settings or P1 ([[Roadmap]]).

## How to play the current build
1. Terminal in the project folder: `rojo serve` → Studio → Rojo plugin → **Connect** → **Play**.
2. Tap the orange 🥕 **Plant** square (bottom) → your carrot pops into a bed; “🥕 Carrot bait” shows.
3. Walk onto the glowing orange **casting strip** at the lane edge; click / tap / R1+R2 a chick or rabbit and time the **THROW!** bar (click / tap anywhere, the THROW! button or R2: gold centre = PERFECT ×2 luck, green = ×1, red ends = ×0.5), then hold the carrot above it until **Crunch!**
4. **Hatch:** your rod's dice roll in the middle of the screen (more dice = wilder roll), the egg grows through the sizes (BIG!, LARGE!…), shows at most one mutation (Silver, Gold, Ruby, Rainbow) and bursts; then you are sent home **carrying** the animal → **Place in pen** or **Keep in bag**.
5. At home it earns cash per second (left: 🎯 Range, 💵 Cash, +$/s).
6. **Shop** square (left) or the Shop stall on the plaza: buy the **Bamboo Rod** ($250, 1 gold die), then the **Vine Caster** ($1K, gold + white). The bottom tray shows your rod.
7. **Shop → Plants:** buy a Strawberry, tap the 🍓 Plant card, tap the bait line to switch bait.
8. **Target Practice:** stand on the round pad in front of your fence → **Train**: a carrot flies at the target every second, “+2 Range” floats up. More Range opens farther areas to cast into. Upgrade the target with one click on the blue `🎯 Wooden > Stone` board beside it (or the panel's Upgrade button); **Leave** to stop. Rods don't lock areas.
9. Animals you can't catch yet glow **red** with the reason when you point at or tap them; every animal you point at (or dangle the carrot over) shows its **name and rarity** above its head.
10. The lane is a canyon below the platform under a golden sun: animals pop out of a burrow in one wall, cross the lane and disappear into the burrow on the other side; new ones keep coming. Your very first catch is at least **1 in 50**.
11. **Pets** (🐾, right) → **+2 Pen**, or a click on the wooden `🐾 4 > 6` board in front of your plot, buys more pen space: $250, $800, $2.5K…, up to 20. Left: **Shop**, **Index**, **Luck** and **Advent**; ⚙ Settings is at the top right.
12. **Luck** shows your dice and the chance of every mutation and size (average, best roll, Lucky Snipe). The **Lucky Snipe** Robux item is not on sale yet.
13. **Advent** (red "!" when ready): open one door a day for cash or Lucky Snipes, 24 doors until Christmas Eve.
14. Your rod is in your hand; late rods (Magma and up) and late plants (Moonflower and up) glow with particles and spinning rings.
15. **Visit** (left, blue) lists other players' habitats → **Visit** takes you to their gate (banner: **Go home**). Tap any animal to see its rarity, size, mutation and $/s (controller: Y).
16. **Cutscenes:** your first time on the casting strip the camera flies down the lane; every hatch launches the egg into the sky while "1 in N" climbs (rarer = higher, into space); your first pet gets a camera orbit. Skip / B / Esc skips.
17. Background music plays (13 tracks, shuffled); the left **Music** button mutes it.
18. **Pen full!** When your pen is full and you bring an animal home, a green bar offers **+2 PEN** in one tap.
19. A coloured **trail** follows you when you run (colours of your rod).
20. **Index rewards:** discover all 12 animals of an area → the gift button at the end of its progress bar turns gold **CLAIM!** (red "!" on the Index square). Meadow pays $250, Woodland $1K + a Lucky Snipe.
21. If you leave mid-catch or crash after a catch, the next join shows **While you were away…** with the animals you kept.
22. **Selling:** in **My Animals** each bag animal has **Sell $X** (60 s of its income) and a ♡ heart (♥ = never sell). Special animals (Uncommon+, BIG+, mutated, your last of a kind) ask first. **SELL ALL** sells plain duplicates. The plaza **Sell Stall** opens the same window; a red **Bag full!** bar appears when the bag holds 60.
23. **Index:** 15 area tabs (🔒 shows the Range needed); each animal you've caught shows how many, which sizes and mutations you've found and your best catch; tap the Sizes / Mutations row for your odds of the missing ones. "???" animals show a 💡 clue; fresh discoveries get a **NEW** sticker (and a red "!" on the Index square).
Unit tests: `lune run tools/run-tests` (235 passed).

## Next action
Next build: **C5** Settings; P1 shop pictures after the icon upload. Owner: Studio checks for C2, the extras, C3 and C4 in the latest [[Progress]] entries. Owner: publish the place privately and enable Studio Access to API Services so progress saves; approve the polish plan (P1–P6) in [[Roadmap]]; Studio checks in the latest [[Progress]] entries; upload the 31 item FBX/icons privately and create the Lucky Snipe developer product ([[Asset Registry#Items (plants + rods), owner prompt 2026-12-02]]); review and approve the **V7 implementation plan** in [[Roadmap]]; playtest the current build (checklists in the latest [[Progress]] entries), including the Milestone A sign-off. Next build steps: voxel models for the remaining Meadow and Woodland species (live in Blender), then **Milestone C** (C1 DataStore needs a private test place). Owner: Studio checks in the latest [[Progress]] entry; for music, download the three Kevin MacLeod tracks from incompetech.com and upload them privately ([[Asset Registry#Audio]]).

## Notes
| Role | Note |
|---|---|
| Active brief | [[Attract_an_Animal_Master_Prompt_V7]] |
| Game design (V6 summary) | [[GameDesign]] |
| First Playable (Milestone A) | [[First Playable]] |
| Art Direction (stud voxel) | [[Art Direction]] |
| Asset registry + licences | [[Asset Registry]] |
| Roblox Implementation | [[Architecture]] |
| Build Log | [[Progress]] |
| Milestones, reuse map, risks | [[Roadmap]] |
| Decision log | [[Decisions]] |
| Bugs | [[Bugs]] |
| Archived (M1 brief) | [[GameDesign (M1 brief)]] · [[Art Direction (M1 brief)]] · [[First Playable (M1 brief)]] · [[Roadmap (M1 brief)]] · [[AssetList (M1 brief)]] · [[Master Prompt (M1 brief)]] |

## Tools and skills
- Art: `lihfolk-stud-voxel` skill (headless Blender 5.3) + Blender MCP. UI: `folk-stud-ui` skill. Knowledge + assets: owner's LihFolk vault (start at `000 Home`) — **vault first** (D-018).

## Resume checklist (for Claude, “continue Attract an Animal”)
Read this hub → latest [[Progress]] entry → [[First Playable]] for Milestone A. Code and verified tests are the source of truth for current behaviour.
