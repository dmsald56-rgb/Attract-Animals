--!strict
-- Leaderboard: rows for the plaza board (owner, 2026-12-02): Playtime, Money and Rarest pet of the
-- players in this server. Pure: compare functions and the rarity benchmark are passed in.

local Leaderboard = {}

export type Row = { name: string, value: any, text: string }

-- Top `n` rows by `better(a, b)` (true when a ranks above b); ties keep name order.
function Leaderboard.top(rows: { Row }, better: (any, any) -> boolean, n: number): { Row }
	local copy = table.clone(rows)
	table.sort(copy, function(a, b)
		if better(a.value, b.value) then
			return true
		elseif better(b.value, a.value) then
			return false
		end
		return a.name < b.name
	end)
	local out = {}
	for i = 1, math.min(n, #copy) do
		out[i] = copy[i]
	end
	return out
end

-- "45s", "12m", "3h 05m", "2d 4h"
function Leaderboard.playtime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s < 60 then
		return s .. "s"
	elseif s < 3600 then
		return (s // 60) .. "m"
	elseif s < 86400 then
		return ("%dh %02dm"):format(s // 3600, (s // 60) % 60)
	end
	return ("%dd %dh"):format(s // 86400, (s // 3600) % 24)
end

-- The rarest animal in a profile's animals map: the lowest benchmark probability
-- (benchmark(grade, size, flags) → p). Returns the record and p, or nil.
function Leaderboard.rarest(animals: { [string]: any }, benchmark: (number, string, { [string]: boolean }) -> number): (any?, number)
	local best, bestP = nil, math.huge
	local ids = {}
	for id in animals do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local a = animals[id]
		local ok, p = pcall(benchmark, a.grade, a.size, a.flags or {})
		if ok and p < bestP then
			best, bestP = a, p
		end
	end
	return best, bestP
end

return Leaderboard
