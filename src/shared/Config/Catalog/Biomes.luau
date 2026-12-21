--!strict
-- The 15 lane bands (V6 §8 "Long-term Range curve"). One gate definition for spawning, focus,
-- training, signs, shop comparisons and saved unlocks. `entry` is the exact cumulative Range to
-- enter (canonical decimal string); `minutes` is the active target to the next band.
-- `oddsRow` picks the grade table in Config/Quality. Celestial has no next band: payouts use Galaxy's row.

local function e(lead: string, zeros: number): string
	return lead .. string.rep("0", zeros)
end

export type Biome = {
	id: string,
	name: string,
	band: number,
	entry: string,
	minutes: number?,
	refRod: number?,
	refStation: number?,
	oddsRow: number,
}

local list: { Biome } = {
	{ id = "meadow", name = "Meadow", band = 1, entry = "0", minutes = 1, refRod = 1, refStation = 1, oddsRow = 1 },
	{ id = "woodland", name = "Woodland", band = 2, entry = "120", minutes = 2, refRod = 2, refStation = 2, oddsRow = 1 },
	{ id = "wetlands", name = "Wetlands", band = 3, entry = "1200", minutes = 3, refRod = 3, refStation = 3, oddsRow = 1 },
	{ id = "jungle", name = "Jungle", band = 4, entry = e("15", 3), minutes = 4, refRod = 4, refStation = 4, oddsRow = 1 },
	{ id = "savanna", name = "Savanna", band = 5, entry = e("5", 5), minutes = 5, refRod = 5, refStation = 4, oddsRow = 2 },
	{ id = "desert", name = "Desert", band = 6, entry = e("25", 6), minutes = 7, refRod = 6, refStation = 5, oddsRow = 2 },
	{ id = "tundra", name = "Tundra", band = 7, entry = e("2", 9), minutes = 9, refRod = 7, refStation = 6, oddsRow = 2 },
	{ id = "ocean", name = "Ocean", band = 8, entry = e("1", 12), minutes = 12, refRod = 8, refStation = 7, oddsRow = 2 },
	{ id = "volcano", name = "Volcano", band = 9, entry = e("5", 15), minutes = 15, refRod = 9, refStation = 8, oddsRow = 2 },
	{ id = "prehistoric", name = "Prehistoric", band = 10, entry = e("1", 18), minutes = 18, refRod = 10, refStation = 9, oddsRow = 2 },
	{ id = "enchanted_forest", name = "Enchanted Forest", band = 11, entry = e("2", 21), minutes = 22, refRod = 11, refStation = 10, oddsRow = 3 },
	{ id = "crystal_caverns", name = "Crystal Caverns", band = 12, entry = e("1", 24), minutes = 26, refRod = 12, refStation = 11, oddsRow = 3 },
	{ id = "sky_islands", name = "Sky Islands", band = 13, entry = e("5", 24), minutes = 30, refRod = 14, refStation = 11, oddsRow = 3 },
	{ id = "galaxy", name = "Galaxy", band = 14, entry = e("1", 27), minutes = 35, refRod = 16, refStation = 12, oddsRow = 3 },
	{ id = "celestial", name = "Celestial", band = 15, entry = e("1", 30), minutes = nil, refRod = nil, refStation = nil, oddsRow = 3 },
}

local byId: { [string]: Biome } = {}
for _, b in list do
	byId[b.id] = b
end

return {
	list = list,
	byId = byId,
	-- Spend-free Range cap: Celestial's gate (1No).
	RANGE_CAP = list[#list].entry,
	-- Divine guarantee applies from this band on.
	DIVINE_GUARANTEE_FROM_BAND = 11,
}
