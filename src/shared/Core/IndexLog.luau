--!strict
-- IndexLog: the Index variant record per species (C4, D-064). Pure: the Traits api and the size /
-- mutation lists are passed in. profile.indexLog[speciesId] = {
--   n  = catches of this species (ever, selling doesn't lower it),
--   s  = { [sizeId]: true } sizes found,  f = { [flagId]: true } mutations found,
--   b  = { sz, f?, o } best catch by the collection benchmark (o = "1 in o"),
--   nw = true while the species is NEW (discovered, area not opened in the Index since) }
--   record(profile, record, markNew?)  after a committed catch (Catch.apply)
--   backfill(profile)                  once, from the animals owned (old saves, no NEW stickers)
--   markViewed(profile, speciesIds)    clears NEW; returns how many were cleared
--   newCount, variantsFound, variantsPerSpecies
-- Every species has #sizes + #mutations variants (7 + 4 = 11; 1,980 for 180 species).

local IndexLog = {}

export type Entry = { n: number, s: { [string]: boolean }, f: { [string]: boolean }, b: { sz: string, f: string?, o: number }?, nw: boolean? }

function IndexLog.new(deps: { Traits: any, Sizes: { { id: string } }, Flags: { { id: string } } })
	local traits = deps.Traits
	local validSize: { [string]: boolean } = {}
	for _, s in deps.Sizes do
		validSize[s.id] = true
	end
	local validFlag: { [string]: boolean } = {}
	for _, f in deps.Flags do
		validFlag[f.id] = true
	end

	local api = {}

	local function log(profile: any): { [string]: Entry }
		if type(profile.indexLog) ~= "table" then
			profile.indexLog = {}
		end
		return profile.indexLog
	end

	local function flagOf(record: any): string?
		if type(record.flags) == "table" then
			for id, on in record.flags do
				if on == true and validFlag[id] then
					return id
				end
			end
		end
		return nil
	end

	function api.record(profile: any, record: any, markNew: boolean?)
		local entries = log(profile)
		local e = entries[record.species]
		if not e then
			e = { n = 0, s = {}, f = {} }
			if markNew then
				e.nw = true
			end
			entries[record.species] = e
		end
		e.n += 1
		if validSize[record.size] then
			e.s[record.size] = true
		end
		local flag = flagOf(record)
		if flag then
			e.f[flag] = true
		end
		if validSize[record.size] then
			local p = traits.benchmark(tonumber(record.grade) or 1, record.size, if flag then { [flag] = true } else {})
			local o = if p > 0 then math.max(1, math.floor(1 / p + 0.5)) else 1
			if not e.b or o > e.b.o then
				e.b = { sz = record.size, f = flag, o = o }
			end
		end
	end

	function api.backfill(profile: any)
		local ids = {}
		for id in profile.animals or {} do
			table.insert(ids, id)
		end
		table.sort(ids) -- deterministic
		for _, id in ids do
			api.record(profile, profile.animals[id], false)
		end
	end

	function api.markViewed(profile: any, speciesIds: { string }): number
		local entries = log(profile)
		local n = 0
		for _, id in speciesIds do
			local e = entries[id]
			if e and e.nw then
				e.nw = nil
				n += 1
			end
		end
		return n
	end

	function api.newCount(profile: any): number
		local n = 0
		for _, e in log(profile) do
			if e.nw then
				n += 1
			end
		end
		return n
	end

	function api.variantsPerSpecies(): number
		return #deps.Sizes + #deps.Flags
	end

	function api.variantsFound(profile: any): number
		local n = 0
		for _, e in log(profile) do
			for _ in e.s do
				n += 1
			end
			for _ in e.f do
				n += 1
			end
		end
		return n
	end

	return api
end

return IndexLog
