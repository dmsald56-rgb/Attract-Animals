--!strict
-- FirstSession: the V6 first-session guide (V6 §3). Pure; dependencies passed in.
-- One short prompt per step, chosen only from what the player actually owns and has done, so
-- planting early, placing from the bag, reconnecting or skipping the reveal all resume correctly:
--   plant   no bait unlocked yet              → "Plant your free carrot"
--   walk    bait, no catch, away from platform → "Walk to the Casting Platform"
--   aim     bait, no catch, at the platform    → "Aim above an animal"
--   place   caught, nothing placed             → "Place your animal at home (Bag)"
--   goal    a resident is earning              → the next real decision (see nextGoal)

export type Facts = { baitUnlocked: boolean, catches: number, placed: number, atPlatform: boolean }

export type Deps = { BigNum: any, NumberFormat: any, RangeCurve: any, Gear: any, Biomes: any, Dice: any }

local FirstSession = {}

function FirstSession.new(deps: Deps)
	local B = deps.BigNum
	local api = {}

	function api.step(f: Facts): string
		if not f.baitUnlocked then
			return "plant"
		elseif f.catches == 0 then
			return if f.atPlatform then "aim" else "walk"
		elseif f.placed == 0 then
			return "place"
		end
		return "goal"
	end

	local function diceText(tier: number): string
		local d = deps.Dice.forTier(tier)
		local parts = {}
		if d.gold > 0 then
			table.insert(parts, d.gold .. (if d.gold == 1 then " gold die" else " gold dice"))
		end
		if d.white > 0 then
			table.insert(parts, d.white .. " white die")
		end
		return table.concat(parts, " + ")
	end

	-- The next decision: the next rod (what it changes and whether it's affordable) and how many
	-- catches on current gear reach the next biome. Returns one line.
	function api.nextGoal(profile: any): string
		local lines = {}
		local rodTier = profile.rod.equipped
		local nextRod = deps.Gear.rods[rodTier + 1]
		if nextRod then
			local affordable = B.gte(profile.cash, nextRod.price)
			table.insert(lines, ("%s %s: %s"):format(
				if affordable then "You can afford the" else "Save " .. deps.NumberFormat.cash(nextRod.price) .. " for the",
				nextRod.name,
				diceText(nextRod.tier)
			))
		end
		local band = deps.RangeCurve.bandFor(profile.range)
		local nextBiome, remaining = deps.RangeCurve.nextGate(profile.range)
		if nextBiome and remaining then
			-- ceil(remaining / gain) exactly while the gain is a small integer (early bands);
			-- later bands show the Range still needed instead.
			local gain = tonumber(deps.RangeCurve.catchGain(band, rodTier))
			if gain and gain > 0 and gain <= 1e12 then
				local n = B.ceilDivSmall(remaining, gain)
				table.insert(lines, ("%s more %s to %s"):format(deps.NumberFormat.short(n), if n == "1" then "catch" else "catches", nextBiome.name))
			else
				table.insert(lines, ("%s Range to %s"):format(deps.NumberFormat.short(remaining), nextBiome.name))
			end
		else
			table.insert(lines, "All biomes unlocked")
		end
		return table.concat(lines, "  ·  ")
	end

	function api.prompt(f: Facts, profile: any): string
		local s = api.step(f)
		if s == "plant" then
			return "Tap 🥕 Plant to plant your free carrot"
		elseif s == "walk" then
			return "Walk to the Casting Platform"
		elseif s == "aim" then
			return "Aim above an animal"
		elseif s == "place" then
			return "Place your animal at home (Bag)"
		end
		return api.nextGoal(profile)
	end

	return api
end

return FirstSession
