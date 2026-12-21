# Attract an Animal

A Roblox animal-catching and collection game built with **Luau**, **Roblox Studio**, and **Rojo**.

Explore a lane of themed biomes, attract wildlife with bait, time your catch, and bring animals back to your habitat. Build up your collection, improve your equipment and training range, and progress toward new areas.

> **Development status:** This repository is a work in progress. The project notes describe several milestones as implemented in code, while also recording Roblox Studio checks and publishing setup that still need owner verification. Feature descriptions below summarize the documented project direction; they are not a promise that every feature is live or fully signed off.

## Project at a glance

The supplied project snapshot contains:

- **159 Luau source files** across `src/shared`, `src/server`, and `src/client`.
- **38 automated spec modules**, plus the shared test runner.
- **23 project documentation files** in `docs/`.
- **15 biome bands** and a **180-entry species catalogue**. The catalogue defines identities; it does not mean every species has a completed model, behaviour, or released biome.
- An asset snapshot with **8 `.blend` source files**, **31 `.fbx` files**, and **49 `.png` images**.

These are counts from the project archive, not public adoption or usage statistics.

## Gameplay systems

The documented game loop and codebase cover:

- Wildlife encounters across themed biome bands.
- Bait, casting, timing-meter, catch, hatch, size, and mutation systems.
- Rods, plants, shops, training, and range-based progression.
- Animal collection, habitat placement, passive income, and capacity upgrades.
- Index discovery, area rewards, selling, favourites, visits, and player settings.
- Player data persistence and recovery, server-side validation, and economy rules.

Some systems and milestones are recorded as built in code but still have Studio playtesting, asset upload, or publishing checks pending. See [`docs/DEVELOPMENT_AND_TESTING.md`](docs/DEVELOPMENT_AND_TESTING.md) and the project notes in `docs/` for context.

## Technology

- Roblox Studio and Luau
- [Rojo](https://rojo.space/) 7.7.1 for syncing/building the Roblox place
- [Aftman](https://github.com/LPGhatguy/aftman) for the project toolchain
- [Lune](https://lune-org.github.io/) 0.11.2 for running pure-Luau tests outside Roblox Studio

## Getting started

1. Install [Aftman](https://github.com/LPGhatguy/aftman) if it is not already installed.
2. From the repository root, install the pinned project tools:

   ```bash
   aftman install
   ```

3. Build a Roblox place file:

   ```bash
   rojo build -o "Attract an Animal.rbxlx"
   ```

4. Or start the Rojo development server:

   ```bash
   rojo serve
   ```

   Open the place in Roblox Studio, open the Rojo plugin, and connect it to the running server.

For automated pure-Luau tests, run:

```bash
lune run tools/run-tests
```

The same specs are also wired to the in-Studio test runner; see `src/server/Dev/TestRunner.luau` and `tests/`.

## Repository layout

```text
src/
  shared/   Shared configuration, rules, catalogues, and pure gameplay modules
  server/   Server-side gameplay, persistence, economy, and validation
  client/   Player-facing controllers, presentation, and interface code

tests/      Automated Luau spec modules and shared runner
tools/      Local development and test commands
assets/     Source and exported game assets

docs/       Game design, architecture, progress, roadmap, and asset registry
```

## Architecture and development notes

The project is organized into shared, server, and client code. Its documented engineering principles include keeping important gameplay and economy decisions on the server, validating client requests, using data-driven configuration, and extracting testable rules into pure Luau modules where practical.

Start with:

- [`docs/PROJECT_OVERVIEW.md`](docs/PROJECT_OVERVIEW.md) for the game and system overview.
- [`docs/DEVELOPMENT_AND_TESTING.md`](docs/DEVELOPMENT_AND_TESTING.md) for setup, test commands, and verification caveats.
- [`docs/Architecture.md`](docs/Architecture.md) for the implementation notes in the project snapshot.
- [`docs/Progress.md`](docs/Progress.md) and [`docs/Roadmap.md`](docs/Roadmap.md) for dated development records and planned work.
- [`docs/Asset Registry.md`](docs/Asset%20Registry.md) for the detailed asset inventory.
- [`ASSET-LICENSES.md`](ASSET-LICENSES.md) for the current redistribution review and outstanding permission checks.

## Assets and licensing

The repository includes an `LICENSE` file at its root. Do **not** assume that this file grants redistribution rights for every model, texture, sound, icon, plugin-derived file, or other third-party asset in the project. Asset permissions can differ from code permissions. Review `docs/Asset Registry.md` and confirm the rights for each asset before redistributing it or using it in another project. Some sources documented there are explicitly marked as reference-only, private-use, or non-redistributable.

## Project status and contributions

This is an actively developed project snapshot, not a release announcement. Before relying on any system, follow the current build instructions and verify it in Roblox Studio. External contributors should open an issue to discuss a proposed change before making substantial modifications; no contribution or review process is implied to be staffed or guaranteed.
