--!strict
return function(t: any, M: any)
	local Ledger = M.Ledger

	local function profile()
		return M.ProfileSchema.defaults(0)
	end

	t.test("a one-time reward pays exactly once", function()
		local p = profile()
		t.ok(Ledger.grant(p, 20, "rabbit first residency", "reward_rabbit_first_residency", 1))
		local again, reason = Ledger.grant(p, 20, "rabbit first residency", "reward_rabbit_first_residency", 2)
		t.eq(again, false)
		t.eq(reason, "already paid")
		t.eq(p.coins, 20)
		t.eq(#p.ledger, 1)
	end)

	t.test("spending needs enough coins", function()
		local p = profile()
		p.coins = 10
		local ok, reason = Ledger.spend(p, 15, "water pail", 0)
		t.eq(ok, false)
		t.eq(reason, "not enough coins")
		t.eq(p.coins, 10)
		t.ok(Ledger.spend(p, 10, "water pail", 0))
		t.eq(p.coins, 0)
	end)

	t.test("bad amounts are refused", function()
		local p = profile()
		t.ok(not Ledger.grant(p, -5, "x", nil, 0))
		t.ok(not Ledger.grant(p, 2.5, "x", nil, 0))
		t.ok(not Ledger.grant(p, 0 / 0, "x", nil, 0))
		t.ok(not Ledger.spend(p, 0, "x", 0))
		t.eq(p.coins, 0)
	end)

	t.test("the ledger keeps the last 50 changes", function()
		local p = profile()
		for i = 1, 60 do
			Ledger.grant(p, 1, "tick " .. i, nil, i)
		end
		t.eq(#p.ledger, 50)
		t.eq(p.ledger[1].reason, "tick 11")
		t.eq(p.coins, 60)
	end)
end
