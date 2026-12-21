--!strict
-- Reachability: pure 4-neighbour flood fill over a square grid (no requires, no Roblox APIs).
-- Used for the player route (from the gate) and the animal route (from the woodland edge).

local Reachability = {}

export type Cell = { x: number, z: number }

-- Returns the set of reachable cell keys (key = z * size + x) from the given start cells.
-- Start cells that are blocked or out of bounds are ignored.
function Reachability.flood(size: number, starts: { Cell }, isBlocked: (number, number) -> boolean): { [number]: boolean }
	local reached: { [number]: boolean } = {}
	local queue: { Cell } = {}
	local head = 1
	local function push(x: number, z: number)
		if x < 0 or z < 0 or x >= size or z >= size then
			return
		end
		local key = z * size + x
		if reached[key] or isBlocked(x, z) then
			return
		end
		reached[key] = true
		table.insert(queue, { x = x, z = z })
	end
	for _, c in starts do
		push(c.x, c.z)
	end
	while head <= #queue do
		local c = queue[head]
		head += 1
		push(c.x + 1, c.z)
		push(c.x - 1, c.z)
		push(c.x, c.z + 1)
		push(c.x, c.z - 1)
	end
	return reached
end

-- True when a footprint can be reached: one of its own cells is reached (walkable footprint)
-- or a cell orthogonally beside it is reached (blocking footprint, approached from the side).
function Reachability.touches(size: number, reached: { [number]: boolean }, cells: { Cell }): boolean
	for _, c in cells do
		for _, n in { { c.x, c.z }, { c.x + 1, c.z }, { c.x - 1, c.z }, { c.x, c.z + 1 }, { c.x, c.z - 1 } } do
			local x, z = n[1], n[2]
			if x >= 0 and z >= 0 and x < size and z < size and reached[z * size + x] then
				return true
			end
		end
	end
	return false
end

-- Shortest 4-neighbour path from any start cell to the first cell where isGoal is true.
-- Returns the cells from start to goal (inclusive), or nil. Starts may be blocked-free only.
function Reachability.path(
	size: number,
	starts: { Cell },
	isBlocked: (number, number) -> boolean,
	isGoal: (number, number) -> boolean
): { Cell }?
	local parent: { [number]: number } = {}
	local seen: { [number]: boolean } = {}
	local queue: { number } = {}
	local head = 1
	local function key(x: number, z: number): number
		return z * size + x
	end
	for _, c in starts do
		if c.x >= 0 and c.z >= 0 and c.x < size and c.z < size and not isBlocked(c.x, c.z) then
			local k = key(c.x, c.z)
			if not seen[k] then
				seen[k] = true
				table.insert(queue, k)
			end
		end
	end
	while head <= #queue do
		local k = queue[head]
		head += 1
		local x, z = k % size, k // size
		if isGoal(x, z) then
			local cells: { Cell } = {}
			local cur: number? = k
			while cur ~= nil do
				table.insert(cells, 1, { x = cur % size, z = cur // size })
				cur = parent[cur]
			end
			return cells
		end
		for _, n in { { x + 1, z }, { x - 1, z }, { x, z + 1 }, { x, z - 1 } } do
			local nx, nz = n[1], n[2]
			if nx >= 0 and nz >= 0 and nx < size and nz < size then
				local nk = key(nx, nz)
				if not seen[nk] and not isBlocked(nx, nz) then
					seen[nk] = true
					parent[nk] = k
					table.insert(queue, nk)
				end
			end
		end
	end
	return nil
end

return table.freeze(Reachability)
