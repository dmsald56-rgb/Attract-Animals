--!strict
-- Hatch presentation tuning (P2 polish, owner 2026-12-02: "make the hatching animation slower").
-- Display only: the catch is already committed on the server. Seconds unless noted.
return {
	PACE = 1.5, -- every egg animation runs this much slower than the original timings
	DROP_HOLD = 0.6, -- pause after the egg lands, before the first size step
	STEP_HOLD = 0.55, -- pause on each size step (BIG!, LARGE!…)
	FLAG_HOLD = 0.75, -- pause on the mutation word
	BUILD_UP_WOBBLES = 3, -- wobbles, each harder, right before the burst
	FINAL_HOLD = 3.0, -- the animal, its name and rarity stay on screen
	EGG_MAX = 3.6, -- largest egg growth (× base) for COLOSSAL
	ANIMAL_MAX = 3.4, -- largest shown animal (× base height) at the hatch

	-- P5 egg launch (owner approved 2026-12-02, D-057): before it bursts, the egg rockets upward
	-- while a "1 in N" counter climbs to the catch's odds; rarer = higher, longer, darker sky.
	LAUNCH = true,
	LAUNCH_MIN_TIME = 1.6, -- seconds for a common catch (1 in 1)
	LAUNCH_MAX_TIME = 5.0, -- cap for the rarest catches
	LAUNCH_TIME_PER_DECADE = 0.7, -- extra seconds per ×10 rarer
	LAUNCH_BASE_HEIGHT = 40, -- studs climbed by a 1 in 1 egg
	LAUNCH_HEIGHT_PER_DECADE = 60, -- extra studs per ×10 rarer
	LAUNCH_MAX_HEIGHT = 420,
	LAUNCH_SKY_HOLD = 0.5, -- pause at the top before it bursts
	-- Sky layers the egg passes (reached when the counter passes `oneIn`); tint over the screen.
	LAUNCH_LAYERS = {
		{ oneIn = 1, name = "Up, up…", tint = "#FFFFFF", alpha = 1 },
		{ oneIn = 10, name = "Above the clouds!", tint = "#FFE2B0", alpha = 0.82 },
		{ oneIn = 100, name = "Sunset sky!", tint = "#FF8A5C", alpha = 0.7 },
		{ oneIn = 1000, name = "Into space!", tint = "#2A1B5C", alpha = 0.5 },
		{ oneIn = 10000, name = "Deep space!", tint = "#120A33", alpha = 0.4 },
		{ oneIn = 100000, name = "Past the galaxy!", tint = "#6B2BD9", alpha = 0.42 },
	},
}
