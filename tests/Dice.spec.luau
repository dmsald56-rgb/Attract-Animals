--!strict
return function(t: any, M: any)
	local Dice = M.Dice

	t.test("rod dice: W, G, G W, G G … 7G+W, 8G (gold first)", function()
		t.deepEq(Dice.forTier(1).faces, { "white" })
		t.deepEq(Dice.forTier(2).faces, { "gold" })
		t.deepEq(Dice.forTier(3).faces, { "gold", "white" })
		t.deepEq(Dice.forTier(4).faces, { "gold", "gold" })
		local d15 = Dice.forTier(15)
		t.eq(d15.gold, 7)
		t.eq(d15.white, 1)
		t.eq(d15.faces[8], "white")
		t.eq(Dice.forTier(16).gold, 8)
	end)

	t.test("owner example: 3 gold + 1 white rolling 4, 6, 2, 2 = 5 × 7 × 3 × 2 = ×210", function()
		local luck, values = Dice.luckOf({ "gold", "gold", "gold", "white" }, { 4, 6, 2, 2 })
		t.deepEq(values, { 5, 7, 3, 2 })
		t.eq(luck, 210)
	end)

	t.test("every die rolls 2–6; gold adds 1", function()
		local low = Dice.roll(function()
			return 0
		end, 3)
		t.deepEq(low.rolls, { 2, 2 })
		t.deepEq(low.values, { 3, 2 })
		t.eq(low.luck, 6)
		local high = Dice.roll(function()
			return 0.9999
		end, 3)
		t.deepEq(high.rolls, { 6, 6 })
		t.eq(high.luck, 42)
	end)

	t.test("more dice → more luck; effective luck grows slowly", function()
		t.eq(Dice.effective(1), 1)
		t.ok(math.abs(Dice.effective(4) - 2) < 1e-9)
		t.ok(Dice.effective(210) > 4.8 and Dice.effective(210) < 4.9)
		local best16 = Dice.roll(function()
			return 0.9999
		end, 16)
		t.eq(best16.luck, 7 ^ 8)
		t.ok(Dice.effective(best16.luck) < 13)
	end)

	t.test("tiers outside 1–16 are refused", function()
		t.ok(not pcall(Dice.forTier, 0))
		t.ok(not pcall(Dice.forTier, 17))
		t.ok(not pcall(Dice.forTier, 2.5))
	end)
end
