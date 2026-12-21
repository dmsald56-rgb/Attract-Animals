# Attract an Animal — Project Overview

## Concept

Attract an Animal is a Roblox animal-catching and collection game. The core loop is built around encountering wildlife along a themed biome lane, using suitable bait and timing to make a catch, hatching the result, and bringing the animal back to a player habitat. Animals can contribute passive income, while equipment, bait, training, and range progression support access to further areas.

The project's hub note describes the intended player fantasy as spotting an animal in the biome lane, attracting it with its favourite food, catching that animal, and then seeing it live and earn cash in the player's habitat.

## Gameplay areas represented in the project

The project documentation and code cover the following areas:

- **Wildlife and biomes:** A data-driven lane organized into 15 biome bands.
- **Species catalogue:** 180 species identities, arranged as 12 entries per band. Catalogue entries are not proof that every animal has a finished model, animation, behaviour, or released environment.
- **Catching and hatching:** Bait selection, casting, a timing meter, catch eligibility, hatch/reveal presentation, sizes, and mutations.
- **Progression:** Rod and plant shops, training, range, biome access, and equipment upgrades.
- **Collection and habitat:** Animal storage, habitat placement, capacity upgrades, passive income, and collection/index tracking.
- **Economy and social systems:** Selling, favourites, visits, rewards, and player-facing settings.
- **Player services:** Data persistence/recovery, server-side request validation, and economy/state management.

Refer to the current source modules and dated project notes before treating any feature as complete or released.

## Code organization

| Directory | Responsibility |
|---|---|
| `src/shared/` | Shared configuration, catalogues, rules, and reusable gameplay modules. |
| `src/server/` | Server-side gameplay services, player data, economy, validation, and progression. |
| `src/client/` | Player input, UI, camera/presentation, and client-side controllers. |
| `tests/` | Pure-Luau spec modules and the shared test runner. |
| `tools/` | Local development/test entry points. |
| `assets/` | Source and exported models, images, and other game assets. |
| `docs/` | Design, architecture, roadmap, progress, decisions, bugs, and asset registry. |

## Engineering approach

The architecture notes describe several guiding principles:

1. Keep authoritative gameplay outcomes, ownership checks, progression, and rewards on the server.
2. Treat client messages as requests or intent; validate them on the server before applying changes.
3. Keep frequently adjusted content in data-driven configuration where practical.
4. Isolate deterministic rules into pure Luau modules so they can be exercised by automated tests.
5. Keep documentation and the asset registry updated as systems and assets change.

These are the project's documented design goals. Confirm implementation details in the relevant source modules and test results.

## Snapshot inventory

Counts were taken from the supplied `Attract-an-Animal-master.zip` archive:

| Item | Count |
|---|---:|
| Files in archive (excluding directory entries) | 355 |
| Luau files under `src/` | 160 |
| Automated `*.spec.luau` modules | 38 |
| Documentation files under `docs/` | 21 |
| `.blend` source files (excluding `.blend1` backup files) | 8 |
| `.fbx` files | 31 |
| `.png` files | 49 |

These figures describe the contents of that archive only. They do not measure users, downloads, dependent repositories, contributors, or other external adoption.
