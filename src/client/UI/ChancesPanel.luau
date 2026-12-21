--!strict
-- ChancesPanel: "Luck & Chances" window (owner reference screenshots, 2026-12-02, D-048).
-- Header: the equipped rod's dice ("Your dice now: 2 Gold + 1 Normal"). Two tables, MUTATION and
-- SIZE, each row with its money multiplier and three columns: Average (over every dice roll),
-- Best roll (all 6s) and Lucky Snipe. Right: the Lucky Snipe card (Robux item; the purchase is
-- not live yet, see Config/Products). Numbers come from Core/Traits, the same tables the server
-- rolls with. Player attributes: RodTier, LuckySnipes. X, B or Esc closes.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local QualityConfig = require(Shared.Config.Quality)
local Products = require(Shared.Config.Products)
local Dice = require(Shared.Core.Dice)
local TraitsModule = require(Shared.Core.Traits)

local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Windows = require(script.Parent.Windows)

local ChancesPanel = {}

local player = Players.LocalPlayer
local traits = TraitsModule.new(QualityConfig :: any)
local gui: ScreenGui
local diceText: TextLabel
local diceRow: Frame
local chargesText: TextLabel
local cells: { [string]: { TextLabel } } = {} -- row key → { average, best, lucky }

local SIZE_COLORS = { "#FFFFFF", "#7BE83A", "#4DC3FF", "#B44DFF", "#FF7A2E", "#FF3D7F", "#FFC83D" }
local FLAG_COLORS: { [string]: string } = { silver = "#DDE6F0", gold = "#FFC83D", ruby = "#FF4060", rainbow = "#FF6BF0" }
local LUCKY_PURPLE = Color3.fromHex("#8E3DFF")

-- Rounded percentage (owner: rates may be rounded).
local function pct(p: number): string
	local v = p * 100
	if v <= 0 then
		return "0%"
	elseif v >= 10 then
		return ("%.1f%%"):format(v)
	elseif v >= 1 then
		return ("%.2f%%"):format(v)
	elseif v >= 0.001 then
		return ("%.3f%%"):format(v)
	end
	return "<0.001%"
end

local function mult(m: number): string
	return if m % 1 == 0 then ("x%d money"):format(m) else ("x%.1f money"):format(m)
end

local function tier(): number
	local t = player:GetAttribute("RodTier")
	return if typeof(t) == "number" then math.clamp(math.floor(t), 1, Dice.MAX_TIER) else 1
end

local function refresh()
	if not gui.Enabled then
		return
	end
	local rod = tier()
	local set = Dice.forTier(rod)
	local words = {}
	if set.gold > 0 then
		table.insert(words, ("%d Gold"):format(set.gold))
	end
	if set.white > 0 then
		table.insert(words, ("%d Normal"):format(set.white))
	end
	diceText.Text = "Your dice now: " .. table.concat(words, " + ")
	for _, c in diceRow:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for i, face in set.faces do
		local d = Instance.new("Frame")
		d.LayoutOrder = i
		d.Size = UDim2.fromOffset(30, 30)
		d.BackgroundColor3 = if face == "gold" then Color3.fromHex("#FFC83D") else Color3.new(1, 1, 1)
		Style.corner(d, 7)
		Style.outline(d, 3)
		local pip = Instance.new("Frame")
		pip.AnchorPoint = Vector2.new(0.5, 0.5)
		pip.Position = UDim2.fromScale(0.5, 0.5)
		pip.Size = UDim2.fromOffset(7, 7)
		pip.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
		Style.corner(pip, 4)
		pip.Parent = d
		d.Parent = diceRow
	end
	local avg = traits.average(Dice.valueLists(rod))
	local best = traits.chances(TraitsModule.luckX(Dice.bestLuck(rod)))
	local lucky = traits.chances(0, true)
	local function set3(key: string, a: number, b: number, l: number)
		local row = cells[key]
		if row then
			row[1].Text, row[2].Text, row[3].Text = pct(a), pct(b), pct(l)
		end
	end
	set3("none", avg.none, best.none, lucky.none)
	for i, f in QualityConfig.FLAGS do
		set3("f_" .. f.id, avg.flags[i], best.flags[i], lucky.flags[i])
	end
	for i, s in QualityConfig.SIZES do
		set3("s_" .. s.id, avg.sizes[i], best.sizes[i], lucky.sizes[i])
	end
	local charges = player:GetAttribute("LuckySnipes")
	local n = if typeof(charges) == "number" then charges else 0
	chargesText.Text = if n > 0 then ("You have %d — your next cast uses it!"):format(n) else "You have 0"
end

function ChancesPanel.toggle(open: boolean?)
	local want = if open == nil then not gui.Enabled else open
	if want then
		Windows.opening("Chances")
	end
	gui.Enabled = want
	if want then
		refresh()
	else
		GuiService.SelectedObject = nil
	end
end

local COLS = { 0.40, 0.20, 0.20, 0.20 } -- name, average, best, lucky (fractions of the row)

local function row(parent: Frame, order: number, key: string?, name: string, sub: string?, color: Color3, header: boolean?)
	local r = Instance.new("Frame")
	r.Name = key or ("Row" .. order)
	r.LayoutOrder = order
	r.Size = UDim2.new(1, 0, 0, if header then 30 else 34)
	r.BackgroundColor3 = Color3.fromRGB(34, 37, 54)
	r.BackgroundTransparency = if header or order % 2 == 0 then 1 else 0.35
	Style.corner(r, 8)
	local x = 0
	local labels: { TextLabel } = {}
	for c, w in COLS do
		local cell = Instance.new("Frame")
		cell.BackgroundTransparency = if c == 4 and not header then 0.55 else 1
		cell.BackgroundColor3 = LUCKY_PURPLE
		cell.Position = UDim2.fromScale(x, 0)
		cell.Size = UDim2.fromScale(w, 1)
		if c == 4 then
			Style.corner(cell, 8)
		end
		cell.Parent = r
		x += w
		local text = if c == 1 then name elseif header then ({ "", "Average", "Best roll (all 6s)", "Lucky Snipe" })[c] else "—"
		local l = Style.text(text, if header then 16 else 19, cell, if c == 1 then color else Color3.new(1, 1, 1))
		l.AnchorPoint = if c == 1 then Vector2.new(0, 0.5) else Vector2.new(0.5, 0.5)
		l.Position = if c == 1 then UDim2.new(0, 10, 0.5, 0) else UDim2.fromScale(0.5, 0.5)
		if c == 1 and sub then
			local s = Style.text(sub, 14, cell, Color3.fromHex("#FFE14D"))
			s.AnchorPoint = Vector2.new(1, 0.5)
			s.Position = UDim2.new(1, -6, 0.5, 0)
		end
		if c > 1 then
			table.insert(labels, l)
		end
	end
	if key then
		cells[key] = labels
	end
	r.Parent = parent
end

function ChancesPanel.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "Chances"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 8
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local win = Kit.window("Luck & Chances", "star", "purple", Vector2.new(980, 640))
	win.frame.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = win.frame
	Scale.fitWindow(fit, Vector2.new(1060, 720), 0.4, 1.1) -- safe-area aware (B5)
	win.close.Activated:Connect(function()
		ChancesPanel.toggle(false)
	end)
	local body = win.body

	-- left: dice header + tables
	local left = Instance.new("Frame")
	left.Position = UDim2.fromOffset(12, 8)
	left.Size = UDim2.new(1, -318, 1, -20)
	left.BackgroundColor3 = Color3.fromRGB(22, 24, 36)
	left.BackgroundTransparency = 0.15
	Style.corner(left, 14)
	Style.outline(left, 3)
	Style.pad(left, 10)
	left.Parent = body
	local list = Style.list(left, false, 2, false)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left

	local head = Instance.new("Frame")
	head.BackgroundTransparency = 1
	head.LayoutOrder = 0
	head.Size = UDim2.new(1, 0, 0, 40)
	head.Parent = left
	diceText = Style.text("Your dice now: 1 Normal", 24, head)
	diceText.AnchorPoint = Vector2.new(0, 0.5)
	diceText.Position = UDim2.new(0, 4, 0.5, 0)
	diceRow = Instance.new("Frame")
	diceRow.BackgroundTransparency = 1
	diceRow.AnchorPoint = Vector2.new(1, 0.5)
	diceRow.Position = UDim2.new(1, -4, 0.5, 0)
	diceRow.Size = UDim2.fromOffset(320, 34)
	local dl = Style.list(diceRow, true, 5, false)
	dl.HorizontalAlignment = Enum.HorizontalAlignment.Right
	dl.VerticalAlignment = Enum.VerticalAlignment.Center
	diceRow.Parent = head

	local order = 1
	local function section(title: string)
		local t = Style.text(title, 20, left, Color3.fromHex("#E2B8FF"))
		t.LayoutOrder = order
		order += 1
		row(left, order, nil, "", nil, Color3.new(1, 1, 1), true)
		order += 1
	end
	section("MUTATION")
	row(left, order, "none", "No mutation", nil, Color3.fromHex("#C8CEDC"))
	order += 1
	for _, f in QualityConfig.FLAGS do
		row(left, order, "f_" .. f.id, f.name, mult(f.mult), Color3.fromHex(FLAG_COLORS[f.id] or "#FFFFFF"))
		order += 1
	end
	section("SIZE")
	for i, s in QualityConfig.SIZES do
		row(left, order, "s_" .. s.id, s.name, mult(s.mult), Color3.fromHex(SIZE_COLORS[i] or "#FFFFFF"))
		order += 1
	end
	local foot = Style.text("Chances are rounded. Your dice roll on every cast; Average covers every possible roll.", 14, left, Color3.fromHex("#AEB6CC"))
	foot.LayoutOrder = order + 1

	-- right: Lucky Snipe card
	local card = Instance.new("Frame")
	card.Name = "LuckySnipeCard"
	card.AnchorPoint = Vector2.new(1, 0)
	card.Position = UDim2.new(1, -12, 0, 8)
	card.Size = UDim2.new(0, 288, 1, -20)
	card.BackgroundColor3 = LUCKY_PURPLE
	Style.corner(card, 16)
	Style.outline(card, 5)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromHex("#B36BFF"), Color3.fromHex("#5A1FB8"))
	grad.Rotation = 90
	grad.Parent = card
	card.Parent = body
	local cl = Style.list(card, false, 12, true)
	cl.VerticalAlignment = Enum.VerticalAlignment.Top
	Style.pad(card, 16)
	local title = Style.text("LUCKY SNIPE", 34, card, Color3.fromHex("#FFE14D"))
	title.LayoutOrder = 1
	local clover = Style.text("🍀", 96, card)
	clover.LayoutOrder = 2
	local blurb = Style.text(Products.LUCKY_SNIPE.blurb, 19, card)
	blurb.LayoutOrder = 3
	blurb.AutomaticSize = Enum.AutomaticSize.Y
	blurb.Size = UDim2.new(1, 0, 0, 0)
	blurb.TextWrapped = true
	local odds = Style.text("Gold 30% · Ruby 30% · Rainbow 40%\nHUGE 10% · MASSIVE 45%\nGIGANTIC 30% · COLOSSAL 15%", 16, card, Color3.fromHex("#F3E3FF"))
	odds.LayoutOrder = 4
	chargesText = Style.text("You have 0", 18, card, Color3.fromHex("#BFFFA8"))
	chargesText.LayoutOrder = 5
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.LayoutOrder = 6
	holder.Size = UDim2.fromOffset(220, 60)
	holder.Parent = card
	local product = Products.LUCKY_SNIPE
	local priceText = if product.productId and product.robux then ("R$ %d"):format(product.robux) else "Coming soon"
	local buy = Style.button(priceText, Color3.fromHex("#3ED15A"), 210, holder)
	buy.Position = UDim2.fromScale(0.5, 0.5)
	buy.Activated:Connect(function()
		-- Purchases go live once saving is on and the owner has created the product (D-048).
		Toast.show("Lucky Snipe goes on sale in a coming update")
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	Windows.register("Chances", function()
		if gui.Enabled then
			ChancesPanel.toggle(false)
		end
	end)
	for _, attr in { "RodTier", "LuckySnipes" } do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape) then
			ChancesPanel.toggle(false)
		end
	end)
end

return ChancesPanel
