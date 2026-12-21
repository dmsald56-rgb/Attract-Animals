# Attract an Animal! — Master development prompt V7

> **V7 replaces V6** (owner, 2026-12-02). Formerly named *Grow a Habitat!*. Every approved V6 content table and technical requirement is kept below unchanged in meaning; V7 adds the reference-game benchmark, the voxel-pet rule for every animal, fidelity passes, the asset production pipeline and launch readiness. Earlier briefs stay in the archive for history.

Build **Attract an Animal!**, a finished, optimized, production-quality Roblox wildlife-collection simulator for PC, phone, tablet and controller — not a prototype. I want the fun of spotting a particular animal, guiding its favorite food toward it, watching an egg hatch where it stood, and bringing that animal home to a habitat my friends can visit. The most important ten seconds: I spot a rabbit, swing a big square carrot above its nose, watch its ears turn toward the food, see the egg crack on the spot, and see that same rabbit — name in its rarity colour — on my catch card. Back home, it noses through the carrot patch I planted and earns cash every second.

I am developing on Windows with Claude Code, Obsidian, Rojo, Blender (Blender MCP) and Roblox Studio. Address me as the project owner. Write instructions I can follow even if I have never used the tool before. Preserve compatible work, my tool configurations and existing player data.

## 0. Gameplay summary (unchanged from V6)
Catch animals with upgradable rods and permanent food bait; place them in your personal habitat to earn passive cash every second; upgrade rods, bait and personal training stations to increase Range; unlock increasingly rare animals across the lane. Fixed scope: **6 players per server, 6 plots in one straight row, 15 biomes, 180 animals, 16 rod tiers, 15 bait tiers, 12 training station tiers, white and gold dice, Range up to 1No, stackable mutations and size variants.**

## 1. Sources of truth
| Decision | Source of truth |
|---|---|
| Mechanics, tier counts, numbers, content tables, collection axes | This brief (sections 3–11) and my later explicit changes |
| Genre conventions and the polish bar | **Snipe For Animals** (Marde Studios, Roblox place 134649509355224) as a *benchmark* — see section 1A |
| Visual style | Section 5 + 5A: chunky stud-voxel toy world; Grow a Garden for crop/plot readability |
| Reusable models, UI, textures, scripts, animations, notes | My LihFolk Obsidian vault and asset pack, searched first (section 2) |
| Missing models / interfaces | LihFolk Stud Voxel Pack + Blender MCP (models), Folk Stud UI (interfaces) |
| Project paths, mappings, tools, test status | Files and tools actually present in the project |
| Prices, rates, durations, probability curves | Starting values here, tuned after recorded playtests |

### 1A. Reference game: benchmark, not a copy
Use Snipe For Animals to understand what players of this genre expect and how polished it must feel: a range-gated lane of zones, a reticle/aim moment, dice that roll luck after the hit, an egg reveal with odds, a pen that pays per second, training stations that raise Range, a hub with shop, sell and reward points, floating gain numbers, popups for new unlocks, and a clean cartoon presentation. Study as many public screenshots, guides and gameplay videos as needed and keep a research ledger (what was observed, where, which of our features it informs).
**Never copy** its name, logo, branding, characters, animal designs, UI layouts, icons, building designs, map layout, sounds, music or any asset; never rip or trace its art. Match its *level* of polish with our own original designs (lure-and-bait instead of shooting, our habitats, our voxel animals, our Folk Stud UI). Anything we ship is original, owner-made or licensed (LihFolk licence: private uploads, no redistribution).

## 2. Obsidian vault first (mandatory, before creating anything)
Start at **000 Home** in my LihFolk Vault V2, follow its indexes, the asset pack `INDEX.md` and catalogues, and the installed skills' examples. Open the real files (previews, .glb/.blend, scripts, code), not just notes. Order: reuse if suitable and licensed → adapt if minor → build an original with the Stud Voxel Pack / Blender MCP → from scratch only when nothing fits. Reference-only or unclear-licence items lend methods, never files. Never modify original vault files. Record every useful find and every asset in the project's Asset Registry (name, category, source path, preview, licence, use, reuse status, modifications, Blender source, Roblox export, status). Never claim an asset is available, licensed or working without checking it.

## 3. First session from the player's point of view

1. Spawn at the front of your own habitat. Across the plaza you can see the Meadow and at least two moving animals. Your owner sign reads “0/4 animals.” The rod and free carrot plant are already yours.
2. Tap a highlighted empty crop bed. A chunky orange carrot and three stepped leaves pop into place. The game equips carrot bait and shows “Aim above an animal.” Players who skip the tutorial can use the same bed manually.
3. At the casting platform, pick a chick or rabbit. A visible cube of carrot hangs from the line. Move it over the animal. The head turns, the animal reaches up, the carrot disappears with a crunch, and the catch commits.
4. See the rod's dice, a temporary voxel egg expand and crack, then your animal, name, quality, size, mutation and income. **Place at home** uses an available resident slot. **Keep in bag** preserves the catch. A full habitat still allows catches when the bag has room.
5. Walk or jump home. The chick scratches at the dirt or the rabbit settles beside the carrot. The plot sign shows the new income per second. Cash rises while you are doing other things.
6. Let the next decision be real: save for stronger bait, buy a better rod, train Range or catch another animal. Show what one affordable upgrade changes. Put the next biome's marker in view so Range has a visible meaning.

Use one short prompt per step. Resume from actual ownership and actions if someone plants early, places via inventory, disconnects, or skips the reveal. All bait is permanent, plants grow instantly, and captures require neither incubation nor restocking. Valid target + valid feeding = a catch. Progress can come from active play throughout.

## 4. Map contract

Exactly **six players maximum, six fenced habitats, one straight row**, all facing the same plaza and lane. Put plot centers on the X axis with identical front-edge Z. Place the casting platform across the plaza. The lane begins ahead of the platform and extends along +Z through 15 biome bands. Number plot slots independently from player identity. Every plot has a station at its front, a crop area, resident spaces, owner/income sign and capacity control. A seventh arrival belongs in another server.

Start with 56 × 56 stud plots, four-stud gaps, a 24-stud plaza, and a roughly 100-stud-wide lane. Treat dimensions as graybox defaults. Give the outer plots a clear path to the shared platform and a return-home action. Put the rod shop, plant shop, sell stall, index and leaderboard on the sides. Frame the lane with stepped earth and grass cliffs. Each band needs a distinct silhouette, ground palette and readable Range marker. Ocean and Sky Islands still occupy bands along this same lane.

Range unlocks **biomes**, independently of the distance between a player's plot and the target. At the platform, let players focus a reachable band and aim within it. Keep avatar movement, camera focus and server validation separate. Distant targets need a streamed model or a selectable proxy linked to the real wild instance. An unloaded or departed target clears gracefully. Players in plot 1 and plot 6 with identical stats must be able to choose the same eligible species.

## 5. Pixel art you can recognize during gameplay

The visual target is a chunky, bright Roblox toy world with visible studs, square shadows and intentionally stepped silhouettes. Use Grow a Garden for crop and plot readability, Snipe for Animals for seeing wildlife down a long lane, and Throw Food For Animals for the collectible reveal. The habitat's living details carry the Viva Piñata inspiration. Make original character faces, branding, UI layouts, silhouettes and animations. Use my reference images to judge how the active game looks at normal camera distance.

| Asset | Build direction | Test it in this shot |
|---|---|---|
| Chick | Squat yellow body, separate cube head, short orange wedge built from steps, square feet. One quick head tilt and a two-step peck. | On Meadow grass behind the lure, the beak remains readable on a phone. |
| Rabbit | Low body, larger back paws, two tall rectangular ears, one asymmetric ear marking. Compress, hop, land; both ears swivel toward food. | With the rabbit and chick side by side, identify each from its silhouette alone. |
| Cow | Long pale body, broad muzzle, distinct irregular square patch clusters, four short legs. Shift weight and chew. | In a full habitat, its side markings remain visible beside an avatar. |
| Bear, elephant, mammoth | Bear has block ears and a pale muzzle. Elephant has flat ears and a segmented trunk. Mammoth has a high shoulder, layered fur ledges and stepped tusks. | Use side-view silhouette sheets before polishing these later models. |
| Plants and tools | Give each crop a large readable fruit or leaf. Match the held bait to the planted crop. Give each rod a squared reel, visible tip and tier-specific profile. | At arm's length the equipped carrot, the planted carrot and the lure look related. |
| Terrain and buildings | Checkerboard bright grass, stepped brown dirt, oversized block foliage, low wooden fences, striped stall awnings and clear rectangular silhouettes. | At spawn the wildlife lane reads before the shop signs. At the gate the resident reads before the fence. |
| UI and reveal | Heavy readable type, restrained dark outlines, flat color blocks, pixel icons, gold and ivory dice. Give the egg a square crack seam. | Read species and income on a narrow screen with the sound muted. |

Suggested material sheet: grass #79D92B and #94E83B, dirt #8C5839, leaves #42AD28, wood #C58C48, sky #39B8F4, gold #FFC83D. Make dice distinguishable in grayscale using a rim or stamped emblem on gold. Build on a 0.25–0.5 stud modeling grid, merge hidden faces and bake dense detail into efficient meshes or atlas regions. Put studs on broad readable surfaces. Keep texture edges crisp at gameplay scale. Use restrained local ripples, crunch particles and highlights. At maximum size, preserve the animal's recorded scale while fitting its presentation to the pen and preview camera.

Before mass-producing animals, capture three in-engine frames if Studio is available: six plots seen across the plaza, a carrot hovering over the rabbit, and a chick/rabbit/cow together in one habitat. Compare silhouette, subject size, stud density and UI coverage against the available references. Record one concrete correction for any failed shot. Record manual screenshot checks as pending if Studio is unavailable.

### 5A. Voxel pets and the stud world (V7)
- **Every animal** is an extremely pixelated, blocky stud-voxel pet: chunky cube geometry, square eyes with white shines, stepped silhouettes, bright saturated 4-tone palettes, crisp pixel edges, built-in studs on broad surfaces, flat shading. No smooth, realistic or generic low-poly animals, no realistic fur.
- **Rarity detail ladder:** later biomes and higher grades add voxel detail, not realism: extra stepped ledges, crests, horns, tails, glowing cores and patterned markings; mutations add predictable layers (Shiny outline + glint, Silver edging, Gold markings, Diamond facets, Cosmic star field).
- **Pipeline:** each species starts from the closest Stud Voxel Pack base (box rig with bones + clips: idle, move, notice, eat), built headless in Blender (Blender MCP for interactive fixes), reviewed on a preview sheet, exported as `<Name>Data/Clips` and shipped as studded Part models (or owner-uploaded meshes after profiling). Batches of up to 12 species (one biome) per approved task.
- **World:** studded checkerboard plots, stepped dirt edges, voxel trees and props, striped stalls, clear rectangular buildings, distinct ground palette and silhouette per biome band.

## 5B. Presentation and fidelity passes (V7)
Polish is a deliverable with pass conditions, repeated until each passes (no arbitrary iteration cap; each pass records what changed and the remaining gaps):
| Area | Pass condition |
|---|---|
| GUI | Folk Stud style everywhere (white studded sheets, thick black outlines, chunky lipped buttons, bevel-stroked text, rarity colours); simulator layout: rails, stat numbers, tray, popups for new unlocks; every screen works with touch, mouse and controller; readable on a narrow phone |
| VFX | Cast arc and line, ready/notice/bite cues, crunch particles, dice roll with luck counter, in-world egg hatch (drop, swell, wobble, crack, burst, rays in rarity colour, confetti), floating “+N” gains on catches and training ticks, upgrade/unlock celebration; all pooled and skippable; reduced-motion versions |
| Animation | Every animal: idle, move, notice, eat; residents have one environmental interaction; avatar cast and train poses |
| Lighting + sky | Bright stylised lighting recipe and a clear-day sky in the Meadow, biome-tinted atmosphere per band (vault *Stylized Lighting Recipes*, *Atmosphere Sky Clouds and Post-Processing*; LihFolk skies where they fit) |
| Terrain + buildings | Stepped earth/grass cliffs, per-band silhouettes and palettes, voxel props, readable hub (Rod Shop, Plant Shop, Sell Stall, Index, Leaderboard), habitats worth walking through |
| Audio | Licensed or original UI clicks, crunch, hatch, cash ticks, ambience per band (vault *lihfolk-sfx* rules) |
| Performance | 30 FPS on a representative lower-end phone and 60 on desktop in a six-player scene with full pens (measured, device + settings recorded) |
Capture comparison screenshots in Studio at each pass (six plots across the plaza; carrot over a rabbit; egg hatching; full habitat; each shop screen; a phone frame).

## 6. Casting and ownership

Use one server-side interaction sequence: ready → aiming → lure out → target interested → eating → committed. Reveal is a client presentation of the committed record. Mouse users point or drag the suspended lure. Touch users tap a target to position the lure or drag it across the playfield. On controller, cycle targets in the focused biome, adjust with the stick, then confirm. All modes use the same generous feeding region above the animal. Tap-to-target must work with one thumb and without covering the subject. Cancel or change target before feeding. Give a visible cue when the lure is high enough, when the animal notices it and when it takes the bite.

At aim, show the animal name and both conditions if locked, e.g. “Woodland · 120 Range” and “Strawberry bait · tier 2.” A plant purchase grants a placeable crop. Its first placement permanently unlocks reusable bait. Keep purchased plants and unlocked bait as distinct states. Moving or storing a crop preserves its bait. An equipped tier meets every lower minimum. Bait improves quality within eligible catches. It never changes the chosen species or opens a locked zone.

At interest, reserve the wild instance briefly for the player; show another available animal to anyone contesting it. Before the bite, recheck target, range, bait, available bag space and active cast on the server. Snapshot rod/bait tiers for that cast; defer equipment changes until it ends. A missed lure or refused target consumes nothing. Replenish starter wildlife promptly so six players can learn simultaneously.

Give every committed animal a stable unique ID and every catch a repeat-safe transaction ID. Store the animal, journal change, immediate cash/range rewards and catch receipt together under the player profile. Acknowledge a durable grant before reporting “owned.” A cancelled cast frees its reservation. A repeated request or interrupted reveal reconciles the same receipt. If saving temporarily fails, provide a recoverable status and preserve the pending action. Effects and skippable egg animation never call the reward grant. The server chooses every outcome once.

**V7 additions:** a scripted top-down camera follows the lure during a cast; the egg hatches in the world where the animal stood; the hatched animal's name floats above it in its rarity colour with its rarity, size and traits, and the egg shows its collection odds (“1 in N”, from the collection benchmark in section 7). No name tags over wild animals.

## 7. Exact dice behavior and an implementable quality model

For rod tier **n** from 1 through 16, gold count = floor(n / 2), white count = n modulo 2. The upgrade from an odd tier replaces its sole white die with a gold one in the same slot. The upgrade from an even tier appends one white die. Gold has twice the quality weight of white. Display gold first. Examples: tier 1 = W, tier 2 = G, tier 3 = G W, tier 4 = G G, tier 15 = seven gold + one white, tier 16 = eight gold. Use one function for shop, HUD, reveals and tests.

**Base grade comes quickly.** A white die gives one grade draw and gold gives two. Keep the highest draw. Every species can roll every grade, even in Meadow. Use the highest biome unlocked on the player's profile to select the following per-draw probabilities, including when revisiting an early species. This lets collectors hunt a strong starter rabbit later.

| Highest biome unlocked | Common | Uncommon | Rare | Epic | Legendary | Mythical | Secret | Divine |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Meadow–Jungle | 32% | 24% | 18% | 12% | 8% | 4% | 1.5% | 0.5% |
| Savanna–Prehistoric | 10% | 16% | 21% | 20% | 16% | 10% | 5% | 2% |
| Enchanted Forest–Celestial | 8% | 12% | 18% | 20% | 18% | 12% | 8% | 4% |

For bait tier b, each individual draw has an independent (b − 1)% chance to move up one grade, with Divine as the ceiling. For a threshold with per-draw probability p after that adjustment, P(best reaches threshold) = 1 − (1 − p)^(white + 2 × gold). Guarantee a first Legendary-or-better by the sixth lifetime catch if still missing. Starting at Enchanted Forest, guarantee Divine on the twelfth consecutive eligible catch without one. Reset that persistent counter on Divine. Apply only a grade floor; keep a higher natural result. Commit counters with the catch receipt. Surface guarantees and count progress in the index. The catch that triggers a guarantee rolls its traits normally.

### What can stack on one animal

Save the chosen species, one base grade, one size, a Shiny flag, and a set of unique material flags. All species and grades support every trait. **Silver, Gold, Diamond and Cosmic can coexist**, including on a Shiny animal of any size. Roll each flag independently once after grade selection. Size is a single categorical draw. A catch can be Shiny + Huge + Gold + Diamond. Big and Huge are different results in the same size slot. No duplicate copies of a material apply. Use the same per-catch trait odds across grades. A high-grade combination is rare because its components must coincide.

| Independent flag | Chance per catch | Cash factor | Visual cue |
|---|---:|---:|---|
| Shiny | 20% | 2× | Distinct light outline and star glint |
| Silver | 22% | 1.5× | Silver edging on ears, horns or paws |
| Gold | 12% | 2× | Gold markings |
| Diamond | 6% | 3× | Voxel crystal facets |
| Cosmic | 3% | 4× | Star field on shaded areas |

| Size | Chance | Display scale | Cash factor |
|---|---:|---:|---:|
| Tiny | 7% | 0.65× | 1× |
| Normal | 44% | 1× | 1× |
| Big | 22% | 1.25× | 1.25× |
| Large | 12% | 1.5× | 1.5× |
| Huge | 8% | 1.75× | 2× |
| Massive | 4% | 2.2× | 2.5× |
| Titanic | 1.8% | 3× | 3× |
| Colossal | 0.8% | 4× | 3.5× |
| Gargantuan | 0.3% | 5× | 4× |
| Cosmic Size | 0.1% | 6× | 5× |

Label the largest size “Cosmic Size” and the star-field trait “Cosmic Finish.” Each has its own badge. Render material layers in predictable regions and show every earned tag in the detail view, including when effects are disabled.

**Combined rarity.** Keep the original base grade visible. Give each catch a separate **variant rarity** badge derived from how often an equal-or-higher base grade lands with at least that size and all its named traits. Use a fixed comparison profile (late biome, starter rod, carrot, ordinary draw) so the badge means the same thing for every owner. Multiply the grade tail probability for that profile by the size tail probability and the probabilities of each present flag; unlisted flags can take either value. Order size tails by the displayed size table. Show “Standard” above 1/20, “Special” at 1/20 or rarer, “Exceptional” at 1/100, “Prestige” at 1/1,000 and “Showpiece” at 1/10,000. Choose the rarest qualifying badge. It is a collection label; the payout already includes each trait exactly once. Label the statistic “collection benchmark.” If displaying this player's actual catch odds, calculate separately using their gear and guarantee state.

**Cash payout.** Grade factors in table order are 1×, 1.15×, 1.35×, 1.6×, 2×, 2.4×, 3× and 4×. Multiply species base cash/s × grade × size × Shiny if present × every distinct material present. Use integer hundredths for each factor and round down once at the end to whole cash/s. A rabbit worth $10/s becomes $40/s at Divine, $80/s at Divine + Huge, $160/s with Shiny as well, and **$480/s** after adding Diamond. Add Cosmic Finish to that same combination for **$1,920/s**. The animal's income comes from placing it in a habitat. Neither multiplier nor variant badge changes Range payouts.

**Tune the chase.** On ordinary late-band catches using a tier-16 rod and carrot, Divine has probability 1 − 0.96^16, about 48%. On any guaranteed Divine catch the chance of Shiny + Diamond together is 1.2%, allowing any size and additional flags. A Shiny, Huge-or-larger, Diamond Divine is an optional display goal. Make all upgrades and biomes affordable with ordinary residents. Test that the slowest collector objectives are stacked variants and that a player can finish the lane without luck-dependent roadblocks. Keep fixed seeds for test runs and use the catch record for reveal, inspection, saving, placement and resale.

Reveal the dice, briefly enlarge the voxel egg to cue size, crack it and show the actual chosen species. Offer skip, reduced motion and a plain result card. A Gold mutation uses its gold marking layer and a Gold badge; a gold die uses a framed pip icon next to Rod. Favor clear, honest rewards and earned-cash purchases. Exclude paid rolls, near misses, bait depletion and compulsory daily streaks.

## 8. Progression the player can feel

Each system has one job. **Range** opens lane bands. **Bait** opens species within accessible bands and improves grade odds. **Rods** improve grade weight and base training gain. **Training stations** multiply training gain. **Habitat capacity** increases how many residents can earn income. The next-upgrade panel should say precisely which of these changes. If Woodland becomes reachable before the player buys a plant, at least one Woodland species should take carrot bait. Apply the same check at later gates or explain both requirements in advance.

A personal station runs only after the owner enters its circle and selects Train. About once per second, the rod arcs toward the practice target and returns. Use the band-specific Range formula below for every completed training tick. Rod base gain × station multiplier is the equipment input to that formula. Show current Range, gain per cast, station tier, next biome, progress and Leave. Bound elapsed server time, stop on exit/disconnect, and settle gain under the old stats before applying an upgrade. Training and wildlife capture are mutually exclusive. Active catches also grant Range. Let the player reach the next area through either route.

A resident earns cash only while placed. Compute its income from species base × quality factor × size income factor × Shiny factor × product of all material factors, with one documented rounding rule. Keep physical scale and size income factors separate. Sum placed rates and settle elapsed income before placement, storing, sale or rate changes. Starting capacity is four. Prototype +2 capacity upgrades up to 20 and tune after profiling. Have separate bag and habitat counters. Favorite a pet to protect it from sale. Show the specific sale value, confirm valuable sales, and offer a path home from the capture screen.

**First-session budget to test.** Suggested working values: start at $0, grant $25 for every valid catch and an extra $75 on the first discovery of each species. Give a starter chick $2/s in its base form. Two distinct first catches and two repeat catches yield $250 in active rewards alone. That buys the first rod **or** the first plant without an idle gate. At starter gear, the first Meadow catch awards 20 Range. Six catches reach Woodland in about one minute at six catches per minute. Every biome must have at least one reliably available carrot-compatible species so a player can advance even on starter equipment. The station provides a second path. Keep the cash and Range rewards configurable; flag any economy where selling starter residents becomes necessary. Treat early milestones as playtest targets, not time locks.

Make habitats worth walking through. Rabbits inspect the nearest carrot, ducks paddle in a placed pond and chicks peck beside a fence. Give a resident at least one idle and one environmental interaction, with a fallback if the object moves. These behaviors are visual rewards. A player who rearranges the entire habitat keeps their animals, unlocked bait and earnings eligibility. Visitors may inspect residents and discoveries. Edits, training rewards, sales and income belong to the owner.

Before late-game tuning, model a typical and high-income player across all 15 gates. Log minutes or active catches to the next useful unlock, income changes and cumulative prices. Account for bounded numeric precision. Use the V6 Range gates as the progression baseline and tune rewards first; report where a tier skips a whole biome or requires unusually long passive training. Tune in one canonical configuration. Keep offline earnings, trading, breeding, rebirths and events in the later backlog.

### Long-term Range curve

Celestial unlocks at **1No Range** (one nonillion). Its gate ends the lane progression. Completing the species index is a separate collection goal. Keep the first few catches quick. Increase the target gradually from one minute for the opening band to 35 minutes for the last band. The main long-term goal is an unusually mutated high-grade resident. A base grade or biome never requires a mutation. Show a personal best, the next threshold and the remaining amount on the Range panel. Use optional 25%, 50% and 75% progress marks on long bands so a short session has a visible result.

Each row gives cumulative Range **to enter** that biome, target time **from there to the next biome**, and reference equipment tiers for tuning earnings. Reference equipment is a balance assumption, never an additional unlock requirement.

| Band | Biome | Entry Range | Active target to next band | Reference rod / station tier |
|---:|---|---:|---:|---:|
| 1 | Meadow | 0 | 1 min | 1 / 1 |
| 2 | Woodland | 120 | 2 min | 2 / 2 |
| 3 | Wetlands | 1.2K | 3 min | 3 / 3 |
| 4 | Jungle | 15K | 4 min | 4 / 4 |
| 5 | Savanna | 500K | 5 min | 5 / 4 |
| 6 | Desert | 25M | 7 min | 6 / 5 |
| 7 | Tundra | 2B | 9 min | 7 / 6 |
| 8 | Ocean | 1T | 12 min | 8 / 7 |
| 9 | Volcano | 5Qd | 15 min | 9 / 8 |
| 10 | Prehistoric | 1Qi | 18 min | 10 / 9 |
| 11 | Enchanted Forest | 2Sx | 22 min | 11 / 10 |
| 12 | Crystal Caverns | 1Sp | 26 min | 12 / 11 |
| 13 | Sky Islands | 5Sp | 30 min | 14 / 11 |
| 14 | Galaxy | 1Oc | 35 min | 16 / 12 |
| 15 | Celestial | 1No | Final biome | — |

**Range payout rules.** Use the caught animal's band for catch rewards and the highest unlocked band for station training. Let D be the difference between this gate and the next, and m be that row's target minutes. An unmodified reference catch pays D / (6 × m). A reference one-second station tick pays D / (75 × m), making station-only progression about 25% longer at comparable equipment. Both routes remain available. Use the Galaxy payout row for Celestial catches and training after the final unlock. Cap the spend-free Range stat at 1No. At the cap, show “All biomes unlocked” and hide the +Range popup; catches still pay cash, roll traits and update the index.

Scale each payout with the equipped power u and reference power v using the factor (3v + 5u) / (4v + 4u). For catches, power is the rod table's base gain. For training, power is rod base gain × station multiplier. Use the row's reference tier(s) to look up v. At matching gear the factor is 1, at three times reference power it is 1.125, and it stays between 0.75 and 1.25 at every gear tier. This narrow range lets upgrades help without making them mandatory. Compute each gain as one integer ceiling of the complete fraction. Make shop cards show the **actual next catch or station gain** in the current band so the benefit of an upgrade is clear. Station tiers affect training only. Buying a rod still gives its separate dice benefit.

Use one gate definition for wildlife spawning, the focused lane, training, signs, shop comparisons and saved unlocks. A single reward settles under the band where it was earned; apply the new band on the next action. Only committed catches grant catch Range. Keep the roll, size and mutation independent of Range payout, so random luck does not set the length of the game.

### Simulator number display and saving

Use these **US short-scale** names and case-sensitive game abbreviations everywhere, including floating gains, gate signs, HUD, income per second, shops, index, saved-stat inspection and leaderboards. Examples: **1.25M**, **750Qd**, **3.4Sx**, **2Sp**, **1No**, **$4.2Qi/s**. Use the full name in the stat detail view or tooltip. 
   
| Name | Suffix | Value of one unit |
|---|---|---:|
| Units | none | 10^0 |
| Thousand | K | 10^3 |
| Million | M | 10^6 |
| Billion | B | 10^9 |
| Trillion | T | 10^12 |
| Quadrillion | Qd | 10^15 |
| Quintillion | Qi | 10^18 |
| Sextillion | Sx | 10^21 |
| Septillion | Sp | 10^24 |
| Octillion | Oc | 10^27 |
| Nonillion | No | 10^30 |

Display up to two decimals and trim trailing zeroes. Choose the suffix using the exact integer amount, then truncate the display toward zero. For example, 999,999 displays as 999.99K and 1,000,000 displays as 1M. One Range below the Volcano gate displays as 4.99Qd. The gate opens at exactly 5Qd. If current and required text look equal below a gate, show the exact remaining amount. For cash totals beyond 999.99No, continue in grouped No units (e.g. 1,000No). Retain exact values for all comparisons.

Store large integer stats as canonical unsigned decimal strings in saves and replicated snapshots. Use a tested exact integer implementation for arithmetic, ordering, grants, debits and gate checks. An array of base-1,000 limbs is a workable local representation. Implement the payout as integer multiplication and ceiling division; avoid converting the full value to a Luau number, IntValue or floating-point attribute. Format from digits. Leaderboard ranking must compare numeric magnitude (length then digits for canonical strings); precompute a bounded ordering key only if needed and resolve ties with exact totals. Never order by display text.

**Existing saves.** Decode the old schema before applying the V6 balance. Keep exact V4 and V5 gate snapshots in migration code. Map each old interval to its matching V6 interval at the same fractional completion using integer arithmetic. A player halfway between the old Woodland and Wetlands gates arrives at 660 Range. Preserve already-earned unlock flags; cap Range at 1No for players who previously reached Celestial. Keep existing wallet and pet IDs. For new traits, default Shiny to false, map single Silver/Gold finishes to their matching flags, keep Rainbow/Crystal/Galaxy and any other retired looks as owned legacy finishes with their existing payout factors. Keep saved size IDs and resolve new display factors by data version. Never reroll an existing pet. Version the migration and test loading it twice.

**Balance verification.** Simulate all 14 unlocks using guaranteed eligible catches, six catches per minute, immediate gear changes to the listed reference tiers on entry, integer rewards and carried surplus. Repeat with training at one tick per second. These runs measure time spent gaining Range. Shopping, earning the reference equipment, decorating, session breaks and index completion add variability. Before release, repeat using actual earned cash, species income and realistic purchases. Compare a collector, an active caster and a training-heavy player. Adjust rates if an equipment purchase becomes an idle wall.

**Pacing check.** At six catches per minute the reference route takes 1,134 catches (3.15 active hours). With the free starter rod throughout it takes 1,494 catches (4.15 active hours). At reference station gear, continuous training takes about 3.93 hours. These estimates assume the player uses their highest available band. Real session time includes walking, menu use and decorating.

## 9. UI, content and runtime contract

| Surface | Information and action |
|---|---|
| Play HUD | Shop and Index at left, cash and Range in the lower-left safe area, compact rod/bait tray at bottom, inventory and Home at right. Protect movement and jump controls. Focused animal and lure retain the center. |
| Rod shop | Name, tier, lightweight 3D preview, quality weight shown as actual dice, base gain, price and explicit Buy/Equip/Equipped states. Preview the change before spending. |
| Bait shop | Crop and lure previews, owned/planted/equipped distinctions, minimum species tier it satisfies and an example newly reachable animal. |
| Bag and habitat | Unique animal cards, base grade, size, Shiny, material badges, variant rarity, cash/s, favorite and place/store/sell actions. Clearly distinguish “pen full” from “bag full.” |
| Index | 15 biome tabs, species silhouettes, discovered counts out of 12, saved best or discovered variants and a clue for missing entries. |
| Training and settings | Training has an obvious Leave control. Settings include sound, reduced motion, particles, labels and skip reveals. All screens have touch, mouse and controller close/focus paths. |

Use typed Luau and the project's actual Rojo conventions. Keep world layout, biome/species catalogs, rod/bait/station tables, quality logic and economy data separately testable. The server owns plot allocation, wild instances, reservations, rewards, profiles, purchases, placement and income. The client owns selection feedback, rod line, model previews, camera focus and animations. Validate ownership, state, finite numbers, inventory, target IDs and progression at the point of action. UI previews use the same definitions as server calculations.

Save versioned profiles with cash, Range, equipment owned/equipped, plants owned and bait unlocked, station/capacity tier, unique animals, placement relative to plot origin, index, settings, tutorial state and outstanding receipts. A player can rejoin in any free slot. Make migrations preserve compatible balances, ownership and saved animals. A load failure must never overwrite an existing profile with starter data. Use a documented session ownership and retry strategy, separate Studio and live data, and identify which adapter was actually tested.

Use shared simulation ticks, bounded wildlife counts per active band, visual level-of-detail, pooled effects and simple collision shapes. Animate nearby subjects first. On phone, prefer a static thumbnail to an off-screen live preview. Profile a six-player scene with all habitat slots occupied, the lane active, and shops opening and closing. Targets are 30 FPS on a representative lower-end phone and 60 on capable desktop. Record device, scene, renderer settings and observed frame times. Emulation can verify layout; physical-device performance needs a device measurement.

**V7 additions (hub and live features, proposed — owner approves each before build):** Sell Stall (confirm valuable sales), Index with per-biome tabs and clues, Leaderboard by exact totals, “NEW ROD / NEW BAIT UNLOCKED” popups with a buy button, optional codes and a free reward chest (no paid rolls, no near misses, no compulsory streaks), notifications as toasts.

## 10. Build order and pass conditions (V7)
| Milestone | Deliverable | Owner's quick test |
|---|---|---|
| A · First playable | Six plots, plaza, first bands, plant carrot, cast, hatch, place, income (built) | Fresh profile → resident earning without waiting or editing values |
| B · First upgrade | Rod shop, plant shop + bait switch (built), training station, cow, Woodland focus, pen capacity, visitors, mobile HUD | W → G → G+W; higher bait at a Meadow chick; Woodland from both row ends |
| C · Reliable ownership | DataStore adapter, durable transactions, migrations, sell safeguards, Index, responsive inputs | Interrupt before/after a bite, skip a reveal, change slot, rejoin twice; each catch exists once |
| D · Population and art | All 12 Meadow + 12 Woodland voxel pets, second band proven, six-player test, filled-pen profiling, first fidelity pass | Two players target one animal; spot the lure and identify the animals on a phone |
| E · Full release catalog | Remaining 13 bands in tested batches: 180 voxel species, 16 rods, 15 plants, 12 stations, all variant axes; exact arithmetic through 1No; economy tuning | Catalogue counts/IDs, reachability, all 15 bands with a normal progression profile |
| F · Presentation and fidelity | Section 5B passes for GUI, VFX, animation, lighting, sky, terrain, buildings, audio | Side-by-side captures meet every pass condition |
| G · Launch readiness | Monetization compliance (if any), security/anti-exploit review, performance audit on devices, publishing checklist, analytics funnels | Owner signs off a private test place, then publishes |

Trait checks: all probability rows sum to 100% where outcomes are exclusive. Independent flags can occur together. Verify the $480/s and $1,920/s examples, a guarantee catch after reconnect, distinct Cosmic size/finish icons, and one Range below each gate.

Additional regression cases: a player plants twice, stores the carrot and still equips carrot bait; a full bag blocks feeding before the bite; switching equipment during a cast cannot alter the committed result; storing a resident settles its earnings only once; an empty habitat earns zero; one player training cannot advance a neighbor; all 16 rod tiers match the table; previewing or cancelling a sale has no effect; advanced size effects cannot conceal the lure or obscure a neighboring plot.

At the end of a work session, distinguish **implemented**, **verified**, and **requires Studio/device check**. Give the working directory and exact Rojo command, where to connect in Studio, which Play mode to use and the expected first interaction. Never claim that screenshots, a vault audit, a multiplayer run or device measurements exist without observing them.

## 11. Full release content tables

Keep these catalog identities and tier sequences. Cash prices and equipment powers retain the previous playtest baseline. Range gates and earnings use the V6 curve. All quantities use the project suffix table. A roster row in a note does not mean the model, behavior or biome shipped. Track data entry, original model, animation and in-game verification separately.

### Rods

| Tier | Rod | Gold | White | Proposed cash | Base range/cast |
| ---- | -------------- | ---- | ----- | ------------- | --------------- |
| 1 | Twig Caster | 0 | 1 | Free | 1 |
| 2 | Bamboo Rod | 1 | 0 | 250 | 2 |
| 3 | Vine Caster | 1 | 1 | 1K | 3 |
| 4 | Woodland Rod | 2 | 0 | 4K | 5 |
| 5 | Iron Caster | 2 | 1 | 10K | 8 |
| 6 | Golden Rod | 3 | 0 | 30K | 12 |
| 7 | Frost Rod | 3 | 1 | 100K | 20 |
| 8 | Crystal Caster | 4 | 0 | 300K | 35 |
| 9 | Magma Rod | 4 | 1 | 1M | 60 |
| 10 | Dragon Rod | 5 | 0 | 3M | 100 |
| 11 | Void Caster | 5 | 1 | 10M | 175 |
| 12 | Galaxy Rod | 6 | 0 | 30M | 300 |
| 13 | Divine Rod | 6 | 1 | 100M | 500 |
| 14 | Celestial Rod | 7 | 0 | 300M | 800 |
| 15 | Cosmic Rod | 7 | 1 | 1B | 1200 |
| 16 | Infinity Rod | 8 | 0 | 3B | 2000 |

### Permanent bait crops and personal stations

| Tier | Plant | Cash price | Station | Gain multiplier | Cash price |
|---:|---|---:|---|---:|---:|
| 1 | Carrot | Free | Wooden | 1× | Free |
| 2 | Strawberry | 250 | Stone | 2× | 500 |
| 3 | Blueberry | 1K | Copper | 5× | 2.5K |
| 4 | Sunflower | 4K | Iron | 10× | 10K |
| 5 | Bamboo | 15K | Golden | 25× | 50K |
| 6 | Golden Apple | 60K | Diamond | 50× | 250K |
| 7 | Frostberry | 250K | Emerald | 100× | 1M |
| 8 | Coral Bloom | 1M | Obsidian | 250× | 5M |
| 9 | Ember Pepper | 4M | Magma | 500× | 25M |
| 10 | Ancient Fern | 15M | Crystal | 1,000× | 100M |
| 11 | Moonflower | 60M | Galaxy | 5,000× | 1B |
| 12 | Crystal Lotus | 250M | Celestial | 10,000× | 10B |
| 13 | Starfruit | 1B | — | — | — |
| 14 | Nebula Orchid | 4B | — | — | — |
| 15 | World Tree | 15B | — | — | — |

### Wildlife lane in order of Range

| Zone | Proposed range | Twelve species |
| ---------------- | -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Meadow | 0 | Chick, Rabbit, Mouse, Duck, Sheep, Cow, Pig, Goat, Pony, Goose, Hedgehog, Alpaca |
| Woodland | 120 | Fox, Squirrel, Raccoon, Deer, Owl, Badger, Skunk, Beaver, Wolf, Bear, Lynx, Moose |
| Wetlands | 1.2K | Frog, Toad, Turtle, Newt, Otter, Heron, Stork, Capybara, Salamander, Dragonfly, Water Buffalo, Spoonbill |
| Jungle | 15K | Monkey, Parrot, Toucan, Sloth, Tapir, Jaguar, Ocelot, Chameleon, Gorilla, Orangutan, Tree Frog, Pangolin |
| Savanna | 500K | Meerkat, Zebra, Gazelle, Ostrich, Warthog, Hyena, Cheetah, Lion, Giraffe, Rhino, Elephant, Wildebeest |
| Desert | 25M | Fennec, Camel, Jerboa, Gecko, Roadrunner, Desert Hare, Tortoise, Oryx, Sand Cat, Falcon, Armadillo, Dromedary Spirit |
| Tundra | 2B | Arctic Fox, Snow Hare, Seal, Penguin, Walrus, Reindeer, Musk Ox, Snowy Owl, Polar Bear, Snow Leopard, Arctic Wolf, Frost Yak |
| Ocean | 1T | Clownfish, Seahorse, Crab, Lobster, Jellyfish, Octopus, Dolphin, Manta Ray, Sea Turtle, Narwhal, Whale, Reef Dragon |
| Volcano | 5Qd | Ember Gecko, Ash Rabbit, Lava Turtle, Cinder Fox, Magma Crab, Flame Ram, Basalt Bear, Coal Beetle, Firebird, Obsidian Rhino, Ember Lion, Lava Dragon |
| Prehistoric | 1Qi | Dodo, Trilobite, Raptor, Stegosaur, Triceratops, Pterosaur, Ankylosaur, Brachiosaur, Mammoth, Saber Cat, Giant Sloth, Rex |
| Enchanted Forest | 2Sx | Moss Rabbit, Bloom Deer, Mushroom Toad, Leaf Fox, Petal Owl, Vine Serpent, Acorn Golem, Fairy Moth, Blossom Bear, Fern Elk, Root Turtle, Grove Dragon |
| Crystal Caverns | 1Sp | Quartz Mouse, Ruby Bat, Jade Frog, Opal Fox, Sapphire Crab, Amethyst Owl, Emerald Wolf, Topaz Ram, Diamond Bear, Crystal Elk, Prism Moth, Geode Dragon |
| Sky Islands | 5Sp | Cloud Chick, Breeze Rabbit, Wind Fox, Nimbus Sheep, Sky Ray, Storm Owl, Thunder Ram, Rainbow Crane, Cloud Whale, Sky Lion, Tempest Eagle, Aether Dragon |
| Galaxy | 1Oc | Star Mouse, Comet Rabbit, Nebula Cat, Orbit Turtle, Meteor Fox, Lunar Wolf, Solar Lion, Cosmic Moth, Saturn Ram, Galaxy Whale, Void Stag, Nova Dragon |
| Celestial | 1No | Halo Chick, Dawn Hare, Aurora Fox, Astral Deer, Radiant Owl, Eclipse Wolf, Zenith Lion, Stellar Elephant, Heaven Whale, Infinity Phoenix, World Turtle, Celestial Dragon |

### Start this session
Read the project hub and the latest checkpoint, then continue the earliest unfinished milestone. Before any new asset, search the vault (section 2). End with exactly what I can do in Studio and what I should see when it works.
