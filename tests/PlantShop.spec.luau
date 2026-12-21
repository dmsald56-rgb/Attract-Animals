--!strict
return function(t: any, M: any)
	local B = M.BigNum
	local R = M.RangeCurve.new({ BigNum = B, Biomes = M.Biomes, Gear = M.Gear, Economy = M.Economy })
	local P = M.PlantShop.new({ BigNum = B, NumberFormat = M.NumberFormat, Gear = M.Gear, Species = M.Species, Biomes = M.Biomes, RangeCurve = R })
	local Crops = M.Crops.new({ bait = M.Gear.bait, bedCount = 6 })
	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end

	t.test("buying a plant spends cash and grants a placeable plant (bait not yet unlocked)", function()
		local p = profile()
		p.cash = "300"
		t.ok(P.buy(p, "strawberry"))
		t.eq(p.cash, "50")
		t.eq(p.crops.owned.strawberry, 1)
		t.eq(p.crops.baitUnlocked.strawberry, nil, "purchase ≠ unlock")
		t.ok(Crops.plant(p.crops, 1, "strawberry"))
		t.eq(p.crops.baitUnlocked.strawberry, true, "first placement unlocks the bait")
		t.eq(Crops.equippedTier(p.crops), 2)
	end)

	t.test("refusals spend nothing", function()
		local p = profile()
		p.cash = "100"
		t.eq(select(2, P.buy(p, "strawberry")), "You need $250 for the Strawberry")
		t.eq(select(2, P.buy(p, "carrot")), "The Carrot is free - you already have it")
		t.eq(select(2, P.buy(p, "rock")), "Unknown plant")
		t.eq(select(2, P.buy(p, 2)), "Unknown plant")
		t.eq(p.cash, "100")
	end)

	t.test("cards keep owned, planted, unlocked and equipped apart and name a new animal", function()
		local p = profile()
		Crops.grant(p.crops, "carrot")
		Crops.plant(p.crops, 1, "carrot")
		p.cash = "250"
		local cards = P.cards(p)
		t.eq(#cards, 15)
		t.eq(cards[1].id, "carrot")
		t.eq(cards[1].planted, 1)
		t.ok(cards[1].unlocked and cards[1].equipped)
		t.eq(cards[1].state, "free")
		t.eq(cards[2].state, "buy")
		t.ok(cards[2].affordable)
		t.eq(cards[2].example, "Sheep (Meadow)")
		t.ok(not cards[3].affordable)
	end)
end
