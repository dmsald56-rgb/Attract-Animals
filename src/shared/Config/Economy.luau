--!strict
-- First-session economy (V6 §8 "First-session budget to test"). Working values: tune after a
-- recorded playtest. Amounts are exact decimal strings.

return {
	START_CASH = "0",
	CATCH_CASH = "25", -- every valid catch
	DISCOVERY_CASH = "75", -- extra on the first discovery of each species
	CAPACITY_START = 4,
	CAPACITY_STEP = 2,
	CAPACITY_MAX = 20, -- prototype, tune after profiling
	-- PROPOSED price of each +2 pen upgrade, in order (4→6, 6→8, … 18→20), paid with earned cash.
	CAPACITY_PRICES = { "250", "800", "2500", "7500", "20000", "50000", "125000", "300000" },
	-- C3 selling (owner approved 2026-12-02, D-063): an animal in the bag sells for SELL_SECONDS of its
	-- income ($/s × 60), never less than SELL_MIN. PROPOSED: playtest to tune.
	SELL_SECONDS = 60,
	SELL_MIN = "5",
	-- Range payout divisors (V6 §8): catch D/(6m), station tick D/(75m).
	CATCH_DIVISOR = 6,
	TRAIN_DIVISOR = 75,
}
