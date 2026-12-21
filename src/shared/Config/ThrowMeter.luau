--!strict
-- THROW! skill check on every cast (owner spec, 2026-12-02, D-052): a marker sweeps a symmetric
-- bar  POOR | GOOD | PERFECT | GOOD | POOR  and the click / tap / button press sets the cast's
-- luck multiplier. Every number here is for balancing; rules live in Shared/Core/ThrowMeter.
--   position 0 = left end, 1 = right end, 0.5 = centre of PERFECT.

export type Zone = { id: string, name: string, halfWidth: number, mult: number, color: string }

local ThrowMeter = {
	PERIOD = 1.6, -- seconds for the marker to sweep left → right → left
	-- Zones from the centre out: the first zone whose halfWidth covers |pos - 0.5| wins. The last
	-- zone must reach 0.5 (the bar ends).
	ZONES = {
		{ id = "perfect", name = "PERFECT", halfWidth = 0.07, mult = 2, color = "#FFC83D" },
		{ id = "good", name = "GOOD", halfWidth = 0.26, mult = 1, color = "#3DDC84" },
		{ id = "poor", name = "POOR", halfWidth = 0.5, mult = 0.5, color = "#FF6A4D" },
	} :: { Zone },
	MAX_LAG = 0.3, -- server accepts a click time at most this many seconds old (network delay)
	TIMEOUT = 8, -- no click by then: the throw goes out as the last zone (POOR)
}

return table.freeze(ThrowMeter)
