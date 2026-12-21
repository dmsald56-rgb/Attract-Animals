# Development and Testing

## Toolchain

The project pins its tools in `aftman.toml`:

- Rojo `7.7.1`
- Lune `0.11.2`

Install Aftman first, then run the following from the repository root:

```bash
aftman install
```

## Build and sync

Build a place file:

```bash
rojo build -o "Attract an Animal.rbxlx"
```

Start a live sync server:

```bash
rojo serve
```

Open the Roblox place in Studio and connect using the Rojo Studio plugin.

## Automated tests

Run the pure-Luau spec suite outside Roblox Studio:

```bash
lune run tools/run-tests
```

The command is defined in `tools/run-tests.luau`. It loads the shared test runner and the spec modules in `tests/`. The project also includes a server-side Studio test runner at `src/server/Dev/TestRunner.luau`.

## Recorded verification

The project's hub/progress notes in the supplied archive record **235 passing tests** and describe the Lune command above. This is a historical project-reported result, not an independently reproduced result in this documentation update. Re-run the test command against the current checkout and record the actual output before presenting it as current verification.

The project notes also distinguish code being implemented from Roblox Studio playtesting and publishing checks. In particular, some milestone checks were still listed as pending, and DataStore testing depends on the appropriate Roblox place/API access configuration. Do not describe a feature as fully Studio-verified or live unless that verification has actually been completed.

## Suggested change workflow

1. Read the relevant design and architecture notes before changing a system.
2. Make a focused change in the appropriate `src/shared/`, `src/server/`, or `src/client/` area.
3. Run the relevant automated specs with `lune run tools/run-tests`.
4. Build with `rojo build` and test the changed behavior in Roblox Studio.
5. Update `docs/Progress.md`, `docs/Architecture.md`, and `docs/Asset Registry.md` when the change affects their recorded information.

## Publishing and asset review

Before publishing or redistributing the full project, review every asset and dependency against its actual licence. The asset registry in `docs/Asset Registry.md` contains entries marked reference-only, private-use, or non-redistributable. A repository-level code licence should not be treated as overriding those restrictions. Also review development-only files for private machine paths, local tool configuration, credentials, and personal workspace details before making the source tree public.
