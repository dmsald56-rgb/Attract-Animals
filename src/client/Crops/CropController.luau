--!strict
-- CropController: input for the player's own crop beds. Each bed gets a ProximityPrompt, which
-- works the same with touch (tap), mouse (click or E) and controller (X): "Plant Carrot" on an
-- empty bed, hold "Store" on a planted one. Empty beds glow gold while a plant is waiting to be
-- placed. New crops pop in with a quick scale (skipped with reduced motion). The server decides
-- everything; failures show a short toast. Reads: Player attributes PlotId, PlantToPlace,
-- PlantToPlaceName; bed attributes BedIndex, Plant.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ClientSettings = require(script.Parent.Parent.Settings.ClientSettings) -- C5 settings (D-065)
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Net.Remotes)
local Toast = require(script.Parent.Parent.UI.Toast)

local CropController = {}

local player = Players.LocalPlayer
local connections: { RBXScriptConnection } = {}
local bedState: { [BasePart]: { prompt: ProximityPrompt, glow: Highlight, pulse: Tween? } } = {}

local plantRemote: RemoteEvent? = nil
local storeRemote: RemoteEvent? = nil

local function clear()
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	for _, s in bedState do
		if s.pulse then
			s.pulse:Cancel()
		end
		s.prompt:Destroy()
		s.glow:Destroy()
	end
	table.clear(bedState)
end

local function refreshBed(bed: BasePart)
	local s = bedState[bed]
	if not s then
		return
	end
	local planted = bed:GetAttribute("Plant")
	local toPlace = player:GetAttribute("PlantToPlace")
	if planted then
		s.prompt.ActionText = "Store"
		s.prompt.HoldDuration = 0.4
		s.prompt.Enabled = true
	elseif toPlace then
		s.prompt.ActionText = "Plant " .. tostring(player:GetAttribute("PlantToPlaceName") or toPlace)
		s.prompt.HoldDuration = 0
		s.prompt.Enabled = true
	else
		s.prompt.Enabled = false
	end
	local glow = planted == nil and toPlace ~= nil
	s.glow.Enabled = glow
	if glow and not s.pulse and not ClientSettings.reducedMotion() then
		s.glow.FillTransparency = 0.75
		s.pulse = TweenService:Create(s.glow, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { FillTransparency = 0.35 })
		s.pulse:Play()
	elseif not glow and s.pulse then
		s.pulse:Cancel()
		s.pulse = nil
	end
end

local function refreshAll()
	for bed in bedState do
		refreshBed(bed)
	end
end

local function popIn(model: Instance)
	if not model:IsA("Model") or ClientSettings.reducedMotion() then
		return
	end
	local scale = Instance.new("NumberValue")
	scale.Value = 0.3
	model:ScaleTo(0.3)
	local conn = scale.Changed:Connect(function(v)
		if model.Parent then
			model:ScaleTo(math.max(v, 0.05))
		end
	end)
	local tween = TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
	tween.Completed:Once(function()
		conn:Disconnect()
		scale:Destroy()
	end)
	tween:Play()
end

local function toast(text: string)
	Toast.show(text)
end

local function setup()
	clear()
	local plotId = player:GetAttribute("PlotId")
	if typeof(plotId) ~= "number" then
		return
	end
	local world = Workspace:WaitForChild("World", 30)
	local plots = world and world:WaitForChild("Plots", 10)
	local plot = plots and plots:WaitForChild("Plot_" .. plotId, 10)
	local beds = plot and plot:WaitForChild("Beds", 10)
	local items = plot and plot:WaitForChild("Items", 10)
	if not beds or not items then
		warn("[CropController] Could not find the crop beds of plot " .. tostring(plotId))
		return
	end
	for _, bed in beds:GetChildren() do
		if bed:IsA("BasePart") then
			local index = bed:GetAttribute("BedIndex")
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "CropPrompt"
			prompt.ObjectText = "Crop bed"
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
			prompt.MaxActivationDistance = 14
			prompt.RequiresLineOfSight = false
			prompt.ClickablePrompt = true
			prompt.Parent = bed
			local glow = Instance.new("Highlight")
			glow.Name = "BedGlow"
			glow.Adornee = bed
			glow.FillColor = Color3.fromHex("#FFC83D")
			glow.OutlineColor = Color3.new(1, 1, 1)
			glow.DepthMode = Enum.HighlightDepthMode.Occluded
			glow.Enabled = false
			glow.Parent = bed
			bedState[bed] = { prompt = prompt, glow = glow, pulse = nil }
			table.insert(connections, prompt.Triggered:Connect(function()
				if bed:GetAttribute("Plant") then
					if storeRemote then
						storeRemote:FireServer(index)
					end
				elseif plantRemote then
					plantRemote:FireServer(index)
				end
			end))
			table.insert(connections, bed:GetAttributeChangedSignal("Plant"):Connect(function()
				refreshBed(bed)
			end))
		end
	end
	table.insert(connections, items.ChildAdded:Connect(function(child)
		if string.sub(child.Name, 1, 5) == "Crop_" then
			popIn(child)
		end
	end))
	refreshAll()
end

function CropController.start()
	task.spawn(function()
		plantRemote = Remotes.get("PlantCrop")
		storeRemote = Remotes.get("StoreCrop")
		local resultRemote = Remotes.get("CropResult")
		if resultRemote then
			resultRemote.OnClientEvent:Connect(function(_action, ok, reason)
				if not ok and typeof(reason) == "string" then
					toast(reason)
				end
			end)
		end
	end)
	player:GetAttributeChangedSignal("PlotId"):Connect(function()
		task.spawn(setup)
	end)
	for _, name in { "PlantToPlace", "PlantToPlaceName" } do
		player:GetAttributeChangedSignal(name):Connect(refreshAll)
	end
	task.spawn(setup)
end

return CropController
