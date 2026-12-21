# Asset and Licensing Review

**Repository:** [dmsald56-rgb/Attract-Animals](https://github.com/dmsald56-rgb/Attract-Animals)  
**Review date:** 2026-12-20  
**Review basis:** The repository's `docs/Asset Registry.md` and the files currently present in the repository.

> **Important:** This is a practical inventory of licensing information recorded by the project. It is not legal advice, a legal opinion, or proof that any particular use is permitted. The source licences and permissions for third-party material have not all been independently confirmed against the original providers. When permission is unclear, treat the material as **not cleared for public redistribution** until the rights holder confirms otherwise.

## Current repository-wide status

The root `LICENSE` file has been removed. This avoids presenting the old Apache 2.0 text as though it automatically covers every file in this mixed repository.

**There is currently no repository-wide open-source licence for the project's own code.** Public visibility does not itself grant permission to copy, modify, or redistribute copyrighted code or assets. Do not describe this repository as Apache-2.0-licensed or as fully open source unless a suitable code licence is later added with a clearly defined scope and the owner has the rights to grant it.

Third-party assets remain subject to their own terms. Removing the root licence does not change those terms or grant permission to redistribute them.

## Asset classification

| Material / location | What the project records | Current status for public source redistribution |
|---|---|---|
| Project Luau code: `src/`, `tests/`, `tools/` | Developed as part of Attract an Animal. The project uses third-party tools and references; ownership and copied-code checks have not been independently completed for every file. | **Owner review required.** No reuse licence is currently granted by this repository. Before adding a code licence, confirm the code is yours to license and identify any copied or third-party code. |
| Project documentation: `docs/` | Includes project-authored design, architecture, progress, and asset records, along with references to outside tools and materials. | **Owner review required.** Do not assume every embedded excerpt, image, or referenced material is first-party. |
| Animal model sources and exports: `assets/export/animals/**` | The asset registry identifies a mix of original builds and models adapted from examples/workflows associated with the LihFolk / VOX resources. It records several items as awaiting Studio verification. | **Not cleared.** Keep these source models, exports, and preview images out of a broadly redistributable asset pack until the original resource terms expressly allow redistribution of both the source material and resulting/modified outputs. |
| Item model source: `assets/source/items/Attract_an_Animal_Models.blend` | The asset registry records the plants and rods as models built for this project, while also documenting that some construction methods were informed by VOX examples. | **Provisional first-party claim; confirm before licensing.** Check that the file contains no copied restricted geometry, templates, or embedded third-party content. |
| Item exports: `assets/export/items/plants/**`, `assets/export/items/rods/**`, `assets/export/items/icons/**` | The asset registry records 15 plant models, 16 rod models, and corresponding icons as created for this project. | **Provisional first-party claim; confirm before licensing.** Do not assume the exported files are independently redistributable until their source materials and embedded content have been checked. |
| LihFolk VOX skill and examples | The asset registry records game-use permission but says the supplied skill/examples are not for redistribution; some project animal work is based on or adapted from examples. | **Permission clarification required.** Do not redistribute the skill, example files, copied example models, or outputs whose redistribution rights are not expressly covered. Ask the rights holder in writing whether project-created derivatives may be redistributed as source and as exported assets. |
| LihFolk Vault rigs, notes, and skills | The asset registry records permission for use in the owner's game, but no redistribution or resale. Some items are described as reference-only. | **Do not redistribute.** Keep copied source files and restricted materials out of the public repository. Reference-only materials should be used as references, not shipped. |
| LihFolk Asset Pack (PACK) | The asset registry records use/modification in the owner's games and private Roblox uploads, but no redistribution; it also says the Dataset folder must never be used. | **Do not redistribute.** Do not include pack files or exports derived from them in public source archives unless the rights holder separately grants that permission. |
| UIverse kit: `src/shared/UI/UIverseKit.rbxm` | The asset registry records the kit as free to use in games, including paid games, with attribution (“UI by UIverse, icons by @gvesster”) and says not to resell the pack or extract its icons to make/sell an icon pack. | **Game-use terms recorded; source redistribution not confirmed.** Keep the original kit file and embedded third-party images out of a public redistributable asset bundle until the creator's terms or written permission explicitly cover redistribution of the source file. If the kit is used in the Roblox experience, retain the required attribution and follow the creator's full terms. |
| Roblox image / UI asset IDs (including `3014551673`) | The asset registry records one stud texture as owner-approved for the game, while other kit image IDs are identified as third-party or unclear. | **Verify individually.** A public Roblox asset ID is not, by itself, a licence to download and redistribute the source image. Record creator, asset page, permitted use, attribution, and redistribution status for each ID. |
| Music and audio IDs in `src/shared/Config/Music.luau` | The asset registry lists Roblox library tracks, third-party uploads, and some tracks rejected for copyright reasons. It also records Kevin MacLeod tracks available under CC BY 4.0 when obtained from the official source with attribution. | **Use only under the relevant provider terms.** Do not put third-party audio files into this repository or redistribute them. Verify each Roblox audio asset's current permissions for use in the experience. A third-party upload of a CC BY track is not automatically proof that the upload itself is authorised. For CC BY tracks, obtain the work from the official source and include the required attribution. Keep rejected tracks excluded. |
| Roblox engine textures such as `rbxasset://textures/particles/*` | The asset registry records use of built-in Roblox engine textures. | **Roblox-platform use only.** Follow Roblox's current terms; do not extract or redistribute engine files as standalone assets. |

## Required follow-up before publishing a redistributable release

- [ ] Ask the LihFolk rights holder for written clarification on whether the specific project-created models and exports may be distributed publicly, including Blender source files, FBX/GLB exports, and preview sheets.
- [ ] Confirm whether the UIverse creator permits the original `.rbxm` kit and embedded images to be included in a public source repository. Game-use permission and source redistribution permission are different questions.
- [ ] Review every third-party Roblox image and audio ID. Keep a record of the creator, source page, applicable terms, attribution, and whether source redistribution is allowed.
- [ ] Check all files in `assets/` for embedded third-party material and remove or separately package anything that is not cleared for redistribution.
- [ ] Review source code for copied snippets, templates, and third-party modules before applying a code licence.
- [ ] Once ownership is confirmed, choose a licence for the first-party code and define its exact scope. Keep third-party assets and notices outside that code licence.
- [ ] Add a contributor guide explaining how contributors must document the origin and licence of any new code, model, texture, audio, or other asset.

## Rules for future contributions

1. Do not add an asset unless its creator, source, licence/permission, attribution requirements, and redistribution status are recorded.
2. Do not treat “free to use in a game,” “free download,” “public Roblox asset,” or “available in a plugin” as permission to redistribute source files.
3. Do not remove attribution, licence notices, or creator credits.
4. If the terms are missing, conflicting, or unclear, mark the asset **not cleared** and keep it out of public redistributable packages until permission is confirmed.
5. Keep original project code, first-party assets, and third-party assets distinguishable in the repository.

## Scope and limitations

This document summarises the project's own asset registry and file layout. It does not independently validate the legal terms of LihFolk, UIverse, Roblox creators, music providers, or any other rights holder. The repository owner should review the original licence documents and obtain permission where needed before distributing the project or representing it as fully open source.
