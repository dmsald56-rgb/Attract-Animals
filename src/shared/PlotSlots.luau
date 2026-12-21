--!strict
-- PlotSlots: pure allocator for the fixed set of plot slots on a server.
-- Assignment never yields, so two players joining at the same moment can never share a slot.
-- The slot number is server-local and is never saved (saves use plot-local cells).

local PlotSlots = {}
PlotSlots.__index = PlotSlots

export type PlotSlots = typeof(setmetatable(
	{} :: { count: number, owners: { [number]: number }, slotByUser: { [number]: number } },
	PlotSlots
))

function PlotSlots.new(count: number): PlotSlots
	assert(count >= 1, "PlotSlots needs at least one slot")
	return setmetatable({ count = count, owners = {}, slotByUser = {} }, PlotSlots)
end

-- Returns the user's slot (existing or newly assigned), or nil when every slot is taken.
function PlotSlots.assign(self: PlotSlots, userId: number): number?
	local existing = self.slotByUser[userId]
	if existing then
		return existing
	end
	for slot = 1, self.count do
		if self.owners[slot] == nil then
			self.owners[slot] = userId
			self.slotByUser[userId] = slot
			return slot
		end
	end
	return nil
end

function PlotSlots.release(self: PlotSlots, userId: number): number?
	local slot = self.slotByUser[userId]
	if slot then
		self.slotByUser[userId] = nil
		self.owners[slot] = nil
	end
	return slot
end

function PlotSlots.slotOf(self: PlotSlots, userId: number): number?
	return self.slotByUser[userId]
end

function PlotSlots.ownerOf(self: PlotSlots, slot: number): number?
	return self.owners[slot]
end

function PlotSlots.freeCount(self: PlotSlots): number
	local free = 0
	for slot = 1, self.count do
		if self.owners[slot] == nil then
			free += 1
		end
	end
	return free
end

return PlotSlots
