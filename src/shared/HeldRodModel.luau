--!strict
-- HeldRodModel: the rod in the player's hand, built from parts per tier (Config/RodLooks) until
-- the owner uploads the FBX meshes. Local frame: grip centred on the origin, rod along -Z, reel
-- on the -X side. Late tiers (Config/Auras.rods) get their aura. Parts are unanchored and
-- massless; the caller welds PrimaryPart "Handle" to the hand.

local Shared = script.Parent
local RodLooks = require(Shared.Config.RodLooks)
local Auras = require(Shared.Config.Auras)
local Aura = require(Shared.Effects.Aura)

local HeldRodModel = {}

HeldRodModel.LENGTH = 6 -- studs, grip end to tip

local function piece(model: Model, name: string, size: Vector3, cf: CFrame, color: string, neon: boolean?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = Color3.fromHex(color)
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Anchored = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

-- Cylinder parts run along their X axis: turn X onto -Z.
local ALONG = CFrame.Angles(0, math.rad(90), 0)

function HeldRodModel.build(tier: number): Model
	local look = RodLooks[math.clamp(tier, 1, #RodLooks)]
	local model = Instance.new("Model")
	model.Name = "HeldRod"
	local handle = piece(model, "Handle", Vector3.new(1.4, 0.32, 0.32), ALONG, look.grip, false, Enum.PartType.Cylinder)
	model.PrimaryPart = handle
	-- shaft: three tapering segments, a slight upward bend
	local z, y = -0.7, 0
	local lens = { 1.6, 1.5, 1.4 }
	local widths = { 0.24, 0.18, 0.12 }
	local parts: { BasePart } = { handle }
	local last: BasePart = handle
	for i, len in lens do
		local pitch = math.rad(4 * i)
		local mid = CFrame.new(0, y, z) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -len / 2)
		last = piece(model, "Shaft" .. i, Vector3.new(len, widths[i], widths[i]), mid * ALONG, look.shaft, false, Enum.PartType.Cylinder)
		table.insert(parts, last)
		local tipCf = CFrame.new(0, y, z) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -len)
		y, z = tipCf.Position.Y, tipCf.Position.Z
		local band = piece(model, "Band" .. i, Vector3.new(0.08, widths[i] * 1.35, widths[i] * 1.35), tipCf * ALONG, look.accent, false, Enum.PartType.Cylinder)
		table.insert(parts, band)
	end
	local tip = piece(model, "Tip", Vector3.new(0.22, 0.22, 0.22), CFrame.new(0, y, z), look.tip, look.glowTip == true, Enum.PartType.Ball)
	table.insert(parts, tip)
	-- side reel
	local reel = piece(model, "Reel", Vector3.new(0.28, 0.62, 0.62), CFrame.new(-0.3, 0, -0.95), look.reel, false, Enum.PartType.Cylinder)
	table.insert(parts, reel)
	table.insert(parts, piece(model, "Crank", Vector3.new(0.08, 0.36, 0.08), CFrame.new(-0.48, 0.18, -0.95), look.grip))
	for _, p in parts do
		if p ~= handle then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = handle, p
			w.Parent = p
		end
	end
	local spec = Auras.rods[tier]
	if spec then
		Aura.attach(last, spec, 0.55, CFrame.new(last.Position) * CFrame.Angles(math.rad(90), 0, 0))
		local tipSpec = table.clone(spec)
		tipSpec.ring = nil
		tipSpec.rate = math.floor(spec.rate * 0.6)
		Aura.attach(tip, tipSpec, 0.4)
	end
	return model
end

return HeldRodModel
