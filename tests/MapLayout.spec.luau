--!strict
return function(t: any, M: any)
	local L = M.MapLayout
	local C = M.WorldConfig
	local layout = L.build(C, 15)

	t.test("six plots in one straight row with identical front edges", function()
		t.eq(#layout.plots, 6)
		for i, p in layout.plots do
			t.eq(p.frontZ, C.FRONT_Z, "plot " .. i)
			t.eq(p.centreZ, layout.plots[1].centreZ)
			t.eq(p.rect.maxX - p.rect.minX, C.PLOT_SIZE)
			if i > 1 then
				t.eq(p.rect.minX - layout.plots[i - 1].rect.maxX, 4, "gap before plot " .. i)
			end
		end
		t.eq(layout.rowWidth, 6 * C.PLOT_SIZE + 5 * C.PLOT_GAP)
	end)

	t.test("the row is centred, so plot 1 and plot 6 mirror each other", function()
		for i = 1, 3 do
			t.eq(layout.plots[i].centreX, -layout.plots[7 - i].centreX)
			t.eq(L.gateToPlatform(layout, i), L.gateToPlatform(layout, 7 - i))
		end
	end)

	t.test("plaza in front, platform across it, lane beyond along +Z", function()
		t.eq(layout.plaza.minZ, C.FRONT_Z)
		t.eq(layout.plaza.maxZ - layout.plaza.minZ, 24)
		t.eq(layout.platform.minZ, layout.plaza.maxZ)
		t.eq(layout.lane.minZ, layout.platform.maxZ)
		t.eq(layout.lane.maxX - layout.lane.minX, 100)
		t.eq(#layout.bands, 15)
		for i = 2, 15 do
			t.eq(layout.bands[i].minZ, layout.bands[i - 1].maxZ, "band " .. i)
		end
	end)

	t.test("nothing overlaps: plots, plaza, platform, bands, shops", function()
		local rects = { layout.plaza, layout.platform }
		for _, p in layout.plots do
			table.insert(rects, p.rect)
		end
		for _, b in layout.bands do
			table.insert(rects, b)
		end
		for _, s in layout.shops do
			table.insert(rects, s.rect)
		end
		for i = 1, #rects do
			for j = i + 1, #rects do
				t.ok(not L.overlaps(rects[i], rects[j]), ("rects %d and %d overlap"):format(i, j))
			end
		end
	end)

	t.test("shops sit beside the platform, inside the row's width", function()
		for _, s in layout.shops do
			t.ok(s.rect.minX >= -layout.rowWidth / 2 and s.rect.maxX <= layout.rowWidth / 2, s.id)
			t.ok(s.rect.maxX <= layout.lane.minX or s.rect.minX >= layout.lane.maxX, s.id .. " clear of the lane")
		end
	end)

	t.test("six crop beds sit inside the crop area without touching", function()
		local beds = L.beds(C)
		t.eq(#beds, 6)
		local area = C.CROP_AREA
		local rects = {}
		for i, b in beds do
			t.eq(b.index, i)
			t.ok(b.x - b.width / 2 >= area.x - area.width / 2 and b.x + b.width / 2 <= area.x + area.width / 2, "bed " .. i .. " x")
			t.ok(b.depth - b.length / 2 >= area.depth - area.length / 2 and b.depth + b.length / 2 <= area.depth + area.length / 2, "bed " .. i .. " depth")
			table.insert(rects, { minX = b.x - b.width / 2, maxX = b.x + b.width / 2, minZ = b.depth - b.length / 2, maxZ = b.depth + b.length / 2 })
		end
		for i = 1, #rects do
			for j = i + 1, #rects do
				t.ok(not L.overlaps(rects[i], rects[j]), ("beds %d and %d"):format(i, j))
			end
		end
		t.ok(beds[1].depth < beds[4].depth, "front row first")
	end)

	t.test("the hub encloses plots, plaza, platform and shops; the lane starts at its edge", function()
		local h = layout.hub
		local function inside(r)
			return r.minX >= h.minX and r.maxX <= h.maxX and r.minZ >= h.minZ and r.maxZ <= h.maxZ
		end
		for _, p in layout.plots do
			t.ok(inside(p.rect), "plot " .. p.slot)
		end
		t.ok(inside(layout.plaza))
		t.ok(inside(layout.platform))
		for _, s in layout.shops do
			t.ok(inside(s.rect), s.id)
		end
		t.eq(layout.lane.minZ, h.maxZ)
	end)

	t.test("15 band themes with floor, wall and style", function()
		t.eq(#C.BAND_THEMES, 15)
		for i, th in C.BAND_THEMES do
			t.eq(#th.floor, 2, "band " .. i)
			t.eq(#th.wall, 3, "band " .. i)
			t.ok(type(th.style) == "string")
		end
	end)

	t.test("wild area keeps clear of the platform in band 1; burrows sit in both walls", function()
		local band = { minX = -50, maxX = 50, minZ = 100, maxZ = 164 }
		local a1 = L.wildArea(band, 1, 8, 20)
		t.deepEq({ a1.minX, a1.maxX, a1.minZ, a1.maxZ }, { -42, 42, 120, 156 })
		local a2 = L.wildArea(band, 2, 8, 20)
		t.eq(a2.minZ, 108)
		local dens = L.dens(band, a1, 1)
		t.eq(#dens, 2)
		t.deepEq(dens[1], { -52, 138 })
		t.deepEq(dens[2], { 52, 138 })
		t.eq(#L.dens(band, a1, 2), 4)
	end)
end
