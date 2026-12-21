--!strict
-- Decor: P6 set dressing built from parts at boot (D-058). Display only: nothing here collides with
-- animals, the lure or clicks (CanQuery/CanTouch off; only lantern posts and bench seats collide).
--   lane(layout, parent)   themed stud props in clumps along both lane edges of every band, out of
--                          the animals' roaming area, their burrow walkways and the Range markers
--   plaza(layout, parent)  lanterns along the plaza's lane side (every 2nd lit), bunting between
--                          them, flower boxes beside the stalls, benches and planters in the free
--                          corners of the platform row
-- Placement rules are the pure Core/Scatter (tested); tuning in Config/Decor. Props sink 0.1 stud
-- into the ground so no face sits on the ground plane (B-003).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local WorldConfig = require(Shared.Config.World)
local DecorConfig = require(Shared.Config.Decor)
local WildlifeConfig = require(Shared.Config.Wildlife)
local Palette = require(Shared.Config.Palette)
local MapLayout = require(Shared.Core.MapLayout)
local Scatter = require(Shared.Core.Scatter)

local Decor = {}

local C = WorldConfig
local SINK = 0.1

type Colors = { base: Color3, mid: Color3, accent: Color3 }

local function piece(model: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, smooth: boolean?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.BottomSurface = Enum.SurfaceType.Smooth
	if smooth then
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
	else
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
	end
	p.Parent = model
	return p
end

local function darker(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

local function lighter(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end

-- Prop builders: `at` = ground point (floor top) with a random yaw; s = scale.
local BUILD: { [string]: (Model, CFrame, number, Colors, Random) -> () } = {}

BUILD.bush = function(m, at, s, col, rng)
	local leaf = if col.mid.G > col.mid.R then col.mid else Palette.Leaves
	piece(m, "Bush", Vector3.new(3, 2.2, 3) * s, at * CFrame.new(0, 1.1 * s - SINK, 0), leaf)
	piece(m, "BushTop", Vector3.new(2, 1.4, 2) * s, at * CFrame.new(0.3 * s, 2.2 * s + 0.6 * s - SINK, -0.2 * s), lighter(leaf, 0.2))
	if rng:NextNumber() < 0.6 then
		piece(m, "Berry", Vector3.one * 0.6 * s, at * CFrame.new(1.3 * s, 1.6 * s, 0.9 * s), col.accent, true)
	end
end

BUILD.flower = function(m, at, s, col, rng)
	local heads = { col.accent, Color3.fromHex("#FFFFFF"), Color3.fromHex("#FFE14D"), Color3.fromHex("#FF7AD8") }
	for k = 0, 2 do
		local off = CFrame.new((k - 1) * 0.9 * s, 0, (rng:NextNumber() - 0.5) * 1.2 * s)
		local h = (1.1 + rng:NextNumber() * 0.7) * s
		piece(m, "Stem", Vector3.new(0.3 * s, h, 0.3 * s), at * off * CFrame.new(0, h / 2 - SINK, 0), Color3.fromHex("#3E9E2E"), true)
		piece(m, "Petals", Vector3.new(0.9, 0.45, 0.9) * s, at * off * CFrame.new(0, h, 0), heads[rng:NextInteger(1, #heads)])
	end
	piece(m, "Leaves", Vector3.new(2.6, 0.3, 1.2) * s, at * CFrame.new(0, 0.15 - SINK + 0.02, 0), Color3.fromHex("#4FB53A"))
end

BUILD.rock = function(m, at, s, col, rng)
	local stone = darker(col.base, 0.1):Lerp(Color3.fromHex("#8A8F98"), 0.35)
	piece(m, "Rock", Vector3.new(2.4, 1.4, 2) * s, at * CFrame.new(0, 0.7 * s - SINK, 0), stone)
	piece(m, "RockTop", Vector3.new(1.5, 0.8, 1.3) * s, at * CFrame.new(-0.2 * s, 1.4 * s + 0.4 * s - SINK, 0.15 * s), lighter(stone, 0.15))
	if rng:NextNumber() < 0.5 then
		piece(m, "Pebble", Vector3.new(0.9, 0.6, 0.8) * s, at * CFrame.new(1.7 * s, 0.3 * s - SINK, 0.6 * s), stone)
	end
end

BUILD.pine = function(m, at, s, col, _rng)
	local needles = if col.mid.G > col.mid.R then col.mid else Palette.Leaves:Lerp(Color3.new(0, 0, 0), 0.2)
	piece(m, "Trunk", Vector3.new(0.8, 1.6, 0.8) * s, at * CFrame.new(0, 0.8 * s - SINK, 0), Palette.Plank:Lerp(Palette.Dirt, 0.5))
	local y = 1.6 * s - SINK
	for k, w in { 3.6, 2.7, 1.8 } do
		piece(m, "Tier" .. k, Vector3.new(w * s, 1.3 * s, w * s), at * CFrame.new(0, y + 0.65 * s, 0), lighter(needles, (k - 1) * 0.12))
		y += 1.3 * s
	end
	piece(m, "Tip", Vector3.new(0.8, 0.9, 0.8) * s, at * CFrame.new(0, y + 0.45 * s, 0), lighter(needles, 0.35))
end

BUILD.log = function(m, at, s, col, _rng)
	local bark = Palette.Plank:Lerp(Palette.Dirt, 0.4)
	local p = piece(m, "Log", Vector3.new(3.8, 1.3, 1.3) * s, at * CFrame.new(0, 0.65 * s - SINK, 0), bark)
	p.Shape = Enum.PartType.Cylinder
	piece(m, "Moss", Vector3.new(1.4, 0.3, 0.9) * s, at * CFrame.new(0.4 * s, 1.3 * s - SINK + 0.1, 0), col.mid)
end

BUILD.mushroom = function(m, at, s, col, rng)
	for k = 0, 1 do
		local ks = s * (if k == 0 then 1 else 0.6)
		local off = CFrame.new(k * 1.4 * s, 0, k * 0.8 * s)
		piece(m, "Stem", Vector3.new(0.6, 1.2, 0.6) * ks, at * off * CFrame.new(0, 0.6 * ks - SINK, 0), Color3.fromHex("#F2E6D0"), true)
		piece(m, "Cap", Vector3.new(1.9, 0.6, 1.9) * ks, at * off * CFrame.new(0, 1.2 * ks + 0.3 * ks - SINK, 0), col.accent)
		piece(m, "CapTop", Vector3.new(1.2, 0.35, 1.2) * ks, at * off * CFrame.new(0, 1.8 * ks + 0.17 * ks - SINK, 0), lighter(col.accent, 0.15))
		if rng:NextNumber() < 0.7 then
			piece(m, "Spot", Vector3.new(0.35, 0.2, 0.35) * ks, at * off * CFrame.new(0.4 * ks, 2.1 * ks - SINK, 0.2 * ks), Color3.new(1, 1, 1), true)
		end
	end
end

BUILD.reeds = function(m, at, s, col, rng)
	for k = 1, 4 do
		local h = (2.4 + rng:NextNumber() * 1.6) * s
		local off = CFrame.new((rng:NextNumber() - 0.5) * 1.6 * s, 0, (rng:NextNumber() - 0.5) * 1.6 * s) * CFrame.Angles(0, 0, (rng:NextNumber() - 0.5) * 0.25)
		piece(m, "Reed", Vector3.new(0.25 * s, h, 0.25 * s), at * off * CFrame.new(0, h / 2 - SINK, 0), lighter(col.mid, 0.1), true)
		if k <= 2 then
			piece(m, "Cattail", Vector3.new(0.45, 0.9, 0.45) * s, at * off * CFrame.new(0, h - 0.2 * s, 0), Color3.fromHex("#7A4A26"), true)
		end
	end
end

BUILD.crystal = function(m, at, s, col, rng)
	for k = 1, 3 do
		local h = (1.6 + rng:NextNumber() * 1.8) * s * (if k == 1 then 1.3 else 1)
		local tilt = CFrame.Angles((rng:NextNumber() - 0.5) * 0.5, rng:NextNumber() * 6, (rng:NextNumber() - 0.5) * 0.5)
		local off = CFrame.new((k - 2) * 0.8 * s, 0, (rng:NextNumber() - 0.5) * 0.8 * s)
		local c = piece(m, "Crystal", Vector3.new(0.8 * s, h, 0.8 * s), at * off * tilt * CFrame.new(0, h / 2 - SINK * 2, 0), lighter(col.accent, 0.1 * k), true)
		c.Material = if k == 1 then Enum.Material.Neon else Enum.Material.Glass
		c.Transparency = if k == 1 then 0 else 0.15
	end
end

BUILD.cactus = function(m, at, s, _col, rng)
	local green = Color3.fromHex("#4FA83D")
	local h = (2.6 + rng:NextNumber()) * s
	piece(m, "Body", Vector3.new(1.2 * s, h, 1.2 * s), at * CFrame.new(0, h / 2 - SINK, 0), green)
	for _, side in { -1, 1 } do
		local y = h * (0.45 + rng:NextNumber() * 0.2)
		piece(m, "ArmOut", Vector3.new(0.9, 0.7, 0.7) * s, at * CFrame.new(side * 0.95 * s, y, 0), green)
		piece(m, "ArmUp", Vector3.new(0.7, 1.2, 0.7) * s, at * CFrame.new(side * 1.3 * s, y + 0.8 * s, 0), lighter(green, 0.1))
	end
	piece(m, "Flower", Vector3.new(0.5, 0.3, 0.5) * s, at * CFrame.new(0, h + 0.1 * s, 0), Color3.fromHex("#FF7AD8"), true)
end

BUILD.bone = function(m, at, s, _col, rng)
	local white = Color3.fromHex("#F2EAD8")
	for k = 0, 1 do
		local off = CFrame.new(0, 0, k * 1.2 * s) * CFrame.Angles(0, (rng:NextNumber() - 0.5) * 0.8, 0)
		piece(m, "Shaft", Vector3.new(2.6, 0.5, 0.5) * s, at * off * CFrame.new(0, 0.25 * s - SINK + 0.05, 0), white, true)
		for _, e in { -1, 1 } do
			piece(m, "Knob", Vector3.new(0.6, 0.8, 0.9) * s, at * off * CFrame.new(e * 1.4 * s, 0.4 * s - SINK, 0), lighter(white, 0.3), true)
		end
	end
end

local function prop(kind: string, ground: Vector3, scale: number, col: Colors, rng: Random, parent: Instance)
	local build = BUILD[kind]
	if not build then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Decor_" .. kind
	build(m, CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0), scale, col, rng)
	m.Parent = parent
end

function Decor.lane(layout: MapLayout.Layout, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "LaneDecor"
	local rng = Random.new(DecorConfig.SEED)
	local function rnd(): number
		return rng:NextNumber()
	end
	local count = 0
	for i, band in layout.bands do
		local th = C.BAND_THEMES[i]
		local kinds = DecorConfig.STYLE_KINDS[th.style] or DecorConfig.STYLE_KINDS.cliff
		local col: Colors = { base = Color3.fromHex(th.wall[1]), mid = Color3.fromHex(th.wall[2]), accent = Color3.fromHex(th.wall[3]) }
		local area = MapLayout.wildArea(band, i, WildlifeConfig.EDGE_INSET, WildlifeConfig.NEAR_CLEAR)
		local keepOut = {}
		for _, den in MapLayout.dens(band, area, C.DENS_PER_SIDE) do
			local clear = C.DEN_WIDTH / 2 + DecorConfig.DEN_CLEAR
			table.insert(keepOut, { minX = band.minX - 10, maxX = band.maxX + 10, minZ = den[2] - clear, maxZ = den[2] + clear })
		end
		local near = i <= DecorConfig.LANE_NEAR_BANDS
		local opts = {
			clusters = if near then DecorConfig.LANE_CLUSTERS_NEAR else DecorConfig.LANE_CLUSTERS_FAR,
			perCluster = DecorConfig.LANE_PER_CLUSTER,
			radius = DecorConfig.LANE_RADIUS,
			spacing = DecorConfig.LANE_SPACING,
			keepOut = keepOut,
		}
		local strips = {
			{ minX = band.minX + 1.2, maxX = area.minX - 1, minZ = band.minZ + DecorConfig.MARKER_CLEAR, maxZ = band.maxZ - 1.2 },
			{ minX = area.maxX + 1, maxX = band.maxX - 1.2, minZ = band.minZ + DecorConfig.MARKER_CLEAR, maxZ = band.maxZ - 1.2 },
		}
		local bandFolder = Instance.new("Folder")
		bandFolder.Name = ("Band%02d"):format(i)
		for _, strip in strips do
			for _, pt in Scatter.clusters(rnd, strip, opts) do
				-- the clump's big prop is the band's main kind; others mix by weight 3:2:1
				local u = pt.pick
				local kind = if pt.scale >= 1.29 then kinds[1] elseif u < 0.5 then kinds[1] elseif u < 0.83 then kinds[2] else kinds[3]
				prop(kind, Vector3.new(pt.x, C.BAND_TOP, pt.z), pt.scale, col, rng, bandFolder)
				count += 1
			end
		end
		bandFolder.Parent = folder
	end
	folder.Parent = parent
	print(("[Decor] lane: %d props in %d bands"):format(count, #layout.bands))
end

-- Lantern: a post (collides), a cap, a glowing Neon lantern; `lit` adds a warm PointLight.
local function lantern(position: Vector3, lit: boolean, parent: Instance)
	local m = Instance.new("Model")
	m.Name = "Lantern"
	local dark = Color3.fromHex("#4A3424")
	local post = piece(m, "Post", Vector3.new(0.8, 8.6, 0.8), CFrame.new(position + Vector3.new(0, 4.3 - SINK, 0)), dark, true)
	post.CanCollide = true
	piece(m, "Foot", Vector3.new(1.6, 0.6, 1.6), CFrame.new(position + Vector3.new(0, 0.3 - SINK, 0)), dark)
	local glow = piece(m, "Glow", Vector3.new(1.4, 1.6, 1.4), CFrame.new(position + Vector3.new(0, 9.4, 0)), Color3.fromHex("#FFD27A"), true)
	glow.Material = Enum.Material.Neon
	piece(m, "Cap", Vector3.new(2, 0.5, 2), CFrame.new(position + Vector3.new(0, 10.45, 0)), dark)
	piece(m, "Base", Vector3.new(1.8, 0.4, 1.8), CFrame.new(position + Vector3.new(0, 8.4, 0)), dark, true)
	if lit then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("#FFC27A")
		light.Range = 16
		light.Brightness = 1.3
		light.Shadows = false
		light.Parent = glow
	end
	m.Parent = parent
end

-- Bunting: diamond flags hanging on a sagging rope between two lantern tops.
local function bunting(a: Vector3, b: Vector3, parent: Instance)
	local m = Instance.new("Model")
	m.Name = "Bunting"
	local n = 7
	local sag = 1.6
	local points = {}
	for k = 0, n + 1 do
		local t = k / (n + 1)
		table.insert(points, a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * sag, 0))
	end
	for k = 1, #points - 1 do
		local p, q = points[k], points[k + 1]
		local mid = (p + q) / 2
		piece(m, "Rope", Vector3.new(0.12, 0.12, (q - p).Magnitude), CFrame.lookAt(mid, q), Color3.fromHex("#F2E6D0"), true)
	end
	local colours = DecorConfig.BUNTING_COLORS
	local dir = (b - a).Unit
	for k = 2, #points - 1 do
		local p = points[k]
		piece(m, "Flag", Vector3.new(0.95, 0.95, 0.1), CFrame.lookAt(p, p + Vector3.new(-dir.Z, 0, dir.X)) * CFrame.new(0, -0.75, 0) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromHex(colours[(k % #colours) + 1]), true)
	end
	m.Parent = parent
end

local function bench(position: Vector3, facing: Vector3, parent: Instance)
	local m = Instance.new("Model")
	m.Name = "Bench"
	local wood, dark = Color3.fromHex("#B5793F"), Color3.fromHex("#6E4120")
	local base = CFrame.lookAt(position, position + facing)
	local seat = piece(m, "Seat", Vector3.new(6, 0.5, 1.8), base * CFrame.new(0, 1.6, 0), wood)
	seat.CanCollide = true
	piece(m, "Back", Vector3.new(6, 1.4, 0.4), base * CFrame.new(0, 2.8, 0.75), wood)
	for _, side in { -1, 1 } do
		piece(m, "Leg", Vector3.new(0.5, 1.45, 1.5), base * CFrame.new(side * 2.5, 0.72 - SINK, 0), dark)
		piece(m, "BackPost", Vector3.new(0.4, 1.6, 0.35), base * CFrame.new(side * 2.5, 2.4, 0.95), dark)
	end
	m.Parent = parent
end

local function planter(position: Vector3, length: number, rng: Random, parent: Instance)
	local m = Instance.new("Model")
	m.Name = "FlowerBox"
	local wood = Color3.fromHex("#9A6232")
	piece(m, "Box", Vector3.new(length, 1.4, 1.8), CFrame.new(position + Vector3.new(0, 0.7 - SINK, 0)), wood)
	piece(m, "Soil", Vector3.new(length - 0.4, 0.2, 1.4), CFrame.new(position + Vector3.new(0, 1.35, 0)), Palette.Dirt, true)
	local heads = { "#FF4D4D", "#FFC83D", "#FF7AD8", "#FFFFFF", "#B44DFF" }
	local n = math.max(2, math.floor(length / 1.3))
	for k = 1, n do
		local x = -length / 2 + 0.7 + (k - 1) * (length - 1.4) / math.max(n - 1, 1)
		local h = 0.6 + rng:NextNumber() * 0.6
		piece(m, "Stem", Vector3.new(0.25, h, 0.25), CFrame.new(position + Vector3.new(x, 1.45 + h / 2, (rng:NextNumber() - 0.5) * 0.6)), Color3.fromHex("#3E9E2E"), true)
		piece(m, "Bloom", Vector3.new(0.7, 0.4, 0.7), CFrame.new(position + Vector3.new(x, 1.45 + h + 0.15, 0)), Color3.fromHex(heads[rng:NextInteger(1, #heads)]))
	end
	m.Parent = parent
end

function Decor.plaza(layout: MapLayout.Layout, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "PlazaDecor"
	local rng = Random.new(DecorConfig.SEED + 1)
	local plaza = layout.plaza
	local ground = C.PLAZA_TOP
	-- Lanterns along the lane side of the plaza (players walk past them to the casting strip).
	local z = plaza.maxZ - 1.2
	local function inShop(x: number): boolean
		for _, shop in layout.shops do
			if x >= shop.rect.minX - 3 and x <= shop.rect.maxX + 3 then
				return true
			end
		end
		return false
	end
	local xs = Scatter.along(plaza.minX, plaza.maxX, DecorConfig.LAMP_STEP, DecorConfig.LAMP_INSET, inShop)
	local tops = {}
	for k, x in xs do
		local p = Vector3.new(x, ground, z)
		lantern(p, k % DecorConfig.LAMP_LIGHT_EVERY == 1, folder)
		tops[k] = p + Vector3.new(0, 10.2, 0)
	end
	-- Bunting between neighbouring lanterns (not across a stall gap).
	for k = 1, #xs - 1 do
		if xs[k + 1] - xs[k] <= DecorConfig.LAMP_STEP + 0.5 then
			bunting(tops[k], tops[k + 1], folder)
		end
	end
	-- Flower boxes beside each stall's front, facing the plaza.
	for _, shop in layout.shops do
		local r = shop.rect
		for _, x in { r.minX - 1.6, r.maxX + 1.6 } do
			if x < layout.platform.minX - 1.5 or x > layout.platform.maxX + 1.5 then
				planter(Vector3.new(x, ground, r.minZ + 1.6), 2.4, rng, folder)
			end
		end
	end
	-- Free corners of the platform row: benches facing the plaza with a flower box each.
	local row = { minZ = layout.platform.minZ, maxZ = layout.platform.maxZ }
	local gaps: { { number } } = {}
	local spans = { { layout.hub.minX, layout.platform.minX } , { layout.platform.maxX, layout.hub.maxX } }
	for _, span in spans do
		local from = span[1]
		local edges = {}
		for _, shop in layout.shops do
			if shop.rect.minX >= span[1] and shop.rect.maxX <= span[2] then
				table.insert(edges, { shop.rect.minX, shop.rect.maxX })
			end
		end
		table.sort(edges, function(a, b)
			return a[1] < b[1]
		end)
		for _, e in edges do
			table.insert(gaps, { from, e[1] })
			from = e[2]
		end
		table.insert(gaps, { from, span[2] })
	end
	local benches = 0
	for _, g in gaps do
		local width = g[2] - g[1]
		if width >= 14 then
			local cx = (g[1] + g[2]) / 2
			local cz = (row.minZ + row.maxZ) / 2 + 1
			bench(Vector3.new(cx, ground, cz), Vector3.new(0, 0, -1), folder)
			planter(Vector3.new(cx - 5.2, ground, cz + 0.4), 3, rng, folder)
			planter(Vector3.new(cx + 5.2, ground, cz + 0.4), 3, rng, folder)
			benches += 1
		end
	end
	folder.Parent = parent
	print(("[Decor] plaza: %d lanterns, %d benches"):format(#xs, benches))
end

return Decor
