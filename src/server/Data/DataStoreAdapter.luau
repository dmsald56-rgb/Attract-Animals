--!strict
-- DataStoreAdapter (C1): saves profiles in a Roblox DataStore with the same lease semantics as
-- MemoryAdapter (vault "Session Locking and Profile Libraries", "Saving Correctly - Autosave and
-- BindToClose"). Each key holds { data = profile, lease = { token, expiresAt } | nil }; every write
-- is an UpdateAsync that first checks the lease token, so two servers can never both write a key.
-- Studio needs Game Settings → Security → "Enable Studio Access to API Services" on a published place.

local DataStoreService = game:GetService("DataStoreService")

local DataStoreAdapter = {}
DataStoreAdapter.__index = DataStoreAdapter

export type DataStoreAdapter = typeof(setmetatable(
	{} :: { name: string, label: string, store: GlobalDataStore },
	DataStoreAdapter
))

type Stored = { data: any, lease: { token: string, expiresAt: number }? }

function DataStoreAdapter.new(storeName: string): DataStoreAdapter
	return setmetatable({
		name = "datastore",
		label = "DataStore " .. storeName .. " (progress is saved)",
		store = DataStoreService:GetDataStore(storeName),
	}, DataStoreAdapter)
end

-- Is the DataStore reachable from this server? (false in Studio without API access)
function DataStoreAdapter.available(storeName: string): (boolean, string?)
	local ok, err = pcall(function()
		DataStoreService:GetDataStore(storeName):GetAsync("__probe")
	end)
	return ok, if ok then nil else tostring(err)
end

-- "ready", data | "locked", nil | "failed", message
function DataStoreAdapter.load(self: DataStoreAdapter, key: string, token: string, leaseSeconds: number): (string, any)
	local status, data = "failed", nil
	local ok, err = pcall(function()
		self.store:UpdateAsync(key, function(old: Stored?)
			local now = os.time()
			local record: Stored = old or { data = nil, lease = nil }
			if record.lease and record.lease.token ~= token and record.lease.expiresAt > now then
				status, data = "locked", nil
				return nil -- cancel: leave the other session's record untouched
			end
			record.lease = { token = token, expiresAt = now + leaseSeconds }
			status, data = "ready", record.data
			return record
		end)
	end)
	if not ok then
		return "failed", tostring(err)
	end
	return status, data
end

-- Writes only while holding the lease. false, "lost" = another session owns the key.
function DataStoreAdapter.save(self: DataStoreAdapter, key: string, token: string, data: any, release: boolean, leaseSeconds: number): (boolean, string?)
	local result: string? = nil
	local ok, err = pcall(function()
		self.store:UpdateAsync(key, function(old: Stored?)
			if not old or not old.lease or old.lease.token ~= token then
				result = "lost"
				return nil
			end
			old.data = data
			old.lease = if release then nil else { token = token, expiresAt = os.time() + leaseSeconds }
			result = nil
			return old
		end)
	end)
	if not ok then
		return false, tostring(err)
	end
	if result then
		return false, result
	end
	return true, nil
end

-- Drops the lease without changing the data.
function DataStoreAdapter.release(self: DataStoreAdapter, key: string, token: string): boolean
	local released = false
	pcall(function()
		self.store:UpdateAsync(key, function(old: Stored?)
			if not old or not old.lease or old.lease.token ~= token then
				return nil
			end
			old.lease = nil
			released = true
			return old
		end)
	end)
	return released
end

return DataStoreAdapter
