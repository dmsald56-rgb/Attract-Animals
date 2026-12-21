--!strict
return function(t: any, M: any)
	local rules = M.PlacementRules.new({ Grid = M.Grid, Reachability = M.Reachability, Items = M.Items.defs, Features = M.Features })

	t.test("animal-made features occupy their cells", function()
		local hollow = { kind = "hollow", x = 5, z = 5 }
		local ok, reason = rules:validate({}, { itemId = "grass_tuft", x = 6, z = 6, r = 0 }, { hollow })
		t.ok(not ok)
		t.eq(reason, "Something is already there")
		t.ok(rules:validate({}, { itemId = "grass_tuft", x = 7, z = 6, r = 0 }, { hollow }), "beside is fine")
	end)

	local nextId = 0
	local function p(itemId: string, x: number, z: number, r: number?)
		nextId += 1
		return { id = nextId, itemId = itemId, x = x, z = z, r = r or 0 }
	end

	t.test("a bush fits on an empty plot", function()
		local ok, reason = rules:validate({}, { itemId = "berry_bush", x = 3, z = 3, r = 0 })
		t.ok(ok, reason)
	end)

	t.test("unknown items and bad numbers are refused", function()
		t.eq(select(2, rules:validate({}, { itemId = "dragon", x = 3, z = 3, r = 0 })), "Unknown item")
		t.ok(not rules:validate({}, { itemId = "grass_tuft", x = 0 / 0, z = 3, r = 0 }))
		t.ok(not rules:validate({}, { itemId = "grass_tuft", x = 1.5, z = 3, r = 0 }))
		t.ok(not rules:validate({}, { itemId = "grass_tuft", x = 3, z = 3, r = 4 }))
	end)

	t.test("footprints must stay inside the plot", function()
		local ok, reason = rules:validate({}, { itemId = "berry_bush", x = 11, z = 5, r = 0 })
		t.ok(not ok)
		t.eq(reason, "That spot is outside your plot")
	end)

	t.test("bushes cannot be rotated; tufts can", function()
		t.eq(select(2, rules:validate({}, { itemId = "berry_bush", x = 3, z = 3, r = 1 })), "This can't be rotated")
		t.ok(rules:validate({}, { itemId = "grass_tuft", x = 3, z = 3, r = 3 }))
	end)

	t.test("items cannot overlap", function()
		local placed = { p("berry_bush", 3, 3) }
		local ok, reason = rules:validate(placed, { itemId = "grass_tuft", x = 4, z = 4, r = 0 })
		t.ok(not ok)
		t.eq(reason, "Something is already there")
	end)

	t.test("the gate stays clear", function()
		local ok, reason = rules:validate({}, { itemId = "grass_tuft", x = 5, z = 0, r = 0 })
		t.ok(not ok)
		t.eq(reason, "Keep the gate clear")
		t.ok(rules:validate({}, { itemId = "grass_tuft", x = 4, z = 0, r = 0 }), "beside the gate is fine")
	end)

	t.test("moving an item ignores its own old cells", function()
		local bush = p("berry_bush", 3, 3)
		local ok, reason = rules:validate({ bush }, { itemId = "berry_bush", x = 4, z = 3, r = 0, movingId = bush.id })
		t.ok(ok, reason)
	end)

	t.test("a wall of bushes may not cut the gate off from an essential item", function()
		local behind = p("berry_bush", 0, 6)
		local wall = { behind, p("berry_bush", 0, 2), p("berry_bush", 2, 2), p("berry_bush", 4, 2), p("berry_bush", 6, 2), p("berry_bush", 8, 2) }
		local ok, reason = rules:validate(wall, { itemId = "berry_bush", x = 10, z = 2, r = 0 })
		t.ok(not ok)
		t.eq(reason, "That blocks the path to your berry bush")
	end)

	t.test("a wall of bushes may not cut the woodland off from an essential item", function()
		local front = p("berry_bush", 0, 3)
		local wall = { front, p("berry_bush", 0, 8), p("berry_bush", 2, 8), p("berry_bush", 4, 8), p("berry_bush", 6, 8), p("berry_bush", 8, 8) }
		local ok, reason = rules:validate(wall, { itemId = "berry_bush", x = 10, z = 8, r = 0 })
		t.ok(not ok)
		t.eq(reason, "Animals couldn't reach your berry bush")
	end)

	t.test("grass tufts never block a route", function()
		local placed = { p("berry_bush", 0, 6) }
		for x = 0, 11 do
			if x ~= 5 and x ~= 6 then
				table.insert(placed, p("grass_tuft", x, 3))
			end
		end
		local ok, reason = rules:validate(placed, { itemId = "grass_tuft", x = 5, z = 3, r = 0 })
		t.ok(ok, reason)
	end)
end
