--!strict
return function(t: any, M: any)
	local B = M.BigNum
	local Income = M.Income.new({ BigNum = B, Quality = M.QualityConfig })
	local H = M.Habitat.new({ BigNum = B, Income = Income, Species = M.Species, Wildlife = M.WildlifeConfig, Economy = M.Economy })
	local S = M.Sell.new({ BigNum = B, Habitat = H, Economy = M.Economy })

	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end
	local function add(p: any, id: string, species: string, opts: any?)
		local o = opts or {}
		p.animals[id] = {
			species = species,
			grade = o.grade or 1,
			size = o.size or "normal",
			flags = o.flags or {},
			placed = o.placed == true,
			favorite = o.favorite == true,
		}
	end

	t.test("price is 60 s of income, at least $5", function()
		local p = profile()
		add(p, "A1", "chick") -- $2/s
		t.eq(S.priceOf(p.animals.A1), "120")
		add(p, "A2", "chick", { size = "big" }) -- ×2
		t.eq(S.priceOf(p.animals.A2), "240")
		add(p, "A3", "trilobite") -- untuned species: $0/s
		t.eq(S.priceOf(p.animals.A3), "5")
	end)

	t.test("a plain duplicate sells at once and pays; it leaves unseen too", function()
		local p = profile()
		add(p, "A1", "chick")
		add(p, "A2", "chick")
		p.unseen = { "A1" }
		local ok, why, price = S.sell(p, "A1", false)
		t.ok(ok, why)
		t.eq(price, "120")
		t.eq(p.cash, "120")
		t.eq(p.animals.A1, nil)
		t.eq(#p.unseen, 0)
		t.eq(S.sell(p, "A1", true), false, "can't sell twice")
	end)

	t.test("valuable animals need a confirmation: rarity, size, mutation, last of species", function()
		local p = profile()
		add(p, "A1", "chick")
		t.eq(S.valuable(p, "A1"), true, "last chick")
		add(p, "A2", "chick")
		t.eq(S.valuable(p, "A1"), false)
		add(p, "A3", "chick", { grade = 2 })
		add(p, "A4", "chick", { size = "large" })
		add(p, "A5", "chick", { flags = { gold = true } })
		for _, id in { "A3", "A4", "A5" } do
			t.eq(S.valuable(p, id), true, id)
			local ok, reason, price = S.sell(p, id, false)
			t.eq(ok, false)
			t.eq(reason, "confirm")
			t.ok(price ~= nil)
			t.ok(p.animals[id] ~= nil, "not sold without confirming")
		end
		t.ok((S.sell(p, "A5", true)), "sold after confirming")
		t.ok(B.compare(p.cash, "0") > 0)
	end)

	t.test("residents and favourites never sell", function()
		local p = profile()
		add(p, "A1", "chick", { placed = true })
		add(p, "A2", "chick", { favorite = true })
		add(p, "A3", "chick")
		local ok, reason = S.sell(p, "A1", true)
		t.eq(ok, false)
		t.eq(reason, "Put it back in your bag first")
		local ok2 = S.sell(p, "A2", true)
		t.eq(ok2, false)
		t.ok(S.setFavorite(p, "A2", false))
		t.ok((S.sell(p, "A2", true)))
		t.eq(S.setFavorite(p, "nope", true), false)
	end)

	t.test("sell all skips favourites, valuables, residents, the carried animal and the last of each species", function()
		local p = profile()
		add(p, "A1", "chick") -- sold
		add(p, "A2", "chick") -- sold
		add(p, "A3", "chick") -- sold too: the resident chick A4 stays
		add(p, "A4", "chick", { placed = true })
		add(p, "A5", "rabbit") -- last rabbit: kept
		add(p, "A6", "mouse", { favorite = true })
		add(p, "A7", "mouse") -- carried: kept
		add(p, "A8", "duck", { size = "big" }) -- valuable: kept
		add(p, "A9", "duck")
		add(p, "A10", "duck") -- both plain ducks sell: the BIG duck stays
		local ids, total = S.sellAllPlan(p, "A7")
		t.eq(table.concat(ids, ","), "A1,A2,A3,A9,A10")
		local count, paid = S.sellAll(p, "A7")
		t.eq(count, 5)
		t.eq(paid, total)
		t.eq(p.cash, total)
		t.ok(p.animals.A4 and p.animals.A5 and p.animals.A6 and p.animals.A7 and p.animals.A8)
		-- nothing sellable left → empty plan
		local again = S.sellAllPlan(p, "A7")
		t.eq(#again, 0)
	end)
end
