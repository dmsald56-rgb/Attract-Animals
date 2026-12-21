--!strict
-- BagFullBar (C3, D-063; V7 §9 "clearly distinguish pen full from bag full"): when the bag holds
-- BAG_MAX animals (no more catches until there is room) a red bar says "Bag full! 60/60" with
-- SELL ALL (confirmation first) and OPEN BAG (the My Animals window, where single animals sell).
-- Red, above the green "Pen full!" bar, so the two never look alike. "×" hides it until the bag
-- count changes. Hidden during casts, hatches and visits.
-- Data: Player attributes BagCount, Carrying, Casting, Hatching, Visiting.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local WildlifeConfig = require(Shared.Config.Wildlife)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)

local BagFullBar = {}

local player = Players.LocalPlayer

function BagFullBar.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BagFullBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	local phone = Instance.new("UIScale")
	phone.Parent = gui
	Scale.fitWindow(phone, Vector2.new(560, 520), 0.6, 1)

	local bar = Style.sheet("Bar", gui)
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -218)
	bar.Size = UDim2.fromOffset(520, 78)
	bar.BackgroundColor3 = Color3.fromHex("#B8323C")
	local pop = Instance.new("UIScale")
	pop.Parent = bar
	local title = Style.text("Bag full!", 30, bar, Color3.fromHex("#FFE9A8"))
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.new(0, 16, 0.5, 0)
	local sellAll = Style.button("SELL ALL", Theme.Colors.Danger, 140, bar)
	sellAll.Position = UDim2.new(1, -278, 0.5, 0)
	local open = Style.button("OPEN BAG", Theme.Colors.Go, 140, bar)
	open.Position = UDim2.new(1, -126, 0.5, 0)
	local close = Style.button("×", Color3.fromHex("#9A9A9A"), Theme.MinTouchTarget, bar)
	close.Position = UDim2.new(1, -26, 0.5, 0)
	close.Size = UDim2.fromOffset(44, 44)
	gui.Parent = player:WaitForChild("PlayerGui")

	local dismissedAt: number? = nil -- BagCount when the player closed it
	local function refresh()
		local bag = player:GetAttribute("BagCount")
		local busy = player:GetAttribute("Casting") or player:GetAttribute("Hatching") or player:GetAttribute("Visiting") ~= nil
		local show = typeof(bag) == "number" and bag >= WildlifeConfig.BAG_MAX and not busy and dismissedAt ~= bag
		if show then
			title.Text = ("Bag full! %d/%d"):format(bag :: number, WildlifeConfig.BAG_MAX)
			local carrying = typeof(player:GetAttribute("Carrying")) == "string"
			bar.Position = UDim2.new(0.5, 0, 1, if carrying then -358 else -218)
			if not gui.Enabled then
				gui.Enabled = true
				pop.Scale = 0.7
				TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		else
			gui.Enabled = false
		end
	end

	sellAll.Activated:Connect(function()
		require(script.Parent.BagPanel).sellAll()
	end)
	open.Activated:Connect(function()
		require(script.Parent.BagPanel).toggle(true)
	end)
	close.Activated:Connect(function()
		local bag = player:GetAttribute("BagCount")
		dismissedAt = if typeof(bag) == "number" then bag else nil
		refresh()
	end)
	for _, attr in { "BagCount", "Carrying", "Casting", "Hatching", "Visiting" } do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	refresh()
end

return BagFullBar
