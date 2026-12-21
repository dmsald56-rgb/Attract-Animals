--!strict
-- Income: a resident's cash per second (V6 §7 "Cash payout", §8). Pure; BigNum and the quality
-- config are passed in. species base × grade × size × Shiny (if any) × each distinct material,
-- every factor in integer hundredths, rounded down once at the end. Range payouts never use this.

export type Deps = {
	BigNum: any,
	Quality: { GRADE_CASH: { number }, SIZES: { { id: string, cash: number } }, FLAGS: { { id: string, cash: number } } },
}

local Income = {}

function Income.new(deps: Deps)
	local BigNum = deps.BigNum
	local Q = deps.Quality
	local sizeCash: { [string]: number } = {}
	for _, s in Q.SIZES do
		sizeCash[s.id] = s.cash
	end

	local api = {}

	-- baseCash: canonical decimal string (whole cash/s). Returns a canonical decimal string.
	function api.rate(baseCash: string, grade: number, size: string, flags: { [string]: boolean }): string
		local gradeCash = Q.GRADE_CASH[grade]
		assert(gradeCash, "unknown grade")
		assert(sizeCash[size], "unknown size " .. size)
		local value = BigNum.mulSmall(baseCash, gradeCash)
		value = BigNum.mulSmall(value, sizeCash[size])
		local factors = 2
		for _, f in Q.FLAGS do -- fixed order; each flag at most once
			if flags[f.id] then
				value = BigNum.mulSmall(value, f.cash)
				factors += 1
			end
		end
		for _ = 1, factors do
			value = BigNum.divSmall(value, 100) -- floor(floor(x/a)/b) = floor(x/(ab)): one rounding
		end
		return value
	end

	-- Sum of rates for placed residents.
	function api.total(rates: { string }): string
		local sum = "0"
		for _, r in rates do
			sum = BigNum.add(sum, r)
		end
		return sum
	end

	return api
end

return Income
