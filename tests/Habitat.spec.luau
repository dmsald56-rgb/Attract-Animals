--!strict
return function(t: any, M: any)
	local B = M.BigNum
	local Income = M.Income.new({ BigNum = B, Quality = M.QualityConfig })
	local H = M.Habitat.new({ BigNum = B, Income = Income, Species = M.Species, Wildlife = M.WildlifeConfig, Economy = M.Economy })

	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end
	local function chick(p: any, id: string, grade: number?)
		p.animals[id] = { species = "chick", grade = grade or 1, size = "normal", flags = {}, placed = false, favorite = false }
	end

	t.test("an empty habitat earns zero", function()
		local p = profile()
		H.settle(p, 0)
		t.eq(H.settle(p, 100), "0")
		t.eq(p.cash, "0")
	end)

	t.test("a placed starter chick earns $2/s", function()
		local p = profile()
		chick(p, "A1")
		t.ok(H.place(p, "A1", 0))
		t.eq(H.totalRate(p), "2")
		t.eq(H.settle(p, 10), "20")
		t.eq(p.cash, "20")
		t.eq(H.settle(p, 10.9), "0", "only whole seconds")
		t.eq(H.settle(p, 11), "2")
	end)

	t.test("storing a resident settles its earnings exactly once", function()
		local p = profile()
		chick(p, "A1")
		H.place(p, "A1", 0)
		t.ok(H.store(p, "A1", 5))
		t.eq(p.cash, "10")
		t.eq(H.settle(p, 50), "0", "stored animals earn nothing")
		t.eq(p.cash, "10")
	end)

	t.test("pen full and bag full are different messages", function()
		local p = profile()
		for i = 1, 5 do
			chick(p, "A" .. i)
		end
		for i = 1, 4 do
			t.ok(H.place(p, "A" .. i, 0))
		end
		t.eq(select(2, H.place(p, "A5", 0)), "Your pen is full (4/4)")
		for i = 1, M.WildlifeConfig.BAG_MAX do
			chick(p, "X" .. i)
		end
		t.eq(select(2, H.store(p, "A1", 0)), "Your bag is full")
		t.eq(select(2, H.place(p, "nope", 0)), "You don't have that animal")
		t.eq(select(2, H.place(p, "A1", 0)), "It's already at home")
	end)

	t.test("elapsed time per settlement is bounded", function()
		local p = profile()
		chick(p, "A1")
		H.place(p, "A1", 0)
		t.eq(H.settle(p, 100000), "240") -- 120 s × $2
	end)

	t.test("Place Best fills the pen with the highest earners and settles first", function()
		local p = profile()
		chick(p, "A1", 1) -- $2/s
		chick(p, "A2", 8) -- $8/s
		chick(p, "A3", 5) -- $3.2 → 3
		chick(p, "A4", 3) -- $2.7 → 2
		chick(p, "A5", 6) -- $4.8 → 4
		p.animals.A1.placed = true
		H.settle(p, 0)
		local moved = H.placeBest(p, 10)
		t.eq(p.cash, "20", "10 s at $2/s settled before the swap")
		t.eq(moved, 3, "A2, A3, A5 move in; A1 stays (ties keep the lower id)")
		t.eq(p.animals.A2.placed, true)
		t.eq(p.animals.A3.placed, true)
		t.eq(p.animals.A5.placed, true)
		t.eq(p.animals.A1.placed, true)
		t.eq(p.animals.A4.placed, false)
		t.eq(H.placedCount(p), 4)
		t.eq(H.placeBest(p, 10), 0, "already best: nothing moves")
	end)

	t.test("pen upgrades: +2 per purchase up to 20, priced in order, need the cash", function()
		local p = profile()
		t.eq(p.capacity, 4)
		t.eq(H.capacityPrice(p), "250")
		p.cash = "249"
		local ok, why = H.upgradeCapacity(p, 0)
		t.eq(ok, false)
		t.eq(why, "Not enough cash")
		t.eq(p.capacity, 4)
		p.cash = "1000"
		t.ok(H.upgradeCapacity(p, 0))
		t.eq(p.capacity, 6)
		t.eq(p.cash, "750")
		t.eq(H.capacityPrice(p), "800")
		p.cash = "999999999"
		local bought = 0
		while H.capacityPrice(p) do
			t.ok(H.upgradeCapacity(p, 0))
			bought += 1
		end
		t.eq(bought, 7)
		t.eq(p.capacity, 20)
		t.eq(select(2, H.upgradeCapacity(p, 0)), "Your pen is as big as it gets")
	end)
end
