--!strict
return function(t: any, M: any)
	local function make()
		local P = M.Predicates.new({ Grid = M.Grid, Reachability = M.Reachability, Items = M.Items.defs, Features = M.Features })
		return P, { placements = {}, features = {} }
	end

	t.test("only ripe bushes count", function()
		local P, snap = make()
		table.insert(snap.placements, { id = 1, itemId = "berry_bush", x = 3, z = 3, r = 0, ripe = false })
		t.eq(#P:ripeReachableBushes(snap), 0)
		snap.placements[1].ripe = true
		t.eq(#P:ripeReachableBushes(snap), 1)
	end)

	t.test("a bush walled off from the woodland is not reachable", function()
		local P, snap = make()
		table.insert(snap.placements, { id = 1, itemId = "berry_bush", x = 0, z = 0, r = 0, ripe = true })
		-- Wall of bushes across z = 6..7 (whole width): animals from the back can't pass.
		for i, x in { 0, 2, 4, 6, 8, 10 } do
			table.insert(snap.placements, { id = 10 + i, itemId = "berry_bush", x = x, z = 6, r = 0, ripe = false })
		end
		t.eq(#P:ripeReachableBushes(snap), 0)
	end)

	t.test("grass beside means orthogonally adjacent to the bush footprint", function()
		local P, snap = make()
		local bush = { id = 1, itemId = "berry_bush", x = 3, z = 3, r = 0, ripe = true }
		table.insert(snap.placements, bush)
		table.insert(snap.placements, { id = 2, itemId = "grass_tuft", x = 5, z = 5, r = 0 }) -- diagonal
		table.insert(snap.placements, { id = 3, itemId = "grass_tuft", x = 9, z = 9, r = 0 }) -- distant
		t.eq(#P:grassBeside(snap, bush), 0)
		table.insert(snap.placements, { id = 4, itemId = "grass_tuft", x = 5, z = 4, r = 0 }) -- beside
		local beside = P:grassBeside(snap, bush)
		t.eq(#beside, 1)
		t.eq(beside[1].id, 4)
	end)

	t.test("paths from the woodland start on the entry row behind the fence", function()
		local P, snap = make()
		local path = P:pathTo(snap, nil, function(x, z)
			return x == 3 and z == 3
		end)
		t.ok(path ~= nil)
		t.eq(path[1].z, M.Grid.SIZE, "entry row")
		t.eq(path[2].z, M.Grid.SIZE - 1, "back row")
		t.eq(path[#path].x, 3)
		t.eq(path[#path].z, 3)
	end)

	t.test("pathOut ends on the entry row", function()
		local P, snap = make()
		local path = P:pathOut(snap, { x = 4, z = 4 })
		t.ok(path ~= nil)
		t.eq(path[#path].z, M.Grid.SIZE)
	end)

	t.test("dig spot: free, off the gate, near the centre", function()
		local P, snap = make()
		local spot = P:chooseDigSpot(snap)
		t.ok(spot ~= nil)
		t.eq(spot.x, 5)
		t.eq(spot.z, 5)
		t.ok(not P:isDigSpot(snap, 5, 0), "gate cells")
		table.insert(snap.placements, { id = 1, itemId = "grass_tuft", x = 5, z = 5, r = 0 })
		t.ok(not P:isDigSpot(snap, 5, 5), "occupied")
		local other = P:chooseDigSpot(snap)
		t.ok(other ~= nil and not (other.x == 5 and other.z == 5))
	end)

	t.test("features occupy cells", function()
		local P, snap = make()
		table.insert(snap.features, { id = 1, kind = "hollow", x = 5, z = 5 })
		t.ok(not P:isDigSpot(snap, 5, 5))
		t.ok(not P:isDigSpot(snap, 4, 4), "overlaps the hollow")
	end)
end
