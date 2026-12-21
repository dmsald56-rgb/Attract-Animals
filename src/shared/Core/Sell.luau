--!strict
-- Sell: selling animals from the bag and favourites (C3, D-063). Pure: dependencies passed in
-- (BigNum, the Core/Habitat api for rateOf, Config/Economy). The server decides everything:
--   priceOf(record)                 -> string   $/s × SELL_SECONDS, at least SELL_MIN
--   valuable(profile, id)           -> boolean, why?   needs a confirmation to sell: Uncommon or
--                                      rarer, BIG or bigger, any mutation, or the last of its species
--   sell(profile, id, confirmed)    -> ok, reason?, price?   reason "confirm" = valuable, ask first
--   sellAllPlan(profile, keepId?)   -> { ids }, total   bag animals that are not favourites, not
--                                      valuable and not `keepId` (the animal being carried)
--   sellAll(profile, keepId?)       -> count, total
--   setFavorite(profile, id, on)    -> ok, reason?
-- Only bag animals sell (residents earn: store them first). Favourites never sell. A sold animal
-- leaves profile.animals and profile.unseen; the Index keeps the species as discovered.

local Sell = {}

export type Deps = { BigNum: any, Habitat: any, Economy: any }

function Sell.new(deps: Deps)
	local B, E = deps.BigNum, deps.Economy
	local api = {}

	function api.priceOf(record: any): string
		local price = B.mulSmall(deps.Habitat.rateOf(record), E.SELL_SECONDS)
		if B.compare(price, E.SELL_MIN) < 0 then
			return E.SELL_MIN
		end
		return price
	end

	local function speciesCount(profile: any, speciesId: string): number
		local n = 0
		for _, a in profile.animals do
			if a.species == speciesId then
				n += 1
			end
		end
		return n
	end

	function api.valuable(profile: any, id: string): (boolean, string?)
		local a = profile.animals[id]
		if not a then
			return false, nil
		end
		if type(a.flags) == "table" and next(a.flags) ~= nil then
			return true, "mutation"
		end
		if a.size ~= nil and a.size ~= "normal" then
			return true, "size"
		end
		if (tonumber(a.grade) or 1) >= 2 then
			return true, "rarity"
		end
		if speciesCount(profile, a.species) <= 1 then
			return true, "last"
		end
		return false, nil
	end

	local function remove(profile: any, id: string)
		profile.animals[id] = nil
		if type(profile.unseen) == "table" then
			local i = table.find(profile.unseen, id)
			while i do
				table.remove(profile.unseen, i)
				i = table.find(profile.unseen, id)
			end
		end
	end

	function api.sell(profile: any, id: string, confirmed: boolean): (boolean, string?, string?)
		local a = profile.animals[id]
		if not a then
			return false, "You don't have that animal", nil
		end
		if a.placed then
			return false, "Put it back in your bag first", nil
		end
		if a.favorite then
			return false, "It's a favourite: remove the ♥ to sell it", nil
		end
		local price = api.priceOf(a)
		if api.valuable(profile, id) and confirmed ~= true then
			return false, "confirm", price
		end
		remove(profile, id)
		profile.cash = B.add(profile.cash, price)
		return true, nil, price
	end

	function api.sellAllPlan(profile: any, keepId: string?): ({ string }, string)
		local left: { [string]: number } = {}
		local candidates = {}
		for id, a in profile.animals do
			left[a.species] = (left[a.species] or 0) + 1
			if not a.placed and not a.favorite and id ~= keepId and not api.valuable(profile, id) then
				table.insert(candidates, id)
			end
		end
		-- oldest first (A1 < A2 < A10), so the newest copy of a species is the one kept
		table.sort(candidates, function(x, y)
			local nx, ny = tonumber(string.sub(x, 2)), tonumber(string.sub(y, 2))
			if nx and ny and nx ~= ny then
				return nx < ny
			end
			return x < y
		end)
		local ids = {}
		local total = "0"
		for _, id in candidates do
			local a = profile.animals[id]
			if left[a.species] > 1 then -- never sell the last of a species
				left[a.species] -= 1
				table.insert(ids, id)
				total = B.add(total, api.priceOf(a))
			end
		end
		return ids, total
	end

	-- Sells the plan's animals (at least one of every species always stays).
	function api.sellAll(profile: any, keepId: string?): (number, string)
		local ids, total = api.sellAllPlan(profile, keepId)
		for _, id in ids do
			remove(profile, id)
		end
		if total ~= "0" then
			profile.cash = B.add(profile.cash, total)
		end
		return #ids, total
	end

	function api.setFavorite(profile: any, id: string, on: boolean): (boolean, string?)
		local a = profile.animals[id]
		if not a then
			return false, "You don't have that animal"
		end
		a.favorite = on == true
		return true, nil
	end

	return api
end

return Sell
