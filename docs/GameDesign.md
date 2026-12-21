# Game Design — Attract an Animal (V6)

> Source of truth: [[Attract_an_Animal_Master_Prompt_V7]] (approved 2026-12-02, D-017). This note is a working summary; where they differ, the brief wins. Tunable numbers live in code (`src/shared/Config/*`, planned) and are linked here once built. Old design: [[GameDesign (M1 brief)]] (archived).
> Hub: [[Attract an Animal]] · Art: [[Art Direction]] · Plan: [[Roadmap]] · First milestone: [[First Playable]] · Assets: [[Asset Registry]]

## 1. Pitch
Spot an animal down a long lane of biomes, swing its favourite food above its nose, watch it take the bite, and see that exact animal on your catch card. Back home it noses through the carrot patch you planted and earns you cash. **Make those ten seconds work before the catalogue grows.**

## 2. Core loop
Plant bait (permanent) → walk to the casting platform → pick a wild animal in a reachable band → guide the lure above it → it bites → server commits the catch → dice + voxel egg reveal → **Place at home** (earns cash/s) or **Keep in bag** → spend cash on rods, bait plants, training station, capacity → gain **Range** (from catches or training) → unlock the next biome band.

## 3. Map (graybox defaults)
- Max **6 players**, 6 fenced 56 × 56-stud habitats in **one straight row** on the X axis, 4-stud gaps, same front edge.
- 24-stud plaza in front; casting platform across it; ~100-stud-wide **lane** along +Z with **15 biome bands**, framed by stepped earth/grass cliffs; each band has its own silhouette, ground palette and Range marker.
- Shops at the sides: rod shop, plant shop, sell stall, index, leaderboard.
- Each plot: training station at the front, crop area, resident spaces, owner/income sign ("0/4 animals"), capacity control. Plot slots are numbered separately from players; a 7th player goes to another server.

## 4. Catching (server state machine)
`ready → aiming → lure out → target interested → eating → committed`; reveal is client presentation only.
- Input: mouse points/drags lure; touch taps a target or drags; controller cycles targets in the focused band, stick adjusts, confirm. Same generous feeding region above the animal for all.
- Locked targets show both conditions (e.g. “Woodland · 120 Range”, “Strawberry bait · tier 2”).
- At interest the wild instance is reserved briefly; contesters are shown another animal. Before the bite the server rechecks target, Range, bait, bag space, active cast. Rod/bait tiers are snapshotted per cast. A miss consumes nothing.
- Every animal has a stable unique ID; every catch a repeat-safe transaction ID; animal + journal + rewards + receipt are saved together and acknowledged before “owned”.

## 5. Equipment and progression (one job each)
| System | Job | Tiers |
|---|---|---|
| Range | Opens lane bands (Meadow 0 → Celestial **1No**) | 15 bands |
| Bait (permanent crops) | Opens species within reachable bands; +(b−1)% grade bump per draw | 15 plants (Carrot free) |
| Rods | Dice (quality weight) + base Range gain | 16 (Twig Caster free) |
| Training station | Multiplies training gain (personal, enter circle → Train, ~1 tick/s) | 12 (Wooden free) |
| Habitat capacity | How many residents earn income | start 4, +2 up to 20 (prototype) |

**Dice:** tier n → gold = ⌊n/2⌋, white = n mod 2; white = 1 grade draw, gold = 2; keep the best. Grade odds table by highest biome unlocked; guarantees: Legendary+ by 6th lifetime catch, Divine on 12th consecutive eligible catch from Enchanted Forest.

**Grades:** Common, Uncommon, Rare, Epic, Legendary, Mythical, Secret, Divine (cash × 1, 1.15, 1.35, 1.6, 2, 2.4, 3, 4).

**Traits (stack):** one size (Tiny … Cosmic Size, 10 steps), Shiny flag, any set of Silver/Gold/Diamond/Cosmic Finish. Variant-rarity badge (Standard/Special/Exceptional/Prestige/Showpiece) from a fixed comparison profile.

**Income:** species base × grade × size × Shiny × each material, integer hundredths, round down once. Check examples: rabbit $10/s → **$480/s** (Divine + Huge + Shiny + Diamond), **$1,920/s** with Cosmic Finish.

**Range payout:** catch = D / (6m), station tick = D / (75m), scaled by (3v + 5u)/(4v + 4u), integer ceiling. Exact big integers (canonical decimal strings, base-1000 limbs), US short-scale suffixes (K … No), truncated display with two decimals.

## 6. Content
15 biomes × 12 species = **180 species**; 16 rods; 15 bait plants; 12 stations — full tables in [[Attract_an_Animal_Master_Prompt_V7#11. Full release content tables]]. A roster row is not a shipped model: track data, model, animation and in-game verification separately in [[Asset Registry]].

## 7. Habitat life
Residents earn only while placed; idle + one environmental behaviour each (rabbit inspects nearest carrot, duck paddles in a pond, chick pecks by a fence), with a fallback when objects move. Rearranging never loses animals, bait or earnings eligibility. Visitors may inspect; edits, sales, training and income are owner-only. Favourite protects from sale; valuable sales confirm.

## 8. First session (target)
Spawn at own habitat, see Meadow animals → plant free carrot (equips carrot bait, “Aim above an animal”) → cast at a chick or rabbit → reveal → place → income rises → next decision (bait, rod, training, another catch) with the next biome marker in view. Start $0; $25 per valid catch + $75 first discovery; starter chick $2/s; first Meadow catch +20 Range; ~6 catches reach Woodland.

## 9. Out of scope (later backlog)
Offline earnings, trading, breeding, rebirths, events. **No** paid rolls, near-miss effects, bait depletion or compulsory daily streaks.

## 10. What carries over from M1
Plot ownership, placement grid and rules, secure remotes, session-locked data, shared tick, clue card and test tooling — see the reuse map in [[Roadmap#Reuse map (existing code → V6)]].
