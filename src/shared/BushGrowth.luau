--!strict
-- BushGrowth: pure berry-bush state from time since planting (no requires).
-- Timeline (playtest defaults in Config/Tuning.Bush): the soil lifts (sprout), the bush opens
-- through three poses, green berries appear on the full bush and turn ripe after RIPEN_SECONDS.
-- Computed from a saved server timestamp, so a bush planted before leaving is ripe on return.

local BushGrowth = {}

export type Tuning = { YOUNG_AT: number, FULL_AT: number, RIPEN_SECONDS: number }
export type State = { stage: string, ripe: boolean }

-- stage: "sprout" | "young" | "full"
function BushGrowth.stateAt(elapsed: number, tuning: Tuning): State
	if elapsed ~= elapsed or elapsed < 0 then
		elapsed = 0
	end
	local stage = if elapsed >= tuning.FULL_AT then "full" elseif elapsed >= tuning.YOUNG_AT then "young" else "sprout"
	return { stage = stage, ripe = elapsed >= tuning.RIPEN_SECONDS }
end

return table.freeze(BushGrowth)
