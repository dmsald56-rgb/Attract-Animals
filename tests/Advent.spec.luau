--!strict
return function(t: any, M: any)
	local A, C, B, Gear = M.Advent, M.AdventConfig, M.BigNum, M.Gear
	local DAY = 86400
	local function profile()
		local _, p = M.ProfileSchema.migrate(nil, 0)
		return p
	end

	t.test("24 doors; the calendar runs through December into early January", function()
		t.eq(#C.DOORS, 24)
		t.ok(C.ENDS - C.STARTS >= 24 * DAY)
		t.eq(C.DOORS[24].lucky, 3, "Christmas Eve is the big present")
	end)

	t.test("one door per UTC day, in order, only while the event runs", function()
		local p = profile()
		local before = C.STARTS - 10
		t.eq(A.claim(C, B, Gear.rods, p, before), false)
		local day1 = C.STARTS + 3600
		local ok, why, r = A.claim(C, B, Gear.rods, p, day1)
		t.ok(ok, why)
		t.eq(r.door, 1)
		t.eq(p.advent.opened, 1)
		local again, reason = A.claim(C, B, Gear.rods, p, day1 + 7200)
		t.eq(again, false)
		t.eq(reason, "Come back tomorrow for the next door")
		local ok2, _, r2 = A.claim(C, B, Gear.rods, p, day1 + DAY)
		t.ok(ok2)
		t.eq(r2.door, 2)
		t.eq(A.claim(C, B, Gear.rods, p, C.ENDS + 5), false, "closed after the event")
	end)

	t.test("cash is a share of the next rod's price, never below the minimum; lucky doors give charges", function()
		local p = profile()
		p.rod.equipped = 1 -- next rod costs 250 → 5 % = 12, raised to the 100 minimum
		local _, _, r = A.claim(C, B, Gear.rods, p, C.STARTS + 10)
		t.eq(r.cash, "100")
		t.eq(p.cash, "100")
		p.rod.equipped = 15 -- next rod (Infinity) costs 3,000,000,000 → door 2 = 6 %
		local _, _, r2 = A.claim(C, B, Gear.rods, p, C.STARTS + DAY + 10)
		t.eq(r2.cash, "180000000")
		p.advent.opened = 3
		local _, _, r4 = A.claim(C, B, Gear.rods, p, C.STARTS + 2 * DAY + 10)
		t.eq(r4.door, 4)
		t.eq(r4.cash, "0")
		t.eq(r4.lucky, 1)
		t.eq(p.luckySnipes, 1)
	end)

	t.test("after door 24 nothing more; a new year resets the calendar", function()
		local p = profile()
		p.advent = { year = C.YEAR, opened = 24, lastDay = -1 }
		local ok, reason = A.claim(C, B, Gear.rods, p, C.STARTS + 30 * DAY)
		t.eq(ok, false)
		t.eq(reason, "You opened every door - Merry Christmas!")
		p.advent = { year = C.YEAR - 1, opened = 24, lastDay = 5 }
		local st = A.status(C, p.advent, C.STARTS + 10)
		t.eq(st.opened, 0)
		t.eq(st.ready, true)
		t.eq(st.nextDoor, 1)
	end)
end
