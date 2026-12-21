--!strict
-- PlantShop: buying permanent bait plants (V6 §6, §9 "Bait shop"). Pure; dependencies passed in.
-- A purchase grants a placeable plant; planting it unlocks its bait for good (Core/Crops). The
-- free starter Carrot can't be bought again. Cards keep owned / planted / bait-unlocked /
-- equipped distinct and name an animal the bait newly reaches.
-- Profile fields: cash, range, crops { owned, beds, baitUnlocked, equipped }.

export type Deps = { BigNum: any, NumberFormat: any, Gear: any, Species: any, Biomes: any, RangeCurve: any }

export type Card = {
	id: string,
	name: string,
	icon: string,
	tier: number,
	price: string,
	owned: number, -- plants owned (placed or not)
	planted: number,
	unlocked: boolean, -- bait unlocked
	equipped: boolean,
	affordable: boolean,
	example: string?, -- an animal this bait tier is the minimum for, e.g. "Sheep (Meadow)"
	state: string, -- "buy" | "free"
}

local PlantShop = {}

function PlantShop.new(deps: Deps)
	local B = deps.BigNum
	local byId: { [string]: any } = {}
	for _, b in deps.Gear.bait do
		byId[b.id] = b
	end
	local api = {}

	function api.buy(profile: any, plantId: any): (boolean, string?)
		local plant = if type(plantId) == "string" then byId[plantId] else nil
		if not plant then
			return false, "Unknown plant"
		end
		if plant.price == "0" then
			return false, ("The %s is free - you already have it"):format(plant.name)
		end
		local left = B.sub(profile.cash, plant.price)
		if not left then
			return false, ("You need %s for the %s"):format(deps.NumberFormat.cash(plant.price), plant.name)
		end
		profile.cash = left
		profile.crops.owned[plant.id] = (profile.crops.owned[plant.id] or 0) + 1
		return true, nil
	end

	-- First tuned species whose minimum bait is exactly this tier (reachable bands first).
	local function example(tier: number, highestBand: number): string?
		local fallback: string? = nil
		for _, s in deps.Species.list do
			if s.baitTier == tier then
				local biome = deps.Biomes.byId[s.biome]
				local text = ("%s (%s)"):format(s.name, biome.name)
				if biome.band <= highestBand then
					return text
				end
				fallback = fallback or text
			end
		end
		return fallback
	end

	function api.cards(profile: any): { Card }
		local crops = profile.crops
		local band = deps.RangeCurve.bandFor(profile.range)
		local out = {}
		for _, plant in deps.Gear.bait do
			local planted = 0
			for _, id in crops.beds do
				if id == plant.id then
					planted += 1
				end
			end
			table.insert(out, {
				id = plant.id,
				name = plant.name,
				icon = plant.icon or "🌱",
				tier = plant.tier,
				price = plant.price,
				owned = crops.owned[plant.id] or 0,
				planted = planted,
				unlocked = crops.baitUnlocked[plant.id] == true,
				equipped = crops.equipped == plant.id,
				affordable = B.gte(profile.cash, plant.price),
				example = example(plant.tier, band),
				state = if plant.price == "0" then "free" else "buy",
			})
		end
		return out
	end

	return api
end

return PlantShop
