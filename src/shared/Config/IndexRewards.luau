--!strict
-- Index area completion rewards (owner benchmark video, D-062). Discover all 12 species of an area
-- (catch each once) to claim its reward once: cash = CASH_PCT % of the price of the rod one tier
-- above the area's reference rod (Config/Catalog/Biomes refRod; Celestial uses the last rod), so the
-- reward always pays for the next step at that stage. Lucky Snipe charges from area LUCKY_FROM_BAND on.
-- PROPOSED values: playtest to tune.

return table.freeze({
	CASH_PCT = 100,
	MIN_CASH = 100,
	LUCKY_FROM_BAND = 2,
	LUCKY = 1,
})
