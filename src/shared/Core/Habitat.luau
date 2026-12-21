--!strict
-- Habitat: residents, pen capacity and passive income (V6 §8). Pure; dependencies passed in.
-- A resident earns only while placed. Income is settled (paid into cash) before any change to
-- the placed set and on a regular tick, so earnings are counted exactly once. Elapsed time per
-- settlement is bounded (no offline earnings: the caller resets `incomeAt` on load).
-- Profile fields: animals { [id]: record (placed, favorite…) }, capacity, cash, incomeAt (runtime).
-- Pen upgrades (V6 §8): +CAPACITY_STEP per purchase up to CAPACITY_MAX, priced by CAPACITY_PRICES.

export type Deps = { BigNum: any, Income: any, Species: any, Wildlife: { BAG_MAX: number }, Economy: any? }

local MAX_SETTLE_SECONDS = 120

local Habitat = {}

function Habitat.new(deps: Deps)
	local B = deps.BigNum
	local api = {}

	function api.placedCount(profile: any): number
		local n = 0
		for _, a in profile.animals do
			if a.placed then
				n += 1
			end
		end
		return n
	end

	function api.bagCount(profile: any): number
		local n = 0
		for _, a in profile.animals do
			if not a.placed then
				n += 1
			end
		end
		return n
	end

	-- Cash per second of one animal record (exact string).
	function api.rateOf(record: any): string
		local s = deps.Species.byId[record.species]
		local base = if s and s.baseCash then B.from(s.baseCash) else "0"
		return deps.Income.rate(base, record.grade, record.size, record.flags)
	end

	function api.totalRate(profile: any): string
		local sum = "0"
		for _, a in profile.animals do
			if a.placed then
				sum = B.add(sum, api.rateOf(a))
			end
		end
		return sum
	end

	-- Pays whole elapsed seconds at the current rate. Returns the amount paid (string).
	function api.settle(profile: any, now: number): string
		if type(profile.incomeAt) ~= "number" then
			profile.incomeAt = now
			return "0"
		end
		local seconds = math.floor(now - profile.incomeAt)
		if seconds <= 0 then
			return "0"
		end
		profile.incomeAt += seconds
		seconds = math.min(seconds, MAX_SETTLE_SECONDS)
		local paid = B.mulSmall(api.totalRate(profile), seconds)
		if paid ~= "0" then
			profile.cash = B.add(profile.cash, paid)
		end
		return paid
	end

	-- Moves an animal from the bag into the pen. Returns ok, reason?.
	function api.place(profile: any, id: string, now: number): (boolean, string?)
		local a = profile.animals[id]
		if not a then
			return false, "You don't have that animal"
		end
		if a.placed then
			return false, "It's already at home"
		end
		if api.placedCount(profile) >= profile.capacity then
			return false, ("Your pen is full (%d/%d)"):format(api.placedCount(profile), profile.capacity)
		end
		api.settle(profile, now)
		a.placed = true
		return true, nil
	end

	-- Moves an animal from the pen back into the bag. Returns ok, reason?.
	function api.store(profile: any, id: string, now: number): (boolean, string?)
		local a = profile.animals[id]
		if not a then
			return false, "You don't have that animal"
		end
		if not a.placed then
			return false, "It's already in your bag"
		end
		if api.bagCount(profile) >= deps.Wildlife.BAG_MAX then
			return false, "Your bag is full"
		end
		api.settle(profile, now)
		a.placed = false
		return true, nil
	end

	-- Place Best: the pen ends up holding the highest-earning animals (favourites and residents
	-- included in the ranking); everything else goes to the bag. Settles income first. Returns the
	-- number of animals that moved.
	function api.placeBest(profile: any, now: number): number
		api.settle(profile, now)
		local ranked = {}
		for id, a in profile.animals do
			table.insert(ranked, { id = id, rate = api.rateOf(a) })
		end
		table.sort(ranked, function(x, y)
			local c = B.compare(x.rate, y.rate)
			if c ~= 0 then
				return c > 0
			end
			return x.id < y.id -- stable tiebreak
		end)
		local moved = 0
		for i, entry in ranked do
			local a = profile.animals[entry.id]
			local want = i <= profile.capacity
			if a.placed ~= want then
				a.placed = want
				moved += 1
			end
		end
		return moved
	end

	-- Price of the next pen upgrade (exact string), or nil at the cap / without prices.
	function api.capacityPrice(profile: any): string?
		local e = deps.Economy
		if not e or profile.capacity >= e.CAPACITY_MAX then
			return nil
		end
		local step = math.floor((profile.capacity - e.CAPACITY_START) / e.CAPACITY_STEP) + 1
		return e.CAPACITY_PRICES[math.max(step, 1)]
	end

	-- Buys the next pen upgrade with cash. Settles income first. Returns ok, reason?, price?.
	function api.upgradeCapacity(profile: any, now: number): (boolean, string?, string?)
		local price = api.capacityPrice(profile)
		if not price then
			return false, "Your pen is as big as it gets", nil
		end
		api.settle(profile, now)
		local left = B.sub(profile.cash, price)
		if not left then
			return false, "Not enough cash", price
		end
		profile.cash = left
		profile.capacity = math.min(profile.capacity + deps.Economy.CAPACITY_STEP, deps.Economy.CAPACITY_MAX)
		return true, nil, price
	end

	return api
end

return Habitat
