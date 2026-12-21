--!strict
-- Ecology predicates: named, data-driven questions about a plot, shared by server eligibility,
-- client hints and Lune tests (docs/GameDesign.md section 5). Pure: dependencies are passed in.
-- Distances are in grid cells; "beside" means orthogonally adjacent footprints; "reachable"
-- means connected to the woodland edge (back row) through cells animals can walk.
-- Animals enter from an off-grid entry row at z = SIZE, just behind the back fence.

local Predicates = {}
Predicates.__index = Predicates

export type Cell = { x: number, z: number }
export type SnapPlacement = { id: number, itemId: string, x: number, z: number, r: number, ripe: boolean? }
export type SnapFeature = { id: number, kind: string, x: number, z: number }
export type Snapshot = { placements: { SnapPlacement }, features: { SnapFeature } }

type Deps = { Grid: any, Reachability: any, Items: { [string]: any }, Features: { [string]: any } }
type Occupant = { def: any, id: number, isFeature: boolean }

export type P = typeof(setmetatable({} :: { deps: Deps, size: number }, Predicates))

function Predicates.new(deps: Deps): P
	return setmetatable({ deps = deps, size = deps.Grid.SIZE }, Predicates)
end

function Predicates.placementCells(self: P, p: SnapPlacement): { Cell }
	local def = self.deps.Items[p.itemId]
	return self.deps.Grid.cells(p.x, p.z, def.w, def.d, p.r)
end

function Predicates.featureCells(self: P, f: SnapFeature): { Cell }
	local def = self.deps.Features[f.kind]
	return self.deps.Grid.cells(f.x, f.z, def.w, def.d, 0)
end

-- Footprint centre in cell units (for facing / look targets).
function Predicates.placementCentre(self: P, p: SnapPlacement): Cell
	local def = self.deps.Items[p.itemId]
	local w, d = self.deps.Grid.rotatedSize(def.w, def.d, p.r)
	return { x = p.x + w / 2, z = p.z + d / 2 }
end

function Predicates.occupancy(self: P, snap: Snapshot): { [number]: Occupant }
	local occ: { [number]: Occupant } = {}
	for _, f in snap.features do
		local def = self.deps.Features[f.kind]
		if def then
			for _, c in self:featureCells(f) do
				occ[c.z * self.size + c.x] = { def = def, id = f.id, isFeature = true }
			end
		end
	end
	for _, p in snap.placements do
		local def = self.deps.Items[p.itemId]
		if def then
			for _, c in self:placementCells(p) do
				occ[c.z * self.size + c.x] = { def = def, id = p.id, isFeature = false }
			end
		end
	end
	return occ
end

function Predicates.animalBlocked(self: P, occ: { [number]: Occupant }): (number, number) -> boolean
	return function(x, z)
		local o = occ[z * self.size + x]
		return o ~= nil and o.def.blocksAnimals
	end
end

function Predicates.playerBlocked(self: P, occ: { [number]: Occupant }): (number, number) -> boolean
	return function(x, z)
		local o = occ[z * self.size + x]
		return o ~= nil and o.def.blocksPlayers
	end
end

local function backRow(size: number): { Cell }
	local row = {}
	for x = 0, size - 1 do
		table.insert(row, { x = x, z = size - 1 })
	end
	return row
end

function Predicates.animalReach(self: P, snap: Snapshot): { [number]: boolean }
	local occ = self:occupancy(snap)
	return self.deps.Reachability.flood(self.size, backRow(self.size), self:animalBlocked(occ))
end

function Predicates.findPlacement(_self: P, snap: Snapshot, id: number?): SnapPlacement?
	if id == nil then
		return nil
	end
	for _, p in snap.placements do
		if p.id == id then
			return p
		end
	end
	return nil
end

-- Named predicate: a ripe berry bush that animals can reach. Sorted by id (deterministic).
function Predicates.ripeReachableBushes(self: P, snap: Snapshot): { SnapPlacement }
	local reach = self:animalReach(snap)
	local out = {}
	for _, p in snap.placements do
		if p.itemId == "berry_bush" and p.ripe and self.deps.Reachability.touches(self.size, reach, self:placementCells(p)) then
			table.insert(out, p)
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

-- Named predicate: grass tufts beside the bush that animals can reach.
function Predicates.grassBeside(self: P, snap: Snapshot, bush: SnapPlacement): { SnapPlacement }
	local reach = self:animalReach(snap)
	local bushCells = self:placementCells(bush)
	local out = {}
	for _, p in snap.placements do
		if p.itemId == "grass_tuft" then
			local cells = self:placementCells(p)
			if self.deps.Grid.isBeside(bushCells, cells) and self.deps.Reachability.touches(self.size, reach, cells) then
				table.insert(out, p)
			end
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

-- True when a cell is orthogonally next to (not on) a footprint.
function Predicates.isNextTo(_self: P, cell: Cell, cells: { Cell }): boolean
	for _, c in cells do
		if c.x == cell.x and c.z == cell.z then
			return false
		end
	end
	for _, c in cells do
		if math.abs(c.x - cell.x) + math.abs(c.z - cell.z) == 1 then
			return true
		end
	end
	return false
end

-- Path for an animal from `from` (on the grid, or on the entry row z = SIZE; nil = any entry
-- cell) to the first walkable cell where isGoal holds. Includes the entry cell when entering.
function Predicates.pathTo(self: P, snap: Snapshot, from: Cell?, isGoal: (number, number) -> boolean): { Cell }?
	local occ = self:occupancy(snap)
	local blocked = self:animalBlocked(occ)
	local size = self.size
	local entering = from == nil or from.z >= size
	local starts: { Cell }
	if entering then
		if from then
			starts = { { x = from.x, z = size - 1 } }
		else
			starts = backRow(size)
		end
	else
		starts = { from :: Cell }
	end
	local path = self.deps.Reachability.path(size, starts, blocked, isGoal)
	if not path and entering and from then
		path = self.deps.Reachability.path(size, backRow(size), blocked, isGoal) -- try another gap
	end
	if path and entering then
		table.insert(path, 1, { x = path[1].x, z = size })
	end
	return path
end

-- Path to a walkable cell next to the given footprint.
function Predicates.pathNextTo(self: P, snap: Snapshot, from: Cell?, cells: { Cell }): { Cell }?
	return self:pathTo(snap, from, function(x, z)
		return self:isNextTo({ x = x, z = z }, cells)
	end)
end

-- Path back out to the entry row (leaving).
function Predicates.pathOut(self: P, snap: Snapshot, from: Cell): { Cell }?
	local size = self.size
	if from.z >= size then
		return { from }
	end
	local path = self:pathTo(snap, from, function(_, z)
		return z == size - 1
	end)
	if path then
		local last = path[#path]
		table.insert(path, { x = last.x, z = size })
	end
	return path
end

-- Named predicate: is a 2x2 dig spot anchored at (x, z) usable? Free cells, not the gate,
-- reachable by animals and by players.
function Predicates.isDigSpot(self: P, snap: Snapshot, x: number, z: number): boolean
	local Grid = self.deps.Grid
	if not Grid.fits(x, z, 2, 2, 0) then
		return false
	end
	local occ = self:occupancy(snap)
	local cells = Grid.cells(x, z, 2, 2, 0)
	for _, c in cells do
		if occ[c.z * self.size + c.x] then
			return false
		end
		if c.z == 0 and (c.x == Grid.GATE_X[1] or c.x == Grid.GATE_X[2]) then
			return false
		end
	end
	local animalReach = self.deps.Reachability.flood(self.size, backRow(self.size), self:animalBlocked(occ))
	if not self.deps.Reachability.touches(self.size, animalReach, cells) then
		return false
	end
	local gate = { { x = Grid.GATE_X[1], z = 0 }, { x = Grid.GATE_X[2], z = 0 } }
	local playerReach = self.deps.Reachability.flood(self.size, gate, self:playerBlocked(occ))
	return self.deps.Reachability.touches(self.size, playerReach, cells)
end

-- Best dig spot: usable and closest to the plot centre (reads well from the gate), ties by z, x.
function Predicates.chooseDigSpot(self: P, snap: Snapshot): Cell?
	local best: Cell? = nil
	local bestScore = math.huge
	local centre = self.size / 2
	for z = 0, self.size - 2 do
		for x = 0, self.size - 2 do
			if self:isDigSpot(snap, x, z) then
				local score = (x + 1 - centre) ^ 2 + (z + 1 - centre) ^ 2
				if score < bestScore then
					best, bestScore = { x = x, z = z }, score
				end
			end
		end
	end
	return best
end

return Predicates
