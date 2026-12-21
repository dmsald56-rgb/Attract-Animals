--!strict
-- CropService: the only code that changes a player's crop beds and bait (rules in Shared/Core/Crops).
--   * grants the free starter carrot once (profile.grants.starter_carrot)
--   * validates PlantCrop / StoreCrop / EquipBait (types, own plot, distance, rate limits via
--     NetService), commits to the profile, then rebuilds the bed models
--   * publishes Player attributes: EquippedBait, BaitName, BaitTier, PlantToPlace (the Hint line
--     belongs to FirstSessionService)
--   * marks each bed part with attribute Plant (plant id) so clients can show the right prompt
-- Plants grow instantly; bait is permanent once a plant has been placed.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Gear = require(Shared.Config.Catalog.Gear)
local WorldConfig = require(Shared.Config.World)
local Crops = require(Shared.Core.Crops)
local MapLayout = require(Shared.Core.MapLayout)
local CropModels = require(Shared.CropModels)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local PlotService = require(Server.Plots.PlotService)
local NetService = require(Server.Net.NetService)
local Guard = require(Server.Net.Guard)
local WorldBuilder = require(Server.World.WorldBuilder)

local CropService = {}

local BEDS = MapLayout.beds(WorldConfig)
local rules = Crops.new({ bait = Gear.bait, bedCount = #BEDS })
local MAX_DISTANCE = 40 -- studs from the bed; the prompt itself only shows within 14

type Active = { plot: WorldBuilder.PlotInfo, profile: any }
local active: { [Player]: Active } = {}
local loaded: { [Player]: any } = {}

local function bedPart(plot: WorldBuilder.PlotInfo, index: number): BasePart?
	local beds = plot.folder:FindFirstChild("Beds")
	-- lihfolk-ignore: findfirstchild-chain (nil-checked by `beds and`)
	return beds and beds:FindFirstChild("Bed_" .. index) :: BasePart?
end

local function render(plot: WorldBuilder.PlotInfo, state: Crops.CropState?)
	local items = plot.folder:FindFirstChild("Items")
	if not items then
		warn("[CropService] Plot has no Items folder: " .. plot.folder:GetFullName())
		return
	end
	for _, bed in BEDS do
		local part = bedPart(plot, bed.index)
		local plantId = if state then state.beds[tostring(bed.index)] else nil
		local name = "Crop_" .. bed.index
		local existing = items:FindFirstChild(name) :: Model?
		if existing and existing:GetAttribute("PlantId") ~= plantId then
			existing:Destroy()
			existing = nil
		end
		if part then
			part:SetAttribute("Plant", plantId)
			if plantId and not existing then
				local top = part.CFrame * CFrame.new(0, part.Size.Y / 2, 0)
				local model = CropModels.build(plantId, CFrame.lookAt(top.Position, top.Position + Vector3.new(0, 0, 1)))
				model.Name = name
				model:SetAttribute("Bed", bed.index)
				model.Parent = items
			end
		end
	end
end

local function publish(player: Player, state: Crops.CropState)
	player:SetAttribute("EquippedBait", if state.equipped ~= "" then state.equipped else nil)
	player:SetAttribute("BaitName", if state.equipped ~= "" then rules.name(state.equipped) else nil)
	player:SetAttribute("BaitTier", rules.equippedTier(state))
	local best = rules.bestUnplaced(state)
	player:SetAttribute("PlantToPlace", best)
	player:SetAttribute("PlantToPlaceName", if best then rules.name(best) else nil)
	player:SetAttribute("PlantToPlaceCount", if best then rules.unplaced(state, best) else 0)
	-- Unlocked baits in tier order (for the tray's bait switch and the shop cards).
	local unlocked = {}
	for _, b in Gear.bait do
		if state.baitUnlocked[b.id] then
			table.insert(unlocked, b.id)
		end
	end
	player:SetAttribute("BaitsUnlocked", table.concat(unlocked, ","))
	-- Owned / planted counts per plant ("carrot=1,strawberry=2") for the plant shop cards.
	local owned, planted = {}, {}
	for _, b in Gear.bait do
		local n = state.owned[b.id] or 0
		if n > 0 then
			table.insert(owned, b.id .. "=" .. n)
		end
		local p = rules.placedCount(state, b.id)
		if p > 0 then
			table.insert(planted, b.id .. "=" .. p)
		end
	end
	player:SetAttribute("PlantsOwned", table.concat(owned, ","))
	player:SetAttribute("PlantsPlanted", table.concat(planted, ","))
	local equipped = if state.equipped ~= "" then state.equipped else nil
	local icon = nil
	for _, b in Gear.bait do
		if b.id == equipped then
			icon = b.icon
		end
	end
	player:SetAttribute("BaitIcon", icon)
end

local function activate(player: Player, plot: WorldBuilder.PlotInfo, profile: any)
	local state = profile.crops
	if not profile.grants.starter_carrot then
		rules.grant(state, "carrot")
		profile.grants.starter_carrot = true
		print(("[CropService] Granted %s the free carrot"):format(player.Name))
	end
	for _, note in rules.sanitize(state) do
		print(("[CropService] %s: %s"):format(player.Name, note))
	end
	active[player] = { plot = plot, profile = profile }
	render(plot, state)
	publish(player, state)
end

local function tryActivate(player: Player)
	local profile = loaded[player]
	local plot = PlotService.getPlot(player)
	if profile and plot and not active[player] then
		activate(player, plot, profile)
	end
end

local function result(player: Player, action: string, ok: boolean, reason: string?)
	NetService.fire("CropResult", player, action, ok, reason)
end

-- Shared request checks. Returns the session or nil (with the reason already sent).
local function session(player: Player, action: string): Active?
	local a = active[player]
	if not a or not DataService.canMutate(player) then
		result(player, action, false, "Your save isn't ready yet")
		return nil
	end
	return a
end

local function nearBed(player: Player, a: Active, index: number): boolean
	local character = player.Character
	-- lihfolk-ignore: findfirstchild-chain (nil-checked by `character and`)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local part = bedPart(a.plot, index)
	return root ~= nil and part ~= nil and (root.Position - part.Position).Magnitude <= MAX_DISTANCE
end

-- bed 1–6 = that bed (player must be near it); bed 0 = "any free bed" (the HUD carrot card:
-- planting into your own plot from anywhere gives no advantage, so no distance check).
local function onPlant(player: Player, bed: any, plantId: any)
	if not Guard.isInt(bed, 0, #BEDS) or (plantId ~= nil and not Guard.isString(plantId, 32)) then
		return -- malformed: drop silently
	end
	local a = session(player, "plant")
	if not a then
		return
	end
	local state = a.profile.crops
	if bed == 0 then
		local free = rules.firstEmptyBed(state)
		if not free then
			return result(player, "plant", false, "All your crop beds are full")
		end
		bed = free
	elseif not nearBed(player, a, bed) then
		return result(player, "plant", false, "Walk closer to your crop beds")
	end
	local chosen = plantId or rules.bestUnplaced(state)
	if not chosen then
		return result(player, "plant", false, "You have no plants to place")
	end
	local ok, reason, info = rules.plant(state, bed, chosen)
	if not ok then
		return result(player, "plant", false, reason)
	end
	render(a.plot, state)
	publish(player, state)
	print(("[CropService] %s planted %s in bed %d%s"):format(player.Name, chosen, bed, if info and info.unlocked then " (bait unlocked)" else ""))
	result(player, "plant", true, nil)
end

local function onStore(player: Player, bed: any)
	if not Guard.isInt(bed, 1, #BEDS) then
		return
	end
	local a = session(player, "store")
	if not a then
		return
	end
	if not nearBed(player, a, bed) then
		return result(player, "store", false, "Walk closer to your crop beds")
	end
	local state = a.profile.crops
	local ok, reason = rules.store(state, bed)
	if not ok then
		return result(player, "store", false, reason)
	end
	render(a.plot, state)
	publish(player, state)
	print(("[CropService] %s stored the plant from bed %d (bait kept)"):format(player.Name, bed))
	result(player, "store", true, nil)
end

local function onEquip(player: Player, plantId: any)
	if not Guard.isString(plantId, 32) then
		return
	end
	local a = session(player, "equip")
	if not a then
		return
	end
	local state = a.profile.crops
	local ok, reason = rules.equip(state, plantId)
	if ok then
		publish(player, state)
	end
	result(player, "equip", ok, reason)
end

function CropService.Start()
	DataService.onLoaded(function(player, profile)
		loaded[player] = profile
		tryActivate(player)
	end)
	PlotService.onAssigned(function(player)
		tryActivate(player)
	end)
	PlotService.onReleased(function(player, plot)
		active[player] = nil
		render(plot, nil)
	end)
	Players.PlayerRemoving:Connect(function(player)
		loaded[player] = nil
		active[player] = nil
	end)
	NetService.on("PlantCrop", onPlant)
	NetService.on("StoreCrop", onStore)
	NetService.on("EquipBait", onEquip)
	print("[CropService] ready")
end

-- Re-publishes crop attributes after another service changed `crops` (plant purchases).
function CropService.refresh(player: Player)
	local a = active[player]
	if a then
		publish(player, a.profile.crops)
	end
end

-- Crop state for other services (casting reads the equipped bait tier).
function CropService.equippedTier(player: Player): number
	local a = active[player]
	return if a then rules.equippedTier(a.profile.crops) else 0
end

return CropService
