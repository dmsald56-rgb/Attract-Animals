--!strict
-- RodShop: buying and equipping rods (V6 §8, §9 "Rod shop"). Pure; dependencies passed in.
-- Rods are bought with earned cash only (no paid rolls). Rods do NOT unlock areas: Range (from
-- catches and target-practice training) does (owner, 2026-12-02). Any rod you can afford may be bought;
-- a newly bought rod is equipped when it is better than the current one. The card describes the
-- real effect: its dice and the actual Range per catch in your current band.
-- Profile fields: cash (decimal string), rod { equipped: number, owned: { ["tier"]: true } }, range.

export type Deps = { BigNum: any, NumberFormat: any, Gear: any, Dice: any, RangeCurve: any }

export type Card = {
	tier: number,
	name: string,
	price: string,
	dice: { string },
	gain: string, -- Range per catch in the player's current band with this rod
	area: number, -- the area this rod is made for (RangeCurve.rodArea)
	areaName: string,
	needs: string, -- Range needed to buy it (that area's gate)
	unlocked: boolean, -- the player's Range has reached that area
	state: string, -- "buy" | "equip" | "equipped"
	affordable: boolean,
}

local RodShop = {}

function RodShop.new(deps: Deps)
	local B = deps.BigNum
	local rods = deps.Gear.rods
	local api = {}

	local function owns(profile: any, tier: number): boolean
		return profile.rod.owned[tostring(tier)] == true
	end

	function api.owns(profile: any, tier: number): boolean
		return owns(profile, tier)
	end

	function api.buy(profile: any, tier: any): (boolean, string?)
		if type(tier) ~= "number" or tier % 1 ~= 0 or not rods[tier] then
			return false, "Unknown rod"
		end
		local rod = rods[tier]
		if owns(profile, tier) then
			return false, ("You already own the %s"):format(rod.name)
		end
		local left = B.sub(profile.cash, rod.price)
		if not left then
			return false, ("You need %s for the %s"):format(deps.NumberFormat.cash(rod.price), rod.name)
		end
		profile.cash = left
		profile.rod.owned[tostring(tier)] = true
		if tier > profile.rod.equipped then
			profile.rod.equipped = tier
		end
		return true, nil
	end

	function api.equip(profile: any, tier: any): (boolean, string?)
		if type(tier) ~= "number" or tier % 1 ~= 0 or not rods[tier] then
			return false, "Unknown rod"
		end
		if not owns(profile, tier) then
			return false, ("Buy the %s first"):format(rods[tier].name)
		end
		profile.rod.equipped = tier
		return true, nil
	end

	function api.cards(profile: any): { Card }
		local band = deps.RangeCurve.bandFor(profile.range)
		local out = {}
		for _, rod in rods do
			local area = deps.RangeCurve.rodArea(rod.tier)
			local biome = deps.RangeCurve.biome(area)
			local state = if profile.rod.equipped == rod.tier then "equipped" elseif owns(profile, rod.tier) then "equip" else "buy"
			table.insert(out, {
				tier = rod.tier,
				name = rod.name,
				price = rod.price,
				dice = deps.Dice.forTier(rod.tier).faces,
				gain = deps.RangeCurve.catchGain(band, rod.tier),
				state = state,
				area = area,
				areaName = biome.name,
				needs = biome.entry,
				unlocked = true, -- rods never lock areas (owner, 2026-12-02): Range from training does
				affordable = B.gte(profile.cash, rod.price),
			})
		end
		return out
	end

	-- Loaded data repair: the starter rod is always owned; equipped must be owned.
	function api.sanitize(profile: any)
		profile.rod.owned["1"] = true
		for key in profile.rod.owned do
			local t = tonumber(key)
			if not t or not rods[t] then
				profile.rod.owned[key] = nil
			end
		end
		if type(profile.rod.equipped) ~= "number" or not owns(profile, profile.rod.equipped) then
			profile.rod.equipped = 1
		end
	end

	return api
end

return RodShop
