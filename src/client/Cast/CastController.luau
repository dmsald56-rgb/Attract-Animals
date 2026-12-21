--!strict
-- CastController: picking a wild animal and guiding the lure above it (V6 §6). Client only
-- shows and reports intent; the server (CastService) decides interest, bite and the catch.
--   Mouse:      click an animal to cast; the lure follows the pointer at feeding height.
--   Touch:      tap an animal; the lure glides above it (drag to steer it yourself).
--   Controller: R1 picks the next animal, R2 casts; the lure glides above it, the right stick
--               nudges it; B cancels.  Keyboard Q also cancels.
-- On-screen: instruction line, Next and Cancel buttons (≥ 56 px). Cues: the lure glows when it
-- is high enough above the target, "It noticed!", "Crunch!", then the world hatch and a trip home
-- carrying the new animal (CarryBar).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local Cfg = require(Shared.Config.Wildlife)
local CastFlow = require(Shared.Core.CastFlow)
local NumberFormat = require(Shared.Core.NumberFormat)

local Client = script.Parent.Parent
local Theme = require(Client.UI.Theme)
local Toast = require(Client.UI.Toast)
local WildView = require(Client.Wildlife.WildView)
local RodMotion = require(Client.Effects.RodMotion)
local ThrowMeterUI = require(Client.Cast.ThrowMeterUI)
local Cutscene = require(Client.Cast.Cutscene)
local IntroShots = require(Client.Cast.IntroShots)
local CastCamera = require(script.Parent.CastCamera)
local WorldConfig = require(Shared.Config.World)
local MapLayoutModule = require(Shared.Core.MapLayout)
local mapLayout = MapLayoutModule.build(WorldConfig, 15)
local laneBounds = mapLayout.lane
local BigNum = require(Shared.Core.BigNum)
local RangeCurve = require(Shared.Core.RangeCurve)
local Catch = require(Shared.Core.Catch)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Species = require(Shared.Config.Catalog.Species)
local Gear = require(Shared.Config.Catalog.Gear)
local Economy = require(Shared.Config.Economy)

-- Same eligibility rules as the server (only the pure parts eligibility needs).
local rangeCurve = RangeCurve.new({ BigNum = BigNum, Biomes = Biomes, Gear = Gear, Economy = Economy })
local catchRules = Catch.new({
	BigNum = BigNum,
	NumberFormat = NumberFormat,
	Quality = nil,
	Traits = nil,
	RangeCurve = rangeCurve,
	Dice = nil,
	Biomes = Biomes,
	Species = Species,
	Gear = Gear,
	Economy = Economy,
	Wildlife = Cfg,
} :: any)

-- Hover / tap glow: gold outline = catchable, red glow = locked (owner request).
local hoverGlow = Instance.new("Highlight")
hoverGlow.Name = "CatchGlow"
hoverGlow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
local LOCKED_FILL = Color3.fromHex("#FF2E3A")
local hoverUntil = 0 -- touch taps keep the glow for a moment
local QualityConfig = require(Shared.Config.Quality)

-- Rarity tag (owner request, 2026-12-02): hovering an animal, or dangling the lure over it, shows
-- its name and rarity above its head. Species rarity = its bait tier, named and coloured like the
-- grades (Common, Uncommon, Rare, …) so the Index, tag and reveal use one scale.
local rarityTag = Instance.new("BillboardGui")
rarityTag.Name = "RarityTag"
rarityTag.AlwaysOnTop = true
rarityTag.LightInfluence = 0
rarityTag.Size = UDim2.fromOffset(220, 64)
rarityTag.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
rarityTag.MaxDistance = 400
local tagName = Instance.new("TextLabel")
tagName.BackgroundTransparency = 1
tagName.Size = UDim2.fromScale(1, 0.55)
tagName.Font = Theme.Font
tagName.TextScaled = true
tagName.TextColor3 = Color3.new(1, 1, 1)
tagName.Parent = rarityTag
local tagRarity = tagName:Clone()
tagRarity.Position = UDim2.fromScale(0, 0.55)
tagRarity.Size = UDim2.fromScale(1, 0.45)
tagRarity.Parent = rarityTag
for _, l in { tagName, tagRarity } do
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = l
end
local WorldHatch = require(script.Parent.WorldHatch)
local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)

local CastController = {}

local player = Players.LocalPlayer
local LURE_HEIGHT = 4.5 -- studs above the animal's ground: the middle of the feeding region
local SEND_INTERVAL = 0.1

local remotes: { [string]: RemoteEvent } = {}
local platform: BasePart? = nil

local casting = false
local targetId: number? = nil
local selectedId: number? = nil -- controller selection before casting
local lure: Part? = nil
local lurePos: Vector3? = nil
local dragging = false
local stickOffset = Vector3.zero
local lastSend = 0
local stage = "" -- "", "throwing" (THROW! meter), "aiming", "noticed", "bite"
local throwStart = 0 -- the lure flies out on an arc for THROW_TIME after the cast starts
local THROW_TIME = 0.55
local lastTargetGround: Vector3? = nil -- where the target stands (for the hatch after it is removed)

local selection = Instance.new("Highlight")
selection.Name = "CastSelection"
selection.FillTransparency = 1
selection.OutlineColor = Color3.fromHex("#FFC83D")
selection.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

-- UI ----------------------------------------------------------------------------------------
local gui: ScreenGui
local instruction: TextLabel
local nextButton: TextButton
local cancelButton: TextButton

local function button(text: string, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(Theme.MinTouchTarget + 40, Theme.MinTouchTarget)
	b.BackgroundColor3 = color
	b.Font = Theme.Font
	b.TextSize = Theme.TextSize.Body
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = b
	local textStroke = Instance.new("UIStroke")
	textStroke.Thickness = 2
	textStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	textStroke.Parent = b
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = b
	return b
end

local function buildUi()
	gui = Instance.new("ScreenGui")
	gui.Name = "CastPanel"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -112) -- above the bottom tray (carrot card, bait)
	holder.Size = UDim2.fromOffset(0, 0)
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.BackgroundTransparency = 1
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.Parent = holder
	instruction = Instance.new("TextLabel")
	instruction.Size = UDim2.fromOffset(0, 0)
	instruction.AutomaticSize = Enum.AutomaticSize.XY
	instruction.BackgroundTransparency = 1
	instruction.Font = Theme.Font
	instruction.TextSize = Theme.TextSize.Large
	instruction.TextColor3 = Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.Parent = instruction
	instruction.LayoutOrder = 1
	instruction.Parent = holder
	local row = Instance.new("Frame")
	row.Size = UDim2.fromOffset(0, 0)
	row.AutomaticSize = Enum.AutomaticSize.XY
	row.BackgroundTransparency = 1
	row.LayoutOrder = 2
	local rowList = Instance.new("UIListLayout")
	rowList.FillDirection = Enum.FillDirection.Horizontal
	rowList.Padding = UDim.new(0, 10)
	rowList.Parent = row
	nextButton = button("Next", Color3.fromHex("#2F9BFF"))
	nextButton.Parent = row
	cancelButton = button("Cancel", Color3.fromHex("#FF4D4D"))
	cancelButton.Parent = row
	row.Parent = holder
	holder.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
end

-- Helpers -------------------------------------------------------------------------------------
local function root(): BasePart?
	local c = player.Character
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function onPlatform(): boolean
	local r = root()
	if not r or not platform then
		return false
	end
	local p = platform.CFrame:PointToObjectSpace(r.Position)
	local half = platform.Size / 2
	local m = Cfg.PLATFORM_MARGIN
	return math.abs(p.X) <= half.X + m and math.abs(p.Z) <= half.Z + m
end

local function usingGamepad(): boolean
	local t = UserInputService:GetLastInputType()
	return t.Name:sub(1, 7) == "Gamepad"
end

local function usingTouch(): boolean
	return UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

-- `viewport` = true for UserInputService:GetMouseLocation() (includes the top-bar inset);
-- false for InputObject.Position (screen space without the inset).
local function rayFor(camera: Camera, point: Vector2, viewport: boolean): Ray
	return if viewport then camera:ViewportPointToRay(point.X, point.Y) else camera:ScreenPointToRay(point.X, point.Y)
end

local function wildIdAt(screen: Vector2, viewport: boolean): number?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = rayFor(camera, screen, viewport)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { WildView.container() }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	if not hit then
		return nil
	end
	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	local id = model and model:GetAttribute("WildId")
	return if typeof(id) == "number" then id else nil
end

-- Point on the horizontal plane at feeding height under a screen position.
local function planePoint(screen: Vector2, height: number, viewport: boolean): Vector3?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = rayFor(camera, screen, viewport)
	if math.abs(ray.Direction.Y) < 1e-3 then
		return nil
	end
	local d = (height - ray.Origin.Y) / ray.Direction.Y
	if d <= 0 or d > 800 then
		return nil
	end
	return ray.Origin + ray.Direction * d
end

-- Lure hangs just above the target's head (voxel and graybox models publish their Height).
local function lureHeightFor(model: Model): number
	local h = model:GetAttribute("Height")
	return math.clamp((if typeof(h) == "number" then h else 3.3) + 1.3, 3, 10.5)
end

local function targetGround(): (Vector3?, number)
	if not targetId then
		return nil, 0
	end
	local model, node = WildView.find(targetId)
	if not model or not node then
		return nil, 0
	end
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local body = model:FindFirstChild("Body") :: BasePart?
	local ground = node:GetAttribute("GroundY") or 0
	local pos = if body then body.Position else model:GetPivot().Position
	return Vector3.new(pos.X, ground, pos.Z), ground
end

local function makeLure(): Part
	local p = Instance.new("Part")
	p.Name = "Lure"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = Vector3.new(1.3, 1.3, 1.3)
	p.Color = Color3.fromHex("#FF8A1F")
	p.Material = Enum.Material.SmoothPlastic
	local leaf = Instance.new("Part")
	leaf.Name = "Leaf"
	leaf.Anchored = true
	leaf.CanCollide = false
	leaf.CanQuery = false
	leaf.Size = Vector3.new(0.4, 0.9, 0.4)
	leaf.Color = Color3.fromHex("#42AD28")
	leaf.Parent = p
	local a0 = Instance.new("Attachment")
	a0.Name = "LineEnd"
	a0.Position = Vector3.new(0, 1.1, 0)
	a0.Parent = p
	local glow = Instance.new("Highlight")
	glow.Name = "Ready"
	glow.FillTransparency = 1
	glow.OutlineColor = Color3.new(1, 1, 1)
	glow.Enabled = false
	glow.Parent = p
	p.Parent = Workspace
	-- Line from the player's hand to the lure.
	local character = player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or character:FindFirstChild("HumanoidRootPart"))
	if hand and hand:IsA("BasePart") then
		local a1 = Instance.new("Attachment")
		a1.Name = "CastLineStart"
		a1.Parent = hand
		local beam = Instance.new("Beam")
		beam.Name = "CastLine"
		beam.Attachment0 = a1
		beam.Attachment1 = a0
		beam.Width0, beam.Width1 = 0.12, 0.12
		beam.Color = ColorSequence.new(Color3.new(1, 1, 1))
		beam.FaceCamera = true
		beam.CurveSize0 = -6 -- a little sag
		beam.Parent = p
	end
	return p
end

local function stopCast()
	casting = false
	targetId = nil
	stage = ""
	dragging = false
	stickOffset = Vector3.zero
	if lure then
		lure:Destroy()
		lure = nil
	end
	local c = player.Character
	local a = c and c:FindFirstChild("CastLineStart", true)
	if a then
		a:Destroy()
	end
	lurePos = nil
	ThrowMeterUI.hide()
	selection.Adornee = nil
	selection.Parent = nil
end

-- Can I catch this wild animal with my Range and equipped bait? Returns ok, reason?.
local function canCatch(id: number): (boolean, string?)
	local _, node = WildView.find(id)
	local species = node and node:GetAttribute("Species")
	if typeof(species) ~= "string" then
		return true, nil
	end
	local rangeAttr = player:GetAttribute("Range")
	local band = rangeCurve.bandFor(if typeof(rangeAttr) == "string" then rangeAttr else "0")
	local bait = player:GetAttribute("BaitTier")
	return catchRules.eligibility(species, band, if typeof(bait) == "number" then bait else 0)
end

local function showTag(id: number?)
	local model: Model?, node: Instance? = nil, nil
	if ClientSettings.get("labels") == "off" then -- C5: Animal labels off
		id = nil
	end
	if id then
		model, node = WildView.find(id)
	end
	local speciesId = node and node:GetAttribute("Species")
	local s = if typeof(speciesId) == "string" then Species.byId[speciesId] else nil
	if not model or not s then
		rarityTag.Adornee = nil
		rarityTag.Parent = nil
		return
	end
	if rarityTag.Adornee ~= model then
		local tier = math.clamp(s.baitTier or 1, 1, #QualityConfig.GRADES)
		tagName.Text = s.name
		tagRarity.Text = QualityConfig.GRADES[tier]
		tagRarity.TextColor3 = Theme.Rarity[tier] or Theme.Rarity[1]
		local _, size = model:GetBoundingBox()
		rarityTag.StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 1.8, 0)
		rarityTag.Adornee = model
		rarityTag.Parent = player:FindFirstChildOfClass("PlayerGui")
	end
end

local function glow(id: number?, ok: boolean)
	showTag(id)
	if not id then
		hoverGlow.Adornee = nil
		hoverGlow.Parent = nil
		return
	end
	local model = WildView.find(id)
	if not model then
		return
	end
	hoverGlow.FillColor = LOCKED_FILL
	hoverGlow.FillTransparency = if ok then 1 else 0.45
	hoverGlow.OutlineColor = if ok then Color3.fromHex("#FFC83D") else LOCKED_FILL
	hoverGlow.Adornee = model
	hoverGlow.Parent = model
end

local function startCast(id: number)
	if not onPlatform() then
		Toast.show("Cast from the Casting Platform")
		return
	end
	local ok, why = canCatch(id)
	if not ok then
		glow(id, false)
		hoverUntil = os.clock() + 1.5
		Toast.show("🔒 " .. tostring(why))
		return
	end
	local start = remotes.StartCast
	if start then
		start:FireServer(id)
	end
end

local function cycleSelection()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local look = camera.CFrame.LookVector
	local candidates = {}
	for node, rec in WildView.all() do
		local pivot = rec.model:GetPivot().Position
		local dir = pivot - camera.CFrame.Position
		if dir.Magnitude < 400 then
			table.insert(candidates, { id = node:GetAttribute("WildId"), score = dir.Unit:Dot(look), model = rec.model })
		end
	end
	table.sort(candidates, function(a, b)
		return a.score > b.score
	end)
	if #candidates == 0 then
		return
	end
	local index = 1
	for i, c in candidates do
		if c.id == selectedId then
			index = (i % #candidates) + 1
			break
		end
	end
	local pick = candidates[index]
	selectedId = pick.id
	selection.Adornee = pick.model
	selection.Parent = pick.model
end

local function refreshUi()
	local show = casting or onPlatform()
	gui.Enabled = show
	if not show then
		return
	end
	cancelButton.Visible = casting
	nextButton.Visible = not casting and (usingGamepad() or usingTouch())
	if not casting then
		instruction.Text = if usingGamepad() then "R1 pick an animal · R2 cast" elseif usingTouch() then "Tap an animal to cast" else "Click an animal to cast"
	elseif stage == "throwing" then
		instruction.Text = "Time your throw!"
	elseif stage == "aiming" then
		instruction.Text = if usingGamepad() or usingTouch() then "Hold the carrot above it" else "Move the carrot above it"
	end
end

-- Per-frame lure ------------------------------------------------------------------------------
local function frame(dt: number)
	if IntroShots.isPlaying() then
		gui.Enabled = false
		return
	end
	-- P5: the first time a player with no catches reaches the strip, fly down the lane once.
	if not casting and IntroShots.wantsFlyover() and onPlatform() then
		task.spawn(IntroShots.laneFlyover)
		return
	end
	refreshUi()
	-- Mouse hover: glow the animal under the pointer (gold = catchable, red = locked) and say why.
	if not casting and os.clock() > hoverUntil then
		local hovered: number? = nil
		if onPlatform() and not usingGamepad() and not usingTouch() then
			hovered = wildIdAt(UserInputService:GetMouseLocation(), true)
		elseif usingGamepad() and selectedId then
			hovered = selectedId
		end
		if hovered then
			local ok, why = canCatch(hovered)
			glow(hovered, ok)
			if not ok and gui.Enabled then
				instruction.Text = "🔒 " .. tostring(why)
			end
		else
			glow(nil, true)
		end
	elseif casting then
		glow(nil, true)
		showTag(targetId) -- the lure dangles over its target: keep its name and rarity up
	end
	if not casting or not lure then
		return
	end
	local above, ground = targetGround()
	if not above then
		return
	end
	lastTargetGround = Vector3.new(above.X, ground, above.Z)
	local model = WildView.find(targetId :: number)
	local lureHeight = if model then lureHeightFor(model) else LURE_HEIGHT
	local desired: Vector3
	local mouseMode = not usingGamepad() and not usingTouch()
	if mouseMode then
		local m = UserInputService:GetMouseLocation()
		if wildIdAt(m, true) == targetId then
			-- Pointing at the target itself hangs the lure right above its nose.
			desired = above + Vector3.new(0, lureHeight, 0)
		else
			desired = planePoint(m, ground + lureHeight, true) or (above + Vector3.new(0, lureHeight, 0))
		end
	elseif dragging and lurePos then
		desired = lurePos
	else
		local stick = Vector3.zero
		for _, state in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if state.KeyCode == Enum.KeyCode.Thumbstick2 and state.Position.Magnitude > 0.2 then
				stick = Vector3.new(state.Position.X, state.Position.Y, 0)
			end
		end
		stickOffset = (stickOffset + Vector3.new(stick.X, 0, -stick.Y) * dt * 8)
		if stickOffset.Magnitude > 6 then
			stickOffset = stickOffset.Unit * 6
		end
		desired = above + Vector3.new(0, lureHeight, 0) + stickOffset
	end
	-- Aim assist (owner bug: the carrot "sometimes isn't noticed"): close to the target, the lure
	-- is pulled over its head so small misses and lag still count.
	local flat = Vector3.new(desired.X - above.X, 0, desired.Z - above.Z)
	if flat.Magnitude < Cfg.FEED_RADIUS * 1.6 then
		local pull = 1 - math.clamp((flat.Magnitude - Cfg.FEED_RADIUS * 0.5) / Cfg.FEED_RADIUS, 0, 1)
		desired = desired:Lerp(above + Vector3.new(0, lureHeight, 0), pull * 0.85)
	end
	-- The lure never passes the lane walls (owner request) and stays inside the target's own band,
	-- so it can't hang over locked areas (owner bug, 2026-12-02). The server checks the same.
	local _, node = WildView.find(targetId :: number)
	local band = node and mapLayout.bands[node:GetAttribute("Band") :: number]
	local bounds = band or laneBounds
	if bounds then
		local m = WorldConfig.LURE_MARGIN
		desired = Vector3.new(
			math.clamp(desired.X, bounds.minX + m, bounds.maxX - m),
			desired.Y,
			math.clamp(desired.Z, bounds.minZ + m, bounds.maxZ - m)
		)
	end
	local current = lure.Position
	local alpha = math.clamp(dt * 10, 0, 1)
	local pos = current:Lerp(desired, alpha)
	-- Throw arc: for the first moments the lure flies up and over on its line.
	local throwA = (os.clock() - throwStart) / THROW_TIME
	local shown = pos
	if throwA < 1 then
		shown = pos + Vector3.new(0, math.sin(throwA * math.pi) * 9, 0)
	end
	lure.CFrame = CFrame.new(shown) * CFrame.Angles(0, os.clock() * 2, 0)
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local leaf = lure:FindFirstChild("Leaf") :: BasePart?
	if leaf then
		leaf.CFrame = CFrame.new(shown + Vector3.new(0, 1.05, 0))
	end
	if not dragging then
		lurePos = pos
	end
	-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
	local ready = lure:FindFirstChild("Ready") :: Highlight?
	if ready then
		ready.Enabled = CastFlow.inRegion(pos.X, pos.Y, pos.Z, above.X, ground, above.Z, Cfg)
	end
	local now = os.clock()
	if now - lastSend >= SEND_INTERVAL and remotes.MoveLure then
		lastSend = now
		remotes.MoveLure:FireServer(pos.X, pos.Y, pos.Z)
	end
end

local function describe(data: any): string
	local parts = { ("Caught a %s!"):format(tostring(data.speciesName)), tostring(data.gradeName) }
	if data.size ~= "normal" then
		table.insert(parts, tostring(data.size):upper() .. "!")
	end
	for _, f in { "silver", "gold", "ruby", "rainbow" } do
		if data.flags and data.flags[f] then
			table.insert(parts, f:sub(1, 1):upper() .. f:sub(2))
		end
	end
	if data.lucky then
		table.insert(parts, "Lucky Snipe")
	end
	table.insert(parts, "+" .. NumberFormat.cash(data.cash))
	if data.range and data.range ~= "0" then
		table.insert(parts, "+" .. NumberFormat.short(data.range) .. " Range")
	end
	if data.firstDiscovery then
		table.insert(parts, "New!")
	end
	return table.concat(parts, " · ")
end

-- The lure flies out (after the THROW! press, or the server's timeout throw).
local function launchLure()
	stage = "aiming"
	if not lure then
		lure = makeLure()
		local r = root()
		lure.CFrame = CFrame.new((if r then r.Position else Vector3.zero) + Vector3.new(0, 4, 4))
		throwStart = os.clock()
		RodMotion.throw() -- P4: the held rod winds up and throws
	end
end

-- THROW! press (button, click / tap anywhere, R2): report the server time of the press; show the
-- predicted zone at once (the server's judgement follows in "thrown").
local function pressThrow()
	if stage ~= "throwing" then
		return
	end
	local t = Workspace:GetServerTimeNow()
	if remotes.Throw then
		remotes.Throw:FireServer(t)
	end
	ThrowMeterUI.result(ThrowMeterUI.predict(t))
	launchLure()
end

-- Gold sparkles around the lure on a PERFECT throw (built-in engine texture, no upload).
local function goldBurst()
	if not lure or ClientSettings.reducedMotion() then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromHex("#FFC83D"), Color3.fromHex("#FFF3B0"))
	e.LightEmission = 0.8
	e.Size = NumberSequence.new(0.8, 0)
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(6, 12)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = lure
	e:Emit(40)
	task.delay(1.2, function()
		e:Destroy()
	end)
end

local function onUpdate(event: string, data: any)
	if event == "aiming" then
		casting = true
		targetId = data
		stage = "throwing"
		-- Top-down camera follows the lure (the target while the meter runs).
		CastCamera.follow(function()
			if lure then
				return lure.Position
			end
			local m = targetId and WildView.find(targetId)
			return if m then m:GetPivot().Position else lastTargetGround
		end)
		local model = WildView.find(data)
		if model then
			selection.Adornee = model
			selection.Parent = model
		end
	elseif event == "meter" then
		if stage == "throwing" and typeof(data) == "number" then
			ThrowMeterUI.show(data, pressThrow)
		end
	elseif event == "thrown" then
		if stage == "throwing" then
			launchLure() -- timed out: the server threw it (POOR)
		end
		if typeof(data) == "table" and typeof(data.zone) == "number" then
			ThrowMeterUI.result(data.zone)
			if data.id == "perfect" then
				goldBurst()
			end
		end
	elseif event == "noticed" then
		stage = "noticed"
		instruction.Text = "It noticed! Keep it there"
	elseif event == "bite" then
		stage = "bite"
		RodMotion.reel() -- P4
		instruction.Text = "Crunch!"
		if lure then
			lure.Transparency = 1
			-- lihfolk-ignore: findfirstchild-chain (result is nil-checked before use)
			local leaf = lure:FindFirstChild("Leaf") :: BasePart?
			if leaf then
				leaf.Transparency = 1
			end
		end
	elseif event == "lost" then
		stage = "aiming"
		Toast.show("It lost interest - hold the carrot above it")
	elseif event == "caught" then
		local spot = lastTargetGround
		stopCast()
		task.spawn(function()
			-- The egg hatches where the animal stood (dice, size steps, name and rarity), then the
			-- player is sent home carrying the animal (owner, 2026-12-02: no "Caught!" card).
			-- Client-only flag: the carry bar and clue card wait until the hatch is over and we're home.
			player:SetAttribute("Hatching", true)
			local cleanup: (() -> ())? = nil
			if spot and not ClientSettings.reducedMotion() then
				local ok, result = pcall(WorldHatch.play, data, spot)
				if ok then
					cleanup = result
				else
					warn("[CastController] world hatch failed: " .. tostring(result))
				end
			end
			if not cleanup then
				Toast.show(describe(data), 4) -- reduced motion / hatch failed: the plain text result
				Cutscene.close() -- a failed hatch must never leave the letterbox up
			end
			local home = remotes.ReturnToPlot
			if home then
				home:FireServer()
			end
			task.wait(0.35) -- let the teleport land before the camera snaps back
			if cleanup then
				cleanup()
			else
				CastCamera.release()
			end
			player:SetAttribute("Hatching", nil)
			-- C2: the player has seen this catch (otherwise it shows on the next join).
			if remotes.AckCatch and typeof(data.animalId) == "string" then
				remotes.AckCatch:FireServer(data.animalId)
			end
		end)
	elseif event == "refused" then
		Toast.show(tostring(data))
	elseif event == "suggest" then
		local model = WildView.find(data)
		if model then
			selectedId = data
			selection.Adornee = model
			selection.Parent = model
			Toast.show("Try this one instead")
		end
	elseif event == "ended" then
		stopCast()
		CastCamera.release()
		if typeof(data) == "string" then
			Toast.show(data)
		end
	end
end

function CastController.start()
	buildUi()
	task.spawn(function()
		for _, name in { "StartCast", "MoveLure", "CancelCast", "CastUpdate", "ReturnToPlot", "Throw", "AckCatch" } do
			remotes[name] = Remotes.get(name) :: RemoteEvent
		end
		if remotes.CastUpdate then
			remotes.CastUpdate.OnClientEvent:Connect(onUpdate)
		end
	end)
	task.spawn(function()
		local world = Workspace:WaitForChild("World", 60)
		local plaza = world and world:WaitForChild("Plaza", 30)
		platform = plaza and plaza:WaitForChild("CastingPlatform", 30) :: BasePart?
	end)

	cancelButton.Activated:Connect(function()
		if remotes.CancelCast then
			remotes.CancelCast:FireServer()
		end
	end)
	nextButton.Activated:Connect(cycleSelection)

	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Q then
			if casting and remotes.CancelCast then
				remotes.CancelCast:FireServer()
			end
			return
		end
		if processed or IntroShots.isPlaying() then
			return
		end
		if stage == "throwing" then
			-- THROW! meter running: click / tap anywhere or R2 throws (the on-screen button too).
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonR2 then
				ThrowMeterUI.press()
			end
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonR1 then
			cycleSelection()
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			if selectedId and not casting then
				startCast(selectedId)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local id = wildIdAt(Vector2.new(input.Position.X, input.Position.Y), false)
			if id and casting and id ~= targetId then
				-- One animal per cast (owner bug): cancel first to switch.
				Toast.show("Cancel this cast first (Q / Cancel) to pick another animal")
			elseif id and id ~= targetId then
				startCast(id)
			elseif casting and input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.Touch then
			local _, ground = targetGround()
			local p = planePoint(Vector2.new(input.Position.X, input.Position.Y), ground + LURE_HEIGHT, false)
			if p then
				lurePos = p
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	player.CharacterAdded:Connect(function()
		if casting and remotes.CancelCast then
			remotes.CancelCast:FireServer()
		end
		stopCast()
		CastCamera.release()
	end)
	RunService.RenderStepped:Connect(frame)
end

return CastController
