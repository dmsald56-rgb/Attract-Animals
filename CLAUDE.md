# Attract an Animal — Claude project instructions

Roblox experience developed in VS Code/Claude Code and synced to Roblox Studio with Rojo.
These rules are permanent. Read `docs/Progress.md` and `docs/Roadmap.md` at the start of every session.

## Status and session start
- **Active brief: `docs/Attract_an_Animal_Master_Prompt_V7.md`** (V7, 2026-12-02, D-033) — the gameplay source of truth; it keeps every V6 table and requirement and adds the reference benchmark, voxel pets for all 180 species, fidelity passes and launch readiness. V6 and earlier briefs live in `docs/Archive/` (never build from them, never delete them). Design: `docs/GameDesign.md`. Plan: `docs/Roadmap.md` (V7 milestones A–G).
- **Reference game policy:** Snipe For Animals (Marde Studios) is a genre and polish *benchmark* only. Never copy its name, branding, characters, animal designs, UI layouts, icons, buildings, map, sounds or assets; ship only original, owner-made or licensed work. Research notes live in `docs/Reference Research.md`.
- **Build one sub-milestone per session** (M1.1, M1.2…); never the whole game at once. Gameplay code only after the owner approves the plan for that milestone.
- **Game name: Attract an Animal** (renamed from “Grow a Habitat!” on 2026-12-02, D-021; the verbatim briefs still use the old name, and the project folder on disk may still be called `Grow a Habitat!`).
- **When the owner says “continue Attract an Animal”** (or the old “continue Grow a Habitat”): read `docs/Attract an Animal.md` (hub) → latest entry in `docs/Progress.md` (Build Log) → the active milestone note (`docs/First Playable.md` for Milestone A). Code and verified tests are the source of truth for current behaviour.
- **End every session with:** exact steps to try the change, what the owner should see/hear when it works, and the next milestone. Never claim a Studio test, mobile FPS, licence or successful save that was not verified; say whether verification was static, automated or a live Studio playtest.

## Toolchain
- Rojo **7.7.1** via Aftman (`aftman.toml`). Sync: `rojo serve`, then Connect in the Studio Rojo plugin.
- Language: Luau (`.luau`). Script type is set by suffix: `*.server.luau` = Script, `*.client.luau` = LocalScript, plain `*.luau` = ModuleScript.
- **Lune 0.11.2** via Aftman (D-011). Unit tests: `lune run tools/run-tests` (must stay 0 failed before every commit). Same specs in Studio via Workspace attribute `RunTests = true`. Pure modules under test never `require` other modules.
- Before committing code: run the tests, syntax-compile all `.luau` with Lune's `@lune/luau` compiler (`lune run tools/compile-check src tests tools`), and `rojo build -o <scratch path>.rbxlx`.
- No linter/formatter is installed yet (Selene/StyLua). Ask before adding any tool or dependency.
- Python 3.12.10 (python.org install, `%LOCALAPPDATA%\Programs\Python\Python312`). **Use the `py` launcher**, not `python`: the system PATH lists the Microsoft Store `python` alias first, so `python`/`python3` can open the Store stub. If `py` is not found in an old shell, use `%LOCALAPPDATA%\Programs\Python\Launcher\py.exe`.

## Rojo configuration (preserve it)
`default.project.json` is a working configuration. Do not restructure, rename or remove existing mappings without approval. Adding new mappings is fine when documented in `docs/Architecture.md` and `docs/Decisions.md`.

| Disk | Studio |
|---|---|
| `src/server` | `ServerScriptService.Server` (Folder; bootstrap `Main.server.luau`) |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` (Folder; bootstrap `Main.client.luau`) |
| `src/shared` | `ReplicatedStorage.Shared` (Folder) |
| `tests` | `ServerStorage.Tests` (Folder; specs + Runner, Studio-only) |

Never add `init.*` files to these folders: that turns the folder back into a script (D-003). Verify structural changes with `rojo build -o <scratch path>.rbxlx`.

## Coding standards
- **Modular:** one responsibility per ModuleScript. Services/controllers expose `Init`/`Start` style entry points; scripts only bootstrap modules.
- **Typed Luau:** `--!strict` in new modules where practical; type exported tables and remote payloads.
- **Config over constants:** tunable numbers (prices, timers, growth rates) live in shared config modules, not scattered literals.
- **Clean up:** disconnect connections, use `task.*` (never `wait`/`spawn`/`delay`), avoid per-frame work that can be event-driven.
- Names: PascalCase for modules/services, camelCase for locals and functions. Keep files small and focused.
- **Generated geometry:** overlapping or touching parts must never share a visible face plane (z-fighting flicker, see Bugs B-003): offset by ≥ 0.05 studs or nest one fully inside the other. Don't rely on objects from the place template (Baseplate texture, SpawnLocation); WorldBuilder neutralises them at runtime.
- **Startup logging:** each side prints one line per service started (`[Client] X ready`, `[PlotService] …`) so a playtest Output log shows where boot stopped.

## Security — server authoritative
- The server owns all currency, inventory, growth, purchases, rewards and progression. The client only requests and displays.
- Every RemoteEvent/RemoteFunction validates: argument types, ranges, ownership, distance/cooldowns, and rate limits. Never trust client-provided values for money, items, positions of owned objects, or timers.
- Prefer RemoteEvents; avoid server→client RemoteFunctions.
- Player data: session-locked, retried, autosaved and saved on `BindToClose`; versioned schema with migrations (see `roblox-datastore-safety`).
- Purchases: `ProcessReceipt` must be idempotent and grant only after data is safely saved (see `roblox-monetization-compliance`).

## Cross-device (PC, mobile, tablet)
- UI uses `Scale`/`UIAspectRatioConstraint`/`UIListLayout`, respects safe areas and the mobile top bar, and has touch targets ≥ 44 px.
- Every action has a button; never rely on keyboard-only input. Use `ContextActionService` or input-agnostic handlers.
- Keep part counts, tris, textures and effects inside mobile budgets; test with Studio device emulation.

## LihFolk references
- **Plugin skills** (`lihfolk:*`): use the matching skill before non-trivial work — `lihfolk` (router), `roblox-system-builder`, `roblox-secure-remotes`, `roblox-datastore-safety`, `roblox-ui-builder`, `lihfolk-worldbuilding`, `roblox-trend-game`, `roblox-monetization-compliance`, `roblox-performance-audit`, `roblox-anti-exploit-review`, `lihfolk-assets`.
- **Knowledge vault:** bundled with the plugin at `~/.claude/plugins/cache/lihfolk/lihfolk/<version>/LihFolk Vault V2` (currently version 2.5.0). Prefer the `lihfolk-lookup` agent; search directly with `vault.py` (verified 2026-12-01):
  ```
  py "<VAULT>/_tools/vault.py" "<task or bug in plain words>"      # best 3 notes + symptoms
  py "<VAULT>/_tools/vault.py" --sections "<Note Title>"            # list headings
  py "<VAULT>/_tools/vault.py" --read "<Note Title>" "<heading>"    # read one section
  py "<VAULT>/_tools/vault.py" --api Class.Member ...               # check API names are current
  ```
  Fallback without Python: grep `<VAULT>/INDEX_SLIM.md` and `<VAULT>/SYMPTOMS.md`. Always look up limits, prices, policy and anything changed in 2025–2026. Cite note titles in `docs/Decisions.md` for important choices.

## Asset priority — vault first (permanent, D-018)
Before creating **any** asset or system (animals, mutations/sizes, crops/bait, rods, stations, buildings, fences, foliage, terrain, materials, rigs, animations, VFX, UI, gameplay code):
1. Search the owner's LihFolk vault — start at `000 Home` (`%USERPROFILE%\OneDrive\Documents\LihFolk Vault V2\LIH.FOLK.VAULT.V2.FULL\LihFolk Vault V2\LihFolk Vault V2\000 Home.md`), its asset indexes, the Asset Pack catalogues (`$LIHFOLK_ASSETS`), `vault.py`, and the installed skills' examples.
2. Open the real files (previews, .glb/.blend, scripts, code), not just notes.
3. Reuse if suitable and licensed → 4. adapt if minor → 5. build an original with `lihfolk-stud-voxel` (+ Blender MCP) → 6. from scratch only when nothing fits.
- Reference-only or unclear-licence items lend methods, never files. Never modify original vault/pack/skill files: copy into the project first.
- Record every search result that matters and every asset in `docs/Asset Registry.md`. Never claim an asset is available, licensed or working without checking.
- No mass production: one model (or one small batch) per approved task, preview sheet to the owner first. Local tools only; no paid AI generation services.
- Project asset folders (created with the first model): `assets/source/<category>/` (VOX `.py`, `.blend`) and `assets/export/<category>/<name>/` (`.glb`, rig json, `Data/Clips.luau`, sheet).

## Stud art skills (user-level, installed 2026-12-02, D-015 resolved by D-017)
- **`lihfolk-stud-voxel`** (`~/.claude/skills/lihfolk-stud-voxel`): use for any stud/voxel/blocky animal, pet, plant, prop, building or terrain. Always copy the closest example (`bunny.py`, `duck.py`, `examples/brick/props_brick.py`, `shop_brick.py`, `terrain_brick.py`) and edit it; output = rigged `.glb` + preview sheet; box-rig critters also export `<Name>Data.luau`/`<Name>Clips.luau`.
  - Blender 5.3 is a Microsoft Store install: the skill's default path (`C:\Program Files\Blender Foundation`) is missing and `blender.exe` in WindowsApps is access-denied. Run headless through `%LOCALAPPDATA%\Microsoft\WindowsApps\blender-launcher.exe` (verified: runs `--python-expr`, but its stdout is not captured, so check output files instead of `RIG_OK` lines).
  - `numpy` 2.5.5 + `Pillow` 13.0.0 installed for `py` (2026-12-02); test render (Oak) passed. `ffmpeg` only for MP4/GIF video mode (not installed).
  - Local only: skip the skill's "concept sheet in ChatGPT" step; use owner references or our own sketches. Blender MCP (`blender` server, `uvx mcp-for-blender`, add-on on port 9876 — verified answering `get_scene_info` 2026-12-02; its tools load in CLI sessions, not in this desktop app session) is for interactive inspect/edit/render; never change the owner's open scene without saying so; the skill itself runs headless.
  - Don't mass-produce models: one model per approved task, preview sheet to the owner first.
- **`folk-stud-ui`** (`~/.claude/skills/folk-stud-ui`): use for shops, bag/inventory, collection (index) cards, training station panel, upgrade menus, rarity badges, notifications and the main HUD. Primary UI workflow; the V6 look (Art Direction). Adapt to this game's screens (V6 §9) — never copy unrelated mechanics (rebirth, paid crates, gifts).
  - Style: white studded sheet, thick black outlines, vivid colours, chunky lipped buttons, text `UIStroke` 3.7 Bevel. Pressable = lip + studs; read-only = flat.
  - Our rules still win: Scale layouts, safe areas, ≥ 44 px touch targets, and **controller** support (initial selection, trapped navigation, B closes, focus restored — vault *Gamepad and Console UX*). The kit tests mouse only.
  - Code goes into our Rojo tree (`src/client/UI/…`), not installed via Studio `execute_luau`/`loadstring` as its workflow describes. Server grants all rewards/purchases.
  - Its hard-coded `rbxassetid://` images are public third-party Roblox assets (studs 3014551673, rays, icons): list each in `docs/Asset Registry.md` with owner approval before shipping; FOLK Icon Pack is mostly unlicensed (only Ranks + Keyboard Keys are CC0) — do not ship other icons.

## Assets
- Source: the LihFolk Asset Pack at the `LIHFOLK_ASSETS` environment variable (currently `C:\Users\itsri\OneDrive\Documents\LihFolk Vault V2\LIH.FOLK.VAULT.V2.FULL\LihFolk Asset Pack`). Search the `CATALOG.csv` files, not folders; check previews before choosing.
- Use only shippable rows: models `gate = A1-A18 pass`; materials/skies `family_status = pass`; animations/VFX `status = shipped|approved`.
- **Never use anything from `Dataset/` in the game.**
- Licence: use in this game and upload as **private** Roblox assets only; never redistribute.
- **Never invent Roblox asset IDs.** Use `rbxassetid://REPLACE_ME` and list required uploads in `docs/Asset Registry.md`. Uploading is the owner's step.
- Do not substitute Toolbox/web assets without approval. The LihFolk Asset Pack has no animals and its kits are faceted low-poly (wrong style for V6): use them for methods only, skies may be reused (see `docs/Asset Registry.md`).

## Ask first (approval required)
- Destructive changes: deleting/renaming files, restructuring folders or Rojo mappings, data schema changes that affect saved players, git history rewrites.
- Publishing to Roblox, uploading assets, changing game settings.
- Installing tools, packages or dependencies (Wally, Aftman tools, etc.).
- Pushing to any remote.

## Documentation (keep current — future sessions depend on it)
`docs/` is an **Obsidian vault** the owner reads and edits. The hub is `docs/Attract an Animal.md`. Re-read a note before editing it and never overwrite the owner's edits. Link notes with Obsidian `[[wikilinks]]` (D-005), keep standard Markdown, mark unbuilt ideas **(proposed)/(planned)**, and update the hub's milestone, how-to-play and next action whenever they change. `.obsidian/` is git-ignored. Do not modify the LihFolk vault (read-only reference).

| File | Update when |
|---|---|
| `docs/Attract an Animal.md` (hub) | Milestone, how to play the latest build, or next action changes |
| `docs/GameDesign.md` | Design changes (species, economy, rules) — summary of V6; the brief wins |
| `docs/First Playable.md` | Milestone A first-session flow, scope, test checklist results |
| `docs/Art Direction.md` | Stud-voxel style rules, palette, model briefs, references, acceptance shots |
| `docs/Architecture.md` (Roblox Implementation) | Any new service, module, remote, data field, save version or Rojo mapping |
| `docs/Roadmap.md` | Milestones/requirements planned, reordered or finished |
| `docs/Progress.md` (Build Log) | End of every session: changes, files touched, tests actually run, manual tests pending, next milestone |
| `docs/Asset Registry.md` | An asset is searched for, chosen, built, imported, uploaded or needed (name, category, source path, preview, licence, use, reuse status, modifications, Blender source, Roblox export, implementation status) |
| `docs/Archive/` | Superseded notes: move here with a banner instead of deleting |
| `docs/Decisions.md` | Any non-obvious technical or design decision (ADR style, with reasoning) |
| `docs/Bugs.md` | A bug is found, fixed or deferred |

## Git checkpoints
- Commit after each coherent, working step with a clear message (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`).
- Never commit place files (`*.rbxl*`), lock files, `sourcemap.json` or secrets.
- Work on `master` locally for now; no remote is configured. Never push without approval.
