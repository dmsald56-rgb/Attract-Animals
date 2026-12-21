--!strict
-- Wander legs, the cast state machine and catch commits.
return function(t: any, M: any)
	local W, F, cfg = M.Wander, M.CastFlow, M.WildlifeConfig
	local B = M.BigNum

	local function seq(values: { number })
		local i = 0
		return function()
			i += 1
			return values[((i - 1) % #values) + 1]
		end
	end

	t.test("wander legs stay inside the area and interpolate", function()
		local area = { minX = 0, maxX = 20, minZ = 0, maxZ = 20 }
		local rng = seq({ 0.1, 0.9, 0.5, 0.3, 0.7 })
		local x, z = 10, 10
		for i = 1, 50 do
			local leg = W.nextLeg(rng, x, z, area, i * 10, cfg)
			t.ok(leg.toX >= 0 and leg.toX <= 20 and leg.toZ >= 0 and leg.toZ <= 20, "leg " .. i)
			t.ok(leg.nextAt >= leg.start + leg.duration)
			local mx, mz = W.position(leg, leg.start + leg.duration / 2)
			t.ok(math.abs(mx - (leg.fromX + leg.toX) / 2) < 1e-9 and math.abs(mz - (leg.fromZ + leg.toZ) / 2) < 1e-9)
			x, z = W.position(leg, leg.nextAt)
			t.eq(x, leg.toX)
		end
		local held = W.hold(3, 4, 100)
		t.deepEq({ W.position(held, 1e9) }, { 3, 4 })
	end)

	t.test("burrow legs: walk toward a point, arrive, pick the nearest burrow", function()
		local leg = W.toward(0, 0, 30, 40, 100, 5, 2)
		t.eq(leg.duration, 10)
		t.eq(leg.nextAt, 112)
		t.ok(not W.arrived(leg, 109.9))
		t.ok(W.arrived(leg, 110))
		t.deepEq({ W.position(leg, 105) }, { 15, 20 })
		local dens = { { -45, 30 }, { 45, 30 }, { -45, 90 } }
		t.eq(W.nearest(dens, 20, 35), 2)
		t.eq(W.nearest(dens, -30, 80), 3)
	end)

	t.test("crossing route: every waypoint inside the band, further across each step", function()
		local area = { minX = -40, maxX = 40, minZ = 100, maxZ = 160 }
		for _, dir in { { -52, 52 }, { 52, -52 } } do
			local rng = seq({ 0.0, 0.99, 0.5, 0.2, 0.8, 0.35 })
			local route = W.crossRoute(rng, dir[1], dir[2], area, cfg.CROSS_STEPS)
			t.eq(#route, cfg.CROSS_STEPS)
			local last = dir[1]
			for i, p in route do
				t.ok(p[1] >= area.minX and p[1] <= area.maxX and p[2] >= area.minZ and p[2] <= area.maxZ, "inside " .. i)
				t.ok(if dir[2] > dir[1] then p[1] > last else p[1] < last, "progresses " .. i)
				last = p[1]
			end
		end
	end)

		t.test("feeding region: above the animal, within radius and height", function()
		t.ok(F.inRegion(0, 4, 0, 0, 0, 0, cfg))
		t.ok(F.inRegion(3, 2, -2, 0, 0, 0, cfg))
		t.ok(not F.inRegion(cfg.FEED_RADIUS + 1, 4, 0, 0, 0, 0, cfg), "too far sideways")
		t.ok(not F.inRegion(0, 0.5, 0, 0, 0, 0, cfg), "too low")
		t.ok(not F.inRegion(0, 12, 0, 0, 0, 0, cfg), "too high")
	end)

	t.test("aiming → noticed → bite → commit when the lure stays", function()
		local c = F.new(0)
		t.eq(F.step(c, true, 0, cfg), nil)
		t.eq(F.step(c, true, cfg.INTEREST_AFTER, cfg), "noticed")
		t.eq(c.state, "interested")
		local now = cfg.INTEREST_AFTER
		t.eq(F.step(c, true, now + cfg.BITE_AFTER - 0.01, cfg), nil)
		t.eq(F.step(c, true, now + cfg.BITE_AFTER, cfg), "bite")
		now += cfg.BITE_AFTER
		t.eq(F.step(c, false, now + cfg.EAT_TIME / 2, cfg), nil, "eating ignores the lure")
		t.eq(F.step(c, false, now + cfg.EAT_TIME, cfg), "commit")
		t.eq(c.state, "done")
	end)

	t.test("leaving the region resets aiming; a long absence loses interest", function()
		local c = F.new(0)
		F.step(c, true, 0, cfg)
		F.step(c, false, 0.2, cfg)
		t.eq(F.step(c, true, 0.3, cfg), nil, "timer restarted")
		t.eq(F.step(c, true, 0.3 + cfg.INTEREST_AFTER + 1e-6, cfg), "noticed")
		local now = 0.3 + cfg.INTEREST_AFTER + 1e-6
		F.step(c, false, now + 0.1, cfg)
		t.eq(F.step(c, false, now + 0.1 + cfg.LOSE_AFTER, cfg), "lost")
		t.eq(c.state, "aiming")
	end)

	-- Catch commits ---------------------------------------------------------------
	local Q = M.Quality.new(M.QualityConfig)
	local Tr = M.Traits.new(M.QualityConfig)
	local R = M.RangeCurve.new({ BigNum = B, Biomes = M.Biomes, Gear = M.Gear, Economy = M.Economy })
	local C = M.Catch.new({
		BigNum = B,
		NumberFormat = M.NumberFormat,
		Quality = Q,
		Traits = Tr,
		RangeCurve = R,
		Dice = M.Dice,
		Biomes = M.Biomes,
		Species = M.Species,
		Gear = M.Gear,
		Economy = M.Economy,
		Wildlife = cfg,
	})
	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end

	t.test("eligibility names every missing condition", function()
		t.ok(C.eligibility("chick", 1, 1))
		local ok, why = C.eligibility("fox", 1, 1)
		t.eq(ok, false)
		t.eq(why, "Woodland · 120 Range")
		local _, both = C.eligibility("raccoon", 1, 1)
		t.eq(both, "Woodland · 120 Range  ·  Strawberry bait · tier 2")
		t.eq(select(2, C.eligibility("sheep", 1, 1)), "Strawberry bait · tier 2")
		t.ok(C.eligibility("sheep", 1, 2), "higher bait meets every lower minimum")
		t.eq(C.eligibility("frog", 15, 15), false, "untuned species")
	end)

	t.test("first catch: $100 (25 + 75 discovery) and 20 Range; repeat pays 25", function()
		local p = profile()
		local rec, state = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 10)
		local ok, reason, res = C.apply(p, "txn-1", rec, state)
		t.ok(ok, reason)
		t.eq(res.animalId, "A1")
		t.ok(res.firstDiscovery)
		t.eq(p.cash, "100")
		t.eq(p.range, "20")
		t.eq(p.animals.A1.species, "chick")
		t.eq(p.animals.A1.placed, false)
		t.eq(p.guarantee.lifetimeCatches, 1)
		local rec2, state2 = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 11)
		local _, _, res2 = C.apply(p, "txn-2", rec2, state2)
		t.eq(res2.firstDiscovery, false)
		t.eq(p.cash, "125")
		t.eq(p.range, "40")
	end)

	t.test("a Lucky Snipe charge forces the lucky tables and is used up on commit", function()
		local p = profile()
		p.luckySnipes = 1
		local rec, state = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 10)
		t.eq(rec.lucky, true)
		t.eq(rec.size, "huge")
		t.deepEq(rec.flags, { gold = true })
		t.ok(C.apply(p, "lucky-1", rec, state))
		t.eq(p.luckySnipes, 0)
		t.ok(C.apply(p, "lucky-1", rec, state), "repeat is safe")
		t.eq(p.luckySnipes, 0, "a repeated transaction never spends twice")
		local rec2 = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 11)
		t.eq(rec2.lucky, nil)
	end)

	t.test("first catch ever is at least 1 in 50 on the benchmark; later catches are not forced", function()
		local CQ = M.Catch.new({
			BigNum = B,
			NumberFormat = M.NumberFormat,
			Quality = Q,
			Traits = Tr,
			RangeCurve = R,
			Dice = M.Dice,
			Biomes = M.Biomes,
			Species = M.Species,
			Gear = M.Gear,
			Economy = M.Economy,
			Wildlife = cfg,
			QualityConfig = M.QualityConfig,
		})
		local limit = 1 / M.QualityConfig.FIRST_CATCH_ONE_IN
		local forcedLater = 0
		for seed = 1, 25 do
			local state = seed * 7919
			local function lcg(): number
				state = (state * 1103515245 + 12345) % 2147483648
				return state / 2147483648
			end
			local p = profile()
			local rec, st = CQ.roll(lcg, p, "chick", 1, 1, seed)
			t.ok(Tr.benchmark(rec.grade, rec.size, rec.flags) <= limit, "seed " .. seed)
			t.ok(CQ.apply(p, "f" .. seed, rec, st))
			local rec2 = CQ.roll(lcg, p, "chick", 1, 1, seed + 1)
			if Tr.benchmark(rec2.grade, rec2.size, rec2.flags) <= limit then
				forcedLater += 1
			end
		end
		t.ok(forcedLater < 15, "second catches use the normal odds")
	end)

	t.test("two distinct + two repeat catches = $250 (V6 first-session budget)", function()
		local p = profile()
		for i, sp in { "chick", "rabbit", "chick", "rabbit" } do
			local rec, st = C.roll(seq({ 0.0 }), p, sp, 1, 1, i)
			t.ok(C.apply(p, "t" .. i, rec, st))
		end
		t.eq(p.cash, "250")
	end)

	t.test("a repeated transaction grants once", function()
		local p = profile()
		local rec, st = C.roll(seq({ 0.0 }), p, "rabbit", 1, 1, 0)
		C.apply(p, "same", rec, st)
		local ok, _, res = C.apply(p, "same", rec, st)
		t.ok(ok)
		t.ok(res.duplicate)
		t.eq(res.animalId, "A1")
		t.eq(p.cash, "100")
		t.eq(p.nextAnimalId, 2)
	end)

	t.test("a full bag refuses the catch", function()
		local p = profile()
		for i = 1, cfg.BAG_MAX do
			p.animals["X" .. i] = { species = "chick", placed = false }
		end
		t.ok(C.bagFull(p))
		local rec, st = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 0)
		local ok, reason = C.apply(p, "t", rec, st)
		t.eq(ok, false)
		t.eq(reason, "Your bag is full")
		t.eq(p.cash, "0")
		p.animals.X1.placed = true -- a placed resident frees a bag slot
		t.ok(not C.bagFull(p))
	end)

	t.test("six catches on the starter rod reach Woodland", function()
		local p = profile()
		for i = 1, 6 do
			local rec, st = C.roll(seq({ 0.0 }), p, "rabbit", 1, 1, i)
			C.apply(p, "r" .. i, rec, st)
		end
		t.eq(C.highestBand(p), 2)
		t.ok(C.eligibility("fox", C.highestBand(p), 1))
	end)

	t.test("rarity is fixed per species; only size and mutation vary (owner, 2026-12-02)", function()
		t.eq(M.Species.byId.chick.rarity, 1, "Chick is Common")
		t.eq(M.Species.byId.cow.rarity, 2, "Cow is Uncommon")
		for _, s in M.Species.list do
			t.ok(s.rarity == 1 or s.rarity == 2, s.id)
		end
		local p = profile()
		p.guarantee.lifetimeCatches = 10
		local sizes = {}
		for seed = 1, 40 do
			local state = seed * 104729
			local function lcg(): number
				state = (state * 1103515245 + 12345) % 2147483648
				return state / 2147483648
			end
			local rec, st = C.roll(lcg, p, "chick", 8, 1, seed)
			t.eq(rec.grade, 1, "seed " .. seed)
			t.eq(st.lifetimeCatches, 11)
			sizes[rec.size] = true
		end
		local kinds = 0
		for _ in sizes do
			kinds += 1
		end
		t.ok(kinds >= 2, "sizes still vary")
	end)
	t.test("THROW! multiplier scales the luck used for size and mutation (D-052)", function()
		local p = profile()
		p.guarantee = { lifetimeCatches = 5, hadLegendary = false, divineStreak = 0 } -- past the first-catch redraw
		local base = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 10) -- white die rolls 2 → luck 2
		local perfect = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 10, 2)
		local poor = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 10, 0.5)
		local none = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 10, nil)
		t.eq(base.luck, 2)
		t.eq(perfect.luck, 4)
		t.eq(poor.luck, 1)
		t.eq(none.luck, 2)
		t.eq(C.roll(seq({ 0.0 }), p, "chick", 1, 1, 10, -3).luck, 2, "bad multipliers are ignored")
	end)
	t.test("C2: a committed catch stays unseen until acknowledged; repeats don't add twice", function()
		local p = profile()
		local rec, state = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 10)
		local _, _, res = C.apply(p, "txn-u1", rec, state)
		t.deepEq(p.unseen, { res.animalId })
		C.apply(p, "txn-u1", rec, state) -- repeated transaction
		t.eq(#p.unseen, 1)
		t.eq(C.ack(p, "A99"), 0)
		t.eq(C.ack(p, res.animalId), 1)
		t.deepEq(p.unseen, {})
		for i = 1, 12 do
			local r, st = C.roll(seq({ 0.0 }), p, "chick", 1, 1, 100 + i)
			C.apply(p, "txn-many-" .. i, r, st)
		end
		t.eq(#p.unseen, 10, "only the last 10 are kept")
		t.eq(C.ack(p, "all"), 10)
		t.eq(#p.unseen, 0)
	end)
end
