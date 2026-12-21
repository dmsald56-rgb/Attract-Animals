--!strict
return function(t: any, M: any)
	local R = M.IndexRewards.new({
		BigNum = M.BigNum,
		Species = M.Species.list,
		Biomes = M.Biomes.list,
		Rods = M.Gear.rods,
		Config = M.IndexRewardsConfig,
	})
	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end
	local function discover(p: any, biomeId: string, upTo: number?)
		local n = 0
		for _, s in M.Species.list do
			if s.biome == biomeId and (upTo == nil or n < upTo) then
				p.index[s.id] = true
				n += 1
			end
		end
	end

	t.test("an area is ready only when all 12 of its species are discovered", function()
		local p = profile()
		t.eq(R.state(p, "meadow"), "open")
		discover(p, "meadow", 11)
		local found, total = R.progress(p, "meadow")
		t.eq(found, 11)
		t.eq(total, 12)
		t.eq(R.state(p, "meadow"), "open")
		t.eq(R.claim(p, "meadow"), false)
		discover(p, "meadow")
		t.eq(R.state(p, "meadow"), "ready")
		t.eq(R.readyCount(p), 1)
		t.eq(R.state(p, "woodland"), "open", "other areas unaffected")
	end)

	t.test("claiming pays once: next rod's price (Meadow → Bamboo $250), no Lucky Snipe in band 1", function()
		local p = profile()
		discover(p, "meadow")
		local ok, why, r = R.claim(p, "meadow")
		t.ok(ok, why)
		t.eq(r.cash, "250")
		t.eq(r.lucky, 0)
		t.eq(p.cash, "250")
		t.eq(p.indexClaimed.meadow, true)
		t.eq(R.state(p, "meadow"), "claimed")
		t.eq(R.readyCount(p), 0)
		local again, reason = R.claim(p, "meadow")
		t.eq(again, false)
		t.eq(reason, "Already claimed")
		t.eq(p.cash, "250", "no double pay")
	end)

	t.test("band 2+ rewards add a Lucky Snipe; every area has a reward; unknown areas refused", function()
		local p = profile()
		discover(p, "woodland")
		local ok, _, r = R.claim(p, "woodland")
		t.ok(ok)
		t.eq(r.cash, "1000") -- Woodland refRod 2 → Vine Caster $1,000
		t.eq(r.lucky, 1)
		t.eq(p.luckySnipes, 1)
		for _, b in M.Biomes.list do
			local rw = R.rewardFor(b.id)
			t.ok(rw ~= nil and M.BigNum.compare(rw.cash, "100") >= 0, b.id)
		end
		t.eq(R.claim(p, "nowhere"), false)
		t.eq(R.claim(p, "__index"), false)
	end)

	t.test("save repair keeps only { [biomeId]: true } in indexClaimed", function()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		p.indexClaimed = { meadow = true, woodland = "yes", [5] = true }
		local _, fixed, notes = M.ProfileSchema.migrate(p, 0)
		t.eq(fixed.indexClaimed.meadow, true)
		t.eq(fixed.indexClaimed.woodland, nil)
		t.ok(#notes > 0)
	end)
end
