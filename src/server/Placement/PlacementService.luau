--!strict
-- PlacementService: the only code that changes what stands on a plot.
--   * grants starter items once (profile.grants), keeps inventory in Player attributes Inv_<itemId>
--   * validates place / move / store requests with Shared/PlacementRules (same rules as the
--     client preview), then commits to the profile and builds/moves/removes the model
--   * grows berry bushes from their saved plantedAt time (Shared/BushGrowth) on the shared tick
-- Requests carry intent only (item, plot-local cell, rotation). Ownership, inventory, bounds,
-- occupancy and reachability are resolved here; no yields between validation and commit.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared.Config.Items)
local Features = require(Shared.Config.Features)
local Tuning = require(Shared.Config.Tuning)
local Grid = require(Shared.Grid)
local Reachability = require(Shared.Reachability)
local PlacementRules = require(Shared.PlacementRules)
local BushGrowth = require(Shared.BushGrowth)
local ItemModels = require(Shared.ItemModels)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local PlotService = require(Server.Plots.PlotService)
local NetService = require(Server.Net.NetService)
local SimulationService = require(Server.Sim.SimulationService)
local Guard = require(Server.Net.Guard)
local ProfileSchema = require(Server.Data.ProfileSchema)
local WorldBuilder = require(Server.World.WorldBuilder)

local PlacementService = {}

local rules = PlacementRules.new({ Grid = Grid, Reachability = Reachability, Items = Items.defs, Features = Features })

export type Active = {
	plot: WorldBuilder.PlotInfo,
	profile: ProfileSchema.Profile,
	models: { [number]: Model },
	featureModels: { [number]: Model },
}

local active: { [Player]: Active } = {}
local activatedCallbacks: { (Player, Active) -> () } = {}
local deactivatedCallbacks: { (Player) -> () } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function syncInventory(player: Player, profile: ProfileSchema.Profile)
	for _, itemId in Items.order do
		player:SetAttribute("Inv_" .. itemId, profile.inventory[itemId] or 0)
	end
end

local function addInventory(profile: ProfileSchema.Profile, itemId: string, amount: number)
	profile.inventory[itemId] = math.max(0, (profile.inventory[itemId] or 0) + amount)
end

local function grantStarters(player: Player, profile: ProfileSchema.Profile)
	for _, itemId in Tuning.StarterGrants do
		local def = Items.defs[itemId]
		local flag = def and def.starterFlag
		if flag and not profile.grants[flag] then
			profile.grants[flag] = true
			addInventory(profile, itemId, 1)
			print(("[PlacementService] Granted starter %s to %s"):format(itemId, player.Name))
		end
	end
end

-- Re-validates saved placements one by one; anything invalid goes back to the inventory,
-- so a bad save can never break a plot or lose an item.
local function sanitize(player: Player, profile: ProfileSchema.Profile)
	local maxId = 0
	local seen: { [number]: boolean } = {}
	-- Features first: they are animal-made and never move; drop only malformed records.
	local keptFeatures: { ProfileSchema.Feature } = {}
	for _, f in profile.plot.features do
		local def = type(f) == "table" and Features[f.kind] or nil
		if def and Guard.isInt(f.id, 1) and not seen[f.id] and Guard.isInt(f.x) and Guard.isInt(f.z) and Grid.fits(f.x, f.z, def.w, def.d, 0) then
			seen[f.id] = true
			maxId = math.max(maxId, f.id)
			table.insert(keptFeatures, f)
		else
			warn(("[PlacementService] Dropped a malformed saved feature for %s"):format(player.Name))
		end
	end
	profile.plot.features = keptFeatures

	local kept: { ProfileSchema.Placement } = {}
	for _, p in profile.plot.placements do
		local valid = type(p) == "table" and Items.defs[p.itemId] ~= nil and Guard.isInt(p.id, 1) and not seen[p.id]
		if valid then
			valid = rules:validate(kept, { itemId = p.itemId, x = p.x, z = p.z, r = p.r }, keptFeatures)
		end
		if valid then
			seen[p.id] = true
			maxId = math.max(maxId, p.id)
			if typeof(p.placedAt) ~= "number" then
				p.placedAt = 0
			end
			table.insert(kept, p)
		else
			if type(p) == "table" and Items.defs[p.itemId] then
				addInventory(profile, p.itemId, 1)
			end
			warn(("[PlacementService] Returned an invalid saved placement to %s's inventory"):format(player.Name))
		end
	end
	profile.plot.placements = kept
	profile.plot.nextId = math.max(profile.plot.nextId, maxId + 1)
end

local function findPlacement(profile: ProfileSchema.Profile, id: number): (number?, ProfileSchema.Placement?)
	for index, p in profile.plot.placements do
		if p.id == id then
			return index, p
		end
	end
	return nil, nil
end

local function applyGrowth(model: Model, at: number)
	local placedAt = model:GetAttribute("PlacedAt")
	if typeof(placedAt) ~= "number" then
		return
	end
	local state = BushGrowth.stateAt(at - placedAt, Tuning.Bush)
	if model:GetAttribute("Stage") ~= state.stage or model:GetAttribute("Ripe") ~= state.ripe then
		ItemModels.applyBushState(model, state.stage, state.ripe)
	end
end

local function positionModel(a: Active, model: Model, p: ProfileSchema.Placement)
	model:SetAttribute("X", p.x)
	model:SetAttribute("Z", p.z)
	model:SetAttribute("R", p.r)
	model:PivotTo(ItemModels.cframeFor(a.plot.cframe, p.itemId, p.x, p.z, p.r))
end

local function spawnModel(player: Player, a: Active, p: ProfileSchema.Placement)
	local model = ItemModels.build(p.itemId)
	model.Name = "P_" .. p.id
	model:SetAttribute("PlacementId", p.id)
	model:SetAttribute("ItemId", p.itemId)
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("PlacedAt", p.placedAt)
	positionModel(a, model, p)
	if p.itemId == "berry_bush" then
		applyGrowth(model, now())
	end
	model.Parent = a.plot.folder:FindFirstChild("Items")
	a.models[p.id] = model
end

local function spawnFeature(player: Player, a: Active, f: ProfileSchema.Feature)
	local def = Features[f.kind]
	local model = ItemModels.buildFeature(f.kind)
	model.Name = "F_" .. f.id
	model:SetAttribute("FeatureId", f.id)
	model:SetAttribute("Kind", f.kind)
	model:SetAttribute("X", f.x)
	model:SetAttribute("Z", f.z)
	model:SetAttribute("MadeBy", f.madeBy)
	model:SetAttribute("OwnerUserId", player.UserId)
	model:PivotTo(ItemModels.featureCFrame(a.plot.cframe, def.w, def.d, f.x, f.z))
	model.Parent = a.plot.folder:FindFirstChild("Features")
	a.featureModels[f.id] = model
end

local function activate(player: Player)
	if active[player] then
		return
	end
	local profile = DataService.get(player)
	local plot = PlotService.getPlot(player)
	if not profile or not plot or not player.Parent then
		return -- the other half (data or plot) will call again when ready
	end
	grantStarters(player, profile)
	sanitize(player, profile)
	local a: Active = { plot = plot, profile = profile, models = {}, featureModels = {} }
	active[player] = a
	for _, name in { "Items", "Features" } do
		local folder = plot.folder:FindFirstChild(name)
		if folder then
			folder:ClearAllChildren()
		end
	end
	for _, f in profile.plot.features do
		spawnFeature(player, a, f)
	end
	for _, p in profile.plot.placements do
		spawnModel(player, a, p)
	end
	syncInventory(player, profile)
	print(("[PlacementService] %s's habitat ready (%d placed, %d features)"):format(player.Name, #profile.plot.placements, #profile.plot.features))
	for _, callback in activatedCallbacks do
		task.spawn(callback, player, a)
	end
end

local function deactivate(player: Player)
	local a = active[player]
	if not a then
		return
	end
	active[player] = nil
	for _, model in a.models do
		model:Destroy()
	end
	for _, model in a.featureModels do
		model:Destroy()
	end
	for _, callback in deactivatedCallbacks do
		task.spawn(callback, player)
	end
end

local function reply(player: Player, action: string, ok: boolean, reason: string?, placementId: number?)
	NetService.fire("PlacementResult", player, action, ok, reason, placementId)
end

-- Shared gate for every request: plot active and data writable.
local function writable(player: Player, action: string): Active?
	local a = active[player]
	if not a then
		reply(player, action, false, "Your habitat isn't ready yet")
		return nil
	end
	if not DataService.canMutate(player) then
		reply(player, action, false, "Saving is paused - please rejoin")
		return nil
	end
	return a
end

local function validCell(x: any, z: any, r: any): boolean
	return Guard.isInt(x, 0, Grid.SIZE - 1) and Guard.isInt(z, 0, Grid.SIZE - 1) and Guard.isInt(r, 0, 3)
end

local function onPlace(player: Player, itemId: any, x: any, z: any, r: any)
	if not Guard.isString(itemId, 32) or not Items.defs[itemId] or not validCell(x, z, r) then
		return -- malformed: drop silently
	end
	local a = writable(player, "place")
	if not a then
		return
	end
	local profile = a.profile
	if (profile.inventory[itemId] or 0) < 1 then
		reply(player, "place", false, "You don't have one of those")
		return
	end
	local ok, reason = rules:validate(profile.plot.placements, { itemId = itemId, x = x, z = z, r = r }, profile.plot.features)
	if not ok then
		reply(player, "place", false, reason)
		return
	end
	local id = profile.plot.nextId
	profile.plot.nextId += 1
	local placement: ProfileSchema.Placement = { id = id, itemId = itemId, x = x, z = z, r = r, placedAt = now() }
	table.insert(profile.plot.placements, placement)
	addInventory(profile, itemId, -1)
	spawnModel(player, a, placement)
	syncInventory(player, profile)
	reply(player, "place", true, nil, id)
end

local function onMove(player: Player, placementId: any, x: any, z: any, r: any)
	if not Guard.isInt(placementId, 1) or not validCell(x, z, r) then
		return
	end
	local a = writable(player, "move")
	if not a then
		return
	end
	local _, placement = findPlacement(a.profile, placementId)
	if not placement then
		reply(player, "move", false, "That item isn't on your plot")
		return
	end
	local ok, reason = rules:validate(a.profile.plot.placements, { itemId = placement.itemId, x = x, z = z, r = r, movingId = placement.id }, a.profile.plot.features)
	if not ok then
		reply(player, "move", false, reason)
		return
	end
	placement.x, placement.z, placement.r = x, z, r -- free repositioning; growth time is kept
	local model = a.models[placement.id]
	if model then
		positionModel(a, model, placement)
	end
	reply(player, "move", true, nil, placement.id)
end

local function onStore(player: Player, placementId: any)
	if not Guard.isInt(placementId, 1) then
		return
	end
	local a = writable(player, "store")
	if not a then
		return
	end
	local index, placement = findPlacement(a.profile, placementId)
	if not index or not placement then
		reply(player, "store", false, "That item isn't on your plot")
		return
	end
	table.remove(a.profile.plot.placements, index)
	addInventory(a.profile, placement.itemId, 1)
	local model = a.models[placement.id]
	if model then
		model:Destroy()
		a.models[placement.id] = nil
	end
	syncInventory(player, a.profile)
	reply(player, "store", true, nil, placement.id)
end

function PlacementService.Start()
	DataService.onLoaded(function(player)
		activate(player)
	end)
	PlotService.onAssigned(function(player)
		activate(player)
	end)
	PlotService.onReleased(function(player)
		deactivate(player)
	end)
	Players.PlayerRemoving:Connect(deactivate)

	NetService.on("PlaceItem", onPlace)
	NetService.on("MoveItem", onMove)
	NetService.on("StoreItem", onStore)

	SimulationService.register("BushGrowth", function(at)
		for _, a in active do
			for _, model in a.models do
				if model:GetAttribute("ItemId") == "berry_bush" then
					applyGrowth(model, at)
				end
			end
		end
	end)
end

-- Read-only access for other services (ecology in M1.3).
function PlacementService.getActive(player: Player): Active?
	return active[player]
end

-- Called with (player, active) once a habitat is built (also for habitats already active).
function PlacementService.onActivated(callback: (Player, Active) -> ())
	table.insert(activatedCallbacks, callback)
	for player, a in active do
		task.spawn(callback, player, a)
	end
end

function PlacementService.onDeactivated(callback: (Player) -> ())
	table.insert(deactivatedCallbacks, callback)
end

-- Plain-data view of a plot for Ecology/Predicates, with each bush's ripeness at time `at`.
function PlacementService.getSnapshot(player: Player, at: number): any?
	local a = active[player]
	if not a then
		return nil
	end
	local placements = {}
	for _, p in a.profile.plot.placements do
		local ripe = nil
		if p.itemId == "berry_bush" then
			ripe = BushGrowth.stateAt(at - (p.placedAt or 0), Tuning.Bush).ripe
		end
		table.insert(placements, { id = p.id, itemId = p.itemId, x = p.x, z = p.z, r = p.r, ripe = ripe })
	end
	local features = {}
	for _, f in a.profile.plot.features do
		table.insert(features, { id = f.id, kind = f.kind, x = f.x, z = f.z })
	end
	return { placements = placements, features = features }
end

-- Adds an animal-made feature (caller has checked the spot with Predicates). Returns its id.
function PlacementService.addFeature(player: Player, kind: string, x: number, z: number, madeBy: string): number?
	local a = active[player]
	local def = Features[kind]
	if not a or not def or not DataService.canMutate(player) or not Grid.fits(x, z, def.w, def.d, 0) then
		return nil
	end
	local id = a.profile.plot.nextId
	a.profile.plot.nextId += 1
	local feature: ProfileSchema.Feature = { id = id, kind = kind, x = x, z = z, filled = false, lily = false, madeBy = madeBy }
	table.insert(a.profile.plot.features, feature)
	spawnFeature(player, a, feature)
	return id
end

-- Grants an item once (guarded by a profile.grants flag). Returns true if granted now.
function PlacementService.grantItem(player: Player, itemId: string, flag: string): boolean
	local a = active[player]
	if not a or not Items.defs[itemId] or not DataService.canMutate(player) or a.profile.grants[flag] then
		return false
	end
	a.profile.grants[flag] = true
	addInventory(a.profile, itemId, 1)
	syncInventory(player, a.profile)
	print(("[PlacementService] Granted %s to %s"):format(itemId, player.Name))
	return true
end

return PlacementService
