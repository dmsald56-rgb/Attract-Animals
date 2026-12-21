--!strict
-- EggHatch: the 3D voxel egg for the catch reveal (V6 §7 "voxel egg expands and cracks").
-- A ViewportFrame + WorldModel holds a stepped, studded egg (stacked octagonal layers, rarity-
-- coloured spots), a square zig-zag crack that spreads in three stages, spinning light rays in
-- the rarity colour, a white flash and stud confetti. After the hatch the actual species stands
-- in the same viewport (voxel model with its idle clip, or the graybox model) and slowly turns.
-- Two stages: `new` (inside a ViewportFrame, for the card / fallback) and `inWorld` (the egg pops
-- up where the caught animal stood; rays on a BillboardGui, studded confetti parts).
-- Presentation only. No asset ids: Studs surfaces + Frames.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local VoxelRegistry = require(Shared.Voxel.Registry)
local ModelBuild = require(Shared.Voxel.ModelBuild)
local ModelAnimator = require(Shared.Voxel.ModelAnimator)
local WildModels = require(Shared.WildModels)

local EggHatch = {}
EggHatch.__index = EggHatch

local SHELL = Color3.fromHex("#FFF1C7")
local SHELL_SHADE = Color3.fromHex("#F2D99A")
local CRACK = Color3.fromHex("#3A2A1A")
local LAYER = 0.4 -- P2: finer layers read as a rounder egg
local LAYERS = 17
local SPLIT = 9 -- layers 1..SPLIT are the bottom half
local NEST = Color3.fromHex("#C99A4E")

type Handle = {
	frame: Frame,
	viewport: ViewportFrame,
	world: Instance,
	camera: Camera?,
	base: CFrame,
	inWorld: boolean,
	anchor: BasePart?,
	top: Model,
	bottom: Model,
	cracks: { { BasePart } },
	rays: Frame,
	scale: number,
	connections: { RBXScriptConnection },
	animal: Model?,
	stop: () -> boolean,
}

local function block(parent: Instance, size: Vector3, cf: CFrame, color: Color3, studs: boolean): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.TopSurface = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Egg radius at height y (stepped to a half-stud grid): wide low belly, long narrower top.
local function radiusAt(y: number): number
	local centre = 2.8
	local a = if y > centre then 3.8 else 2.9
	local u = (y - centre) / a
	local r = 2.3 * math.sqrt(math.max(0, 1 - u * u))
	return math.max(0.5, math.floor(r / 0.25 + 0.5) * 0.25)
end

local function buildEgg(world: Instance, accent: Color3, shell: Color3?): (Model, Model, { { BasePart } })
	local light = shell or SHELL
	local shade = if shell then shell:Lerp(Color3.new(0, 0, 0), 0.18) else SHELL:Lerp(SHELL_SHADE, 0.35)
	local top = Instance.new("Model")
	top.Name = "EggTop"
	local bottom = Instance.new("Model")
	bottom.Name = "EggBottom"
	for i = 1, LAYERS do
		local y = (i - 0.5) * LAYER
		local r = radiusAt(y)
		local parent = if i <= SPLIT then bottom else top
		-- Soft top-lit shading instead of hard stripes (P2), and a rarity band around the belly.
		local h = i / LAYERS
		local color = shade:Lerp(light, math.clamp(0.35 + h * 0.8, 0, 1))
		if i == SPLIT - 2 or i == SPLIT - 1 then
			color = accent:Lerp(Color3.new(1, 1, 1), if i == SPLIT - 1 then 0.25 else 0)
		end
		-- octagon from two crossed boxes; the second is 0.04 lower so their tops never share a plane
		block(parent, Vector3.new(r * 2, LAYER, r * 1.42), CFrame.new(0, y, 0), color, true)
		block(parent, Vector3.new(r * 1.42, LAYER - 0.04, r * 2), CFrame.new(0, y - 0.02, 0), color, false)
	end
	-- Shine: two pale blocks on the upper left front, like a glossy highlight.
	for _, hl in { { -0.35, 5.5, 0.45, 0.8 }, { -0.7, 5.05, 0.3, 0.35 } } do
		local r = radiusAt(hl[2])
		local p = block(top, Vector3.new(hl[3], hl[4], 0.2), CFrame.new(hl[1], hl[2], -r * 0.71 - 0.14), Color3.new(1, 1, 1), false)
		p.Transparency = 0.15
	end
	-- Gem cap on top in the rarity colour.
	local topY = LAYERS * LAYER
	local cap = block(top, Vector3.new(0.7, 0.5, 0.7), CFrame.new(0, topY + 0.21, 0) * CFrame.Angles(0, math.rad(45), 0), accent, false)
	cap.Material = Enum.Material.Neon
	-- Straw nest ring under the egg (sinks away with the bottom half).
	for k = 0, 11 do
		local ang = k / 12 * math.pi * 2
		block(bottom, Vector3.new(1.3, 0.5, 0.6), CFrame.new(math.cos(ang) * 2.4, 0.2, math.sin(ang) * 2.4) * CFrame.Angles(0, -ang + math.pi / 2, math.rad(if k % 2 == 0 then 8 else -8)), NEST:Lerp(Color3.new(0, 0, 0), (k % 3) * 0.06), true)
	end
	-- A glow and a few sparkles in the rarity colour (built-in engine texture, no upload).
	local core = Instance.new("Part")
	core.Name = "Glow"
	core.Anchored, core.CanCollide, core.CanQuery = true, false, false
	core.Transparency = 1
	core.Size = Vector3.one
	core.CFrame = CFrame.new(0, 3, 0)
	local glowLight = Instance.new("PointLight")
	glowLight.Color = accent
	glowLight.Range = 12
	glowLight.Brightness = 1.6
	glowLight.Parent = core
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(accent, Color3.new(1, 1, 1))
	sparkle.LightEmission = 1
	sparkle.Rate = 6
	sparkle.Lifetime = NumberRange.new(0.6, 1.1)
	sparkle.Speed = NumberRange.new(1, 2.5)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Parent = core
	core.Parent = top
	-- Rarity-coloured spots on the front and sides.
	for _, spot in { { -1.1, 4.4, -1 }, { 0.9, 2.2, -1 }, { 1.4, 5.3, -0.5 }, { -1.6, 1.6, 0.4 }, { 0.2, 6.1, -0.6 } } do
		local y = spot[2]
		local r = radiusAt(y)
		local x = spot[1]
		local z = spot[3] * r * 0.71 - 0.08
		local parent = if y <= SPLIT * LAYER then bottom else top
		block(parent, Vector3.new(0.6, 0.6, 0.3), CFrame.new(x * 0.8, y, z - 0.1), accent, false)
	end
	-- Square zig-zag crack around the split, revealed in three stages (front first).
	local cracks: { { BasePart } } = { {}, {}, {} }
	local y0 = SPLIT * LAYER
	local r = radiusAt(y0)
	local steps = 8
	for k = 0, steps do
		local x = -r + (2 * r) * (k / steps)
		local up = if k % 2 == 0 then 0.18 else -0.18
		local stage = if math.abs(x) < r * 0.3 then 1 elseif math.abs(x) < r * 0.7 then 2 else 3
		local p = block(if up > 0 then top else bottom, Vector3.new((2 * r) / steps + 0.05, 0.22, 0.2), CFrame.new(x, y0 + up, -r * 0.71 - 0.12), CRACK, false)
		p.Transparency = 1
		table.insert(cracks[stage], p)
	end
	top.Parent = world
	bottom.Parent = world
	return top, bottom, cracks
end

-- Spinning light rays behind the egg (Frames rotated around the centre, rarity colour).
local function buildRays(parent: Frame, color: Color3): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Rays"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.Parent = holder
	holder.BackgroundTransparency = 1
	holder.ZIndex = 0
	for i = 0, 11 do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromScale(if i % 2 == 0 then 0.1 else 0.06, 1)
		bar.Rotation = i * 15
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.ZIndex = 0
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = bar
		bar.Parent = holder
	end
	holder.Parent = parent
	return holder
end

-- Runs fn(alpha 0..1) over `duration` each frame; returns early when stop() is true.
local HatchConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Hatch)

local function animate(duration: number, stop: () -> boolean, fn: (number) -> ())
	duration *= HatchConfig.PACE -- P2: slower, more dramatic hatch
	local t0 = os.clock()
	while not stop() do
		local a = (os.clock() - t0) / duration
		if a >= 1 then
			break
		end
		fn(a)
		RunService.RenderStepped:Wait()
	end
	fn(1)
end

local function easeOutBack(a: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end

local function easeOutBounce(a: number): number
	local n, d = 7.5625, 2.75
	if a < 1 / d then
		return n * a * a
	elseif a < 2 / d then
		a -= 1.5 / d
		return n * a * a + 0.75
	elseif a < 2.5 / d then
		a -= 2.25 / d
		return n * a * a + 0.9375
	end
	a -= 2.625 / d
	return n * a * a + 0.984375
end

-- parent: where the egg frame goes; accent: rarity colour; stop: returns true when skipped.
function EggHatch.new(parent: Instance, accent: Color3, stop: () -> boolean): Handle
	local frame = Instance.new("Frame")
	frame.Name = "EggStage"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(260, 200)
	frame.ClipsDescendants = false
	local raysBox = Instance.new("Frame")
	raysBox.BackgroundTransparency = 1
	raysBox.AnchorPoint = Vector2.new(0.5, 0.5)
	raysBox.Position = UDim2.fromScale(0.5, 0.5)
	raysBox.Size = UDim2.fromOffset(260, 260)
	raysBox.ZIndex = 0
	raysBox.Parent = frame
	local rays = buildRays(raysBox, accent)
	rays.Visible = false
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Viewport"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(170, 170, 170)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-0.6, -1, -0.8)
	viewport.ZIndex = 2
	viewport.Parent = frame
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 4.2, -14), Vector3.new(0, 3.1, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local top, bottom, cracks = buildEgg(world, accent)
	frame.Parent = parent
	local self = setmetatable({
		frame = frame,
		viewport = viewport,
		world = world,
		camera = camera,
		base = CFrame.new(),
		inWorld = false,
		anchor = nil,
		baseScale = 1,
		top = top,
		bottom = bottom,
		cracks = cracks,
		rays = rays,
		scale = 1,
		connections = {},
		animal = nil,
		stop = stop,
	}, EggHatch)
	-- rays keep turning while the stage exists
	table.insert(self.connections, RunService.RenderStepped:Connect(function(dt)
		rays.Rotation = (rays.Rotation + dt * 40) % 360
	end))
	return self :: any
end

local function pose(self: any, offsetY: number, tilt: number, scale: number)
	local base = self.base * CFrame.new(0, offsetY, 0) * CFrame.Angles(0, 0, tilt)
	self.top:PivotTo(base)
	self.bottom:PivotTo(base)
	if scale ~= self.scale then
		self.top:ScaleTo(scale)
		self.bottom:ScaleTo(scale)
		self.scale = scale
	end
end

-- Drop in with a bounce, then swell to cue the size (cue 0.8–1.6).
function EggHatch.intro(self: any, cue: number)
	self.top.WorldPivot = self.base
	self.bottom.WorldPivot = self.base
	animate(0.55, self.stop, function(a)
		pose(self, (1 - easeOutBounce(a)) * 9, 0, self.baseScale)
	end)
	self.rays.Visible = true
	animate(0.35, self.stop, function(a)
		pose(self, 0, 0, self.baseScale * (1 + (cue - 1) * easeOutBack(a)))
	end)
end

-- Drop in with a bounce at the base size (no size cue yet).
function EggHatch.drop(self: any)
	self.top.WorldPivot = self.base
	self.bottom.WorldPivot = self.base
	animate(0.55, self.stop, function(a)
		pose(self, (1 - easeOutBounce(a)) * 9, 0, self.baseScale)
	end)
	self.rays.Visible = true
end

-- Grow (or shrink) to `mult` × the base size with a springy pop and a little shake.
function EggHatch.growTo(self: any, mult: number)
	local from = self.scale
	local to = self.baseScale * mult
	animate(0.45, self.stop, function(a)
		local s = from + (to - from) * easeOutBack(a)
		pose(self, 0, math.sin(a * math.pi * 6) * 0.08 * (1 - a), math.max(0.05, s))
	end)
end

-- Reveal crack stage 1–3 (front first, then the sides).
function EggHatch.crackStage(self: any, stage: number)
	for st = 1, math.clamp(stage, 0, 3) do
		for _, p in self.cracks[st] do
			p.Transparency = 0
		end
	end
end

-- One wobble at the current size.
function EggHatch.shake(self: any, strength: number)
	animate(0.32, self.stop, function(a)
		pose(self, math.abs(math.sin(a * math.pi)) * 0.3, math.sin(a * math.pi * 4) * strength * (1 - a * 0.3), self.scale)
	end)
end

-- Three wobbles, each harder, each revealing more of the crack.
function EggHatch.wobble(self: any)
	for stage = 1, 3 do
		local strength = 0.12 + stage * 0.07
		animate(0.34, self.stop, function(a)
			pose(self, math.abs(math.sin(a * math.pi)) * 0.25 * stage, math.sin(a * math.pi * 4) * strength * (1 - a * 0.3), self.scale)
		end)
		for _, p in self.cracks[stage] do
			p.Transparency = 0
		end
		if self.stop() then
			for _, list in self.cracks do
				for _, p in list do
					p.Transparency = 0
				end
			end
			return
		end
		task.wait(0.12)
	end
end

-- The top bursts off, the bottom sinks away; flash + stud confetti over `overlay`.
function EggHatch.burst(self: any, overlay: GuiObject?, accent: Color3)
	if self.inWorld or not overlay then
		-- world: a white flash cube and studded confetti cubes flying out of the shell
		local origin = (self.base * CFrame.new(0, 2.5 * self.scale, 0)).Position
		local flashPart = Instance.new("Part")
		flashPart.Anchored, flashPart.CanCollide, flashPart.CanQuery = true, false, false
		flashPart.Material = Enum.Material.Neon
		flashPart.Color = Color3.new(1, 1, 1)
		flashPart.Size = Vector3.one * 2
		flashPart.CFrame = CFrame.new(origin)
		flashPart.Parent = self.world
		TweenService:Create(flashPart, TweenInfo.new(0.4), { Size = Vector3.one * 9, Transparency = 1 }):Play()
		local colours = { accent, Color3.fromHex("#FFC83D"), Color3.new(1, 1, 1), accent:Lerp(Color3.new(1, 1, 1), 0.4) }
		for i = 1, 24 do
			local bit = Instance.new("Part")
			bit.Anchored, bit.CanCollide, bit.CanQuery = true, false, false
			bit.Size = Vector3.one * (0.4 + (i % 3) * 0.15)
			bit.Color = colours[(i % #colours) + 1]
			bit.Material = Enum.Material.Plastic
			bit.TopSurface = Enum.SurfaceType.Studs
			bit.CFrame = CFrame.new(origin)
			bit.Parent = self.world
			local angle = (i / 24) * math.pi * 2
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (4 + math.random() * 4)
			TweenService:Create(bit, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(origin + out + Vector3.new(0, 1 + math.random() * 3, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
				Transparency = 1,
			}):Play()
		end
	else
		local flash = Instance.new("Frame")
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0.1
	flash.Size = UDim2.fromScale(1, 1)
	flash.ZIndex = 8
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 18)
	fc.Parent = flash
	flash.Parent = overlay
	TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	task.delay(0.5, function()
		flash:Destroy()
	end)
	-- stud confetti: little studded squares in the rarity colour, gold and white
	local colours = { accent, Color3.fromHex("#FFC83D"), Color3.new(1, 1, 1), accent:Lerp(Color3.new(1, 1, 1), 0.4) }
	for i = 1, 22 do
		local bit = Instance.new("Frame")
		bit.AnchorPoint = Vector2.new(0.5, 0.5)
		bit.Position = UDim2.fromScale(0.5, 0.42)
		bit.Size = UDim2.fromOffset(10 + (i % 3) * 3, 10 + (i % 3) * 3)
		bit.BackgroundColor3 = colours[(i % #colours) + 1]
		bit.ZIndex = 9
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = bit
		bit.Parent = overlay
		local angle = (i / 22) * math.pi * 2 + math.random() * 0.3
		local dist = 120 + math.random() * 90
		TweenService:Create(bit, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, math.cos(angle) * dist, 0.42, math.sin(angle) * dist + 40),
			Rotation = math.random(-200, 200),
			BackgroundTransparency = 1,
		}):Play()
		task.delay(0.75, function()
			bit:Destroy()
		end)
	end
	end
	animate(0.45, self.stop, function(a)
		self.top:PivotTo(self.base * CFrame.new(a * 2.5, a * 9, -a * 2) * CFrame.Angles(a * 2.2, a * 3.1, a * 1.4))
		self.bottom:PivotTo(self.base * CFrame.new(0, -a * 4, 0))
		for _, half in { self.top, self.bottom } do
			for _, p in half:GetDescendants() do
				if p:IsA("BasePart") then
					p.Transparency = math.max(p.Transparency, a) -- hidden crack pieces stay hidden
				end
			end
		end
	end)
	self.top:Destroy()
	self.bottom:Destroy()
end

-- P5 egg launch (D-057): the egg rockets straight up for `duration` seconds to `height` studs with
-- a flame-and-sparkle trail (engine particle textures, no uploads), spinning faster as it climbs.
-- `altitude(a)` maps progress 0–1 to studs climbed; `onStep(a, eggPosition)` drives the camera and
-- the counter. Stops early when the hatch is skipped. Afterwards the egg's base is up in the sky
-- (so `burst` happens there); call `land()` to bring the stage back to the ground.
function EggHatch.launch(self: any, duration: number, height: number, altitude: (number) -> number, onStep: (number, Vector3) -> ())
	self.groundBase = self.groundBase or self.base
	self.rays.Visible = false
	local ground = self.groundBase
	local thruster = Instance.new("Part")
	thruster.Name = "Thruster"
	thruster.Anchored, thruster.CanCollide, thruster.CanQuery, thruster.CanTouch = true, false, false, false
	thruster.Transparency = 1
	thruster.Size = Vector3.one
	thruster.CFrame = ground
	thruster.Parent = self.world
	local flame = Instance.new("ParticleEmitter")
	flame.Texture = "rbxasset://textures/particles/fire_main.dds"
	flame.Color = ColorSequence.new(Color3.fromHex("#FFE14D"), Color3.fromHex("#FF6A1F"))
	flame.LightEmission = 0.9
	flame.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0.2) })
	flame.Transparency = NumberSequence.new(0.1, 1)
	flame.Lifetime = NumberRange.new(0.35, 0.6)
	flame.Speed = NumberRange.new(10, 16)
	flame.EmissionDirection = Enum.NormalId.Bottom
	flame.SpreadAngle = Vector2.new(12, 12)
	flame.Rate = 90
	flame.Parent = thruster
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#FFC83D"))
	sparks.LightEmission = 0.8
	sparks.Size = NumberSequence.new(0.6, 0)
	sparks.Lifetime = NumberRange.new(0.6, 1.1)
	sparks.Speed = NumberRange.new(3, 6)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Rate = 40
	sparks.Parent = thruster
	local t0 = os.clock()
	local spin = 0
	local last = t0
	while not self.stop() do
		local now = os.clock()
		local a = math.min((now - t0) / duration, 1)
		spin += (now - last) * (2 + a * 14)
		last = now
		local lift = altitude(a)
		self.base = ground * CFrame.new(0, lift, 0)
		local turn = self.base * CFrame.Angles(0, spin, math.sin(spin * 1.3) * 0.12)
		self.top:PivotTo(turn)
		self.bottom:PivotTo(turn)
		thruster.CFrame = self.base * CFrame.new(0, -0.4, 0)
		onStep(a, self.base.Position)
		if a >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	self.base = ground * CFrame.new(0, altitude(1), 0)
	pose(self, 0, 0, self.scale)
	flame.Enabled = false
	sparks.Enabled = false
	task.delay(1.2, function()
		thruster:Destroy()
	end)
end

-- After a sky burst: the stage (animal, rays) returns to the ground spot.
function EggHatch.land(self: any)
	if self.groundBase then
		self.base = self.groundBase
	end
	self.rays.Visible = true
end

-- The caught species stands in the viewport and slowly turns (stays on the card).
function EggHatch.showAnimal(self: any, species: string, sizeScale: number, targetHeight: number?)
	local h = targetHeight or 4.6
	local voxel = VoxelRegistry[species]
	local model: Model
	local animator = nil
	local shown = math.clamp(sizeScale ^ 0.8, 0.85, HatchConfig.ANIMAL_MAX) -- P2: sizes read much bigger
	if voxel then
		model = ModelBuild(voxel.data, CFrame.new(), species)
		local extents = model:GetExtentsSize()
		model:ScaleTo((h / math.max(extents.Y, 0.1)) * shown)
		local ok, result = pcall(ModelAnimator.new, model, voxel.data, voxel.clips)
		if ok then
			animator = result
			animator:Play(voxel.idle, true, 0)
		end
	else
		local m, height = WildModels.build(species)
		model = m
		model:ScaleTo((h / math.max(height, 0.1)) * shown)
	end
	model.Parent = self.world
	self.animal = model
	local root = model.PrimaryPart
	local angle = 0 -- models face -Z and the camera sits on the -Z side: front faces the camera
	local popScale = 0
	table.insert(self.connections, RunService.RenderStepped:Connect(function(dt)
		popScale = math.min(1, popScale + dt * 5)
		angle += dt * 0.6
		local cf = self.base * CFrame.new(0, (1 - easeOutBack(popScale)) * -2, 0) * CFrame.Angles(0, angle, 0)
		if root then
			root.CFrame = cf
		else
			model:PivotTo(cf)
		end
		if animator then
			animator:Step(dt)
		end
	end))
end

function EggHatch.destroy(self: any)
	for _, c in self.connections do
		c:Disconnect()
	end
	table.clear(self.connections)
	if self.inWorld then
		self.world:Destroy()
	else
		self.frame:Destroy()
	end
end

-- Detach the animal stage from the world egg (the world hatch ends; the card shows its own).
function EggHatch.worldFolder(self: any): Instance
	return self.world
end

-- World stage: the egg stands at `position` (feet level), rays on a billboard behind it.
-- `faceToward` turns the egg's front (the crack) toward that point (the camera side).
function EggHatch.inWorld(position: Vector3, faceToward: Vector3, accent: Color3, stop: () -> boolean, shell: Color3?): any
	local folder = Instance.new("Folder")
	folder.Name = "EggHatch"
	folder.Parent = Workspace
	local flat = Vector3.new(faceToward.X, position.Y, faceToward.Z)
	-- models' front is -Z, so look away from the viewer (the crack is built on -Z)
	local base = CFrame.lookAt(position, position + (position - flat).Unit * -1)
	if (position - flat).Magnitude < 0.01 then
		base = CFrame.new(position)
	end
	local anchor = Instance.new("Part")
	anchor.Name = "RaysAnchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = CFrame.new(position + Vector3.new(0, 2.6, 0))
	anchor.Parent = folder
	local board = Instance.new("BillboardGui")
	board.Name = "Rays"
	board.Size = UDim2.fromScale(13, 13)
	board.LightInfluence = 0
	board.Adornee = anchor
	board.Parent = anchor
	local raysFrame = Instance.new("Frame")
	raysFrame.BackgroundTransparency = 1
	raysFrame.Size = UDim2.fromScale(1, 1)
	raysFrame.Parent = board
	local rays = buildRays(raysFrame, accent)
	rays.Visible = false
	local top, bottom, cracks = buildEgg(folder, accent, shell)
	local self = setmetatable({
		frame = raysFrame,
		viewport = nil,
		world = folder,
		camera = nil,
		base = base,
		inWorld = true,
		anchor = anchor,
		baseScale = 0.7,
		top = top,
		bottom = bottom,
		cracks = cracks,
		rays = rays,
		scale = 1,
		connections = {},
		animal = nil,
		stop = stop,
	}, EggHatch)
	top.WorldPivot = CFrame.new()
	bottom.WorldPivot = CFrame.new()
	top:ScaleTo(0.7)
	bottom:ScaleTo(0.7)
	self.scale = 0.7
	top:PivotTo(base)
	bottom:PivotTo(base)
	table.insert(self.connections, RunService.RenderStepped:Connect(function(dt)
		rays.Rotation = (rays.Rotation + dt * 40) % 360
	end))
	return self
end

return EggHatch
