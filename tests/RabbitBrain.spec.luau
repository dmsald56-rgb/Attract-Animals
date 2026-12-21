--!strict
-- Simulates the rabbit at the server's 4 Hz tick with a fake clock.
return function(t: any, M: any)
	local RabbitBrain = M.RabbitBrain
	local tuning = {
		HOP_SECONDS = 0.32,
		PEEK_SECONDS = 2.5,
		EAT_SECONDS = 3,
		VISIT_TIMEOUT = 30,
		RETURN_SECONDS = 15,
		DIG_DELAY = 12,
		TWITCH_SECONDS = 1.6,
		DIG_SECONDS = 4,
		RETRY_SECONDS = 5,
		IDLE_MIN = 4,
		IDLE_MAX = 9,
	}

	local function make()
		local P = M.Predicates.new({ Grid = M.Grid, Reachability = M.Reachability, Items = M.Items.defs, Features = M.Features })
		return P, { placements = {}, features = {} }
	end

	-- Steps the brain from `from` to `to`. Applies "dug" like the server (adds a hollow feature).
	local function run(brain, P, snap, from: number, to: number, log, onTick: ((number) -> ())?)
		local now = from
		while now <= to do
			local events = RabbitBrain.step(brain, { now = now, snap = snap, P = P, tuning = tuning, random = function()
				return 0.5
			end })
			for _, e in events do
				table.insert(log, e)
				if e.type == "dug" then
					table.insert(snap.features, { id = 900 + #snap.features, kind = "hollow", x = e.x, z = e.z })
				end
			end
			if onTick then
				onTick(now)
			end
			now += 0.25
		end
		return now
	end

	local function count(log, kind: string): number
		local n = 0
		for _, e in log do
			if e.type == kind then
				n += 1
			end
		end
		return n
	end

	local function bush(id, x, z, ripe)
		return { id = id, itemId = "berry_bush", x = x, z = z, r = 0, ripe = ripe }
	end

	t.test("no ripe bush: the rabbit never comes", function()
		local P, snap = make()
		local brain = RabbitBrain.new({})
		local log = {}
		run(brain, P, snap, 0, 60, log)
		t.eq(#log, 0)
		table.insert(snap.placements, bush(1, 3, 3, false))
		run(brain, P, snap, 60, 120, log)
		t.eq(#log, 0, "unripe bush")
	end)

	t.test("a ripe bush alone: arrives, is seen once, visits but does not settle", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		local brain = RabbitBrain.new({})
		local log = {}
		run(brain, P, snap, 0, 20, log)
		t.eq(count(log, "appeared"), 1)
		t.eq(count(log, "seen"), 1)
		t.eq(brain.phase, "visiting")
		t.eq(brain.bushId, 1, "visits the bush the player placed")
		t.eq(count(log, "settled"), 0)
	end)

	t.test("without cover it leaves, then returns for another chance", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		local brain = RabbitBrain.new({})
		local log = {}
		run(brain, P, snap, 0, 75, log)
		t.eq(count(log, "left"), 1)
		t.ok(count(log, "appeared") >= 2, "came back")
		t.eq(count(log, "seen"), 1, "seen only once")
		t.eq(count(log, "settled"), 0)
	end)

	t.test("distant grass keeps it visiting", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		table.insert(snap.placements, { id = 2, itemId = "grass_tuft", x = 9, z = 9, r = 0 })
		local brain = RabbitBrain.new({})
		local log = {}
		run(brain, P, snap, 0, 25, log)
		t.eq(count(log, "settled"), 0)
	end)

	t.test("grass beside the bush: settles exactly once", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		table.insert(snap.placements, { id = 2, itemId = "grass_tuft", x = 5, z = 3, r = 0 })
		local brain = RabbitBrain.new({})
		local log = {}
		run(brain, P, snap, 0, 60, log)
		t.eq(count(log, "settled"), 1)
		t.ok(brain.resident)
		t.eq(brain.homeId, 2)
	end)

	t.test("moving the grass beside the bush mid-visit lets it settle", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		local grass = { id = 2, itemId = "grass_tuft", x = 9, z = 9, r = 0 }
		table.insert(snap.placements, grass)
		local brain = RabbitBrain.new({})
		local log = {}
		local now = run(brain, P, snap, 0, 15, log)
		t.eq(count(log, "settled"), 0)
		grass.x, grass.z = 2, 4 -- now beside the bush (left side)
		run(brain, P, snap, now, now + 15, log)
		t.eq(count(log, "settled"), 1)
	end)

	t.test("moving the bush mid-visit: the rabbit follows it", function()
		local P, snap = make()
		local b = bush(1, 3, 3, true)
		table.insert(snap.placements, b)
		local brain = RabbitBrain.new({})
		local log = {}
		local now = run(brain, P, snap, 0, 12, log)
		t.eq(brain.phase, "visiting")
		b.x, b.z = 8, 6
		run(brain, P, snap, now, now + 10, log)
		t.eq(brain.phase, "visiting")
		t.ok(P:isNextTo(brain.cell, P:placementCells(b)), "next to the moved bush")
	end)

	t.test("after settling it twitches, then digs one hollow on a valid spot", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		table.insert(snap.placements, { id = 2, itemId = "grass_tuft", x = 5, z = 3, r = 0 })
		local brain = RabbitBrain.new({})
		local log = {}
		local sawTwitch = false
		run(brain, P, snap, 0, 90, log, function()
			if brain.action == "twitch" then
				sawTwitch = true
			end
		end)
		t.ok(sawTwitch, "ear twitch first")
		t.eq(count(log, "dug"), 1, "one hollow only")
		t.ok(brain.hollowDug)
		t.eq(#snap.features, 1)
	end)

	t.test("occupying the chosen dig spot: it finds another", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		table.insert(snap.placements, { id = 2, itemId = "grass_tuft", x = 5, z = 3, r = 0 })
		local brain = RabbitBrain.new({})
		local log = {}
		local blockedSpot = nil
		run(brain, P, snap, 0, 90, log, function()
			if brain.phase == "twitching" and not blockedSpot and brain.digSpot then
				blockedSpot = { x = brain.digSpot.x, z = brain.digSpot.z }
				table.insert(snap.placements, { id = 50, itemId = "grass_tuft", x = blockedSpot.x, z = blockedSpot.z, r = 0 })
			end
		end)
		t.ok(blockedSpot ~= nil)
		t.eq(count(log, "dug"), 1)
		local hollow = snap.features[1]
		t.ok(not (hollow.x == blockedSpot.x and hollow.z == blockedSpot.z), "dug elsewhere")
	end)

	t.test("no free dig spot: one recoverable 'blocked' event, residency kept", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		local id = 10
		for z = 0, 11 do
			for x = 0, 11 do
				local inBush = x >= 3 and x <= 4 and z >= 3 and z <= 4
				local gate = z == 0 and (x == 5 or x == 6)
				if not inBush and not gate then
					id += 1
					table.insert(snap.placements, { id = id, itemId = "grass_tuft", x = x, z = z, r = 0 })
				end
			end
		end
		local brain = RabbitBrain.new({})
		local log = {}
		run(brain, P, snap, 0, 90, log)
		t.eq(count(log, "settled"), 1)
		t.eq(count(log, "blocked"), 1)
		t.eq(count(log, "dug"), 0)
		t.ok(brain.resident)
		t.eq(brain.waiting, "no_dig_cell")
	end)

	t.test("a saved resident returns home on rejoin without paying again", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		table.insert(snap.placements, { id = 2, itemId = "grass_tuft", x = 5, z = 3, r = 0 })
		local brain = RabbitBrain.new({ resident = true, homeId = 2, hollowDug = true, now = 0 })
		local log = {}
		run(brain, P, snap, 0, 20, log)
		t.eq(count(log, "settled"), 0)
		t.eq(count(log, "dug"), 0)
		t.eq(brain.cell.x, 5)
		t.eq(brain.cell.z, 3)
	end)

	t.test("a resident whose grass is put away waits at the woodland edge", function()
		local P, snap = make()
		table.insert(snap.placements, bush(1, 3, 3, true))
		local brain = RabbitBrain.new({ resident = true, homeId = 2, hollowDug = true, now = 0 })
		local log = {}
		run(brain, P, snap, 0, 20, log)
		t.ok(brain.resident, "keeps residency")
		t.eq(brain.waiting, "home_missing")
		t.ok(brain.cell.z >= M.Grid.SIZE - 1, "safe spot at the back")
	end)
end
