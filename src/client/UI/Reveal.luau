--!strict
-- Reveal: the catch reveal (V6 §7). Presentation only; the catch is already committed on the server.
--   rod dice pop in (gold first) → a square voxel egg grows to cue the size → it shakes and
--   cracks along a square seam → the card: species, grade (rarity colour), size, traits,
--   variant badge, income per second, rewards, and Place at home / Keep in bag.
-- Skip (button, B, Esc) or reduced motion shows the plain card straight away.

local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local NumberFormat = require(Shared.Core.NumberFormat)
local QualityConfig = require(Shared.Config.Quality)

local Theme = require(script.Parent.Theme)
local EggHatch = require(script.Parent.EggHatch)
local Style = require(script.Parent.Style)

local Reveal = {}

local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local skipRequested = false
local placeRemote: RemoteEvent? = nil

local SIZE_SCALE: { [string]: number } = {}
local SIZE_NAME: { [string]: string } = {}
for _, s in QualityConfig.SIZES do
	SIZE_SCALE[s.id] = s.scale
	SIZE_NAME[s.id] = s.name
end
local FLAG_COLOR: { [string]: Color3 } = {
	silver = Color3.fromHex("#C9D3DE"),
	gold = Color3.fromHex("#FFC83D"),
	ruby = Color3.fromHex("#E8264A"),
	rainbow = Color3.fromHex("#C04DFF"),
}
local FLAG_NAME: { [string]: string } = {}
for _, f in QualityConfig.FLAGS do
	FLAG_NAME[f.id] = f.name
end

local function close()
	if hatch then
		hatch:destroy()
		hatch = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
	GuiService.SelectedObject = nil
end

local function wait(seconds: number)
	local t = 0
	while t < seconds and not skipRequested do
		t += task.wait()
	end
end

local function die(face: string, parent: Instance): (Frame, UIScale)
	local d = Instance.new("Frame")
	d.Name = "Die"
	d.Size = UDim2.fromOffset(46, 46)
	d.BackgroundColor3 = if face == "gold" then Color3.fromHex("#FFC83D") else Color3.fromHex("#FFF6E0")
	Style.corner(d, 8)
	Style.outline(d, 4)
	-- Gold has a stamped emblem so it differs from white in greyscale too.
	local mark = Style.text(if face == "gold" then "★" else "●", 26, d, if face == "gold" then Color3.fromHex("#8A5A00") else Color3.new(0.1, 0.1, 0.1))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = d
	d.Parent = parent
	return d, scale
end

local hatch: any = nil

local function buildCard(sheet: Frame, data: any, stage: Frame?, diceRow: Frame?)
	local body = Instance.new("Frame")
	body.Name = "Card"
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(1, 1)
	Style.list(body, false, 10, true)
	body.Parent = sheet

	local grade = tonumber(data.grade) or 1
	if stage then -- the hatched animal stays on the card, still turning
		stage.AnchorPoint = Vector2.zero
		stage.Position = UDim2.new()
		stage.Size = UDim2.fromOffset(240, 170)
		stage.LayoutOrder = 0
		stage.Parent = body
	end
	local name = Style.text(tostring(data.speciesName), 44, body, Theme.Rarity[grade] or Theme.Rarity[1]) -- rarity colour
	name.LayoutOrder = 1
	if diceRow then
		diceRow.Position = UDim2.new()
		diceRow.Size = UDim2.fromOffset(420, 40)
		diceRow.LayoutOrder = 3
		diceRow.Parent = body
	end
	local badges = Instance.new("Frame")
	badges.BackgroundTransparency = 1
	badges.AutomaticSize = Enum.AutomaticSize.XY
	badges.Size = UDim2.fromOffset(0, 0)
	badges.LayoutOrder = 2
	Style.list(badges, true, 6, true)
	Style.badge(tostring(data.gradeName), Theme.Rarity[grade] or Theme.Rarity[1], badges)
	if data.size and data.size ~= "normal" then
		Style.badge(SIZE_NAME[data.size] or data.size, Color3.fromHex("#FF8A1F"), badges)
	end
	for _, f in QualityConfig.FLAGS do
		if data.flags and data.flags[f.id] then
			Style.badge(FLAG_NAME[f.id], FLAG_COLOR[f.id], badges)
		end
	end
	if data.variant and data.variant ~= QualityConfig.VARIANT_DEFAULT then
		Style.badge(tostring(data.variant), Color3.fromHex("#FF3D7F"), badges)
	end
	badges.Parent = body

	local income = Style.text(NumberFormat.cashPerSecond(tostring(data.rate or "0")) .. " at home", 30, body, Color3.fromHex("#7BE83A"))
	income.LayoutOrder = 4
	local rewards = { "+" .. NumberFormat.cash(tostring(data.cash or "0")) }
	if data.range and data.range ~= "0" then
		table.insert(rewards, "+" .. NumberFormat.short(data.range) .. " Range")
	end
	if data.firstDiscovery then
		table.insert(rewards, "New species!")
	end
	if data.guaranteed then
		table.insert(rewards, "Guaranteed " .. tostring(data.gradeName))
	end
	local rewardLine = Style.text(table.concat(rewards, "  ·  "), 22, body)
	rewardLine.LayoutOrder = 5

	local buttons = Instance.new("Frame")
	buttons.BackgroundTransparency = 1
	buttons.Size = UDim2.fromOffset(380, Theme.MinTouchTarget + 10)
	buttons.LayoutOrder = 6
	Style.list(buttons, true, 14, true)
	local place = Style.button(if data.penFull then "Pen full" else "Place at home", if data.penFull then Color3.fromHex("#9A9A9A") else Theme.Colors.Good, 180, buttons)
	local keep = Style.button("Keep in bag", Theme.Colors.Go, 180, buttons)
	buttons.Parent = body
	place.Activated:Connect(function()
		if data.penFull then
			return
		end
		if placeRemote then
			placeRemote:FireServer(data.animalId)
		end
		close()
	end)
	keep.Activated:Connect(close)
	Windows.select(if data.penFull then keep else place)
end

-- opts.noEgg: the egg already hatched in the world (WorldHatch); show the animal and card.
function Reveal.show(data: any, opts: any?)
	close()
	require(script.Parent.Windows).closeAll() -- no menu stays open behind the catch card
	skipRequested = false
	local screen = Instance.new("ScreenGui")
	screen.Name = "Reveal"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 10
	screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui = screen
	local dim = Instance.new("Frame")
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.45
	dim.Size = UDim2.fromScale(1, 1)
	dim.Parent = screen
	local sheet = Style.sheet("Sheet", screen)
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 0.5)
	sheet.Size = UDim2.fromOffset(540, 580)
	Style.pad(sheet, 18)
	local studs = sheet:FindFirstChild("Studs") :: ImageLabel?
	if studs then -- reach the edges despite the padding
		studs.Position = UDim2.fromOffset(-18, -18)
		studs.Size = UDim2.new(1, 36, 1, 36)
	end
	local fit = Instance.new("UIScale")
	fit.Parent = sheet
	local camera = Workspace.CurrentCamera
	if camera then
		local v = camera.ViewportSize
		fit.Scale = math.clamp(math.min(v.X / 620, v.Y / 660), 0.5, 1.15)
	end
	local title = Style.text("CAUGHT!", 40, sheet)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.new(0.5, 0, 0, -18) -- letters sit on the top border (Folk Stud signature)
	title.ZIndex = 3

	local skip = Style.button("Skip", Theme.Colors.Danger, 100, sheet)
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, 10, 0, -10)
	skip.Activated:Connect(function()
		skipRequested = true
	end)
	screen.Parent = player:WaitForChild("PlayerGui")

	task.spawn(function()
		local reduced = ClientSettings.reducedMotion() or (opts ~= nil and opts.noEgg == true)
		local grade = tonumber(data.grade) or 1
		local accent = Theme.Rarity[grade] or Theme.Rarity[1]
		local sizeScale = SIZE_SCALE[data.size] or 1
		-- Dice row (gold first); pops in one by one unless reduced motion.
		local diceRow = Instance.new("Frame")
		diceRow.Name = "Dice"
		diceRow.BackgroundTransparency = 1
		diceRow.AnchorPoint = Vector2.new(0.5, 0)
		diceRow.Position = UDim2.new(0.5, 0, 0, 30)
		diceRow.Size = UDim2.fromOffset(480, 50)
		Style.list(diceRow, true, 8, true)
		diceRow.Parent = sheet
		for _, face in (data.dice or {}) do
			local _, s = die(face, diceRow)
			if reduced then
				s.Scale = 1
			else
				TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				wait(0.12)
			end
		end
		-- 3D voxel egg: drop + swell (size cue), three wobbles with spreading cracks, burst.
		local stop = function()
			return skipRequested or gui ~= screen
		end
		local ok, created = pcall(EggHatch.new, sheet, accent, stop)
		if ok then
			hatch = created
			local stageFrame: Frame = created.frame
			stageFrame.AnchorPoint = Vector2.new(0.5, 0.5)
			stageFrame.Position = UDim2.fromScale(0.5, 0.5)
			if not reduced then
				created:intro(math.clamp(math.sqrt(sizeScale), 0.8, 1.6))
				created:wobble()
				created:burst(sheet, accent)
			else
				created.top:Destroy()
				created.bottom:Destroy()
			end
			if gui ~= screen then
				return
			end
			created:showAnimal(tostring(data.species), sizeScale)
			if not reduced and not skipRequested then
				wait(0.7) -- a moment to see the animal before the card text
			end
		end
		if gui ~= screen then
			return
		end
		skip.Visible = false
		buildCard(sheet, data, if hatch then hatch.frame else nil, diceRow)
	end)
end

function Reveal.start()
	task.spawn(function()
		placeRemote = Remotes.get("PlaceAnimal")
	end)
	UserInputService.InputBegan:Connect(function(input)
		if gui and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape) then
			if skipRequested or not gui:FindFirstChild("Card", true) then
				skipRequested = true
			else
				close()
			end
		end
	end)
end

return Reveal
