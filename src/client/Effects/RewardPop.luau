--!strict
-- RewardPop (P4 polish): when cash jumps (a catch, an Advent door, a sale — not the steady
-- income tick) a big "+$X" rises from under the cash counter with a bounce and fades.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)

local Style = require(script.Parent.Parent.UI.Style)

local RewardPop = {}

local player = Players.LocalPlayer

function RewardPop.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "RewardPop"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 7
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")
	local last: string? = nil
	local side = 1
	player:GetAttributeChangedSignal("Cash"):Connect(function()
		local cash = player:GetAttribute("Cash")
		if typeof(cash) ~= "string" then
			return
		end
		local before = last
		last = cash
		if not before then
			return
		end
		local delta = BigNum.sub(cash, before)
		if not delta or delta == "0" then
			return -- spent or unchanged
		end
		-- Ignore the steady income tick: only jumps bigger than 3 s of income pop.
		local rate = player:GetAttribute("IncomeRate")
		local threshold = BigNum.mulSmall(if typeof(rate) == "string" then rate else "0", 3)
		if BigNum.compare(delta, threshold) <= 0 then
			return
		end
		if ClientSettings.get("numbers") == "off" then -- C5: Floating numbers off
			return
		end
		side = -side
		local l = Style.text("+" .. NumberFormat.cash(delta), 44, gui, Color3.fromHex("#7BE83A"))
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.new(0.5 + side * 0.04, 0, 0, 150)
		local s = Instance.new("UIScale")
		s.Scale = 0.3
		s.Parent = l
		if ClientSettings.reducedMotion() then
			s.Scale = 1
		else
			TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = l.Position - UDim2.fromOffset(0, 70) }):Play()
		end
		task.delay(1.0, function()
			TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			local stroke = l:FindFirstChildOfClass("UIStroke")
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end
			task.delay(0.45, function()
				l:Destroy()
			end)
		end)
	end)
	print("[Client] RewardPop ready")
end

return RewardPop
