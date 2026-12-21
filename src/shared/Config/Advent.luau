--!strict
-- Christmas Advent Calendar (owner, 2026-12-02): 24 doors of daily log-in rewards. One door per
-- UTC day you play, opened in order, while the event runs (UTC epoch seconds). Cash rewards are
-- a percentage of the price of your NEXT rod (your own rod's price once you own the best one),
-- so they matter at every stage; never less than MIN_CASH. Lucky Snipe charges on some doors.

export type Door = { cashPct: number?, lucky: number? }

return {
	YEAR = 2026, -- a profile's calendar resets when this changes
	STARTS = 1796083200, -- 2026-12-01 00:00 UTC
	ENDS = 1799280000, -- 2027-01-07 00:00 UTC (two weeks of grace to finish all 24 doors)
	MIN_CASH = 100,
	DOORS = {
		{ cashPct = 5 },
		{ cashPct = 6 },
		{ cashPct = 7 },
		{ lucky = 1 },
		{ cashPct = 8 },
		{ cashPct = 9 },
		{ cashPct = 15 },
		{ cashPct = 10 },
		{ cashPct = 10 },
		{ lucky = 1 },
		{ cashPct = 11 },
		{ cashPct = 12 },
		{ cashPct = 13 },
		{ cashPct = 20 },
		{ cashPct = 14 },
		{ lucky = 1 },
		{ cashPct = 15 },
		{ cashPct = 16 },
		{ cashPct = 18 },
		{ cashPct = 20 },
		{ lucky = 2 },
		{ cashPct = 22 },
		{ cashPct = 25 },
		{ cashPct = 50, lucky = 3 }, -- Christmas Eve: the big present
	} :: { Door },
}
