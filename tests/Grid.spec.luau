--!strict
return function(t: any, M: any)
	local Grid = M.Grid

	t.test("plot is 12 x 12 cells of 4 studs (48 studs)", function()
		t.eq(Grid.SIZE * Grid.CELL, 48)
	end)

	t.test("rotation swaps width and depth on odd quarter turns", function()
		local w, d = Grid.rotatedSize(2, 1, 1)
		t.eq(w, 1)
		t.eq(d, 2)
		w, d = Grid.rotatedSize(2, 1, 2)
		t.eq(w, 2)
		t.eq(d, 1)
	end)

	t.test("cells lists every covered cell", function()
		local cells = Grid.cells(3, 3, 2, 2, 0)
		t.eq(#cells, 4)
		t.deepEq(cells[1], { x = 3, z = 3 })
		t.deepEq(cells[4], { x = 4, z = 4 })
		t.eq(#Grid.cells(0, 0, 2, 1, 1), 2)
	end)

	t.test("fits rejects footprints crossing the plot edge", function()
		t.ok(Grid.fits(10, 10, 2, 2, 0))
		t.ok(not Grid.fits(11, 10, 2, 2, 0))
		t.ok(not Grid.fits(-1, 0, 1, 1, 0))
		t.ok(Grid.fits(11, 11, 1, 1, 0))
	end)

	t.test("isBeside means orthogonally adjacent, not overlapping or diagonal", function()
		local bush = Grid.cells(3, 3, 2, 2, 0) -- covers x 3..4, z 3..4
		t.ok(Grid.isBeside(bush, Grid.cells(5, 3, 1, 1, 0)), "right side")
		t.ok(Grid.isBeside(bush, Grid.cells(2, 4, 1, 1, 0)), "left side")
		t.ok(Grid.isBeside(bush, Grid.cells(4, 5, 1, 1, 0)), "behind")
		t.ok(not Grid.isBeside(bush, Grid.cells(5, 5, 1, 1, 0)), "diagonal")
		t.ok(not Grid.isBeside(bush, Grid.cells(4, 4, 1, 1, 0)), "overlap")
		t.ok(not Grid.isBeside(bush, Grid.cells(8, 8, 1, 1, 0)), "distant")
		t.ok(not Grid.isBeside(bush, Grid.cells(6, 3, 1, 1, 0)), "one cell gap")
	end)

	t.test("cell offsets are centred on the plot", function()
		local r, f = Grid.cellOffset(0, 0)
		t.eq(r, -22)
		t.eq(f, -22)
		r, f = Grid.cellOffset(11, 11)
		t.eq(r, 22)
		t.eq(f, 22)
	end)

	t.test("offsetToCell round-trips every cell centre", function()
		for z = 0, Grid.SIZE - 1 do
			for x = 0, Grid.SIZE - 1 do
				local r, f = Grid.cellOffset(x, z)
				local cx, cz = Grid.offsetToCell(r, f)
				t.eq(cx, x)
				t.eq(cz, z)
			end
		end
	end)

	t.test("footprint offset and cursor-centred anchor agree", function()
		local r, f = Grid.footprintOffset(3, 3, 2, 2, 0)
		t.eq(r, -8)
		t.eq(f, -8)
		local x, z = Grid.anchorForCentre(r, f, 2, 2, 0)
		t.eq(x, 3)
		t.eq(z, 3)
		x, z = Grid.anchorForCentre(-22, -22, 1, 1, 0)
		t.eq(x, 0)
		t.eq(z, 0)
	end)

	t.test("keys are unique and reversible", function()
		local seen = {}
		for z = 0, Grid.SIZE - 1 do
			for x = 0, Grid.SIZE - 1 do
				local key = Grid.key(x, z)
				t.ok(not seen[key], "duplicate key")
				seen[key] = true
				local kx, kz = Grid.fromKey(key)
				t.eq(kx, x)
				t.eq(kz, z)
			end
		end
	end)

	t.test("isInt rejects NaN, fractions, huge values and non-numbers", function()
		t.ok(Grid.isInt(3))
		t.ok(not Grid.isInt(0 / 0))
		t.ok(not Grid.isInt(1.5))
		t.ok(not Grid.isInt(math.huge))
		t.ok(not Grid.isInt("3"))
	end)

	t.test("gate is two cells wide on the front edge", function()
		t.eq(#Grid.GATE_X, 2)
		t.eq(Grid.GATE_X[2] - Grid.GATE_X[1], 1)
	end)
end
