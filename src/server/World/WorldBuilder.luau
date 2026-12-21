--!strict
-- WorldBuilder: generates the V6 graybox world from Roblox primitives (no asset ids):
-- six 56 x 56 habitats in one straight row facing a plaza, the casting platform across the
-- plaza, side shops, and the wildlife lane running along +Z through 15 biome bands with a
-- Range marker at each band's entrance. Geometry comes from Shared/Core/MapLayout
-- (docs/Master Prompt V6.md §4, docs/Art Direction.md).
--
-- Plot frame: plot.cframe sits at the plot centre on the grass top. LookVector points into the
-- plot (world -Z, away from the plaza); RightVector is world +X.

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Palette = require(Shared.Config.Palette)
local WorldConfig = require(Shared.Config.World)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Economy = require(Shared.Config.Economy)
local MapLayout = require(Shared.Core.MapLayout)
local NumberFormat = require(Shared.Core.NumberFormat)
local WildlifeConfig = require(Shared.Config.Wildlife)
local Decor = require(script.Parent.Decor)

local WorldBuilder = {}

export type PlotInfo = {
	id: number,
	cframe: CFrame,
	folder: Folder,
	signLabel: TextLabel,
	spawnCFrame: CFrame,
}

export type World = {
	plots: { PlotInfo },
	visitorSpawn: CFrame,
	layout: MapLayout.Layout,
}

local C = WorldConfig
local HALF = C.PLOT_SIZE / 2

local function part(props: { [string]: any }): BasePart
	local instance = Instance.new(props.ClassName or "Part") :: BasePart
	instance.Anchored = true
	-- Stud world: every generated part shows Roblox's built-in studs on its top face (Plastic +
	-- Studs surface; no textures or asset ids). Pass Smooth = true for parts that must stay plain.
	instance.BottomSurface = Enum.SurfaceType.Smooth
	if props.Smooth then
		instance.TopSurface = Enum.SurfaceType.Smooth
		instance.Material = Enum.Material.SmoothPlastic
	else
		instance.TopSurface = Enum.SurfaceType.Studs
		instance.Material = Enum.Material.Plastic
	end
	local parent = props.Parent
	for key, value in props do
		if key ~= "ClassName" and key ~= "Parent" and key ~= "Smooth" then
			(instance :: any)[key] = value
		end
	end
	instance.Parent = parent
	return instance
end

-- A slab whose top face is at `top`, filling the rect, `depth` studs thick.
local function slab(name: string, r: MapLayout.Rect, top: number, depth: number, color: Color3, parent: Instance): BasePart
	return part({
		Name = name,
		Size = Vector3.new(r.maxX - r.minX, depth, r.maxZ - r.minZ),
		Position = Vector3.new((r.minX + r.maxX) / 2, top - depth / 2, (r.minZ + r.maxZ) / 2),
		Color = color,
		Parent = parent,
	})
end

-- Checkerboard of studded tiles filling the rect (tops at `top`), two tones. Tiles touch edge to
-- edge without overlapping, so no faces fight.
local function checker(name: string, r: MapLayout.Rect, top: number, depth: number, tile: number, a: Color3, b: Color3, parent: Instance)
	local nx = math.max(1, math.round((r.maxX - r.minX) / tile))
	local nz = math.max(1, math.round((r.maxZ - r.minZ) / tile))
	local w = (r.maxX - r.minX) / nx
	local l = (r.maxZ - r.minZ) / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			part({
				Name = name,
				Size = Vector3.new(w, depth, l),
				Position = Vector3.new(r.minX + (i + 0.5) * w, top - depth / 2, r.minZ + (j + 0.5) * l),
				Color = if (i + j) % 2 == 0 then a else b,
				Parent = parent,
			})
		end
	end
end

-- World CFrame at a plot-relative offset (right = world +X, up, forward = into the plot).
local function at(plotCFrame: CFrame, right: number, up: number, forward: number): CFrame
	return plotCFrame * CFrame.new(right, up, -forward)
end

local function addLabel(board: BasePart, face: Enum.NormalId, text: string): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.new(0, 0, 0)
	stroke.LineJoinMode = Enum.LineJoinMode.Bevel
	stroke.Parent = label
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.05, 0)
	padding.PaddingRight = UDim.new(0.05, 0)
	padding.PaddingTop = UDim.new(0.08, 0)
	padding.PaddingBottom = UDim.new(0.08, 0)
	padding.Parent = label
	return label
end

-- Sign facing +Z (toward the plaza / spawn side) unless `facing` says otherwise.
local function signBoard(name: string, position: Vector3, size: Vector2, text: string, color: Color3, parent: Instance, facing: Vector3?): TextLabel
	local look = facing or Vector3.new(0, 0, 1)
	local board = part({
		Name = name,
		Size = Vector3.new(size.X, size.Y, 0.4),
		CFrame = CFrame.lookAt(position, position + look),
		Color = color,
		Parent = parent,
	})
	return addLabel(board, Enum.NormalId.Front, text)
end

-- Sign board standing on two posts. groundY = top of what it stands on; lift = gap below the board.
local function postedSign(name: string, x: number, groundY: number, z: number, lift: number, size: Vector2, text: string, color: Color3, parent: Instance, facing: Vector3?): TextLabel
	local look = facing or Vector3.new(0, 0, 1)
	local centre = Vector3.new(x, groundY + lift + size.Y / 2, z)
	local label = signBoard(name, centre, size, text, color, parent, look)
	local right = look:Cross(Vector3.yAxis).Unit
	local postHeight = lift + size.Y
	for _, side in { -1, 1 } do
		local base = Vector3.new(x, groundY + postHeight / 2, z) + right * side * (size.X / 2 - 0.4) - look * 0.4
		part({ Name = name .. "Post", Size = Vector3.new(0.6, postHeight, 0.6), Position = base, Color = Palette.Plank, Parent = parent })
	end
	return label
end

-- Blocky stud-style tree: square trunk and stepped leaf blocks (no balls).
-- Voxel-style trees, built like the lihfolk-stud-voxel Oak / Pine (method reuse, D-027): root
-- flare + trunk, stepped leaf tiers shaded dark underneath to light on top, mossy base tile.
local function blockTree(position: Vector3, rng: Random, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "VoxelTree"
	local pine = rng:NextNumber() < 0.35
	local trunkHeight = if pine then rng:NextInteger(4, 5) else rng:NextInteger(5, 7)
	local bark = Palette.Plank:Lerp(Palette.Dirt, 0.55)
	part({ Name = "Moss", Size = Vector3.new(6, 0.4, 6), Position = position + Vector3.new(0, 0.2, 0), Color = Palette.Grass, Parent = model })
	part({ Name = "RootFlare", Size = Vector3.new(3, 1, 3), Position = position + Vector3.new(0, 0.9, 0), Color = bark, Parent = model })
	part({ Name = "Trunk", Size = Vector3.new(2, trunkHeight, 2), Position = position + Vector3.new(0, 0.4 + trunkHeight / 2, 0), Color = bark, Parent = model })
	local y = 0.4 + trunkHeight
	if pine then
		-- notched cone tiers
		local tiers = { { 9, Palette.Leaves:Lerp(Color3.new(0, 0, 0), 0.35) }, { 7, Palette.Leaves:Lerp(Color3.new(0, 0, 0), 0.2) }, { 5, Palette.Leaves }, { 3, Palette.Leaves:Lerp(Palette.GrassLight, 0.4) } }
		for _, tier in tiers do
			part({ Name = "Needles", Size = Vector3.new(tier[1], 2.4, tier[1]), Position = position + Vector3.new(0, y + 1.2, 0), Color = tier[2], CanCollide = false, Parent = model })
			y += 2.4
		end
		part({ Name = "Tip", Size = Vector3.new(1.2, 1.6, 1.2), Position = position + Vector3.new(0, y + 0.8, 0), Color = Palette.GrassLight, CanCollide = false, Parent = model })
	else
		local w = rng:NextInteger(9, 11)
		local dark = Palette.Leaves:Lerp(Color3.new(0, 0, 0), 0.3)
		part({ Name = "LeavesUnder", Size = Vector3.new(w - 2, 1.2, w - 2), Position = position + Vector3.new(0, y + 0.6, 0), Color = dark, CanCollide = false, Parent = model })
		part({ Name = "Leaves", Size = Vector3.new(w, 3.6, w), Position = position + Vector3.new(0, y + 3, 0), Color = Palette.Leaves, CanCollide = false, Parent = model })
		-- side clumps (stepped silhouette)
		for k = 1, 3 do
			local ang = rng:NextNumber() * math.pi * 2
			local off = Vector3.new(math.cos(ang) * w * 0.45, 0, math.sin(ang) * w * 0.45)
			part({ Name = "Clump", Size = Vector3.new(4, 3, 4), Position = position + off + Vector3.new(0, y + 2.6 + k * 0.15, 0), Color = Palette.Leaves:Lerp(dark, 0.3), CanCollide = false, Parent = model })
		end
		part({ Name = "LeavesTop", Size = Vector3.new(w - 3, 2.4, w - 3), Position = position + Vector3.new(0.4, y + 6, -0.4), Color = Palette.Leaves:Lerp(Palette.GrassLight, 0.5), CanCollide = false, Parent = model })
		part({ Name = "Crown", Size = Vector3.new(w - 6, 1.4, w - 6), Position = position + Vector3.new(0.4, y + 7.9, -0.4), Color = Palette.GrassLight, CanCollide = false, Parent = model })
	end
	model.Parent = parent
end

-- Wooden pen-upgrade board in front of the fence (owner reference, 2026-12-02): two posts, a wood
-- frame, an orange panel reading "🐾 4 > 6" and a red price pill. The panel ("UpgradeBoard") holds
-- the ProximityPrompt; HabitatService rewrites the "PenText" and "PriceText" labels. Every layer
-- stands ≥ 0.1 stud proud of the one behind it (no shared faces, B-003).
-- `opts` reuses the board for the Target Practice upgrade (name, text, price, panel colour).
type BoardOpts = { name: string, text: string, textName: string, price: string, panel: Color3 }
local function upgradeBoard(x: number, z: number, parent: Instance, opts: BoardOpts?)
	local model = Instance.new("Model")
	model.Name = if opts then opts.name else "CapacityBoard"
	local wood, woodDark = Color3.fromHex("#9A6232"), Color3.fromHex("#6E4120")
	local y = C.PLAZA_TOP + 3.9 -- board centre
	local facing = Vector3.new(0, 0, 1)
	local function at(dx: number, dy: number, dz: number): CFrame
		local p = Vector3.new(x + dx, y + dy, z + dz)
		return CFrame.lookAt(p, p + facing)
	end
	for _, side in { -1, 1 } do
		part({ Name = "Post", Size = Vector3.new(0.8, 5.6, 0.8), Position = Vector3.new(x + side * 2.7, C.PLAZA_TOP + 2.8, z - 0.5), Color = woodDark, Parent = model })
	end
	part({ Name = "Frame", Size = Vector3.new(6.8, 3.8, 0.5), CFrame = at(0, 0, 0), Color = wood, Parent = model })
	local panel = part({ Name = "UpgradeBoard", Size = Vector3.new(6, 3, 0.3), CFrame = at(0, 0.1, 0.25), Color = if opts then opts.panel else Color3.fromHex("#FF9A2E"), Smooth = true, Parent = model })
	local pen = addLabel(panel, Enum.NormalId.Front, if opts then opts.text else ("🐾 %d > %d"):format(Economy.CAPACITY_START, Economy.CAPACITY_START + Economy.CAPACITY_STEP))
	pen.Name = if opts then opts.textName else "PenText"
	local pill = part({ Name = "PricePill", Size = Vector3.new(3.6, 1.2, 0.3), CFrame = at(0, -1.95, 0.45), Color = Color3.fromHex("#E8423A"), Smooth = true, Parent = model })
	local price = addLabel(pill, Enum.NormalId.Front, if opts then opts.price else NumberFormat.cash(Economy.CAPACITY_PRICES[1]))
	price.Name = "PriceText"
	part({ Name = "Roof", Size = Vector3.new(7.4, 0.6, 1.4), CFrame = at(0, 2.2, -0.1), Color = woodDark, Parent = model })
	model.Parent = parent
end

local FENCE = Color3.fromHex("#FF9A2E") -- bright orange plot fences (owner reference)

local function buildFence(plotCFrame: CFrame, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Fence"
	local gateHalf = C.GATE_WIDTH / 2
	local runs = { -- (right, forward) from → to; the front (forward = -HALF) leaves the gate open
		{ Vector2.new(-HALF, -HALF), Vector2.new(-HALF, HALF) },
		{ Vector2.new(-HALF, HALF), Vector2.new(HALF, HALF) },
		{ Vector2.new(HALF, HALF), Vector2.new(HALF, -HALF) },
		{ Vector2.new(-HALF, -HALF), Vector2.new(-gateHalf, -HALF) },
		{ Vector2.new(gateHalf, -HALF), Vector2.new(HALF, -HALF) },
	}
	for _, run in runs do
		local a, b = run[1], run[2]
		local mid = (a + b) / 2
		local length = (b - a).Magnitude
		local alongX = math.abs(b.X - a.X) > math.abs(b.Y - a.Y)
		-- One low rail per run; posts every 8 studs stand proud of the rail (no shared faces).
		part({
			Name = "Rail",
			Size = if alongX then Vector3.new(length, 0.6, 0.4) else Vector3.new(0.4, 0.6, length),
			CFrame = at(plotCFrame, mid.X, 1.5, mid.Y),
			Color = FENCE,
			Parent = folder,
		})
		local steps = math.max(1, math.round(length / 8))
		for i = 0, steps do
			local p = a:Lerp(b, i / steps)
			part({ Name = "Post", Size = Vector3.new(0.8, 2.4, 0.8), CFrame = at(plotCFrame, p.X, 1.2, p.Y), Color = FENCE, Parent = folder })
		end
	end
	folder.Parent = parent
end

local function buildPlot(info: MapLayout.Plot, parent: Instance): PlotInfo
	local id = info.slot
	local centre = Vector3.new(info.centreX, C.PLOT_TOP, info.centreZ)
	local plotCFrame = CFrame.lookAt(centre, centre - Vector3.new(0, 0, 1))
	local folder = Instance.new("Folder")
	folder.Name = "Plot_" .. id
	folder:SetAttribute("PlotId", id)
	folder:SetAttribute("Origin", plotCFrame)

	-- Raised grass bank with a stepped dirt edge.
	slab("Bank", info.rect, C.PLOT_TOP - 0.3, 2.4, Palette.Dirt, folder).Size += Vector3.new(1, 0, 1)
	checker("Ground", info.rect, C.PLOT_TOP, 0.3, 8, Palette.Grass, Palette.GrassLight, folder) -- checkerboard grass

	-- Crop beds (front-left) and resident area (back-right), slightly raised above the grass.
	local crop = C.CROP_AREA
	part({
		Name = "CropArea",
		Size = Vector3.new(crop.width, 0.3, crop.length),
		CFrame = at(plotCFrame, crop.x, 0.15, -HALF + crop.depth),
		Color = Palette.Dirt,
		Parent = folder,
	})
	-- Six raised crop beds on the crop area (attribute BedIndex; CropService sets Plant).
	local beds = Instance.new("Folder")
	beds.Name = "Beds"
	for _, bed in MapLayout.beds(WorldConfig) do
		local bedPart = part({
			Name = "Bed_" .. bed.index,
			Size = Vector3.new(bed.width, 0.4, bed.length),
			CFrame = at(plotCFrame, bed.x, 0.3 + 0.2, -HALF + bed.depth), -- sits on the crop area (top +0.3)
			Color = Palette.Dirt:Lerp(Color3.new(0, 0, 0), 0.25),
			Parent = beds,
		})
		bedPart:SetAttribute("BedIndex", bed.index)
	end
	beds.Parent = folder

	local res = C.RESIDENT_AREA
	part({
		Name = "ResidentArea",
		Size = Vector3.new(res.width, 0.2, res.length),
		CFrame = at(plotCFrame, res.x, 0.1, -HALF + res.depth),
		Color = Palette.GrassLight,
		Parent = folder,
	})

	buildFence(plotCFrame, folder)

	-- Personal training station circle in front of the fence (Milestone B makes it work).
	local st = C.STATION_OFFSET
	local stationPos = at(plotCFrame, st.x, 0, -HALF - st.out).Position
	part({
		Name = "StationPad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, C.STATION_RADIUS * 2, C.STATION_RADIUS * 2),
		CFrame = CFrame.new(stationPos.X, C.PLAZA_TOP + 0.15, stationPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Palette.Plank,
		Parent = folder,
	})
	postedSign("StationSign", stationPos.X, C.PLAZA_TOP, stationPos.Z - C.STATION_RADIUS - 0.8, 2.2, Vector2.new(6, 1.6), "Target Practice", Palette.Plank, folder)
	-- Practice target in front of the pad (faces the pad): post + square rings, each ring 0.06
	-- proud of the one behind it so no faces share a plane.
	local target = Instance.new("Model")
	target.Name = "PracticeTarget"
	local tz = stationPos.Z + C.STATION_RADIUS + 3
	part({ Name = "Post", Size = Vector3.new(0.8, 4.2, 0.8), Position = Vector3.new(stationPos.X, C.PLAZA_TOP + 2.1, tz + 0.6), Color = Palette.Plank, Parent = target })
	for i, ring in { { 4.4, Color3.new(1, 1, 1) }, { 3.3, Color3.fromHex("#E8473C") }, { 2.2, Color3.new(1, 1, 1) }, { 1.1, Color3.fromHex("#E8473C") } } do
		part({
			Name = "Ring" .. i,
			Size = Vector3.new(ring[1], ring[1], 0.3),
			Position = Vector3.new(stationPos.X, C.PLAZA_TOP + 4.6, tz - (i - 1) * 0.06),
			Color = ring[2],
			Parent = target,
		})
	end
	target.Parent = folder
	-- Target Practice upgrade board beside the target (owner, 2026-12-02): click / tap to buy the
	-- next target tier (more Range per second → farther areas). TrainingService wires the click and
	-- rewrites "TierText" / "PriceText".
	upgradeBoard(stationPos.X + C.STATION_RADIUS + 3, tz, folder, {
		name = "TargetBoard",
		text = "🎯 Wooden > Stone",
		textName = "TierText",
		price = "$500",
		panel = Color3.fromHex("#3DA5FF"),
	})

	-- Owner/income sign and capacity control, in front of the fence right of the gate.
	local sg = C.SIGN_OFFSET
	local signPos = at(plotCFrame, sg.x, 0, -HALF - sg.out).Position
	local label = postedSign("SignBoard", signPos.X, C.PLAZA_TOP, signPos.Z, 2.6, Vector2.new(8, 3.4), ("Plot %d\nOpen"):format(id), Palette.Plank, folder)
	local cap = C.CAPACITY_OFFSET
	local capPos = at(plotCFrame, cap.x, 0, -HALF - cap.out).Position
	upgradeBoard(capPos.X, capPos.Z, folder)

	for _, name in { "Items", "Features", "Animals" } do
		local child = Instance.new("Folder")
		child.Name = name
		child.Parent = folder
	end

	-- Spawn just inside the gate, facing out across the plaza toward the Meadow.
	local standAt = at(plotCFrame, 0, 3, -HALF + 5).Position
	local spawnCFrame = CFrame.lookAt(standAt, standAt + Vector3.new(0, 0, 1))

	folder.Parent = parent
	return { id = id, cframe = plotCFrame, folder = folder, signLabel = label, spawnCFrame = spawnCFrame }
end

local function buildPlaza(layout: MapLayout.Layout, parent: Instance): CFrame
	local folder = Instance.new("Folder")
	folder.Name = "Plaza"

	-- Casting strip (owner reference, 2026-12-02): no raised deck or sign. A glowing orange checker
	-- strip across the whole lane edge at ground level; a bright white line along its lane side marks
	-- where casting starts. "CastingPlatform" is the strip's base (the client's on-platform check
	-- reads its size); the tiles sit on it, the glow line stands proud of the tiles.
	local p = layout.platform
	local base = slab("CastingPlatform", p, C.PLATFORM_TOP - 0.2, 0.6, Color3.fromHex("#E07818"), folder)
	base.Material = Enum.Material.SmoothPlastic
	checker("CastTile", p, C.PLATFORM_TOP, 0.2, 5, Color3.fromHex("#FF9A1F"), Color3.fromHex("#FFB43D"), folder)
	part({ Name = "CastLine", Size = Vector3.new(p.maxX - p.minX, 0.3, 1.2), Position = Vector3.new((p.minX + p.maxX) / 2, C.PLATFORM_TOP + 0.15, p.maxZ - 0.6), Color = Color3.fromHex("#FFF4D6"), Material = Enum.Material.Neon, Smooth = true, CanCollide = false, Parent = folder })
	part({ Name = "CastGlow", Size = Vector3.new(p.maxX - p.minX, 2.2, 0.2), Position = Vector3.new((p.minX + p.maxX) / 2, C.PLATFORM_TOP + 1.1, p.maxZ - 0.3), Color = Color3.fromHex("#FFE6A8"), Material = Enum.Material.Neon, Transparency = 0.65, Smooth = true, CanCollide = false, CanQuery = false, CastShadow = false, Parent = folder })

	-- Side buildings (graybox): counter + roof + label, facing the plaza.
	for _, shop in layout.shops do
		local r = shop.rect
		if shop.kind == "board" then
			-- Leaderboard board: two posts and a big face toward the plaza (-Z). LeaderboardService
			-- puts a SurfaceGui on "Face".
			local cx = (r.minX + r.maxX) / 2
			local z = r.minZ + 3
			local model = Instance.new("Model")
			model.Name = shop.id
			local width = r.maxX - r.minX - 2
			for _, side in { -1, 1 } do
				part({ Name = "Post", Size = Vector3.new(1.4, 17, 1.4), Position = Vector3.new(cx + side * (width / 2 - 0.2), C.PLAZA_TOP + 8.5, z + 0.9), Color = Palette.Plank, Parent = model })
			end
			part({ Name = "Frame", Size = Vector3.new(width + 1, 13, 0.8), Position = Vector3.new(cx, C.PLAZA_TOP + 10, z + 0.5), Color = Palette.Plank, Parent = model })
			part({ Name = "Face", Size = Vector3.new(width, 12, 0.4), Position = Vector3.new(cx, C.PLAZA_TOP + 10, z), Color = Color3.fromHex("#1E2A44"), Smooth = true, Parent = model })
			model.Parent = folder
			continue
		end
		local cx, cz = (r.minX + r.maxX) / 2, (r.minZ + r.maxZ) / 2
		local model = Instance.new("Model")
		model.Name = shop.id
		-- Base reaches below the ground so the stall never floats; top at plaza + 0.6.
		part({ Name = "Base", Size = Vector3.new(r.maxX - r.minX, C.PLAZA_TOP + 1.1, r.maxZ - r.minZ), Position = Vector3.new(cx, (C.PLAZA_TOP + 0.6 - 0.5) / 2, cz), Color = Palette.Plank, Parent = model })
		part({ Name = "Counter", Size = Vector3.new(r.maxX - r.minX - 2, 3, 1.6), Position = Vector3.new(cx, C.PLAZA_TOP + 2.1, r.minZ + 1.6), Color = Palette.Plank, Parent = model })
		part({ Name = "BackWall", Size = Vector3.new(r.maxX - r.minX - 1, 7.15, 0.6), Position = Vector3.new(cx, C.PLAZA_TOP + 0.6 + 3.575, r.maxZ - 0.8), Color = Palette.Dirt, Parent = model })
		for _, side in { -1, 1 } do -- front awning posts
			part({ Name = "AwningPost", Size = Vector3.new(0.6, 7.15, 0.6), Position = Vector3.new(cx + side * ((r.maxX - r.minX) / 2 - 0.6), C.PLAZA_TOP + 0.6 + 3.575, r.minZ + 0.5), Color = Palette.Plank, Parent = model })
		end
		for i = 0, 3 do -- striped awning
			part({
				Name = "Awning",
				Size = Vector3.new((r.maxX - r.minX + 2) / 4, 0.5, r.maxZ - r.minZ),
				Position = Vector3.new(r.minX - 1 + (i + 0.5) * (r.maxX - r.minX + 2) / 4, C.PLAZA_TOP + 8, cz), -- bottom 7.75 = wall top
				Color = if i % 2 == 0 then Palette.Awning else Color3.new(1, 1, 1),
				Parent = model,
			})
		end
		signBoard("Sign", Vector3.new(cx, C.PLAZA_TOP + 8.25 + 1.2, r.minZ + 0.2), Vector2.new(12, 2.4), shop.label, Palette.Plank, model, Vector3.new(0, 0, -1))
		model.Parent = folder
	end

	-- Visitor spawn in the middle of the plaza (used before a plot is assigned / when full).
	local centre = Vector3.new(0, C.PLAZA_TOP + 3, (layout.plaza.minZ + layout.plaza.maxZ) / 2)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "VisitorSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Position = Vector3.new(centre.X, C.PLAZA_TOP + 0.5, centre.Z)
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = folder

	folder.Parent = parent
	return CFrame.lookAt(centre, centre + Vector3.new(0, 0, 1))
end

-- Themed wall decoration along one side of a band (side = -1 left, +1 right). The wall body
-- itself is built by the caller; this adds the style's silhouette details (V7 §5A, owner request:
-- custom walls per area). All decor sits on or outside the wall, never inside the lane.
local function wallDecor(style: string, side: number, x0: number, z0: number, z1: number, top: number, th: any, rng: Random, parent: Instance)
	local base, cap, accent = Color3.fromHex(th.wall[1]), Color3.fromHex(th.wall[2]), Color3.fromHex(th.wall[3])
	local len = z1 - z0
	if style == "cliff" or style == "mesa" or style == "bones" then
		-- the mountains (canyonWall) replace the old stepped ledges and cliff-top trees
		if style == "cliff" then
			return
		elseif style == "mesa" then
			for k = 1, 3 do -- strata bands on the inner face
				part({ Name = "Strata", Size = Vector3.new(0.3, 1, len), Position = Vector3.new(x0 - side * 0.05, C.BAND_TOP + k * 4.5, (z0 + z1) / 2), Color = accent, Parent = parent })
			end
		else -- bones: white rib arches leaning over the wall
			for z = z0 + 10, z1 - 10, 20 do
				for k = 0, 2 do
					part({ Name = "Rib", Size = Vector3.new(1, 7 - k, 1), CFrame = CFrame.new(x0 + side * 1.2, top + 3, z + k * 3) * CFrame.Angles(0, 0, side * -0.5), Color = accent, Parent = parent })
				end
			end
		end
	elseif style == "logs" then
		for z = z0 + 2, z1 - 1, 4 do -- palisade: log tops stand above the cap
			part({ Name = "Log", Size = Vector3.new(2, 4 + (z % 3), 2), Position = Vector3.new(x0 + side * 2, top + 2.6, z), Color = if (z // 4) % 2 == 0 then accent else accent:Lerp(base, 0.4), Parent = parent })
		end
	elseif style == "reeds" then
		for z = z0 + 2, z1 - 2, 3 do
			for k = -1, 1 do
				part({ Name = "Reed", Size = Vector3.new(0.6, 4 + rng:NextNumber(0, 3), 0.6), Position = Vector3.new(x0 + side * (2 + k * 0.9), top + 2.6, z + k * 0.7), Color = if k == 0 then accent else cap, CanCollide = false, Parent = parent })
			end
		end
	elseif style == "vines" then
		for z = z0 + 4, z1 - 4, 6 do -- hanging vines on the inner face
			local h = rng:NextNumber(5, 11)
			part({ Name = "Vine", Size = Vector3.new(0.5, h, 1.2), Position = Vector3.new(x0 - side * 0.2, top - h / 2, z), Color = if (z // 6) % 2 == 0 then accent else cap, CanCollide = false, Parent = parent })
		end
	elseif style == "brick" or style == "gold" or style == "lava" then
		-- pillars every 20 studs and crenels on the cap
		for z = z0 + 10, z1 - 10, 20 do
			part({ Name = "Pillar", Size = Vector3.new(C.WALL_THICKNESS + 1.2, top - C.BAND_TOP + 3, 3), Position = Vector3.new(x0 + side * C.WALL_THICKNESS / 2, (top + C.BAND_TOP) / 2 + 1.5, z), Color = if style == "gold" then accent else cap, Material = if style == "gold" then Enum.Material.Neon else nil, Parent = parent })
		end
		for z = z0 + 3, z1 - 3, 6 do
			part({ Name = "Crenel", Size = Vector3.new(C.WALL_THICKNESS - 0.4, 2, 2.6), Position = Vector3.new(x0 + side * C.WALL_THICKNESS / 2, top + 1.8, z), Color = cap, Parent = parent })
		end
		if style == "lava" then -- glowing seam along the foot of the wall
			part({ Name = "LavaSeam", Size = Vector3.new(0.4, 0.8, len), Position = Vector3.new(x0 - side * 0.1, C.BAND_TOP + 0.5, (z0 + z1) / 2), Color = accent, Material = Enum.Material.Neon, Parent = parent })
		end
	elseif style == "ice" or style == "crystals" then
		for z = z0 + 4, z1 - 4, 8 do
			local h = rng:NextNumber(4, 8)
			part({
				Name = "Crystal",
				Size = Vector3.new(2, h, 2),
				CFrame = CFrame.new(x0 + side * 2, top + h / 2 - 0.5, z) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 1.5), side * rng:NextNumber(0.1, 0.35)),
				Color = if (z // 8) % 2 == 0 then accent else cap,
				Material = if style == "crystals" then Enum.Material.Neon else Enum.Material.Ice,
				Parent = parent,
			})
		end
	elseif style == "coral" or style == "mushrooms" or style == "clouds" then
		for z = z0 + 3, z1 - 3, 7 do
			local s = rng:NextNumber(3, 5)
			local color = if style == "clouds" then cap elseif (z // 7) % 2 == 0 then accent else cap
			if style == "mushrooms" then
				part({ Name = "Stem", Size = Vector3.new(1.4, 3, 1.4), Position = Vector3.new(x0 + side * 2, top + 1.5, z), Color = Color3.fromHex("#FFF2D8"), Parent = parent })
				part({ Name = "Cap", Size = Vector3.new(s, 1.6, s), Position = Vector3.new(x0 + side * 2, top + 3.6, z), Color = color, Parent = parent })
			else
				part({ Name = "Blob", Size = Vector3.new(s, s * 0.7, s), Position = Vector3.new(x0 + side * 2, top + s * 0.3, z), Color = color, Parent = parent })
				part({ Name = "BlobTop", Size = Vector3.new(s * 0.6, s * 0.5, s * 0.6), Position = Vector3.new(x0 + side * 2.3, top + s * 0.75 + 0.05, z + 0.4), Color = color:Lerp(Color3.new(1, 1, 1), 0.2), Parent = parent })
			end
		end
	elseif style == "stars" then
		for _ = 1, math.floor(len / 6) do
			part({ Name = "Star", Size = Vector3.one * rng:NextNumber(0.5, 1.2), Position = Vector3.new(x0 - side * 0.3, rng:NextNumber(C.BAND_TOP + 2, top - 1), rng:NextNumber(z0 + 1, z1 - 1)), Color = accent, Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
		end
	end
end

-- One canyon side along [z0, z1] as blocky mountains (owner, 2026-12-02: "more like mountains
-- instead of a big flat lane"). x0 = the lane-side face, x1 = the outer edge. A grid of studded
-- blocks: the column at the lane is a flat checker cliff (burrows, decor, steady view of the
-- animals); every column further out steps higher with some randomness, so the skyline reads as
-- stepped hills. Each block = a brown body (two-tone checker) + a cap-coloured top. `rampFrom`
-- keeps the mountains low next to the hub so the plots still see down the lane.
-- `near` bands use smaller blocks; far bands bigger ones (part budget).
local function canyonWall(side: number, x0: number, x1: number, z0: number, z1: number, height: number, th: any, near: boolean, rampFrom: number, rng: Random, parent: Instance)
	local base, cap = Color3.fromHex(th.wall[1]), Color3.fromHex(th.wall[2])
	local baseB = base:Lerp(Color3.new(1, 1, 1), 0.14)
	local capB = cap:Lerp(Color3.new(1, 1, 1), 0.18)
	local bottom = C.BAND_TOP - 0.6
	local top0 = bottom + height -- the lane-edge cliff top
	local lip = 2.5 -- cap thickness
	local width = math.abs(x1 - x0)
	local first = C.WALL_THICKNESS * 2 -- the flat lane-edge column
	local nx = math.max(1, math.round((width - first) / (if near then 14 else 24)))
	local colW = (width - first) / nx
	local nz = math.max(1, math.round((z1 - z0) / (if near then 16 else 32)))
	local rowL = (z1 - z0) / nz
	local rows = if near then 3 else 2
	local function block(name: string, xa: number, xb: number, ya: number, yb: number, za: number, zb: number, color: Color3)
		part({
			Name = name,
			Size = Vector3.new(xb - xa, yb - ya, zb - za),
			Position = Vector3.new(x0 + side * (xa + xb) / 2, (ya + yb) / 2, (za + zb) / 2),
			Color = color,
			Parent = parent,
		})
	end
	local tops = {}
	for j = 0, nz - 1 do
		local za, zb = z0 + j * rowL, z0 + (j + 1) * rowL
		-- lane-edge cliff: checker rows up the face, then the cap
		local rowH = (height - lip) / rows
		for r = 0, rows - 1 do
			block("CanyonFace", 0, first, bottom + r * rowH, bottom + (r + 1) * rowH, za, zb, if (j + r) % 2 == 0 then base else baseB)
		end
		block("CanyonTop", 0, first, top0 - lip, top0, za, zb, if j % 2 == 0 then cap else capB)
		-- mountains: each column steps up from the one before, height on a 2-stud grid
		local ramp = math.clamp(((za + zb) / 2 - rampFrom) / 48, 0.25, 1)
		local h = top0
		for i = 0, nx - 1 do
			h += (3 + rng:NextNumber(0, 5)) * ramp
			local hTop = top0 + math.floor((h - top0) / 2 + 0.5) * 2
			local xa = first + i * colW
			local xb = xa + colW
			block("Mountain", xa, xb, top0 - lip - 2, hTop - lip, za, zb, if (i + j) % 2 == 0 then base else baseB)
			block("MountainTop", xa, xb, hTop - lip, hTop, za, zb, if (i + j) % 2 == 0 then cap else capB)
			table.insert(tops, { (xa + xb) / 2, hTop, (za + zb) / 2 })
		end
	end
	wallDecor(th.style, side, x0, z0, z1, top0, th, rng, parent)
	-- a few voxel trees on the mountain tops
	if near then
		for _ = 1, 3 do
			local t = tops[rng:NextInteger(1, #tops)]
			blockTree(Vector3.new(x0 + side * t[1], t[2], t[3] + rng:NextNumber(-3, 3)), rng, parent)
		end
	end
end

local function buildLane(layout: MapLayout.Layout, rng: Random, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Lane"
	local half = C.LANE_WIDTH / 2
	for i, band in layout.bands do
		local biome = Biomes.list[i]
		local th = C.BAND_THEMES[i]
		local bandFolder = Instance.new("Folder")
		bandFolder.Name = ("Band%02d_%s"):format(i, biome.id)
		bandFolder:SetAttribute("Band", i)
		bandFolder:SetAttribute("BiomeId", biome.id)
		local floorA, floorB = Color3.fromHex(th.floor[1]), Color3.fromHex(th.floor[2])
		-- Themed checker floor: 10-stud tiles for the first bands, 20 further out (part budget).
		checker("Ground", band, C.BAND_TOP, 1.2, if i <= 2 then 10 else 20, floorA, floorB, bandFolder)

		-- Range marker: two low posts and a banner across the lane at the band's entrance (kept
		-- low so the elevated view looks over it).
		local z = band.minZ + 1
		for _, side in { -1, 1 } do
			part({ Name = "MarkerPost", Size = Vector3.new(1.6, 8, 1.6), Position = Vector3.new(side * (half - 2), C.BAND_TOP + 4, z), Color = Palette.Plank, Parent = bandFolder })
		end
		part({ Name = "MarkerBar", Size = Vector3.new(2 * (half - 2) + 1.6, 1.2, 1.2), Position = Vector3.new(0, C.BAND_TOP + 8.6, z), Color = Palette.Plank, Parent = bandFolder })
		local markerText = if i == 1 then biome.name else ("%s · %s Range"):format(biome.name, NumberFormat.short(biome.entry))
		signBoard("RangeMarker", Vector3.new(0, C.BAND_TOP + 8 - 1.7, z), Vector2.new(30, 3.4), markerText, floorA:Lerp(Color3.new(0, 0, 0), 0.4), bandFolder, Vector3.new(0, 0, -1))

		-- Burrows in the walls where animals come in and leave (same points WildlifeService uses).
		local area = MapLayout.wildArea(band, i, WildlifeConfig.EDGE_INSET, WildlifeConfig.NEAR_CLEAR)
		local cap = Color3.fromHex(th.wall[2])
		for _, den in MapLayout.dens(band, area, C.DENS_PER_SIDE) do
			local side = if den[1] < 0 then -1 else 1
			local dz, dh, dw = den[2], C.DEN_HEIGHT, C.DEN_WIDTH
			part({ Name = "DenHole", Size = Vector3.new(C.DEN_DEPTH, dh, dw), Position = Vector3.new(side * (half + 0.3), C.BAND_TOP + 0.05 + dh / 2, dz), Color = Color3.fromHex("#1A1410"), Smooth = true, Parent = bandFolder })
			part({ Name = "DenLintel", Size = Vector3.new(1.6, 1.4, dw + 2.4), Position = Vector3.new(side * (half + 0.1), C.BAND_TOP + dh + 0.75, dz), Color = cap, Parent = bandFolder })
			for _, e in { -1, 1 } do
				part({ Name = "DenPost", Size = Vector3.new(1.6, dh, 1.2), Position = Vector3.new(side * (half + 0.1), C.BAND_TOP + 0.05 + dh / 2, dz + e * (dw / 2 + 0.6)), Color = cap, Parent = bandFolder })
			end
			part({ Name = "DenMound", Size = Vector3.new(3, 0.5, dw), Position = Vector3.new(side * (half - 1.5), C.BAND_TOP + 0.15, dz), Color = Palette.Dirt, Parent = bandFolder })
		end

		-- Canyon walls on both sides, from the lane out to the hub's side walls (they also bound the
		-- lure and the animals).
		local outer = layout.rowWidth / 2 + (C.HUB_MARGIN or 4) + C.WALL_THICKNESS
		for _, side in { -1, 1 } do
			canyonWall(side, side * half, side * outer, band.minZ, band.maxZ, C.LANE_WALL_HEIGHT, th, i <= 3, layout.lane.minZ, rng, bandFolder)
		end
		bandFolder.Parent = folder
	end
	-- End wall closing the lane.
	local last = C.BAND_THEMES[#C.BAND_THEMES]
	local canyonOuter = layout.rowWidth / 2 + (C.HUB_MARGIN or 4) + C.WALL_THICKNESS
	part({ Name = "LaneEnd", Size = Vector3.new(2 * canyonOuter, C.LANE_WALL_HEIGHT, C.WALL_THICKNESS), Position = Vector3.new(0, C.BAND_TOP - 0.6 + C.LANE_WALL_HEIGHT / 2, layout.lane.maxZ + C.WALL_THICKNESS / 2), Color = Color3.fromHex(last.wall[1]), Parent = folder })
	-- Cliff under the platform edge: the hub stands above the sunken lane (owner, 2026-12-02).
	-- Three stacked strata, top just under the hub ground, lane-side face 0.05 back from the lane.
	local hubBottom = C.PLAZA_TOP - 3
	local cliffTop, cliffBottom = hubBottom - 0.05, C.BAND_TOP - 0.6
	local first = C.BAND_THEMES[1]
	local strata = { Color3.fromHex(first.wall[1]), Color3.fromHex(first.wall[1]):Lerp(Color3.new(0, 0, 0), 0.15), Color3.fromHex(first.wall[1]) }
	local step = (cliffTop - cliffBottom) / #strata
	for k, colour in strata do
		local y0 = cliffBottom + (k - 1) * step
		part({ Name = "LaneCliff", Size = Vector3.new(C.LANE_WIDTH + 2 * C.WALL_THICKNESS, step, 3), Position = Vector3.new(0, y0 + step / 2, layout.lane.minZ - 0.05 - 1.5), Color = colour, Parent = folder })
	end
	-- Players can't walk into the lane: an invisible barrier across its entrance (rays pass through).
	part({
		Name = "LaneBarrier",
		Size = Vector3.new(C.LANE_WIDTH, 40, 1),
		Position = Vector3.new(0, 20, layout.lane.minZ + 0.5),
		Transparency = 1,
		CanQuery = false,
		CanTouch = false,
		Smooth = true,
		Parent = folder,
	})
	folder.Parent = parent
end

-- Hub border: studded stepped-cliff walls around plots, plaza and platform row (owner request),
-- trees on the back wall, solid ground under the hub; the template Baseplate is hidden.
local function buildHub(layout: MapLayout.Layout, rng: Random, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Hub"
	local h = layout.hub
	local th = C.BAND_THEMES[1]
	-- One bright green studded checker for the whole hub (owner reference, 2026-12-02); it is the
	-- only surface at PLAZA_TOP, so nothing sits a hair under it and fights while the camera orbits.
	checker("HubGround", h, C.PLAZA_TOP, 3, 12, Palette.Grass, Palette.GrassLight, folder)
	local t, height = C.WALL_THICKNESS, C.HUB_WALL_HEIGHT
	local y = C.PLAZA_TOP - 1 + height / 2
	local base, cap = Color3.fromHex(th.wall[1]), Color3.fromHex(th.wall[2])
	local function wallX(x: number, z0: number, z1: number, side: number)
		part({ Name = "HubWall", Size = Vector3.new(t, height, z1 - z0), Position = Vector3.new(x + side * t / 2, y, (z0 + z1) / 2), Color = base, Parent = folder })
		part({ Name = "HubWallCap", Size = Vector3.new(t + 1, 1.2, z1 - z0), Position = Vector3.new(x + side * t / 2, C.PLAZA_TOP - 1 + height + 0.6, (z0 + z1) / 2), Color = cap, Parent = folder })
	end
	local function wallZ(z: number, x0: number, x1: number, side: number)
		part({ Name = "HubWall", Size = Vector3.new(x1 - x0, height, t), Position = Vector3.new((x0 + x1) / 2, y, z + side * t / 2), Color = base, Parent = folder })
		part({ Name = "HubWallCap", Size = Vector3.new(x1 - x0, 1.2, t + 1), Position = Vector3.new((x0 + x1) / 2, C.PLAZA_TOP - 1 + height + 0.6, z + side * t / 2), Color = cap, Parent = folder })
	end
	wallX(h.minX, h.minZ - t, h.maxZ, -1) -- left
	wallX(h.maxX, h.minZ - t, h.maxZ, 1) -- right
	wallZ(h.minZ, h.minX, h.maxX, -1) -- back
	-- front: open onto the canyon tops (owner reference); an invisible barrier keeps players in
	part({ Name = "HubFrontBarrier", Size = Vector3.new(h.maxX - h.minX + 2 * t, 40, 1), Position = Vector3.new((h.minX + h.maxX) / 2, 20, h.maxZ + 0.5), Transparency = 1, CanQuery = false, CanTouch = false, Smooth = true, Parent = folder })
	-- voxel trees standing on the back wall, every ~22 studs
	for x = h.minX + 12, h.maxX - 12, 22 do
		blockTree(Vector3.new(x + rng:NextNumber(-3, 3), C.PLAZA_TOP - 1 + height + 1.2, h.minZ - t / 2), rng, folder)
	end
	folder.Parent = parent
end

local function neutraliseTemplate()
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		-- The play area has its own ground and walls; hide the endless template Baseplate.
		baseplate.Transparency = 1
		baseplate.CanCollide = false
		baseplate.CanQuery = false
		-- The Baseplate template's grid Texture shimmers as the camera moves; hide it this session.
		for _, child in baseplate:GetChildren() do
			if child:IsA("Texture") or child:IsA("Decal") then
				child.Transparency = 1
				print(("[WorldBuilder] Hid template %s on Baseplate (delete it in Studio to clean up)"):format(child.ClassName))
			end
		end
	end
	-- Template SpawnLocations would spawn players at random spots; disable them this session.
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("SpawnLocation") and descendant.Enabled then
			descendant.Enabled = false
			print(("[WorldBuilder] Disabled template SpawnLocation %s (delete it in Studio to clean up)"):format(descendant:GetFullName()))
		end
	end
end

function WorldBuilder.build(): World
	local existing = Workspace:FindFirstChild("World")
	if existing then
		existing:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "World"
	local rng = Random.new(20261202) -- deterministic layout

	neutraliseTemplate()
	local layout = MapLayout.build(WorldConfig, #Biomes.list)

	local visitorSpawn = buildPlaza(layout, root)
	buildLane(layout, rng, root)

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = root
	local plots = {}
	for _, info in layout.plots do
		table.insert(plots, buildPlot(info, plotsFolder))
	end

	buildHub(layout, rng, root)
	-- P6 set dressing (D-058): own seeds, so it never shifts the layout above.
	Decor.lane(layout, root)
	Decor.plaza(layout, root)

	root.Parent = Workspace
	print(("[WorldBuilder] Built %d plots, plaza, platform, %d lane bands"):format(#plots, #layout.bands))
	return { plots = plots, visitorSpawn = visitorSpawn, layout = layout }
end

return WorldBuilder
