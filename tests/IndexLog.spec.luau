--!strict
return function(t: any, M: any)
	local traits = M.Traits.new(M.QualityConfig)
	local L = M.IndexLog.new({ Traits = traits, Sizes = M.QualityConfig.SIZES, Flags = M.QualityConfig.FLAGS })
	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end
	local function rec(species: string, size: string?, flag: string?, grade: number?)
		return { species = species, grade = grade or 1, size = size or "normal", flags = if flag then { [flag] = true } else {}, rod = 1, bait = 1, caughtAt = 0, placed = false, favorite = false }
	end

	t.test("records count, sizes and mutations found; first discovery is NEW", function()
		local p = profile()
		L.record(p, rec("chick"), true)
		L.record(p, rec("chick", "big", "gold"), false)
		local e = p.indexLog.chick
		t.eq(e.n, 2)
		t.eq(e.s.normal, true)
		t.eq(e.s.big, true)
		t.eq(e.f.gold, true)
		t.eq(e.nw, true)
		t.eq(L.newCount(p), 1)
		t.eq(L.variantsFound(p), 3)
		t.eq(L.variantsPerSpecies(), 11)
	end)

	t.test("best catch is the rarest by the collection benchmark", function()
		local p = profile()
		L.record(p, rec("fox", "huge", "gold"))
		local best = p.indexLog.fox.b
		t.eq(best.sz, "huge")
		t.eq(best.f, "gold")
		L.record(p, rec("fox", "big")) -- commoner: best stays
		t.eq(p.indexLog.fox.b.sz, "huge")
		L.record(p, rec("fox", "colossal", "rainbow")) -- rarer: replaces
		t.eq(p.indexLog.fox.b.sz, "colossal")
		t.ok(p.indexLog.fox.b.o > best.o)
	end)

	t.test("viewing an area clears NEW; backfill adds no NEW stickers", function()
		local p = profile()
		L.record(p, rec("chick"), true)
		L.record(p, rec("fox"), true)
		t.eq(L.markViewed(p, { "chick", "rabbit" }), 1)
		t.eq(L.newCount(p), 1)
		local q = profile()
		q.animals.A1 = rec("cow", "large")
		q.animals.A2 = rec("cow", nil, "silver")
		L.backfill(q)
		t.eq(q.indexLog.cow.n, 2)
		t.eq(q.indexLog.cow.s.large, true)
		t.eq(q.indexLog.cow.f.silver, true)
		t.eq(L.newCount(q), 0)
	end)

	t.test("a committed catch updates the log through Catch.apply (NEW only on first discovery)", function()
		local deps = {
			BigNum = M.BigNum, NumberFormat = M.NumberFormat, Quality = M.Quality.new(M.QualityConfig), Traits = traits,
			RangeCurve = M.RangeCurve.new({ BigNum = M.BigNum, Biomes = M.Biomes, Gear = M.Gear, Economy = M.Economy }),
			Dice = M.Dice, Biomes = M.Biomes, Species = M.Species, Gear = M.Gear, Economy = M.Economy, Wildlife = M.WildlifeConfig,
			IndexLog = L,
		}
		local C = M.Catch.new(deps)
		local p = profile()
		t.ok((C.apply(p, "t1", rec("chick"), p.guarantee)))
		t.ok((C.apply(p, "t2", rec("chick", "big"), p.guarantee)))
		t.ok((C.apply(p, "t2", rec("chick", "big"), p.guarantee)), "repeat txn")
		t.eq(p.indexLog.chick.n, 2, "a repeated transaction doesn't count twice")
		t.eq(p.indexLog.chick.nw, true)
	end)
end
