--!strict
return function(t: any, M: any)
	local Guard = M.Guard

	t.test("limiter allows a burst, then refuses until refilled", function()
		local now = 0
		local limiter = Guard.newLimiter(2, 0.5, function()
			return now
		end)
		t.ok(limiter:allow("p"))
		t.ok(limiter:allow("p"))
		t.ok(not limiter:allow("p"), "burst exhausted")
		now += 1 -- +0.5 token
		t.ok(not limiter:allow("p"))
		now += 1 -- +1 token total
		t.ok(limiter:allow("p"))
	end)

	t.test("limiter tracks keys separately and can forget them", function()
		local now = 0
		local limiter = Guard.newLimiter(1, 0, function()
			return now
		end)
		t.ok(limiter:allow("a"))
		t.ok(limiter:allow("b"))
		t.ok(not limiter:allow("a"))
		limiter:forget("a")
		t.ok(limiter:allow("a"))
	end)

	t.test("isInt checks type, NaN, fraction and range", function()
		t.ok(Guard.isInt(3, 0, 11))
		t.ok(not Guard.isInt(12, 0, 11))
		t.ok(not Guard.isInt(-1, 0))
		t.ok(not Guard.isInt(0 / 0))
		t.ok(not Guard.isInt(2.5))
		t.ok(not Guard.isInt("2"))
	end)

	t.test("isFiniteNumber rejects NaN and infinity", function()
		t.ok(Guard.isFiniteNumber(1.5))
		t.ok(not Guard.isFiniteNumber(math.huge))
		t.ok(not Guard.isFiniteNumber(0 / 0))
	end)

	t.test("isString enforces non-empty and max length", function()
		t.ok(Guard.isString("bush", 32))
		t.ok(not Guard.isString("", 32))
		t.ok(not Guard.isString(string.rep("a", 33), 32))
		t.ok(not Guard.isString(5, 32))
	end)

	t.test("isOneOf only accepts listed keys", function()
		local allowed = { dismiss = true, resume = true }
		t.ok(Guard.isOneOf("dismiss", allowed))
		t.ok(not Guard.isOneOf("hack", allowed))
		t.ok(not Guard.isOneOf(nil, allowed))
	end)
end
