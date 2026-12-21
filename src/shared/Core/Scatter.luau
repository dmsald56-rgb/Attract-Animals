--!strict
-- Scatter: deterministic clustered prop placement for set dressing (P6, D-058). Pure: the random
-- function and rects are passed in, no requires. Props come in clumps (one big, a few small), not
-- an even sprinkle; every point is inside `area`, outside every keep-out rect and at least
-- `spacing` from the others.

export type Rect = { minX: number, maxX: number, minZ: number, maxZ: number }
export type Point = { x: number, z: number, scale: number, pick: number }
export type Options = {
	clusters: number, -- clump centres to try
	perCluster: number, -- props per clump (the first is the big one)
	radius: number, -- clump radius in studs
	spacing: number, -- minimum distance between any two props
	keepOut: { Rect }?, -- paths, doors, animal corridors
	scaleMin: number?, -- small props' scale (default 0.6)
	scaleMax: number?, -- the clump's big prop (default 1.3)
	tries: number?, -- attempts per prop (default 12)
}

local Scatter = {}

function Scatter.inside(r: Rect, x: number, z: number): boolean
	return x >= r.minX and x <= r.maxX and z >= r.minZ and z <= r.maxZ
end

local function blocked(x: number, z: number, keepOut: { Rect }?): boolean
	if keepOut then
		for _, r in keepOut do
			if Scatter.inside(r, x, z) then
				return true
			end
		end
	end
	return false
end

-- `rng()` returns [0, 1).
function Scatter.clusters(rng: () -> number, area: Rect, opts: Options): { Point }
	local out: { Point } = {}
	local tries = opts.tries or 12
	local sMin, sMax = opts.scaleMin or 0.6, opts.scaleMax or 1.3
	local function free(x: number, z: number): boolean
		if not Scatter.inside(area, x, z) or blocked(x, z, opts.keepOut) then
			return false
		end
		for _, p in out do
			local dx, dz = p.x - x, p.z - z
			if dx * dx + dz * dz < opts.spacing * opts.spacing then
				return false
			end
		end
		return true
	end
	for _ = 1, opts.clusters do
		-- clump centre
		local cx, cz
		for _ = 1, tries do
			local x = area.minX + rng() * (area.maxX - area.minX)
			local z = area.minZ + rng() * (area.maxZ - area.minZ)
			if free(x, z) then
				cx, cz = x, z
				break
			end
		end
		if cx then
			table.insert(out, { x = cx, z = cz, scale = sMax, pick = rng() })
			for _ = 2, opts.perCluster do
				for _ = 1, tries do
					local angle = rng() * math.pi * 2
					local dist = opts.spacing + rng() * math.max(opts.radius - opts.spacing, 0)
					local x, z = cx + math.cos(angle) * dist, cz + math.sin(angle) * dist
					if free(x, z) then
						-- long-tail sizes: most props small, a few medium
						local u = rng()
						table.insert(out, { x = x, z = z, scale = sMin + (sMax - sMin) * 0.75 * u * u, pick = rng() })
						break
					end
				end
			end
		end
	end
	return out
end

-- Evenly spaced points from a to b (inclusive ends inset by `inset`), skipping any `skip` returns true for.
function Scatter.along(a: number, b: number, step: number, inset: number, skip: ((number) -> boolean)?): { number }
	local out = {}
	local from, to = a + inset, b - inset
	if to < from or step <= 0 then
		return out
	end
	local n = math.floor((to - from) / step + 1e-9)
	local start = from + ((to - from) - n * step) / 2 -- centre the row
	for i = 0, n do
		local v = start + i * step
		if not skip or not skip(v) then
			table.insert(out, v)
		end
	end
	return out
end

return Scatter
