--!strict
return function(t: any, M: any)
	local B = M.BigNum
	local R = M.RangeCurve.new({ BigNum = B, Biomes = M.Biomes, Gear = M.Gear, Economy = M.Economy })
	local F = M.FirstSession.new({ BigNum = B, NumberFormat = M.NumberFormat, RangeCurve = R, Gear = M.Gear, Biomes = M.Biomes, Dice = M.Dice })
	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end
	local function facts(bait: boolean, catches: number, placed: number, at: boolean)
		return { baitUnlocked = bait, catches = catches, placed = placed, atPlatform = at }
	end

	t.test("steps follow what the player has done, in any order", function()
		local p = profile()
		t.eq(F.prompt(facts(false, 0, 0, false), p), "Tap 🥕 Plant to plant your free carrot")
		t.eq(F.prompt(facts(false, 0, 0, true), p), "Tap 🥕 Plant to plant your free carrot", "at the platform without bait")
		t.eq(F.prompt(facts(true, 0, 0, false), p), "Walk to the Casting Platform")
		t.eq(F.prompt(facts(true, 0, 0, true), p), "Aim above an animal")
		t.eq(F.prompt(facts(true, 1, 0, false), p), "Place your animal at home (Bag)")
		t.eq(F.step(facts(true, 3, 1, true)), "goal")
	end)

	t.test("next goal names the rod upgrade and catches to Woodland", function()
		local p = profile()
		p.cash = "100"
		p.range = "20"
		t.eq(F.nextGoal(p), "Save $250 for the Bamboo Rod: 1 gold die  ·  5 more catches to Woodland")
		p.cash = "250"
		p.range = "100"
		t.eq(F.nextGoal(p), "You can afford the Bamboo Rod: 1 gold die  ·  1 more catch to Woodland")
	end)

	t.test("late bands fall back to the Range amount; the last band says all unlocked", function()
		local p = profile()
		p.rod.equipped = 16
		p.range = M.Biomes.list[10].entry
		local text = F.nextGoal(p)
		t.ok(string.find(text, "Enchanted Forest", 1, true) ~= nil, text)
		p.range = M.Biomes.RANGE_CAP
		t.eq(F.nextGoal(p), "All biomes unlocked")
	end)
end
