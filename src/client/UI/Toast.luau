--!strict
-- Toast: one short message for a few seconds (refusals, results, unlocks), drawn with the UIverse
-- kit toast template (green gradient pill, thick outline) under the top pills. Newer messages
-- replace older ones; a quick pop on show.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Kit)

local Toast = {}

local frame: Frame? = nil
local message: TextLabel? = nil
local token = 0

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Toast"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 12
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local f = Kit.toast()
	f.AnchorPoint = Vector2.new(0.5, 0)
	f.Position = UDim2.new(0.5, 0, 0, 150)
	f.Size = UDim2.fromOffset(520, 60)
	local bg = f:FindFirstChild("ButtonBackground")
	if bg and bg:IsA("GuiObject") then
		bg.Visible = true
	end
	f.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	frame = f
	local m = f:FindFirstChild("Message")
	message = if m and m:IsA("TextLabel") then m else nil
	local icon = f:FindFirstChild("Icon")
	if icon and icon:IsA("ImageLabel") then
		Kit.setIcon(icon, "star")
	end
end

function Toast.show(text: string, seconds: number?)
	if not frame then
		build()
	end
	local f = frame :: Frame
	if message then
		message.Text = text
		message.TextScaled = true
	end
	token += 1
	local mine = token
	f.Visible = true
	local s = f:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = 0.7
		TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	task.delay(seconds or 2.5, function()
		if token == mine then
			f.Visible = false
		end
	end)
end

return Toast
