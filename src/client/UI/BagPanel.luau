--!strict
-- BagPanel: “My Animals” (V6 §9 “Bag and habitat”, owner screenshot layout, D-039). Kit window:
-- magenta header with the title, a green 🐾 pen counter pill and the red X; dark body with one
-- card per animal (rarity colour, size, traits, $/s, Place / Store); an empty message; and a big
-- orange PLACE BEST button at the bottom (fills the pen with your highest earners, server-side).
-- Only one window is open at a time (Windows). X, B or Esc closes.
-- An "+2 Pen" button (top right of the body) buys the next pen upgrade with cash (server-side).
-- Data: Player attributes AnimalsJson, PenCount, Capacity, CapacityPrice, BagCount.
-- C3 (D-063): bag cards have a Sell $X button and every card a ♥ favourite toggle; valuable sales
-- (entry `vl`: rarity, size, mutation, last of a species) ask first (ConfirmDialog). SELL ALL sells
-- the plain duplicates after one confirmation. The plaza Sell Stall opens this window (E / X / tap).
-- The server re-checks everything (Core/Sell); a "confirm" reply opens the dialog too.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local NumberFormat = require(Shared.Core.NumberFormat)
local BigNum = require(Shared.Core.BigNum)
local QualityConfig = require(Shared.Config.Quality)
local WildlifeConfig = require(Shared.Config.Wildlife)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)
local Toast = require(script.Parent.Toast)
local Kit = require(script.Parent.Kit)
local Windows = require(script.Parent.Windows)
local ConfirmDialog = require(script.Parent.ConfirmDialog)

local BagPanel = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local list: ScrollingFrame
local counter: TextLabel
local emptyText: TextLabel
local bagLine: TextLabel
local upgradeButton: TextButton
local remotes: { [string]: RemoteEvent } = {}

local SIZE_NAME: { [string]: string } = {}
for _, s in QualityConfig.SIZES do
	SIZE_NAME[s.id] = s.name
end
local FLAG_NAME: { [string]: string } = {}
for _, f in QualityConfig.FLAGS do
	FLAG_NAME[f.id] = f.name
end

local function animals(): { any }
	local raw = player:GetAttribute("AnimalsJson")
	if typeof(raw) ~= "string" then
		return {}
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(decoded) == "table" then decoded else {}
end

local function traitsOf(a: any): { string }
	local traits = { QualityConfig.GRADES[a.g] or "?" }
	if a.sz ~= "normal" then
		table.insert(traits, SIZE_NAME[a.sz] or a.sz)
	end
	for _, f in a.f or {} do
		table.insert(traits, FLAG_NAME[f] or f)
	end
	return traits
end

local function fire(name: string, ...: any)
	local remote = remotes[name]
	if remote then
		remote:FireServer(...)
	end
end

local function confirmSell(a: any)
	local price = NumberFormat.cash(tostring(a.v or "0"))
	ConfirmDialog.show(
		("Sell your %s?"):format(a.n),
		("%s\nIt sells for %s. You can't get this one back."):format(table.concat(traitsOf(a), " · "), price),
		"Sell " .. price,
		Theme.Colors.Danger,
		function()
			fire("SellAnimal", a.id, true)
		end
	)
end

local function sellOne(a: any)
	if a.vl then
		confirmSell(a)
	else
		fire("SellAnimal", a.id, false)
	end
end

-- Mirrors Core/Sell.sellAllPlan for the confirmation text (the server decides the real sale).
local function sellAllPreview(all: { any }): (number, string)
	local carrying = player:GetAttribute("Carrying")
	local left: { [string]: number } = {}
	for _, a in all do
		left[a.n] = (left[a.n] or 0) + 1
	end
	local count, total = 0, "0"
	for _, a in all do -- AnimalsJson is sorted oldest first, like the server
		if not a.p and not a.fv and not a.vl and a.id ~= carrying and left[a.n] > 1 then
			left[a.n] -= 1
			count += 1
			total = BigNum.add(total, tostring(a.v or "0"))
		end
	end
	return count, total
end

local function sellAll()
	local count, total = sellAllPreview(animals())
	if count == 0 then
		Toast.show("Nothing to sell: favourites ♥, special animals and the last of each kind stay")
		return
	end
	ConfirmDialog.show(
		"Sell All?",
		("Sell %d animal%s for %s?\nFavourites ♥, special animals and the last of each kind stay."):format(count, if count == 1 then "" else "s", NumberFormat.cash(total)),
		"Sell All",
		Theme.Colors.Danger,
		function()
			fire("SellAll", true)
		end
	)
end

local function rebuild()
	if not gui.Enabled then
		return
	end
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local pen = player:GetAttribute("PenCount") or 0
	local cap = player:GetAttribute("Capacity") or 4
	counter.Text = ("🐾 %d/%d"):format(pen, cap)
	bagLine.Text = ("Bag %d/%d"):format(player:GetAttribute("BagCount") or 0, WildlifeConfig.BAG_MAX)
	local price = player:GetAttribute("CapacityPrice")
	local canBuy = typeof(price) == "string" and price ~= ""
	local label = upgradeButton:FindFirstChild("Label") :: TextLabel?
	if label then
		label.Text = if canBuy then ("+2 Pen  %s"):format(NumberFormat.cash(price :: string)) else "Pen maxed"
	end
	upgradeButton.Active = canBuy
	local all = animals()
	emptyText.Visible = #all == 0
	local first: GuiObject? = nil
	for i, a in all do
		local rarity = Theme.Rarity[a.g] or Theme.Rarity[1]
		local card = Instance.new("Frame")
		card.Name = "Card"
		card.LayoutOrder = if a.p then i else 1000 + i -- residents first
		card.Size = UDim2.new(1, -16, 0, 84)
		card.BackgroundColor3 = rarity
		Style.corner(card, 12)
		Style.outline(card, 4)
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(140, 140, 160))
		grad.Rotation = 90
		grad.Parent = card
		local name = Style.text(("%s%s"):format(a.n, if a.p then "  🏠" else ""), 26, card)
		name.Position = UDim2.fromOffset(14, 6)
		local traits = traitsOf(a)
		local info = Style.text(table.concat(traits, " · "), 18, card)
		info.Position = UDim2.fromOffset(14, 40)
		local rate = Style.text(NumberFormat.cashPerSecond(a.r), 20, card, Color3.fromHex("#7BE83A"))
		rate.Position = UDim2.fromOffset(14, 60)
		local action = Style.button(if a.p then "Store" else "Place", if a.p then Theme.Colors.Go else Color3.fromHex("#FFA51F"), 116, card)
		action.Position = UDim2.new(1, -68, 0.5, 0)
		action.Activated:Connect(function()
			fire(if a.p then "StoreAnimal" else "PlaceAnimal", a.id)
		end)
		if not a.p and not a.fv then -- residents earn and favourites stay: no Sell button
			local sell = Style.button("Sell " .. NumberFormat.cash(tostring(a.v or "0")), Theme.Colors.Danger, 124, card)
			sell.Position = UDim2.new(1, -196, 0.5, 0)
			sell.Activated:Connect(function()
				sellOne(a)
			end)
		end
		local heart = Style.button(if a.fv then "♥" else "♡", if a.fv then Color3.fromHex("#FF5C8A") else Color3.fromHex("#9A9A9A"), Theme.MinTouchTarget, card)
		heart.Position = UDim2.new(1, -296, 0.5, 0)
		heart.Activated:Connect(function()
			fire("SetFavorite", a.id, not a.fv)
		end)
		first = first or action
		card.Parent = list
	end
	if UserInputService.GamepadEnabled and first then
		Windows.select(first)
	end
end

-- SELL ALL with its confirmation (also used by the Bag full bar).
function BagPanel.sellAll()
	sellAll()
end

function BagPanel.toggle(open: boolean?)
	local want = if open == nil then not gui.Enabled else open
	if want then
		Windows.opening("Animals")
	end
	gui.Enabled = want
	if want then
		rebuild()
	else
		GuiService.SelectedObject = nil
	end
end

function BagPanel.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "MyAnimals"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 8
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local win = Kit.window("My Animals", "backpack", "magenta", Vector2.new(620, 620))
	win.frame.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = win.frame
	Scale.fitWindow(fit, Vector2.new(700, 700), 0.45, 1.15) -- safe-area aware (B5)
	win.close.Activated:Connect(function()
		BagPanel.toggle(false)
	end)
	-- green 🐾 pen counter pill in the header, left of the X
	local header = win.frame:FindFirstChild("Header")
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -90, 0.5, 0)
	pill.Size = UDim2.fromOffset(130, 46)
	pill.BackgroundColor3 = Color3.fromHex("#5BE03A")
	pill.ZIndex = 8
	Style.corner(pill, 23)
	Style.outline(pill, 4)
	counter = Style.text("🐾 0/4", 26, pill)
	counter.AnchorPoint = Vector2.new(0.5, 0.5)
	counter.Position = UDim2.fromScale(0.5, 0.5)
	counter.ZIndex = 9
	pill.Parent = header or win.frame
	local body = win.body
	bagLine = Style.text("", 18, body, Color3.fromHex("#BFC6D8"))
	bagLine.Position = UDim2.fromOffset(16, 8)
	upgradeButton = Style.button("+2 Pen", Color3.fromHex("#5BE03A"), 200, body)
	upgradeButton.AnchorPoint = Vector2.new(1, 0)
	upgradeButton.Position = UDim2.new(1, -14, 0, 6)
	upgradeButton.Activated:Connect(function()
		if remotes.UpgradeCapacity and upgradeButton.Active then
			remotes.UpgradeCapacity:FireServer()
		end
	end)
	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(10, 62)
	list.Size = UDim2.new(1, -20, 1, -156)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 8
	Style.list(list, false, 10, false).HorizontalAlignment = Enum.HorizontalAlignment.Center
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.Parent = list
	list.Parent = body
	emptyText = Style.text("No animals yet!\nCast your bait at an animal\nin the lane to catch some.", 30, body, Color3.fromHex("#D8DEEE"))
	emptyText.AnchorPoint = Vector2.new(0.5, 0.5)
	emptyText.Position = UDim2.fromScale(0.5, 0.4)
	emptyText.TextXAlignment = Enum.TextXAlignment.Center
	-- big orange PLACE BEST button
	local best = Kit.button("WideButton", "PLACE BEST", nil, "orange", Vector2.new(330, 78))
	best.frame.AnchorPoint = Vector2.new(0, 1)
	best.frame.Position = UDim2.new(0, 16, 1, -14)
	if best.label then
		best.label.Size = UDim2.new(0.95, 0, 0.7, 0)
		best.label.Position = UDim2.fromScale(0.5, 0.46)
	end
	best.frame.Parent = body
	best.hit.Activated:Connect(function()
		fire("PlaceBest")
	end)
	-- red SELL ALL button (C3): plain duplicates only, one confirmation
	local sellAllButton = Kit.button("WideButton", "SELL ALL", nil, "red", Vector2.new(230, 78))
	sellAllButton.frame.AnchorPoint = Vector2.new(1, 1)
	sellAllButton.frame.Position = UDim2.new(1, -16, 1, -14)
	if sellAllButton.label then
		sellAllButton.label.Size = UDim2.new(0.9, 0, 0.7, 0)
		sellAllButton.label.Position = UDim2.fromScale(0.5, 0.46)
	end
	sellAllButton.frame.Parent = body
	sellAllButton.hit.Activated:Connect(sellAll)
	gui.Parent = player:WaitForChild("PlayerGui")
	Windows.register("Animals", function()
		if gui.Enabled then
			BagPanel.toggle(false)
		end
	end)

	task.spawn(function()
		for _, name in { "PlaceAnimal", "StoreAnimal", "PlaceBest", "UpgradeCapacity", "SellAnimal", "SellAll", "SetFavorite", "HabitatResult" } do
			remotes[name] = Remotes.get(name) :: RemoteEvent
		end
		if remotes.HabitatResult then
			remotes.HabitatResult.OnClientEvent:Connect(function(_action, ok, reason, id)
				if _action == "sell" and reason == "confirm" then
					-- the server says this one is special: ask first
					for _, a in animals() do
						if a.id == id then
							confirmSell(a)
						end
					end
				elseif _action == "favorite" and ok then
					return
				elseif typeof(reason) == "string" then
					Toast.show(reason)
				elseif ok and _action == "best" then
					Toast.show("Your best animals are home!")
				elseif ok and _action == "capacity" then
					Toast.show(("Your pen now holds %d animals!"):format(player:GetAttribute("Capacity") or 0))
				end
			end)
		end
	end)
	for _, attr in { "AnimalsJson", "PenCount", "Capacity", "CapacityPrice", "BagCount" } do
		player:GetAttributeChangedSignal(attr):Connect(rebuild)
	end
	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape) then
			if not ConfirmDialog.blocking() then -- B closes the dialog first
				BagPanel.toggle(false)
			end
		end
	end)
	-- The plaza Sell Stall opens this window (C3).
	task.spawn(function()
		local world = Workspace:WaitForChild("World", 60)
		local plaza = world and world:WaitForChild("Plaza", 30)
		local stall = plaza and plaza:WaitForChild("sell_stall", 30)
		local stallCounter = stall and stall:WaitForChild("Counter", 10)
		if stallCounter and stallCounter:IsA("BasePart") then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Sell animals"
			prompt.ObjectText = "Sell Stall"
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
			prompt.MaxActivationDistance = 14
			prompt.RequiresLineOfSight = false
			prompt.Parent = stallCounter
			prompt.Triggered:Connect(function()
				BagPanel.toggle(true)
			end)
		end
	end)
end

return BagPanel
