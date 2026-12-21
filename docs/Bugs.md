# Bugs — Attract an Animal

> Format: ID · date found · severity (critical/major/minor) · status (open/fixed/deferred) · steps to reproduce · cause · fix (commit). Hub: [[Attract an Animal]] · Build log: [[Progress]]

## Open
### B-001 · 2026-12-01 · critical · awaiting visual confirmation
**No HUD on screen** (no coins, badge or Home button) in the first M1.1 Studio playtest.
- Steps: `rojo serve` → Connect → Play.
- Cause: unknown. Static review of `Hud.luau` found no error.
- Playtest #2 log: `[Client] Main started` → `[Client] Hud ready` (HUD built and parented without errors). Owner to confirm it is visible.

## Fixed
### B-002 · 2026-12-01 · major · fixed (confirmed in playtest #2 log)
**Player not moved to their plot gate**; spawned on the place's template `SpawnLocation` by the kiosk.
- Cause: the place file's template SpawnLocation was picked at random, and the server move was not verified.
- Fix: WorldBuilder disables template SpawnLocations for the session; PlotService moves the character, waits 0.5 s, checks it arrived (≤ 12 studs) and retries up to 3 times. Log: `Maki_ZeninMR -> Plot 1`, `... is at their gate (attempt 1)`.

### B-003 · 2026-12-01 · minor · fixed (kiosk part pending confirmation)
**Ground "texture messing up" / flicker when moving the camera.**
- Causes: (1) the Studio Baseplate template's grid Texture shimmers (moiré); (2) coplanar faces z-fight: trail segments/joints, gate path vs trail, and the ranger kiosk (back posts shared faces with the back wall; all posts' outer faces lined up with the base edges).
- Fix: grid Texture hidden at runtime; trail tops 0.40/0.46, joints 0.34, gate path 0.28; kiosk base 11.4 × 8.4 (posts stand proud), back wall 10.8 × 0.4 fitted between the back posts.
- **Rule for all future geometry:** overlapping or touching parts must never share a visible face plane; offset by ≥ 0.05 studs or nest one inside the other.

## Not a project bug
### N-001 · 2026-12-01 · warning
`ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type (x2)`.
- The project contains **no asset ids** (searched `src/`). Most likely from the avatar or place defaults. If it still appears after B-001 is solved and something visible is missing, investigate further.

## Deferred
_None._

### B-004 · 2026-12-01 · minor · deferred (cosmetic)
**The rabbit hops through the back fence rails** when entering or leaving (rails at 1 and 2 studs; the rabbit is ~2.4 studs tall). Graybox only; fix with a low gap in the back fence or a rail-free entry gap when LihFolk fences are dressed in (M3).

## Owner clean-up suggestion (optional)
Delete the template `SpawnLocation` and the Baseplate's grid `Texture` in Studio (Explorer → Workspace), then save the place. The code no longer depends on them either way.

## B-005 · 2026-12-02 · major · fixed (Studio check pending)
- **Report (owner):** “I don't have a carrot.”
- **Cause:** the free carrot was granted on the server, but nothing on screen showed it: the only way to plant was a ProximityPrompt on a crop bed, which appears only within 14 studs of the beds.
- **Fix:** a 🥕 **Plant** card (with red “!” and count) in the bottom tray whenever a plant is waiting; tapping it plants on the first free bed from anywhere (`PlantCrop(0)`, server picks the bed; own plot only, so no distance check). First prompt now reads “Tap 🥕 Plant to plant your free carrot”. Bed prompts still work.
- **If it still fails:** Output should show `[CropService] Granted <you> the free carrot`; if it doesn't, send the Output log.

## B-006 · 2026-12-02 · major · fixed (Studio check pending)
- **Report (owner):** the new voxel pets have no outline on hover and can't be caught.
- **Cause:** `ModelBuild` creates every voxel part with `CanQuery = false`; `CastController.wildIdAt` raycasts with an Include filter, so it never hit voxel animals (graybox ones were fine).
- **Fix:** `WildView` welds an invisible `Hitbox` part (`CanQuery = true`, ~15 % larger than the model) to each voxel model's root.

## B-007 · 2026-12-02 · minor · fixed (Studio check pending)
- **Report (owner):** surfaces flicker when orbiting the camera.
- **Cause:** large surfaces 0.05 stud apart: the hub ground slab under the plaza tiles, the hub front walls sharing a face with the lane-side ground, decor 0.05 off wall faces.
- **Fix:** one hub checker at `PLAZA_TOP` (nothing under it within 3 studs), hub front walls removed, decor moved clear of faces. Watch item: voxel pets' eye/blush layers are ~0.05 stud proud and may shimmer at long range.

## B-008 · 2026-12-02 · minor · fixed (Studio check pending)
**Symptom (owner screenshot):** right after a catch the "Carrying your Duck!" bar and the "Place your animal at home (Bag)" clue showed over the dice roll, spoiling the result.
**Cause:** the server marks the player as carrying as soon as the catch is committed (correctly, the animal is already safe), and both UIs reacted at once.
**Fix:** CastController sets a client-only LocalPlayer attribute `Hatching` for the hatch and the trip home; `UI/CarryBar` and `Tutorial/ClueController` stay hidden while it is set.

## B-009 · 2026-12-02 · major · fixed (Studio check pending)
**Report (owner):** the carrot/rod could go over areas that aren't unlocked. **Fix:** the lure is clamped to the target animal's own band (client) and the server ignores lure positions outside that band.

## B-010 · 2026-12-02 · major · fixed (Studio check pending)
**Report (owner):** sometimes the animal didn't notice the carrot above it. **Cause:** during aiming the target kept walking on the server, so a held lure slipped out of the 5-stud region (and network lag made edges miss). **Fix:** the target is reserved and stands still from the start of the cast (and after "lost"); feed radius 5 → 6; client aim assist pulls the lure over the head when close.

## B-011 · 2026-12-02 · major · fixed (Studio check pending)
**Report (owner):** during a cast you could click another animal and lure that one instead. **Fix:** client toasts "Cancel this cast first"; server refuses a different target while a cast is active.

## B-012 · 2026-12-02 · major · fixed (Studio check pending)
**Report (owner):** the game kept going into "navigation mode". **Cause:** menus and the carry bar set `GuiService.SelectedObject` for controller focus even with a mouse/keyboard/touch, which turns on Roblox UI navigation (selection box; WASD moves the selection). **Fix:** `Windows.select` gives focus only when the last input was a gamepad.

## B-013 · 2026-12-02 · critical · fixed in code (needs owner setup)
**Report (owner):** progress is lost after leaving. **Cause:** only the in-memory test adapter existed (by plan until C1). **Fix:** `DataStoreAdapter` (C1, D-051), chosen automatically when the DataStore is reachable. Owner must publish the place and enable Studio API access; otherwise the HUD shows "NOT SAVING - test data" and the Output warns.
