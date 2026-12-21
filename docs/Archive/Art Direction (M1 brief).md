> [!warning] **Archived 2026-12-02** — superseded by [[Master Prompt V6]] (D-017). Kept for history; do not build from it. Current notes: [[Attract an Animal]].

# Art Direction — Attract an Animal

> Art brief from the [[Master Prompt]]. All species designs, models, UI, map, animation, sound and branding are **original**. References inform decisions; nothing is copied.
> Hub: [[Attract an Animal]] · Assets and provenance: [[AssetList]]

## Reference observations → our decisions
| Reference (source) | Carry over | Our expression |
|---|---|---|
| Grow a Garden — [visual reference, slide 16](https://nem-initiative.org/wp-content/uploads/2025/11/public-version-nem-conference-2025-october-lili-eva-bartha-genera-labs_compressed.pdf#page=16); LihFolk vault *Case Study - Grow a Garden* | Plot readable from the path; simple fences, bold crops | Low split-rail corners, open fronts, big plant silhouettes. New plot = clear grassy centre; advanced plot = layered banks + moving wildlife visible from the trail |
| [Snipe For Animals](https://www.roblox.com/games/134649509355224/Snipe-For-Animals) | Collected animals have a visible physical home | Curved viewing path beside plots; fox on a log, rabbit half in a hollow, frogs at the shoreline; each species has a behaviour readable across the path |
| [Throw Food For Animals breakdown](https://playsurge.gg/breakdowns/throw-food-for-animals) | Discovery reveal + index makes the next goal legible | Reveal in the world (reeds part, frog eyes break the surface) then a field-guide stamp; tapping it opens the entry and next clue |
| [Viva Piñata (Xbox)](https://www.xbox.com/en-us/games/store/viva-pinata/BSXSL6WBJ0V7) | Tend a place; wild creatures choose to visit | Distinct arrival/residency needs, a favourite spot and one world interaction per species; woodland animals with botanical markings and their own movement language |

## Palette
| Token | Hex | Use |
|---|---|---|
| Meadow green | `#79BA58` | Grass, large calm surfaces |
| Shaded leaf | `#39735A` | Foliage shadows, tree masses, banks |
| Soil | `#946343` | Earth edges, hollow rim, planting soil |
| Water | `#64C6C9` | Ponds |
| Canvas | `#FFF1D4` | Field guide paper, UI panels |
| Ink | `#253A34` | Text, outlines, stamps |
| Berry coral | `#ED776C` | **Only** ripe berries and the rabbit's ear tips |

Largest surfaces stay calm. Coral is reserved so players connect berry → rabbit. The frog has a dark back and pale chin to read against grass and water.

## Layout (prototype)
- Four 48×48-stud plots in two pairs along a gently bending public trail; small **ranger kiosk** at the bend as landmark.
- Player spawns just inside their own gate, facing a berry planting spot and the woodland edge. Clear view to at least one neighbour.
- Strip behind each plot reserved for animal entrances. 4-stud grid; 2-cell gate opening; space for animal approach paths.

## Shape and scale
- Terrain: broad, stepped grass banks with an exposed warm-earth edge (built from parts in graybox).
- Trees: clusters of 3–5 leaf masses.
- Berry ≈ the on-screen size of a rabbit paw; exaggerate if the phone test needs it.
- Plank grain and studs only on built objects. Animal faces, water and ground cover stay visually quiet. Flowers grouped in clumps with clear gaps.

## Animal model briefs (graybox first, from primitives)
| Species | Silhouette | Idle | Travel | Habitat interaction |
|---|---|---|---|---|
| Bramble Rabbit | Low pear-shaped body, **one folded leaf-shaped ear**, coral ear tips, white tail | Nose twitch, ear flick | Hops; tail bobs twice after landing; two soft thumps | Ear twitches toward the dig spot, then paws a hollow |
| Pebble Frog | Wide wedge-shaped head, dark back, pale chin | Throat pulse | Hops onto the bank; low plop on entering water | Eyes surface before the body; nudges a lily to the bank |

Check every model at thumbnail size beside the avatar before adding detail. Model-specific rigs may replace primitive joints later.

## Lighting and sound
- Warm daylight, soft shadows, faces visible under trees; water shows the shoreline.
- Sounds: bush rustle, two soft thumps (rabbit), low plop (frog). Always paired with a movement so muted play works.
- Arrival particles: a few leaves or ripples at the point of interest only. Respect reduced motion. Never take camera control.

## HUD
- Middle of the screen stays open. Coins top; one pinned field clue near the edge; contextual action near the subject; compact tool tray.
- Field guide: cream paper notebook, leaf-shaped tabs, silhouette sketches, ink stamps.
- A clue has three forms: short sentence, icon, world cue.
- Test against the Roblox top bar, thumbstick and jump button in phone landscape. Use shape and text, not colour alone.

## Visual acceptance shot
Player at the open gate; coral-eared rabbit at the near-left berry bush; a scoop of dark soil in the middle; a teal pond beyond; one neighbour's tree canopy behind the rail. Crop to phone width. **Can someone point to the rabbit, where it dug and the pond without reading a label?** If details merge, change scale, value or framing before adding decoration.
