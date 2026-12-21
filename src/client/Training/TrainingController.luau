--!strict
-- TrainingController: the personal Target Practice on the client (V7 §8, §9 "Training"). More
-- Range = farther areas you can cast into; upgrade the target (panel or the board beside it) for more.
--   * ProximityPrompt on your own station pad: Train (tap / click / E / X) or Leave
--   * Folk Stud panel while training: Range, Range per cast, station + multiplier, progress to the
--     next biome, Upgrade (next station, price) and Leave (also B / Esc)
--   * each server tick (TrainingUpdate): a carrot arcs from your hand to the practice target and
--     back, and "+N Range" floats up from the target
-- Reads attributes Training, TrainInfo (JSON), Range, Cash, PlotId. The server decides everything.

local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)

local Client = script.Parent.Parent
local Theme = require(Client.UI.Theme)
local Style = require(Client.UI.Style)
local Toast = require(Client.UI.Toast)

local TrainingController = {}

local player = Players.LocalPlayer
local remotes: { [string]: RemoteEvent } = {}
local gui: ScreenGui
local rangeText: TextLabel
local gainText: TextLabel
local stationText: TextLabel
local nextText: TextLabel
local bar: Frame
local upgradeButton: TextButton
local prompt: ProximityPrompt? = nil
local target: Model? = nil

local function info(): any?
	local raw = player:GetAttribute("TrainInfo")
	if typeof(raw) ~= "string" then
		return nil
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok then decoded else nil
end

local function refresh()
	local training = player:GetAttribute("Training") == true
	gui.Enabled = training
	if prompt then
		prompt.ActionText = if training then "Leave" else "Train"
	end
	if not training then
		return
	end
	local i = info()
	if not i then
		return
	end
	local r = player:GetAttribute("Range")
	rangeText.Text = "🎯 " .. NumberFormat.short(if typeof(r) == "string" then r else "0") .. " Range"
	gainText.Text = ("+%s Range / cast"):format(NumberFormat.short(tostring(i.gain)))
	stationText.Text = ("🎯 %s target  ×%s Range"):format(tostring(i.stationName), tostring(i.multiplier))
	if i.nextBiome then
		nextText.Text = ("Cast into %s: %s more Range"):format(tostring(i.nextBiome), NumberFormat.short(tostring(i.remaining)))
	else
		nextText.Text = "Every area is in range"
	end
	bar.Size = UDim2.fromScale(math.clamp(tonumber(i.progress) or 0, 0, 1), 1)
	local nextSt = i.nextStation
	if nextSt then
		local cash = player:GetAttribute("Cash")
		local affordable = typeof(cash) == "string" and BigNum.gte(cash, tostring(nextSt.price))
		Style.setButtonText(upgradeButton, ("%s ×%s · %s"):format(tostring(nextSt.name), tostring(nextSt.multiplier), NumberFormat.cash(tostring(nextSt.price))))
		upgradeButton.BackgroundColor3 = if affordable then Theme.Colors.Good else Color3.fromHex("#9A9A9A")
		upgradeButton.Visible = true
	else
		upgradeButton.Visible = false
	end
end

local function buildPanel()
	gui = Instance.new("ScreenGui")
	gui.Name = "TrainingPanel"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.DisplayOrder = 6
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local sheet = Style.sheet("Sheet", gui)
	sheet.AnchorPoint = Vector2.new(0.5, 1)
	sheet.Position = UDim2.new(0.5, 0, 1, -110)
	sheet.Size = UDim2.fromOffset(440, 230)
	local fit = Instance.new("UIScale")
	fit.Parent = sheet
	local camera = Workspace.CurrentCamera
	if camera then
		local v = camera.ViewportSize
		fit.Scale = math.clamp(math.min(v.X / 900, v.Y / 600), 0.6, 1.1)
	end
	local title = Style.text("TRAINING", 36, sheet)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.new(0.5, 0, 0, -4)
	title.ZIndex = 3
	rangeText = Style.text("", 30, sheet, Color3.fromHex("#BFE4FF"))
	rangeText.Position = UDim2.fromOffset(18, 24)
	gainText = Style.text("", 22, sheet, Color3.fromHex("#7BE83A"))
	gainText.Position = UDim2.fromOffset(18, 64)
	stationText = Style.text("", 20, sheet, Color3.fromHex("#FFE14D"))
	stationText.Position = UDim2.fromOffset(18, 94)
	nextText = Style.text("", 18, sheet)
	nextText.Position = UDim2.fromOffset(18, 122)
	-- progress bar: white track, black outline, vivid fill (Folk Stud rule: tracks are white)
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(18, 150)
	track.Size = UDim2.new(1, -36, 0, 16)
	track.BackgroundColor3 = Color3.new(1, 1, 1)
	Style.corner(track, 8)
	Style.outline(track, 3)
	bar = Instance.new("Frame")
	bar.BackgroundColor3 = Color3.fromHex("#2F9BFF")
	bar.Size = UDim2.fromScale(0, 1)
	Style.corner(bar, 8)
	bar.Parent = track
	track.Parent = sheet
	local leave = Style.button("Leave", Theme.Colors.Danger, 120, sheet)
	leave.Position = UDim2.new(0, 84, 1, -32)
	leave.Activated:Connect(function()
		if remotes.StopTraining then
			remotes.StopTraining:FireServer()
		end
	end)
	upgradeButton = Style.button("Upgrade", Theme.Colors.Good, 250, sheet)
	upgradeButton.Position = UDim2.new(1, -140, 1, -32)
	upgradeButton.Activated:Connect(function()
		local i = info()
		if i and i.nextStation and remotes.BuyStation then
			remotes.BuyStation:FireServer(i.nextStation.tier)
		end
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

-- Carrot arc from the hand to the target and back; floating "+N Range" at the target.
local function playTick(gain: string)
	local character = player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("HumanoidRootPart"))
	local ring = target and target:FindFirstChild("Ring4")
	if not hand or not hand:IsA("BasePart") or not ring or not ring:IsA("BasePart") then
		return
	end
	local from = hand.Position
	local to = ring.Position
	if not ClientSettings.reducedMotion() then
		local carrot = Instance.new("Part")
		carrot.Anchored, carrot.CanCollide, carrot.CanQuery = true, false, false
		carrot.Size = Vector3.new(0.9, 0.9, 0.9)
		carrot.Color = Color3.fromHex("#FF8A1F")
		carrot.Material = Enum.Material.Plastic
		carrot.TopSurface = Enum.SurfaceType.Studs
		carrot.Parent = Workspace
		local t0 = os.clock()
		local conn: RBXScriptConnection? = nil
		conn = RunService.RenderStepped:Connect(function()
			local a = (os.clock() - t0) / 0.7
			if a >= 1 then
				carrot:Destroy()
				if conn then
					conn:Disconnect()
				end
				return
			end
			local leg = if a < 0.5 then a * 2 else (1 - a) * 2 -- out and back
			local p = from:Lerp(to, leg) + Vector3.new(0, math.sin(leg * math.pi) * 3, 0)
			carrot.CFrame = CFrame.new(p) * CFrame.Angles(a * 8, a * 5, 0)
		end)
	end
	if ClientSettings.get("numbers") == "off" then -- C5: Floating numbers off
		return
	end
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(160, 40)
	board.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
	board.Adornee = ring
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	local text = Style.text("+" .. NumberFormat.short(gain) .. " Range", 30, board, Color3.fromHex("#7BE83A"))
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	board.Parent = ring
	TweenService:Create(board, TweenInfo.new(0.9), { StudsOffsetWorldSpace = Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(text, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	task.delay(0.95, function()
		board:Destroy()
	end)
end

local function setupPlot()
	if prompt then
		prompt:Destroy()
		prompt = nil
	end
	local plotId = player:GetAttribute("PlotId")
	if typeof(plotId) ~= "number" then
		return
	end
	local world = Workspace:WaitForChild("World", 30)
	local plots = world and world:WaitForChild("Plots", 10)
	local plot = plots and plots:WaitForChild("Plot_" .. plotId, 10)
	local padPart = plot and plot:WaitForChild("StationPad", 10)
	local t = plot and plot:WaitForChild("PracticeTarget", 10)
	target = if t and t:IsA("Model") then t else nil
	if not padPart or not padPart:IsA("BasePart") then
		return
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = "TrainPrompt"
	p.ObjectText = "Target Practice"
	p.ActionText = "Train"
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.Parent = padPart
	p.Triggered:Connect(function()
		if player:GetAttribute("Training") then
			if remotes.StopTraining then
				remotes.StopTraining:FireServer()
			end
		elseif remotes.StartTraining then
			remotes.StartTraining:FireServer()
		end
	end)
	prompt = p
	refresh()
end

function TrainingController.start()
	buildPanel()
	task.spawn(function()
		for _, name in { "StartTraining", "StopTraining", "BuyStation", "TrainingResult", "TrainingUpdate" } do
			remotes[name] = Remotes.get(name) :: RemoteEvent
		end
		if remotes.TrainingResult then
			remotes.TrainingResult.OnClientEvent:Connect(function(action, ok, reason)
				if typeof(reason) == "string" then
					Toast.show(reason)
				elseif ok and action == "buy" then
					Toast.show("Target upgraded! More Range per second")
				end
			end)
		end
		if remotes.TrainingUpdate then
			remotes.TrainingUpdate.OnClientEvent:Connect(function(gain)
				if typeof(gain) == "string" then
					playTick(gain)
				end
			end)
		end
	end)
	for _, attr in { "Training", "TrainInfo", "Range", "Cash" } do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	player:GetAttributeChangedSignal("PlotId"):Connect(function()
		task.spawn(setupPlot)
	end)
	task.spawn(setupPlot)
	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape) then
			if remotes.StopTraining then
				remotes.StopTraining:FireServer()
			end
		end
	end)
end

return TrainingController
