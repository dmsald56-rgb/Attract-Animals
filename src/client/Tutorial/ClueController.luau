--!strict
-- ClueController: the pinned field clue (docs/Art Direction.md HUD; docs/First Playable.md).
--   * card near the top-left edge: icon + one short sentence + [Show me] [Hide]; hidden -> a
--     small "Clue" button resumes it. Text comes from server attributes (ClueText/ClueIcon).
--   * Show me: asks the server, then marks the returned plot cells with pulsing paper plates and
--     an arrow for a few seconds (shape + motion + text, never colour alone).
--   * field-guide stamps: when Journal_<species> changes to seen/resident, a paper card with an
--     ink stamp appears briefly near the top-right.
-- The middle of the screen stays clear; nothing here takes camera control.

local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Grid = require(Shared.Grid)
local Palette = require(Shared.Config.Palette)
local Remotes = require(Shared.Net.Remotes)

local Client = script.Parent.Parent
local Theme = require(Client.UI.Theme)
local Scale = require(Client.UI.Scale)

local ClueController = {}

local player = Players.LocalPlayer
local SHOW_SECONDS = 3.5
local ENTRY_DROP = -1.2 -- woodland strip below the plot surface
local SPECIES_NAMES = { rabbit = "Bramble Rabbit" }
-- Left edge, 28% down: below the PC chat window, above the phone thumbstick zone.
local CARD_POSITION = UDim2.new(0, 8, 0.28, 0)

local remotes: { [string]: RemoteEvent } = {}

local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = if radius then UDim.new(0, radius) else Theme.Corner
	c.Parent = parent
end

local function stroke(parent: Instance, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = Theme.Colors.Stroke
	s.Thickness = thickness or Theme.StrokeThickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function text(parent: Instance, value: string, size: number, order: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Theme.Font
	l.TextSize = size
	l.TextColor3 = Theme.Colors.Text
	l.Text = value
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.Size = UDim2.new(1, 0, 0, 0)
	l.LayoutOrder = order or 0
	l.Parent = parent
	return l
end

local function button(parent: Instance, label: string, order: number, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = label
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(0, 48)
	b.AutomaticSize = Enum.AutomaticSize.X
	b.BackgroundColor3 = Theme.Colors.Panel
	b.Font = Theme.Font
	b.TextSize = Theme.TextSize.Body
	b.TextColor3 = Theme.Colors.Text
	b.Text = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = b
	corner(b, 12)
	stroke(b)
	b.Activated:Connect(onClick)
	b.Parent = parent
	return b
end

local function fire(name: string, ...: any)
	local remote = remotes[name]
	if remote then
		remote:FireServer(...)
	end
end

-- Show me -------------------------------------------------------------------------------

local function plotOrigin(): CFrame?
	local plotId = player:GetAttribute("PlotId")
	local world = Workspace:FindFirstChild("World")
	local plots = world and world:FindFirstChild("Plots")
	local plot = plots and typeof(plotId) == "number" and plots:FindFirstChild("Plot_" .. plotId)
	local origin = plot and plot:GetAttribute("Origin")
	return if typeof(origin) == "CFrame" then origin else nil
end

local activeMarkers: Folder? = nil

local function showCells(encoded: string)
	local origin = plotOrigin()
	if not origin then
		return
	end
	if activeMarkers then
		activeMarkers:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "ShowMe"
	activeMarkers = folder
	local reducedMotion = ClientSettings.reducedMotion()
	local sum, count = Vector3.zero, 0
	for pair in string.gmatch(encoded, "[^;]+") do
		local xs, zs = string.match(pair, "^(%-?%d+),(%-?%d+)$")
		if xs and zs then
			local x, z = tonumber(xs) :: number, tonumber(zs) :: number
			local right, forward = Grid.cellOffset(x, z)
			local y = (if z >= Grid.SIZE then ENTRY_DROP else 0) + 0.22 -- above patch (+0.10) and hollow (+0.14)
			local plate = Instance.new("Part")
			plate.Name = "Marker"
			plate.Anchored = true
			plate.CanCollide = false
			plate.CanQuery = false
			plate.CanTouch = false
			plate.CastShadow = false
			plate.Material = Enum.Material.Neon
			plate.Color = Palette.Canvas
			plate.Transparency = 0.25
			plate.Size = Vector3.new(Grid.CELL - 0.6, 0.08, Grid.CELL - 0.6)
			plate.CFrame = origin * CFrame.new(right, y, -forward)
			plate.Parent = folder
			if not reducedMotion then
				TweenService:Create(plate, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.75 }):Play()
			end
			sum += plate.Position
			count += 1
		end
	end
	if count == 0 then
		folder:Destroy()
		activeMarkers = nil
		return
	end
	-- An arrow above the middle of the marked cells, readable from any angle.
	local anchor = Instance.new("Part")
	anchor.Name = "ArrowAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Position = sum / count
	anchor.Parent = folder
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(60, 60)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = anchor
	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.fromScale(1, 1)
	arrow.BackgroundTransparency = 1
	arrow.Font = Theme.Font
	arrow.TextScaled = true
	arrow.TextColor3 = Palette.Canvas
	arrow.TextStrokeColor3 = Palette.Ink
	arrow.TextStrokeTransparency = 0
	arrow.Text = "▼"
	arrow.Parent = billboard
	folder.Parent = Workspace
	task.delay(SHOW_SECONDS, function()
		if activeMarkers == folder then
			folder:Destroy()
			activeMarkers = nil
		end
	end)
end

-- Field-guide stamp ---------------------------------------------------------------------

local stampToken = 0

local function showStamp(gui: ScreenGui, species: string, state: string)
	stampToken += 1
	local token = stampToken
	local old = gui:FindFirstChild("Stamp")
	if old then
		old:Destroy()
	end
	local card = Instance.new("Frame")
	card.Name = "Stamp"
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.new(0.5, 0, 0, 104) -- top centre, under the coins (clear of Home and chat)
	card.Size = UDim2.fromOffset(230, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Theme.Colors.Panel
	corner(card)
	stroke(card)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = card
	text(card, "Field guide", Theme.TextSize.Small, 1)
	text(card, SPECIES_NAMES[species] or species, Theme.TextSize.Large, 2)
	-- The stamp: ink border, slight tilt, word in capitals.
	local stamp = Instance.new("TextLabel")
	stamp.LayoutOrder = 3
	stamp.Size = UDim2.fromOffset(0, 34)
	stamp.AutomaticSize = Enum.AutomaticSize.X
	stamp.BackgroundTransparency = 1
	stamp.Font = Theme.Font
	stamp.TextSize = Theme.TextSize.Body
	stamp.TextColor3 = Palette.Ink
	stamp.Text = if state == "resident" then "RESIDENT" else "SEEN"
	stamp.Rotation = -8
	local stampPad = Instance.new("UIPadding")
	stampPad.PaddingLeft = UDim.new(0, 10)
	stampPad.PaddingRight = UDim.new(0, 10)
	stampPad.Parent = stamp
	corner(stamp, 6)
	stroke(stamp, 3)
	stamp.Parent = card
	card.Parent = gui
	task.delay(SHOW_SECONDS, function()
		if stampToken == token then
			card:Destroy()
		end
	end)
end

-- Card ----------------------------------------------------------------------------------

function ClueController.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Clue"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	Scale.attach(gui)

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Position = CARD_POSITION
	card.Size = UDim2.fromOffset(250, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Theme.Colors.Panel
	card.Visible = false
	corner(card)
	stroke(card)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = card

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.LayoutOrder = 1
	header.BackgroundTransparency = 1
	header.Size = UDim2.new(1, 0, 0, 0)
	header.AutomaticSize = Enum.AutomaticSize.Y
	local headerLayout = Instance.new("UIListLayout")
	headerLayout.FillDirection = Enum.FillDirection.Horizontal
	headerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	headerLayout.Padding = UDim.new(0, 8)
	headerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	headerLayout.Parent = header
	header.Parent = card

	local icon = Instance.new("TextLabel")
	icon.Name = "Icon"
	icon.LayoutOrder = 1
	icon.Size = UDim2.fromOffset(34, 34)
	icon.BackgroundTransparency = 1
	icon.TextSize = 28
	icon.Text = ""
	icon.Parent = header
	local message = text(header, "", Theme.TextSize.Body, 2)
	message.Name = "Message"
	message.Size = UDim2.new(1, -42, 0, 0)

	local row = Instance.new("Frame")
	row.Name = "Buttons"
	row.LayoutOrder = 2
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 48)
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.Padding = UDim.new(0, 8)
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Parent = row
	row.Parent = card
	button(row, "Show me", 1, function()
		fire("ClueAction", "showme")
	end)
	button(row, "Hide", 2, function()
		fire("ClueAction", "dismiss")
	end)
	card.Parent = gui

	local resume = Instance.new("TextButton")
	resume.Name = "Resume"
	resume.Position = CARD_POSITION
	resume.Size = UDim2.fromOffset(Theme.MinTouchTarget + 30, Theme.MinTouchTarget)
	resume.BackgroundColor3 = Theme.Colors.Panel
	resume.Font = Theme.Font
	resume.TextSize = Theme.TextSize.Body
	resume.TextColor3 = Theme.Colors.Text
	resume.Text = "Clue"
	resume.Visible = false
	corner(resume)
	stroke(resume)
	resume.Activated:Connect(function()
		fire("ClueAction", "resume")
	end)
	resume.Parent = gui

	local lastText = ""
	local stampsArmedAt: number? = nil -- journal states arriving with the saved profile don't stamp
	local function refresh()
		local clueText = player:GetAttribute("ClueText")
		-- Hidden during the catch hatch (client flag from CastController) so it never spoils the result.
		local hasClue = typeof(clueText) == "string" and clueText ~= "" and player:GetAttribute("Hatching") ~= true
		if hasClue and not stampsArmedAt then
			stampsArmedAt = os.clock() + 2
		end
		local dismissed = player:GetAttribute("ClueDismissed") == true
		card.Visible = hasClue and not dismissed
		resume.Visible = hasClue and dismissed
		if hasClue then
			message.Text = clueText :: string
			local iconText = player:GetAttribute("ClueIcon")
			icon.Text = if typeof(iconText) == "string" then iconText else ""
			if clueText ~= lastText and lastText ~= "" and not ClientSettings.reducedMotion() then
				-- New objective: a short nudge so the change is noticed without sound.
				card.Position = CARD_POSITION + UDim2.fromOffset(12, 0)
				TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = CARD_POSITION }):Play()
			end
			lastText = clueText :: string
		end
	end
	for _, attribute in { "ClueText", "ClueIcon", "ClueDismissed", "Hatching" } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()

	-- Field-guide stamps on journal changes after joining (not for states loaded from the save).
	for species in SPECIES_NAMES do
		local attribute = "Journal_" .. species
		local last = player:GetAttribute(attribute)
		player:GetAttributeChangedSignal(attribute):Connect(function()
			local state = player:GetAttribute(attribute)
			local armed = stampsArmedAt ~= nil and os.clock() >= stampsArmedAt
			if armed and typeof(state) == "string" and state ~= last and last ~= "resident" then
				showStamp(gui, species, state)
			end
			last = state
		end)
	end

	gui.Parent = player:WaitForChild("PlayerGui")

	task.spawn(function()
		for _, name in { "ClueAction", "ShowMe" } do
			local remote = Remotes.get(name)
			if remote then
				remotes[name] = remote
			end
		end
		local showMe = remotes.ShowMe
		if showMe then
			showMe.OnClientEvent:Connect(function(cells)
				if typeof(cells) == "string" then
					showCells(cells)
				end
			end)
		end
	end)
end

return ClueController
