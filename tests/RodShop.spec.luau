--!strict
return function(t: any, M: any)
	local B = M.BigNum
	local R = M.RangeCurve.new({ BigNum = B, Biomes = M.Biomes, Gear = M.Gear, Economy = M.Economy })
	local S = M.RodShop.new({ BigNum = B, NumberFormat = M.NumberFormat, Gear = M.Gear, Dice = M.Dice, RangeCurve = R })
	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end

	t.test("upgrade W → G → G+W with earned cash", function()
		local p = profile()
		p.cash = "1250"
		p.range = "1200" -- Wetlands reached: rods 1–3 are for sale
		t.ok(S.buy(p, 2))
		t.eq(p.cash, "1000")
		t.eq(p.rod.equipped, 2)
		t.deepEq(M.Dice.forTier(p.rod.equipped).faces, { "gold" })
		t.ok(S.buy(p, 3))
		t.eq(p.cash, "0")
		t.eq(p.rod.equipped, 3)
		t.deepEq(M.Dice.forTier(p.rod.equipped).faces, { "gold", "white" })
	end)

	t.test("not enough cash, already owned, unknown rods are refused without spending", function()
		local p = profile()
		p.cash = "249"
		p.range = "120"
		t.eq(select(2, S.buy(p, 2)), "You need $250 for the Bamboo Rod")
		t.eq(p.cash, "249")
		t.eq(select(2, S.buy(p, 1)), "You already own the Twig Caster")
		t.eq(select(2, S.buy(p, 17)), "Unknown rod")
		t.eq(select(2, S.buy(p, 2.5)), "Unknown rod")
		t.eq(select(2, S.buy(p, "2")), "Unknown rod")
	end)

	t.test("equip only owned rods; buying a worse rod keeps the better one equipped", function()
		local p = profile()
		p.cash = "5000"
		p.range = "1200"
		t.eq(select(2, S.equip(p, 2)), "Buy the Bamboo Rod first")
		S.buy(p, 3)
		S.buy(p, 2)
		t.eq(p.rod.equipped, 3)
		t.ok(S.equip(p, 2))
		t.eq(p.rod.equipped, 2)
		t.ok(S.equip(p, 1))
	end)

	t.test("cards show state, dice and the real Range per catch here", function()
		local p = profile()
		p.cash = "300"
		local cards = S.cards(p)
		t.eq(#cards, 16)
		t.eq(cards[1].state, "equipped")
		t.eq(cards[2].state, "buy")
		t.ok(cards[2].affordable)
		t.ok(not cards[3].affordable)
		t.eq(cards[1].gain, "20")
		t.ok(B.compare(cards[2].gain, cards[1].gain) > 0, "a better rod shows a bigger gain")
	end)

	t.test("sanitize keeps the starter rod and an owned equipped rod", function()
		local p = profile()
		p.rod = { equipped = 9, owned = { ["2"] = true, x = true, ["99"] = true } }
		S.sanitize(p)
		t.eq(p.rod.owned["1"], true)
		t.eq(p.rod.owned.x, nil)
		t.eq(p.rod.owned["99"], nil)
		t.eq(p.rod.equipped, 1)
	end)

	t.test("rods never lock areas: any affordable rod can be bought (owner, 2026-12-02)", function()
		local p = profile()
		p.cash = "999999"
		p.range = "0"
		t.ok(S.buy(p, 5), "Iron Caster bought in the Meadow")
		t.eq(S.cards(p)[16].unlocked, true)
	end)
end
