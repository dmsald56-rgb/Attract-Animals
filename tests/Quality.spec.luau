--!strict
return function(t: any, M: any)
	local Q = M.Quality.new(M.QualityConfig)
	local C = M.QualityConfig

	local function fixed(values: { number })
		local i = 0
		return function()
			i += 1
			return values[((i - 1) % #values) + 1]
		end
	end
	local fresh = { lifetimeCatches = 0, hadLegendary = false, divineStreak = 0 }

	t.test("every odds row sums to 100%", function()
		for row, odds in C.GRADE_ODDS do
			local sum = 0
			for _, p in odds do
				sum += p
			end
			t.eq(sum, 1000, "row " .. row)
		end
	end)

	t.test("bait moves (b−1)% of each grade up one, Divine is the ceiling", function()
		local bumped = Q.drawOdds(1, 11)
		t.ok(math.abs(bumped[1] - 0.288) < 1e-12)
		t.ok(math.abs(bumped[8] - (0.005 + 0.015 * 0.1)) < 1e-12)
		local sum = 0
		for _, p in bumped do
			sum += p
		end
		t.ok(math.abs(sum - 1) < 1e-12)
	end)

	t.test("no luck keeps the table; luck raises every rare tail and keeps them ordered", function()
		local plain = Q.tails(1, 1, 1)
		t.ok(math.abs(plain[8] - 0.005) < 1e-12)
		t.ok(math.abs(plain[5] - 0.14) < 1e-12)
		local lucky = Q.tails(1, 1, M.Dice.effective(210))
		t.ok(lucky[5] > plain[5] and lucky[8] > plain[8])
		for g = 2, #lucky do
			t.ok(lucky[g] <= lucky[g - 1], "tail " .. g)
		end
		t.ok(math.abs(Q.chanceAtLeast(3, 1, 3, 8) - (1 - 0.96 ^ 3)) < 1e-12)
	end)

	t.test("a roll picks the grade from one random number", function()
		local r = Q.roll(fixed({ 0.0 }), { oddsRow = 1, baitTier = 1, effective = 1, divineEligible = false }, fresh)
		t.eq(r.grade, 8, "u = 0 lands in the rarest tail")
		local c = Q.roll(fixed({ 0.9999 }), { oddsRow = 1, baitTier = 1, effective = 1, divineEligible = false }, fresh)
		t.eq(c.grade, 1)
		t.eq(c.state.lifetimeCatches, 1)
	end)

	t.test("first Legendary-or-better is guaranteed on the 6th catch", function()
		local state = fresh
		local commons = fixed({ 0.9999 })
		for i = 1, 5 do
			local r = Q.roll(commons, { oddsRow = 1, baitTier = 1, effective = 1, divineEligible = false }, state)
			t.eq(r.grade, 1, "catch " .. i)
			state = r.state
		end
		local sixth = Q.roll(commons, { oddsRow = 1, baitTier = 1, effective = 1, divineEligible = false }, state)
		t.eq(sixth.grade, C.LEGENDARY_GRADE)
		t.eq(sixth.guaranteed, "legendary")
	end)

	t.test("Divine on the 12th consecutive eligible catch, then the streak resets", function()
		local state = { lifetimeCatches = 20, hadLegendary = true, divineStreak = 0 }
		local commons = fixed({ 0.9999 })
		for i = 1, 11 do
			local r = Q.roll(commons, { oddsRow = 3, baitTier = 1, effective = 1, divineEligible = true }, state)
			t.eq(r.grade, 1, "catch " .. i)
			state = r.state
		end
		local r = Q.roll(commons, { oddsRow = 3, baitTier = 1, effective = 1, divineEligible = true }, state)
		t.eq(r.grade, 8)
		t.eq(r.guaranteed, "divine")
		t.eq(r.state.divineStreak, 0)
	end)

	t.test("catches before Enchanted Forest do not count toward the Divine streak", function()
		local state = { lifetimeCatches = 20, hadLegendary = true, divineStreak = 4 }
		local r = Q.roll(fixed({ 0.9999 }), { oddsRow = 1, baitTier = 1, effective = 1, divineEligible = false }, state)
		t.eq(r.state.divineStreak, 4)
	end)
end
