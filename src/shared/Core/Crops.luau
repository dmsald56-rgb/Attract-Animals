--!strict
-- Crops: permanent bait plants on a player's crop beds (V6 §6, §3 step 2). Pure: the bait table
-- and bed count are passed in; all rules work on the profile's `crops` record:
--   owned        { [plantId]: count }   plants the player owns (placed + not placed)
--   beds         { [bedKey]: plantId }  bedKey = tostring(bed index), so saves never hold sparse arrays
--   baitUnlocked { [plantId]: true }    permanent: set by the first placement, never removed
--   equipped     plantId or ""          the bait used for casting
-- Owned plants and unlocked bait are separate states (a stored carrot still counts as carrot bait).
-- Plants grow instantly; there are no timers.

export type CropState = {
	owned: { [string]: number },
	beds: { [string]: string },
	baitUnlocked: { [string]: boolean },
	equipped: string,
}

export type Deps = { bait: { { tier: number, id: string, name: string } }, bedCount: number }

local Crops = {}

function Crops.new(deps: Deps)
	local tierOf: { [string]: number } = {}
	local nameOf: { [string]: string } = {}
	for _, b in deps.bait do
		tierOf[b.id] = b.tier
		nameOf[b.id] = b.name
	end
	local api = {}

	function api.isPlant(plantId: any): boolean
		return type(plantId) == "string" and tierOf[plantId] ~= nil
	end

	function api.tier(plantId: string): number
		return tierOf[plantId] or 0
	end

	function api.name(plantId: string): string
		return nameOf[plantId] or plantId
	end

	function api.placedCount(state: CropState, plantId: string): number
		local n = 0
		for _, id in state.beds do
			if id == plantId then
				n += 1
			end
		end
		return n
	end

	function api.unplaced(state: CropState, plantId: string): number
		return math.max(0, (state.owned[plantId] or 0) - api.placedCount(state, plantId))
	end

	-- Highest-tier plant the player can still place, or nil.
	function api.bestUnplaced(state: CropState): string?
		local best: string? = nil
		for id in state.owned do
			if api.unplaced(state, id) > 0 and (best == nil or tierOf[id] > tierOf[best :: string]) then
				best = id
			end
		end
		return best
	end

	-- Lowest-numbered empty bed, or nil when every bed is planted.
	function api.firstEmptyBed(state: CropState): number?
		for bed = 1, deps.bedCount do
			if not state.beds[tostring(bed)] then
				return bed
			end
		end
		return nil
	end

	function api.equippedTier(state: CropState): number
		return if state.equipped ~= "" then (tierOf[state.equipped] or 0) else 0
	end

	-- Adds an owned plant (starter grant or purchase).
	function api.grant(state: CropState, plantId: string)
		assert(tierOf[plantId], "unknown plant " .. tostring(plantId))
		state.owned[plantId] = (state.owned[plantId] or 0) + 1
	end

	-- Plants on an empty bed. Returns ok, reason, { unlocked: boolean, equipped: boolean }.
	function api.plant(state: CropState, bed: number, plantId: string): (boolean, string?, { unlocked: boolean, equipped: boolean }?)
		if type(bed) ~= "number" or bed % 1 ~= 0 or bed < 1 or bed > deps.bedCount then
			return false, "No such crop bed", nil
		end
		if not api.isPlant(plantId) then
			return false, "Unknown plant", nil
		end
		local key = tostring(bed)
		if state.beds[key] then
			return false, "That bed already has a plant", nil
		end
		if api.unplaced(state, plantId) < 1 then
			return false, ("You have no %s to plant"):format(nameOf[plantId]), nil
		end
		state.beds[key] = plantId
		local unlocked = not state.baitUnlocked[plantId]
		state.baitUnlocked[plantId] = true
		-- Equip the new bait when nothing is equipped or it is better than the current one.
		local equipped = false
		if state.equipped == "" or tierOf[plantId] > api.equippedTier(state) then
			state.equipped = plantId
			equipped = true
		end
		return true, nil, { unlocked = unlocked, equipped = equipped }
	end

	-- Takes a plant back to the bag. Its bait stays unlocked (and equipped).
	function api.store(state: CropState, bed: number): (boolean, string?)
		local key = if type(bed) == "number" and bed % 1 == 0 then tostring(bed) else nil
		if not key or not state.beds[key] then
			return false, "That bed is empty"
		end
		state.beds[key] = nil
		return true, nil
	end

	function api.equip(state: CropState, plantId: string): (boolean, string?)
		if not api.isPlant(plantId) then
			return false, "Unknown plant"
		end
		if not state.baitUnlocked[plantId] then
			return false, ("Plant a %s first to unlock its bait"):format(nameOf[plantId])
		end
		state.equipped = plantId
		return true, nil
	end

	-- Repairs loaded data: unknown plants and bad beds are removed; beds beyond the owned count
	-- return to the bag; an equipped bait must be unlocked. Returns notes.
	function api.sanitize(state: CropState): { string }
		local notes = {}
		for id, count in state.owned do
			if not tierOf[id] or type(count) ~= "number" or count < 0 or count % 1 ~= 0 then
				table.insert(notes, "dropped owned plant " .. tostring(id))
				state.owned[id] = nil
			end
		end
		for key, id in state.beds do
			local bed = tonumber(key)
			if not bed or bed % 1 ~= 0 or bed < 1 or bed > deps.bedCount or not tierOf[id] then
				table.insert(notes, "cleared bed " .. tostring(key))
				state.beds[key] = nil
			end
		end
		for id in tierOf do
			local extra = api.placedCount(state, id) - (state.owned[id] or 0)
			if extra > 0 then
				for key, bedId in state.beds do
					if extra <= 0 then
						break
					end
					if bedId == id then
						state.beds[key] = nil
						extra -= 1
						table.insert(notes, "unplaced extra " .. id .. " from bed " .. key)
					end
				end
			end
		end
		for id in state.baitUnlocked do
			if not tierOf[id] then
				state.baitUnlocked[id] = nil
			end
		end
		if state.equipped ~= "" and not state.baitUnlocked[state.equipped] then
			table.insert(notes, "unequipped locked bait " .. state.equipped)
			state.equipped = ""
		end
		return notes
	end

	return api
end

return Crops
