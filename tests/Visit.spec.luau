--!strict
return function(t: any, M: any)
	local V = M.Visit

	t.test("you can visit another player's plot, not your own, an open one or a bad slot", function()
		local owners = { [1] = 100, [3] = 300 }
		t.eq((V.canVisit(owners, 6, 100, 3)), true)
		local ok, why = V.canVisit(owners, 6, 100, 1)
		t.eq(ok, false)
		t.eq(why, "That's your own habitat")
		t.eq((V.canVisit(owners, 6, 100, 2)), false, "open plot")
		t.eq((V.canVisit(owners, 6, 100, 7)), false, "out of range")
		t.eq((V.canVisit(owners, 6, 100, 0)), false)
		t.eq((V.canVisit(owners, 6, 100, 2.5)), false, "not an integer")
		t.eq((V.canVisit(owners, 6, 100, "3" :: any)), false, "wrong type")
		t.eq((V.canVisit(owners, 6, 999, 1)), true, "a plaza visitor without a plot may visit")
	end)

	t.test("visitors are sent home when the owner leaves", function()
		local visiting = { [5] = 300, [6] = 100, [7] = 300 }
		local out = V.strandedBy(visiting, 300)
		t.eq(#out, 2)
		t.eq(out[1], 5)
		t.eq(out[2], 7)
		t.eq(#V.strandedBy(visiting, 42), 0)
	end)
end
