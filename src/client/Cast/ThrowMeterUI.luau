--!strict
-- ThrowMeterUI: the THROW! skill-check bar shown when a cast starts (owner spec, 2026-12-02, D-052).
--   POOR 0.5x | GOOD 1x | PERFECT 2x | GOOD 1x | POOR 0.5x   with a white marker sweeping along it.
-- Zones, widths, speed and multipliers come from Shared/Config/ThrowMeter; the marker is drawn from
-- server time so it matches what the server judges. PERFECT has a pulsing golden glow; a PERFECT
-- throw bursts gold sparkles. A big THROW! button works for mouse and touch; CastController also
-- maps a click / tap anywhere and the controller's R2 to the same press. Display only: the server
-- decides the zone and the luck.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.ThrowMeter)
local ThrowMeter = require(Shared.Core.ThrowMeter)

local Theme = require(script.Parent.Parent.UI.Theme)
local Scale = require(script.Parent.Parent.UI.Scale)

local ThrowMeterUI = {}

local BAR_W, BAR_H = 440, 46
local GOLD = Color3.fromHex("#FFC83D")

local player = Players.LocalPlayer
local gui: ScreenGui
local holder: Frame
local bar: Frame
local marker: Frame
local caption: TextLabel
local resultLabel: TextLabel
local throwButton: TextButton
local perfectGlow: UIStroke
local meterStart = 0
local running = false
local onPress: (() -> ())? = nil
local renderConn: RBXScriptConnection? = nil
local hideToken = 0

local function stroke(parent: Instance, thickness: number, color: Color3?, contextual: boolean?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or Theme.Soft.Outline
	s.LineJoinMode = Enum.LineJoinMode.Round
	if contextual then
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	else
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	s.Parent = parent
	return s
end

local function corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function text(parent: Instance, value: string, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Theme.Font
	l.Text = value
	l.TextSize = size
	l.TextColor3 = color
	l.TextScaled = false
	stroke(l, 2.2, nil, true)
	l.Parent = parent
	return l
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "ThrowMeter"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 8
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	Scale.attach(gui)

	holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -200) -- above the cast panel and the bottom tray
	holder.Size = UDim2.fromOffset(BAR_W, 150)
	holder.BackgroundTransparency = 1
	holder.Parent = gui

	local title = text(holder, "THROW!", 34, Color3.new(1, 1, 1))
	title.Size = UDim2.new(1, 0, 0, 36)
	title.Position = UDim2.fromOffset(0, 0)

	bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.fromOffset(0, 42)
	bar.Size = UDim2.fromOffset(BAR_W, BAR_H)
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	bar.ClipsDescendants = false
	corner(bar, 12)
	stroke(bar, 3)
	bar.Parent = holder

	-- Zones drawn outermost first; each inner zone sits on top (symmetric about the centre).
	local zones = Config.ZONES
	for i = #zones, 1, -1 do
		local z = zones[i]
		local seg = Instance.new("Frame")
		seg.Name = "Zone_" .. z.id
		seg.AnchorPoint = Vector2.new(0.5, 0.5)
		seg.Position = UDim2.fromScale(0.5, 0.5)
		seg.Size = UDim2.fromScale(z.halfWidth * 2, 1)
		seg.BackgroundColor3 = Color3.fromHex(z.color)
		seg.BorderSizePixel = 0
		seg.ZIndex = 1 + (#zones - i)
		corner(seg, if i == #zones then 12 else 4)
		seg.Parent = bar
		if i == 1 then
			perfectGlow = stroke(seg, 3, GOLD)
			perfectGlow.Transparency = 0.1
		end
		-- Labels: the centre zone once, the others once on each side.
		local inner = if i > 1 then zones[i - 1].halfWidth else 0
		local mid = (inner + z.halfWidth) / 2
		local width = z.halfWidth - inner
		local sides = if i == 1 then { 0 } else { -1, 1 }
		for _, side in sides do
			local label = text(bar, ("%s\n%sx"):format(z.name, tostring(z.mult)), 13, Color3.new(1, 1, 1))
			label.Name = "Label_" .. z.id
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5 + side * mid, 0.5)
			label.Size = UDim2.new(math.max(width, 0.12) * (if i == 1 then 2 else 1), 0, 1, 0)
			label.TextScaled = true
			label.ZIndex = 10
			local limit = Instance.new("UITextSizeConstraint")
			limit.MaxTextSize = 15
			limit.MinTextSize = 8
			limit.Parent = label
		end
	end

	marker = Instance.new("Frame")
	marker.Name = "Marker"
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Position = UDim2.fromScale(0, 0.5)
	marker.Size = UDim2.new(0, 8, 1, 16)
	marker.BackgroundColor3 = Color3.new(1, 1, 1)
	marker.ZIndex = 20
	corner(marker, 4)
	stroke(marker, 2.5)
	marker.Parent = bar

	caption = text(holder, "Click to throw!", 20, Color3.new(1, 1, 1))
	caption.Size = UDim2.new(1, 0, 0, 24)
	caption.Position = UDim2.fromOffset(0, 42 + BAR_H + 10)

	throwButton = Instance.new("TextButton")
	throwButton.Name = "ThrowButton"
	throwButton.AnchorPoint = Vector2.new(0.5, 0)
	throwButton.Position = UDim2.new(0.5, 0, 0, 42 + BAR_H + 38)
	throwButton.Size = UDim2.fromOffset(180, Theme.MinTouchTarget)
	throwButton.BackgroundColor3 = Theme.Colors.Go
	throwButton.Font = Theme.Font
	throwButton.TextSize = Theme.TextSize.Large
	throwButton.TextColor3 = Color3.new(1, 1, 1)
	throwButton.Text = "THROW!"
	throwButton.AutoButtonColor = true
	corner(throwButton, 14)
	stroke(throwButton, 3)
	stroke(throwButton, 2.2, nil, true)
	throwButton.Parent = holder
	throwButton.Activated:Connect(function()
		ThrowMeterUI.press()
	end)

	resultLabel = text(holder, "", 40, GOLD)
	resultLabel.Name = "Result"
	resultLabel.AnchorPoint = Vector2.new(0.5, 1)
	resultLabel.Position = UDim2.new(0.5, 0, 0, 38)
	resultLabel.Size = UDim2.new(1, 0, 0, 44)
	resultLabel.ZIndex = 30
	resultLabel.Visible = false

	gui.Parent = player:WaitForChild("PlayerGui")
end

local function captionText(): string
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then
		return "Tap to throw!"
	elseif string.find(last.Name, "Gamepad") then
		return "Press R2 to throw!"
	end
	return "Click to throw!"
end

local function render()
	if not running then
		return
	end
	local now = Workspace:GetServerTimeNow()
	marker.Position = UDim2.fromScale(ThrowMeter.position(now, meterStart, Config.PERIOD), 0.5)
	-- Golden glow around PERFECT (pulses; steady under reduced motion).
	local pulse = if ClientSettings.reducedMotion() then 0.5 else (math.sin(os.clock() * 6) + 1) / 2
	perfectGlow.Thickness = 2.5 + pulse * 3
	perfectGlow.Transparency = 0.35 - pulse * 0.3
	caption.Text = captionText()
end

-- Shows the meter. `start` = the server's meter start time; `press` runs on THROW!.
function ThrowMeterUI.show(start: number, press: () -> ())
	meterStart = start
	onPress = press
	running = true
	hideToken += 1
	resultLabel.Visible = false
	throwButton.Visible = true
	throwButton.Active = true
	marker.Visible = true
	gui.Enabled = true
	render()
	if not renderConn then
		renderConn = RunService.RenderStepped:Connect(render)
	end
end

function ThrowMeterUI.isRunning(): boolean
	return running
end

-- The marker's zone right now (the client's prediction of the server's judgement).
function ThrowMeterUI.predict(t: number): number
	return (ThrowMeter.judge(t, meterStart, t, Config))
end

function ThrowMeterUI.press()
	if not running then
		return
	end
	running = false -- one press per throw (button + click-anywhere can both fire)
	throwButton.Active = false
	local press = onPress
	onPress = nil
	if press then
		press()
	end
end

-- Gold sparkles bursting out of the marker (2D; skipped under reduced motion).
local function sparkle()
	if ClientSettings.reducedMotion() then
		return
	end
	local x = marker.Position.X.Scale
	for i = 1, 16 do
		local s = Instance.new("Frame")
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.new(x, 0, 0.5, 0)
		s.Size = UDim2.fromOffset(9, 9)
		s.Rotation = 45
		s.BackgroundColor3 = if i % 3 == 0 then Color3.new(1, 1, 1) else GOLD
		s.ZIndex = 25
		corner(s, 2)
		s.Parent = bar
		local angle = (i / 16) * math.pi * 2 + math.random() * 0.3
		local dist = 50 + math.random() * 40
		local tween = TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(x, math.cos(angle) * dist, 0.5, math.sin(angle) * dist),
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(3, 3),
		})
		tween:Play()
		tween.Completed:Once(function()
			s:Destroy()
		end)
	end
end

-- Shows the throw's zone ("PERFECT! 2x luck") and hides the meter shortly after. Calling it again
-- (server correction) just rewrites the label.
function ThrowMeterUI.result(zoneIndex: number)
	local zone = Config.ZONES[zoneIndex] or Config.ZONES[#Config.ZONES]
	running = false
	throwButton.Visible = false
	resultLabel.Text = ("%s! %sx luck"):format(zone.name, tostring(zone.mult))
	resultLabel.TextColor3 = Color3.fromHex(zone.color)
	if not resultLabel.Visible then
		resultLabel.Visible = true
		if zone.id == "perfect" then
			sparkle()
		end
		if not ClientSettings.reducedMotion() then
			resultLabel.TextSize = 20
			TweenService:Create(resultLabel, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { TextSize = 40 }):Play()
		end
	end
	hideToken += 1
	local token = hideToken
	task.delay(1.1, function()
		if token == hideToken then
			ThrowMeterUI.hide()
		end
	end)
end

function ThrowMeterUI.hide()
	running = false
	onPress = nil
	hideToken += 1
	gui.Enabled = false
	resultLabel.Visible = false
	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
end

function ThrowMeterUI.start()
	build()
end

return ThrowMeterUI
