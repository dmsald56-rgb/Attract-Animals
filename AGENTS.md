# Grow a Habitat! — Codex project instructions

Roblox experience developed in VS Code/Codex and synced to Roblox Studio with Rojo.
These rules are permanent. Read `docs/Progress.md` and `docs/Roadmap.md` at the start of every session.

## Status and session start
- Master prompt received (2026-12-01), kept verbatim in `docs/Master Prompt.md`. Design: `docs/GameDesign.md`. Plan: `docs/Roadmap.md`.
- **Build one sub-milestone per session** (M1.1, M1.2…); never the whole game at once. Gameplay code only after the owner approves the plan for that milestone.
- **When the owner says “continue Grow a Habitat”:** read `docs/Grow a Habitat!.md` (hub) → latest entry in `docs/Progress.md` (Build Log) → the active milestone note (`docs/First Playable.md` for M1–M2). Code and verified tests are the source of truth for current behaviour.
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
- **Knowledge vault:** bundled with the plugin at `~/.Codex/plugins/cache/lihfolk/lihfolk/<version>/LihFolk Vault V2` (currently version 2.5.0). Prefer the `lihfolk-lookup` agent; search directly with `vault.py` (verified 2026-12-01):
  ```
  py "<VAULT>/_tools/vault.py" "<task or bug in plain words>"      # best 3 notes + symptoms
  py "<VAULT>/_tools/vault.py" --sections "<Note Title>"            # list headings
  py "<VAULT>/_tools/vault.py" --read "<Note Title>" "<heading>"    # read one section
  py "<VAULT>/_tools/vault.py" --api Class.Member ...               # check API names are current
  ```
  Fallback without Python: grep `<VAULT>/INDEX_SLIM.md` and `<VAULT>/SYMPTOMS.md`. Always look up limits, prices, policy and anything changed in 2025–2026. Cite note titles in `docs/Decisions.md` for important choices.

## Assets
- Source: the LihFolk Asset Pack at the `LIHFOLK_ASSETS` environment variable (currently `C:\Users\itsri\OneDrive\Documents\LihFolk Vault V2\LIH.FOLK.VAULT.V2.FULL\LihFolk Asset Pack`). Search the `CATALOG.csv` files, not folders; check previews before choosing.
- Use only shippable rows: models `gate = A1-A18 pass`; materials/skies `family_status = pass`; animations/VFX `status = shipped|approved`.
- **Never use anything from `Dataset/` in the game.**
- Licence: use in this game and upload as **private** Roblox assets only; never redistribute.
- **Never invent Roblox asset IDs.** Use `rbxassetid://REPLACE_ME` and list required uploads in `docs/AssetList.md`. Uploading is the owner's step.
- Do not substitute Toolbox/web assets without approval. The pack has no animals, bushes, flowers or broadleaf trees (see `docs/AssetList.md`).

## Ask first (approval required)
- Destructive changes: deleting/renaming files, restructuring folders or Rojo mappings, data schema changes that affect saved players, git history rewrites.
- Publishing to Roblox, uploading assets, changing game settings.
- Installing tools, packages or dependencies (Wally, Aftman tools, etc.).
- Pushing to any remote.

## Documentation (keep current — future sessions depend on it)
`docs/` is an **Obsidian vault** the owner reads and edits. The hub is `docs/Grow a Habitat!.md`. Re-read a note before editing it and never overwrite the owner's edits. Link notes with Obsidian `[[wikilinks]]` (D-005), keep standard Markdown, mark unbuilt ideas **(proposed)/(planned)**, and update the hub's milestone, how-to-play and next action whenever they change. `.obsidian/` is git-ignored. Do not modify the LihFolk vault (read-only reference).

| File | Update when |
|---|---|
| `docs/Grow a Habitat!.md` (hub) | Milestone, how to play the latest build, or next action changes |
| `docs/GameDesign.md` | Design changes (species, economy, rules) |
| `docs/First Playable.md` | First-five-minute flow, M1–M2 scope, test checklist results |
| `docs/Art Direction.md` | Palette, model briefs, references, shot compositions |
| `docs/Architecture.md` (Roblox Implementation) | Any new service, module, remote, data field, save version or Rojo mapping |
| `docs/Roadmap.md` | Milestones/requirements planned, reordered or finished |
| `docs/Progress.md` (Build Log) | End of every session: changes, files touched, tests actually run, manual tests pending, next milestone |
| `docs/AssetList.md` | An asset is chosen, imported, uploaded or needed (record exact catalogue row, path, permitted use) |
| `docs/Decisions.md` | Any non-obvious technical or design decision (ADR style, with reasoning) |
| `docs/Bugs.md` | A bug is found, fixed or deferred |

## Git checkpoints
- Commit after each coherent, working step with a clear message (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`).
- Never commit place files (`*.rbxl*`), lock files, `sourcemap.json` or secrets.
- Work on `master` locally for now; no remote is configured. Never push without approval.
