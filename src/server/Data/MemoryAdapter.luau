--!strict
-- MemoryAdapter: in-memory profile store with the same lease semantics as the planned
-- DataStoreAdapter (M2.3). Pure Luau (clock injectable) so it runs in Lune tests.
--
-- TEST DATA ONLY: contents live as long as the server. A player who leaves and rejoins the
-- SAME server keeps their data; stopping Play mode erases everything.

local MemoryAdapter = {}
MemoryAdapter.__index = MemoryAdapter

type Record = { data: any, lease: { token: string, expiresAt: number }? }

export type MemoryAdapter = typeof(setmetatable(
	{} :: { name: string, label: string, records: { [string]: Record }, clock: () -> number, failNextLoads: number },
	MemoryAdapter
))

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[deepCopy(k)] = deepCopy(v)
	end
	return out
end

function MemoryAdapter.new(clock: (() -> number)?): MemoryAdapter
	return setmetatable({
		name = "memory",
		label = "TEST DATA (memory, not saved after the server stops)",
		records = {},
		clock = clock or os.time,
		failNextLoads = 0, -- test hook: simulate load failures
	}, MemoryAdapter)
end

-- Loads and takes the lease in one step.
-- Returns "ready", data (nil for a new player) | "locked", nil | "failed", errorMessage
function MemoryAdapter.load(self: MemoryAdapter, key: string, token: string, leaseSeconds: number): (string, any)
	if self.failNextLoads > 0 then
		self.failNextLoads -= 1
		return "failed", "simulated load failure"
	end
	local now = self.clock()
	local record = self.records[key]
	if record and record.lease and record.lease.token ~= token and record.lease.expiresAt > now then
		return "locked", nil
	end
	if not record then
		record = { data = nil, lease = nil }
		self.records[key] = record
	end
	record.lease = { token = token, expiresAt = now + leaseSeconds }
	return "ready", deepCopy(record.data)
end

-- Saves only while holding the lease (fenced by token). `release` drops the lease afterwards.
-- Returns true | false, reason ("lost" = another session owns the key; stop writing).
function MemoryAdapter.save(self: MemoryAdapter, key: string, token: string, data: any, release: boolean, leaseSeconds: number): (boolean, string?)
	local record = self.records[key]
	if not record or not record.lease or record.lease.token ~= token then
		return false, "lost"
	end
	record.data = deepCopy(data)
	if release then
		record.lease = nil
	else
		record.lease.expiresAt = self.clock() + leaseSeconds
	end
	return true, nil
end

-- Drops the lease without writing data (used when a loaded profile must not be touched).
function MemoryAdapter.release(self: MemoryAdapter, key: string, token: string): boolean
	local record = self.records[key]
	if record and record.lease and record.lease.token == token then
		record.lease = nil
		return true
	end
	return false
end

return MemoryAdapter
