--!strict
return function(t: any, M: any)
	local S = M.Scatter

	local function lcg(seed: number)
		local s = seed
		return function()
			s = (s * 1103515245 + 12345) % 2147483648
			return s / 2147483648
		end
	end

	local area = { minX = 0, maxX = 40, minZ = 0, maxZ = 60 }
	local corridor = { minX = -10, maxX = 50, minZ = 25, maxZ = 35 } -- an animal path across the strip

	t.test("clusters stay inside the area, out of keep-outs, and spaced", function()
		local pts = S.clusters(lcg(7), area, { clusters = 6, perCluster = 4, radius = 8, spacing = 2.5, keepOut = { corridor } })
		t.ok(#pts >= 6, "placed some props")
		for i, p in pts do
			t.ok(S.inside(area, p.x, p.z), "inside " .. i)
			t.ok(not S.inside(corridor, p.x, p.z), "outside the corridor " .. i)
			for j, q in pts do
				if i ~= j then
					local d = math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2)
					t.ok(d >= 2.5 - 1e-9, "spacing " .. i .. "-" .. j)
				end
			end
		end
	end)

	t.test("same seed, same layout (deterministic world)", function()
		local a = S.clusters(lcg(42), area, { clusters = 4, perCluster = 3, radius = 6, spacing = 2 })
		local b = S.clusters(lcg(42), area, { clusters = 4, perCluster = 3, radius = 6, spacing = 2 })
		t.deepEq(a, b)
	end)

	t.test("each clump starts with its big prop; the rest are smaller", function()
		local pts = S.clusters(lcg(3), area, { clusters = 1, perCluster = 5, radius = 8, spacing = 2, scaleMin = 0.5, scaleMax = 1.4 })
		t.eq(pts[1].scale, 1.4)
		for i = 2, #pts do
			t.ok(pts[i].scale < 1.4 and pts[i].scale >= 0.5)
		end
	end)

	t.test("an area fully covered by a keep-out gets nothing", function()
		local pts = S.clusters(lcg(1), area, { clusters = 5, perCluster = 3, radius = 5, spacing = 2, keepOut = { { minX = -1, maxX = 41, minZ = -1, maxZ = 61 } } })
		t.eq(#pts, 0)
	end)

	t.test("along: centred evenly spaced row, with skips", function()
		t.deepEq(S.along(0, 100, 25, 0, nil), { 0, 25, 50, 75, 100 })
		t.deepEq(S.along(0, 100, 30, 5, nil), { 5, 35, 65, 95 })
		t.deepEq(S.along(0, 100, 25, 0, function(v)
			return v == 50
		end), { 0, 25, 75, 100 })
		t.deepEq(S.along(0, 10, 20, 6, nil), {})
	end)
end
