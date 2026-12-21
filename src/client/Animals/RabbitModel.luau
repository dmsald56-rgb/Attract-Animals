--!strict
-- RabbitModel: the Bramble Rabbit graybox, built on the client from primitives (no asset ids).
-- Silhouette (docs/Art Direction.md): low pear-shaped body, one upright and one FOLDED
-- leaf-shaped ear, coral ear tips (the only coral besides ripe berries), white tail.
-- Parts are posed every frame by AnimalView through RabbitModel.pose().

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Palette = require(Shared.Config.Palette)

local RabbitModel = {}

local FUR = Palette.Soil:Lerp(Palette.Canvas, 0.42)
local FUR_SHADE = Palette.Soil:Lerp(Palette.Canvas, 0.2)
local TAIL = Color3.fromRGB(252, 250, 244)

-- group: which pose channel moves the part. pivot/offset: part CFrame = body * pivot * anim * offset.
type PartSpec = { name: string, size: Vector3, color: Color3, group: string, pivot: CFrame, offset: CFrame, ball: boolean? }

export type Handle = {
	model: Model,
	parts: { { part: BasePart, group: string, pivot: CFrame, offset: CFrame } },
	dirt: ParticleEmitter,
}

export type Pose = {
	cframe: CFrame, -- position on the ground + facing (look = forward)
	bodyDrop: number, -- sink into grass (peek) / crouch (nap)
	pitch: number, -- lean forward (eat, dig, hop)
	foldedEar: number, -- extra rotation of the folded ear (twitch)
	uprightEar: number,
	tailLift: number,
}

local ROT_FOLDED = CFrame.new(-0.32, 1.9, -0.95) * CFrame.Angles(0.25, 0, math.rad(72))
local ROT_UPRIGHT = CFrame.new(0.3, 1.9, -0.95) * CFrame.Angles(-0.18, 0, math.rad(-8))

local SPECS: { PartSpec } = {
	{ name = "Haunch", size = Vector3.new(1.75, 1.45, 1.5), color = FUR, group = "body", pivot = CFrame.new(0, 0.78, 0.45), offset = CFrame.identity },
	{ name = "Chest", size = Vector3.new(1.3, 1.15, 1.3), color = FUR, group = "body", pivot = CFrame.new(0, 0.85, -0.45), offset = CFrame.identity },
	{ name = "Head", size = Vector3.new(1.05, 0.95, 1.1), color = FUR, group = "body", pivot = CFrame.new(0, 1.42, -0.98), offset = CFrame.identity },
	{ name = "EyeL", size = Vector3.new(0.17, 0.2, 0.17), color = Palette.Ink, group = "body", pivot = CFrame.new(-0.36, 1.55, -1.38), offset = CFrame.identity, ball = true },
	{ name = "EyeR", size = Vector3.new(0.17, 0.2, 0.17), color = Palette.Ink, group = "body", pivot = CFrame.new(0.36, 1.55, -1.38), offset = CFrame.identity, ball = true },
	{ name = "Nose", size = Vector3.new(0.16, 0.12, 0.12), color = Palette.Ink, group = "body", pivot = CFrame.new(0, 1.36, -1.53), offset = CFrame.identity, ball = true },
	{ name = "PawL", size = Vector3.new(0.3, 0.24, 0.5), color = FUR_SHADE, group = "body", pivot = CFrame.new(-0.33, 0.13, -0.8), offset = CFrame.identity },
	{ name = "PawR", size = Vector3.new(0.3, 0.24, 0.5), color = FUR_SHADE, group = "body", pivot = CFrame.new(0.33, 0.13, -0.8), offset = CFrame.identity },
	{ name = "FootL", size = Vector3.new(0.42, 0.28, 0.95), color = FUR_SHADE, group = "body", pivot = CFrame.new(-0.55, 0.15, 0.55), offset = CFrame.identity },
	{ name = "FootR", size = Vector3.new(0.42, 0.28, 0.95), color = FUR_SHADE, group = "body", pivot = CFrame.new(0.55, 0.15, 0.55), offset = CFrame.identity },
	-- Leaf-shaped ears: thin ellipsoids with coral tips. The left one is folded over.
	{ name = "EarFolded", size = Vector3.new(0.24, 1.25, 0.58), color = FUR, group = "earFolded", pivot = ROT_FOLDED, offset = CFrame.new(0, 0.6, 0) },
	{ name = "EarFoldedTip", size = Vector3.new(0.26, 0.42, 0.46), color = Palette.BerryCoral, group = "earFolded", pivot = ROT_FOLDED, offset = CFrame.new(0, 1.12, 0) },
	{ name = "EarUpright", size = Vector3.new(0.24, 1.3, 0.58), color = FUR, group = "earUpright", pivot = ROT_UPRIGHT, offset = CFrame.new(0, 0.62, 0) },
	{ name = "EarUprightTip", size = Vector3.new(0.26, 0.42, 0.46), color = Palette.BerryCoral, group = "earUpright", pivot = ROT_UPRIGHT, offset = CFrame.new(0, 1.16, 0) },
	{ name = "Tail", size = Vector3.new(0.62, 0.62, 0.62), color = TAIL, group = "tail", pivot = CFrame.new(0, 1.0, 1.18), offset = CFrame.identity, ball = true },
}

function RabbitModel.build(): Handle
	local model = Instance.new("Model")
	model.Name = "BrambleRabbit"
	local parts = {}
	for _, spec in SPECS do
		local p = Instance.new("Part")
		p.Name = spec.name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Color = spec.color
		p.Size = spec.size
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere -- ellipsoid of the part's size
		mesh.Parent = p
		p.Parent = model
		table.insert(parts, { part = p, group = spec.group, pivot = spec.pivot, offset = spec.offset })
	end
	model.PrimaryPart = parts[1].part

	-- A few soil specks while digging (default particle texture, no asset id).
	local attachment = Instance.new("Attachment")
	attachment.Name = "DigPoint"
	attachment.Parent = parts[2].part -- chest
	attachment.Position = Vector3.new(0, -0.6, -0.4)
	local dirt = Instance.new("ParticleEmitter")
	dirt.Name = "Dirt"
	dirt.Color = ColorSequence.new(Palette.Soil, Palette.DarkSoil)
	dirt.Size = NumberSequence.new(0.25, 0.05)
	dirt.Lifetime = NumberRange.new(0.4, 0.7)
	dirt.Speed = NumberRange.new(3, 5)
	dirt.SpreadAngle = Vector2.new(35, 35)
	dirt.Acceleration = Vector3.new(0, -20, 0)
	dirt.Rate = 10
	dirt.LightEmission = 0
	dirt.Enabled = false
	dirt.Parent = attachment

	return { model = model, parts = parts, dirt = dirt }
end

function RabbitModel.pose(handle: Handle, pose: Pose)
	local body = pose.cframe * CFrame.new(0, -pose.bodyDrop, 0) * CFrame.Angles(-pose.pitch, 0, 0)
	for _, entry in handle.parts do
		local anim = CFrame.identity
		if entry.group == "earFolded" then
			anim = CFrame.Angles(0, 0, pose.foldedEar)
		elseif entry.group == "earUpright" then
			anim = CFrame.Angles(pose.uprightEar, 0, 0)
		elseif entry.group == "tail" then
			anim = CFrame.new(0, pose.tailLift, 0)
		end
		entry.part.CFrame = body * entry.pivot * anim * entry.offset
	end
end

return RabbitModel
