--!strict
-- IndexRewards: pure rules for the Index area completion rewards (D-062). No requires: the
-- caller passes BigNum, the species list, the biome list, the rod list and Config/IndexRewards.
--   progress(profile, biomeId) -> found, total   species of that area in profile.index
--   state(profile, biomeId)    -> "open" | "ready" | "claimed"
--   rewardFor(biomeId)         -> { cash: string, lucky: number }?
--   readyCount(profile)        -> number of areas with a reward waiting
--   claim(profile, biomeId)    -> ok, reason?, reward?   mutates profile.cash, luckySnipes, indexClaimed
-- An area counts as complete only when every one of its species is discovered (never "0 of 0").

local IndexRewards = {}

export type Reward = { cash: string, lucky: number }

function IndexRewards.new(deps: { BigNum: any, Species: { any }, Biomes: { any }, Rods: { any }, Config: any })
	local BigNum, cfg = deps.BigNum, deps.Config
	local perBiome: { [string]: { string } } = {}
	local biomeById: { [string]: any } = {}
	for _, b in deps.Biomes do
		biomeById[b.id] = b
		perBiome[b.id] = {}
	end
	for _, s in deps.Species do
		local list = perBiome[s.biome]
		if list then
			table.insert(list, s.id)
		end
	end

	local api = {}

	function api.progress(profile: any, biomeId: string): (number, number)
		local list = perBiome[biomeId]
		if not list then
			return 0, 0
		end
		local found = 0
		local index = if typeof(profile.index) == "table" then profile.index else {}
		for _, id in list do
			if index[id] then
				found += 1
			end
		end
		return found, #list
	end

	function api.state(profile: any, biomeId: string): string
		local claimed = if typeof(profile.indexClaimed) == "table" then profile.indexClaimed else {}
		if claimed[biomeId] then
			return "claimed"
		end
		local found, total = api.progress(profile, biomeId)
		return if total > 0 and found >= total then "ready" else "open"
	end

	function api.rewardFor(biomeId: string): Reward?
		local b = biomeById[biomeId]
		if not b then
			return nil
		end
		local rods = deps.Rods
		local ref = b.refRod or #rods
		local target = rods[math.clamp(ref + 1, 1, #rods)]
		local cash = BigNum.divSmall(BigNum.mulSmall(target.price, cfg.CASH_PCT), 100)
		if BigNum.compare(cash, tostring(cfg.MIN_CASH)) < 0 then
			cash = tostring(cfg.MIN_CASH)
		end
		return { cash = cash, lucky = if b.band >= cfg.LUCKY_FROM_BAND then cfg.LUCKY else 0 }
	end

	function api.readyCount(profile: any): number
		local n = 0
		for _, b in deps.Biomes do
			if api.state(profile, b.id) == "ready" then
				n += 1
			end
		end
		return n
	end

	function api.claim(profile: any, biomeId: string): (boolean, string?, Reward?)
		if not biomeById[biomeId] then
			return false, "Unknown area"
		end
		local st = api.state(profile, biomeId)
		if st == "claimed" then
			return false, "Already claimed"
		elseif st ~= "ready" then
			return false, "Discover every animal in this area first"
		end
		local reward = api.rewardFor(biomeId) :: Reward
		if typeof(profile.indexClaimed) ~= "table" then
			profile.indexClaimed = {}
		end
		profile.indexClaimed[biomeId] = true
		profile.cash = BigNum.add(profile.cash, reward.cash)
		if reward.lucky > 0 then
			profile.luckySnipes = (tonumber(profile.luckySnipes) or 0) + reward.lucky
		end
		return true, nil, reward
	end

	return api
end

return IndexRewards
