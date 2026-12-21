--!strict
-- VisitPanel (B5): "Visit" window listing every other player's habitat (name, animals, $/s) with
-- a Visit button each, plus the "Visiting <Name>'s habitat · Go home" banner while visiting.
-- The server checks everything (VisitPlot); plots publish OwnerUserId, OwnerName, AnimalCount and
-- IncomeRate on their Workspace.World.Plots.Plot_n folders. Player attributes Visiting/VisitingName.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local NumberFormat = require(Shared.Core.NumberFormat)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Windows = require(script.Parent.Windows)

local VisitPanel = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local list: ScrollingFrame
local empty: TextLabel
local visitRemote: RemoteEvent? = nil
local homeRemote: RemoteEvent? = nil
local firstButton: GuiObject? = nil

local function plotsFolder(): Instance?
	local world = Workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Plots")
end

local function slotOf(folder: Instance): number?
	return tonumber(string.match(folder.Name, "(%d+)$"))
end

local function rebuild()
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	firstButton = nil
	local plots = plotsFolder()
	local entries = {}
	if plots then
		for _, folder in plots:GetChildren() do
			local owner = folder:GetAttribute("OwnerUserId")
			local slot = slotOf(folder)
			if typeof(owner) == "number" and owner ~= player.UserId and slot then
				table.insert(entries, { slot = slot, folder = folder })
			end
		end
	end
	table.sort(entries, function(a, b)
		return a.slot < b.slot
	end)
	empty.Visible = #entries == 0
	for i, e in entries do
		local card = Instance.new("Frame")
		card.Name = "Plot" .. e.slot
		card.LayoutOrder = i
		card.Size = UDim2.new(1, -12, 0, 92)
		card.BackgroundColor3 = Color3.fromHex("#FFB21F")
		Style.corner(card, 14)
		Style.outline(card)
		local name = Style.text(("%s's habitat"):format(tostring(e.folder:GetAttribute("OwnerName") or "Someone")), 26, card)
		name.AnchorPoint = Vector2.new(0, 0)
		name.Position = UDim2.fromOffset(16, 10)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local count = tonumber(e.folder:GetAttribute("AnimalCount")) or 0
		local rate = e.folder:GetAttribute("IncomeRate")
		local info = Style.text(("🐾 %d animals · %s"):format(count, NumberFormat.cashPerSecond(if typeof(rate) == "string" then rate else "0")), 20, card)
		info.AnchorPoint = Vector2.new(0, 1)
		info.Position = UDim2.new(0, 16, 1, -12)
		info.TextXAlignment = Enum.TextXAlignment.Left
		local go = Style.button("Visit", Theme.Colors.Go, 130, card)
		go.AnchorPoint = Vector2.new(1, 0.5)
		go.Position = UDim2.new(1, -14, 0.5, 0)
		go.Activated:Connect(function()
			if visitRemote then
				visitRemote:FireServer(e.slot)
			end
			VisitPanel.toggle(false)
		end)
		card.Parent = list
		if not firstButton then
			firstButton = go
		end
	end
end

function VisitPanel.toggle(open: boolean?)
	local want = if open == nil then not gui.Enabled else open
	if want then
		Windows.opening("Visit")
		rebuild()
	end
	gui.Enabled = want
	if want then
		Windows.select(firstButton)
	elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
end

local function buildBanner()
	local bannerGui = Instance.new("ScreenGui")
	bannerGui.Name = "VisitBanner"
	bannerGui.ResetOnSpawn = false
	bannerGui.DisplayOrder = 5
	bannerGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	bannerGui.Enabled = false
	local sheet = Style.sheet("Banner", bannerGui)
	sheet.AnchorPoint = Vector2.new(0.5, 0)
	sheet.Position = UDim2.new(0.5, 0, 0, 70)
	sheet.Size = UDim2.fromOffset(470, 72)
	local fit = Instance.new("UIScale")
	fit.Parent = sheet
	local text = Style.text("Visiting", 24, sheet, Color3.fromHex("#FFE14D"))
	text.AnchorPoint = Vector2.new(0, 0.5)
	text.Position = UDim2.new(0, 18, 0.5, 0)
	text.Size = UDim2.new(1, -190, 0.8, 0)
	text.TextXAlignment = Enum.TextXAlignment.Left
	local home = Style.button("Go home", Theme.Colors.Good, 150, sheet)
	home.AnchorPoint = Vector2.new(1, 0.5)
	home.Position = UDim2.new(1, -12, 0.5, 0)
	home.Activated:Connect(function()
		if homeRemote then
			homeRemote:FireServer()
		end
	end)
	bannerGui.Parent = player:WaitForChild("PlayerGui")
	local function rescale()
		local cam = Workspace.CurrentCamera
		if cam then
			fit.Scale = math.clamp(cam.ViewportSize.X / 560, 0.6, 1)
		end
	end
	rescale()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	local function refresh()
		local name = player:GetAttribute("VisitingName")
		local visiting = player:GetAttribute("Visiting") ~= nil
		bannerGui.Enabled = visiting
		if visiting then
			text.Text = ("Visiting %s's habitat"):format(tostring(name or "a"))
		end
	end
	player:GetAttributeChangedSignal("Visiting"):Connect(refresh)
	player:GetAttributeChangedSignal("VisitingName"):Connect(refresh)
	refresh()
end

function VisitPanel.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "Visit"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 8
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local win = Kit.window("Visit", "home", "blue", Vector2.new(620, 520))
	win.frame.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = win.frame
	Scale.fitWindow(fit, Vector2.new(700, 600), 0.45, 1.1) -- safe-area aware (B5)
	win.close.Activated:Connect(function()
		VisitPanel.toggle(false)
	end)
	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(16, 16)
	list.Size = UDim2.new(1, -32, 1, -32)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 8
	local layout = Style.list(list, false, 12)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = win.body
	empty = Style.text("No one else is here yet.\nInvite a friend to visit their habitat!", 24, win.body)
	empty.AnchorPoint = Vector2.new(0.5, 0.5)
	empty.Position = UDim2.fromScale(0.5, 0.5)
	gui.Parent = player:WaitForChild("PlayerGui")
	Windows.register("Visit", function()
		if gui.Enabled then
			VisitPanel.toggle(false)
		end
	end)
	buildBanner()
	task.spawn(function()
		visitRemote = Remotes.get("VisitPlot") :: RemoteEvent
		homeRemote = Remotes.get("ReturnToPlot") :: RemoteEvent
		local result = Remotes.get("VisitResult") :: RemoteEvent
		result.OnClientEvent:Connect(function(ok, reason, ownerName)
			if ok then
				Toast.show(("Welcome to %s's habitat! Tap an animal to look at it."):format(tostring(ownerName)), 4)
			else
				Toast.show(tostring(reason))
			end
		end)
	end)
	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape) then
			VisitPanel.toggle(false)
		end
	end)
	print("[Client] VisitPanel ready")
end

return VisitPanel
