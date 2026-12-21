--!strict
-- PlotService: assigns one plot per player on join (synchronously, so simultaneous joins can
-- never share a plot), spawns them just inside their gate facing the plaza and lane, and
-- releases the plot when they leave. Slot numbers are server-local and never saved.
-- Player attribute: PlotId (number, or nil when every plot is taken -> visitor on the plaza).
-- Visiting (B5): VisitPlot(slot) teleports to another player's gate; attribute Visiting = owner
-- UserId, VisitingName = owner name (cleared on ReturnToPlot / GoToPlatform / respawn; visitors are
-- sent home when the owner leaves). Visitors only look: every owner action uses the caller's own plot.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PlotSlots = require(Shared.PlotSlots)
local Economy = require(Shared.Config.Economy)
local Visit = require(Shared.Core.Visit)

local Server = script.Parent.Parent
local NetService = require(Server.Net.NetService)
local WorldBuilder = require(Server.World.WorldBuilder)

local PlotService = {}

local world: WorldBuilder.World
local slots: PlotSlots.PlotSlots
local assignedCallbacks: { (Player, WorldBuilder.PlotInfo) -> () } = {}
local releasedCallbacks: { (Player, WorldBuilder.PlotInfo) -> () } = {}

local function plotFor(player: Player): WorldBuilder.PlotInfo?
	local slot = slots:slotOf(player.UserId)
	return if slot then world.plots[slot] else nil
end

local function spawnCFrameFor(player: Player): CFrame
	local plot = plotFor(player)
	return if plot then plot.spawnCFrame else world.visitorSpawn
end

local function clearVisit(player: Player)
	player:SetAttribute("Visiting", nil)
	player:SetAttribute("VisitingName", nil)
end

local MOVE_ATTEMPTS = 3
local ARRIVED_WITHIN = 12 -- studs

-- Moves the character to its gate, then checks it really arrived: right after spawning the
-- client still owns the character's physics and can overwrite an early server move.
local function moveCharacterTo(player: Player, target: CFrame, label: string)
	local character = player.Character
	if not character then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		warn(("[PlotService] %s has no HumanoidRootPart; cannot move home"):format(player.Name))
		return
	end
	for attempt = 1, MOVE_ATTEMPTS do
		if player.Character ~= character or not character.Parent then
			return -- respawned or left meanwhile
		end
		character:PivotTo(target)
		task.wait(0.5)
		if player.Character ~= character or not root.Parent then
			return
		end
		local distance = (root.Position - target.Position).Magnitude
		if distance <= ARRIVED_WITHIN then
			print(("[PlotService] %s is at %s (attempt %d)"):format(player.Name, label, attempt))
			return
		end
	end
	warn(("[PlotService] Could not move %s to %s after %d attempts"):format(player.Name, label, MOVE_ATTEMPTS))
end

local function moveCharacterHome(player: Player)
	clearVisit(player)
	moveCharacterTo(player, spawnCFrameFor(player), if plotFor(player) then "their gate" else "the visitor spawn")
end

local function owners(): Visit.Owners
	local out: Visit.Owners = {}
	for slot, plot in world.plots do
		local id = plot.folder:GetAttribute("OwnerUserId")
		if typeof(id) == "number" then
			out[slot] = id
		end
	end
	return out
end

local function onVisit(player: Player, slot: any)
	local ok, reason = Visit.canVisit(owners(), #world.plots, player.UserId, slot)
	if not ok then
		NetService.fire("VisitResult", player, false, reason, nil)
		return
	end
	if player:GetAttribute("Casting") or player:GetAttribute("Training") then
		NetService.fire("VisitResult", player, false, "Finish what you're doing first", nil)
		return
	end
	local plot = world.plots[slot]
	local name = plot.folder:GetAttribute("OwnerName")
	player:SetAttribute("Visiting", plot.folder:GetAttribute("OwnerUserId"))
	player:SetAttribute("VisitingName", name)
	NetService.fire("VisitResult", player, true, nil, name)
	moveCharacterTo(player, plot.spawnCFrame, ("%s's gate"):format(tostring(name)))
end

local function onPlayerAdded(player: Player)
	local slot = slots:assign(player.UserId)
	if slot then
		local plot = world.plots[slot]
		plot.folder:SetAttribute("OwnerUserId", player.UserId)
		plot.folder:SetAttribute("OwnerName", player.DisplayName)
		plot.signLabel.Text = ("%s's habitat\n0/%d animals"):format(player.DisplayName, Economy.CAPACITY_START)
		player:SetAttribute("PlotId", slot)
		print(("[PlotService] %s -> Plot %d"):format(player.Name, slot))
		for _, callback in assignedCallbacks do
			task.spawn(callback, player, plot)
		end
	else
		player:SetAttribute("PlotId", nil)
		-- V6: six players per server (set Max Players = 6 in Game Settings so this never happens live).
		warn(("[PlotService] All %d plots are taken; %s joins as a visitor on the plaza"):format(#world.plots, player.Name))
	end

	player.CharacterAdded:Connect(function()
		task.defer(moveCharacterHome, player) -- also ends a visit
	end)
	if player.Character then
		task.defer(moveCharacterHome, player)
	end
end

local function onPlayerRemoving(player: Player)
	-- Anyone visiting this player goes home.
	local visiting: { [number]: number } = {}
	for _, other in Players:GetPlayers() do
		local v = other:GetAttribute("Visiting")
		if typeof(v) == "number" then
			visiting[other.UserId] = v
		end
	end
	for _, userId in Visit.strandedBy(visiting, player.UserId) do
		local other = Players:GetPlayerByUserId(userId)
		if other then
			NetService.fire("VisitResult", other, false, "The owner left - back home you go", nil)
			task.spawn(moveCharacterHome, other)
		end
	end
	local slot = slots:release(player.UserId)
	if slot then
		local plot = world.plots[slot]
		for _, callback in releasedCallbacks do
			task.spawn(callback, player, plot)
		end
		plot.folder:SetAttribute("OwnerUserId", nil)
		plot.folder:SetAttribute("OwnerName", nil)
		plot.folder:SetAttribute("AnimalCount", nil)
		plot.folder:SetAttribute("IncomeRate", nil)
		plot.signLabel.Text = ("Plot %d\nOpen"):format(slot)
	end
end

function PlotService.Init(builtWorld: WorldBuilder.World)
	world = builtWorld
	slots = PlotSlots.new(#world.plots)
end

function PlotService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	NetService.on("ReturnToPlot", function(player: Player)
		-- No payload. Rate-limited by NetService.
		moveCharacterHome(player)
	end)

	NetService.on("VisitPlot", onVisit)

	NetService.on("GoToPlatform", function(player: Player)
		-- No payload. Rate-limited by NetService. Not while casting or training (keeps those flows simple).
		if player:GetAttribute("Casting") or player:GetAttribute("Training") then
			return
		end
		local character = player.Character
		local p = world.layout.platform
		clearVisit(player)
		if character then
			local at = Vector3.new((p.minX + p.maxX) / 2, 6, p.minZ + 4)
			character:PivotTo(CFrame.lookAt(at, at + Vector3.new(0, 0, 1)))
		end
	end)
end

-- Called with (player, plot) when a plot is assigned (also for players assigned earlier).
function PlotService.onAssigned(callback: (Player, WorldBuilder.PlotInfo) -> ())
	table.insert(assignedCallbacks, callback)
	for _, player in Players:GetPlayers() do
		local plot = plotFor(player)
		if plot then
			task.spawn(callback, player, plot)
		end
	end
end

-- Called with (player, plot) when a player leaves and their plot is released.
function PlotService.onReleased(callback: (Player, WorldBuilder.PlotInfo) -> ())
	table.insert(releasedCallbacks, callback)
end

-- Plot info for a player's own plot, or nil.
function PlotService.getPlot(player: Player): WorldBuilder.PlotInfo?
	return plotFor(player)
end

return PlotService
