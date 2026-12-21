--!strict
return function(t: any, M: any)
	local C = M.QualityConfig
	local T = M.Traits.new(C)
	local D = M.Dice

	local function fixed(values: { number })
		local i = 0
		return function()
			i += 1
			return values[((i - 1) % #values) + 1]
		end
	end

	local function sum(list: { number }): number
		local s = 0
		for _, v in list do
			s += v
		end
		return s
	end

	local function near(a: number, b: number, tol: number, label: string)
		t.ok(math.abs(a - b) <= tol, ("%s: %.4f vs %.4f"):format(label, a, b))
	end

	t.test("money multipliers: sizes ×1–×30, mutations ×1.5–×10, cash = mult × 100", function()
		local mults = {}
		for _, s in C.SIZES do
			table.insert(mults, s.mult)
			t.eq(s.cash, s.mult * 100, s.id)
		end
		t.deepEq(mults, { 1, 2, 3, 5, 10, 20, 30 })
		local fm = {}
		for _, f in C.FLAGS do
			table.insert(fm, f.mult)
			t.eq(f.cash, f.mult * 100, f.id)
		end
		t.deepEq(fm, { 1.5, 3, 5, 10 })
		near(sum((function()
			local shares = {}
			for _, f in C.FLAGS do
				table.insert(shares, f.share)
			end
			return shares
		end)()), 1, 1e-9, "shares")
	end)

	t.test("every chances table sums to 100% and luck only raises the rare tails", function()
		local prev = T.chances(0)
		for x = 0, 26, 0.5 do
			local c = T.chances(x)
			near(sum(c.sizes), 1, 1e-9, "sizes x=" .. x)
			near(sum(c.flags) + c.none, 1, 1e-9, "mutations x=" .. x)
			local tails, prevTails = T.sizeTails(x), T.sizeTails(math.max(0, x - 0.5))
			for i = 2, #tails do
				t.ok(tails[i] >= prevTails[i] - 1e-12, "tail " .. i .. " grows at x=" .. x)
			end
			t.ok(c.none <= prev.none + 1e-12)
			prev = c
		end
	end)

	t.test("best rolls match the owner's reference tables (rounded)", function()
		-- 2 Gold + 1 Normal all 6s (rod tier 5)
		local a = T.chances(M.Traits.luckX(D.bestLuck(5)))
		near(a.sizes[2], 0.412, 0.005, "Big")
		near(a.sizes[3], 0.415, 0.005, "Large")
		near(a.sizes[4], 0.138, 0.005, "Huge")
		near(a.none, 0.726, 0.005, "no mutation")
		near(a.flags[4], 0.0364, 0.002, "Rainbow")
		-- 5 Gold + 1 Normal all 6s (rod tier 11)
		local b = T.chances(M.Traits.luckX(D.bestLuck(11)))
		near(b.sizes[3], 0.233, 0.005, "Large")
		near(b.sizes[4], 0.596, 0.005, "Huge")
		near(b.sizes[7], 0.010, 0.001, "Colossal")
		near(b.none, 0.620, 0.005, "no mutation")
		near(b.flags[1], 0.167, 0.005, "Silver")
	end)

	t.test("average over every dice outcome matches the reference averages", function()
		local a = T.average(D.valueLists(5))
		near(a.sizes[1], 0.151, 0.02, "Normal")
		near(a.sizes[2], 0.460, 0.03, "Big")
		near(a.none, 0.753, 0.01, "no mutation")
		local b = T.average(D.valueLists(11))
		near(b.sizes[3], 0.571, 0.02, "Large")
		near(b.sizes[4], 0.276, 0.03, "Huge")
		near(b.none, 0.684, 0.01, "no mutation")
		near(sum(b.sizes), 1, 1e-9, "sizes sum")
	end)

	t.test("a roll is one size and at most one mutation", function()
		local top = T.roll(fixed({ 0.9999999, 0.9999999 }), 1)
		t.eq(top.size, "colossal")
		t.deepEq(top.flags, { rainbow = true })
		local plain = T.roll(fixed({ 0.0, 0.0 }), 1)
		t.eq(plain.size, "normal")
		t.deepEq(plain.flags, {})
		local state = 12345
		local function lcg(): number
			state = (state * 1103515245 + 12345) % 2147483648
			return state / 2147483648
		end
		for _ = 1, 500 do
			local r = T.roll(lcg, 210)
			local n = 0
			for _ in r.flags do
				n += 1
			end
			t.ok(n <= 1)
		end
	end)

	t.test("Lucky Snipe: always Gold or better and always Huge or bigger", function()
		local c = T.chances(0, true)
		t.eq(c.none, 0)
		t.deepEq(c.flags, { 0, 0.30, 0.30, 0.40 })
		t.deepEq(c.sizes, { 0, 0, 0, 0.10, 0.45, 0.30, 0.15 })
		local low = T.roll(fixed({ 0.0, 0.0 }), 1, true)
		t.eq(low.size, "huge")
		t.deepEq(low.flags, { gold = true })
		local high = T.roll(fixed({ 0.99, 0.99 }), 1, true)
		t.eq(high.size, "colossal")
		t.deepEq(high.flags, { rainbow = true })
	end)

	t.test("plain animals are Standard; rarer combinations earn rarer badges", function()
		t.eq(T.variantBadge(1, "normal", {}), "Standard")
		-- Divine (4%) alone = 1/25 → Special
		t.eq(T.variantBadge(8, "normal", {}), "Special")
		-- Rainbow alone ≈ 1/45 → Special
		t.eq(T.variantBadge(1, "normal", { rainbow = true }), "Special")
		-- Huge (≈1.7%) × Ruby (≈5%) ≈ 1/1,180 → Prestige
		t.eq(T.variantBadge(1, "huge", { ruby = true }), "Prestige")
		-- Divine × Colossal ≈ 0.04 × 0.00019 → Showpiece
		t.eq(T.variantBadge(8, "colossal", {}), "Showpiece")
	end)
end
