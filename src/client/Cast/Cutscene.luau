--!strict
-- Cutscene: the P5 cinematic layer (D-057). Display only.
--   open() / close()           letterbox bars slide in / out (one ScreenGui, reused)
--   caption(text?, color?)      big centred caption under the top bar ("Into space!")
--   counter(text?)              large counter at the top ("1 in 2,340")
--   tint(color, alpha) / stars  full-screen sky tint for the egg launch; white dots in space
--   flash()                     white flash (a cut)
--   path(shots, skipped)        moves the camera through shots { from, at, time } (eased); yields;
--                               stops when skipped() returns true. Reduced motion: each shot is a cut
--                               held for half its time.
--   skipControl()               Skip button + B / Esc; returns skipped(), and a cleanup function
-- The hatch keeps its own Skip button; the fly-over and pen shots use skipControl().

local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Theme = require(Client.UI.Theme)
local Style = require(Client.UI.Style)
local CastCamera = require(script.Parent.CastCamera)

local Cutscene = {}

export type Shot = { from: Vector3, at: Vector3, time: number }

local gui: ScreenGui? = nil
local topBar: Frame
local bottomBar: Frame
local captionLabel: TextLabel
local counterLabel: TextLabel
local tintFrame: Frame
local starsFrame: Frame
local flashFrame: Frame

local BAR = 0.11 -- bar height (fraction of the screen)
local openToken = 0

local function ensure(): ScreenGui
	if gui then
		return gui
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Cutscene"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 7 -- under the hatch words (10) and skip (9), over the HUD
	g.Enabled = false

	tintFrame = Instance.new("Frame")
	tintFrame.Name = "Tint"
	tintFrame.Size = UDim2.fromScale(1, 1)
	tintFrame.BackgroundColor3 = Color3.new(1, 1, 1)
	tintFrame.BackgroundTransparency = 1
	tintFrame.BorderSizePixel = 0
	tintFrame.Parent = g

	starsFrame = Instance.new("Frame")
	starsFrame.Name = "Stars"
	starsFrame.Size = UDim2.fromScale(1, 1)
	starsFrame.BackgroundTransparency = 1
	starsFrame.Visible = false
	starsFrame.Parent = g
	local rng = Random.new(7)
	for i = 1, 70 do
		local s = Instance.new("Frame")
		s.Name = "Star" .. i
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber())
		local px = if i % 9 == 0 then 4 else 2
		s.Size = UDim2.fromOffset(px, px)
		s.BackgroundColor3 = Color3.new(1, 1, 1)
		s.BorderSizePixel = 0
		s.Parent = starsFrame
	end

	topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.BackgroundColor3 = Color3.new(0, 0, 0)
	topBar.BorderSizePixel = 0
	topBar.Size = UDim2.fromScale(1, BAR)
	topBar.Position = UDim2.fromScale(0, -BAR)
	topBar.Parent = g
	bottomBar = topBar:Clone()
	bottomBar.Name = "BottomBar"
	bottomBar.Position = UDim2.fromScale(0, 1)
	bottomBar.Parent = g

	counterLabel = Style.text("", 54, g, Color3.fromHex("#FFE9A8"))
	counterLabel.Name = "Counter"
	counterLabel.AnchorPoint = Vector2.new(0.5, 0)
	counterLabel.Position = UDim2.new(0.5, 0, BAR, 14)
	counterLabel.Visible = false

	captionLabel = Style.text("", 40, g, Color3.new(1, 1, 1))
	captionLabel.Name = "Caption"
	captionLabel.AnchorPoint = Vector2.new(0.5, 0)
	captionLabel.Position = UDim2.new(0.5, 0, BAR, 78)
	captionLabel.Visible = false

	flashFrame = Instance.new("Frame")
	flashFrame.Name = "Flash"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = Color3.new(1, 1, 1)
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.ZIndex = 5
	flashFrame.Parent = g

	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g
	return g
end

local function tween(obj: Instance, time: number, goal: { [string]: any })
	if ClientSettings.reducedMotion() then
		for k, v in goal do
			(obj :: any)[k] = v
		end
		return
	end
	TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

function Cutscene.open()
	local g = ensure()
	openToken += 1
	g.Enabled = true
	tween(topBar, 0.35, { Position = UDim2.fromScale(0, 0) })
	tween(bottomBar, 0.35, { Position = UDim2.fromScale(0, 1 - BAR) })
end

function Cutscene.close()
	if not gui then
		return
	end
	tween(topBar, 0.3, { Position = UDim2.fromScale(0, -BAR) })
	tween(bottomBar, 0.3, { Position = UDim2.fromScale(0, 1) })
	tween(tintFrame, 0.3, { BackgroundTransparency = 1 })
	captionLabel.Visible = false
	counterLabel.Visible = false
	starsFrame.Visible = false
	local g = gui
	local token = openToken
	task.delay(0.35, function()
		if token == openToken then -- nobody reopened meanwhile
			g.Enabled = false
		end
	end)
end

function Cutscene.caption(text: string?, color: Color3?)
	ensure()
	if not text or text == "" then
		captionLabel.Visible = false
		return
	end
	captionLabel.Text = text
	captionLabel.TextColor3 = color or Color3.new(1, 1, 1)
	captionLabel.Visible = true
	if not ClientSettings.reducedMotion() then
		local s = captionLabel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		s.Parent = captionLabel
		s.Scale = 0.5
		TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

function Cutscene.counter(text: string?)
	ensure()
	counterLabel.Visible = text ~= nil and text ~= ""
	counterLabel.Text = text or ""
end

function Cutscene.tint(color: Color3, alpha: number)
	ensure()
	tintFrame.BackgroundColor3 = color
	tween(tintFrame, 0.5, { BackgroundTransparency = math.clamp(alpha, 0, 1) })
end

function Cutscene.stars(on: boolean)
	ensure()
	starsFrame.Visible = on
end

function Cutscene.flash()
	ensure()
	flashFrame.BackgroundTransparency = 0
	tween(flashFrame, 0.5, { BackgroundTransparency = 1 })
	if ClientSettings.reducedMotion() then
		flashFrame.BackgroundTransparency = 1
	end
end

-- Skip button (bottom centre, above the tray) + B / Esc. Returns skipped() and a cleanup.
function Cutscene.skipControl(): (() -> boolean, () -> ())
	local skipped = false
	local skipGui = Instance.new("ScreenGui")
	skipGui.Name = "CutsceneSkip"
	skipGui.ResetOnSpawn = false
	skipGui.DisplayOrder = 9
	skipGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local b = Style.button("Skip", Theme.Colors.Danger, 110, skipGui)
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Position = UDim2.new(0.5, 0, 1, -130)
	b.Activated:Connect(function()
		skipped = true
	end)
	skipGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local conn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
			skipped = true
		end
	end)
	return function()
		return skipped
	end, function()
		conn:Disconnect()
		skipGui:Destroy()
	end
end

local function smooth(a: number): number
	return a * a * (3 - 2 * a)
end

-- Moves the camera through the shots (each eases from the previous shot's pose). Yields.
function Cutscene.path(shots: { Shot }, skipped: () -> boolean)
	if #shots == 0 then
		return
	end
	local reduced = ClientSettings.reducedMotion()
	local prevFrom, prevAt = shots[1].from, shots[1].at
	CastCamera.look(prevFrom, prevAt, true)
	for i, shot in shots do
		if skipped() then
			return
		end
		if reduced or i == 1 then
			CastCamera.look(shot.from, shot.at, true)
			local t = 0
			local hold = if reduced then shot.time * 0.5 else shot.time
			while t < hold and not skipped() do
				t += RunService.RenderStepped:Wait()
			end
		else
			local t = 0
			while t < shot.time and not skipped() do
				t += RunService.RenderStepped:Wait()
				local a = smooth(math.min(t / shot.time, 1))
				CastCamera.look(prevFrom:Lerp(shot.from, a), prevAt:Lerp(shot.at, a), true)
			end
		end
		prevFrom, prevAt = shot.from, shot.at
	end
end

return Cutscene
