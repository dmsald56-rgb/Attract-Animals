--!strict
-- WildlifeService: the wild animals in the lane (V6 §4, §6). Server-owned logic only:
--   * keeps PER_BAND animals alive in each tuned band, at least MIN_CARROT_SPECIES of them
--     carrot-compatible, refilling RESPAWN_DELAY seconds after a catch
--   * walks them with Shared/Core/Wander legs on the shared tick
--   * each animal walks out of a burrow in one lane wall, crosses the lane through CROSS_STEPS
--     zig-zag waypoints and walks into a burrow in the opposite wall (state "leaving"), then is
--     replaced, so the lane keeps changing
--   * reserves an animal for one player while their lure holds its interest
-- Replication: one Configuration per animal in Workspace.World.Wildlife ("Wild_<id>") with
-- attributes WildId, Species, Band, GroundY, FromX, FromZ, ToX, ToZ, LegStart, LegDuration,
-- State ("wander" | "leaving" | "interested" | "eating"), LureUserId. Clients build and animate the model.

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Species = require(Shared.Config.Catalog.Species)
local Biomes = require(Shared.Config.Catalog.Biomes)
local WorldConfig = require(Shared.Config.World)
local Cfg = require(Shared.Config.Wildlife)
local Wander = require(Shared.Core.Wander)
local MapLayout = require(Shared.Core.MapLayout)
local VoxelRegistry = require(Shared.Voxel.Registry)

local Server = script.Parent.Parent
local SimulationService = require(Server.Sim.SimulationService)
local WorldBuilder = require(Server.World.WorldBuilder)

local WildlifeService = {}

export type Wild = {
	id: number,
	species: string,
	band: number,
	leg: Wander.Leg,
	state: string,
	route: { { number } }, -- waypoints still ahead; the last one is the exit burrow
	reservedBy: Player?,
	node: Configuration,
}

local folder: Folder
local wilds: { [number]: Wild } = {}
local nextId = 1
local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end
local areas: { [number]: Wander.Rect } = {}
local dens: { [number]: { { number } } } = {}
local speciesByBand: { [number]: { any } } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function publish(w: Wild)
	local n = w.node
	n:SetAttribute("FromX", w.leg.fromX)
	n:SetAttribute("FromZ", w.leg.fromZ)
	n:SetAttribute("ToX", w.leg.toX)
	n:SetAttribute("ToZ", w.leg.toZ)
	n:SetAttribute("LegStart", w.leg.start)
	n:SetAttribute("LegDuration", w.leg.duration)
	n:SetAttribute("State", w.state)
	n:SetAttribute("LureUserId", if w.reservedBy then w.reservedBy.UserId else nil)
end

local function countCarrot(band: number): number
	local n = 0
	for _, w in wilds do
		if w.band == band and Species.byId[w.species].baitTier == 1 then
			n += 1
		end
	end
	return n
end

local function spawn(band: number)
	local pool = speciesByBand[band]
	local choices = pool
	if countCarrot(band) < Cfg.MIN_CARROT_SPECIES then
		choices = {}
		for _, s in pool do
			if s.baitTier == 1 then
				table.insert(choices, s)
			end
		end
	end
	local s = choices[rng:NextInteger(1, #choices)]
	local area = areas[band]
	-- out of a random burrow, across the band, into a burrow on the other side
	local list = dens[band]
	local den = list[rng:NextInteger(1, #list)]
	local far = {}
	for _, d in list do
		if (d[1] - den[1]) * (d[1] - den[1]) > 1 then
			table.insert(far, d)
		end
	end
	local exit = if #far > 0 then far[rng:NextInteger(1, #far)] else den
	local route = Wander.crossRoute(roll, den[1], exit[1], area, Cfg.CROSS_STEPS)
	table.insert(route, { exit[1], exit[2] })
	local first = table.remove(route, 1) :: { number }
	local t = now()
	local id = nextId
	nextId += 1
	local node = Instance.new("Configuration")
	node.Name = "Wild_" .. id
	node:SetAttribute("WildId", id)
	node:SetAttribute("Species", s.id)
	node:SetAttribute("SpeciesName", s.name)
	node:SetAttribute("Band", band)
	node:SetAttribute("GroundY", WorldConfig.BAND_TOP)
	local w: Wild = {
		id = id,
		species = s.id,
		band = band,
		leg = Wander.toward(den[1], den[2], first[1], first[2], t, Cfg.DEN_SPEED, rng:NextNumber(Cfg.CROSS_PAUSE_MIN, Cfg.CROSS_PAUSE_MAX)),
		state = "wander",
		route = route,
		reservedBy = nil,
		node = node,
	}
	wilds[id] = w
	publish(w)
	node.Parent = folder
end

local function tick(t: number)
	local gone = {}
	for _, w in wilds do
		if w.state == "leaving" then
			if Wander.arrived(w.leg, t) then
				table.insert(gone, w)
			end
		elseif w.state == "wander" and t >= w.leg.nextAt then
			-- next waypoint across the band; the last one is the exit burrow
			local x, z = Wander.position(w.leg, t)
			local target = table.remove(w.route, 1)
			if not target then
				local d = dens[w.band][Wander.nearest(dens[w.band], x, z)]
				target = { d[1], d[2] }
			end
			if #w.route == 0 then
				w.leg = Wander.toward(x, z, target[1], target[2], t, Cfg.DEN_SPEED, 0)
				w.state = "leaving"
			else
				local speed = rng:NextNumber(Cfg.CROSS_SPEED_MIN, Cfg.CROSS_SPEED_MAX)
				w.leg = Wander.toward(x, z, target[1], target[2], t, speed, rng:NextNumber(Cfg.CROSS_PAUSE_MIN, Cfg.CROSS_PAUSE_MAX))
			end
			publish(w)
		end
	end
	for _, w in gone do
		WildlifeService.remove(w)
	end
end

function WildlifeService.Init(world: WorldBuilder.World)
	folder = Instance.new("Folder")
	folder.Name = "Wildlife"
	folder.Parent = Workspace:WaitForChild("World")
	for band, perBand in Cfg.PER_BAND do
		local rect = world.layout.bands[band]
		areas[band] = MapLayout.wildArea(rect, band, Cfg.EDGE_INSET, Cfg.NEAR_CLEAR)
		dens[band] = MapLayout.dens(rect, areas[band], WorldConfig.DENS_PER_SIDE)
		local pool = {}
		for _, s in Species.list do
			-- one art style in the lane (owner, 2026-12-02): only species with a voxel model spawn
			-- while the rest are being built (Cfg.VOXEL_ONLY)
			if s.baseCash and Biomes.byId[s.biome].band == band and (not Cfg.VOXEL_ONLY or VoxelRegistry[s.id] ~= nil) then
				table.insert(pool, s)
			end
		end
		assert(#pool > 0, "no tuned species for band " .. band)
		speciesByBand[band] = pool
		for k = 1, perBand do
			-- stagger the first animals so they don't all cross together; the first is out at once
			task.delay((k - 1) * 3, spawn, band)
		end
	end
end

function WildlifeService.Start()
	SimulationService.register("Wildlife", tick)
	local total = 0
	for _, n in Cfg.PER_BAND do
		total += n
	end
	print(("[WildlifeService] ready - %d wild animals crossing %d bands"):format(total, #Cfg.PER_BAND))
end

-- Current state of a wild animal (nil when gone).
function WildlifeService.get(id: number): Wild?
	return wilds[id]
end

-- Current ground position (x, groundY, z).
function WildlifeService.position(w: Wild, t: number): (number, number, number)
	local x, z = Wander.position(w.leg, t)
	return x, WorldConfig.BAND_TOP, z
end

-- Reserve for a player (it stops walking). False if someone else holds it.
function WildlifeService.reserve(w: Wild, player: Player, state: string): boolean
	if w.reservedBy and w.reservedBy ~= player then
		return false
	end
	if not w.reservedBy then
		local t = now()
		local x, z = Wander.position(w.leg, t)
		w.leg = Wander.hold(x, z, t)
	end
	w.reservedBy = player
	w.state = state
	publish(w)
	return true
end

function WildlifeService.release(w: Wild, player: Player)
	if w.reservedBy ~= player then
		return
	end
	w.reservedBy = nil
	w.state = "wander"
	w.leg.nextAt = now() + 0.5
	publish(w)
end

-- Releases everything a player held (leaving, cancelling).
function WildlifeService.releaseAll(player: Player)
	for _, w in wilds do
		if w.reservedBy == player then
			WildlifeService.release(w, player)
		end
	end
end

-- Removes a caught animal and schedules a replacement in the same band.
function WildlifeService.remove(w: Wild)
	if not wilds[w.id] then
		return
	end
	if w.reservedBy then
		w.reservedBy = nil
	end
	wilds[w.id] = nil
	w.node:Destroy()
	task.delay(Cfg.RESPAWN_DELAY, spawn, w.band)
end

-- Another free, eligible animal for a contested target (nil if none). `accept(w)` filters.
function WildlifeService.alternative(band: number, accept: (Wild) -> boolean): Wild?
	for _, w in wilds do
		if w.band == band and not w.reservedBy and accept(w) then
			return w
		end
	end
	return nil
end

return WildlifeService
