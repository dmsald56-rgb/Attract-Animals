> [!warning] **Archived 2026-12-02** — superseded by [[Master Prompt V6]] (D-017). Kept for history; do not build from it. Current notes: [[Attract an Animal]].

# Game Design — Attract an Animal

> Source of truth for *what the game is*. Derived from the owner's [[Master Prompt]] (2026-12-01). Items marked **(proposed)** are Claude's routine decisions awaiting playtest or owner review; record changes in [[Decisions]].
> Hub: [[Attract an Animal]] · Art: [[Art Direction]] · First session: [[First Playable]] · Tech: [[Architecture]]

## 1. Pitch
Plant a berry bush and watch a pair of ears rise above the fence. Give the rabbit a home, and the patch it scratches up becomes the pond that brings a frog — every animal on your plot is there because of something you built.

**Fantasy:** the player tends a small plot beside a shared woodland; wild creatures *choose* to visit and stay. The pleasure is working out **why that animal came to my plot**. A child should be able to point at something they built and explain what happened because of it.

## 2. Signature mechanic — animal-made places
Each established resident physically changes one small part of the habitat, and that change unlocks the next species:

```
Berry bush ─► Bramble Rabbit ─(digs)─► Hollow ─(player fills)─► Pond ─► Pebble Frog ─(floats)─► Lily ─► Ribbonwing Dragonfly
   + grass tuft beside bush = rabbit settles        + reed beside pond = frog settles          + flowering plant beside pond
```

- The evidence stays in the world (hollow, pond, lily). A notification may explain a discovery only **after** the player has seen it.
- This chain must be playable before adding biomes, pets, currencies or menus.

## 3. Three ways to play the same space
| Player type | What they do | What we must support |
|---|---|---|
| Builder | Arranges a beautiful pond and plot | Free repositioning, rotation, readable footprints |
| Collector | Follows clues to the next species | Field guide, pinned clue with “Show me” |
| Friend | Watches from the fence | Visible animals and changes on other plots, inspect seen species |

Solo players can earn every core discovery. Residents keep their homes between sessions. A missed visit gives another opportunity (animals return).

## 4. Core loop
1. **Read a clue** (sentence + icon + world cue).
2. **Change the habitat** (plant, place, move, fill).
3. **Watch an animal respond** (arrive → visit → settle).
4. **See the animal change the world** (dig, float lily…).
5. **Earn coins + a journal stamp**, which unlock the next clue and purchase.

Session targets: first meaningful action within 15 s of control, first animal within 40 s, two residents within 5 minutes (see [[First Playable]]).

## 5. Species
Data-driven; distances in grid cells. “Beside” = orthogonally adjacent footprints. Reachable = connected to the woodland entry strip through free cells.

| Species | Scope | Arrival condition | Residence condition | Habitat interaction (tell first) | Clue it unlocks |
|---|---|---|---|---|---|
| **Bramble Rabbit** | M1 | One ripe, reachable berry bush | Eats at that bush, then reaches a grass tuft beside it | Digs one 2×2 **hollow** on an eligible free reachable cell. *Tell:* twitches its folded ear toward the spot. | “This dip could hold water.” |
| **Pebble Frog** | M2 | One water-filled rabbit hollow (= pond) | A reed beside that pond + a reachable bank cell | Floats one **lily** onto the pond. *Tell:* throat pulses first. | “Something with four wings likes still leaves.” |
| Ribbonwing Dragonfly | M4 | Frog-made lily + flowering plant beside the pond | Lands on the lily and visits the bloom | Carries pollen between blooms → new flower marking. Fast travel, long perches. | (future) |
| Thimble Wren | Later | Mature shrub + loose twig pile | Forked branch beside shrubs | Weaves a nest; shed fibres become a clue | — |
| Lantern Moth | Later | Pale night flowers in bloom | Shaded bark beside a pale bloom | Slow arc shows the active bed; accessible dusk window | — |
| Brook Otter | Later | Two connected pond sections + frog resident | Flat landing stone at a clear shoreline | Slides a stone to create a basking spot | — |

### Rules
- The first two arrivals are **guaranteed** when eligible — never a lucky roll to teach a rule. Later rare species may need unusual layouts; rarity must be explainable.
- If several bushes qualify, the visit binds to one reachable bush-and-grass pair.
- Residents have downtime: drink, hide, nap, graze, sun, visit another resident. A plot should be pleasant with the HUD off.
- **Editing is always allowed.** Moving a plant mid-visit triggers re-evaluation. A resident keeps its journal record and residency when the player redecorates; it waits in a safe spot while its activity is unavailable.
- **Recovery:** a free way to restore a dug hollow/pond after a layout change. If no dig cell exists, point to one cell the player can clear.
- **Idempotency:** no duplicate hollows, lilies or discovery payouts. A stage may replay its animation after a disconnect.

## 6. Building
- Plot: 48×48 studs = **12×12 cells of 4 studs**. Gate opening 2 cells wide at the front; a strip behind the plot is reserved for animal entrances.
- Actions: plant/place, move, rotate (where meaningful), return to inventory.
- **Touch:** tap a cell → preview → Confirm / Cancel. **Mouse:** preview follows cursor, click to place.
- Show the footprint and a short reason when invalid (“Blocks the path to your pond”).
- Repositioning granted essential items is free. A walkable route from the gate to essential features must remain (reachability check).

**Footprints (proposed, playtest defaults):** berry bush 2×2 · grass tuft 1×1 · reed 1×1 · hollow/pond 2×2 · lily lives on a pond (no cell).

## 7. Economy and progression
One currency: **coins**. New profile starts at **0**. All prices are playtest defaults.

| Step | Change | Balance |
|---|---|---|
| Fresh profile | Starter bush, grass tuft, reed granted once (recoverable) | 0 |
| Rabbit first residency | +20 | 20 |
| Water pail refill (first pond fill) | −15 | 5 |
| Frog first residency **(proposed +20)** | +20 | 25 |
| Flowering plant for dragonfly **(proposed 20, M4)** | −20 | 5 |

**Affordability rule (chosen, D-006):** *Defer* — until the first pond is filled, the plot sign sells only the water pail refill, so the 20-coin rabbit reward always covers the 15-coin fill. A server guard grants a one-time pail voucher if a profile ever reaches the pour step with < 15 coins (data repair only, not a second rule).

Later faucets: first discoveries, ranger requests, observing a resident perform a behaviour. Sinks: habitat materials, decorations, plot expansions. All grants/spends go through one ledger.

## 8. Collection — field guide
- Species states: **Unknown → Seen → Resident**.
- Each entry: best clue for that species, its habitat contribution, a sketch after discovery, ink stamp on residency.
- Clue escalation: observation first, more explicit hint if the player is stuck.
- Later: plot-entrance ring showing three favourite species; variants from readable environmental conditions (post-M3).

## 9. Social
- Players can walk into a friend's plot, watch a discovery, and inspect species they have seen there. A visitor can learn the clue; only the owner earns the discovery, payout and habitat change.
- Building, currency and adoption are owner-only.
- Later: greeting emote or guestbook stamp.

## 10. Platforms and accessibility
PC, phone, tablet. One-thumb play in phone landscape; UI clear of the top bar, joystick and jump button. Sound always paired with movement (playable muted). Respect `GuiService.ReducedMotionEnabled`; never take camera control from the player. Shape + text as well as colour.

## 11. Monetization
None in M1–M4. Any later purchases must follow 2026 Roblox rules (`roblox-monetization-compliance`). Never sell interference with other players (lesson from the Grow a Garden case study).

## 12. Out of scope for the initial build
Trading, breeding, rebirths, paid boosts, seasonal events, large catalogues, extra currencies, pets, extra biomes.

## 13. Lessons applied from the Grow a Garden case study (LihFolk vault)
| Copy | How we apply it |
|---|---|
| Whole loop in the first two minutes, first reward < 60 s | Rabbit arrives ~40 s; first coins ~90 s |
| Offline progress as the return hook | Residents persist; berries/ripeness computed from saved server timestamps (capped) **(proposed, post-M2)** |
| Visible status | Animals and animal-made features visible from the shared trail |
| **Do not copy** | **Our answer** |
| Paid interference between players | Owner-only edits and rewards; no stealing |
| Weekly content as the only depth | Depth comes from ecology chains and garden design, not timed restocks |

## 14. Open questions
- Frog first-residency reward and dragonfly flower price (proposed above).
- Whether berries keep ripening while offline (post-M2).
- Name/visual of the ranger kiosk character (M3).
