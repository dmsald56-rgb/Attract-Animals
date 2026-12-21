--!strict
return function(t: any, M: any)
	local Reachability = M.Reachability

	local function count(set)
		local n = 0
		for _ in set do
			n += 1
		end
		return n
	end

	t.test("an open grid is fully reachable", function()
		local reached = Reachability.flood(4, { { x = 0, z = 0 } }, function()
			return false
		end)
		t.eq(count(reached), 16)
	end)

	t.test("a wall splits the grid", function()
		-- Wall along z = 1 on a 3 x 3 grid.
		local reached = Reachability.flood(3, { { x = 0, z = 0 } }, function(_, z)
			return z == 1
		end)
		t.eq(count(reached), 3)
		t.ok(not reached[2 * 3 + 0], "behind the wall")
	end)

	t.test("blocked or out-of-bounds starts are ignored", function()
		local reached = Reachability.flood(3, { { x = -1, z = 0 }, { x = 0, z = 0 } }, function(x, z)
			return x == 0 and z == 0
		end)
		t.eq(count(reached), 0)
	end)

	t.test("path finds the shortest route around a wall", function()
		-- 3 x 3, wall at (1,0) and (1,1): from (0,0) to (2,0) must go via row 2.
		local path = Reachability.path(3, { { x = 0, z = 0 } }, function(x, z)
			return x == 1 and z < 2
		end, function(x, z)
			return x == 2 and z == 0
		end)
		t.ok(path ~= nil)
		t.eq(#path, 7)
		t.deepEq(path[1], { x = 0, z = 0 })
		t.deepEq(path[#path], { x = 2, z = 0 })
	end)

	t.test("path returns nil when the goal is sealed off", function()
		local path = Reachability.path(3, { { x = 0, z = 0 } }, function(x)
			return x == 1
		end, function(x)
			return x == 2
		end)
		t.eq(path, nil)
	end)

	t.test("touches accepts the footprint itself or an orthogonal neighbour", function()
		local reached = { [0] = true } -- only cell (0,0) on a 3 x 3 grid
		t.ok(Reachability.touches(3, reached, { { x = 1, z = 0 } }), "neighbour")
		t.ok(Reachability.touches(3, reached, { { x = 0, z = 0 } }), "own cell")
		t.ok(not Reachability.touches(3, reached, { { x = 1, z = 1 } }), "diagonal only")
	end)
end
