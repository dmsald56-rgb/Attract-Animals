--!strict
-- RangeCurve: biome gates and Range payouts (V6 §8). Pure; BigNum and catalogue tables are passed in.
-- Catch gain  = ceil(D × (3v + 5u) / (6m × (4v + 4u)))   u = equipped rod base gain, v = reference
-- Train gain  = ceil(D × (3v + 5u) / (75m × (4v + 4u)))  u, v = rod base gain × station multiplier
-- D = next gate − this gate, m = this band's target minutes. Celestial uses Galaxy's row.
-- Range is capped at Celestial's gate (1No).

export type Deps = {
	BigNum: any,
	Biomes: { list: { any }, RANGE_CAP: string },
	Gear: { rods: { any }, stations: { any } },
	Economy: { CATCH_DIVISOR: number, TRAIN_DIVISOR: number },
}

local RangeCurve = {}

function RangeCurve.new(deps: Deps)
	local BigNum = deps.BigNum
	local list = deps.Biomes.list
	local cap = deps.Biomes.RANGE_CAP
	local rods = deps.Gear.rods
	local stations = deps.Gear.stations
	local api = {}

	-- Highest band whose entry gate ≤ range (1 = Meadow).
	function api.bandFor(range: string): number
		local band = 1
		for i, b in list do
			if BigNum.gte(range, b.entry) then
				band = i
			end
		end
		return band
	end

	-- The band whose payout row applies (Celestial → Galaxy).
	local function payoutRow(band: number): any
		return list[math.min(band, #list - 1)]
	end

	local function gap(row: any): string
		local nextGate = list[row.band + 1].entry
		return BigNum.sub(nextGate, row.entry) :: string
	end

	-- Shared formula; u, v are small positive integers.
	local function gain(band: number, u: number, v: number, divisor: number): string
		local row = payoutRow(band)
		local numerator = BigNum.mulSmall(gap(row), 3 * v + 5 * u)
		local denominator = divisor * row.minutes * (4 * v + 4 * u)
		return BigNum.ceilDivSmall(numerator, denominator)
	end

	function api.catchGain(band: number, rodTier: number): string
		local row = payoutRow(band)
		local u = rods[rodTier].baseGain
		local v = rods[row.refRod].baseGain
		return gain(band, u, v, deps.Economy.CATCH_DIVISOR)
	end

	-- band = the player's highest unlocked band.
	function api.trainGain(band: number, rodTier: number, stationTier: number): string
		local row = payoutRow(band)
		local u = rods[rodTier].baseGain * stations[stationTier].multiplier
		local v = rods[row.refRod].baseGain * stations[row.refStation].multiplier
		return gain(band, u, v, deps.Economy.TRAIN_DIVISOR)
	end

	-- The area a rod is made for (owner, 2026-12-02: rod ranges match the areas): the first band
	-- whose reference rod (V6 table) is this rod or better. Rods 1–12 → areas 1–12, 13–14 → Sky
	-- Islands, 15–16 → Galaxy.
	function api.rodArea(rodTier: number): number
		for i, b in list do
			if b.refRod and b.refRod >= rodTier then
				return i
			end
		end
		return #list
	end

	function api.biome(band: number): any
		return list[band]
	end

	-- Adds a gain, capped at 1No. Returns newRange, atCap.
	function api.apply(range: string, amount: string): (string, boolean)
		local total = BigNum.min(BigNum.add(range, amount), cap)
		return total, total == cap
	end

	-- Next gate and exact remaining amount, or nil at the last band.
	function api.nextGate(range: string): (any?, string?)
		local band = api.bandFor(range)
		local nextBiome = list[band + 1]
		if not nextBiome then
			return nil, nil
		end
		return nextBiome, BigNum.sub(nextBiome.entry, range)
	end

	return api
end

return RangeCurve
