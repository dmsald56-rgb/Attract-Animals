--!strict
-- CarryService: after a catch the player carries the new animal home (owner, 2026-12-02). The
-- animal is already safely in the bag (Catch.apply); carrying is only a runtime view: Player
-- attribute Carrying = animal id (CarryName = display name) and a model welded in front of the
-- character, visible to everyone. Placing it (PlaceAnimal / PlaceBest) or DropCarry ends it;
-- so do respawning, a new cast and leaving. Nothing here grants or saves anything.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local QualityConfig = require(Shared.Config.Quality)
local Species = require(Shared.Config.Catalog.Species)
local VoxelRegistry = require(Shared.Voxel.Registry)
local ModelBuild = require(Shared.Voxel.ModelBuild)
local WildModels = require(Shared.WildModels)

local Server = script.Parent.Parent
local NetService = require(Server.Net.NetService)

local CarryService = {}

local CARRY_HEIGHT = 2.4 -- studs for a Normal-size animal held in front of the chest
local SIZE_SCALE: { [string]: number } = {}
for _, s in QualityConfig.SIZES do
	SIZE_SCALE[s.id] = s.scale
end

local function removeModel(player: Player)
	local character = player.Character
	local old = character and character:FindFirstChild("CarriedPet")
	if old then
		old:Destroy()
	end
end

function CarryService.clear(player: Player)
	removeModel(player)
	player:SetAttribute("Carrying", nil)
	player:SetAttribute("CarryName", nil)
end

local function build(speciesId: string): Model?
	local voxel = VoxelRegistry[speciesId]
	if voxel then
		local ok, model = pcall(ModelBuild, voxel.data, CFrame.new(), speciesId)
		return if ok then model else nil
	end
	local ok, model = pcall(WildModels.build, speciesId)
	if not ok then
		return nil
	end
	-- graybox models are loose anchored parts: weld them together
	local first = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if first then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p ~= first then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = first, p
				w.Parent = p
			end
		end
		model.PrimaryPart = first
	end
	return model
end

-- Starts carrying `animalId` (a record of `speciesId`, size `size`).
function CarryService.begin(player: Player, animalId: string, speciesId: string, size: string)
	CarryService.clear(player)
	player:SetAttribute("Carrying", animalId)
	local s = Species.byId[speciesId]
	player:SetAttribute("CarryName", if s then s.name else speciesId)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	local model = build(speciesId)
	if not model or not model.PrimaryPart then
		return
	end
	model.Name = "CarriedPet"
	local extents = model:GetExtentsSize()
	local shown = CARRY_HEIGHT * math.clamp((SIZE_SCALE[size] or 1) ^ 0.7, 0.9, 2.6)
	model:ScaleTo(model:GetScale() * shown / math.max(extents.Y, 0.1))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		end
	end
	-- held at chest height in front of the player, facing the same way
	local hold = CFrame.new(0, 0.2 - shown * 0.35, -1.7)
	model:PivotTo(root.CFrame * hold)
	local weld = Instance.new("Weld")
	weld.Name = "CarryWeld"
	weld.Part0 = root
	weld.Part1 = model.PrimaryPart
	weld.C0 = root.CFrame:ToObjectSpace(model.PrimaryPart.CFrame)
	weld.Parent = model.PrimaryPart
	model.Parent = character
end

-- If the carried animal is now placed (or gone), stop carrying it.
function CarryService.sync(player: Player, profile: any)
	local id = player:GetAttribute("Carrying")
	if typeof(id) ~= "string" then
		return
	end
	local record = profile and profile.animals and profile.animals[id]
	if not record or record.placed then
		CarryService.clear(player)
	end
end

function CarryService.Start()
	local function watch(player: Player)
		player.CharacterRemoving:Connect(function()
			player:SetAttribute("Carrying", nil)
			player:SetAttribute("CarryName", nil)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	NetService.on("DropCarry", function(player: Player)
		-- No payload; the animal simply stays in the bag.
		CarryService.clear(player)
	end)
	print("[CarryService] ready")
end

return CarryService
