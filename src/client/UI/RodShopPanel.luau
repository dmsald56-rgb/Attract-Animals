--!strict
-- RodShopPanel: the Rod Shop (V6 §9). Folk Stud sheet with one card per rod: name and tier, its
-- dice (gold first), the actual Range per catch in your current band, price and Buy / Equip /
-- Equipped. Cards come from the same pure module the server uses (Shared/Core/RodShop), fed from
-- Player attributes (Cash, Range, RodTier, RodsOwned), so the preview matches what you get.
-- Plants tab (B2): bait plants with owned / planted / bait unlocked / equipped kept apart, the
-- animal each bait newly reaches, Buy and Use bait. Tabs: Rods | Plants (LB / RB on controller).
-- Opened by the HUD Shop square or the prompt at the Shop stall (rods + plants tabs); X, B or Esc closes.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local Dice = require(Shared.Core.Dice)
local RangeCurve = require(Shared.Core.RangeCurve)
local RodShop = require(Shared.Core.RodShop)
local PlantShop = require(Shared.Core.PlantShop)
local Species = require(Shared.Config.Catalog.Species)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Gear = require(Shared.Config.Catalog.Gear)
local Economy = require(Shared.Config.Economy)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)
local Toast = require(script.Parent.Toast)
local Kit = require(script.Parent.Kit)
local Windows = require(script.Parent.Windows)

local RodShopPanel = {}

local player = Players.LocalPlayer
local range = RangeCurve.new({ BigNum = BigNum, Biomes = Biomes, Gear = Gear, Economy = Economy })
local shop = RodShop.new({ BigNum = BigNum, NumberFormat = NumberFormat, Gear = Gear, Dice = Dice, RangeCurve = range })
local plantShop = PlantShop.new({ BigNum = BigNum, NumberFormat = NumberFormat, Gear = Gear, Species = Species, Biomes = Biomes, RangeCurve = range })
local mode = "rods" -- "rods" | "plants"
local tabButtons: { [string]: TextButton } = {}

local gui: ScreenGui
local list: ScrollingFrame
local header: TextLabel
local remotes: { [string]: RemoteEvent } = {}
local pending = false

-- Tier colours for the rod icon square (vivid, rising with tier).
local TIER_COLORS = { "#C58C48", "#7BE83A", "#3DDC4A", "#2F9BFF", "#9AA7B8", "#FFC83D", "#7FE3FF", "#B44DFF", "#FF6A1F", "#FF3D3D", "#6A4DFF", "#3A2BA8", "#FFE14D", "#FFFFFF", "#FF3D7F", "#1FE3E3" }

local function profileFromAttributes(): any
	local owned = {}
	local raw = player:GetAttribute("RodsOwned")
	if typeof(raw) == "string" then
		for tier in string.gmatch(raw, "%d+") do
			owned[tier] = true
		end
	end
	owned["1"] = true
	local cash = player:GetAttribute("Cash")
	local r = player:GetAttribute("Range")
	local tier = player:GetAttribute("RodTier")
	local function counts(attr: string): { [string]: number }
		local out = {}
		local raw2 = player:GetAttribute(attr)
		if typeof(raw2) == "string" then
			for id, n in string.gmatch(raw2, "([%w_]+)=(%d+)") do
				out[id] = tonumber(n) :: number
			end
		end
		return out
	end
	local beds = {}
	local slot = 0
	for id, n in counts("PlantsPlanted") do
		for _ = 1, n do
			slot += 1
			beds[tostring(slot)] = id
		end
	end
	local unlocked = {}
	local rawU = player:GetAttribute("BaitsUnlocked")
	if typeof(rawU) == "string" then
		for id in string.gmatch(rawU, "[%w_]+") do
			unlocked[id] = true
		end
	end
	local eq = player:GetAttribute("EquippedBait")
	return {
		crops = { owned = counts("PlantsOwned"), beds = beds, baitUnlocked = unlocked, equipped = if typeof(eq) == "string" then eq else "" },
		cash = if typeof(cash) == "string" then cash else "0",
		range = if typeof(r) == "string" then r else "0",
		rod = { equipped = if typeof(tier) == "number" then tier else 1, owned = owned },
	}
end

local function miniDie(face: string, parent: Instance)
	local d = Instance.new("Frame")
	d.Size = UDim2.fromOffset(24, 24)
	d.BackgroundColor3 = if face == "gold" then Color3.fromHex("#FFC83D") else Color3.fromHex("#FFF6E0")
	Style.corner(d, 5)
	Style.outline(d, 2.5)
	local mark = Style.text(if face == "gold" then "★" else "●", 14, d, if face == "gold" then Color3.fromHex("#8A5A00") else Color3.new(0.1, 0.1, 0.1))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	local s = mark:FindFirstChildOfClass("UIStroke")
	if s then
		s.Enabled = false
	end
	d.Parent = parent
end

local function clearList()
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
end

local function rebuildPlants(profile: any)
	local firstButton: GuiObject? = nil
	for _, card in plantShop.cards(profile) do
		local f = Instance.new("Frame")
		f.Name = "Card"
		f.LayoutOrder = card.tier
		f.Size = UDim2.new(1, -12, 0, 92)
		f.BackgroundColor3 = if card.equipped then Color3.fromHex("#3DDC84") else Color3.fromHex("#B44DFF")
		local cardGrad = Instance.new("UIGradient")
		cardGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 190))
		cardGrad.Rotation = 90
		cardGrad.Parent = f
		Style.corner(f, 12)
		Style.outline(f, if card.equipped then 5 else 4)
		local icon = Instance.new("Frame")
		icon.Position = UDim2.fromOffset(10, 10)
		icon.Size = UDim2.fromOffset(72, 72)
		icon.BackgroundColor3 = Color3.fromHex("#FFE9B8")
		Style.corner(icon, 10)
		Style.outline(icon, 3)
		local emoji = Instance.new("TextLabel")
		emoji.BackgroundTransparency = 1
		emoji.Size = UDim2.fromScale(1, 1)
		emoji.TextScaled = true
		emoji.Font = Theme.Font
		emoji.Text = card.icon
		emoji.Parent = icon
		local tierText = Style.text(tostring(card.tier), 18, icon)
		tierText.Position = UDim2.fromOffset(4, 0)
		icon.Parent = f
		local name = Style.text(card.name, 26, f)
		name.Position = UDim2.fromOffset(92, 6)
		local facts = {}
		if card.owned > 0 then
			table.insert(facts, ("Owned %d"):format(card.owned))
		end
		if card.planted > 0 then
			table.insert(facts, ("Planted %d"):format(card.planted))
		end
		table.insert(facts, if card.unlocked then "Bait unlocked" else "Plant it to unlock the bait")
		local status = Style.text(table.concat(facts, " · "), 16, f, Color3.fromHex("#FFE14D"))
		status.Position = UDim2.fromOffset(92, 40)
		if card.example then
			local ex = Style.text("Reaches: " .. card.example, 16, f, Color3.fromHex("#BFE4FF"))
			ex.Position = UDim2.fromOffset(92, 64)
		end
		local button: TextButton
		if card.equipped then
			button = Style.button("Using", Theme.Colors.Good, 150, f, true)
			local lip = button:FindFirstChild("Lip")
			if lip then
				lip:Destroy()
			end
		elseif card.unlocked then
			button = Style.button("Use bait", Theme.Colors.Go, 150, f)
			button.Activated:Connect(function()
				if remotes.EquipBait then
					remotes.EquipBait:FireServer(card.id)
				end
			end)
		elseif card.state == "free" then
			button = Style.button("Free", Color3.fromHex("#9A9A9A"), 150, f, true)
		else
			local canBuy = card.affordable and card.unlocked
			local label = if not card.unlocked then "🔒 " .. NumberFormat.cash(card.price) elseif card.affordable then "Buy " .. NumberFormat.cash(card.price) else NumberFormat.cash(card.price)
			button = Style.button(label, if canBuy then Color3.fromHex("#FFA51F") else Color3.fromHex("#9A9A9A"), 170, f)
			button.Activated:Connect(function()
				if not card.unlocked then
					Toast.show(("Reach %s (%s Range) to buy the %s"):format(card.areaName, NumberFormat.short(card.needs), card.name))
					return
				end
				if not card.affordable then
					Toast.show(("You need %s for the %s"):format(NumberFormat.cash(card.price), card.name))
					return
				end
				if remotes.BuyPlant then
					remotes.BuyPlant:FireServer(card.id)
				end
			end)
			if canBuy and not firstButton then
				firstButton = button
			end
		end
		button.Position = UDim2.new(1, -100, 0.5, 0)
		f.Parent = list
	end
	if UserInputService.GamepadEnabled then
		Windows.select(firstButton)
	end
end

local function rebuild()
	if not gui.Enabled then
		return
	end
	clearList()
	local profile = profileFromAttributes()
	for name, b in tabButtons do
		b.BackgroundColor3 = if name == mode then Color3.fromHex("#FFA51F") else Color3.fromRGB(40, 48, 80)
	end
	if mode == "plants" then
		header.Text = ("You have %s   ·   plant a bait plant to unlock its bait"):format(NumberFormat.cash(profile.cash))
		rebuildPlants(profile)
		return
	end
	header.Text = ("You have %s   ·   %s Range"):format(NumberFormat.cash(profile.cash), NumberFormat.short(profile.range))
	local firstButton: GuiObject? = nil
	for _, card in shop.cards(profile) do
		local f = Instance.new("Frame")
		f.Name = "Card"
		f.LayoutOrder = card.tier
		f.Size = UDim2.new(1, -12, 0, 92)
		f.BackgroundColor3 = if card.state == "equipped" then Color3.fromHex("#3DDC84") else Color3.fromHex("#2F7BFF")
		local cardGrad = Instance.new("UIGradient")
		cardGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 190))
		cardGrad.Rotation = 90
		cardGrad.Parent = f
		Style.corner(f, 12)
		Style.outline(f, if card.state == "equipped" then 5 else 4)
		-- icon square
		local icon = Instance.new("Frame")
		icon.Position = UDim2.fromOffset(10, 10)
		icon.Size = UDim2.fromOffset(72, 72)
		icon.BackgroundColor3 = Color3.fromHex(TIER_COLORS[card.tier] or "#FFFFFF")
		Style.corner(icon, 10)
		Style.outline(icon, 3)
		local emoji = Instance.new("TextLabel")
		emoji.BackgroundTransparency = 1
		emoji.Size = UDim2.fromScale(1, 1)
		emoji.TextScaled = true
		emoji.Font = Theme.Font
		emoji.Text = "🎣"
		emoji.Parent = icon
		local tierText = Style.text(tostring(card.tier), 18, icon)
		tierText.Position = UDim2.fromOffset(4, 0)
		icon.Parent = f
		-- name, dice, gain
		local name = Style.text(card.name, 26, f)
		name.Position = UDim2.fromOffset(92, 6)
		local diceRow = Instance.new("Frame")
		diceRow.BackgroundTransparency = 1
		diceRow.Position = UDim2.fromOffset(92, 40)
		diceRow.Size = UDim2.fromOffset(240, 24)
		Style.list(diceRow, true, 4, false)
		for _, face in card.dice do
			miniDie(face, diceRow)
		end
		diceRow.Parent = f
		-- The rod's own area (owner: rod ranges match the areas); locked until your Range reaches it.
		local gain = Style.text(("+%s Range / catch here"):format(NumberFormat.short(card.gain)), 18, f, Color3.fromHex("#BFE4FF"))
		gain.Position = UDim2.fromOffset(92, 66)
		-- price + action
		local button: TextButton
		if card.state == "equipped" then
			button = Style.button("Equipped", Theme.Colors.Good, 150, f, true) -- finished: flat, no studs
			local lip = button:FindFirstChild("Lip")
			if lip then
				lip:Destroy()
			end
		elseif card.state == "equip" then
			button = Style.button("Equip", Theme.Colors.Go, 150, f)
			button.Activated:Connect(function()
				if remotes.EquipRod then
					remotes.EquipRod:FireServer(card.tier)
				end
			end)
		else
			local label = if card.affordable then "Buy " .. NumberFormat.cash(card.price) else NumberFormat.cash(card.price)
			button = Style.button(label, if card.affordable then Color3.fromHex("#FFA51F") else Color3.fromHex("#9A9A9A"), 170, f)
			button.Activated:Connect(function()
				if not card.affordable then
					Toast.show(("You need %s for the %s"):format(NumberFormat.cash(card.price), card.name))
					return
				end
				if remotes.BuyRod then
					remotes.BuyRod:FireServer(card.tier)
				end
			end)
			if card.affordable and not firstButton then
				firstButton = button
			end
		end
		button.Position = UDim2.new(1, -100, 0.5, 0)
		f.Parent = list
	end
	if UserInputService.GamepadEnabled then
		Windows.select(firstButton)
	end
end

local function scheduleRebuild()
	if pending or not gui.Enabled then
		return
	end
	pending = true
	task.delay(0.4, function() -- cash ticks every second; batch the redraws
		pending = false
		rebuild()
	end)
end

function RodShopPanel.toggle(open: boolean?, tab: string?)
	if tab then
		mode = tab
	end
	local want = if open == nil then not gui.Enabled else open
	if want then
		Windows.opening("Shop")
	end
	gui.Enabled = want
	if want then
		rebuild()
	else
		GuiService.SelectedObject = nil
	end
end

function RodShopPanel.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "RodShop"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 8
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	-- Kit window: orange header bar, title left, red X right, dark studded body.
	local win = Kit.window("Shop", "gift", "orange", Vector2.new(640, 560))
	win.frame.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = win.frame
	Scale.fitWindow(fit, Vector2.new(720, 640), 0.45, 1.15) -- safe-area aware (B5)
	win.close.Activated:Connect(function()
		RodShopPanel.toggle(false)
	end)
	local body = win.body
	-- Section pills (centred, with lines either side): Rods | Plants.
	local tabs = Instance.new("Frame")
	tabs.BackgroundTransparency = 1
	tabs.AnchorPoint = Vector2.new(0.5, 0)
	tabs.Position = UDim2.new(0.5, 0, 0, 10)
	tabs.Size = UDim2.fromOffset(400, 46)
	Style.list(tabs, true, 12, true)
	for _, side in { -1, 1 } do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.new(0.5, side * 270, 0, 33)
		line.Size = UDim2.fromOffset(120, 3)
		line.BackgroundColor3 = Color3.fromRGB(120, 130, 160)
		line.BorderSizePixel = 0
		line.Parent = body
	end
	for _, t in { { "rods", "🎣 Rods" }, { "plants", "🌱 Plants" } } do
		local b = Style.button(t[2], Color3.fromRGB(40, 48, 80), 170, tabs)
		b.AnchorPoint = Vector2.zero
		b.Activated:Connect(function()
			mode = t[1]
			rebuild()
		end)
		tabButtons[t[1]] = b
	end
	tabs.Parent = body
	header = Style.text("", 18, body, Color3.fromHex("#FFE14D"))
	header.AnchorPoint = Vector2.new(0.5, 0)
	header.Position = UDim2.new(0.5, 0, 0, 62)
	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(14, 92)
	list.Size = UDim2.new(1, -28, 1, -104)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 8
	Style.list(list, false, 10, false).HorizontalAlignment = Enum.HorizontalAlignment.Center
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = list
	list.Parent = body
	Windows.register("Shop", function()
		if gui.Enabled then
			RodShopPanel.toggle(false)
		end
	end)
	gui.Parent = player:WaitForChild("PlayerGui")

	task.spawn(function()
		for _, name in { "BuyRod", "EquipRod", "ShopResult", "BuyPlant", "EquipBait" } do
			remotes[name] = Remotes.get(name) :: RemoteEvent
		end
		if remotes.ShopResult then
			remotes.ShopResult.OnClientEvent:Connect(function(action, ok, reason, tier)
				if not ok and typeof(reason) == "string" then
					Toast.show(reason)
				elseif ok and action == "buy" and typeof(tier) == "number" and Gear.rods[tier] then
					Toast.show(("New rod: %s!"):format(Gear.rods[tier].name))
				elseif ok and action == "plant" then
					Toast.show("Bought! Tap 🌱 Plant at the bottom to plant it")
				end
			end)
		end
	end)
	for _, attr in { "Cash", "Range", "RodTier", "RodsOwned", "PlantsOwned", "PlantsPlanted", "BaitsUnlocked", "EquippedBait" } do
		player:GetAttributeChangedSignal(attr):Connect(scheduleRebuild)
	end
	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape) then
			RodShopPanel.toggle(false)
		elseif gui.Enabled and (input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonR1) then
			mode = if mode == "rods" then "plants" else "rods"
			rebuild()
		end
	end)
	-- Prompt at the Shop stall on the plaza.
	task.spawn(function()
		local world = Workspace:WaitForChild("World", 60)
		local plaza = world and world:WaitForChild("Plaza", 30)
		for _, spec in { { "shop", "Shop", "rods" } } do
		local stall = plaza and plaza:WaitForChild(spec[1], 30)
		local counter = stall and stall:WaitForChild("Counter", 10)
		if counter and counter:IsA("BasePart") then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Open " .. spec[2]
			prompt.ObjectText = spec[2]
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
			prompt.MaxActivationDistance = 14
			prompt.RequiresLineOfSight = false
			prompt.Parent = counter
			prompt.Triggered:Connect(function()
				RodShopPanel.toggle(true, spec[3])
			end)
		end
		end
	end)
end

return RodShopPanel
