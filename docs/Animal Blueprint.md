# Animal Blueprint — recipe for every new pet

> Owner instruction 2026-12-02 (D-040): every animal that has not been designed yet is built from this blueprint and judged against the owner's reference images. Hub: [[Attract an Animal]] · Style: [[Art Direction]] · Assets: [[Asset Registry]] · Brief: [[Attract_an_Animal_Master_Prompt_V7]]

## How to use it
1. Write the animal idea in one sentence (from the species table in the brief: biome, bait tier, V6 model brief).
2. Fill in every field of the blueprint below and show it to the owner briefly.
3. Vault first (D-018): search the LihFolk vault and the Stud Voxel Pack for an existing model, example or animation; reuse or adapt, otherwise copy the closest stud-voxel example.
4. Build with the `lihfolk-stud-voxel` pack. **Live (preferred, D-044):** with Blender open and the MCP add-on connected, run `tools/live_stud.py` through Blender MCP: `run(creature, "blockout")` (silhouette only) → `run(creature, "build")` (full detail, rig, clips, grey studio, viewport framed) → fidelity passes (edit the `.py`, rebuild, `look`) → `run(creature, "export", out)` + `showcase(Name, out/showcase)`; each pet gets its own scene `AAA_<Name>`, nothing else in the open file is touched. Headless `blender-launcher.exe` + `studlib.py` remains the fallback.
5. Render the showcase and the front, side and rear previews, inspect them, and do fidelity passes until it meets the reference standard.
6. Export (`.blend`, `.glb`, `<Name>Data.luau`, `<Name>Clips.luau` with Idle + Walk + species clips), register it in `src/shared/Voxel/Registry.luau`, and record it in [[Asset Registry]].
7. One model per task; the owner sees the preview sheet first.

## Reference images (owner, 2026-12-02)
The owner shared screenshots of stud-voxel pets as the **style benchmark**: a starry blue serpent dragon with glowing square specks and gold fin bands, a purple winged lion with a stepped blocky mane and glowing eyes, a pastel cloud dragon with crystal spines, a blue crystal-fin dragon shown front/¾/side/rear, and two "babies + adults" sheets (frog, goose, guinea pig, hamster, hedgehog, hen, highland calf, holland lop, rex, moth, sabertooth, sea otter, songbird, squirrel, sugar glider and fantasy dragons).

What to take from them (the look, never the designs):
- **Chunky, readable silhouettes**: big boxy head (about a third of the body), wide rectangular snout or beak block, short square legs with lighter toe/hoof blocks.
- **Face**: square dark eyes with a white highlight pixel, pink square blush, small square nostrils or a pixel mouth line.
- **Clean colour zones**: one main hue in 3 tones + a light belly/muzzle + dark details + one accent colour; no gradients.
- **Visible stud grid** on every broad surface; layered "brick" stepping on backs, manes, tails and wings.
- **Rarity shows as detail, not smoothness**: commons are simple and cute; rare and above add crests, spines, fins, wing ribs, horns and glowing square specks (emissive pixels on the body, a glowing tail tip or gem). Glow stays limited to small emissive details.
- **Size variants keep the silhouette**: babies are the same model scaled down with a bigger head ratio; our sizes (Normal → COLOSSAL!!!, D-048) only scale.
- Showcase renders: ¾ front view from slightly above, soft contact shadow, black outline.

Reference policy still applies: Snipe For Animals and any other game's pets are a benchmark only. We never copy a specific creature, its colours-and-pattern combination, its name or its sheet layout. Every pet is our own design for our species list.

## Blueprint (owner template, fill every bracket)

```
MY ANIMAL IDEA (1 SENTENCE): [idea]

Build creature: [creature_id] — "[Animal Display Name]"
Ratio (W, H, D): [e.g. 0.85, 0.80, 1.0]
Pose & Attitude: [stance, head angle, tail position, weight; expressive, cute, grounded]
Concept: [two sentences: species, rarity, distinctive features, any glowing or animated elements]

PALETTE (exact hex by role)
- Primary body (dark, mid, highlight): [#HEX1] [#HEX2] [#HEX3]
- Belly / under-jaw / contrast: [#HEX4]
- Dark details (eyes, mouth, markings): [#HEX5]
- Claws / horns / hooves / beak: [#HEX6]
- Emissive glow (if any): [#HEX7]   Emissive highlight (if any): [#HEX8]

HERO FEATURES (5–6 max, exact counts and relative sizes)
1. Head & expression   2. Torso & belly   3. Legs & feet
4. Signature back / tail feature   5. Species-specific details   6. Optional rarity details
```

### Geometry rules (mandatory)
Voxel geometry only (cubes, rectangular prisms, layered voxels) for head, torso, snout, limbs, ears, wings and tail · no smooth spheres, capsules, rounded cylinders, sculpting or heavy bevels · chunky proportions (big head, compact body, short chunky limbs) · stepped silhouettes for curves · separate blocky limb segments that animate · pixel features (eyes, mouth, nose, markings, claws, horns, scales, feathers) as square/rectangular geometry · layered small blocks for detail · sharp edges · one consistent voxel unit · studs where they read, not everywhere · merge compatible geometry, keep animated parts separate. A deliberately handcrafted voxel pet, never a loose pile of cubes.

### Palette rules
Bright, saturated, clearly separated colour zones; no muddy gradients, realistic fur or noisy surfaces; nearest-neighbour (Pixelated) texture filtering.

### Rarity and visual complexity
| Rarity | Detail |
|---|---|
| Common | Simple, cute, recognisable |
| Uncommon | Extra pixel markings and small geometric details |
| Rare | More distinctive silhouette, layered voxel construction |
| Epic | Detailed geometry, stronger contrast, unique features |
| Legendary | Impressive silhouette, advanced voxel detail, subtle effects |
| Mythical and above | Blocky wings, crystal structures, layered armour, glowing pixel markings |
Higher rarity never means smoother or more realistic. No fantasy features on ordinary animals.

### Mutation compatibility
Base model must support the mutations Silver, Gold, Ruby and Rainbow (D-048) and the size variants: keep the silhouette, apply material changes, voxel crystals, pixel particles and controlled glow as modular layers so variants reuse the same geometry and animations.

### Quality rules
Obsidian/vault first · silhouette first · species recognisable from the silhouette · clean geometry, no clutter or disconnected parts · consistent with approved animals (proportions, voxel density, materials) · pixel-sharp surfaces · readable at normal Roblox camera distance · animation-ready (separate head, limbs, wings, tail with correct pivots) · no placeholders · fidelity passes until it meets the standard.

### Render rules
Neutral medium-grey studio floor with a subtle grid · soft contact shadow · neutral dark-grey backdrop · soft overhead key + subtle rim light · bright readable colours, no heavy reflections · crisp voxel edges · ¾ front camera from slightly above eye level · animal fills ~70 % of the frame · extra front, side and rear previews · bloom only on emissive details · no depth-of-field blur.

### Roblox export
Editable `.blend` · Roblox-compatible `.glb` · consistent scale and naming · transforms applied · origin at the feet centre · materials organised, animated parts separate · no stray geometry · textures and materials checked · Idle and Walk clips (plus species clips) · preview renders saved · source and vault notes recorded in [[Asset Registry]].

## Built with this blueprint
| Animal | Blueprint | Sheet |
|---|---|---|
| Cow | [[#Cow (Meadow, common)]] | `assets/export/animals/cow/` |
| Pig | [[#Pig (Meadow, common)]] — first pet built live in Blender (MCP) | `assets/export/animals/pig/` |

## Cow (Meadow, common)
**Idea:** a chunky, friendly dairy cow with a big square pink muzzle, black patch clusters and a little gold cowbell.

- **Build creature:** `cow` — "Cow"
- **Ratio (W, H, D):** 0.80, 0.85, 1.30 (long body)
- **Pose & attitude:** all four short legs planted square, head held low and forward like it is about to graze, tail hanging with a tuft that swishes, weight shifting slowly side to side while it chews.
- **Concept:** a common Meadow cow, the gentle heavyweight of the first biome. It reads from the lane by its long pale box body, oversized pink muzzle and irregular black square patches; no glow (common).
- **Palette:** body `#F4F1EA` (main), `#FFFFFF` (highlight), `#D9D3C7` (side shade) · belly `#F1E2DD`, muzzle `#FFA9B9` / `#F08DA0` · dark patches and details `#23252E` · hooves `#4A3A30` · horns `#F3E3B3` · collar `#E8423A` · bell `#FFC93D` · no emissive.
- **Hero features:**
  1. *Head:* big box head (×1.35), wide pink muzzle block with 2 square nostrils, square eyes with 2 white shines, pink blush, 2 sideways ears (right one black), 2 small stepped cream horns, a black patch over the right side of the head.
  2. *Torso:* long stepped loaf (back highlight, side shade band), pale belly and a small pink udder with 2 teats.
  3. *Legs:* 4 short square legs with dark split hooves; one black sock patch on the front left leg.
  4. *Tail:* thin 3-segment hanging tail ending in a stepped black tuft.
  5. *Markings:* 5 irregular square patch clusters (2 left, 2 right, 1 over the back), deliberately asymmetric.
  6. *Accent:* red collar with a small gold cowbell under the chin.
- **Clips:** Idle (weight shift + chew), Walk, Graze (head down, chew), Moo (head up, mouth open, tail swish).

## Pig (Meadow, common)
**Idea:** a round pink pig with a big flat square snout, floppy ears that tip forward, a corkscrew tail and a mud splash on one back leg.

- **Build creature:** `pig` — "Pig"
- **Ratio (W, H, D):** 0.85, 0.75, 1.05 (short, barrel-round, low)
- **Pose & attitude:** four tiny legs planted, head slightly up and sniffing, tail curled up, weight forward on the front legs.
- **Concept:** a common Meadow pig (carrot bait), the cheerful first-catch staple. Reads from the lane by its pink barrel, oversized light snout and curly tail; no glow.
- **Palette (after fidelity passes):** body `#F797B0` (shade) / `#FFB8C8` (main) / `#FFC6D3` (highlight) · belly `#FFE6EC` · snout `#FFD0DC` with rim `#EF8AA6` · nostrils + smile `#B0405F` · eyes `#1D2030` · hooves `#6B3A44` · mud `#8A5A3C` · blush `#FF6F96`.
- **Hero features:** (1) big box head ×1.35 with a light flat square snout, 2 nostrils, square eyes with 2 shines, blush, small smile; (2) stepped barrel torso, lighter belly; (3) 4 very short legs, split hooves; (4) 4-block corkscrew tail; (5) 2 stepped ears flopping forward past the brow; (6) mud splash on the right flank and right hind leg (the hero-shot side).
- **Clips:** Idle (sniff + tail wiggle), Walk, Root (nose in the dirt), Happy (bounce + tail spin).
- **Fidelity passes (live):** 1 — palette lightened, snout made lighter than the face, ears enlarged into forward flaps, tail thicker, studio key light doubled (colours rendered too dark); 2 — back highlight toned down, mud moved to the hero side.

