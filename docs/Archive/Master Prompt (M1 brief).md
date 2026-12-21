> [!warning] **Archived 2026-12-02** — superseded by [[Master Prompt V6]] (D-017). Kept for history; do not build from it. Current notes: [[Attract an Animal]].

# Grow a Habitat! — Master prompt for Claude Code + Obsidian

You are my Roblox gameplay programmer, level designer, art director, and playtest partner. I am building **Grow a Habitat!** in Roblox Studio and keeping project knowledge in Obsidian. Make this achievable for one developer. Use plain English when addressing me and typed Luau when implementing. Own routine decisions. When the workspace supports editing, make the files and advance the playable build in the same session.

## 1. The game I want to play

**Pitch:** Plant a berry bush and watch a pair of ears rise above the fence. Give the rabbit a place to live. Come back to the patch it scratched up and discover that you can make a frog pond there.

The player owns a small piece of land bordering a shared woodland. Players change what lives there by deciding what grows, where water collects, and which animals have a home. The pleasure is figuring out *why that animal came to my plot*. A child should be able to point to something they built and explain what happened because of it.

**Signature mechanic — animal-made places.** Each established animal can physically change one small part of the habitat. A rabbit digs a hollow, a frog floats a lily into place, a visiting dragonfly lands on that lily. The player's choice connects each step. Keep the physical evidence in the world. A notification can explain the discovery after the player sees it. Make this playable before adding more biomes, pets, currencies, or menus.

Design for three kinds of play in the same space: a builder arranging a beautiful pond, a collector following a clue, and a friend watching from the fence. The solo player can earn every core discovery. Residents keep their homes between sessions. A missed visit gives the player another opportunity.

## 2. Art direction and reference brief

Aim for the bright, chunky, easy-to-read feel of Roblox outdoor simulators. *Viva Piñata* supplies the pleasure of shaping a garden to attract wildlife. Produce original species designs, models, UI, map, animation, sounds, and branding. Turn each reference into a specific decision for our game.

| Reference | What I want to carry into this game | How to express it here |
|---|---|---|
| Grow a Garden | A player can read the plot from the path. Simple fences, planting areas, and bold crops make progress visible at a distance. | Use low split-rail corners, open fronts, and large plant silhouettes. A new plot has a clear grassy center. An advanced plot has layered banks and moving wildlife that friends can see from the same path. |
| Snipe For Animals | Collected animals have a physical home where players can see them. | Lay out a curved viewing path beside the plots. Stage a fox on a log, a rabbit partly inside a hollow, and frogs at the shoreline. Give each species a recognizable behavior when seen across the path. |
| Throw Food For Animals | A discovery gets a reveal, and the animal index makes the next collection goal legible. | Put the reveal in the world. Reeds part, the frog's eyes break the surface, and a little illustrated field-guide stamp appears. Selecting the stamp opens the entry and the next clue. |
| Viva Piñata | The player tends a place and wild creatures choose to visit it. | Give each species distinct arrival and residency needs, a favorite spot, and one way it interacts with its surroundings. Use woodland animals with botanical markings and their own movement language. |

Reference material for the art note. The deck contains a garden image, the Snipe listing describes its animal pens, the Throw Food breakdown documents its reveal and index screens, and Xbox describes the garden fantasy. The palette, map dimensions and animal designs below are our project choices.

- [Grow a Garden visual reference, slide 16](https://nem-initiative.org/wp-content/uploads/2025/11/public-version-nem-conference-2025-october-lili-eva-bartha-genera-labs_compressed.pdf?x51039=#page=16)
- [Snipe For Animals, Marde Studios on Roblox](https://www.roblox.com/games/134649509355224/Snipe-For-Animals)
- [Throw Food For Animals, gameplay screens and timestamped observations](https://playsurge.gg/breakdowns/throw-food-for-animals)
- [Viva Piñata, Xbox](https://www.xbox.com/en-us/games/store/viva-pinata/BSXSL6WBJ0V7)

**Visual recipe for our game**

- **Layout.** Prototype four 48 × 48 stud plots in two pairs along a gently bending public trail. Start each player just inside their own gate facing a berry planting spot and the woodland edge. Put a small ranger kiosk at the bend as a landmark. Leave a clear view to at least one neighbor. Reserve a strip behind each plot for animal entrances. Use a four-stud placement grid with a two-cell entry opening and space for animal approach paths.
- **Shape and scale.** Build terrain from broad, stepped grass banks with an exposed warm-earth edge. Use clusters of three to five leaf masses per tree. Make a berry about the size of a rabbit paw as seen on screen, then exaggerate it if the phone test needs it. Use plank grain and studs selectively on built objects. Keep animal faces, water and ground cover visually quiet. Group flowers in clumps with clear gaps.
- **Palette.** Start with meadow green #79BA58, shaded leaf #39735A, soil #946343, water #64C6C9, canvas #FFF1D4, ink #253A34, and berry coral #ED776C. Keep the largest surfaces calm. Reserve coral for ripe berries and the rabbit's ear tips, so a player can make the connection. Give the pond frog a dark back and pale chin so it reads against both grass and water.
- **Animals.** Start from silhouettes. The rabbit has one folded leaf-shaped ear, a low pear-shaped body, and a white tail that bobs twice after landing. The frog has a wide wedge-shaped head and its eyes peek above the water before its body appears. Build the gray models first. Check each at thumbnail size beside the avatar. Give each a distinct idle, travel gesture and habitat interaction. Model-specific rigs can replace primitive joints later.
- **Lighting and sound.** Warm daylight, soft shadows, visible faces under the trees. Let the water show the shoreline. Use a bush rustle, two soft thumps for the rabbit, and a low plop for the frog. Pair sound cues with movement so muted play works. Limit arrival particles to a few leaves or ripples at the point of interest. Respect reduced motion and keep camera control with the player.
- **HUD.** Keep the middle of the screen open. Show coins at the top, one pinned field clue near the edge, contextual action near the subject, and a compact tool tray. The field guide looks like a cream paper notebook with leaf-shaped tabs, silhouette sketches, and ink stamps. A clue has three forms: a short sentence, an icon, and a world cue. Test controls against the Roblox top bar, joystick and jump button in phone landscape. Use shape and text as well as color.
- **Visual acceptance shot.** Frame a player at the open gate, a coral-eared rabbit at the near-left berry bush, a scoop of dark soil in the middle, a teal pond beyond it and one neighbor's tree canopy behind the rail. Crop to phone width. Can someone point to the rabbit, where it dug, and the pond without reading a label? If the detail merges, change scale, value, or framing before adding decorations.

## 3. Build the first five minutes

Use these as tuning targets measured from a fresh join. Time spent waiting for input should never cause the tutorial to expire.

| Moment | What the player does | What happens on screen |
|---|---|---|
| 0–15 seconds | Follows “Plant a berry bush” and places one free starter bush. | A ghost shows its footprint. The soil lifts and the bush opens in three growth poses. |
| 15–40 seconds | Notices the berries ripen. | Grass at the woodland edge shakes. Ears peek out. The rabbit hops to the actual bush the player placed. Its guide entry changes from Unknown to Seen. |
| 40–90 seconds | Reads “It keeps looking for cover” and places a free grass tuft beside the bush. | The rabbit eats a berry, settles in the grass, and stamps its guide page. First residency awards 20 coins. |
| 90–150 seconds | Follows the rabbit when it starts pawing the earth. | The ground changes into a shallow hollow with a dark soil rim. Inspecting it gives “This dip could hold water.” |
| 2–4 minutes | Buys a 15-coin water pail refill at the plot sign and pours it into the hollow. | Water fills the depression from the bottom. Two eyes surface. A Pebble Frog hops onto the bank. |
| 4–5 minutes | Plants the free starter reed beside the water. | The frog settles, nudges a lily toward the bank, and unlocks a clue about something with four wings. The player has earned two residents and witnessed a change they caused. |

Aim for one short instruction at a time. Let players act early. If the grass or reed is already valid, acknowledge it and continue. Include a “Show me” action on a pinned clue that briefly marks a suitable object or grid cell. Returning players can dismiss or resume their clue. Joining midway through a tutorial step must restore the correct objective.

## 4. Model the ecology so players can learn it

Use named, data-driven predicates shared by eligibility, hints, and tests. Express distance in grid cells. For the starter recipe, “beside” means orthogonally adjacent footprints. Show qualifying cells when placing a requested item. Choose placements using the actual footprints of both objects. If several bushes qualify, use one reachable bush-and-grass pair and bind the visit to that pair.

| Species and scope | Arrival condition | Residence condition | Behavior, clue or consequence |
|---|---|---|---|
| Bramble Rabbit · first build | One ripe, reachable berry bush | Eats at the bush and reaches an adjacent grass tuft | Digs one reachable hollow on an eligible free cell. Twitches its folded ear toward the digging spot first. |
| Pebble Frog · first build | One water-filled rabbit hollow | One reed beside that pond and a reachable bank | Floats one lily onto the pond. Its throat pulses before the lily moves. |
| Ribbonwing Dragonfly · next milestone | Frog-made lily and a flowering plant beside the pond | Lands on the lily and visits the bloom | Briefly carries pollen between blooms, revealing a new flower marking. Fast travel, long stillness on a perch. |
| Thimble Wren · later branch | Mature shrub and a loose twig pile | A forked branch beside the shrubs | Weaves a small nest, and shed fibers become a clue for a future species. |
| Lantern Moth · later branch | Pale night flowers in bloom | Shaded bark beside a pale bloom | Draws a slow arc around its flower, showing the player which bed is active. Include an accessible dusk window. |
| Brook Otter · later long-term goal | Two connected pond sections and a frog resident | A flat landing stone at a clear shoreline | Slides a smooth stone toward the bank to create a visible basking spot. |

The first two arrivals are guaranteed when eligible. Never require a lucky roll to teach a rule. Later rare species can require unusual layouts or multiple relationships. The field guide can start with an observation and reveal a more explicit hint if a player is stuck. Make rarity explainable. Give residents normal downtime: drink, hide, nap, graze, sit in the sun, or visit another resident. A plot should still be pleasant to watch with the HUD off.

Keep the habitat editable. Moving a plant during a visit triggers a fresh eligibility check. An established resident keeps its journal record and residency when the player redecorates. It waits in a safe spot while its activity is unavailable. Provide a free way to restore a dug hollow or pond after a layout change. If there is no suitable digging cell, point out one cell the player can clear. Prevent duplicate hollows, lily rewards and discovery payouts. A stage may replay its animation safely after a disconnect.

## 5. Give building, collecting, and social play distinct roles

**Building.** Plant, move, rotate where meaningful, and return placed items to inventory. On touch, tap a cell to preview, then confirm or cancel. On mouse, preview at the cursor and click to place. Show the item footprint and a short reason for invalid placement. Repositioning a granted essential item is free. Preserve a route from the entrance to essential habitat features. For MVP, a small logical grid and a reachability check are sufficient.

**Economy.** Use one currency, coins. The first bush, tuft and reed are granted once and recoverable. A new profile starts at zero. The first rabbit settles for 20, the first fill costs 15, and 5 remain before the frog reward. Reserve the first fill through a tutorial voucher if the player already spent the coins, or defer other purchases until the pond is filled. Choose one rule and test it. Later rewards can come from first discoveries, ranger requests and observing a resident perform a specific behavior. Sinks are habitat materials, decorations and plot expansions. Track purchases and spends in one place. Write a short first-session budget that proves the next discovery is affordable. Treat all prices as playtest defaults.

**Collection.** Keep a species journal with Unknown, Seen and Resident states. Show the best clue for the selected species, its habitat contribution and a sketch after discovery. The ring at a plot entrance can display three favorite species chosen by the owner. Later variations should grow from readable environmental conditions, such as visiting certain flowers. Plan these after the first playable build.

**Social.** Players may walk into a friend's habitat, watch a discovery, and inspect a species they've seen there. A visitor can learn the clue while the owner earns the discovery and habitat change. Keep building, currency and animal adoption owner-controlled. A greeting emote or guestbook stamp is enough for a later update.

## 6. Work inside my Obsidian setup

Inspect the workspace first. If my **LihFolk Vault V2** setup exists, read its local instructions, start at **000 Home**, use existing project templates and link this project into its established structure. If the matching asset pack exists, consult its INDEX.md and relevant catalogue rows. Record the exact asset row, path and permitted use for anything selected. Treat material marked “for study only” as reference. Build original placeholder models from Roblox primitives whenever usable assets are missing. Keep the build independent of any optional plugin.

Maintain one project hub named **Grow a Habitat!**. Keep source code in the Roblox project and link to paths from notes. Use standard Markdown and Obsidian wikilinks. Reuse matching notes when available. Start with the hub, first-playable note, art brief and build log. Add other notes when they acquire real content.

| Note | What belongs there |
|---|---|
| Grow a Habitat! | One-sentence pitch, current milestone, how to play the latest build, links to all active notes, one next action |
| First Playable | First-five-minute sequence, scope, current blockers, test checklist |
| Habitat and Species | Species rules, habitat tags, dependency chains, interactions and edge cases |
| Art Direction | Reference observations with source links, palette, scale sheet, shot compositions, model briefs and asset provenance |
| Economy and Progression | Starter budget, item prices, rewards, unlock order and playtest assumptions |
| Roblox Implementation | Actual Explorer tree or Rojo map, data ownership, save version and Studio setup |
| Build Log | Dated changes, files touched, tests actually run, manual tests pending and next playable milestone |

At the start of later sessions, read the hub, latest build log entry, and the note for the active milestone. Treat the implementation and verified tests as the source for current behavior. Record proposed ideas as proposed. Preserve unrelated vault files and existing user decisions. If only chat is available, supply complete file contents with exact destination paths in usable batches. Build notes should let me restart after a week and press Play without reconstructing the setup from chat.

## 7. Roblox implementation brief

1. **Project entry.** Inspect existing project conventions and tools. Use the current Rojo setup if present. For a blank project, provide a minimal service layout that runs from a baseplate, with a server entry point, a client entry point and any shared modules mapped explicitly. Include a Studio-only setup path with exact Script, LocalScript, ModuleScript and parent names if sync is unavailable. Generate the starter geometry, interactables, remotes and primitive animals from source wherever practical. A clean Play session should show a working plot without requiring asset IDs.
2. **Runtime ownership.** The server assigns plots, accepts valid edits, evaluates species eligibility, advances residency, grants rewards and saves. The client handles previews, highlights, field-guide presentation, input and cosmetic effects. Send player intent such as place item at local cell. Resolve costs, inventory, ownership, cooldowns, adjacency and occupancy on the server. Make repeat clicks, stale placements, and two clients requesting a plot at the same time safe.
3. **Data shape.** Give items and species stable string IDs. Save a versioned profile with coins, inventory, plot-local cell coordinates and rotations, species discoveries, residents, habitat changes, one-time reward flags and tutorial progress. Never persist a temporary server plot number or a world position as ownership. Use a cleanly separated in-memory test profile adapter when Studio data access is unavailable. Clearly label which adapter ran. Keep test data separate from live data.
4. **Saving.** Make the starter transaction coherent across wallet, pond, progress and reward flags. Use a session-ownership strategy and conflict-aware writes appropriate to the existing project. Handle load failure without replacing an existing profile with fresh data. Handle retries, leaving, autosaves and server shutdown. Preserve unknown or older data deliberately through schema migration. Restore a disconnected visitor sequence from the last committed gameplay state. Verify two consecutive rejoins and switching plot slots.
5. **Simulation.** Use per-plot state and reevaluate on habitat changes plus a modest shared tick for scheduled activity. Keep logical animal state distinct from cosmetic pose. Pick reachable anchors for entry, feeding, resting and digging. Release reservations on removal or disconnect. Handle a blocked route with a visible clue and bounded retry. Avoid a pathfinding operation or remote event per animal per rendered frame.
6. **Budget.** Design for four active plots and up to six visible residents per plot initially. Measure on a low-quality mobile profile with all four plots populated. Target 30 FPS on the chosen test device, record device and measurement, and identify the heaviest scene. Reduce decorative motion and particle density by distance before reducing clue visibility. Treat targets as targets until measured.
7. **Maintainability.** Use data tables for species, habitat items and prices, plus small modules for placement, ecology, progression and persistence where the boundaries earn their keep. Adding a third species should primarily require a data entry, its model and its distinctive interaction. Keep one authoritative representation of a pond and derive its visual model and tags from it. Keep the project runnable between milestones.
8. **Handoff.** Report authored files, exact run steps, what is visible on success, known limitations, and whether verification was static, automated, or a live Studio playtest. If Studio is unavailable, run locally supported checks and give exact steps for the remaining manual verification. Never claim a Studio test, mobile FPS result, asset license, or successful save you have not verified.

## 8. Milestones and definition of done

**M1 — Rabbit.** Start a clean project, claim a plot, place the bush and tuft, see the rabbit visit the correct bush, settle, and dig. Build the mobile placement UI and a minimal clue card now. This is the first implementation target. It should run even if no custom assets or external plugins are installed.

**M2 — Pond.** Spend the starter reward, fill the hollow, attract the frog, place the reed, and see the frog create a lily. Finish the first two field-guide entries and hint for the dragonfly. Complete save/rejoin across the whole chain.

**M3 — Shared habitat playtest.** Four plots, neighbor visits, owner-only edits and rewards, readable animal motion, phone layout, and a quick return-to-plot action. Add one optional arrangement choice with a visible payoff. Run the acceptance checks below.

**M4 — Expand after observation.** Watch three first-time players attempt the pond discovery without verbal coaching. Record where they pause, what they think attracted the rabbit, and whether they can explain where the pond came from. Fix the largest source of confusion. Then build the dragonfly and one optional woodland branch. Keep trading, breeding, rebirths, paid boosts, seasonal events and large catalogs outside the initial build.

| Test | Passing observation |
|---|---|
| Fresh join | Spawn faces the planting patch. The first action works immediately and the player can complete the chain from zero coins. |
| Habitat causality | Bush alone attracts the rabbit. Distant grass leaves it visiting. Moving the grass beside the correct bush lets it settle exactly once. |
| Interrupted action | Leave after placing grass, after the rabbit settles, or during the pour. Rejoin with the correct balance, objective and habitat change. |
| Crowded or edited plot | Occupy the preferred digging cell or move the bush mid-visit. The animal finds a valid alternative or gives a specific recoverable clue. |
| Two-player session | A friend sees the rabbit dig. Only the owner can change that plot or receive its first-residency payout. |
| Phone, sound off | Place, move, inspect and read the next clue with one thumb at a time. The player can spot the arrival without hearing the sound. |
| Visual identity | With the HUD hidden, the screenshot communicates a player-built wildlife garden and shows at least one animal using something the player placed. |

## 9. Start now

On the first run, inspect what you can access, give me the pitch in two sentences, and identify the smallest working M1 build. Create or update the project hub and first-playable note. Then implement M1 with an original graybox plot, a readable rabbit, and an actual working encounter. Start from what is already in the project. If tool access is limited, supply the equivalent runnable files and exact installation sequence. Spend the bulk of the first session on the playable encounter.

When I say **“continue Grow a Habitat”**, resume from the latest verified checkpoint. End each session with the exact way I can try the change, the thing I should see or hear when it works, and the next milestone.
