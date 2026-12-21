--!strict
-- Grid: pure plot-grid math (no Roblox APIs, no requires) so it runs in Studio and in Lune tests.
--
-- Plot-local cells: x = 0..SIZE-1 left -> right as seen from the gate looking into the plot,
--                   z = 0..SIZE-1 front (gate) -> back (woodland edge).
-- A footprint is anchored at its minimum corner cell (x, z); rotation r is 0..3 quarter turns.
-- Offsets are in studs relative to the plot centre: `right` along the plot's RightVector,
-- `forward` along its LookVector (into the plot, toward the woodland).

local Grid = {}

Grid.CELL = 4 -- studs per cell
Grid.SIZE = 12 -- cells per side (48 studs)
Grid.GATE_X = { 5, 6 } -- 2-cell gate opening on the front edge (z = 0)

export type Cell = { x: number, z: number }

function Grid.isInt(v: any): boolean
	return typeof(v) == "number" and v == v and v % 1 == 0 and math.abs(v) < 1e6
end

function Grid.inBounds(x: number, z: number): boolean
	return x >= 0 and z >= 0 and x < Grid.SIZE and z < Grid.SIZE
end

-- Unique integer for an in-bounds cell.
function Grid.key(x: number, z: number): number
	return z * Grid.SIZE + x
end

function Grid.fromKey(key: number): (number, number)
	return key % Grid.SIZE, key // Grid.SIZE
end

-- Footprint size after rotation (odd quarter turns swap width and depth).
function Grid.rotatedSize(w: number, d: number, r: number): (number, number)
	if r % 2 == 1 then
		return d, w
	end
	return w, d
end

-- All cells covered by a footprint anchored at (x, z).
function Grid.cells(x: number, z: number, w: number, d: number, r: number): { Cell }
	local rw, rd = Grid.rotatedSize(w, d, r)
	local out = {}
	for dz = 0, rd - 1 do
		for dx = 0, rw - 1 do
			table.insert(out, { x = x + dx, z = z + dz })
		end
	end
	return out
end

-- True when every cell of the footprint is inside the plot.
function Grid.fits(x: number, z: number, w: number, d: number, r: number): boolean
	local rw, rd = Grid.rotatedSize(w, d, r)
	return Grid.inBounds(x, z) and Grid.inBounds(x + rw - 1, z + rd - 1)
end

local function keySet(cells: { Cell }): { [number]: boolean }
	local set = {}
	for _, c in cells do
		set[c.z * 1000 + c.x] = true -- not limited to in-bounds cells
	end
	return set
end

function Grid.overlaps(a: { Cell }, b: { Cell }): boolean
	local set = keySet(a)
	for _, c in b do
		if set[c.z * 1000 + c.x] then
			return true
		end
	end
	return false
end

-- "Beside" = orthogonally adjacent footprints that do not overlap (diagonal contact does not count).
function Grid.isBeside(a: { Cell }, b: { Cell }): boolean
	if Grid.overlaps(a, b) then
		return false
	end
	local set = keySet(a)
	for _, c in b do
		if set[c.z * 1000 + (c.x - 1)] or set[c.z * 1000 + (c.x + 1)]
			or set[(c.z - 1) * 1000 + c.x] or set[(c.z + 1) * 1000 + c.x] then
			return true
		end
	end
	return false
end

-- Offset (studs) of a cell centre from the plot centre.
function Grid.cellOffset(x: number, z: number): (number, number)
	local half = Grid.SIZE / 2
	return (x + 0.5 - half) * Grid.CELL, (z + 0.5 - half) * Grid.CELL
end

-- Offset (studs) of a footprint's centre from the plot centre.
function Grid.footprintOffset(x: number, z: number, w: number, d: number, r: number): (number, number)
	local rw, rd = Grid.rotatedSize(w, d, r)
	local half = Grid.SIZE / 2
	return (x + rw / 2 - half) * Grid.CELL, (z + rd / 2 - half) * Grid.CELL
end

-- Cell containing a plot-relative offset (may be out of bounds; check with inBounds).
function Grid.offsetToCell(right: number, forward: number): (number, number)
	local half = Grid.SIZE / 2
	return math.floor(right / Grid.CELL + half), math.floor(forward / Grid.CELL + half)
end

-- Anchor cell that centres a w x d footprint on a plot-relative offset (cursor-centred placement).
function Grid.anchorForCentre(right: number, forward: number, w: number, d: number, r: number): (number, number)
	local rw, rd = Grid.rotatedSize(w, d, r)
	local half = Grid.SIZE / 2
	return math.floor(right / Grid.CELL + half - rw / 2 + 0.5), math.floor(forward / Grid.CELL + half - rd / 2 + 0.5)
end

return table.freeze(Grid)
