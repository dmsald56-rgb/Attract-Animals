--!strict
-- Tray: compact tool tray at the bottom centre (clear of the thumbstick corner and the jump
-- button), a one-line hint above it, and a short-lived reason message for refused actions.
-- Generic: the PlacementController decides which buttons to show.

local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)
local Scale = require(script.Parent.Scale)

local Tray = {}
Tray.__index = Tray

export type Button = { text: string, onClick: () -> (), enabled: boolean? }

export type Tray = typeof(setmetatable(
	{} :: { gui: ScreenGui, bar: Frame, hint: TextLabel, reason: TextLabel, reasonToken: number },
	Tray
))

local function styled(instance: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = Theme.Corner
	corner.Parent = instance
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Colors.Stroke
	stroke.Thickness = Theme.StrokeThickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = instance
end

local function textLabel(name: string, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.BackgroundColor3 = Theme.Colors.Panel
	l.BackgroundTransparency = 0.1
	l.Font = Theme.Font
	l.TextSize = Theme.TextSize.Body
	l.TextColor3 = Theme.Colors.Text
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.Size = UDim2.fromOffset(0, 0)
	l.Visible = false
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = l
	styled(l)
	l.Parent = parent
	return l
end

function Tray.new(): Tray
	local gui = Instance.new("ScreenGui")
	gui.Name = "Tray"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	Scale.attach(gui)

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -10)
	bar.BackgroundTransparency = 1
	bar.AutomaticSize = Enum.AutomaticSize.XY
	bar.Size = UDim2.fromOffset(0, 0)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar
	bar.Parent = gui

	local hint = textLabel("Hint", gui)
	hint.Position = UDim2.new(0.5, 0, 1, -(Theme.MinTouchTarget + 22))
	hint.TextSize = Theme.TextSize.Small

	local reason = textLabel("Reason", gui)
	reason.Position = UDim2.new(0.5, 0, 1, -(Theme.MinTouchTarget + 60))

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return setmetatable({ gui = gui, bar = bar, hint = hint, reason = reason, reasonToken = 0 }, Tray)
end

function Tray.setButtons(self: Tray, buttons: { Button })
	for _, child in self.bar:GetChildren() do
		if child:IsA("GuiButton") then
			child:Destroy()
		end
	end
	for index, spec in buttons do
		local b = Instance.new("TextButton")
		b.Name = spec.text
		b.LayoutOrder = index
		b.AutomaticSize = Enum.AutomaticSize.X
		b.Size = UDim2.fromOffset(Theme.MinTouchTarget + 24, Theme.MinTouchTarget)
		b.BackgroundColor3 = Theme.Colors.Panel
		b.Font = Theme.Font
		b.TextSize = Theme.TextSize.Body
		b.TextColor3 = Theme.Colors.Text
		b.Text = spec.text
		local enabled = spec.enabled ~= false
		b.AutoButtonColor = enabled
		b.Active = enabled
		b.TextTransparency = if enabled then 0 else 0.55
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 14)
		pad.Parent = b
		styled(b)
		b.Activated:Connect(function()
			if enabled then
				spec.onClick()
			end
		end)
		b.Parent = self.bar
	end
end

function Tray.setHint(self: Tray, text: string?)
	self.hint.Text = text or ""
	self.hint.Visible = text ~= nil and text ~= ""
end

-- Shows a short message (e.g. why a spot is invalid) for a few seconds.
function Tray.flashReason(self: Tray, text: string)
	self.reasonToken += 1
	local token = self.reasonToken
	self.reason.Text = text
	self.reason.Visible = true
	task.delay(2.5, function()
		if self.reasonToken == token then
			self.reason.Visible = false
		end
	end)
end

function Tray.setVisible(self: Tray, visible: boolean)
	self.gui.Enabled = visible
end

return Tray
