--!strict
-- ItemModels: builds habitat items from Roblox primitives (no asset ids), used by the server for
-- placed items and by the client for placement ghosts. Each model has a PrimaryPart "Root"
-- (invisible footprint plate) at ground level; parts are positioned relative to it.
-- Art: docs/Art Direction.md (coral only on ripe berries; large plant silhouettes).

local Shared = script.Parent
local Grid = require(Shared.Grid)
local Palette = require(Shared.Config.Palette)
local Items = require(Shared.Config.Items)

local ItemModels = {}

local BERRY_SIZE = 0.9 -- about a rabbit paw on screen; exaggerate after the phone test if needed
local UNRIPE = Palette.LightLeaf:Lerp(Palette.Canvas, 0.25)

local function part(props: { [string]: any }): BasePart
	local p = Instance.new(props.ClassName or "Part") :: BasePart
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local parent = props.Parent
	for k, v in props do
		if k ~= "ClassName" and k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function newModel(itemId: string): (Model, BasePart)
	local def = Items.defs[itemId]
	local model = Instance.new("Model")
	model.Name = itemId
	local root = part({
		Name = "Root",
		Size = Vector3.new(def.w * Grid.CELL - 0.2, 0.2, def.d * Grid.CELL - 0.2),
		CFrame = CFrame.new(0, 0.1, 0),
		Transparency = 1,
		CanQuery = true, -- tap/click anywhere on the footprint to select
		Parent = model,
	})
	root.PivotOffset = CFrame.new(0, -0.1, 0) -- pivot at ground level
	model.PrimaryPart = root
	return model, root
end

local function ball(name: string, size: number, at: Vector3, color: Color3, parent: Instance): BasePart
	return part({ Name = name, Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), CFrame = CFrame.new(at), Color = color, Parent = parent })
end

local function buildBerryBush(): Model
	local model = newModel("berry_bush")
	part({
		Name = "Mound",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 5.4, 5.4),
		CFrame = CFrame.new(0, 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Palette.Soil,
		Parent = model,
	})
	-- Invisible collider so players walk around the bush (Items.blocksPlayers).
	part({ Name = "Blocker", Size = Vector3.new(7, 5, 7), CFrame = CFrame.new(0, 2.5, 0), Transparency = 1, CanCollide = true, CanQuery = false, Parent = model })

	local sprout = folder("Sprout", model)
	ball("Leaf", 1.4, Vector3.new(-0.45, 0.85, 0.1), Palette.LightLeaf, sprout)
	ball("Leaf", 1.2, Vector3.new(0.5, 0.8, -0.2), Palette.LightLeaf, sprout)

	local young = folder("Young", model)
	ball("Leaf", 3.0, Vector3.new(-0.9, 1.7, 0.4), Palette.ShadedLeaf, young)
	ball("Leaf", 3.0, Vector3.new(0.9, 1.8, -0.3), Palette.LightLeaf, young)
	ball("Leaf", 2.6, Vector3.new(0, 2.5, 0.6), Palette.ShadedLeaf, young)

	local full = folder("Full", model)
	local masses = {
		{ c = Vector3.new(-1.6, 2.2, 0.8), d = 4.2, color = Palette.ShadedLeaf },
		{ c = Vector3.new(1.6, 2.3, -0.6), d = 4.4, color = Palette.LightLeaf },
		{ c = Vector3.new(0, 3.5, 0), d = 4.6, color = Palette.ShadedLeaf },
		{ c = Vector3.new(-0.4, 2.0, -1.8), d = 3.8, color = Palette.LightLeaf },
		{ c = Vector3.new(0.8, 2.0, 1.9), d = 3.8, color = Palette.ShadedLeaf },
	}
	for _, m in masses do
		ball("Leaf", m.d, m.c, m.color, full)
	end
	-- Berries sit just outside the leaf masses, facing outward and upward so they read from the path.
	local berries = folder("Berries", full)
	local spots = {
		{ 1, Vector3.new(-1, 0.3, 0.5) }, { 1, Vector3.new(-0.3, 0.2, 1) }, { 2, Vector3.new(1, 0.3, -0.4) },
		{ 2, Vector3.new(0.4, 0.5, -1) }, { 3, Vector3.new(0.2, 1, 0.4) }, { 3, Vector3.new(-0.6, 0.8, -0.5) },
		{ 4, Vector3.new(-0.7, 0.2, -1) }, { 5, Vector3.new(0.6, 0.3, 1) }, { 5, Vector3.new(1, 0.1, 0.4) },
	}
	for _, spot in spots do
		local m = masses[spot[1]]
		local dir = spot[2].Unit
		ball("Berry", BERRY_SIZE, m.c + dir * (m.d / 2 + BERRY_SIZE * 0.2), UNRIPE, berries)
	end
	return model
end

local function buildGrassTuft(): Model
	local model = newModel("grass_tuft")
	local rng = Random.new(7) -- same look for every tuft
	local colors = { Palette.Meadow, Palette.LightLeaf, Palette.ShadedLeaf }
	for i = 1, 8 do
		local angle = (i / 8) * math.pi * 2
		local radius = rng:NextNumber(0.2, 1.2)
		local height = rng:NextNumber(1.6, 2.8)
		part({
			ClassName = "WedgePart",
			Name = "Blade",
			Size = Vector3.new(0.35, height, 1.0),
			CFrame = CFrame.new(math.cos(angle) * radius, height / 2, math.sin(angle) * radius)
				* CFrame.Angles(rng:NextNumber(-0.25, 0.25), angle, rng:NextNumber(-0.2, 0.2)),
			Color = colors[(i % 3) + 1],
			Parent = model,
		})
	end
	return model
end

local function buildReed(): Model
	local model = newModel("reed")
	local rng = Random.new(11)
	for i = 1, 5 do
		local x, z = rng:NextNumber(-1.1, 1.1), rng:NextNumber(-1.1, 1.1)
		local height = rng:NextNumber(3.6, 5)
		part({
			Name = "Stem",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(height, 0.25, 0.25),
			CFrame = CFrame.new(x, height / 2, z) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Palette.ShadedLeaf,
			Parent = model,
		})
		if i <= 3 then
			part({
				Name = "Head",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(1.1, 0.5, 0.5),
				CFrame = CFrame.new(x, height - 0.8, z) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Palette.Soil,
				Parent = model,
			})
		end
	end
	return model
end

local BUILDERS: { [string]: () -> Model } = {
	berry_bush = buildBerryBush,
	grass_tuft = buildGrassTuft,
	reed = buildReed,
}

function ItemModels.build(itemId: string): Model
	local builder = BUILDERS[itemId]
	assert(builder, "No model builder for item " .. tostring(itemId))
	return builder()
end

-- Shows one growth pose and colours the berries (server sets this from BushGrowth).
function ItemModels.applyBushState(model: Model, stage: string, ripe: boolean)
	local poses = { Sprout = "sprout", Young = "young", Full = "full" }
	for folderName, stageName in poses do
		local f = model:FindFirstChild(folderName)
		if f then
			local visible = stageName == stage
			for _, d in f:GetDescendants() do
				if d:IsA("BasePart") then
					d.Transparency = if visible then 0 else 1
					if d.Name == "Berry" then
						d.Color = if ripe then Palette.BerryCoral else UNRIPE
					end
				end
			end
		end
	end
	model:SetAttribute("Stage", stage)
	model:SetAttribute("Ripe", ripe)
end

-- Turns a model into a see-through placement preview (client only).
function ItemModels.makeGhost(model: Model)
	if model.Name == "berry_bush" then
		ItemModels.applyBushState(model, "full", false)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Transparency < 1 then
				d.Transparency = 0.45
			end
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
end

-- Animal-made features (Config/Features). The hollow reads as "a scoop of dark soil" with a
-- lip of dug earth: a sunken dark disc (top +0.14, clear of the StarterPatch at +0.10) ringed
-- by soil lumps. Root plate is queryable so players can inspect it.
function ItemModels.buildFeature(kind: string): Model
	assert(kind == "hollow", "No model builder for feature " .. tostring(kind))
	local model = Instance.new("Model")
	model.Name = kind
	local root = part({
		Name = "Root",
		Size = Vector3.new(2 * Grid.CELL - 0.2, 0.2, 2 * Grid.CELL - 0.2),
		CFrame = CFrame.new(0, 0.1, 0),
		Transparency = 1,
		CanQuery = true,
		Parent = model,
	})
	root.PivotOffset = CFrame.new(0, -0.1, 0)
	model.PrimaryPart = root
	part({
		Name = "Dip",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.28, 6, 6),
		CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Palette.DarkSoil,
		Parent = model,
	})
	local lumps = 10
	for i = 1, lumps do
		local angle = (i / lumps) * math.pi * 2
		local lump = part({
			Name = "Lip",
			Size = Vector3.new(1.7, 0.7, 1.1),
			CFrame = CFrame.new(math.cos(angle) * 3.3, 0.18, math.sin(angle) * 3.3) * CFrame.Angles(0, -angle, 0),
			Color = Palette.Soil,
			Parent = model,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = lump
	end
	return model
end

-- World CFrame for a feature anchored at cell (x, z) (features are not rotated).
function ItemModels.featureCFrame(origin: CFrame, w: number, d: number, x: number, z: number): CFrame
	local right, forward = Grid.footprintOffset(x, z, w, d, 0)
	return origin * CFrame.new(right, 0, -forward)
end

-- World CFrame for a footprint anchored at cell (x, z) with rotation r on a plot.
function ItemModels.cframeFor(origin: CFrame, itemId: string, x: number, z: number, r: number): CFrame
	local def = Items.defs[itemId]
	local right, forward = Grid.footprintOffset(x, z, def.w, def.d, r)
	return origin * CFrame.new(right, 0, -forward) * CFrame.Angles(0, -r * math.pi / 2, 0)
end

return ItemModels
