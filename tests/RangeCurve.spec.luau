--!strict
return function(t: any, M: any)
	local B = M.BigNum
	local R = M.RangeCurve.new({ BigNum = B, Biomes = M.Biomes, Gear = M.Gear, Economy = M.Economy })
	local list = M.Biomes.list

	t.test("bands open exactly at their gates", function()
		t.eq(R.bandFor("0"), 1)
		t.eq(R.bandFor("119"), 1)
		t.eq(R.bandFor("120"), 2)
		for i = 2, #list do
			t.eq(R.bandFor(list[i].entry), i, list[i].name)
			t.eq(R.bandFor((B.sub(list[i].entry, "1"))), i - 1, "one below " .. list[i].name)
		end
	end)

	t.test("first Meadow catch on the starter rod gives 20 Range; 6 catches reach Woodland", function()
		t.eq(R.catchGain(1, 1), "20")
		local range = "0"
		for _ = 1, 6 do
			range = R.apply(range, R.catchGain(R.bandFor(range), 1))
		end
		t.eq(R.bandFor(range), 2)
	end)

	t.test("gear factor stays between 0.75 and 1.25 of the reference gain", function()
		for band = 1, 14 do
			local ref = list[band].refRod
			local base = R.catchGain(band, ref)
			local hi = R.catchGain(band, 16)
			local lo = R.catchGain(band, 1)
			-- compare hi ≤ 1.25 × base + 1 and lo ≥ 0.75 × base − 1 with integers
			t.ok(B.compare(B.mulSmall(hi, 4), B.add(B.mulSmall(base, 5), "4")) <= 0, "hi band " .. band)
			t.ok(B.compare(B.add(B.mulSmall(lo, 4), "4"), B.mulSmall(base, 3)) >= 0, "lo band " .. band)
		end
	end)

	t.test("station training at reference gear is ~25% slower than catching", function()
		t.eq(R.trainGain(1, 1, 1), "2") -- ceil(120 / 75)
		-- Galaxy at reference gear: D / (75 × 35)
		local D = B.sub(list[15].entry, list[14].entry)
		t.eq(R.trainGain(14, 16, 12), B.ceilDivSmall(D, 75 * 35))
		t.eq(R.catchGain(14, 16), B.ceilDivSmall(D, 6 * 35))
	end)

	t.test("Celestial pays on Galaxy's row and Range caps at 1No", function()
		t.eq(R.catchGain(15, 16), R.catchGain(14, 16))
		local cap = M.Biomes.RANGE_CAP
		local r, atCap = R.apply((B.sub(cap, "5")), "100")
		t.eq(r, cap)
		t.ok(atCap)
		local gate = R.nextGate(cap)
		t.eq(gate, nil)
		local nextBiome, remaining = R.nextGate("100")
		t.eq(nextBiome.id, "woodland")
		t.eq(remaining, "20")
	end)

	local function simulate(rodFor: (number) -> number): number
		local range, catches = "0", 0
		while R.bandFor(range) < 15 do
			local band = R.bandFor(range)
			range = R.apply(range, R.catchGain(band, rodFor(band)))
			catches += 1
			assert(catches < 5000, "runaway")
		end
		return catches
	end

	t.test("pacing: reference route ≈ 1,134 catches; starter rod ≈ 1,494", function()
		local ref = simulate(function(band)
			return list[band].refRod
		end)
		t.ok(ref <= 1134 and ref >= 1120, "reference route took " .. ref)
		local starter = simulate(function()
			return 1
		end)
		t.ok(math.abs(starter - 1494) <= 15, "starter route took " .. starter)
	end)
end
