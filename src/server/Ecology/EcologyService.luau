--!strict
-- EcologyService: runs each active plot's animals on the shared simulation tick.
--   * builds a plain snapshot of the plot (PlacementService.getSnapshot) and steps RabbitBrain
--   * applies brain events to the profile: journal Seen/Resident, first-residency payout (once),
--     the rabbit-made hollow (once) and the reed grant
--   * replicates the rabbit's logical state as attributes on a Configuration in the plot's
--     Animals folder; every client builds and animates the model (D-008). Visitors see it too.
-- Residency and the dug hollow persist; a visit in progress does not (it simply happens again).

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tuning = require(Shared.Config.Tuning)
local Items = require(Shared.Config.Items)
local Features = require(Shared.Config.Features)
local Grid = require(Shared.Grid)
local Reachability = require(Shared.Reachability)
local Predicates = require(Shared.Ecology.Predicates)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local PlacementService = require(Server.Placement.PlacementService)
local EconomyService = require(Server.Economy.EconomyService)
local SimulationService = require(Server.Sim.SimulationService)
local RabbitBrain = require(script.Parent.RabbitBrain)

local EcologyService = {}

type Entry = { brain: RabbitBrain.Brain, config: Configuration, lastVersion: number }

local P = Predicates.new({ Grid = Grid, Reachability = Reachability, Items = Items.defs, Features = Features })
local rng = Random.new()
local entries: { [Player]: Entry } = {}

local function encodePath(path: { RabbitBrain.Cell }?): string
	if not path then
		return ""
	end
	local parts = table.create(#path)
	for i, c in path do
		parts[i] = c.x .. "," .. c.z
	end
	return table.concat(parts, ";")
end

local function replicate(entry: Entry)
	local b, cfg = entry.brain, entry.config
	cfg:SetAttribute("Phase", b.phase)
	cfg:SetAttribute("Present", b.cell ~= nil)
	cfg:SetAttribute("Path", encodePath(b.path))
	cfg:SetAttribute("PathStart", b.pathStart)
	cfg:SetAttribute("HopTime", Tuning.Rabbit.HOP_SECONDS)
	cfg:SetAttribute("Action", b.action)
	cfg:SetAttribute("ActionStart", b.actionStart)
	cfg:SetAttribute("LookX", if b.look then b.look.x else nil)
	cfg:SetAttribute("LookZ", if b.look then b.look.z else nil)
	cfg:SetAttribute("Resident", b.resident)
	entry.lastVersion = b.version
end

local function syncJournal(player: Player, profile: any)
	player:SetAttribute("Journal_rabbit", profile.journal.rabbit)
end

local function applyEvent(player: Player, entry: Entry, event: RabbitBrain.Event)
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return
	end
	if event.type == "appeared" then
		print(("[EcologyService] A rabbit peeks into %s's plot"):format(player.Name))
	elseif event.type == "seen" then
		if profile.journal.rabbit == nil then
			profile.journal.rabbit = "seen"
			syncJournal(player, profile)
			print(("[EcologyService] %s saw the Bramble Rabbit"):format(player.Name))
		end
	elseif event.type == "settled" then
		profile.residents.rabbit = { since = os.time(), homeId = event.grassId }
		profile.journal.rabbit = "resident"
		syncJournal(player, profile)
		print(("[EcologyService] The Bramble Rabbit settled on %s's plot"):format(player.Name))
		EconomyService.grant(player, Tuning.Rewards.RABBIT_FIRST_RESIDENCY, "Bramble Rabbit first residency", "reward_rabbit_first_residency")
	elseif event.type == "dug" then
		if not profile.flags.rabbit_hollow_dug then
			local id = PlacementService.addFeature(player, "hollow", event.x, event.z, "rabbit")
			if id then
				profile.flags.rabbit_hollow_dug = true
				if type(profile.residents.rabbit) == "table" then
					profile.residents.rabbit.hollowId = id
				end
				print(("[EcologyService] The rabbit dug a hollow at %d,%d on %s's plot"):format(event.x, event.z, player.Name))
				PlacementService.grantItem(player, "reed", "starter_reed")
			end
		end
	elseif event.type == "blocked" then
		player:SetAttribute("EcologyHint", event.reason)
		print(("[EcologyService] Rabbit can't act on %s's plot: %s"):format(player.Name, tostring(event.reason)))
	end
end

local function onActivated(player: Player, a: any)
	if entries[player] then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local profile = a.profile
	local saved = profile.residents.rabbit
	local brain
	if type(saved) == "table" then
		brain = RabbitBrain.new({
			resident = true,
			homeId = saved.homeId,
			hollowDug = profile.flags.rabbit_hollow_dug == true,
			now = now,
			digDelay = Tuning.Rabbit.REJOIN_DIG_DELAY,
		})
	else
		brain = RabbitBrain.new({ now = now })
	end
	local config = Instance.new("Configuration")
	config.Name = "rabbit"
	config:SetAttribute("Species", "rabbit")
	config:SetAttribute("OwnerUserId", player.UserId)
	local entry: Entry = { brain = brain, config = config, lastVersion = -1 }
	replicate(entry)
	config.Parent = a.plot.folder:FindFirstChild("Animals")
	entries[player] = entry
	syncJournal(player, profile)
end

local function onDeactivated(player: Player)
	local entry = entries[player]
	if entry then
		entries[player] = nil
		entry.config:Destroy()
	end
end

local function tick(now: number)
	for player, entry in entries do
		local snap = PlacementService.getSnapshot(player, now)
		if snap then
			local events = RabbitBrain.step(entry.brain, {
				now = now,
				snap = snap,
				P = P,
				tuning = Tuning.Rabbit,
				random = function()
					return rng:NextNumber()
				end,
			})
			for _, event in events do
				applyEvent(player, entry, event)
			end
			-- Keep the saved home in step with the grass the resident actually uses.
			local profile = DataService.get(player)
			local saved = profile and profile.residents.rabbit
			if type(saved) == "table" and entry.brain.homeId and saved.homeId ~= entry.brain.homeId and DataService.canMutate(player) then
				saved.homeId = entry.brain.homeId
			end
			if entry.brain.waiting == nil and player:GetAttribute("EcologyHint") ~= nil then
				player:SetAttribute("EcologyHint", nil)
			end
			if entry.brain.version ~= entry.lastVersion then
				replicate(entry)
			end
		end
	end
end

-- The rabbit's current logical cell on the player's plot (may be on the entry row), or nil.
function EcologyService.getRabbitCell(player: Player): RabbitBrain.Cell?
	local entry = entries[player]
	return if entry then entry.brain.cell else nil
end

function EcologyService.Start()
	PlacementService.onActivated(onActivated)
	PlacementService.onDeactivated(onDeactivated)
	SimulationService.register("Ecology", tick)
end

return EcologyService
