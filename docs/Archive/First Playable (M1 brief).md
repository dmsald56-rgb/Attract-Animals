> [!warning] **Archived 2026-12-02** — superseded by [[Master Prompt V6]] (D-017). Kept for history; do not build from it. Current notes: [[Attract an Animal]].

# First Playable — Attract an Animal

> The first five minutes and the M1/M2 build that delivers them. Hub: [[Attract an Animal]] · Design: [[GameDesign]] · Tech: [[Architecture]] · Plan: [[Roadmap]]

## Status
- **Active milestone:** M1 — Rabbit. M1.1–M1.3 owner-tested; M1.4 (clue card, Show me, stamps, inspect) built 2026-12-01 — M1 sign-off playtest pending (checklist below).
- **Blockers:** see [[Roadmap#Requirements and blockers]].

## First five minutes (tuning targets from a fresh join)
Waiting for input never expires a step.

| Moment | Player does | On screen | Tutorial step id |
|---|---|---|---|
| 0–15 s | Follows “Plant a berry bush”, places the free starter bush | Ghost footprint; soil lifts; bush opens in 3 growth poses | `plant_bush` |
| 15–40 s | Notices berries ripen | Grass at the woodland edge shakes; ears peek; rabbit hops to **the bush the player placed**; guide: Unknown → Seen | `watch_berries` |
| 40–90 s | Reads “It keeps looking for cover”, places free grass tuft beside the bush | Rabbit eats a berry, settles in the grass, guide stamp; **+20 coins** | `place_grass` |
| 90–150 s | Follows the rabbit as it paws the earth | Ground becomes a shallow hollow with a dark soil rim; inspecting gives “This dip could hold water.” | `follow_rabbit` → `inspect_hollow` |
| 2–4 min | Buys a 15-coin water pail refill at the plot sign, pours it into the hollow | Water fills from the bottom; two eyes surface; Pebble Frog hops onto the bank | `buy_pail` → `pour_water` (M2) |
| 4–5 min | Plants the free starter reed beside the water | Frog settles, nudges a lily to the bank, clue about “something with four wings” | `plant_reed` → `done` (M2) |

### Tutorial rules
- One short instruction at a time (≤ 8 words where possible). Let players act early: if the grass or reed is already valid, acknowledge and continue.
- Pinned clue has **Show me**, which briefly marks a suitable object or grid cell.
- Returning players can dismiss or resume the clue. Joining mid-tutorial restores the correct objective (server-owned step saved in the profile).

## M1 scope (smallest working build)
In: 4 code-generated graybox plots + trail + kiosk, plot assignment, starter grants (bush, grass), placement (touch + mouse, move/rotate/store, reasons), berry growth/ripening, guaranteed rabbit arrival bound to the placed bush, residency with adjacent grass (+20 once), hollow digging on a reachable eligible cell, inspect hollow, coins HUD, minimal clue card with Show me, Unknown/Seen/Resident journal states (data + stamp toast), memory-adapter save with clear label.
Out (M2+): pail purchase, pour, frog, reed, lily, full field-guide UI, DataStore-verified rejoin, sounds with real assets.

## M1 test checklist
✅ = owner Studio test passed · ◐ = partly verified (detail in [[Progress]]) · ☐ = not yet tested in Studio. Lune scenarios cover rows 3–8 and 13–14 logic.

| # | Test | Pass when | Verified |
|---|---|---|---|
| 1 | Fresh join | Spawn inside own gate facing the planting patch; “Plant a berry bush” shown; first placement works immediately | ◐ spawn + placement ✅ (M1.1–M1.2); clue card new in M1.4 |
| 2 | Touch placement | Tap cell → preview → Confirm places; Cancel clears; invalid shows a reason | ✅ M1.2 |
| 3 | Bush alone | Rabbit arrives at that exact bush and visits; does not settle | ✅ M1.3 (left and returned) |
| 4 | Distant grass | Grass not beside the bush → rabbit keeps visiting, no payout | ☐ |
| 5 | Grass beside bush | Rabbit settles exactly once; +20 coins once; stamp | ◐ settle + 20 once ✅ M1.3; stamp new in M1.4 |
| 6 | Move bush mid-visit | Rabbit re-evaluates; follows valid bush or waits with a clear clue | ☐ |
| 7 | Dig | Ear twitch, then a 2×2 hollow on a reachable free cell; never on the gate route | ✅ M1.3 (hollow at 5,5) |
| 8 | Crowded plot | Preferred dig cell occupied → alternative, or clue pointing to one cell to clear | ☐ |
| 9 | Two players (local server, 2 clients) | Different plots; B sees A's rabbit dig; B cannot place on A's plot or receive A's payout | ◐ different plots ✅ (M1.1); rabbit/payout ☐ |
| 10 | Spam | Rapid repeated place/confirm clicks never double-place or double-pay | ✅ M1.2 |
| 11 | Phone landscape (emulator) | One-thumb place/move/inspect; nothing under top bar, joystick or jump | ◐ placement ✅ M1.2; clue card + inspect ☐ |
| 12 | Muted | Arrival and dig noticeable without sound | ☐ (game has no sounds yet, so any Studio run is muted) |
| 13 | Clue flow (M1.4) | Clue reads Plant → Wait → Woodland → “It keeps looking for cover” → Follow the rabbit → Look at what the rabbit dug → “This dip could hold water”; Show me marks the right cells each time | ☐ |
| 14 | Clue persistence (M1.4) | Hide → small “Clue” button; tap → card back. Leave and rejoin (same server) → same objective restored | ☐ |
| 15 | Inspect (M1.4) | Tap/click the hollow → “This dip could hold water.” note; clue advances | ☐ |
