--!strict
return function(t: any, M: any)
	local B = M.BigNum
	local R = M.RangeCurve.new({ BigNum = B, Biomes = M.Biomes, Gear = M.Gear, Economy = M.Economy })
	local T = M.Training.new({ BigNum = B, NumberFormat = M.NumberFormat, RangeCurve = R, Gear = M.Gear, Biomes = M.Biomes })
	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end

	t.test("Meadow at reference gear: +2 Range per tick (ceil 120/75)", function()
		local p = profile()
		t.eq(p.station, 1)
		t.eq(T.gainPerTick(p), "2")
		local s = T.start(0)
		t.deepEq({ T.settle(s, p, 0.9) }, { "0", 0 })
		t.deepEq({ T.settle(s, p, 1.0) }, { "2", 1 })
		t.eq(p.range, "2")
		t.deepEq({ T.settle(s, p, 3.5) }, { "4", 2 })
		t.eq(p.range, "6")
	end)

	t.test("elapsed time is bounded per settlement (no burst after a hitch)", function()
		local p = profile()
		local s = T.start(0)
		local gained, ticks = T.settle(s, p, 1000)
		t.eq(ticks, 3) -- Training.MAX_TICKS
		t.eq(gained, "6")
		t.deepEq({ T.settle(s, p, 1000.5) }, { "0", 0 }, "the timer caught up")
	end)

	t.test("a better station trains faster and costs earned cash", function()
		local p = profile()
		p.cash = "600"
		local okBuy, why = T.buyStation(p, 2)
		t.ok(okBuy, why)
		t.eq(p.cash, "100")
		t.eq(p.station, 2)
		-- V6 keeps the gear factor within 0.75–1.25; in Meadow ceilings hide it, so compare late.
		local late = profile()
		late.range = M.Biomes.list[10].entry
		local base = T.gainPerTick(late)
		late.station = 2
		t.ok(B.compare(T.gainPerTick(late), base) > 0, "station 2 trains faster than Wooden")
		t.eq(select(2, T.buyStation(p, 2)), "You already have a Stone station or better")
		t.eq(select(2, T.buyStation(p, 3)), "You need $2.5K for the Copper station")
		t.eq(select(2, T.buyStation(p, 13)), "Unknown station")
		t.eq(p.cash, "100")
	end)

	t.test("one player's training only touches their own profile", function()
		local a, b = profile(), profile()
		local s = T.start(0)
		T.settle(s, a, 2)
		t.eq(a.range, "4")
		t.eq(b.range, "0")
	end)

	t.test("info shows gain, station, next biome and progress", function()
		local p = profile()
		p.range = "60"
		local info = T.info(p)
		t.eq(info.gain, "2")
		t.eq(info.stationName, "Wooden")
		t.eq(info.nextBiome, "Woodland")
		t.eq(info.remaining, "60")
		t.ok(math.abs(info.progress - 0.5) < 1e-9)
		t.eq(info.nextStation.name, "Stone")
		p.station = 99
		T.sanitize(p)
		t.eq(p.station, 1)
	end)
end
