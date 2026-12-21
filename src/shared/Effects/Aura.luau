--!strict
-- Aura: particles, a light and optional spinning rune rings around a part (Config/Auras).
-- Works on anchored parts (planted crops) and on unanchored welded parts (the held rod).
-- Ring centres carry the CollectionService tag Auras.TAG and attribute AuraSpin (rad/s); the
-- client's AuraSpinner turns them. Pure Roblox instances, no asset ids.

local CollectionService = game:GetService("CollectionService")

local Auras = require(script.Parent.Parent.Config.Auras)

local Aura = {}

local function seq(a: number, b: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function bit(size: Vector3, color: Color3, anchored: boolean): Part
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Neon
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Anchored = anchored
	p.Massless = true
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

-- One ring: an invisible centre part with `count` neon blocks around it (welded), spinning about
-- the centre's Y axis. `at` = centre CFrame. Anchored rings move by CFrame; welded rings by their
-- Weld (named AuraWeld) to `host`.
local function ring(parent: Instance, host: BasePart, at: CFrame, radius: number, color: Color3, spin: number, anchored: boolean): Part
	local centre = bit(Vector3.new(0.2, 0.2, 0.2), color, anchored)
	centre.Name = "AuraRing"
	centre.Transparency = 1
	centre.CFrame = at
	local count = math.clamp(math.floor(radius * 7), 8, 18)
	local block = math.clamp(radius * 0.18, 0.12, 0.35)
	for k = 1, count do
		local a = (k / count) * math.pi * 2
		local b = bit(Vector3.new(block, block * 0.5, block), color, false)
		b.Name = "Rune"
		b.CFrame = at * CFrame.Angles(0, a, 0) * CFrame.new(radius, 0, 0) * CFrame.Angles(0, math.rad(45), 0)
		if k % 3 == 0 then
			b.Transparency = 0.35
		end
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = centre, b
		w.Parent = b
		b.Parent = centre
	end
	if not anchored then
		local weld = Instance.new("Weld")
		weld.Name = "AuraWeld"
		weld.Part0 = host
		weld.Part1 = centre
		weld.C0 = host.CFrame:ToObjectSpace(at)
		weld.Parent = centre
	end
	centre:SetAttribute("AuraSpin", spin)
	CollectionService:AddTag(centre, Auras.TAG)
	centre.Parent = parent
	return centre
end

-- Adds the aura to `part`. `radius` sizes the rings and light; `ringAxis` = CFrame whose Y axis
-- the rings spin around (default: the part's own frame). Returns the created instances.
function Aura.attach(part: BasePart, spec: Auras.Spec, radius: number, ringAxis: CFrame?): { Instance }
	local made: { Instance } = {}
	local c1, c2 = Color3.fromHex(spec.colors[1]), Color3.fromHex(spec.colors[#spec.colors])
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Aura"
	pe.Texture = spec.texture
	pe.Color = ColorSequence.new(c1, c2)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = spec.rate
	pe.Lifetime = NumberRange.new(spec.lifetime * 0.6, spec.lifetime)
	pe.Speed = NumberRange.new(spec.speed * 0.4, spec.speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = seq(spec.size, 0)
	pe.Transparency = seq(0.15, 1)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-120, 120)
	pe.Acceleration = Vector3.new(0, 0.6, 0)
	pe.Parent = part
	table.insert(made, pe)
	if spec.light then
		local light = Instance.new("PointLight")
		light.Name = "AuraLight"
		light.Color = Color3.fromHex(spec.light)
		light.Brightness = 1.6
		light.Range = math.clamp(radius * 5, 6, 18)
		light.Shadows = false
		light.Parent = part
		table.insert(made, light)
	end
	if spec.ring then
		local color = Color3.fromHex(spec.ring)
		local axis = ringAxis or part.CFrame
		local n = spec.rings or 1
		for k = 1, n do
			local offset = (k - (n + 1) / 2) * radius * 0.55
			local at = axis * CFrame.new(0, offset, 0) * CFrame.Angles(math.rad(8 * k), 0, math.rad(-6 * k))
			local spin = (spec.spin or 1) * (if k % 2 == 0 then -1 else 1)
			table.insert(made, ring(part.Parent or part, part, at, radius * (1 - 0.12 * (k - 1)), color, spin, part.Anchored))
		end
	end
	return made
end

return Aura
