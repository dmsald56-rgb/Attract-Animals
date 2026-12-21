--!strict
return function(t: any, M: any)
	local Flow = M.TutorialFlow

	local function facts(overrides: { [string]: boolean }?)
		local f = {
			bushPlaced = false,
			bushRipe = false,
			rabbitSeen = false,
			rabbitResident = false,
			hollowDug = false,
			hollowInspected = false,
			noDigCell = false,
		}
		for k, v in overrides or {} do
			(f :: any)[k] = v
		end
		return f
	end

	t.test("a fresh profile starts at 'Plant a berry bush'", function()
		local step = Flow.advance("plant_bush", facts())
		t.eq(step, "plant_bush")
		t.eq(Flow.clue(step, facts(), 0).text, "Plant a berry bush")
	end)

	t.test("waiting never expires a step", function()
		t.eq(Flow.advance("watch_berries", facts({ bushPlaced = true })), "watch_berries")
		t.eq(Flow.clue("watch_berries", facts({ bushPlaced = true }), 9999).text, "Wait for the berries to ripen")
	end)

	t.test("the chain follows real outcomes", function()
		local step = "plant_bush"
		step = Flow.advance(step, facts({ bushPlaced = true }))
		t.eq(step, "watch_berries")
		step = Flow.advance(step, facts({ bushPlaced = true, rabbitSeen = true }))
		t.eq(step, "place_grass")
		step = Flow.advance(step, facts({ bushPlaced = true, rabbitSeen = true, rabbitResident = true }))
		t.eq(step, "follow_rabbit")
		step = Flow.advance(step, facts({ rabbitSeen = true, rabbitResident = true, hollowDug = true }))
		t.eq(step, "inspect_hollow")
		step = Flow.advance(step, facts({ rabbitSeen = true, rabbitResident = true, hollowDug = true, hollowInspected = true }))
		t.eq(step, "hollow_clue")
	end)

	t.test("acting early skips steps that already happened", function()
		-- Grass was already beside the bush: the rabbit settled straight away.
		local step = Flow.advance("plant_bush", facts({ bushPlaced = true, rabbitSeen = true, rabbitResident = true }))
		t.eq(step, "follow_rabbit")
	end)

	t.test("rejoining restores the right objective from facts", function()
		t.eq(Flow.advance("unknown_step", facts({ bushPlaced = true, rabbitSeen = true })), "place_grass")
	end)

	t.test("steps never go backwards", function()
		-- The bush was put away after the rabbit was seen: stay on place_grass.
		t.eq(Flow.advance("place_grass", facts({ rabbitSeen = true })), "place_grass")
		t.eq(Flow.clue("watch_berries", facts(), 0).text, "Plant your berry bush again")
	end)

	t.test("a stuck player gets a more explicit hint", function()
		local f = facts({ bushPlaced = true, rabbitSeen = true })
		t.eq(Flow.clue("place_grass", f, 10).text, "It keeps looking for cover")
		t.eq(Flow.clue("place_grass", f, Flow.STUCK_SECONDS).text, "Put the grass tuft right beside the bush")
	end)

	t.test("no dig spot: the clue points at ground to clear", function()
		local clue = Flow.clue("follow_rabbit", facts({ noDigCell = true }), 0)
		t.eq(clue.showMe, "clear_cell")
	end)

	t.test("every clue is short and has an icon and a Show me target", function()
		for _, step in Flow.STEPS do
			for _, f in { facts(), facts({ bushPlaced = true }), facts({ bushPlaced = true, bushRipe = true }), facts({ noDigCell = true }) } do
				local clue = Flow.clue(step, f, 0)
				t.ok(#clue.text > 0 and #clue.icon > 0 and #clue.showMe > 0, step)
				local words = 0
				for _ in string.gmatch(clue.text, "%S+") do
					words += 1
				end
				t.ok(words <= 8, step .. " clue too long: " .. clue.text)
			end
		end
	end)
end
