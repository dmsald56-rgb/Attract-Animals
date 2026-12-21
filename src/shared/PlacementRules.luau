--!strict
-- PlacementRules: pure validation of a place/move request against a plot's placements.
-- Shared by the server (authoritative) and the client (instant preview feedback), and tested
-- in Lune. Pure module: dependencies (Grid, Reachability, Items) are passed to `new`.
--
-- Rules (docs/GameDesign.md section 6):
--   * footprint inside the plot, not overlapping another item
--   * the 2-cell gate on the front edge stays clear
--   * every essential item stays reachable on foot from the gate (player route)
--   * every essential item stays reachable from the woodland edge (animal route)

local PlacementRules = {}
PlacementRules.__index = PlacementRules

export type Placement = { id: number, itemId: string, x: number, z: number, r: number }
export type FeatureRef = { kind: string, x: number, z: number }
export type Request = { itemId: string, x: number, z: number, r: number, movingId: number? }

type Deps = { Grid: any, Reachability: any, Items: { [string]: any }, Features: { [string]: any }? }

export type Rules = typeof(setmetatable({} :: { deps: Deps }, PlacementRules))

function PlacementRules.new(deps: Deps): Rules
	return setmetatable({ deps = deps }, PlacementRules)
end

local function isInt(v: any): boolean
	return typeof(v) == "number" and v == v and v % 1 == 0
end

-- Returns true, or false plus a short player-facing reason.
-- `features` (animal-made hollows, ponds...) occupy cells and must stay reachable too.
function PlacementRules.validate(self: Rules, placements: { Placement }, request: Request, features: { FeatureRef }?): (boolean, string?)
	local Grid, Reachability, Items = self.deps.Grid, self.deps.Reachability, self.deps.Items
	local def = Items[request.itemId]
	if not def then
		return false, "Unknown item"
	end
	if not (isInt(request.x) and isInt(request.z) and isInt(request.r)) or request.r < 0 or request.r > 3 then
		return false, "That spot is outside your plot"
	end
	if not def.rotatable and request.r ~= 0 then
		return false, "This can't be rotated"
	end
	if not Grid.fits(request.x, request.z, def.w, def.d, request.r) then
		return false, "That spot is outside your plot"
	end

	local size = Grid.SIZE
	local candidateCells = Grid.cells(request.x, request.z, def.w, def.d, request.r)
	for _, c in candidateCells do
		if c.z == 0 and (c.x == Grid.GATE_X[1] or c.x == Grid.GATE_X[2]) then
			return false, "Keep the gate clear"
		end
	end

	-- Occupancy after the change (the moving item is left out of its old spot).
	type Entry = { def: any, cells: { { x: number, z: number } }, isCandidate: boolean }
	local entries: { Entry } = {}
	local occupied: { [number]: Entry } = {}
	local function add(entry: Entry): boolean
		for _, c in entry.cells do
			local key = c.z * size + c.x
			if occupied[key] then
				return false
			end
		end
		for _, c in entry.cells do
			occupied[c.z * size + c.x] = entry
		end
		table.insert(entries, entry)
		return true
	end
	local featureDefs = self.deps.Features or {}
	for _, f in features or {} do
		local fdef = featureDefs[f.kind]
		if fdef then
			add({ def = fdef, cells = Grid.cells(f.x, f.z, fdef.w, fdef.d, 0), isCandidate = false })
		end
	end
	for _, p in placements do
		if p.id ~= request.movingId then
			local pdef = Items[p.itemId]
			if pdef then
				add({ def = pdef, cells = Grid.cells(p.x, p.z, pdef.w, pdef.d, p.r), isCandidate = false })
			end
		end
	end
	if not add({ def = def, cells = candidateCells, isCandidate = true }) then
		return false, "Something is already there"
	end

	-- Player route from the gate.
	local gateStarts = { { x = Grid.GATE_X[1], z = 0 }, { x = Grid.GATE_X[2], z = 0 } }
	local playerReach = Reachability.flood(size, gateStarts, function(x, z)
		local e = occupied[z * size + x]
		return e ~= nil and e.def.blocksPlayers
	end)
	-- Animal route from the woodland edge (back row).
	local backStarts = {}
	for x = 0, size - 1 do
		table.insert(backStarts, { x = x, z = size - 1 })
	end
	local animalReach = Reachability.flood(size, backStarts, function(x, z)
		local e = occupied[z * size + x]
		return e ~= nil and e.def.blocksAnimals
	end)

	for _, e in entries do
		if e.def.essential then
			if not Reachability.touches(size, playerReach, e.cells) then
				return false, if e.isCandidate then "You couldn't walk to it there" else ("That blocks the path to your %s"):format(e.def.name:lower())
			end
			if not Reachability.touches(size, animalReach, e.cells) then
				return false, if e.isCandidate then "Animals couldn't reach it there" else ("Animals couldn't reach your %s"):format(e.def.name:lower())
			end
		end
	end
	return true, nil
end

return PlacementRules
