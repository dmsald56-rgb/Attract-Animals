--!strict
return function(t: any, M: any)
	local MemoryAdapter = M.MemoryAdapter

	local function fakeClock()
		local now = 0
		return function()
			return now
		end, function(seconds: number)
			now += seconds
		end
	end

	t.test("a new key loads as ready with no data", function()
		local store = MemoryAdapter.new()
		local status, data = store:load("p1", "a", 300)
		t.eq(status, "ready")
		t.eq(data, nil)
	end)

	t.test("a second session is locked out while the lease is held", function()
		local store = MemoryAdapter.new()
		store:load("p1", "a", 300)
		t.eq((store:load("p1", "b", 300)), "locked")
	end)

	t.test("release lets the next session load the saved data", function()
		local store = MemoryAdapter.new()
		store:load("p1", "a", 300)
		t.ok(store:save("p1", "a", { coins = 20 }, true, 300))
		local status, data = store:load("p1", "b", 300)
		t.eq(status, "ready")
		t.eq(data.coins, 20)
	end)

	t.test("an expired lease can be taken over", function()
		local clock, advance = fakeClock()
		local store = MemoryAdapter.new(clock)
		store:load("p1", "a", 300)
		advance(301)
		t.eq((store:load("p1", "b", 300)), "ready")
	end)

	t.test("saves are fenced: the old session gets 'lost'", function()
		local clock, advance = fakeClock()
		local store = MemoryAdapter.new(clock)
		store:load("p1", "a", 300)
		advance(301)
		store:load("p1", "b", 300)
		local ok, reason = store:save("p1", "a", { coins = 999 }, false, 300)
		t.eq(ok, false)
		t.eq(reason, "lost")
	end)

	t.test("autosave renews the lease", function()
		local clock, advance = fakeClock()
		local store = MemoryAdapter.new(clock)
		store:load("p1", "a", 300)
		advance(200)
		store:save("p1", "a", { coins = 1 }, false, 300)
		advance(200) -- 400 s after load, 200 s after the renewal
		t.eq((store:load("p1", "b", 300)), "locked")
	end)

	t.test("stored data is a copy, not a shared table", function()
		local store = MemoryAdapter.new()
		store:load("p1", "a", 300)
		local profile = { coins = 5 }
		store:save("p1", "a", profile, true, 300)
		profile.coins = 500
		local _, data = store:load("p1", "b", 300)
		t.eq(data.coins, 5)
	end)

	t.test("release without writing keeps the stored data", function()
		local store = MemoryAdapter.new()
		store:load("p1", "a", 300)
		store:save("p1", "a", { coins = 3 }, false, 300)
		t.ok(store:release("p1", "a"))
		local status, data = store:load("p1", "b", 300)
		t.eq(status, "ready")
		t.eq(data.coins, 3)
		t.ok(not store:release("p1", "a"), "stale token cannot release")
	end)

	t.test("simulated failures report 'failed'", function()
		local store = MemoryAdapter.new()
		store.failNextLoads = 1
		t.eq((store:load("p1", "a", 300)), "failed")
		t.eq((store:load("p1", "a", 300)), "ready")
	end)
end
