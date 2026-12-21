# Decisions — Attract an Animal

> ADR-style log. Newest at the bottom. Format: context → decision → consequences. Cite LihFolk vault note titles where relevant.

## D-001 — Rojo + VS Code/Claude Code workflow (2026-12-01)
- **Context:** The project was generated with Rojo 7.7.1 (Aftman) and sync to Studio was verified.
- **Decision:** All code lives on disk under `src/` and syncs via `rojo serve`. Existing `default.project.json` mappings are preserved.
- **Consequences:** Studio-only edits to synced scripts get overwritten; make code changes on disk.

## D-002 — Assets come from the LihFolk Asset Pack (2026-12-01)
- **Context:** The owner has the LihFolk V2 pack, licensed for use in games as private uploads.
- **Decision:** Use only shippable catalogue rows via `LIHFOLK_ASSETS`. Never use `Dataset/`. Never invent asset IDs (`rbxassetid://REPLACE_ME` placeholders).
- **Consequences:** Animals and most plants must come from elsewhere (see [[Asset Registry]] gaps).

## D-003 — Server/Client are Folders with a `Main` bootstrap (approved, 2026-12-01)
- **Context:** `src/server/init.server.luau` turned `ServerScriptService.Server` into a Script, so other files became its children. Same for `Client`.
- **Options:** (a) keep `init` as the bootstrap; (b) rename to `Main.server.luau` / `Main.client.luau` so `Server`/`Client` become Folders.
- **Decision:** (b), approved by the owner. Renamed with `git mv`; `default.project.json` unchanged. Verified with `rojo build`: `Server` = Folder > `Main` Script, `Client` = Folder > `Main` LocalScript.
- **Consequences:** Modules sit beside `Main` as siblings in normal folders. Do not add `init.*` files to these folders.

## D-004 — `docs/` is an Obsidian vault (2026-12-01)
- **Context:** The owner opened `docs/` in Obsidian to read and edit project docs.
- **Decision:** Docs stay plain Markdown. `.obsidian/` and `.trash/` are git-ignored (local settings). *(Link style superseded by D-005: wikilinks.)*
- **Consequences:** The owner may edit notes in Obsidian, so Claude re-reads a note before changing it and never overwrites edits it did not make. `docs/` is not in the Rojo tree, so it never syncs into Studio.

## D-005 — Note structure follows the master prompt (2026-12-01)
- **Context:** The [[Master Prompt (M1 brief)]] asks for one hub named **Attract an Animal**, Obsidian wikilinks, and notes First Playable, Habitat and Species, Art Direction, Economy and Progression, Roblox Implementation, Build Log — reusing matching notes.
- **Decision:** Hub `Home.md` renamed to [[Attract an Animal]]. New notes [[First Playable]] and [[Art Direction]]. Reused notes: Habitat and Species + Economy and Progression → sections of [[GameDesign]] (split out when they grow); Roblox Implementation → [[Architecture]]; Build Log → [[Progress]]. Links use `[[wikilinks]]`. The master prompt is kept verbatim in [[Master Prompt (M1 brief)]].
- **Consequences:** The hub maps each master-prompt role to its note. Wikilinks don't render on GitHub; Obsidian is the reading tool.

## D-006 — First-fill affordability: defer rule (2026-12-01, approved)
- **Context:** Master prompt: start at 0, rabbit +20, first fill 15; choose voucher *or* defer and test it.
- **Decision:** Defer. Until the first pond is filled, the plot sign sells only the water pail refill. Server guard grants a one-time pail voucher only if a profile reaches the pour step with < 15 coins (data repair).
- **Consequences:** No tutorial branch where the player can't afford the pond. Other sinks unlock after the pond.

## D-007 — Player data: in-house session-locked profile, two adapters (2026-12-01, approved)
- **Context:** Needs session locking, fenced writes, migrations, and a labelled in-memory test adapter. Installing ProfileStore would be a new dependency.
- **Decision:** Implement a small `DataService` per LihFolk *Session Locking and Profile Libraries* (lease + token inside one `UpdateAsync`, ready/locked/failed, autosave < lease, BindToClose). `MemoryAdapter` in Studio/tests; `DataStoreAdapter` live, verified in M2 on a separate test experience.
- **Consequences:** No package manager needed. Real save/rejoin can only be verified once the owner publishes a test experience (R3).

## D-008 — Animals: server logic, client-rendered primitives (2026-12-01, approved with the M1 plan)
- **Context:** 4 plots × 6 residents on low-end phones; visitors must see animals. LihFolk *Wildlife and Ambient Creature AI*: no Humanoid per small animal; avoid per-frame remotes.
- **Decision:** Server holds logical state (species, state, cell, target, start time) as attributes; each client builds and animates the model (CFrame hops, one render loop, distance LOD). Movement over grid waypoints from BFS; no PathfindingService.
- **Consequences:** Poses are cosmetic and may differ slightly between clients; gameplay truth is server-side.

## D-009 — Habitat features are authoritative records, visuals are parts (2026-12-01, approved with the M1 plan)
- **Decision:** Hollow/pond/lily are profile records in plot-local cells; models are derived from them with parts (not Terrain), so restore after layout change and replication are simple.

## D-010 — Graybox first; LihFolk assets later; LihFolk vault untouched (2026-12-01)
- **Decision:** M1–M2 use only code-generated primitives, so Play works with no asset IDs. LihFolk meshes/materials are M3 dressing after owner uploads ([[Asset Registry]]). The LihFolk vault is a read-only reference (it has no project templates); project notes live in this vault and cite LihFolk notes by title.

## D-011 — Unit tests with Lune (2026-12-01, approved)
- **Context:** Claude cannot run Studio. Pure modules (grid, reachability, predicates, economy, schema) need automated tests.
- **Decision:** Owner approved the plan including D-006, D-007 and Lune. Lune 0.11.2 pinned in `aftman.toml`; specs in `tests/`, run with `lune run tools/run-tests`; the same specs run in Studio through `Server/Dev/TestRunner`.
- **Consequence:** Pure modules never require other modules (dependencies passed in), so one copy works in both runtimes. D-006 and D-007 are approved with this plan.

## D-012 — Placement rules for M1.2 (2026-12-01, Claude's routine decision; revisit after playtest)
- **Starter grants:** bush and grass tuft at first activation; the reed is granted when the first hollow is dug (M2), so it never sits unused in the tray.
- **Walkability:** bushes block players and animals (invisible collider); grass tufts and reeds block neither (they are cover).
- **Gate:** the 2 gate cells on the front edge can never be built on.
- **Reachability:** after any change, every essential item must touch a cell reachable on foot from the gate *and* one reachable from the woodland edge (back row). Refused requests say which item would be cut off.
- **Growth:** saved `placedAt` is server time (`GetServerTimeNow`); moving keeps it, putting away and replanting restarts it. Bush poses at 0 / 1.2 / 2.4 s, berries ripe at 20 s (Tuning.Bush).
- **Saved-data safety:** on load, placements are re-validated in order; any invalid one returns to the inventory instead of being lost.
- **Input:** touch = tap to preview → Confirm; mouse = preview follows the cursor, click places, R rotates, Esc cancels. Invalid spots show a dark footprint plus the reason in words.

## D-013 — Rabbit encounter rules for M1.3 (2026-12-01, Claude's routine decision; revisit after playtest)
- **Pure brain:** `RabbitBrain` is a deterministic state machine stepped at 4 Hz with an injected clock and random source; all rules run against a plain snapshot, so they are Lune-tested (12 scenarios).
- **Arrival:** guaranteed once a ripe bush is reachable (no roll). If several bushes qualify it binds to one that already has grass beside it, else the lowest id.
- **Without cover:** it grazes by the bush, leaves after 30 s and returns 15 s later ("a missed visit gives another opportunity"). Journal *Seen* is recorded once.
- **Settling:** walks onto the grass tuft beside its bush → *Resident*, +20 coins once (flag `reward_rabbit_first_residency`, Ledger).
- **Dig:** 12 s after settling (5 s after a rejoin) it twitches its folded ear toward the chosen spot for 1.6 s, hops there and digs for 4 s. Spot = free, reachable 2×2 (not the gate) closest to the plot centre, re-checked before and after digging; if it was taken it chooses again. No spot → one `blocked` event (`EcologyHint = no_dig_cell`) and a retry every 5 s.
- **Hollow:** a walkable 2×2 feature (D-009) that players can't build over and must keep reachable. Digging it grants the reed once (`grants.starter_reed`).
- **Persistence:** residency, home grass, the hollow and payout flags are saved; a visit in progress is not (on rejoin a resident hops back in from the woodland to its grass; a visitor's visit simply happens again).
- **Redecorating:** residents never lose residency; if their grass is put away they wait at the woodland edge until any grass tuft is placed.
- **Rendering:** clients build the rabbit from primitives and animate hops, peeking ears with shaking tall grass, eating head-bobs, the ear twitch, a rocking dig with soil specks, and two tail bobs after landing. Reduced motion: smaller hops, no grass wobble or particles.

## D-014 — Tutorial and clue rules for M1.4 (2026-12-01, Claude's routine decision; revisit after playtest)
- **Facts, not clicks:** the server advances steps only from game state (bush placed/ripe, journal, hollow dug, hollow inspected). Steps never go backwards; already-done steps are skipped; an unknown saved step restarts at the beginning and fast-forwards.
- **One clue at a time:** sentence ≤ 8 words (enforced by a test) + emoji icon + a Show me target. Emoji keep the graybox free of image assets; replace with drawn icons when art arrives.
- **Stuck hint:** after 45 s on the grass step the text becomes explicit (“Put the grass tuft right beside the bush”).
- **Show me:** the server resolves targets to plot cells (so hints use the same rules as placement and ecology); the client pulses paper-coloured markers with an arrow for 3.5 s (static with reduced motion).
- **Stamps:** shown only for journal changes that happen during play, not for states loaded from the save.
- **Inspect:** anyone may read a feature's note; only the owner's look completes their tutorial step.
- **Layout:** clue card on the left edge 28% down (below PC chat, above the phone thumbstick); stamp top centre; tray bottom centre; Home right edge. Pending a phone-emulator check.

## D-015 — Stud voxel art + Folk Stud UI skills (2026-12-02, owner request) — resolved by D-017
- **Context:** The owner supplied two LihFolk skills (`LihFolk-Stud-Voxel-Pack-Full.zip`, `folk-stud-ui.skill`) and asked that future art and UI use them. The [[Master Prompt V6]] also asks for a chunky stud/voxel toy world.
- **Decision:** Installed user-level at `~/.claude/skills/lihfolk-stud-voxel` and `~/.claude/skills/folk-stud-ui` (not in the repo: the voxel pack is 160 MB). Scripts were read before install: local only (Blender, Pillow/numpy, optional ffmpeg; no network calls). Rules for using them are in `CLAUDE.md`. Vault notes that back them: *Voxel Characters - Proportions Joints and Rigging*, *MagicaVoxel Goxel and Blockbench Workflows Compared*, *Gamepad and Console UX*.
- **Consequences:** The current [[Art Direction]] (soft warm paper palette, graybox primitives) conflicts with the stud look (white studded sheets, vivid colours, thick black outlines). Art Direction is **not changed yet**; it moves to the stud style when the V6 re-plan is approved. Folk Stud UI's external Studio install route (`execute_luau` + `loadstring`) is replaced by our Rojo modules. Its third-party image IDs and the FOLK Icon Pack need a licence check before release ([[Asset Registry]]).

## D-016 — Master Prompt V6 received; re-plan pending (2026-12-02) — resolved by D-017
- **Context:** [[Master Prompt V6]] says it replaces earlier conflicting prompts. It describes a different core loop from the built M1 (lure-casting with rods and dice, catch reveal, Range progression and lane biomes, training stations, resident income, 56×56 plots).
- **Decision:** Recorded verbatim and linked from the hub as the active brief. No gameplay was changed in this session (owner instruction). The M1 code stays until the owner approves a V6 plan that says what is reused (plots, placement, data, remotes, tests) and what is replaced.
- **Consequences:** The next gameplay session starts with a V6 gap analysis and milestone plan for owner approval, not M2.1.

## D-017 — V6 approved; D-015 and D-016 resolved (2026-12-02, owner)
- **Context:** D-015 left the stud style pending; D-016 left V6 unplanned.
- **Decision:** The owner approved [[Master Prompt V6]] as the gameplay source of truth and the stud/voxel look. Replaces: four-plot layout, rabbit-to-pond tutorial, crop timers, passive-arrival capture, soft warm-paper art. Superseded notes moved to `docs/Archive/` with a banner (GameDesign, Art Direction, First Playable, Roadmap, AssetList, Master Prompt → “(M1 brief)”); nothing deleted. New [[GameDesign]], [[Art Direction]], [[First Playable]], [[Roadmap]], [[Asset Registry]].
- **Consequences:** D-006, D-008 (passive arrival), D-009 hollow/pond, D-012 bush growth, D-013 and D-014 tutorial steps are **retired with M1 gameplay**; their general patterns (server attributes → client render, facts-not-clicks tutorial, placement re-validation) carry forward. M1 code stays runnable until each part is replaced, and stays in git history. V6 gameplay starts only after the owner approves the V6 plan in [[Roadmap]].

## D-018 — Vault-first asset workflow (2026-12-02, owner requirement)
- **Rule:** before creating any asset or system: (1) search the owner's LihFolk vault from `000 Home` + asset indexes/catalogues; (2) open the actual models, previews, sources, code; (3) reuse if licensing permits; (4) adapt if minor; (5) create an original with `lihfolk-stud-voxel` (+ Blender MCP for interactive edits); (6) from scratch only if all else fails. Reference-only or unclear-licence items lend methods, not files. Original vault files are never modified (copy first). Every asset gets a row in [[Asset Registry]].
- **Audit finding:** the vault/pack contain no stud-voxel animals; the PACK models are faceted low-poly (style mismatch) and are reference-only except skies. The VOX skill examples (bunny, duck, owl, foxes, penguin, props, terrain, shop) are the closest reusable bases.

## D-019 — Profile v1 → v2 migration scope (2026-12-02, proposed with the V6 plan)
- **Context:** V6 asks to preserve existing saves. Profile v1 has only ever been stored by the in-memory adapter in Studio (no DataStore adapter was built, nothing published), so no real player data exists.
- **Proposal:** v2 migration keeps coins → cash (exact decimal string), tutorial/settings, and drops M1 placements/features. The V4/V5 gate-snapshot migration in the brief refers to an earlier implementation that is not in this repo; nothing to migrate. Revisit if an older live place exists.

## D-020 — A1 pure core choices (2026-12-02, Claude's routine decision)
- **Exact numbers:** canonical decimal strings everywhere outside a calculation; small multipliers/divisors (≤ 1e12) keep limb maths exact in doubles. Range payouts fit: largest denominator 75 × 35 × 4(v+u) ≈ 4.2e11.
- **Probabilities as integer ‰ and factors as hundredths** so tables sum exactly and income rounds down once.
- **Rolls take an injected `rng()`**; the bait bump only draws a random number when bait tier > 1, so seeded test streams are stable.
- **Guarantees:** Legendary floor applies on the 6th lifetime catch if none yet; Divine floor on the 12th consecutive catch while the highest unlocked band ≥ 11; earlier-band catches don't touch that streak; natural higher results are kept and not marked as guaranteed.
- **Species stats:** Meadow/Woodland `baseCash` and `baitTier` are **proposed** values (chick $2/s from the brief; carrot species in both bands); later bands stay unset until tuned.
- **Verified against the brief:** $480/s and $1,920/s, 1 − 0.96^16, 20 Range first catch, 6 catches to Woodland, reference route ≈ 1,134 catches, starter rod ≈ 1,494.

## D-021 — Game renamed to “Attract an Animal” (2026-12-02, owner)
- **Decision:** Every live name and file uses **Attract an Animal**: hub note `docs/Attract an Animal.md` (was `Grow a Habitat!.md`), `default.project.json` name, README, CLAUDE.md, server log prefix `[Attract an Animal]`, all notes and wikilinks. Resume phrase: “continue Attract an Animal” (old phrase still accepted).
- **Kept as history:** the verbatim briefs ([[Master Prompt V6]] gets a rename banner; [[Master Prompt (M1 brief)]]) keep the old name in their text.
- **Not renamed by Claude:** the project folder `C:/Users/itsri/Grow a Habitat!` (the open session, Claude's memory path and the owner's Obsidian vault point at it). The owner can rename it with Studio, VS Code, Obsidian and Claude closed; Rojo is unaffected.

## D-022 — A2 world layout and M1 shutdown (2026-12-02, Claude's routine decision)
- **One layout source:** `Core/MapLayout` (pure, tested) computes every rectangle; WorldBuilder only draws it. Plots along X, front edges at Z = 0 facing +Z; plaza 0–24; platform 24–38 (x ±20); lane from Z = 38, band i = 120 studs. Shops sit on the platform row outside the lane (x ±62, ±100, 140).
- **M1 gameplay off:** berry/rabbit/hollow services and their client controllers are no longer started (V6 retires that loop). Their code and Lune tests stay until replaced; the M1 grid (12 × 4 studs) is untouched — A3 defines the V6 crop beds.
- **Graybox look:** V6 palette (#79D92B grass, #8C5839 dirt, #C58C48 wood, #FFC83D gold), block trees instead of balls, signs with thick black text outline. Checkerboard grass and stud textures come with the art pass.
- **Bands 3–15** are flat coloured strips with Range markers only (the next biome is visible); bands beyond Z ≈ 1024 extend past the template Baseplate, so falling off their sides respawns you. Fine for graybox; revisit when those bands are built.
- **Max players:** the server handles a 7th player as a plaza visitor; the owner should set Game Settings → Max Players = 6.

## D-023 — A3 crop beds and bait (2026-12-02, Claude's routine decision)
- **Fixed beds, not free placement:** 6 beds per plot (3 × 2). “Tap a highlighted empty bed” maps cleanly to one prompt per bed and works identically on touch, mouse and controller (ProximityPrompt). Moving a crop = Store + Plant again; bait is never lost.
- **Bait rules:** first placement unlocks that bait permanently; a newly unlocked bait auto-equips when nothing is equipped or it is a higher tier; `EquipBait` can switch to any unlocked bait (UI in A5).
- **Save v2:** adds `cash`/`range` strings and `crops`. `coins` stays for the retiring M1 ledger until A5 moves money to BigNum cash.
- **Hint attribute** carries the one-line prompt (“Plant your free carrot” → “Aim above an animal”) until the V6 tutorial flow replaces it in A6.

## D-024 — A4 casting rules (2026-12-02, Claude's routine decision)
- **Timing on the shared 4 Hz tick:** notice after the lure stays 0.4 s in the region, bite after 1.2 s of interest, catch after 0.8 s of eating; 1 s outside the region loses interest; a noticed animal is reserved for that player only (contesters get “Someone else is luring that one” plus a suggested free animal).
- **Server never trusts aim for rewards:** the client only reports a lure position (finite, inside the playfield). Exploiting aim can at most catch at the normal pace; eligibility, bag room, platform presence and target existence are checked at start and again before the bite; the roll happens once on the server.
- **Catch commit:** one GUID transaction per cast; `Catch.apply` returns the same animal for a repeated transaction. Durable “acknowledge before owned” needs the DataStore adapter and a save-and-confirm step — planned for **Milestone C**; A4 uses the labelled memory adapter.
- **Catches go to the bag** (`placed = false`). Placing at home, the reveal card and income are A5. Camera focus per band is not built yet (bands 1–2 are visible from the platform).
- **Rewards:** $25 per catch + $75 first discovery, catch Range from `RangeCurve.catchGain(species band, rod)`. Tests prove the V6 first-session budget ($250 for 2 new + 2 repeat) and 6 starter catches to Woodland.

## D-025 — A5 reveal, residents and income (2026-12-02, Claude's routine decision)
- **Income** is settled in whole seconds every second and before every pen change, so storing a resident pays exactly once; at most 120 s per settlement; no offline earnings (V6 backlog).
- **Pen vs bag:** separate counters and messages (“Your pen is full (4/4)” / “Your bag is full”). Catching still works with a full pen while the bag has room.
- **Reveal is presentation only:** the catch is committed before it starts; Skip, reduced motion and the plain-text fallback never touch rewards.
- **Display size cap:** residents render at most 2.2× in the pen (the record keeps the real size and payout), so huge sizes never cover neighbouring plots.
- **Folk Stud UI adapted, not copied:** our own Style module follows the skill's rules (white sheet, thick black outline, title on the border, overhanging X, lipped buttons, bevel text, rarity colours); rebirth/gift/paid-crate patterns are not used. The square stud texture waits for an owner-approved or own-uploaded image (never an invented id).
- **Resident behaviour:** residents wander their area for now; species-specific habitat interactions (rabbit noses the carrot, chick pecks by the fence) are a Milestone D polish item.

## D-026 — A6 first-session guide (2026-12-02, Claude's routine decision)
- **Facts only, no saved step:** bait unlocked, catches, residents, standing at the platform. Planting early, placing from the bag, reconnecting and skipping the reveal all land on the right prompt; returning players simply see their next goal.
- **Next goal = the real next decision:** the next rod with what it changes (“Bamboo Rod: 1 gold die”), affordable or the price to save, plus exact catches to the next biome on current gear. Shops arrive in Milestone B, so the line names the goal; the buy flow is B.
- **Show me / clue card:** the gold bed glow (A3), the platform sign and the Range markers carry the pointing for now; the M1 clue card stays retired. Revisit with playtest data.
- **Acceptance shots** (six plots across the plaza, carrot over the rabbit) need Studio captures by the owner; the third shot (chick/rabbit/cow together) waits for the cow in Milestone B.

## D-027 — Art pass 1: voxel animals, stud world, Folk Stud HUD (2026-12-02, owner request)
- **Vault-first check (D-018):** the vault/pack have no stud-voxel animals; the closest reusable sources were the `lihfolk-stud-voxel` box-rig examples. **Rabbit** = bunny example + one dark ear tip (asymmetric marking); **Chick** = duck example with the bill replaced by a short stepped wedge. Originals untouched; project copies in `assets/source/animals/meadow/`. Built with headless Blender 5.3 (`studlib.py … all`), previews `assets/export/animals/<name>/sheet.png`.
- **No uploads needed:** the pack's `ModelBuild` builds studded Parts from `<Name>Data.luau` (built-in Studs surfaces) and `ModelAnimator` plays `<Name>Clips.luau` — no mesh or image ids. Both modules ship inside the game (LihFolk licence: Luau modules OK in our game, no redistribution). Models are scaled to a shown height (rabbit 3.8, chick 3.0 studs) and animated with Idle / Hop·Walk / EarWiggle·Flap / Quack clips; other species keep the graybox block models until their voxel models are made (one approved batch at a time).
- **Stud world:** every generated part now uses Plastic + a Studs top surface; plot grass, plaza and bands 1–2 are 8–10-stud two-tone checkerboards; trees are stepped voxel oaks/pines built in code with the pack's oak/pine method (root flare, dark-underside-to-light-top tiers, mossy base). Crop and graybox animal parts are studded too.
- **Folk Stud HUD:** Home and Bag are gradient rail squares (icon inside, word underneath, black outline, pop on hover/press/selection). The square stud *texture* on UI sheets still needs an approved image id.
- **Cost watch:** a voxel rabbit is 91 parts, a chick 64; with 14 wild animals plus residents that is ~1–2k client parts. Static parts are cheap, but this needs a phone profile in Milestone D (fallback: merge to meshes once the owner uploads exports).

## D-028 — Public stud image approved for UI (2026-12-02, owner)
- **Decision:** the owner approved the public Roblox image **3014551673** (“Stud (Transparent)”, decal 3014551680, listed in the folk-stud-ui skill's `references/asset-ids.md`) for this game's UI. Stored once in `src/shared/Config/UIAssets.luau`.
- **Use (Folk Stud rules):** sheets tile 50 × 46 at 0.8 transparency; pressable buttons and HUD rail squares 48 × 48 at 0.65; the X close button and read-only pills stay flat.
- **Other public ids in the kit** (light rays, shop/rebirth/gift icons, pointer) remain unapproved and unused.

## D-029 — Simulator HUD to the owner's reference (2026-12-02, owner request)
- **Layout:** left rail Index + Shop (V6 §9 places them left; both say when they open), right rail Bag + Home, stats as big stroked numbers with emoji icons and no panels (🎯 Range, 💵 Cash, +$/s), bottom tray with the 🥕 Plant card and the equipped bait, one-line hint at the top.
- **Rail squares** copy the reference's construction, not its art: vivid two-tone gradient, owner-approved studs, thick black outline, inner white rim, big icon, word on the bottom edge with a heavy bevel stroke, red round “!” badge (Bag: animal waiting and pen has room; Plant card: plant waiting). Emoji icons keep it free of image ids; drawn icons can replace them later.

## D-030 — Milestone B split; rod shop rules (2026-12-02)
- **Split:** B1 rod shop → B2 plant shop + bait switch → B3 training station → B4 cow, Woodland focus, pen capacity → B5 visitors + mobile HUD (Roadmap). Owner said “continue” after Milestone A was built in code; Milestone A's Studio sign-off is still pending, so `milestone-a` is not tagged yet.
- **Rods:** any rod you can afford may be bought (earned cash only, no paid rolls); a better rod auto-equips; equip any owned rod. A cast keeps the rod it started with (CastService snapshot). Buying works from the HUD as well as at the stall (no advantage from distance).
- **Shop cards are computed on the client with the server's pure module**, from replicated attributes, so the shown dice and “Range per catch here” are exactly what the server will use.
- **Egg hatch** is now 3D (viewport) and the caught animal stays on the card — the V6 “see that same rabbit appear on my catch card” moment.

## D-031 — Top-down cast camera, in-world hatch, rarity-coloured names (2026-12-02, owner request)
- **Cast camera:** while casting, a scripted top-down camera (34 studs up, 12 back toward the platform) follows the lure; the lure flies out on a 0.55 s arc from the hand. Released on catch / cancel / respawn. Reduced motion: the camera cuts instead of easing.
- **In-world hatch:** on a catch the egg hatches where the animal stood (cached ground position, because the server removes the wild animal at commit): camera swings to a low three-quarter shot, studded egg drops, swells, wobbles ×3 with the crack spreading, bursts with a neon flash, rarity rays (billboard) and studded confetti parts; the animal pops out and turns; its **name in the rarity colour** and **rarity (+ size/traits)** float above it. Then the card opens (animal in a viewport, name in the rarity colour) and the world egg is cleaned up. Skip / B / Esc jumps ahead; reduced motion goes straight to the card.
- **No name tags on wild animals** — names and rarity appear at the hatch. (Wild animals have no rarity until the server rolls the catch.)

## D-032 — Voxel pet batch 2: Duck, Fox, Owl, Raccoon (2026-12-02, owner request)
- **Vault-first:** the owner's vault/Asset Pack still have no voxel animals (faceted low-poly kits, rig .blend/.fbx references only). The four Meadow/Woodland species with a close stud-voxel example were adapted: Duck (duck, white), Fox (arctic fox, orange), Owl (owl, unchanged palette), Raccoon (red panda, grey + dark mask/tail rings). Sources in `assets/source/animals/{meadow,woodland}/`, exports + sheets in `assets/export/animals/<name>/`, shipped as Part models via `Voxel/Registry` (6 voxel species now). Remaining 18 species stay graybox until their bases exist (new body types need new rigs: one approved batch at a time).

## D-033 — Master Prompt V7 adopted (2026-12-02, owner)
- **Decision:** [[Attract_an_Animal_Master_Prompt_V7]] replaces V6 (archived in `docs/Archive/Master Prompt V6.md`, same note name so links resolve). V7 keeps every V6 content table and technical requirement verbatim (checked by diff) and adds: the game name **Attract an Animal!**, Snipe For Animals as a *genre and polish benchmark only* (§1A: never copy its name, branding, designs, layouts, buildings, sounds or assets), vault-first asset rule, voxel pets for all 180 species with a rarity detail ladder (§5A), presentation fidelity passes with pass conditions (§5B), and milestones F (presentation) and G (launch readiness).
- **D-015 / D-016:** already resolved by D-017 (stud-voxel art direction; V6 gameplay). V7 confirms both and supersedes V6 as the brief.
- **Plan:** V7 implementation plan in [[Roadmap]] — awaiting owner approval before mass-producing assets or rewriting systems.

## D-034 — B3 training rules + catchability glow + bigger wild animals (2026-12-02)
- **Training:** a tick per whole second while standing in your own circle; at most 3 ticks paid per settlement (no bursts after hitches); each tick re-reads the highest unlocked band; station upgrades settle pending ticks under the old stats first; upgrades only (no downgrade), earned cash only. Training and casting are mutually exclusive via the `Training` / `Casting` attributes (no service cycle). The V6 gear factor stays within 0.75–1.25, so in Meadow ceilings hide small station differences — the benefit shows in later bands (tested).
- **Red glow (owner):** locked animals glow red with the reason (Range band or bait tier) when pointed at, selected or tapped; catchable ones get a gold outline. Same pure rules as the server; the server still validates.
- **Visibility (owner):** wild animals render 1.5× bigger (feeding region widened to match), the cast camera sits closer (24 studs up).

## D-035 — UIverse HUD kit as the HUD skin (2026-12-02, owner request)
- **What:** the owner supplied the free UIverse HUD kit and a reference screenshot. Only its **visual templates** are used (buttons, cash counter, toast, window shell + its icon sheet), extracted script-free into `src/shared/UI/UIverseKit.rbxm` and driven by our `client/UI/Kit.luau`. Layout follows the screenshot: top pills (Shop · Platform · Plot), left 2-column grid (Shop, Index, Bag, Settings, Platform, Home) with red “!” badges, bottom-left cash counter (+ income, Range), bottom tray, kit toast.
- **Why not install the kit as-is:** it is a complete mini-game (its own DataStores, ProcessReceipt and Robux products, packs, spin wheel, rebirth). That would fight our session-locked data and server-authoritative economy and add paid rolls that V7 excludes.
- **Licence:** free in games incl. paid; credit UIverse (UI) and @gvesster (icons); no reselling; icons not to be extracted into an icon pack. Credit recorded in the template (`Credit` value) and the Asset Registry.
- **New remote:** `GoToPlatform` (teleport to the casting platform; not while casting/training).

## D-036 — Borders, smaller plots, themed areas (2026-12-02, owner request)
- **Plots 56 → 44 studs** (crop area, resident area, beds rescaled to fit) so walks are shorter; row width 284.
- **Hub walls:** studded stepped-cliff walls (Meadow wall colours) around plots, plaza and platform row (`MapLayout.hub`), voxel trees on the back wall, solid hub ground; the template Baseplate is hidden (excess map cut).
- **Lane is animals-only:** an invisible barrier (CanQuery off, so aiming rays pass) across the lane entrance; players stay in the hub.
- **Lure inside the walls:** the client clamps the lure between the lane walls (`LURE_MARGIN` 1.5); the server ignores lure positions outside the lane rectangle.
- **Themed areas:** `World.BAND_THEMES` gives every band its own checker floor colours and wall style — Meadow grass cliffs + trees, Woodland log palisade, Wetlands reeds, Jungle vines, Savanna mesa strata, Desert sandstone pillars + crenels, Tundra ice crystals, Ocean coral, Volcano obsidian + lava seam, Prehistoric rib bones, Enchanted mushrooms, Crystal Caverns neon crystals, Sky Islands clouds, Galaxy neon stars, Celestial gold pillars. 18-stud walls; lane closed at its end.

## D-037 — Dice roll before the hatch shows the real draws (2026-12-02, owner request)
- `Quality.roll` now also returns each draw's natural grade; the catch payload carries `draws`. The client `DiceRoll` shows one die per rod die (gold first): drop-in spin that eases to a stop while the face flickers through rarity colours, each die lands on its real best draw (a gold die = the better of its two draws), the best die glows and the grade name appears (“(guaranteed)” when a guarantee lifted it). Then the egg hatches. Skippable, presentation only.

## D-038 — Luck dice and rarer, richer mutations (2026-12-02, owner; replaces the V6 “best of N grade draws” rule)
- **Dice:** the rod still has gold/white dice (V6 counts: gold = ⌊n/2⌋, white = n mod 2). Every die rolls **2–6**; a **gold die adds +1**; **luck = product** of the values (owner example: 3 gold + 1 white rolling 4, 6, 2, 2 → 5 × 7 × 3 × 2 = ×210). Rolled on the server, sent to the client for the animation.
- **How luck applies (proposed, config `Dice.EFFECTIVE_SCALE`):** effective tries E = 1 + log₂(luck) × 0.5 (×4 → 2, ×210 → 4.9, ×5.7M → 12.2). The chance of reaching each grade ≥ Uncommon, each size above Normal, and each mutation becomes 1 − (1 − p)^E. Grade tables, bait bump and guarantees are unchanged. The collection benchmark (“1 in N”) stays luck-free so it means the same for everyone.
- **Mutations (owner: “Shiny 1/40, ×40, etc.”; others proposed):** Silver 1/25 ×25, Shiny 1/40 ×40, Gold 1/60 ×60, Diamond 1/150 ×150, Cosmic Finish 1/500 ×500 (`Config/Quality.FLAGS`, cash = odds). The V6 worked examples change accordingly ($10 Divine Huge Shiny Diamond rabbit = $480K/s; + Cosmic = $240M/s — tested). Economy tuning (Milestone E) re-checks pacing with these factors.
- **Presentation (owner video as reference, our own art):** luck dice roll (pips spin, land on 2–6, ×value tags with +1 on gold, LUCK counter, big rainbow ×total), then the egg (tinted to the animal) drops with “[1 in N]”, grows through each size step (Normal → Big → Large → …) with size words and rising odds while cracking, each mutation pops (“SHINY!”), then bursts into the animal with its rarity-coloured name.

## D-039 — One window at a time; Shop / My Animals / Index on the kit windows (2026-12-02, owner)
- **Bug fix:** opening a menu now closes every other menu (`client/UI/Windows.luau` registry); the catch card closes them all.
- **Look (owner screenshots as layout guide, our own art and content):** kit window shell — coloured header bar with the title left and a red X right, dark body. **Shop** (orange): centred section pills (🎣 Rods | 🌱 Plants) with lines either side, gradient cards with big outlined names, chunky orange Buy buttons. **My Animals** (magenta): green 🐾 pen counter pill in the header, rarity-coloured cards (Place / Store), empty message, big orange **PLACE BEST** (server `PlaceBest`: the pen ends up with your highest earners, income settled first). **Animal Index** (purple, new): ◀ biome ▶ selector over all 15 biomes, tall biome card with completion %, 4×3 species grid (“???” until discovered, coloured by bait tier), progress bar, detail panel with a 3D preview or black silhouette, “Discovered: n/180”. The screenshots' Robux egg offers are not used (V7: no paid rolls).
- **New data:** attribute `IndexList` (discovered species ids); remote `PlaceBest`.

## D-040 — Animal Blueprint for every new pet (2026-12-02, owner)
- Every animal not yet designed is built from the owner's blueprint prompt, kept in [[Animal Blueprint]] (idea sentence → creature id, ratio, pose, concept, hex palette by role, 5–6 hero features, rarity detail, mutation compatibility, geometry / render / export rules), and judged against the owner's stud-voxel reference screenshots (benchmark for the look only; no creature is copied).
- Pipeline: vault first (D-018), then the `lihfolk-stud-voxel` pack. Blender MCP when Blender is open with the add-on connected; otherwise headless `blender-launcher.exe` (the MCP server was not reachable on 2026-12-02, so the cow was built headless).
- Render rules are met by a project script, `tools/showcase_render.py` + `tools/showcase_sheet.py` (grey grid floor, dark backdrop, soft overhead key + rim, contact shadow, ¾ hero + front/side/rear); the skill's own green sheet stays as the rig check. The skill files are not modified.
- First animal built this way: **Cow** (Meadow, common).

## D-041 — Sunken lane, thinner bands, fewer animals, burrows (2026-12-02, owner)
- **Elevated view:** instead of raising every hub object, the lane is a valley: `BAND_TOP = -16` while plots, plaza and platform keep their heights, so the platform looks down on the animals. A three-strata cliff closes the drop under the platform edge; ground “shoulders” at hub level sit beside the lane walls so the raised view never looks over the walls into empty space; lane walls are 19 studs from the valley floor (a low rim seen from the hub). Range markers are lower (8 studs).
- **Never under the view:** band 1's roaming area keeps `NEAR_CLEAR = 20` studs from the platform (`MapLayout.wildArea`), so animals can't walk into the hidden strip under the cliff lip.
- **Thinner, less crowded:** `BAND_LENGTH` 120 → 64 (“vertically thinner”), `PER_BAND` {8, 6} → {4, 3}, `MIN_CARROT_SPECIES` 3 → 2, `EDGE_INSET` 10 → 8. `LANE_WIDTH` is unchanged (100).
- **Burrows:** one burrow per side wall per band (`MapLayout.dens`, 2 studs inside the wall). Each animal walks out of a random burrow, roams for 25–50 s (`LIFETIME_MIN/MAX`), then walks into the nearest burrow (state `leaving`) and is replaced after `RESPAWN_DELAY`, so the lane keeps changing. Starting lifetimes are staggered. A reserved animal never leaves; releasing it lets it leave if its time is up.
- **Rarity tag:** hovering an animal (or dangling the lure over the cast target) shows its name and species rarity above its head; rarity = bait tier on the grade scale (Common, Uncommon, Rare…) with the grade colours, matching the Index.

## D-042 — First catch is a showpiece (2026-12-02, owner)
- The first catch ever is at least **1 in 50** on the collection benchmark (`FIRST_CATCH_ONE_IN = 50`). `Catch.roll` redraws grade + traits from the normal (luck-adjusted) odds up to `FIRST_CATCH_REROLLS = 400` times and keeps the first draw that qualifies (otherwise the rarest), so the first animal varies (a Colossal, a Shiny, an Epic Huge…). Detected by `guarantee.lifetimeCatches == 0`; the Legendary-by-6 guarantee state is the one returned with the kept draw. Catch cash (25 + 75 discovery) is unchanged.
- Why: the first 30 seconds should feel lucky for the target audience; the benchmark is luck-free, so “1 in 50” is the number the hatch shows.

## D-043 — Pen capacity upgrades (2026-12-02, B4)
- +2 per purchase from 4 to 20 (V6 §8), paid with earned cash; PROPOSED prices `CAPACITY_PRICES` = $250, $800, $2.5K, $7.5K, $20K, $50K, $125K, $300K (tune after a playtest). Pure rule `Habitat.capacityPrice/upgradeCapacity` (settles income first, refuses without cash or at the cap).
- Bought from the **+2 Pen** button in My Animals (remote `UpgradeCapacity`, rate-limited) or the ProximityPrompt on the gold Capacity pad in front of each plot (owner only). Uses the existing `capacity` field: no save-schema change.

## D-044 — Build pets live in the owner's Blender through Blender MCP (2026-12-02, owner)
- The owner wants to watch models being created and refined in real time, so pets are built in the open Blender session through Blender MCP (`execute_blender_code` + `look`) instead of headless runs.
- The pack's `studlib.py` is headless-only: it calls `read_factory_settings` (wipes the open file), saves over the open file at the end, and a rebuild would create `Pig_Idle.001`-style duplicates that the exporter would pick up by name. `tools/live_stud.py` runs the same builder code with those parts patched in memory (the skill files are untouched): a fresh scene `AAA_<Name>` per pet, a rebuild clears only that pet's datablocks, export writes only the pet's scene (`bpy.data.libraries.write`), plus a `blockout` stage (big volumes only) for the silhouette-first rule, a grey studio, viewport framing and `showcase()` renders.
- Studio lights in both showcase tools were doubled after the pig's first live render showed colours darker than their hex values.

## D-045 — Canyon lane, green hub, golden sun, simple HUD (2026-12-02, owner reference)
- The owner's reference shows a canyon lane ahead of the plots: thick walls with a checker dirt face, green tops and trees, burrows, a bright green checker hub and a big low sun. We build our own version: per band, one canyon wall per side (checker face blocks are the wall body itself, so nothing is layered over a face), a cap-coloured checker top, an outer rim in line with the hub walls. Near bands (1–3) use smaller blocks; far bands bigger ones for the part budget (~800 parts added).
- The sun is aimed with ClockTime + GeographicLatitude (searched at startup) rather than a custom sun part, so shadows and the sky's sun disc agree.
- Animals cross the lane burrow to burrow (owner: their objective is to cross), replacing the lifetime wander (D-041).
- Only voxel species spawn (`VOXEL_ONLY`) so the lane never mixes two art styles; graybox species come back as their models land.
- HUD: Shop + Index left, Pets right, Settings gear by Range (owner). Zoom max 55 studs.

## D-046 — Item models: faceted low-poly with one palette texture (2026-12-02, owner prompt)
- The owner's plant and rod sheets are faceted low-poly, unlike the stud-voxel animals; the owner asked for that look for items, so items follow it.
- One mesh + one material per item sampling a shared 128 px palette (16 × 16 swatches; faces' UVs at swatch centres, Closest filtering), embedded in each FBX: Roblox MeshParts take one texture, so colours survive the import exactly. Glow accents are a separate `<Item>_Neon` mesh (Material Neon in Studio).
- 1 unit = 1 stud; FBX Apply Scalings = FBX Units Scale, Z forward, Y up (vault *Exporting FBX vs GLB*). Rods ~4 studs grip-to-tip (no held-rod model existed: recorded assumption), origin at the grip middle, tip coordinates in `manifest.json`.

## D-047 — Casting strip and mountain canyon (2026-12-02, owner reference)
- The raised casting platform is replaced by a ground-level orange checker strip across the whole lane edge with a white glowing line (`PLATFORM_WIDTH = LANE_WIDTH`, `PLATFORM_DEPTH = 10`, part `CastingPlatform` kept for the client's on-platform check). The cast cutscene (planned) starts at that line.
- Canyon sides become stepped blocky mountains (random rising columns, kept low near the hub) instead of a flat canyon top.
- Upgrade boards are clicked (ClickDetector), not held.

## D-048 — Dice-driven mutations and sizes, Lucky Snipe, save v6 (2026-12-02, owner reference)
- The owner's chance screenshots replace the old traits: **one mutation per animal** (Silver ×1.5, Gold ×3, Ruby ×5, Rainbow ×10 money) and **7 sizes** (Normal ×1, BIG! ×2, LARGE! ×3, HUGE! ×5, MASSIVE!! ×10, GIGANTIC!! ×20, COLOSSAL!!! ×30). Both depend on the rod's dice: x = log2(luck), luck = product of the dice values.
- Model: `Config/Quality.SIZE_ANCHORS` gives P(size ≥ each) at x = 1, 4, 8.2, 12.5, 16.6, 22.5 (log-linear between, clamped outside); `MUTATION_ANCHORS` gives P(any mutation) (linear), split by fixed shares .445/.245/.175/.135. Anchors at 8.2 and 16.6 are the reference's "best roll" for 2 Gold + 1 Normal and 5 Gold + 1 Normal; 12.5 was added so the averages match too (5G+1N average: Large 57.4 % vs 57.1 %, no mutation 68.4 % vs 68.4 %). Rates are rounded, as the owner allowed. Grade luck still uses `Dice.effective`.
- **Lucky Snipe** (Robux item in the reference): fixed tables (Gold 30 / Ruby 30 / Rainbow 40; Huge 10 / Massive 45 / Gigantic 30 / Colossal 15). Charges live in `profile.luckySnipes`; a catch with a charge uses the Lucky tables and spends one in `Catch.apply` (repeat-safe). **The Robux sale is not live**: `Config/Products.LUCKY_SNIPE.productId = nil` until the owner creates the developer product, and ProcessReceipt must wait for the DataStore save path (grant only after a safe save). The Advent Calendar gives free charges.
- **Save v6** (`luckySnipes`; old sizes remapped tiny/normal→normal, titanic→gigantic, colossal/gargantuan/cosmic_size→colossal; stacked flags reduced to the best one: silver/shiny→silver, gold→gold, diamond→ruby, cosmic→rainbow). No player saves exist yet (memory adapter only); the owner's request to change the chances covers this migration.
- The collection benchmark now uses a fixed comparison profile at x = 1.9 (one white die's average).

## D-049 — Carry the catch home, held rod with auras, Advent Calendar, save v7 (2026-12-02, owner)
- **No "Caught!" card:** after the world hatch (dice, size steps, name and rarity) the client asks `ReturnToPlot` and the player arrives home **carrying** the animal (server `CarryService`: model welded in front of the character, visible to all; attributes `Carrying`/`CarryName`). The animal is already safely in the bag (Catch.apply), so carrying is only a view: `CarryBar` offers **Place in pen** (PlaceAnimal) or **Keep in bag** (`DropCarry`). Respawn, a new cast or leaving ends it. `UI/Reveal` is no longer used by the cast (kept for now).
- **Held rod:** the equipped rod is in the right hand, built from parts per tier (`Config/RodLooks`, `Shared/HeldRodModel`) until the owner uploads the FBX meshes. Hidden while carrying.
- **Auras** (owner: late items must look worth the grind): rods 9–16 and plants 11–15 get particles (Roblox built-in `rbxasset://textures/particles/*` engine textures, no uploads), a PointLight and spinning Neon rune rings (`Config/Auras`, `Shared/Effects/Aura`, client `Effects/AuraSpinner`). The Blender models got unique features and aura geometry on their `_Neon` meshes (e.g. Infinity: floating ∞, double helix, rune rings; World Tree: rune ring, glowing fruit, light motes).
- **Dice roll:** the roll is centred (centre-anchored scaled root) and moves more with more dice (spin, fly-in, shake, speed lines, bob scale with `energy` = (dice − 1) / 7); reduced motion stays calm.
- **Advent Calendar:** 24 doors, one per UTC day played, in order, from 2026-12-01 to 2027-01-07 (grace to finish). Cash doors pay a % of the next rod's price (min $100) so they matter at every stage; doors 4, 10, 16, 21, 24 give Lucky Snipes (24 = 3 + 50 %). Server time only; pure rules `Core/Advent`. **Save v7** adds `advent = { year, opened, lastDay }` (resets when `YEAR` changes).

## D-050 — B5 visitors and the phone layout pass (2026-12-02, owner approved the B5 plan)
- **Visiting** is a teleport to another player's gate (`VisitPlot(slot)`, rules in pure `Core/Visit`); the server sets `Visiting`/`VisitingName` and sends visitors home when the owner leaves. No save change: the Visit list reads public plot attributes (`OwnerName`, `AnimalCount`, `IncomeRate`).
- **Visitors only look.** Audit result: every owner action (PlaceAnimal, StoreAnimal, PlaceBest, UpgradeCapacity, the pen board click, PlantCrop/StoreCrop/EquipBait, StartTraining/BuyStation, PlaceItem/MoveItem/StoreItem, BuyRod/EquipRod) already works only on the caller's own profile and plot, so a visitor can't change another pen by construction; no new checks were needed.
- **Inspect** is a read-only card from resident node attributes (`Grade`, `Size`, `Mutation`, `Rate`), opened by tap/click or ButtonY (nearest resident); not during a cast or hatch.
- **Phone pass:** windows fit the *safe area* (viewport minus the top-bar inset) through one helper `Scale.fitWindow`; the left rail turns into two columns when its buttons would not fit; the hatch Skip button moved from the bottom-right (touch jump button) to bottom centre; the carry bar scales down on narrow screens. Known limit, left for the owner's emulator check: on the smallest landscape phones windows scale to ~0.45–0.55, so their 56 px buttons render at ~25–31 px (under the 44 px target); fixing that needs full-screen phone layouts per window (planned with the V6 menus work).

## D-051 — C1 DataStore saving, one Shop stall (2026-12-02, owner bug reports)
- **DataStore adapter:** `Data/DataStoreAdapter` keeps the MemoryAdapter contract: each key `player_<UserId>` in store `PlayerData_v1` holds `{ data, lease = { token, expiresAt } }`; load, save and release are single `UpdateAsync` calls that check the lease token first, so two servers never write the same key (vault *Session Locking and Profile Libraries*, *Saving Correctly - Autosave and BindToClose*). Autosave 60 s renews a 300 s lease; leave and BindToClose save and release. `Tuning.Data.ADAPTER = "auto"` probes the store at boot and falls back to memory with a loud warning (and the HUD badge "NOT SAVING - test data") when Studio has no API access. Saves are skipped (with a warning) if the profile holds a value a DataStore can't store (`ProfileSchema.storable`).
- Known limit: if a server crashes without BindToClose, the player's key stays locked until the lease expires (≤ 5 min); C2 can add a takeover rule.
- **One Shop:** the Plant Shop stall is removed; the remaining stall is called **Shop** and opens the same window (rods + plants tabs) as the HUD Shop button.

## D-052 — THROW! skill check on every cast (2026-12-02, owner video spec)
- After picking an animal, a **THROW!** meter runs: a white marker sweeps a symmetric bar **POOR 0.5x | GOOD 1x | PERFECT 2x | GOOD 1x | POOR 0.5x**. Click / tap anywhere, the THROW! button or controller **R2** throws. The multiplier scales the dice luck used for size and mutation (`Catch.roll(..., throwMult)`: luck used = dice luck × mult; the dice faces shown are unchanged).
- Everything tunable is in `Config/ThrowMeter` (PERIOD 1.6 s, zone half-widths 0.07 / 0.26 / 0.5, multipliers, MAX_LAG 0.3 s, TIMEOUT 8 s → POOR). Rules are pure `Core/ThrowMeter` (position, zoneAt, clampTime, judge), shared by client and server.
- **Server authoritative:** StartCast sends `meter` (server start time); the client draws the marker from `Workspace:GetServerTimeNow()` and sends `Throw(t)`; the server clamps t into `[max(start, now − MAX_LAG), now]` and judges the zone itself. The lure counts only after the throw (MoveLure ignored before), and the cast timings start when it lands. **Known limit:** a modified client can still choose any moment inside the 0.3 s lag window (or simply time well with a script); that is the same power a skilled player has, so it can't grant more than PERFECT.
- PERFECT: pulsing golden glow on the zone, 2D gold sparkles on the bar and a 3D gold burst on the lure (engine texture `rbxasset://textures/particles/sparkles_main.dds`, no upload). Integrated into the existing cast; nothing else replaced.

## D-053 — Target Practice opens the areas; rods don't (2026-12-02, owner)
- The rod-area gating added in 77f9cb0 is **reverted**: any rod can be bought and used anywhere; rods only change dice luck and Range per catch. Areas open by **Range** alone (`RangeCurve.bandFor`), as before.
- The training station is now **Target Practice**: train there for Range, and upgrade the target (Wooden → … → Celestial, ×1 … ×10000 Range per tick) to reach farther areas faster. A blue **upgrade board** beside the practice target ("🎯 Wooden > Stone", price) buys the next tier with one click / tap (owner only, same server rules as `BuyStation`; controllers use the panel's Upgrade button). The panel says "Cast into Woodland: N more Range".

## D-054 — Background music player (2026-12-02, owner)
- `Config/Music` lists the three licensed tracks from [[Asset Registry#Audio]] (Kevin MacLeod, CC BY 4.0; the three game-soundtrack links stay rejected). Client `Audio/MusicController` shuffles them with fades in a `Music` SoundGroup; the owner then supplied 13 usable Roblox audio ids (Roblox licensed library: APM, DistroKid, Monstercat; plus a Pixelland upload); one id Roblox lists as removed for copyright was left out. A track that doesn't load within 12 s is skipped. A HUD **Music** button (shown once a track is uploaded) mutes / unmutes. The credit line must go in the game description.

## D-055 — Fixed species rarity, plaza leaderboard, save v8 (2026-12-02, owner)
- Rarity is fixed per species (`Species.rarity`: Common or Uncommon); a catch no longer rolls a grade, only size and mutation vary. The guarantee state still counts lifetime catches.
- The Index and Leaderboard stalls are replaced by one plaza **leaderboard board** (Playtime, Money, Rarest Pet; top 6, refreshed every 5 s; pure `Core/Leaderboard`, server `Social/LeaderboardService`). **Save v8** adds `playtime` (seconds).
- Lost interest ends the cast so the player can recast at once.

## D-056 — Polish P2–P4 (2026-12-02, owner approved the polish plan)
- **P2:** hatch ~1.5× slower with a build-up (`Config/Hatch`), richer egg, much bigger sizes (BIG 1.5× … COLOSSAL 5×; pen display capped at 3.4×).
- **P3:** `UI/Restyle` softens every GUI as it appears (navy outlines, thinner strokes, faint studs, gradient sheets and buttons; tokens `Theme.Soft`).
- **P4:** procedural rod throw / reel (`Effects/RodMotion` bends the held rod's grip weld, no animation uploads), "+$X" reward pop for big cash jumps (`Effects/RewardPop`), and a happy double hop when a pet is placed (WildView).

## D-057 — P5 cutscenes: egg launch, lane fly-over, first pet (2026-12-02, owner approved)
- **Egg launch** (our own take on the "egg flies into the sky" moment in the owner's benchmark video; nothing copied): after the size steps and mutation, the egg rockets straight up with a flame-and-sparkle trail while a big **"1 in N"** counter climbs (log scale) to the catch's collection odds (`Traits.benchmark`). Rarer catches go higher and longer (1.6 s / 40 studs for 1 in 1, +0.7 s / +60 studs per ×10, caps 5 s / 420 studs) and pass sky layers (Above the clouds → Sunset → Into space with stars → Deep space → Past the galaxy) shown as a screen tint + caption. It bursts in the sky, a white flash cuts back to the ground and the animal is shown there as before. Letterboxed, skippable (Skip / B / Esc), reduced motion keeps the old ground burst. Numbers in `Config/Hatch` (LAUNCH_*), rules in pure `Core/HatchLaunch` (tested).
- **Lane fly-over:** the first time a player with no catches (empty `IndexList`) steps on the casting strip, a skippable camera flight shows Meadow, Woodland · 120 Range and Wetlands · 1.2K Range, then returns: "Train at Target Practice to cast farther!".
- **First pet:** when the pen goes from 0 to 1 and the player owns exactly one animal, the camera orbits the pet with "Your first pet! It earns $X/s".
- No save change: the two first-time shots are once per session and keyed on existing attributes, so a returning player with a catch never sees the fly-over. Particles use built-in engine textures (`fire_main.dds`, `sparkles_main.dds`), no uploads.

## D-058 — P6 world look: lane dressing, plaza dressing, colour grade, clouds (2026-12-02, owner approved)
- **Lane:** themed stud props in clumps along both lane edges of every band (3 kinds per band style, `Config/Decor.STYLE_KINDS`: Meadow bushes / flowers / rocks, Woodland pines / logs / mushrooms, Wetlands reeds…, Desert cacti / bones, Ocean coral crystals, Crystal Caverns glowing crystals…), coloured from each band's theme. They sit only in the strip between the wall and the animals' roaming area, never in a burrow walkway (±6.5 studs) or behind a Range marker; ~256 props (~1,000 parts) for 15 bands, more clumps on the first three bands. Clumps (one big prop + smaller ones, long-tail sizes) instead of an even sprinkle, per the worldbuilding skill (vault *World Composition and Set Dressing*).
- **Plaza:** lanterns every 24 studs along the lane side of the plaza (every 2nd has a warm PointLight, no shadows: mobile light budget), bunting between neighbouring lanterns, flower boxes beside the stalls, and a bench with two flower boxes in each free corner of the platform row. The plot side of the plaza stays clear (Target Practice, signs and boards live there).
- **Look:** a gentle `ColorCorrectionEffect` (contrast +0.08, saturation +0.12, warm tint) and soft Terrain `Clouds` on top of the golden-hour lighting (D-047).
- **Performance / safety:** all decor is anchored, CastShadow off, CanQuery/CanTouch off (clicks, aim and the lure pass through); only lantern posts and bench seats collide. Placement is the pure `Core/Scatter` (tested: inside the strip, outside keep-outs, spaced, deterministic). Own seeds, so the existing layout doesn't move. No meshes, textures or asset ids.
- Not done (proposed): a speed trail when running (from the benchmark video), per-band skyboxes from the LihFolk pack (needs uploads), stall crates/barrels.

## D-059 — C2: durable catch acknowledgement + reconnect reconciliation, save v9 (2026-12-02, owner chose "both")
- A committed catch is now saved soon after (`DataService.saveSoon`: 2 s later, never more often than one save per 15 s per player) instead of waiting for the autosave, so a crash right after a catch rarely loses it.
- Leaving while the animal is eating the bait commits the catch (it was rolled the moment it bit) before the leave save. Both `DataService.beforeRelease` and CastService's own `PlayerRemoving` run it (handler order isn't guaranteed); the commit is idempotent.
- **Save v9** (additive, migration `[8]` is a no-op; `repair` fills the fields): `unseen { animalId }` (max 10, catches the player hasn't seen hatch) and `indexClaimed { [biomeId]: true }` (D-062). Old saves load unchanged.
- The client acknowledges each hatch (`AckCatch(id)`); on the next join anything still unseen is listed in a **"While you were away…"** card (`UI/MissedCard`), and OK acknowledges all (`AckCatch("all")`). The animals were already in the bag — the card only tells the player.
- Why: the brief's C2 asks that a catch is never lost or duplicated across disconnects and that the player learns what happened. Reconciliation is shown once per session from the join-time list, so it never races a live catch.

## D-060 — "Pen full!" quick-upgrade bar (2026-12-02, owner benchmark video)
- When the pen is full and an animal is waiting (bag or carried), a green bar above the tray says **Pen full!** with a **+2 PEN $X** button (red when affordable, grey when not) that sends the existing `UpgradeCapacity` (server checks price). "×" hides it until the pen or capacity changes; hidden at MAX, during casts, hatches and visits. Client only (`UI/PenFullBar`), no new remote. Our own layout; nothing copied.

## D-061 — Running speed trail (2026-12-02, owner benchmark video)
- Every character gets a server-made `Trail` on its root (two attachments, tapering, `Tuning.Trail`), coloured from the equipped rod's look (`Config/RodLooks` accent → tip), recoloured on rod change and respawn. A Trail draws only while moving, so standing still shows nothing. Everyone sees everyone's trail; one Trail per player, no particles (mobile budget).

## D-062 — Index area completion rewards (2026-12-02, owner benchmark video)
- Discover all 12 species of an area to claim its reward once from the Index: cash = 100 % of the price of the rod one tier above the area's reference rod (Meadow $250, Woodland $1K…; at least $100), plus 1 Lucky Snipe from Woodland (band 2) on. PROPOSED values in `Config/IndexRewards`.
- Rules in pure `Core/IndexRewards` (tested; an area with no species is never "complete"); server `Habitat/IndexRewardService`, remote `ClaimIndexReward(biomeId)` → `IndexRewardResult`; attributes `IndexClaimed`, `IndexReady`. The Index shows a gift button at the end of each area's progress bar (grey with the reward until complete, gold pulsing **CLAIM!**, green ✓ Claimed) and the HUD Index square gets a red "!" when a reward waits.
- Only Meadow and Woodland are catchable today, so only their rewards are reachable; the rest unlock as their bands are tuned. The "???" silhouettes already existed (D-039).

## D-063 — C3: selling, favourites, confirm valuable sales, Sell Stall, Bag full bar (2026-12-02, owner approved)
- **Price:** a bag animal sells for 60 s of its income ($/s × `Economy.SELL_SECONDS`, at least `SELL_MIN` $5). PROPOSED: playtest to tune. The server prices and pays; every sale saves soon (`DataService.saveSoon`).
- **What can sell:** only bag animals (residents earn: store them first); favourites (♥) never sell. **Valuable** = Uncommon or rarer, BIG or bigger, any mutation, or the last of its species: selling needs `confirmed = true`, which the client sends only after a confirmation card ("Sell your Fox? … You can't get this one back"). The server is the judge; a stale client gets reply `"confirm"` and shows the card.
- **Sell All** (My Animals window and the Bag full bar) sells only plain duplicates: never favourites, valuables, residents, the animal being carried, or the last copy of a species (oldest copies go first). One confirmation with the count and total.
- **Sell Stall** on the plaza now has a prompt (E / X / tap) that opens My Animals. A red **Bag full! 60/60** bar (SELL ALL, OPEN BAG) sits above the green Pen full! bar, so "bag full" and "pen full" never look alike (V7 §9).
- **No save change:** every animal record has had `favorite` since save v3; the version stays 9. A sold animal leaves `animals` and `unseen`; the Index keeps the species.
- Pure `Core/Sell` (tested); remotes `SellAnimal`, `SellAll`, `SetFavorite`; results through `HabitatResult` (actions `sell`, `sellall`, `favorite`).

## D-064 — C4 Index: area tabs, variant record, clues, NEW stickers, save v10 (2026-12-02, owner approved)
- **Area tabs** replace the ◀ name ▶ pill: 15 tabs in a scrolling row with "n/12", 🔒 + Range for areas you can't cast into yet, 🎁 reward waiting, ✓ complete, a red dot for NEW species; LB / RB switch areas. The Index opens on the first area with NEW species, else the farthest unlocked area.
- **Variant record (save v10, additive):** `indexLog[speciesId] = { n, s, f, b, nw }`: catches ever, sizes and mutations found, the best catch by the collection benchmark (`b.o` = "1 in o", labelled Standard → Showpiece with the existing `VARIANT_BADGES`), and the NEW flag. Written by `Catch.apply` in the same commit as the catch (a repeated transaction doesn't count twice). Old saves get `indexLogBackfill = true` from migration `[9]`; on load the server fills the log once from the animals owned (sold animals can't be counted) and clears the flag. Pure `Core/IndexLog` (tested).
- **Detail panel:** caught ×n, a row of 7 size pips and 4 mutation gems (lit when found), the best catch, and **odds**: tapping a row lists the chance of each missing size / mutation with your current rod (`Traits.average` of the rod's dice — the same numbers as the Luck panel). Every species shares the dice odds, so odds are per variant, not per species.
- **Clues:** an original one-line hint for each of the 24 Meadow / Woodland species (`Config/IndexClues`) plus rarity, bait, area and Range. Species that can't appear in the lane (untuned, or no voxel model yet: the WildlifeService rule) say "Not in the lane yet: coming in a later update".
- **NEW:** a first discovery is NEW until its area is opened in the Index (`IndexViewed(biomeId)`, validated + rate-limited); stickers stay visible until the window closes. The HUD Index "!" lights for NEW species or a waiting reward.
- **Totals:** "Discovered n/180 · Variants n/1,980" (180 × (7 sizes + 4 mutations)).
- Not done: grade-guarantee progress (the brief asks for it, but D-055 made rarity fixed per species, so there's nothing to count).
