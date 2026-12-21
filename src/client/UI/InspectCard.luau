--!strict
-- InspectCard (B5): tap / click a resident animal (yours or one you're visiting) to see a small
-- read-only card: name, rarity, size, mutation, $/s. Controller: ButtonY looks at the nearest
-- resident within 24 studs. Data comes from the resident node attributes HabitatService sets
-- (Species, SpeciesName, Grade, Size, Mutation, Rate). Not while casting (the cast owns taps).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local QualityConfig = require(Shared.Config.Quality)
local NumberFormat = require(Shared.Core.NumberFormat)

local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Style)

local Client = script.Parent.Parent
local WildView = require(Client.Wildlife.WildView)

local InspectCard = {}

local player = Players.LocalPlayer
local HIDE_AFTER = 5
local PAD_RANGE = 24

local SIZE_NAME: { [string]: string } = {}
for _, s in QualityConfig.SIZES do
	SIZE_NAME[s.id] = s.name
end
local FLAG_NAME: { [string]: string } = {}
for _, f in QualityConfig.FLAGS do
	FLAG_NAME[f.id] = f.name
end

-- Resident node (not wild) for a model hit by a ray, or nil.
local function residentFor(part: Instance): Configuration?
	for node, rec in WildView.all() do
		if part:IsDescendantOf(rec.model) then
			return if node:GetAttribute("AnimalId") ~= nil then node else nil
		end
	end
	return nil
end

local function nearestResident(): Configuration?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local best, bestD = nil, PAD_RANGE
	for node, rec in WildView.all() do
		if node:GetAttribute("AnimalId") ~= nil and rec.model.Parent then
			local d = (rec.model:GetPivot().Position - root.Position).Magnitude
			if d < bestD then
				best, bestD = node, d
			end
		end
	end
	return best
end

function InspectCard.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "InspectCard"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	local sheet = Style.sheet("Card", gui)
	sheet.AnchorPoint = Vector2.new(1, 0.5)
	sheet.Position = UDim2.new(1, -16, 0.45, 0)
	sheet.Size = UDim2.fromOffset(300, 196)
	local fit = Instance.new("UIScale")
	fit.Parent = sheet
	local name = Style.text("Rabbit", 30, sheet)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 0, 12)
	local rarity = Style.text("Common", 24, sheet)
	rarity.AnchorPoint = Vector2.new(0.5, 0)
	rarity.Position = UDim2.new(0.5, 0, 0, 52)
	local traits = Style.text("Normal size", 20, sheet)
	traits.AnchorPoint = Vector2.new(0.5, 0)
	traits.Position = UDim2.new(0.5, 0, 0, 90)
	local rate = Style.text("$1/s", 26, sheet, Theme.Colors.Good)
	rate.AnchorPoint = Vector2.new(0.5, 1)
	rate.Position = UDim2.new(0.5, 0, 1, -14)
	gui.Parent = player:WaitForChild("PlayerGui")
	local function rescale()
		local cam = Workspace.CurrentCamera
		if cam then
			fit.Scale = math.clamp(math.min(cam.ViewportSize.X / 900, cam.ViewportSize.Y / 600), 0.65, 1.1)
		end
	end
	rescale()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	local shownAt = 0
	local function show(node: Configuration)
		local grade = tonumber(node:GetAttribute("Grade")) or 1
		name.Text = tostring(node:GetAttribute("SpeciesName") or node:GetAttribute("Species") or "Animal")
		rarity.Text = QualityConfig.GRADES[grade] or "?"
		rarity.TextColor3 = Theme.Rarity[grade] or Color3.new(1, 1, 1)
		local bits = { SIZE_NAME[tostring(node:GetAttribute("Size"))] or "Normal size" }
		local m = node:GetAttribute("Mutation")
		if typeof(m) == "string" and FLAG_NAME[m] then
			table.insert(bits, FLAG_NAME[m])
		end
		traits.Text = table.concat(bits, " · ")
		local r = node:GetAttribute("Rate")
		rate.Text = NumberFormat.cashPerSecond(if typeof(r) == "string" then r else "0")
		gui.Enabled = true
		rescale()
		local target = fit.Scale
		fit.Scale = target * 0.85
		TweenService:Create(fit, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = target }):Play()
		local stamp = os.clock()
		shownAt = stamp
		task.delay(HIDE_AFTER, function()
			if shownAt == stamp then
				gui.Enabled = false
			end
		end)
	end

	local function busy(): boolean
		return player:GetAttribute("Casting") ~= nil or player:GetAttribute("Hatching") == true
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or busy() then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonY then
			local node = nearestResident()
			if node then
				show(node)
			end
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y) -- input positions exclude the top-bar inset
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { WildView.container() }
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, params)
		local node = hit and residentFor(hit.Instance)
		if node then
			show(node)
		end
	end)
	print("[Client] InspectCard ready")
end

return InspectCard
