--!strict
-- TutorialService: server-owned first-session objectives (rules in TutorialFlow).
--   * once per second per active player: gather facts from the profile and plot, advance the
--     saved step (never backwards), publish the clue as Player attributes
--     ClueStep / ClueText / ClueIcon / ClueDismissed
--   * ClueAction remote: dismiss / resume the pinned clue, or "showme" -> ShowMe(cells) with the
--     plot-local cells to highlight (a valid bush spot, cells beside the bush, the rabbit...)
--   * Inspect remote: looking at the rabbit's hollow completes the inspect step
-- The client never says "step done"; steps follow from what actually happened (LihFolk vault,
-- Tutorial Step Design Patterns).

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared.Config.Items)
local Features = require(Shared.Config.Features)
local Grid = require(Shared.Grid)
local Reachability = require(Shared.Reachability)
local PlacementRules = require(Shared.PlacementRules)
local Predicates = require(Shared.Ecology.Predicates)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local PlacementService = require(Server.Placement.PlacementService)
local EcologyService = require(Server.Ecology.EcologyService)
local NetService = require(Server.Net.NetService)
local SimulationService = require(Server.Sim.SimulationService)
local Guard = require(Server.Net.Guard)
local TutorialFlow = require(script.Parent.TutorialFlow)

local TutorialService = {}

type Cell = { x: number, z: number }
type State = { stepStartedAt: number, lastEval: number }

local deps = { Grid = Grid, Reachability = Reachability, Items = Items.defs, Features = Features }
local rules = PlacementRules.new(deps)
local P = Predicates.new(deps)
local states: { [Player]: State } = {}

local CLUE_ACTIONS = { dismiss = true, resume = true, showme = true }

local function factsFor(player: Player, profile: any, snap: any): TutorialFlow.Facts
	local bushPlaced, bushRipe = false, false
	for _, p in snap.placements do
		if p.itemId == "berry_bush" then
			bushPlaced = true
			bushRipe = bushRipe or p.ripe == true
		end
	end
	return {
		bushPlaced = bushPlaced,
		bushRipe = bushRipe,
		rabbitSeen = profile.journal.rabbit ~= nil,
		rabbitResident = profile.journal.rabbit == "resident",
		hollowDug = profile.flags.rabbit_hollow_dug == true,
		hollowInspected = profile.flags.hollow_inspected == true,
		noDigCell = player:GetAttribute("EcologyHint") == "no_dig_cell",
	}
end

local function evaluate(player: Player, now: number): TutorialFlow.Clue?
	local state = states[player]
	local profile = DataService.get(player)
	local snap = PlacementService.getSnapshot(player, now)
	if not state or not profile or not snap then
		return nil
	end
	state.lastEval = now
	local facts = factsFor(player, profile, snap)
	local nextStep = TutorialFlow.advance(profile.tutorial.step, facts)
	if nextStep ~= profile.tutorial.step and DataService.canMutate(player) then
		print(("[TutorialService] %s: %s -> %s"):format(player.Name, profile.tutorial.step, nextStep))
		profile.tutorial.step = nextStep
		state.stepStartedAt = now
	end
	local clue = TutorialFlow.clue(profile.tutorial.step, facts, now - state.stepStartedAt)
	player:SetAttribute("ClueStep", profile.tutorial.step)
	player:SetAttribute("ClueText", clue.text)
	player:SetAttribute("ClueIcon", clue.icon)
	player:SetAttribute("ClueDismissed", profile.tutorial.dismissed == true)
	return clue
end

local function firstBush(snap: any): any
	for _, p in snap.placements do
		if p.itemId == "berry_bush" then
			return p
		end
	end
	return nil
end

local function firstFeature(snap: any, kind: string): any
	for _, f in snap.features do
		if f.kind == kind then
			return f
		end
	end
	return nil
end

-- Plot-local cells that "Show me" highlights for a clue target.
local function cellsFor(kind: string, player: Player, snap: any): { Cell }
	if kind == "starter_spot" then
		-- The suggested patch (3,3) if valid, else the nearest valid 2x2 bush spot.
		local best, bestDistance = nil, math.huge
		for z = 0, Grid.SIZE - 2 do
			for x = 0, Grid.SIZE - 2 do
				local distance = (x - 3) ^ 2 + (z - 3) ^ 2
				if distance < bestDistance and rules:validate(snap.placements, { itemId = "berry_bush", x = x, z = z, r = 0 }, snap.features) then
					best, bestDistance = { x = x, z = z }, distance
				end
			end
		end
		return if best then Grid.cells(best.x, best.z, 2, 2, 0) else {}
	elseif kind == "bush" then
		local bush = firstBush(snap)
		return if bush then P:placementCells(bush) else {}
	elseif kind == "woodland" then
		local bush = firstBush(snap)
		local centre = if bush then bush.x else 5
		local cells = {}
		for x = math.max(0, centre - 1), math.min(Grid.SIZE - 1, centre + 2) do
			table.insert(cells, { x = x, z = Grid.SIZE }) -- entry row behind the back fence
		end
		return cells
	elseif kind == "grass_spots" then
		-- Qualifying cells: beside the bush and valid for a grass tuft right now.
		local bush = firstBush(snap)
		if not bush then
			return {}
		end
		local bushCells = P:placementCells(bush)
		local seen: { [number]: boolean } = {}
		local cells = {}
		for _, c in bushCells do
			for _, n in { { c.x + 1, c.z }, { c.x - 1, c.z }, { c.x, c.z + 1 }, { c.x, c.z - 1 } } do
				local x, z = n[1], n[2]
				local key = z * 100 + x
				if not seen[key] and P:isNextTo({ x = x, z = z }, bushCells) then
					seen[key] = true
					if rules:validate(snap.placements, { itemId = "grass_tuft", x = x, z = z, r = 0 }, snap.features) then
						table.insert(cells, { x = x, z = z })
					end
				end
			end
		end
		return cells
	elseif kind == "rabbit" then
		local cell = EcologyService.getRabbitCell(player)
		return if cell then { cell } else {}
	elseif kind == "clear_cell" then
		-- The 2x2 area nearest the centre that only items block: clearing it gives the rabbit room.
		local occ = P:occupancy(snap)
		local best, bestScore = nil, math.huge
		for z = 0, Grid.SIZE - 2 do
			for x = 0, Grid.SIZE - 2 do
				local ok = true
				for _, c in Grid.cells(x, z, 2, 2, 0) do
					local o = occ[c.z * Grid.SIZE + c.x]
					if (o and o.isFeature) or (c.z == 0 and (c.x == Grid.GATE_X[1] or c.x == Grid.GATE_X[2])) then
						ok = false
					end
				end
				local score = (x + 1 - Grid.SIZE / 2) ^ 2 + (z + 1 - Grid.SIZE / 2) ^ 2
				if ok and score < bestScore then
					best, bestScore = { x = x, z = z }, score
				end
			end
		end
		return if best then Grid.cells(best.x, best.z, 2, 2, 0) else {}
	elseif kind == "hollow" then
		local hollow = firstFeature(snap, "hollow")
		return if hollow then P:featureCells(hollow) else {}
	end
	return {}
end

local function encodeCells(cells: { Cell }): string
	local parts = {}
	for _, c in cells do
		table.insert(parts, c.x .. "," .. c.z)
	end
	return table.concat(parts, ";")
end

local function onClueAction(player: Player, action: any)
	if not Guard.isOneOf(action, CLUE_ACTIONS) then
		return
	end
	local profile = DataService.get(player)
	if not profile or not states[player] then
		return
	end
	local now = Workspace:GetServerTimeNow()
	if action == "showme" then
		local clue = evaluate(player, now)
		local snap = PlacementService.getSnapshot(player, now)
		if clue and snap then
			NetService.fire("ShowMe", player, encodeCells(cellsFor(clue.showMe, player, snap)))
		end
	elseif DataService.canMutate(player) then
		profile.tutorial.dismissed = action == "dismiss"
		evaluate(player, now)
	end
end

local function onInspect(player: Player, featureId: any)
	if not Guard.isInt(featureId, 1) then
		return
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return -- visitors and unloaded profiles: the client still shows the text
	end
	for _, f in profile.plot.features do
		if f.id == featureId and f.kind == "hollow" and not profile.flags.hollow_inspected then
			profile.flags.hollow_inspected = true
			print(("[TutorialService] %s inspected the hollow"):format(player.Name))
			evaluate(player, Workspace:GetServerTimeNow())
			return
		end
	end
end

function TutorialService.Start()
	PlacementService.onActivated(function(player)
		local now = Workspace:GetServerTimeNow()
		states[player] = { stepStartedAt = now, lastEval = 0 }
		evaluate(player, now)
	end)
	PlacementService.onDeactivated(function(player)
		states[player] = nil
	end)
	NetService.on("ClueAction", onClueAction)
	NetService.on("Inspect", onInspect)
	SimulationService.register("Tutorial", function(now)
		for player, state in states do
			if now - state.lastEval >= 1 then
				evaluate(player, now)
			end
		end
	end)
end

return TutorialService
