--!strict
-- IndexPanel: the Animal Index (V6 §9 "Index", owner screenshot layout, D-039; C4 upgrade D-064).
-- Kit window with a magenta header:
--   * a scrolling row of 15 area tabs ("Meadow 3/12"; 🔒 + Range when you can't cast there yet,
--     🎁 when its reward waits, ✓ when complete, a red dot for NEW species). LB / RB switch areas.
--   * the area card with its completion %, a 4 × 3 grid of its 12 species ("???" until
--     discovered, coloured by bait tier, NEW sticker on fresh discoveries, ×n catches)
--   * a progress bar with the area reward button (D-062: grey preview, gold CLAIM!, green ✓)
--   * a detail panel: 3D preview (black silhouette while undiscovered), facts, and for each species
--     the 7 sizes and 4 mutations found (lit) with the best catch and its collection label. Tap a
--     row to see your odds of the missing ones with your current rod (Core/Traits average of
--     your dice). Undiscovered species show a clue (Config/IndexClues); species not in the lane
--     yet say so.
--   * "Discovered n/180 · Variants n/1,980".
-- Opening an area sends IndexViewed(biomeId) when it has NEW species; their stickers stay until
-- the window closes. Data: Player attributes IndexList, IndexLogJson, IndexClaimed, Range, RodTier.
-- X, B or Esc closes.

local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local NumberFormat = require(Shared.Core.NumberFormat)
local BigNum = require(Shared.Core.BigNum)
local Dice = require(Shared.Core.Dice)
local TraitsModule = require(Shared.Core.Traits)
local RangeCurve = require(Shared.Core.RangeCurve)
local IndexRewards = require(Shared.Core.IndexRewards)
local IndexRewardsConfig = require(Shared.Config.IndexRewards)
local IndexClues = require(Shared.Config.IndexClues)
local QualityConfig = require(Shared.Config.Quality)
local Economy = require(Shared.Config.Economy)
local Remotes = require(Shared.Net.Remotes)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Species = require(Shared.Config.Catalog.Species)
local Gear = require(Shared.Config.Catalog.Gear)
local WorldConfig = require(Shared.Config.World)
local VoxelRegistry = require(Shared.Voxel.Registry)
local ModelBuild = require(Shared.Voxel.ModelBuild)
local WildModels = require(Shared.WildModels)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)
local Kit = require(script.Parent.Kit)
local Windows = require(script.Parent.Windows)
local Toast = require(script.Parent.Toast)

local IndexPanel = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local band = 1
local selected: string? = nil
local biomeCard: Frame
local biomeCardText: TextLabel
local grid: Frame
local progressFill: Frame
local progressText: TextLabel
local totalText: TextLabel
local detailName: TextLabel
local detailInfo: TextLabel
local sizeRow: TextButton
local flagRow: TextButton
local bestText: TextLabel
local oddsText: TextLabel
local viewport: ViewportFrame
local world: WorldModel
local spin: RBXScriptConnection? = nil
local rewardButton: TextButton
local rewardPulse: UIScale
local rewardState = "open"
local tabs: { TextButton } = {}
local tabStrip: ScrollingFrame
local sessionNew: { [string]: boolean } = {} -- NEW stickers shown until the window closes

local rewards = IndexRewards.new({ BigNum = BigNum, Species = Species.list, Biomes = Biomes.list, Rods = Gear.rods, Config = IndexRewardsConfig })
local range = RangeCurve.new({ BigNum = BigNum, Biomes = Biomes, Gear = Gear, Economy = Economy })
local traits = TraitsModule.new(QualityConfig :: any)
local VARIANTS = #QualityConfig.SIZES + #QualityConfig.FLAGS

local SIZE_SHORT = { normal = "N", big = "B", large = "L", huge = "H", massive = "M", gigantic = "G", colossal = "C" }
local FLAG_COLOR: { [string]: Color3 } = {
	silver = Color3.fromHex("#D4DCE6"),
	gold = Color3.fromHex("#FFC21A"),
	ruby = Color3.fromHex("#E0115F"),
	rainbow = Color3.fromHex("#B44DFF"),
}
local SIZE_NAME: { [string]: string } = {}
for _, s in QualityConfig.SIZES do
	SIZE_NAME[s.id] = s.name
end
local FLAG_NAME: { [string]: string } = {}
for _, f in QualityConfig.FLAGS do
	FLAG_NAME[f.id] = f.name
end
local DIM = Color3.fromRGB(42, 46, 64)

-- Data -----------------------------------------------------------------------------------------

local function idSet(attr: string): { [string]: boolean }
	local out = {}
	local raw = player:GetAttribute(attr)
	if typeof(raw) == "string" then
		for id in string.gmatch(raw, "[%w_]+") do
			out[id] = true
		end
	end
	return out
end

local logCache: { [string]: any } = {}
local function decodeLog()
	local raw = player:GetAttribute("IndexLogJson")
	logCache = {}
	if typeof(raw) == "string" then
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and typeof(decoded) == "table" then
			logCache = decoded
		end
	end
end

local function entryOf(speciesId: string): any?
	return logCache[speciesId]
end

local function listHas(list: any, id: string): boolean
	return typeof(list) == "table" and table.find(list, id) ~= nil
end

local function highestBand(): number
	local r = player:GetAttribute("Range")
	return if typeof(r) == "string" then range.bandFor(r) else 1
end

local function speciesOf(b: number): { any }
	local biome = Biomes.list[b]
	local out = {}
	for _, s in Species.list do
		if s.biome == biome.id then
			table.insert(out, s)
		end
	end
	table.sort(out, function(x, y)
		return x.index < y.index
	end)
	return out
end

-- Can this species be met in the lane today? (tuned and has a voxel model: WildlifeService rule)
local function inLane(s: any): boolean
	return s.baseCash ~= nil and VoxelRegistry[s.id] ~= nil
end

local function isNew(speciesId: string): boolean
	local e = entryOf(speciesId)
	return sessionNew[speciesId] == true or (e ~= nil and e.nw == true)
end

local function cardColor(s: any): Color3
	-- harder to get (higher bait tier) → rarer colour; untuned species grey
	if not s.baitTier then
		return Theme.Rarity[1]
	end
	return Theme.Rarity[math.clamp(s.baitTier, 1, #Theme.Rarity)]
end

local function rewardText(biomeId: string): string
	local r = rewards.rewardFor(biomeId)
	if not r then
		return "🎁"
	end
	local text = "🎁 " .. NumberFormat.cash(r.cash)
	if r.lucky > 0 then
		text ..= (" +%d🍀"):format(r.lucky)
	end
	return text
end

-- Odds with the player's current rod (average over its dice), cached per rod tier.
local oddsCache: { [number]: any } = {}
local function rodChances(): (any, number)
	local t = player:GetAttribute("RodTier")
	local tier = if typeof(t) == "number" then math.clamp(math.floor(t), 1, Dice.MAX_TIER) else 1
	if not oddsCache[tier] then
		oddsCache[tier] = traits.average(Dice.valueLists(tier))
	end
	return oddsCache[tier], tier
end

local function oneIn(p: number): string
	if p <= 0 then
		return "never"
	end
	local n = math.max(1, math.floor(1 / p + 0.5))
	return "1 in " .. (if n < 10000 then tostring(n) else NumberFormat.short(tostring(n)))
end

-- Preview -----------------------------------------------------------------------------------

local function showPreview(s: any, known: boolean)
	world:ClearAllChildren()
	if spin then
		spin:Disconnect()
		spin = nil
	end
	local model: Model
	local voxel = VoxelRegistry[s.id]
	if voxel then
		model = ModelBuild(voxel.data, CFrame.new(), s.id)
		local e = model:GetExtentsSize()
		model:ScaleTo(4.6 / math.max(e.Y, 0.1))
	else
		local m, h = WildModels.build(s.id)
		model = m
		model:ScaleTo(4.6 / math.max(h, 0.1))
	end
	if not known then -- black silhouette
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = Color3.new(0.05, 0.05, 0.07)
				p.Material = Enum.Material.SmoothPlastic
				p.TopSurface = Enum.SurfaceType.Smooth
			end
		end
	end
	model.Parent = world
	local root = model.PrimaryPart
	local angle = 0
	spin = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 0.8
		local cf = CFrame.Angles(0, angle, 0)
		if root then
			root.CFrame = cf
		else
			model:PivotTo(cf)
		end
	end)
end

-- Detail panel --------------------------------------------------------------------------------

local function paintRows(e: any?)
	local sizeHolder = sizeRow:FindFirstChild("Pips")
	for _, s in QualityConfig.SIZES do
		local pip = sizeHolder and sizeHolder:FindFirstChild("Size_" .. s.id)
		if pip and pip:IsA("Frame") then
			local found = e ~= nil and listHas(e.s, s.id)
			pip.BackgroundColor3 = if found then Color3.fromHex("#5BE03A") else DIM
		end
	end
	local flagHolder = flagRow:FindFirstChild("Pips")
	for _, f in QualityConfig.FLAGS do
		local gem = flagHolder and flagHolder:FindFirstChild("Flag_" .. f.id)
		if gem and gem:IsA("Frame") then
			local found = e ~= nil and listHas(e.f, f.id)
			gem.BackgroundColor3 = if found then FLAG_COLOR[f.id] or Color3.new(1, 1, 1) else DIM
		end
	end
end

local function badgeName(o: number): string
	for _, badge in QualityConfig.VARIANT_BADGES do
		if o >= badge.atMost then
			return badge.name
		end
	end
	return QualityConfig.VARIANT_DEFAULT
end

local function selectSpecies(s: any, known: boolean)
	selected = s.id
	oddsText.Text = ""
	detailName.Text = if known then s.name else "???"
	detailName.TextColor3 = if known then cardColor(s) else Color3.new(1, 1, 1)
	local biome = Biomes.byId[s.biome]
	local e = entryOf(s.id)
	local lines = {}
	local catchable = inLane(s)
	if known then
		if s.baseCash then
			table.insert(lines, ("%s base income · caught ×%d"):format(NumberFormat.cashPerSecond(tostring(s.baseCash)), if e then e.n else 0))
		end
	elseif catchable then
		local clue = IndexClues[s.id]
		if clue then
			table.insert(lines, "💡 " .. clue)
		end
	end
	if catchable then
		local bait = Gear.bait[s.baitTier]
		table.insert(lines, ("%s · needs %s %s bait"):format(QualityConfig.GRADES[s.rarity] or "Common", bait.icon or "", bait.name))
		table.insert(lines, if biome.band > 1 then ("%s · %s Range"):format(biome.name, NumberFormat.short(biome.entry)) else biome.name)
	else
		table.insert(lines, "Not in the lane yet: coming in a later update")
		table.insert(lines, biome.name)
	end
	detailInfo.Text = table.concat(lines, "\n")
	sizeRow.Visible = catchable or e ~= nil
	flagRow.Visible = sizeRow.Visible
	paintRows(e)
	if e and typeof(e.b) == "table" and typeof(e.b.o) == "number" then
		local flag = if e.b.f then (FLAG_NAME[e.b.f] or e.b.f) .. " " else ""
		local size = if e.b.sz ~= "normal" then (SIZE_NAME[e.b.sz] or e.b.sz) .. " " else ""
		local o = e.b.o
		bestText.Text = ("Best: %s%s%s · %s (1 in %s)"):format(flag, size, s.name, badgeName(o), if o < 10000 then tostring(o) else NumberFormat.short(tostring(o)))
	else
		bestText.Text = if sizeRow.Visible then "Not caught yet" else ""
	end
	showPreview(s, known)
end

-- Odds of the sizes (or mutations) this species is still missing, with the current rod.
local function showOdds(kind: string)
	local id = selected
	if not id then
		return
	end
	local s = Species.byId[id]
	local e = entryOf(id)
	local chances, tier = rodChances()
	local parts = {}
	if kind == "size" then
		for i, sz in QualityConfig.SIZES do
			if not (e and listHas(e.s, sz.id)) then
				table.insert(parts, ("%s %s"):format(sz.name, oneIn(chances.sizes[i])))
			end
		end
	else
		for i, f in QualityConfig.FLAGS do
			if not (e and listHas(e.f, f.id)) then
				table.insert(parts, ("%s %s"):format(f.name, oneIn(chances.flags[i])))
			end
		end
	end
	if #parts == 0 then
		oddsText.Text = ("All %s found for %s!"):format(if kind == "size" then "sizes" else "mutations", s.name)
	else
		oddsText.Text = ("🎲 %s: %s"):format(Gear.rods[tier].name, table.concat(parts, " · "))
	end
end

-- Tabs ------------------------------------------------------------------------------------------

local function refreshTabs(found: { [string]: boolean }, claimed: { [string]: boolean })
	local top = highestBand()
	for b, tab in tabs do
		local biome = Biomes.list[b]
		local list = speciesOf(b)
		local have, anyNew = 0, false
		for _, s in list do
			if found[s.id] then
				have += 1
			end
			if isNew(s.id) then
				anyNew = true
			end
		end
		local st = rewards.state({ index = found, indexClaimed = claimed }, biome.id)
		local text: string
		if b > top then
			text = ("🔒 %s\n%s Range"):format(biome.name, NumberFormat.short(biome.entry))
		else
			local mark = if st == "ready" then "🎁 " elseif st == "claimed" or have == #list then "✓ " else ""
			text = ("%s%s\n%d/%d"):format(mark, biome.name, have, #list)
		end
		Style.setButtonText(tab, text)
		tab.BackgroundColor3 = if b == band then Color3.fromHex("#E25AFF") elseif b > top then Color3.fromHex("#5A5E70") else Color3.fromHex("#8E44C8")
		local stroke = tab:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = if b == band then 4 else 2
			stroke.Color = if b == band then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		end
		local dot = tab:FindFirstChild("NewDot")
		if dot and dot:IsA("Frame") then
			dot.Visible = anyNew
		end
	end
end

-- Rebuild ---------------------------------------------------------------------------------------

local function rebuild()
	if not gui.Enabled then
		return
	end
	local found = idSet("IndexList")
	local claimed = idSet("IndexClaimed")
	local biome = Biomes.list[band]
	local th = WorldConfig.BAND_THEMES[band]
	for _, c in grid:GetChildren() do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	local list = speciesOf(band)
	local have = 0
	for i, s in list do
		local known = found[s.id] == true
		if known then
			have += 1
		end
		local b = Instance.new("TextButton")
		b.Name = s.id
		b.LayoutOrder = i
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundColor3 = cardColor(s)
		Style.corner(b, 12)
		Style.outline(b, if selected == s.id then 5 else 3)
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke and selected == s.id then
			stroke.Color = Color3.new(1, 1, 1)
		end
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 190))
		grad.Rotation = 90
		grad.Parent = b
		local name = Style.text(if known then s.name else "???", 20, b)
		name.AnchorPoint = Vector2.new(0.5, 0)
		name.Position = UDim2.new(0.5, 0, 0, 8)
		local e = entryOf(s.id)
		local bottom = if known and e then ("×%d"):format(e.n) elseif s.baitTier then (Gear.bait[s.baitTier].icon .. " Tier " .. s.baitTier) else "—"
		local tier = Style.text(bottom, 14, b)
		tier.AnchorPoint = Vector2.new(0.5, 1)
		tier.Position = UDim2.new(0.5, 0, 1, -6)
		if known and isNew(s.id) then
			local sticker = Style.badge("NEW", Theme.Colors.Danger, b)
			sticker.AnchorPoint = Vector2.new(1, 0)
			sticker.Position = UDim2.new(1, 6, 0, -6)
			sticker.Rotation = 8
			sticker.ZIndex = 4
		end
		b.Activated:Connect(function()
			selectSpecies(s, known)
			rebuild()
		end)
		b.Parent = grid
	end
	local frac = have / math.max(#list, 1)
	biomeCard.BackgroundColor3 = Color3.fromHex(th.floor[1])
	biomeCardText.Text = ("%s\n\n(%d%%)"):format(biome.name, math.floor(frac * 100))
	progressFill.Size = UDim2.fromScale(frac, 1)
	progressText.Text = ("%d/%d"):format(have, #list)
	local total = 0
	for _ in found do
		total += 1
	end
	local variants = 0
	for _, e in logCache do
		variants += (if typeof(e.s) == "table" then #e.s else 0) + (if typeof(e.f) == "table" then #e.f else 0)
	end
	totalText.Text = ("Discovered: %d/%d   ·   Variants: %d/%s"):format(total, #Species.list, variants, NumberFormat.short(tostring(#Species.list * VARIANTS)))
	-- area reward button (the client mirrors the server's rule for display only)
	rewardState = rewards.state({ index = found, indexClaimed = claimed }, biome.id)
	if rewardState == "claimed" then
		Style.setButtonText(rewardButton, "✓ Claimed")
		rewardButton.BackgroundColor3 = Theme.Colors.Good
	elseif rewardState == "ready" then
		Style.setButtonText(rewardButton, "CLAIM! " .. rewardText(biome.id))
		rewardButton.BackgroundColor3 = Color3.fromHex("#FFC21A")
	else
		Style.setButtonText(rewardButton, rewardText(biome.id))
		rewardButton.BackgroundColor3 = Color3.fromHex("#8A8FA3")
	end
	refreshTabs(found, claimed)
	local current = selected
	if not current or Species.byId[current].biome ~= biome.id then
		selectSpecies(list[1], found[list[1].id] == true)
	end
end

-- Switches to an area; clears its NEW stickers on the server (they stay visible until close).
local function openArea(b: number)
	band = math.clamp(b, 1, #Biomes.list)
	selected = nil
	local biome = Biomes.list[band]
	local any = false
	for _, s in speciesOf(band) do
		local e = entryOf(s.id)
		if e and e.nw then
			sessionNew[s.id] = true
			any = true
		end
	end
	if any then
		task.spawn(function()
			local remote = Remotes.get("IndexViewed") :: RemoteEvent?
			if remote then
				remote:FireServer(biome.id)
			end
		end)
	end
	rebuild()
	local tab = tabs[band]
	if tab then -- keep the active tab in view
		local x = tab.AbsolutePosition.X - tabStrip.AbsolutePosition.X + tabStrip.CanvasPosition.X
		tabStrip.CanvasPosition = Vector2.new(math.max(0, x - tabStrip.AbsoluteSize.X / 2 + tab.AbsoluteSize.X / 2), 0)
	end
end

function IndexPanel.toggle(open: boolean?)
	local want = if open == nil then not gui.Enabled else open
	if want then
		Windows.opening("Index")
	end
	gui.Enabled = want
	if want then
		decodeLog()
		-- open on the first area with NEW species, else the farthest area you can cast into
		local start = math.clamp(highestBand(), 1, #Biomes.list)
		for b = 1, #Biomes.list do
			local fresh = false
			for _, s in speciesOf(b) do
				local e = entryOf(s.id)
				if e and e.nw then
					fresh = true
				end
			end
			if fresh then
				start = b
				break
			end
		end
		openArea(start)
	else
		GuiService.SelectedObject = nil
		table.clear(sessionNew)
		if spin then
			spin:Disconnect()
			spin = nil
		end
	end
end

local function panel(parent: Instance, pos: UDim2, size: UDim2): Frame
	local f = Instance.new("Frame")
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = Color3.fromRGB(22, 24, 36)
	f.BackgroundTransparency = 0.15
	Style.corner(f, 14)
	Style.outline(f, 3)
	f.Parent = parent
	return f
end

-- A full-width row (the whole row is the ≥ 44 px touch target) holding small pips on the right.
local function pipRow(name: string, parent: Instance, y: number, title: string): (TextButton, Frame)
	local row = Instance.new("TextButton")
	row.Name = name
	row.Text = ""
	row.AutoButtonColor = true
	row.Position = UDim2.fromOffset(12, y)
	row.Size = UDim2.new(1, -24, 0, 44)
	row.BackgroundColor3 = Color3.fromRGB(34, 38, 54)
	Style.corner(row, 10)
	local label = Style.text(title, 15, row, Color3.fromHex("#BFC6D8"))
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.new(0, 8, 0.5, 0)
	local holder = Instance.new("Frame")
	holder.Name = "Pips"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0.5)
	holder.Position = UDim2.new(1, -6, 0.5, 0)
	holder.Size = UDim2.new(1, -86, 0, 30)
	local layout = Style.list(holder, true, 4, false)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	holder.Parent = row
	row.Parent = parent
	return row, holder
end

function IndexPanel.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "AnimalIndex"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 8
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local win = Kit.window("Animal Index", "book", "magenta", Vector2.new(960, 680))
	win.frame.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = win.frame
	Scale.fitWindow(fit, Vector2.new(1040, 760), 0.4, 1.1) -- safe-area aware (B5)
	win.close.Activated:Connect(function()
		IndexPanel.toggle(false)
	end)
	local body = win.body

	-- area tabs (scrolling row)
	tabStrip = Instance.new("ScrollingFrame")
	tabStrip.BackgroundTransparency = 1
	tabStrip.Position = UDim2.fromOffset(12, 4)
	tabStrip.Size = UDim2.new(1, -24, 0, 66)
	tabStrip.CanvasSize = UDim2.new()
	tabStrip.AutomaticCanvasSize = Enum.AutomaticSize.X
	tabStrip.ScrollingDirection = Enum.ScrollingDirection.X
	tabStrip.ScrollBarThickness = 6
	tabStrip.Parent = body
	local tabLayout = Style.list(tabStrip, true, 6, false)
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	local tabPad = Instance.new("UIPadding")
	tabPad.PaddingTop = UDim.new(0, 6)
	tabPad.PaddingLeft = UDim.new(0, 4)
	tabPad.Parent = tabStrip
	for b, biome in Biomes.list do
		local tab = Style.button(biome.name, Color3.fromHex("#8E44C8"), 132, tabStrip)
		tab.AnchorPoint = Vector2.zero
		tab.Size = UDim2.fromOffset(132, 52)
		tab.LayoutOrder = b
		local label = tab:FindFirstChild("Label")
		if label and label:IsA("TextLabel") then
			label.TextSize = 15
			label.TextWrapped = true
		end
		local dot = Instance.new("Frame")
		dot.Name = "NewDot"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(1, -6, 0, 6)
		dot.Size = UDim2.fromOffset(14, 14)
		dot.BackgroundColor3 = Theme.Colors.Danger
		dot.Visible = false
		dot.ZIndex = 5
		Style.corner(dot, 7)
		Style.outline(dot, 2)
		dot.Parent = tab
		tab.Activated:Connect(function()
			openArea(b)
		end)
		tabs[b] = tab
	end

	-- left: biome card + species grid + progress
	local left = panel(body, UDim2.fromOffset(12, 78), UDim2.new(0, 600, 1, -144))
	biomeCard = Instance.new("Frame")
	biomeCard.Position = UDim2.fromOffset(12, 12)
	biomeCard.Size = UDim2.new(0, 110, 1, -64)
	Style.corner(biomeCard, 12)
	Style.outline(biomeCard, 4)
	biomeCardText = Style.text("", 22, biomeCard)
	biomeCardText.AnchorPoint = Vector2.new(0.5, 0.5)
	biomeCardText.Position = UDim2.fromScale(0.5, 0.5)
	biomeCardText.TextXAlignment = Enum.TextXAlignment.Center
	biomeCard.Parent = left
	grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(134, 12)
	grid.Size = UDim2.new(1, -146, 1, -64)
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.new(0.25, -8, 0.333, -8)
	gl.CellPadding = UDim2.fromOffset(8, 8)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = grid
	grid.Parent = left
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0, 1)
	track.Position = UDim2.new(0, 134, 1, -12)
	track.Size = UDim2.new(1, -146 - 196, 0, 28)
	track.BackgroundColor3 = Color3.fromRGB(40, 44, 60)
	Style.corner(track, 10)
	Style.outline(track, 3)
	progressFill = Instance.new("Frame")
	progressFill.BackgroundColor3 = Color3.fromHex("#5BE03A")
	progressFill.Size = UDim2.fromScale(0, 1)
	Style.corner(progressFill, 10)
	progressFill.Parent = track
	progressText = Style.text("0/12", 18, track)
	progressText.AnchorPoint = Vector2.new(0.5, 0.5)
	progressText.Position = UDim2.fromScale(0.5, 0.5)
	progressText.ZIndex = 3
	track.Parent = left
	rewardButton = Style.button("🎁", Color3.fromHex("#8A8FA3"), 188, left)
	rewardButton.AnchorPoint = Vector2.new(1, 1)
	rewardButton.Position = UDim2.new(1, -8, 1, -6)
	rewardButton.Size = UDim2.fromOffset(188, 44) -- fits under the grid; still ≥ 44 px
	rewardPulse = Instance.new("UIScale")
	rewardPulse.Parent = rewardButton
	rewardButton.Activated:Connect(function()
		local biome = Biomes.list[band]
		if rewardState == "ready" then
			local remote = Remotes.get("ClaimIndexReward") :: RemoteEvent?
			if remote then
				remote:FireServer(biome.id)
			end
		elseif rewardState == "claimed" then
			Toast.show(("You already claimed the %s reward"):format(biome.name))
		else
			Toast.show(("Discover all %d %s animals to claim this reward"):format(#speciesOf(band), biome.name))
		end
	end)

	-- right: detail panel with a 3D preview, facts, variants found, best catch, odds
	local right = panel(body, UDim2.new(0, 624, 0, 78), UDim2.new(1, -636, 1, -144))
	viewport = Instance.new("ViewportFrame")
	viewport.Position = UDim2.fromOffset(12, 12)
	viewport.Size = UDim2.new(1, -24, 0, 150)
	viewport.BackgroundColor3 = Color3.fromRGB(210, 214, 226)
	viewport.Ambient = Color3.fromRGB(180, 180, 180)
	viewport.LightDirection = Vector3.new(-0.6, -1, -0.8)
	Style.corner(viewport, 12)
	Style.outline(viewport, 3)
	world = Instance.new("WorldModel")
	world.Parent = viewport
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 3.6, -13), Vector3.new(0, 2.4, 0))
	cam.Parent = viewport
	viewport.CurrentCamera = cam
	viewport.Parent = right
	detailName = Style.text("???", 28, right)
	detailName.AnchorPoint = Vector2.new(0.5, 0)
	detailName.Position = UDim2.new(0.5, 0, 0, 168)
	detailInfo = Style.text("", 16, right, Color3.fromHex("#D8DEEE"))
	detailInfo.AnchorPoint = Vector2.new(0.5, 0)
	detailInfo.Position = UDim2.new(0.5, 0, 0, 202)
	detailInfo.AutomaticSize = Enum.AutomaticSize.None
	detailInfo.Size = UDim2.new(1, -24, 0, 66)
	detailInfo.TextWrapped = true
	detailInfo.TextXAlignment = Enum.TextXAlignment.Center
	detailInfo.TextYAlignment = Enum.TextYAlignment.Top
	local sizeHolder: Frame
	sizeRow, sizeHolder = pipRow("Sizes", right, 274, "Sizes")
	for i, s in QualityConfig.SIZES do
		local pip = Instance.new("Frame")
		pip.Name = "Size_" .. s.id
		pip.LayoutOrder = i
		pip.Size = UDim2.fromOffset(24, 28)
		pip.BackgroundColor3 = DIM
		Style.corner(pip, 6)
		Style.outline(pip, 2)
		local l = Style.text(SIZE_SHORT[s.id] or "?", 14, pip)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.5)
		pip.Parent = sizeHolder
	end
	local flagHolder: Frame
	flagRow, flagHolder = pipRow("Mutations", right, 322, "Mutations")
	for i, f in QualityConfig.FLAGS do
		local gem = Instance.new("Frame")
		gem.Name = "Flag_" .. f.id
		gem.LayoutOrder = i
		gem.Size = UDim2.fromOffset(22, 22)
		gem.BackgroundColor3 = DIM
		gem.Rotation = 45
		Style.corner(gem, 5)
		Style.outline(gem, 2)
		gem.Parent = flagHolder
	end
	sizeRow.Activated:Connect(function()
		showOdds("size")
	end)
	flagRow.Activated:Connect(function()
		showOdds("flag")
	end)
	bestText = Style.text("", 15, right, Color3.fromHex("#FFE14D"))
	bestText.AnchorPoint = Vector2.new(0.5, 0)
	bestText.Position = UDim2.new(0.5, 0, 0, 372)
	bestText.AutomaticSize = Enum.AutomaticSize.None
	bestText.Size = UDim2.new(1, -24, 0, 20)
	bestText.TextWrapped = true
	bestText.TextXAlignment = Enum.TextXAlignment.Center
	oddsText = Style.text("", 14, right, Color3.fromHex("#9FE8FF"))
	oddsText.AnchorPoint = Vector2.new(0.5, 0)
	oddsText.Position = UDim2.new(0.5, 0, 0, 396)
	oddsText.AutomaticSize = Enum.AutomaticSize.None
	oddsText.Size = UDim2.new(1, -24, 0, 60)
	oddsText.TextWrapped = true
	oddsText.TextXAlignment = Enum.TextXAlignment.Center
	oddsText.TextYAlignment = Enum.TextYAlignment.Top

	-- bottom: totals
	local bottom = panel(body, UDim2.new(0, 12, 1, -58), UDim2.new(1, -24, 0, 46))
	totalText = Style.text("Discovered: 0/180", 22, bottom)
	totalText.AnchorPoint = Vector2.new(0.5, 0.5)
	totalText.Position = UDim2.fromScale(0.5, 0.5)

	gui.Parent = player:WaitForChild("PlayerGui")
	Windows.register("Index", function()
		if gui.Enabled then
			IndexPanel.toggle(false)
		end
	end)
	player:GetAttributeChangedSignal("IndexList"):Connect(rebuild)
	player:GetAttributeChangedSignal("IndexClaimed"):Connect(rebuild)
	player:GetAttributeChangedSignal("Range"):Connect(function()
		if gui.Enabled then
			refreshTabs(idSet("IndexList"), idSet("IndexClaimed"))
		end
	end)
	player:GetAttributeChangedSignal("IndexLogJson"):Connect(function()
		decodeLog()
		rebuild()
	end)
	-- gentle pulse on a ready reward (only while the panel is open)
	task.spawn(function()
		local t = 0
		while true do
			if gui.Enabled and rewardState == "ready" and not ClientSettings.reducedMotion() then
				t += task.wait(1 / 20)
				rewardPulse.Scale = 1 + 0.06 * math.sin(t * 5)
			else
				rewardPulse.Scale = 1
				task.wait(0.5)
			end
		end
	end)
	task.spawn(function()
		local result = Remotes.get("IndexRewardResult") :: RemoteEvent
		result.OnClientEvent:Connect(function(ok, reason, biomeId, cash, lucky)
			if not ok then
				Toast.show(tostring(reason))
				return
			end
			local biome = if typeof(biomeId) == "string" then Biomes.byId[biomeId] else nil
			local bits = {}
			if typeof(cash) == "string" and cash ~= "0" then
				table.insert(bits, "+" .. NumberFormat.cash(cash))
			end
			if typeof(lucky) == "number" and lucky > 0 then
				table.insert(bits, ("+%d Lucky Snipe%s"):format(lucky, if lucky > 1 then "s" else ""))
			end
			Toast.show(("🎁 %s complete! %s"):format(if biome then biome.name else "Area", table.concat(bits, "  ")), 4)
		end)
	end)
	UserInputService.InputBegan:Connect(function(input)
		if not gui.Enabled then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
			IndexPanel.toggle(false)
		elseif input.KeyCode == Enum.KeyCode.ButtonL1 then
			openArea(if band <= 1 then #Biomes.list else band - 1)
		elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
			openArea(if band >= #Biomes.list then 1 else band + 1)
		end
	end)
end

return IndexPanel
