--!strict
-- ProfileSchema: pure save-format logic (no Roblox APIs, no requires).
-- Version history:
--   1 (2026-12-01): first schema - coins, inventory, grants, plot (placements, features),
--                   residents, journal, flags, tutorial, meta.
--   2 (2026-12-02, V6 A3): cash (exact decimal string, from coins), range (decimal string),
--                   crops { owned, beds, baitUnlocked, equipped }. `coins` stays until the M1
--                   ledger is retired (A5); only ever stored by the Studio memory adapter (D-019).
--   3 (2026-12-02, V6 A4): animals { [id]: catch record }, nextAnimalId, index { [speciesId]: true },
--                   receipts { { txn, animalId } }, rod { equipped, owned }, guarantee counters.
--   5 (2026-12-02, V7 B3): station (training station tier, 1 = Wooden, free).
--   4 (2026-12-02, V6 A5): capacity (pen size, starts at 4). `incomeAt` is runtime-only and is
--                   reset on every load (no offline earnings).
--   6 (2026-12-02, D-048): luckySnipes (Lucky Snipe charges, Robux). Dice-driven odds: animal
--                   sizes remapped to the 7 new sizes, mutations reduced to the single best of
--                   Silver / Gold / Ruby / Rainbow.
--   7 (2026-12-02): advent { year, opened, lastDay } (Christmas calendar, Core/Advent).
--   8 (2026-12-02): playtime (seconds played, for the plaza leaderboard).
--   9 (2026-12-02, C2, D-059): unseen { animalId } (catches not yet shown to the player: the
--                   "While you were away" card on the next join) and indexClaimed { [biomeId]: true }
--                   (Index area completion rewards). Additive: old saves get empty values.
--  10 (2026-12-02, C4, D-064): indexLog { [speciesId]: { n, s, f, b, nw } } (Index variant record,
--                   Core/IndexLog) and indexLogBackfill (true once for old saves: the server fills
--                   the log from the animals owned, then clears it). Additive.
--  11 (2026-12-02, C5, D-065): settings { [key]: value } (Config/Settings; the server sanitizes it
--                   with Core/Settings on load). Additive: old saves get defaults.
-- Rules: never persist world positions or server plot numbers; preserve unknown fields;
--        never downgrade data written by a newer version.

local ProfileSchema = {}

ProfileSchema.VERSION = 11

export type Placement = { id: number, itemId: string, x: number, z: number, r: number, placedAt: number }
export type Feature = { id: number, kind: string, x: number, z: number, filled: boolean?, lily: boolean?, madeBy: string? }

export type Profile = {
	version: number,
	coins: number,
	cash: string,
	range: string,
	crops: { owned: { [string]: number }, beds: { [string]: string }, baitUnlocked: { [string]: boolean }, equipped: string },
	animals: { [string]: any },
	nextAnimalId: number,
	capacity: number,
	station: number,
	luckySnipes: number,
	advent: { year: number, opened: number, lastDay: number },
	playtime: number,
	unseen: { string },
	indexClaimed: { [string]: boolean },
	indexLog: { [string]: any },
	indexLogBackfill: boolean,
	settings: { [string]: string },
	index: { [string]: boolean },
	receipts: { { txn: string, animalId: string } },
	rod: { equipped: number, owned: { [string]: boolean } },
	guarantee: { lifetimeCatches: number, hadLegendary: boolean, divineStreak: number },
	inventory: { [string]: number },
	grants: { [string]: boolean },
	plot: { nextId: number, placements: { Placement }, features: { Feature } },
	residents: { [string]: any },
	journal: { [string]: string },
	flags: { [string]: boolean },
	tutorial: { step: string, dismissed: boolean },
	ledger: { { t: number, delta: number, reason: string } },
	meta: { createdAt: number, savedAt: number },
	[string]: any, -- unknown fields from other versions are preserved
}

local function deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value :: any do
		out[deepCopy(k)] = deepCopy(v)
	end
	return out :: any
end
ProfileSchema.deepCopy = deepCopy

function ProfileSchema.defaults(now: number): Profile
	return {
		version = ProfileSchema.VERSION,
		coins = 0,
		cash = "0",
		range = "0",
		crops = { owned = {}, beds = {}, baitUnlocked = {}, equipped = "" },
		animals = {},
		nextAnimalId = 1,
		capacity = 4,
		station = 1,
		luckySnipes = 0,
		advent = { year = 0, opened = 0, lastDay = -1 },
		playtime = 0,
		unseen = {},
		indexClaimed = {},
		indexLog = {},
		indexLogBackfill = false,
		settings = {},
		index = {},
		receipts = {},
		rod = { equipped = 1, owned = { ["1"] = true } },
		guarantee = { lifetimeCatches = 0, hadLegendary = false, divineStreak = 0 },
		inventory = {},
		grants = {},
		plot = { nextId = 1, placements = {}, features = {} },
		residents = {},
		journal = {},
		flags = {},
		tutorial = { step = "plant_bush", dismissed = false },
		ledger = {}, -- last 50 coin changes { t, delta, reason } (Economy/Ledger)
		meta = { createdAt = now, savedAt = 0 },
	}
end

-- Migration steps: MIGRATIONS[n] upgrades a version-n profile to version n + 1.
-- Version 0 means "no version field" (pre-release data): fill in from defaults.
local MIGRATIONS: { [number]: (any, number) -> () } = {
	[0] = function(_data, _now)
		-- Nothing to transform; missing fields are filled by `repair` below.
	end,
	[1] = function(data, _now)
		-- V6: cash is an exact decimal string; carry the M1 coin balance over.
		if type(data.coins) == "number" and data.coins >= 0 and data.coins % 1 == 0 and data.coins < 1e15 then
			data.cash = string.format("%d", data.coins)
		end
	end,
	[2] = function(_data, _now)
		-- New V6 catch fields only; `repair` fills them from defaults.
	end,
	[3] = function(_data, _now)
		-- Pen capacity only; `repair` fills it from defaults.
	end,
	[4] = function(_data, _now)
		-- Training station tier only; `repair` fills it from defaults.
	end,
	[5] = function(data, _now)
		-- D-048: 10 sizes → 7, 5 stacking flags → one exclusive mutation (most valuable kept).
		if type(data.animals) ~= "table" then
			return
		end
		local sizeMap = {
			tiny = "normal", normal = "normal", big = "big", large = "large", huge = "huge",
			massive = "massive", titanic = "gigantic", colossal = "colossal", gargantuan = "colossal",
			cosmic_size = "colossal",
		}
		local flagRank = { silver = 1, shiny = 1, gold = 2, diamond = 3, cosmic = 4 }
		local flagNew = { "silver", "gold", "ruby", "rainbow" }
		for _, a in data.animals do
			if type(a) == "table" then
				if type(a.size) == "string" then
					a.size = sizeMap[a.size] or "normal"
				end
				if type(a.flags) == "table" then
					local best = 0
					for id, on in a.flags do
						if on == true and flagRank[id] then
							best = math.max(best, flagRank[id])
						end
					end
					a.flags = if best > 0 then { [flagNew[best]] = true } else {}
				end
			end
		end
	end,
	[6] = function(_data, _now)
		-- Advent calendar state only; `repair` fills it from defaults.
	end,
	[7] = function(_data, _now)
		-- Playtime only (starts at 0); `repair` fills it from defaults.
	end,
	[8] = function(_data, _now)
		-- C2: unseen catches + Index rewards (both start empty); `repair` fills them.
	end,
	[9] = function(data, _now)
		-- C4: the Index variant log starts empty; the server fills it once from the animals owned.
		data.indexLogBackfill = true
	end,
	[10] = function(_data, _now)
		-- C5: settings start empty (defaults); `repair` fills the table.
	end,
}

local function isDecimal(v: any): boolean
	return type(v) == "string" and (v == "0" or string.match(v, "^[1-9]%d*$") ~= nil)
end

-- Fills missing or wrongly-typed known fields from the template. Unknown keys are left untouched.
local function repair(data: any, template: any, path: string, notes: { string })
	for key, default in template do
		local current = data[key]
		if current == nil then
			data[key] = deepCopy(default)
		elseif type(current) ~= type(default) then
			table.insert(notes, ("%s%s: expected %s, got %s (reset)"):format(path, tostring(key), type(default), type(current)))
			data[key] = deepCopy(default)
		elseif type(default) == "table" and next(default) ~= nil and not (#default > 0) then
			-- Recurse into record-shaped tables (not lists or empty maps).
			repair(current, default, path .. tostring(key) .. ".", notes)
		end
	end
end

-- Turns raw stored data into a usable profile.
-- Returns status:
--   "new"      no stored data; fresh defaults
--   "ok"       loaded (possibly migrated / repaired; see notes)
--   "newer"    written by a newer version: do not use or save (would lose data)
--   "corrupt"  unreadable shape: do not overwrite; needs investigation
function ProfileSchema.migrate(raw: any, now: number): (string, Profile?, { string })
	local notes: { string } = {}
	if raw == nil then
		return "new", ProfileSchema.defaults(now), notes
	end
	if type(raw) ~= "table" then
		return "corrupt", nil, { "stored value is a " .. type(raw) }
	end
	local data = deepCopy(raw)
	local version = data.version
	if version == nil then
		version = 0
	end
	if type(version) ~= "number" or version % 1 ~= 0 or version < 0 then
		return "corrupt", nil, { "invalid version field" }
	end
	if version > ProfileSchema.VERSION then
		return "newer", nil, { ("data version %d is newer than %d"):format(version, ProfileSchema.VERSION) }
	end
	while version < ProfileSchema.VERSION do
		local step = MIGRATIONS[version]
		if not step then
			return "corrupt", nil, { "no migration from version " .. version }
		end
		step(data, now)
		version += 1
		table.insert(notes, "migrated to version " .. version)
	end
	data.version = ProfileSchema.VERSION
	repair(data, ProfileSchema.defaults(now), "", notes)
	-- Value sanity: coins are a non-negative integer.
	if data.coins ~= data.coins or data.coins < 0 or data.coins % 1 ~= 0 or data.coins > 1e12 then
		table.insert(notes, "coins: invalid value " .. tostring(data.coins) .. " (reset to 0)")
		data.coins = 0
	end
	if data.luckySnipes ~= data.luckySnipes or data.luckySnipes < 0 or data.luckySnipes % 1 ~= 0 or data.luckySnipes > 1e6 then
		table.insert(notes, "luckySnipes: invalid value " .. tostring(data.luckySnipes) .. " (reset to 0)")
		data.luckySnipes = 0
	end
	if type(data.playtime) ~= "number" or data.playtime ~= data.playtime or data.playtime < 0 or data.playtime == math.huge then
		table.insert(notes, "playtime: invalid (reset)")
		data.playtime = 0
	end
	-- unseen: a short list of animal id strings (anything else is dropped)
	local clean = {}
	for _, id in data.unseen do
		if type(id) == "string" and #id <= 20 and #clean < 10 then
			table.insert(clean, id)
		end
	end
	if #clean ~= #data.unseen then
		table.insert(notes, "unseen: invalid entries dropped")
	end
	data.unseen = clean
	-- indexClaimed: { [biomeId]: true } only
	local claimed = {}
	local dropped = false
	for k, v in data.indexClaimed do
		if type(k) == "string" and #k <= 30 and v == true then
			claimed[k] = true
		else
			dropped = true
		end
	end
	if dropped then
		table.insert(notes, "indexClaimed: invalid entries dropped")
	end
	data.indexClaimed = claimed
	-- indexLog: { [speciesId]: { n: count, s: {[size]=true}, f: {[flag]=true}, b?, nw? } }
	local logClean = {}
	local logDropped = false
	for k, e in data.indexLog do
		if type(k) == "string" and #k <= 30 and type(e) == "table" and type(e.n) == "number" and e.n >= 0 and e.n == e.n and e.n < 1e9
			and type(e.s) == "table" and type(e.f) == "table" then
			if e.b ~= nil and (type(e.b) ~= "table" or type(e.b.sz) ~= "string" or type(e.b.o) ~= "number") then
				e.b = nil
			end
			if e.nw ~= nil and e.nw ~= true then
				e.nw = nil
			end
			logClean[k] = e
		else
			logDropped = true
		end
	end
	if logDropped then
		table.insert(notes, "indexLog: invalid entries dropped")
	end
	data.indexLog = logClean
	-- settings: short string keys and values only (Core/Settings checks the exact values on load)
	local settingsClean = {}
	for k, v in data.settings do
		if type(k) == "string" and #k <= 16 and type(v) == "string" and #v <= 16 then
			settingsClean[k] = v
		end
	end
	data.settings = settingsClean
	local adv = data.advent
	if type(adv.opened) ~= "number" or adv.opened < 0 or adv.opened > 64 or adv.opened % 1 ~= 0 then
		table.insert(notes, "advent: invalid opened count (reset)")
		data.advent = { year = 0, opened = 0, lastDay = -1 }
	end
	for _, field in { "cash", "range" } do
		if not isDecimal(data[field]) then
			table.insert(notes, ("%s: invalid value %s (reset to 0)"):format(field, tostring(data[field])))
			data[field] = "0"
		end
	end
	return "ok", data :: Profile, notes
end

-- Can this value be written to a DataStore? (C1) Tables must be arrays 1..n or have only string
-- keys; numbers must be finite; no functions/userdata. Returns ok, path of the first problem.
function ProfileSchema.storable(value: any, path: string?): (boolean, string?)
	local here = path or "profile"
	local kind = type(value)
	if kind == "number" then
		local finite = value == value and value ~= math.huge and value ~= -math.huge
		return finite, if finite then nil else here
	elseif kind == "string" or kind == "boolean" or kind == "nil" then
		return true, nil
	elseif kind ~= "table" then
		return false, here
	end
	local n = #value
	local count, stringKeys = 0, 0
	for k, v in value do
		count += 1
		if type(k) == "string" then
			stringKeys += 1
		elseif not (type(k) == "number" and k % 1 == 0 and k >= 1 and k <= n) then
			return false, here .. "[" .. tostring(k) .. "]"
		end
		local ok, bad = ProfileSchema.storable(v, here .. "." .. tostring(k))
		if not ok then
			return false, bad
		end
	end
	if stringKeys > 0 and stringKeys ~= count then
		return false, here .. " (mixed keys)"
	end
	return true, nil
end

return table.freeze(ProfileSchema)
