--!strict
return function(t: any, M: any)
	local I = M.Income.new({ BigNum = M.BigNum, Quality = M.QualityConfig })

	t.test("$10 rabbit: Divine ×4, Huge ×5, Gold ×3, Rainbow ×10 (D-048)", function()
		t.eq(I.rate("10", 8, "normal", {}), "40")
		t.eq(I.rate("10", 8, "huge", {}), "200")
		t.eq(I.rate("10", 8, "huge", { gold = true }), "600")
		t.eq(I.rate("10", 8, "colossal", { rainbow = true }), "12000")
	end)

	t.test("starter chick earns $2/s; rounding down happens once at the end", function()
		t.eq(I.rate("2", 1, "normal", {}), "2")
		t.eq(I.rate("3", 2, "normal", {}), "3") -- 3.45
		t.eq(I.rate("1", 2, "big", {}), "2") -- 2.3
		t.eq(I.rate("4", 2, "big", {}), "9") -- 9.2
		t.eq(I.rate("7", 2, "big", { silver = true }), "24") -- 7×1.15×2×1.5 = 24.15
	end)

	t.test("huge bases stay exact", function()
		local base = "1" .. string.rep("0", 30)
		t.eq(I.rate(base, 8, "colossal", {}), "120" .. string.rep("0", 30))
	end)

	t.test("total sums placed residents; empty habitat earns zero", function()
		t.eq(I.total({}), "0")
		t.eq(I.total({ "2", "40", "480" }), "522")
	end)
end
