--!strict
-- Wildlife and casting tuning (V6 §6). Graybox defaults; tune after playtests.

return {
	-- Wild animals kept alive per band (only bands with tuned species spawn in Milestone A).
	PER_BAND = { 4, 3 }, -- fewer animals per band (owner, 2026-12-02; was 8, 6)
	MIN_CARROT_SPECIES = 2, -- per band: animals that take carrot bait, so nobody is ever stuck
	-- Only species with a voxel model (Shared/Voxel/Registry) spawn, so every animal in the lane
	-- has the same stud-voxel look (owner, 2026-12-02). Each new model joins the pool automatically.
	VOXEL_ONLY = true,
	RESPAWN_DELAY = 3, -- seconds after a catch or after leaving
	EDGE_INSET = 8, -- studs kept clear of the band edges
	NEAR_CLEAR = 20, -- band 1 keeps this far from the platform so animals never slip under the view
	-- Animals come out of a burrow on one side, cross the lane through CROSS_STEPS waypoints and
	-- disappear into the burrow on the other side, then are replaced (owner, 2026-12-02).
	CROSS_STEPS = 3,
	CROSS_SPEED_MIN = 5.5, -- studs/s while crossing (a bit faster than the pen residents)
	CROSS_SPEED_MAX = 8,
	CROSS_PAUSE_MIN = 0.6, -- short sniffs between waypoints
	CROSS_PAUSE_MAX = 2.2,
	DEN_SPEED = 8, -- studs/s walking out of or into a burrow
	-- Residents wandering in a pen:
	WANDER_STEP = 18, -- max distance of one walk
	SPEED_MIN = 3,
	SPEED_MAX = 5,
	PAUSE_MIN = 1,
	PAUSE_MAX = 3.5,

	-- Feeding region: generous box above the animal, the same for mouse, touch and controller.
	FEED_RADIUS = 6, -- horizontal studs from the animal (+1 slack for network lag, 2026-12-02)
	FEED_MIN_HEIGHT = 1.5, -- lure height above the animal's ground
	FEED_MAX_HEIGHT = 11, -- wild animals are shown 1.5× bigger (WILD_DISPLAY_SCALE)
	LURE_STALE = 1.0, -- seconds without a lure update = lure lost
	INTEREST_AFTER = 0.4, -- seconds held in the region before the animal notices
	BITE_AFTER = 1.2, -- seconds of interest before it reaches up and eats
	EAT_TIME = 0.8, -- eating before the catch commits
	LOSE_AFTER = 1.0, -- seconds outside the region before interest is lost
	RESERVE_TIME = 10, -- a noticed animal stays reserved for this player at most this long without progress

	PLATFORM_MARGIN = 8, -- studs around the casting platform that count as "at the platform"
	BAG_MAX = 60,
	WILD_DISPLAY_SCALE = 1.5, -- wild animals render bigger so they're easy to see and aim at (owner request)
}
