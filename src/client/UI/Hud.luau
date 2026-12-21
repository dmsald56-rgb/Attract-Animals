--!strict
-- Hud: simulator HUD built from the UIverse kit templates (owner reference image, 2026-12-02,
-- D-035), adapted to this game's features (never the kit's own mechanics):
--   Top        wide pills: Platform (teleport to the casting platform) · Plot (go home)
--   Left       kit squares: Shop, Index, Luck, Advent, Visit (owner, 2026-12-02: a simple HUD like the reference)
--   Right      Pets (your animals: bag + pen), a paw kit square
--   Bottom-L   kit cash counter + income per second + Range (raised on touch screens)
--   Top-R      Settings gear
--   Bottom-C   tray: plant card (tap = plant on your first free bed), bait switch, equipped rod
--   Top        one-line hint, status line, TEST DATA badge
-- Reads Player attributes only (Cash, Range, IncomeRate, DataStatus, DataAdapter, PlotId, Hint,
-- BaitName, BaitIcon, BaitsUnlocked, EquippedBait, PlantToPlace, PlantToPlaceCount, BagCount,
-- PenCount, Capacity, RodName). Index and Settings open in Milestone C and say so.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local NumberFormat = require(Shared.Core.NumberFormat)
local Gear = require(Shared.Config.Catalog.Gear)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Kit = require(script.Parent.Kit)

local Hud = {}

local player = Players.LocalPlayer

local STATUS_TEXT: { [string]: string } = {
	loading = "Loading your habitat...",
	locked = "Your save is still open on another server. Please rejoin in a minute.",
	failed = "We couldn't load your save. Please rejoin.",
	newer = "Your save is from a newer version. Please rejoin.",
	corrupt = "There is a problem with your save. Please rejoin.",
	lost = "Your save was opened somewhere else. Progress here is no longer saved.",
}

local BAIT_ICON: { [string]: string } = {}
for _, b in Gear.bait do
	BAIT_ICON[b.id] = b.icon
end

local function stroked(text: string, size: number, color: Color3, parent: Instance, thickness: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Theme.Font
	l.TextSize = size
	l.TextColor3 = color
	l.Text = text
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.Size = UDim2.fromOffset(0, 0)
	local s = Instance.new("UIStroke")
	s.Name = "UIStroke"
	s.Thickness = thickness or 3
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.Parent = l
	l.Parent = parent
	return l
end

-- Emoji icon inside a kit button (for things the kit sheet has no icon for, e.g. plants).
local function emojiIcon(button: Kit.Button, emoji: string): TextLabel
	if button.icon then
		button.icon.Visible = false
	end
	local t = Instance.new("TextLabel")
	t.Name = "Emoji"
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.4)
	t.Size = UDim2.fromScale(0.66, 0.66)
	t.TextScaled = true
	t.Text = emoji
	t.ZIndex = 5
	t.Parent = button.frame
	return t
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function rescale()
		local camera = Workspace.CurrentCamera
		if camera then
			local v = camera.ViewportSize
			scale.Scale = math.clamp(math.min(v.X / 1150, v.Y / 680), 0.55, 1.2)
		end
	end
	rescale()
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(rescale)
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	local remotes: { [string]: RemoteEvent } = {}
	task.spawn(function()
		for _, name in { "ReturnToPlot", "GoToPlatform", "PlantCrop", "EquipBait" } do
			remotes[name] = Remotes.get(name) :: RemoteEvent
		end
	end)
	local function fire(name: string, ...: any)
		local r = remotes[name]
		if r then
			r:FireServer(...)
		end
	end
	local function openShop()
		require(script.Parent.RodShopPanel).toggle()
	end
	local function openBag()
		require(script.Parent.BagPanel).toggle()
	end

	-- Top pills ------------------------------------------------------------------------------
	local top = Instance.new("Frame")
	top.Name = "TopPills"
	top.BackgroundTransparency = 1
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 8)
	top.Size = UDim2.fromOffset(310, 52)
	local topList = Instance.new("UIListLayout")
	topList.FillDirection = Enum.FillDirection.Horizontal
	topList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	topList.VerticalAlignment = Enum.VerticalAlignment.Center
	topList.Padding = UDim.new(0, 12)
	topList.SortOrder = Enum.SortOrder.LayoutOrder
	topList.Parent = top
	top.Parent = gui
	local pills = {
		{ "Platform", "teleport", "green", function()
			fire("GoToPlatform")
		end },
		{ "Plot", "home", "orange", function()
			fire("ReturnToPlot")
		end },
	}
	for i, spec in pills do
		local b = Kit.button("WideButton", spec[1], spec[2], spec[3], Vector2.new(140, 48))
		b.frame.LayoutOrder = i
		if b.icon then
			b.icon.Size = UDim2.fromOffset(34, 34)
			b.icon.Position = UDim2.new(0, 24, 0.46, 0)
		end
		if b.label then
			b.label.Size = UDim2.new(1, -46, 0.62, 0)
			b.label.Position = UDim2.new(0.5, 18, 0.46, 0)
		end
		b.frame.Parent = top
		b.hit.Activated:Connect(spec[4])
	end

	-- Left grid --------------------------------------------------------------------------------
	local grid = Instance.new("Frame")
	grid.Name = "LeftMenu"
	grid.BackgroundTransparency = 1
	grid.AnchorPoint = Vector2.new(0, 0.5)
	grid.Position = UDim2.new(0, 12, 0.42, 0)
	grid.Size = UDim2.fromOffset(88, 488) -- resized by layoutRail
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(88, 88)
	gl.CellPadding = UDim2.fromOffset(12, 12)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = grid
	grid.Parent = gui
	local function gridButton(order: number, text: string, icon: string, color: string, onClick: () -> ()): Kit.Button
		local b = Kit.button("Button", text, icon, color, Vector2.new(88, 88))
		b.frame.AnchorPoint = Vector2.zero
		b.frame.LayoutOrder = order
		b.frame.Parent = grid
		b.hit.Activated:Connect(onClick)
		return b
	end
	gridButton(1, "Shop", "gift", "orange", openShop)
	local indexBtn = gridButton(2, "Index", "book", "blue", function()
		require(script.Parent.IndexPanel).toggle()
	end)
	-- red "!" when an Index area reward is waiting (D-062) or a species is NEW (D-064)
	local indexAlert = Kit.badge(indexBtn.frame)
	local function indexRefresh()
		local ready = player:GetAttribute("IndexReady")
		local fresh = player:GetAttribute("IndexNew")
		indexAlert.Visible = (typeof(ready) == "number" and ready > 0) or (typeof(fresh) == "number" and fresh > 0)
	end
	player:GetAttributeChangedSignal("IndexReady"):Connect(indexRefresh)
	player:GetAttributeChangedSignal("IndexNew"):Connect(indexRefresh)
	indexRefresh()
	gridButton(3, "Luck", "star", "magenta", function()
		require(script.Parent.ChancesPanel).toggle()
	end)
	-- Christmas Advent Calendar: red "!" when today's door is ready
	local advent = gridButton(4, "Advent", "calendar", "red", function()
		require(script.Parent.AdventPanel).toggle()
	end)
	local adventAlert = Kit.badge(advent.frame)
	local function adventRefresh()
		adventAlert.Visible = player:GetAttribute("AdventReady") == true
		advent.frame.Visible = player:GetAttribute("AdventActive") ~= false
	end
	player:GetAttributeChangedSignal("AdventReady"):Connect(adventRefresh)
	player:GetAttributeChangedSignal("AdventActive"):Connect(adventRefresh)
	adventRefresh()
	-- B5: visit other players' habitats
	gridButton(5, "Visit", "home", "blue", function()
		require(script.Parent.VisitPanel).toggle()
	end)
	-- Background music on / off (only shown once a track has been uploaded).
	local Music = require(script.Parent.Parent.Audio.MusicController)
	local musicBtn: Kit.Button
	musicBtn = gridButton(6, "Music", nil, "green", function()
		local nowMuted = Music.toggle()
		if musicBtn.label then
			musicBtn.label.Text = if nowMuted then "Muted" else "Music"
		end
	end)
	musicBtn.frame.Visible = Music.hasMusic()
	-- Phone pass (B5): the rail is one column; when the buttons would not fit between the top pills
	-- and the tray (short landscape phones), it becomes two columns.
	local function layoutRail()
		local shown = 0
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				shown += 1
			end
		end
		local camera = Workspace.CurrentCamera
		local usable = if camera then (camera.ViewportSize.Y / math.max(scale.Scale, 0.01)) * 0.62 else 1000
		local columns = if shown * 100 - 12 > usable then 2 else 1
		local rows = math.ceil(shown / columns)
		grid.Size = UDim2.fromOffset(columns * 100 - 12, rows * 100 - 12)
	end
	layoutRail()
	scale:GetPropertyChangedSignal("Scale"):Connect(layoutRail)
	advent.frame:GetPropertyChangedSignal("Visible"):Connect(layoutRail)
	-- Right: Pets (the bag + pen window), paw icon
	local bagBtn = Kit.button("Button", "Pets", nil, "purple", Vector2.new(88, 88))
	bagBtn.frame.AnchorPoint = Vector2.new(1, 0.5)
	bagBtn.frame.Position = UDim2.new(1, -12, 0.42, 0)
	bagBtn.frame.Parent = gui
	bagBtn.hit.Activated:Connect(openBag)
	emojiIcon(bagBtn, "🐾")
	local bagAlert = Kit.badge(bagBtn.frame)

	-- Bottom-left: cash counter, income, Range --------------------------------------------------
	local money = Instance.new("Frame")
	money.Name = "Money"
	money.BackgroundTransparency = 1
	money.AnchorPoint = Vector2.new(0, 1)
	money.Position = UDim2.new(0, 14, 1, if UserInputService.TouchEnabled then -190 else -12)
	money.Size = UDim2.fromOffset(300, 120)
	money.Parent = gui
	local counter = Kit.cashCounter()
	counter.AnchorPoint = Vector2.new(0, 1)
	counter.Position = UDim2.new(0, 0, 1, -56)
	counter.Parent = money
	-- lihfolk-ignore: findfirstchild-chain (nil-checked in refresh)
	local amount = counter:FindFirstChild("Amount") :: TextLabel?
	local incomeText = stroked("+$0/s", 22, Color3.fromHex("#FFE14D"), money, 2.5)
	incomeText.Position = UDim2.new(0, 68, 1, -54)
	-- Range with the Settings gear beside it
	local rangeRow = Instance.new("Frame")
	rangeRow.Name = "RangeRow"
	rangeRow.BackgroundTransparency = 1
	rangeRow.AnchorPoint = Vector2.new(0, 1)
	rangeRow.Position = UDim2.new(0, 6, 1, 4)
	rangeRow.AutomaticSize = Enum.AutomaticSize.X
	rangeRow.Size = UDim2.fromOffset(0, 54)
	local rowList = Instance.new("UIListLayout")
	rowList.FillDirection = Enum.FillDirection.Horizontal
	rowList.VerticalAlignment = Enum.VerticalAlignment.Center
	rowList.Padding = UDim.new(0, 10)
	rowList.SortOrder = Enum.SortOrder.LayoutOrder
	rowList.Parent = rangeRow
	rangeRow.Parent = money
	local rangeText = stroked("🎯 0 Range", 26, Color3.fromHex("#BFE4FF"), rangeRow, 3)
	rangeText.LayoutOrder = 1
	-- Settings: small gear at the top right (owner, 2026-12-02), (the gui already sits inside the core UI safe area)
	local gear = Kit.button("SmallButton", "Settings", "gear", "grey") -- 52 px, icon only
	gear.frame.AnchorPoint = Vector2.new(1, 0)
	gear.frame.Position = UDim2.new(1, -12, 0, 8)
	if gear.label then
		gear.label.Visible = false
	end
	gear.frame.Parent = gui
	gear.hit.Activated:Connect(function()
		Toast.show("Settings open in a coming update")
	end)

	-- Bottom-centre tray -------------------------------------------------------------------------
	local tray = Instance.new("Frame")
	tray.Name = "Tray"
	tray.BackgroundTransparency = 1
	tray.AnchorPoint = Vector2.new(0.5, 1)
	tray.Position = UDim2.new(0.5, 0, 1, -10)
	tray.AutomaticSize = Enum.AutomaticSize.XY
	tray.Size = UDim2.fromOffset(0, 0)
	local trayList = Instance.new("UIListLayout")
	trayList.FillDirection = Enum.FillDirection.Horizontal
	trayList.VerticalAlignment = Enum.VerticalAlignment.Center
	trayList.Padding = UDim.new(0, 14)
	trayList.SortOrder = Enum.SortOrder.LayoutOrder
	trayList.Parent = tray
	tray.Parent = gui
	local plant = Kit.button("Button", "Plant", nil, "orange", Vector2.new(84, 84))
	plant.frame.AnchorPoint = Vector2.zero
	plant.frame.LayoutOrder = 1
	plant.frame.Parent = tray
	local plantEmoji = emojiIcon(plant, "🥕")
	local plantAlert = Kit.badge(plant.frame)
	local plantCount = stroked("x1", 20, Color3.new(1, 1, 1), plant.frame, 2.5)
	plantCount.Position = UDim2.fromOffset(5, 2)
	plantCount.ZIndex = 24
	plant.hit.Activated:Connect(function()
		fire("PlantCrop", 0) -- server picks your first free bed
	end)
	local baitButton = Instance.new("TextButton")
	baitButton.Name = "BaitSwitch"
	baitButton.BackgroundTransparency = 1
	baitButton.AutomaticSize = Enum.AutomaticSize.XY
	baitButton.Size = UDim2.fromOffset(0, Theme.MinTouchTarget)
	baitButton.Text = ""
	baitButton.LayoutOrder = 2
	baitButton.Parent = tray
	local baitText = stroked("", 26, Color3.new(1, 1, 1), baitButton, 3)
	baitText.AnchorPoint = Vector2.new(0, 0.5)
	baitText.Position = UDim2.fromScale(0, 0.5)
	baitButton.Activated:Connect(function()
		local raw = player:GetAttribute("BaitsUnlocked")
		local current = player:GetAttribute("EquippedBait")
		if typeof(raw) ~= "string" then
			return
		end
		local ids = string.split(raw, ",")
		if #ids < 2 then
			Toast.show("Buy and plant another plant in the Shop to get a new bait")
			return
		end
		local nextId = ids[1]
		for i, id in ids do
			if id == current then
				nextId = ids[(i % #ids) + 1]
			end
		end
		fire("EquipBait", nextId)
	end)
	local rodText = stroked("", 26, Color3.fromHex("#FFE14D"), tray, 3)
	rodText.LayoutOrder = 3

	-- Top line: hint, status, badge -----------------------------------------------------------
	local hint = stroked("", 28, Color3.new(1, 1, 1), gui, 3.7)
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.new(0.5, 0, 0, 70)
	hint.AutomaticSize = Enum.AutomaticSize.Y
	hint.Size = UDim2.new(0.55, 0, 0, 0)
	hint.TextWrapped = true
	local status = stroked("", 20, Color3.fromHex("#FFE14D"), gui, 2.5)
	status.AnchorPoint = Vector2.new(0.5, 0)
	status.Position = UDim2.new(0.5, 0, 0, 118)
	status.AutomaticSize = Enum.AutomaticSize.Y
	status.Size = UDim2.new(0.55, 0, 0, 0)
	status.TextWrapped = true
	local badge = stroked("NOT SAVING - test data", 16, Color3.fromHex("#FF8A1F"), gui, 2)
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.new(1, -74, 0, 10)

	local function refresh()
		local cash = player:GetAttribute("Cash")
		if amount then
			amount.Text = if typeof(cash) == "string" then NumberFormat.cash(cash) else "$0"
		end
		local rate = player:GetAttribute("IncomeRate")
		incomeText.Text = "+" .. NumberFormat.cashPerSecond(if typeof(rate) == "string" then rate else "0")
		local range = player:GetAttribute("Range")
		rangeText.Text = "🎯 " .. (if typeof(range) == "string" then NumberFormat.short(range) else "0") .. " Range"
		badge.Visible = player:GetAttribute("DataAdapter") == "memory"

		local dataStatus = player:GetAttribute("DataStatus")
		local text = if typeof(dataStatus) == "string" then STATUS_TEXT[dataStatus] else nil
		if not text and dataStatus == "ready" and player:GetAttribute("PlotId") == nil then
			text = "All plots are taken right now - you're visiting. Explore the lane!"
		end
		status.Text = text or ""
		status.Visible = text ~= nil

		local hintText = player:GetAttribute("Hint")
		hint.Text = if typeof(hintText) == "string" then hintText else ""
		hint.Visible = hint.Text ~= ""

		local toPlace = player:GetAttribute("PlantToPlace")
		local count = player:GetAttribute("PlantToPlaceCount")
		plant.frame.Visible = typeof(toPlace) == "string"
		plantAlert.Visible = plant.frame.Visible
		plantCount.Text = "x" .. tostring(if typeof(count) == "number" then count else 1)
		if typeof(toPlace) == "string" then
			plantEmoji.Text = BAIT_ICON[toPlace] or "🌱"
		end

		local baitName = player:GetAttribute("BaitName")
		local baitIcon = player:GetAttribute("BaitIcon")
		local unlockedRaw = player:GetAttribute("BaitsUnlocked")
		local choice = typeof(unlockedRaw) == "string" and string.find(unlockedRaw, ",", 1, true) ~= nil
		baitText.Text = if typeof(baitName) == "string"
			then ("%s %s bait%s"):format(if typeof(baitIcon) == "string" then baitIcon else "🥕", baitName, if choice then "  ▸" else "")
			else ""
		baitButton.Visible = baitText.Text ~= ""
		local rodName = player:GetAttribute("RodName")
		rodText.Text = if typeof(rodName) == "string" then "🎣 " .. rodName else ""
		rodText.Visible = rodText.Text ~= ""

		local bagCount = player:GetAttribute("BagCount")
		local pen = player:GetAttribute("PenCount")
		local cap = player:GetAttribute("Capacity")
		bagAlert.Visible = typeof(bagCount) == "number" and bagCount > 0 and typeof(pen) == "number" and typeof(cap) == "number" and pen < cap
	end
	for _, attribute in {
		"Cash",
		"Range",
		"IncomeRate",
		"DataStatus",
		"DataAdapter",
		"PlotId",
		"Hint",
		"BaitName",
		"BaitIcon",
		"BaitsUnlocked",
		"EquippedBait",
		"PlantToPlace",
		"PlantToPlaceCount",
		"BagCount",
		"PenCount",
		"Capacity",
		"RodName",
	} do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()

	gui.Parent = player:WaitForChild("PlayerGui")
	print("[Hud] built from the UIverse kit templates")
end

return Hud
