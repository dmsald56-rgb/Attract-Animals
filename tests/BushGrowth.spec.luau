--!strict
return function(t: any, M: any)
	local BushGrowth = M.BushGrowth
	local tuning = { YOUNG_AT = 1.2, FULL_AT = 2.4, RIPEN_SECONDS = 20 }

	t.test("the bush opens through three poses", function()
		t.eq(BushGrowth.stateAt(0, tuning).stage, "sprout")
		t.eq(BushGrowth.stateAt(1.5, tuning).stage, "young")
		t.eq(BushGrowth.stateAt(3, tuning).stage, "full")
	end)

	t.test("berries ripen after RIPEN_SECONDS", function()
		t.eq(BushGrowth.stateAt(19.9, tuning).ripe, false)
		t.eq(BushGrowth.stateAt(20, tuning).ripe, true)
	end)

	t.test("a bush planted long ago (offline) is full and ripe", function()
		local state = BushGrowth.stateAt(86400, tuning)
		t.eq(state.stage, "full")
		t.eq(state.ripe, true)
	end)

	t.test("bad elapsed values count as just planted", function()
		t.eq(BushGrowth.stateAt(-5, tuning).stage, "sprout")
		t.eq(BushGrowth.stateAt(0 / 0, tuning).ripe, false)
	end)
end
