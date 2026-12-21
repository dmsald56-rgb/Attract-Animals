--!strict
-- AdventPanel: the Christmas Advent Calendar window (owner, 2026-12-02). 24 doors in a 6 × 4
-- grid: opened doors show their present, today's door glows gold with "OPEN!", the rest are
-- wrapped gifts with their number. Footer: countdown to the next door. The server decides the
-- day and grants the reward (AdventService); this only requests and shows.
-- Player attributes: AdventActive, AdventOpened, AdventReady, AdventNextAt, AdventNextCash.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local AdventConfig = require(Shared.Config.Advent)
local NumberFormat = require(Shared.Core.NumberFormat)

local Style = require(script.Parent.Style)
local Scale = require(script.Parent.Scale)
local Kit = require(script.Parent.Kit)
local Toast = require(script.Parent.Toast)
local Windows = require(script.Parent.Windows)

local AdventPanel = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local grid: Frame
local footer: TextLabel
local claimRemote: RemoteEvent? = nil
local doorButtons: { TextButton } = {}

local RED, GREEN, GOLD = Color3.fromHex("#D7263D"), Color3.fromHex("#1F9E55"), Color3.fromHex("#FFC83D")

local function presentText(i: number): string
	local d = AdventConfig.DOORS[i]
	local parts = {}
	if d.cashPct then
		table.insert(parts, "💰")
	end
	if d.lucky then
		table.insert(parts, "🍀×" .. d.lucky)
	end
	return table.concat(parts, " ")
end

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return ("%02d:%02d:%02d"):format(seconds // 3600, (seconds // 60) % 60, seconds % 60)
end

local function refresh()
	if not gui or not gui.Enabled then
		return
	end
	local opened = tonumber(player:GetAttribute("AdventOpened")) or 0
	local ready = player:GetAttribute("AdventReady") == true
	local active = player:GetAttribute("AdventActive") == true
	for i, b in doorButtons do
		local isNext = i == opened + 1
		local label = b:FindFirstChild("Label") :: TextLabel?
		local sub = b:FindFirstChild("Sub") :: TextLabel?
		if i <= opened then
			b.BackgroundColor3 = Color3.fromHex("#F4EFE6")
			if label then
				label.Text = presentText(i)
				label.TextColor3 = Color3.fromHex("#2A2A2A")
			end
			if sub then
				sub.Text = "Day " .. i .. " ✓"
			end
		elseif isNext and ready then
			b.BackgroundColor3 = GOLD
			if label then
				label.Text = "OPEN!"
				label.TextColor3 = Color3.new(1, 1, 1)
			end
			if sub then
				sub.Text = "Day " .. i
			end
		else
			b.BackgroundColor3 = if i % 2 == 0 then GREEN else RED
			if label then
				label.Text = "🎁"
				label.TextColor3 = Color3.new(1, 1, 1)
			end
			if sub then
				sub.Text = tostring(i)
			end
		end
	end
	if not active then
		footer.Text = "The Advent Calendar opens on 1 December"
	elseif opened >= #AdventConfig.DOORS then
		footer.Text = "Every door opened - Merry Christmas! 🎄"
	elseif ready then
		local cash = player:GetAttribute("AdventNextCash")
		local d = AdventConfig.DOORS[opened + 1]
		local bits = {}
		if typeof(cash) == "string" and cash ~= "0" then
			table.insert(bits, NumberFormat.cash(cash))
		end
		if d.lucky then
			table.insert(bits, d.lucky .. " Lucky Snipe" .. (if d.lucky > 1 then "s" else ""))
		end
		footer.Text = ("Door %d is ready: %s!"):format(opened + 1, table.concat(bits, " + "))
	else
		local nextAt = tonumber(player:GetAttribute("AdventNextAt")) or 0
		footer.Text = "Next door in " .. clock(nextAt - Workspace:GetServerTimeNow())
	end
end

function AdventPanel.toggle(open: boolean?)
	local want = if open == nil then not gui.Enabled else open
	if want then
		Windows.opening("Advent")
	end
	gui.Enabled = want
	if want then
		refresh()
		local opened = tonumber(player:GetAttribute("AdventOpened")) or 0
		Windows.select(doorButtons[math.clamp(opened + 1, 1, #doorButtons)])
	else
		GuiService.SelectedObject = nil
	end
end

local function door(i: number)
	local b = Instance.new("TextButton")
	b.Name = "Door" .. i
	b.LayoutOrder = i
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = RED
	Style.corner(b, 12)
	Style.outline(b, 4)
	local ribbonV = Instance.new("Frame") -- gift ribbon
	ribbonV.BackgroundColor3 = GOLD
	ribbonV.BackgroundTransparency = 0.35
	ribbonV.BorderSizePixel = 0
	ribbonV.AnchorPoint = Vector2.new(0.5, 0)
	ribbonV.Position = UDim2.fromScale(0.5, 0)
	ribbonV.Size = UDim2.new(0, 10, 1, 0)
	ribbonV.Parent = b
	local label = Style.text("🎁", 30, b)
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.42)
	label.ZIndex = 3
	local sub = Style.text(tostring(i), 18, b)
	sub.Name = "Sub"
	sub.AnchorPoint = Vector2.new(0.5, 1)
	sub.Position = UDim2.new(0.5, 0, 1, -4)
	sub.ZIndex = 3
	local scale = Instance.new("UIScale")
	scale.Parent = b
	b.Activated:Connect(function()
		local opened = tonumber(player:GetAttribute("AdventOpened")) or 0
		if i <= opened then
			Toast.show(("Day %d already opened"):format(i))
		elseif i > opened + 1 then
			Toast.show(("Open door %d first - one door a day"):format(opened + 1))
		elseif player:GetAttribute("AdventReady") ~= true then
			Toast.show("Come back tomorrow for the next door")
		elseif claimRemote then
			scale.Scale = 1.25
			TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			claimRemote:FireServer()
		end
	end)
	b.Parent = grid
	doorButtons[i] = b
end

function AdventPanel.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "Advent"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 8
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local win = Kit.window("Advent Calendar", "calendar", "red", Vector2.new(760, 600))
	win.frame.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = win.frame
	Scale.fitWindow(fit, Vector2.new(840, 680), 0.4, 1.1) -- safe-area aware (B5)
	win.close.Activated:Connect(function()
		AdventPanel.toggle(false)
	end)
	local body = win.body
	local banner = Style.text("🎄 A present every day you play! 🎄", 24, body, Color3.fromHex("#FFE14D"))
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 6)
	grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(16, 44)
	grid.Size = UDim2.new(1, -32, 1, -104)
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.new(1 / 6, -10, 0.25, -10)
	gl.CellPadding = UDim2.fromOffset(10, 10)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = grid
	grid.Parent = body
	for i = 1, #AdventConfig.DOORS do
		door(i)
	end
	footer = Style.text("", 22, body)
	footer.AnchorPoint = Vector2.new(0.5, 1)
	footer.Position = UDim2.new(0.5, 0, 1, -14)
	gui.Parent = player:WaitForChild("PlayerGui")
	Windows.register("Advent", function()
		if gui.Enabled then
			AdventPanel.toggle(false)
		end
	end)
	for _, attr in { "AdventOpened", "AdventReady", "AdventActive", "AdventNextCash" } do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	task.spawn(function()
		claimRemote = Remotes.get("ClaimAdvent") :: RemoteEvent
		local result = Remotes.get("AdventResult") :: RemoteEvent
		result.OnClientEvent:Connect(function(ok, reason, doorNo, cash, lucky)
			if not ok then
				Toast.show(tostring(reason))
				return
			end
			local bits = {}
			if typeof(cash) == "string" and cash ~= "0" then
				table.insert(bits, "+" .. NumberFormat.cash(cash))
			end
			if typeof(lucky) == "number" and lucky > 0 then
				table.insert(bits, ("+%d Lucky Snipe%s"):format(lucky, if lucky > 1 then "s" else ""))
			end
			Toast.show(("🎁 Day %s: %s"):format(tostring(doorNo), table.concat(bits, "  ")), 4)
		end)
	end)
	-- countdown tick while open (once a second, only when visible)
	task.spawn(function()
		while true do
			task.wait(1)
			if gui.Enabled then
				refresh()
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape) then
			AdventPanel.toggle(false)
		end
	end)
	print("[Client] AdventPanel ready")
end

return AdventPanel
