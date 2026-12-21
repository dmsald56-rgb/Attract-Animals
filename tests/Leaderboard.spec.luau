--!strict
return function(t: any, M: any)
	local L = M.Leaderboard

	t.test("top rows by value, ties by name, at most n", function()
		local rows = { { name = "b", value = 5, text = "" }, { name = "a", value = 5, text = "" }, { name = "c", value = 9, text = "" } }
		local top = L.top(rows, function(x, y)
			return x > y
		end, 2)
		t.eq(#top, 2)
		t.eq(top[1].name, "c")
		t.eq(top[2].name, "a")
	end)

	t.test("playtime reads naturally", function()
		t.eq(L.playtime(45), "45s")
		t.eq(L.playtime(12 * 60 + 5), "12m")
		t.eq(L.playtime(3 * 3600 + 5 * 60), "3h 05m")
		t.eq(L.playtime(2 * 86400 + 4 * 3600), "2d 4h")
	end)

	t.test("rarest pet is the lowest benchmark probability", function()
		local Tr = M.Traits.new(M.QualityConfig)
		local animals = {
			A1 = { grade = 1, size = "normal", flags = {} },
			A2 = { grade = 1, size = "huge", flags = { gold = true } },
			A3 = { grade = 2, size = "big", flags = {} },
		}
		local best = L.rarest(animals, Tr.benchmark)
		t.eq(best, animals.A2)
		t.eq((L.rarest({}, Tr.benchmark)), nil)
	end)
end
