--!strict
-- MapLayout: pure geometry of the V6 map (no requires; Config/World passed in). Used by the
-- server WorldBuilder and by tests, so plot positions, the plaza, platform and lane bands come
-- from one place. Rectangles are axis-aligned in world X/Z.

export type Rect = { minX: number, maxX: number, minZ: number, maxZ: number }
export type Plot = { slot: number, centreX: number, centreZ: number, frontZ: number, rect: Rect, gateX: number }
export type Layout = {
	plots: { Plot },
	rowWidth: number,
	plaza: Rect,
	platform: Rect,
	lane: Rect,
	bands: { Rect },
	shops: { { id: string, label: string, kind: string, rect: Rect } },
	hub: Rect, -- walkable area inside the hub walls (plots, plaza, platform row)
}

local MapLayout = {}

local function rect(minX: number, maxX: number, minZ: number, maxZ: number): Rect
	return { minX = minX, maxX = maxX, minZ = minZ, maxZ = maxZ }
end

function MapLayout.build(config: any, bandCount: number): Layout
	local n, size, gap = config.PLOT_COUNT, config.PLOT_SIZE, config.PLOT_GAP
	local rowWidth = n * size + (n - 1) * gap
	local front = config.FRONT_Z

	local plots = {}
	for slot = 1, n do
		local cx = -rowWidth / 2 + size / 2 + (slot - 1) * (size + gap)
		table.insert(plots, {
			slot = slot,
			centreX = cx,
			centreZ = front - size / 2,
			frontZ = front,
			rect = rect(cx - size / 2, cx + size / 2, front - size, front),
			gateX = cx,
		})
	end

	local plazaEnd = front + config.PLAZA_DEPTH
	local plaza = rect(-rowWidth / 2, rowWidth / 2, front, plazaEnd)
	local platformEnd = plazaEnd + config.PLATFORM_DEPTH
	local platform = rect(-config.PLATFORM_WIDTH / 2, config.PLATFORM_WIDTH / 2, plazaEnd, platformEnd)

	local half = config.LANE_WIDTH / 2
	local bands = {}
	for i = 1, bandCount do
		local z0 = platformEnd + (i - 1) * config.BAND_LENGTH
		table.insert(bands, rect(-half, half, z0, z0 + config.BAND_LENGTH))
	end
	local lane = rect(-half, half, platformEnd, platformEnd + bandCount * config.BAND_LENGTH)

	local shops = {}
	for _, s in config.SHOPS do
		local w = s.w or 8
		table.insert(shops, { id = s.id, label = s.label, kind = s.kind or "stall", rect = rect(s.x - w, s.x + w, plazaEnd, platformEnd) }) -- beside the casting strip
	end

	local margin = config.HUB_MARGIN or 4
	local hub = rect(-rowWidth / 2 - margin, rowWidth / 2 + margin, front - size - (config.HUB_BACK or 8), platformEnd)
	return { plots = plots, rowWidth = rowWidth, plaza = plaza, platform = platform, lane = lane, bands = bands, shops = shops, hub = hub }
end

export type Bed = { index: number, x: number, depth: number, width: number, length: number }

-- Crop bed centres inside a plot: x = offset along world X from the plot centre, depth = distance
-- inward from the front edge. Numbered front row first, left to right (world -X → +X).
function MapLayout.beds(config: any): { Bed }
	local area, grid = config.CROP_AREA, config.CROP_BEDS
	local stepX = area.width / grid.cols
	local stepZ = area.length / grid.rows
	local beds = {}
	for row = 1, grid.rows do
		for col = 1, grid.cols do
			table.insert(beds, {
				index = #beds + 1,
				x = area.x + (col - (grid.cols + 1) / 2) * stepX,
				depth = area.depth + (row - (grid.rows + 1) / 2) * stepZ,
				width = grid.width,
				length = grid.length,
			})
		end
	end
	return beds
end

-- Where wild animals may roam inside a band: `inset` from every edge, and band 1 also keeps
-- `nearClear` studs from the platform so animals never walk under the elevated view.
function MapLayout.wildArea(band: Rect, index: number, inset: number, nearClear: number): Rect
	local near = if index == 1 then math.max(inset, nearClear) else inset
	return rect(band.minX + inset, band.maxX - inset, band.minZ + near, band.maxZ - inset)
end

-- Burrows in the lane walls where animals come in and leave: `perSide` on each wall, spread
-- evenly along the roaming area, 2 studs inside the wall (animals walk into the dark opening and
-- vanish in the wall). Returns { {x, z} }, left first.
function MapLayout.dens(band: Rect, area: Rect, perSide: number): { { number } }
	local out = {}
	for _, x in { band.minX - 2, band.maxX + 2 } do
		for k = 1, perSide do
			table.insert(out, { x, area.minZ + (area.maxZ - area.minZ) * k / (perSide + 1) })
		end
	end
	return out
end

function MapLayout.overlaps(a: Rect, b: Rect): boolean
	return a.minX < b.maxX and b.minX < a.maxX and a.minZ < b.maxZ and b.minZ < a.maxZ
end

-- Distance on the ground from a plot's gate to the nearest point of the platform's near edge.
function MapLayout.gateToPlatform(layout: Layout, slot: number): number
	local plot = layout.plots[slot]
	local p = layout.platform
	local x = math.clamp(plot.gateX, p.minX, p.maxX)
	local dx, dz = x - plot.gateX, p.minZ - plot.frontZ
	return math.sqrt(dx * dx + dz * dz)
end

return MapLayout
