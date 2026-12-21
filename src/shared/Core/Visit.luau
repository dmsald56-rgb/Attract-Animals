--!strict
-- Visit: who may visit which plot (B5, V6 §6: visitors inspect; edits, sales, training and income
-- stay owner-only, which every owner action enforces by acting only on the caller's own profile
-- and plot). Pure, no requires.
--   owners[slot] = owner UserId (nil = open plot); `from` = the visitor's UserId.

local Visit = {}

export type Owners = { [number]: number }

-- ok, reason (a short player-facing line when refused)
function Visit.canVisit(owners: Owners, plotCount: number, from: number, slot: any): (boolean, string?)
	if type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > plotCount then
		return false, "That plot doesn't exist"
	end
	local owner = owners[slot]
	if owner == nil then
		return false, "Nobody lives there right now"
	end
	if owner == from then
		return false, "That's your own habitat"
	end
	return true, nil
end

-- Players to send home when `leaving` leaves: everyone visiting them.
-- visiting[userId] = owner UserId being visited.
function Visit.strandedBy(visiting: { [number]: number }, leaving: number): { number }
	local out = {}
	for who, owner in visiting do
		if owner == leaving then
			table.insert(out, who)
		end
	end
	table.sort(out)
	return out
end

return Visit
