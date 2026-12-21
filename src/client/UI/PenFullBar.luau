--!strict
-- PenFullBar (owner benchmark video, D-060): when the pen is full and an animal is waiting (in the
-- bag or being carried), a bar above the tray says "Pen full!" with a big "+2 PEN $X" button
-- (UpgradeCapacity; the server checks the price). "×" hides it until the pen or capacity changes.
-- Sits above the carry bar while carrying. Hidden during casts, hatches and visits, and at MAX.
-- Data: Player attributes PenCount, Capacity, CapacityPrice, BagCount, Carrying.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local NumberFormat = require(Shared.Core.NumberFormat)
local BigNum = require(Shared.Core.BigNum)
local Economy = require(Shared.Config.Economy)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)

local PenFullBar = {}

local player = Players.LocalPlayer

function PenFullBar.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PenFullBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	local phone = Instance.new("UIScale")
	phone.Parent = gui
	Scale.fitWindow(phone, Vector2.new(520, 420), 0.6, 1)

	local bar = Style.sheet("Bar", gui)
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -128)
	bar.Size = UDim2.fromOffset(470, 78)
	bar.BackgroundColor3 = Color3.fromHex("#3E8E3A")
	local pop = Instance.new("UIScale")
	pop.Parent = bar
	local title = Style.text("Pen full!", 32, bar, Color3.fromHex("#FFE9A8"))
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.new(0, 18, 0.5, 0)
	local buy = Style.button("+2 PEN", Theme.Colors.Danger, 230, bar)
	buy.AnchorPoint = Vector2.new(1, 0.5)
	buy.Position = UDim2.new(1, -54, 0.5, 0)
	local close = Style.button("×", Color3.fromHex("#9A9A9A"), Theme.MinTouchTarget, bar)
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -2, 0.5, 0)
	close.Size = UDim2.fromOffset(44, 44)
	gui.Parent = player:WaitForChild("PlayerGui")

	local remote: RemoteEvent? = nil
	task.spawn(function()
		remote = Remotes.get("UpgradeCapacity") :: RemoteEvent
	end)

	local dismissedAt: string? = nil -- "pen/capacity" when the player closed it
	local function key(): string
		return tostring(player:GetAttribute("PenCount")) .. "/" .. tostring(player:GetAttribute("Capacity"))
	end

	local function refresh()
		local pen = player:GetAttribute("PenCount")
		local cap = player:GetAttribute("Capacity")
		local price = player:GetAttribute("CapacityPrice")
		local bag = player:GetAttribute("BagCount")
		local carrying = typeof(player:GetAttribute("Carrying")) == "string"
		local waiting = carrying or (typeof(bag) == "number" and bag > 0)
		local busy = player:GetAttribute("Casting") or player:GetAttribute("Hatching") or player:GetAttribute("Visiting") ~= nil
		local show = typeof(pen) == "number" and typeof(cap) == "number" and pen >= cap
			and typeof(price) == "string" and price ~= "" and waiting and not busy and dismissedAt ~= key()
		if show then
			local cash = player:GetAttribute("Cash")
			local affordable = typeof(cash) == "string" and BigNum.gte(cash, price :: string)
			Style.setButtonText(buy, ("+%d PEN  %s"):format(Economy.CAPACITY_STEP, NumberFormat.cash(price :: string)))
			buy.BackgroundColor3 = if affordable then Theme.Colors.Danger else Color3.fromHex("#9A9A9A")
			bar.Position = UDim2.new(0.5, 0, 1, if carrying then -268 else -128)
			if not gui.Enabled then
				gui.Enabled = true
				pop.Scale = 0.7
				TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		else
			gui.Enabled = false
		end
	end

	buy.Activated:Connect(function()
		if remote then
			remote:FireServer()
		end
	end)
	close.Activated:Connect(function()
		dismissedAt = key()
		refresh()
	end)
	for _, attr in { "PenCount", "Capacity", "CapacityPrice", "BagCount", "Carrying", "Casting", "Hatching", "Visiting", "Cash" } do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	refresh()
end

return PenFullBar
