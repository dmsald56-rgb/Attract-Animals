--!strict
return function(t: any, M: any)
	local PlotSlots = M.PlotSlots

	t.test("each player gets a different slot", function()
		local slots = PlotSlots.new(4)
		t.eq(slots:assign(101), 1)
		t.eq(slots:assign(202), 2)
		t.eq(slots:ownerOf(1), 101)
		t.eq(slots:ownerOf(2), 202)
	end)

	t.test("assigning the same player twice returns the same slot", function()
		local slots = PlotSlots.new(4)
		t.eq(slots:assign(101), 1)
		t.eq(slots:assign(101), 1)
		t.eq(slots:freeCount(), 3)
	end)

	t.test("a full server returns nil", function()
		local slots = PlotSlots.new(2)
		slots:assign(1)
		slots:assign(2)
		t.eq(slots:assign(3), nil)
	end)

	t.test("release frees the slot for the next player", function()
		local slots = PlotSlots.new(2)
		slots:assign(1)
		slots:assign(2)
		t.eq(slots:release(1), 1)
		t.eq(slots:slotOf(1), nil)
		t.eq(slots:assign(3), 1)
		t.eq(slots:release(99), nil, "unknown player")
	end)

	t.test("a rejoining player may land in a different slot", function()
		local slots = PlotSlots.new(4)
		slots:assign(1)
		slots:assign(2)
		slots:release(1)
		slots:assign(3) -- takes slot 1
		t.eq(slots:assign(1), 3)
	end)
end
