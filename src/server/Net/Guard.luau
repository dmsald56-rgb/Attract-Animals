--!strict
-- Guard: pure validation helpers and per-key token-bucket rate limiters (no Roblox APIs).
-- Every remote handler rate-limits first, then validates types/ranges, then checks ownership.

local Guard = {}

function Guard.isInt(v: any, min: number?, max: number?): boolean
	if typeof(v) ~= "number" or v ~= v or v % 1 ~= 0 then
		return false
	end
	if min and v < min then
		return false
	end
	if max and v > max then
		return false
	end
	return true
end

function Guard.isFiniteNumber(v: any): boolean
	return typeof(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function Guard.isString(v: any, maxLength: number): boolean
	return typeof(v) == "string" and #v > 0 and #v <= maxLength
end

function Guard.isOneOf(v: any, allowed: { [any]: any }): boolean
	return v ~= nil and allowed[v] ~= nil
end

local Limiter = {}
Limiter.__index = Limiter

export type Limiter = typeof(setmetatable(
	{} :: { burst: number, perSecond: number, clock: () -> number, buckets: { [any]: { tokens: number, at: number } } },
	Limiter
))

-- `burst` requests allowed at once, refilling at `perSecond`.
function Guard.newLimiter(burst: number, perSecond: number, clock: (() -> number)?): Limiter
	return setmetatable({ burst = burst, perSecond = perSecond, clock = clock or os.clock, buckets = {} }, Limiter)
end

function Limiter.allow(self: Limiter, key: any): boolean
	local now = self.clock()
	local bucket = self.buckets[key]
	if not bucket then
		bucket = { tokens = self.burst, at = now }
		self.buckets[key] = bucket
	else
		bucket.tokens = math.min(self.burst, bucket.tokens + (now - bucket.at) * self.perSecond)
		bucket.at = now
	end
	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

function Limiter.forget(self: Limiter, key: any)
	self.buckets[key] = nil
end

return Guard
