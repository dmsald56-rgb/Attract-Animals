--!strict
-- Traits: size + one mutation per catch, driven by the rod's dice (owner reference, D-048), and
-- the "collection benchmark" (V6 §7). Pure: config and rng are passed in, no requires.
--
-- Dice luck x = log2(luck), luck = product of the dice values. Size: P(size ≥ s) comes from
-- SIZE_ANCHORS (log-linear between anchors, clamped outside). Mutation: P(any) from
-- MUTATION_ANCHORS (linear), then Silver/Gold/Ruby/Rainbow by their fixed shares. A Lucky Snipe
-- uses the fixed LUCKY tables instead. The benchmark uses the fixed comparison profile
-- (VARIANT_PROFILE_X), never the player's own dice, so badges compare across players.

export type Config = {
	GRADE_ODDS: { { number } },
	SIZES: { { id: string } },
	SIZE_ANCHORS: { { x: number, tails: { number } } },
	FLAGS: { { id: string, share: number } },
	MUTATION_ANCHORS: { { x: number, p: number } },
	LUCKY: { FLAGS: { [string]: number }, SIZES: { [string]: number } },
	VARIANT_PROFILE_ODDS_ROW: number,
	VARIANT_PROFILE_X: number,
	VARIANT_BADGES: { { name: string, atMost: number } },
	VARIANT_DEFAULT: string,
}

export type TraitRoll = { size: string, flags: { [string]: boolean } }
-- Chances table for the UI and tests: probability of each size (in SIZES order) and of each
-- mutation (FLAGS order), plus `none` = no mutation. Every list sums to 1.
export type Chances = { sizes: { number }, flags: { number }, none: number }

local Traits = {}

local LN2 = math.log(2)

function Traits.luckX(luck: number): number
	if luck <= 1 then
		return 0
	end
	return math.log(luck) / LN2
end

function Traits.new(config: Config)
	local api = {}
	local sizeIndex: { [string]: number } = {}
	for i, s in config.SIZES do
		sizeIndex[s.id] = i
	end
	local flagIndex: { [string]: number } = {}
	for i, f in config.FLAGS do
		flagIndex[f.id] = i
	end
	local nSizes = #config.SIZES

	-- P(size ≥ index i) for i = 1..#SIZES (tails[1] = 1).
	local function sizeTails(x: number): { number }
		local anchors = config.SIZE_ANCHORS
		local lo, hi, t = anchors[1], anchors[1], 0
		if x >= anchors[#anchors].x then
			lo, hi = anchors[#anchors], anchors[#anchors]
		elseif x > anchors[1].x then
			for i = 1, #anchors - 1 do
				if x <= anchors[i + 1].x then
					lo, hi = anchors[i], anchors[i + 1]
					t = (x - lo.x) / (hi.x - lo.x)
					break
				end
			end
		end
		local tails = table.create(nSizes, 1)
		for i = 2, nSizes do
			local a, b = lo.tails[i - 1], hi.tails[i - 1]
			local p = math.exp(math.log(a) + (math.log(b) - math.log(a)) * t)
			tails[i] = math.min(tails[i - 1], p)
		end
		return tails
	end
	api.sizeTails = sizeTails

	local function mutationChance(x: number): number
		local anchors = config.MUTATION_ANCHORS
		if x <= anchors[1].x then
			return anchors[1].p
		end
		for i = 1, #anchors - 1 do
			local a, b = anchors[i], anchors[i + 1]
			if x <= b.x then
				return a.p + (b.p - a.p) * (x - a.x) / (b.x - a.x)
			end
		end
		return anchors[#anchors].p
	end
	api.mutationChance = mutationChance

	function api.sizeIndex(id: string): number?
		return sizeIndex[id]
	end

	-- Exact chances at dice luck x (or the Lucky Snipe tables).
	function api.chances(x: number, lucky: boolean?): Chances
		local sizes = table.create(nSizes, 0)
		local flags = table.create(#config.FLAGS, 0)
		local none = 0
		if lucky then
			for i, s in config.SIZES do
				sizes[i] = config.LUCKY.SIZES[s.id] or 0
			end
			for i, f in config.FLAGS do
				flags[i] = config.LUCKY.FLAGS[f.id] or 0
			end
		else
			local tails = sizeTails(x)
			for i = 1, nSizes do
				sizes[i] = tails[i] - (tails[i + 1] or 0)
			end
			local any = mutationChance(x)
			for i, f in config.FLAGS do
				flags[i] = any * f.share
			end
			none = 1 - any
		end
		return { sizes = sizes, flags = flags, none = none }
	end

	-- Average chances over every outcome of a set of dice. `dice` lists, per die, its possible
	-- values (all equally likely), e.g. { {3,4,5,6,7}, {2,3,4,5,6} } for 1 Gold + 1 Normal.
	-- Equal products are merged first, so even 16 dice enumerate quickly.
	function api.average(dice: { { number } }): Chances
		local dist: { [number]: number } = { [1] = 1 }
		for _, values in dice do
			local nextDist: { [number]: number } = {}
			local w = 1 / #values
			for luck, p in dist do
				for _, v in values do
					local key = luck * v
					nextDist[key] = (nextDist[key] or 0) + p * w
				end
			end
			dist = nextDist
		end
		local out: Chances = { sizes = table.create(nSizes, 0), flags = table.create(#config.FLAGS, 0), none = 0 }
		for luck, p in dist do
			local c = api.chances(Traits.luckX(luck))
			for i, v in c.sizes do
				out.sizes[i] += v * p
			end
			for i, v in c.flags do
				out.flags[i] += v * p
			end
			out.none += c.none * p
		end
		return out
	end

	local function pick(u: number, weights: { number }): number
		local acc = 0
		for i, w in weights do
			acc += w
			if u < acc then
				return i
			end
		end
		-- float rounding: fall back to the last non-zero entry
		for i = #weights, 1, -1 do
			if weights[i] > 0 then
				return i
			end
		end
		return 1
	end

	-- `luck` = the dice product (Dice.roll().luck); `lucky` = a Lucky Snipe charge was used.
	function api.roll(rng: () -> number, luck: number?, lucky: boolean?): TraitRoll
		local c = api.chances(Traits.luckX(luck or 1), lucky)
		local size = config.SIZES[pick(rng(), c.sizes)].id
		local flags = {}
		local u = rng()
		if u >= c.none then
			local f = config.FLAGS[pick(u - c.none, c.flags)]
			flags[f.id] = true
		end
		return { size = size, flags = flags }
	end

	-- Probability, under the fixed comparison profile (late biome, starter rod's average dice,
	-- carrot, no guarantee), of an equal-or-higher grade, at least this size and this mutation
	-- or a rarer one.
	function api.benchmark(grade: number, size: string, flags: { [string]: boolean }): number
		local row = config.GRADE_ODDS[config.VARIANT_PROFILE_ODDS_ROW]
		local gradeTail = 0
		for g = grade, #row do
			gradeTail += row[g]
		end
		local idx = sizeIndex[size]
		assert(idx, "unknown size " .. size)
		local x = config.VARIANT_PROFILE_X
		local p = (gradeTail / 1000) * sizeTails(x)[idx]
		local best = 0
		for id, on in flags do
			if on then
				local fi = flagIndex[id]
				assert(fi, "unknown mutation " .. id)
				best = math.max(best, fi)
			end
		end
		if best > 0 then
			local share = 0
			for i = best, #config.FLAGS do
				share += config.FLAGS[i].share
			end
			p *= mutationChance(x) * share
		end
		return p
	end

	function api.variantBadge(grade: number, size: string, flags: { [string]: boolean }): string
		local p = api.benchmark(grade, size, flags)
		for _, badge in config.VARIANT_BADGES do
			-- p ≤ 1/atMost, compared without dividing (tiny tolerance for float products)
			if p * badge.atMost <= 1 + 1e-9 then
				return badge.name
			end
		end
		return config.VARIANT_DEFAULT
	end

	return api
end

return Traits
