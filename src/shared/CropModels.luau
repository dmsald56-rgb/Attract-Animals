--!strict
-- CropModels: graybox crop models from Roblox primitives (no asset ids), stud-voxel style:
-- big readable fruit, stepped blocks, black-free flat colours. The carrot is a chunky orange
-- block with a stepped tip and three stepped leaves (V6 §3 step 2). Other plants get a coloured
-- fruit block until their art exists. Replaced by lihfolk-stud-voxel models in the art pass.

local Auras = require(script.Parent.Config.Auras)
local Aura = require(script.Parent.Effects.Aura)

local CropModels = {}

local FRUIT: { [string]: Color3 } = {
	carrot = Color3.fromHex("#FF8A1F"),
	strawberry = Color3.fromHex("#E8323C"),
	blueberry = Color3.fromHex("#3A5BD9"),
	sunflower = Color3.fromHex("#FFD21F"),
	bamboo = Color3.fromHex("#8BD94A"),
	golden_apple = Color3.fromHex("#FFC83D"),
}
local LEAF = Color3.fromHex("#42AD28")
local LEAF_LIGHT = Color3.fromHex("#94E83B")

local function block(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs -- stud world (built-in studs, no asset ids)
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Parent = model
end

-- `base` sits on the bed's top surface, facing the plaza. Pivot = base.
function CropModels.build(plantId: string, base: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Crop"
	model:SetAttribute("PlantId", plantId)
	local fruit = FRUIT[plantId] or Color3.fromHex("#FF5FA2")
	local up = function(y: number): CFrame
		return base * CFrame.new(0, y, 0)
	end
	if plantId == "carrot" then
		-- Root shoulders just above the soil, stepped tip pointing into it.
		block(model, "Root", Vector3.new(2.2, 1.6, 2.2), up(0.85), fruit) -- bottom 0.05 above the bed (no shared face)
		block(model, "RootStep", Vector3.new(1.4, 0.5, 1.4), up(0.1 + 0.05), fruit:Lerp(Color3.new(0, 0, 0), 0.12))
	else
		block(model, "Fruit", Vector3.new(2, 2, 2), up(1.0), fruit)
	end
	local top = if plantId == "carrot" then 1.6 else 2.0
	-- Three stepped leaves fanning out of the top.
	block(model, "LeafMid", Vector3.new(0.6, 2.2, 0.6), up(top + 1.1), LEAF)
	block(model, "LeafLeft", Vector3.new(0.6, 1.6, 0.6), up(top + 0.8) * CFrame.new(-0.7, 0, 0) * CFrame.Angles(0, 0, math.rad(25)), LEAF_LIGHT)
	block(model, "LeafRight", Vector3.new(0.6, 1.6, 0.6), up(top + 0.8) * CFrame.new(0.7, 0, 0) * CFrame.Angles(0, 0, math.rad(-25)), LEAF_LIGHT)
	model.WorldPivot = base
	-- Late-game plants glow (Config/Auras): particles, light and spinning rune rings.
	local spec = Auras.plants[plantId]
	local fruitPart = model:FindFirstChild("Fruit")
	if spec and fruitPart and fruitPart:IsA("BasePart") then
		Aura.attach(fruitPart, spec, 2.2, base * CFrame.new(0, 0.3, 0))
	end
	return model
end

return CropModels
