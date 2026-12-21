--!strict
-- CastService: one server-side cast per player (V6 §6):
--   StartCast(wildId) → aiming → (lure held above it) noticed → bite → eating → committed.
-- The client only reports intent (target id, lure position). The server checks the caster is at
-- the casting platform, the target exists and is eligible (Range band + bait tier), the bag has
-- room and nobody else holds the animal; it snapshots rod and bait tiers for the cast, rechecks
-- everything before the bite, then rolls and commits the catch once with a transaction id
-- (Shared/Core/Catch.apply is repeat-safe). Effects and the reveal never grant anything.
-- CastUpdate events to the caster: aiming, meter, thrown, noticed, bite, caught, lost, refused, ended.
-- THROW! (D-052): after StartCast the meter runs (event "meter" = server start time); Throw(t) is
-- judged with Core/ThrowMeter (time clamped to the lag window) and sets the cast's luck multiplier
-- (0.5 / 1 / 2). No press within TIMEOUT throws as POOR. The lure only counts after the throw.
-- C2 (D-059): a committed catch is saved soon (DataService.saveSoon) and stays in profile.unseen
-- until the client acknowledges the hatch (AckCatch); a player who leaves while the animal is
-- already eating still gets it (committed before the leave save). Unseen catches are published as
-- UnseenJson on join for the "While you were away" card.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Cfg = require(Shared.Config.Wildlife)
local QualityConfig = require(Shared.Config.Quality)
local Economy = require(Shared.Config.Economy)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Species = require(Shared.Config.Catalog.Species)
local Gear = require(Shared.Config.Catalog.Gear)
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local Dice = require(Shared.Core.Dice)
local Quality = require(Shared.Core.Quality)
local Traits = require(Shared.Core.Traits)
local RangeCurve = require(Shared.Core.RangeCurve)
local Catch = require(Shared.Core.Catch)
local IndexLog = require(Shared.Core.IndexLog)
local CastFlow = require(Shared.Core.CastFlow)
local ThrowMeter = require(Shared.Core.ThrowMeter)
local ThrowConfig = require(Shared.Config.ThrowMeter)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local NetService = require(Server.Net.NetService)
local Guard = require(Server.Net.Guard)
local CropService = require(Server.Crops.CropService)
local WildlifeService = require(Server.Wildlife.WildlifeService)
local WorldBuilder = require(Server.World.WorldBuilder)
local SimulationService = require(Server.Sim.SimulationService)
local HabitatService = require(Server.Habitat.HabitatService)
local CarryService = require(Server.Habitat.CarryService)
local IndexRewardService = require(Server.Habitat.IndexRewardService)

local CastService = {}

local traitsApi = Traits.new(QualityConfig)
local range = RangeCurve.new({ BigNum = BigNum, Biomes = Biomes, Gear = Gear, Economy = Economy })
local catch = Catch.new({
	BigNum = BigNum,
	NumberFormat = NumberFormat,
	Quality = Quality.new(QualityConfig),
	Traits = traitsApi,
	RangeCurve = range,
	Dice = Dice,
	Biomes = Biomes,
	Species = Species,
	Gear = Gear,
	Economy = Economy,
	Wildlife = Cfg,
	QualityConfig = QualityConfig,
	IndexLog = IndexLog.new({ Traits = traitsApi, Sizes = QualityConfig.SIZES, Flags = QualityConfig.FLAGS }), -- C4
})

type Session = {
	flow: CastFlow.Cast,
	wild: WildlifeService.Wild,
	rodTier: number,
	baitTier: number,
	lure: { x: number, y: number, z: number, t: number }?,
	thrown: boolean,
	meterStart: number,
	throwMult: number,
}

local casts: { [Player]: Session } = {}
local platformRect: { minX: number, maxX: number, minZ: number, maxZ: number }
local laneEndZ = 0
local laneRect = { minX = 0, maxX = 0, minZ = 0, maxZ = 0 }
local bandRects: { { minX: number, maxX: number, minZ: number, maxZ: number } } = {}
local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function send(player: Player, event: string, data: any?)
	NetService.fire("CastUpdate", player, event, data)
end

local function atPlatform(player: Player): boolean
	local character = player.Character
	-- lihfolk-ignore: findfirstchild-chain (nil-checked by `character and`)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local p, m = root.Position, Cfg.PLATFORM_MARGIN
	return p.X >= platformRect.minX - m and p.X <= platformRect.maxX + m and p.Z >= platformRect.minZ - m and p.Z <= platformRect.maxZ + m
end

local function endCast(player: Player, reason: string?)
	local s = casts[player]
	if not s then
		return
	end
	casts[player] = nil
	player:SetAttribute("Casting", nil)
	WildlifeService.release(s.wild, player)
	send(player, "ended", reason)
end

-- Everything that must still hold right before the bite. Returns ok, reason.
local function recheck(player: Player, s: Session): (boolean, string?)
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return false, "Your save isn't ready yet"
	end
	if WildlifeService.get(s.wild.id) ~= s.wild then
		return false, "It ran off"
	end
	local ok, why = catch.eligibility(s.wild.species, catch.highestBand(profile), s.baitTier)
	if not ok then
		return false, why
	end
	if catch.bagFull(profile) then
		return false, "Your bag is full"
	end
	return true, nil
end

local function commit(player: Player, s: Session, leaving: boolean?)
	local ok, reason = recheck(player, s)
	if not ok then
		if leaving then
			casts[player] = nil
			WildlifeService.release(s.wild, player)
			return
		end
		return endCast(player, reason)
	end
	local profile = DataService.get(player) :: any
	local txn = HttpService:GenerateGUID(false)
	local record, guarantee, guaranteed, diceRoll = catch.roll(roll, profile, s.wild.species, s.rodTier, s.baitTier, os.time(), s.throwMult)
	local applied, why, result = catch.apply(profile, txn, record, guarantee)
	if not applied then
		return endCast(player, why)
	end
	casts[player] = nil
	if leaving then
		-- The player is leaving: keep the catch (saved by the leave save), skip the show.
		WildlifeService.remove(s.wild)
		print(("[CastService] %s left while it was eating: kept %s as %s (txn %s)"):format(player.Name, record.species, result.animalId, txn))
		return
	end
	DataService.saveSoon(player) -- C2: don't wait for the autosave
	player:SetAttribute("Casting", nil)
	player:SetAttribute("LuckySnipes", tonumber(profile.luckySnipes) or 0)
	-- Carry the new animal home (owner, 2026-12-02); the client teleports home after the hatch.
	CarryService.begin(player, result.animalId, record.species, record.size)
	WildlifeService.remove(s.wild)
	DataService.sync(player)
	print(("[CastService] %s caught %s (%s, %s) txn %s -> %s; +$%s, +%s Range%s"):format(
		player.Name,
		record.species,
		QualityConfig.GRADES[record.grade],
		record.size,
		txn,
		result.animalId,
		result.cash,
		result.range,
		if guaranteed then " [guaranteed " .. guaranteed .. "]" else ""
	))
	HabitatService.refresh(player)
	IndexRewardService.refresh(player) -- C4: Index variant record + NEW stickers
	local rate, penFull = HabitatService.describe(player, result.animalId)
	send(player, "caught", {
		rate = rate,
		penFull = penFull,
		variant = traitsApi.variantBadge(record.grade, record.size, record.flags),
		animalId = result.animalId,
		species = record.species,
		speciesName = Species.byId[record.species].name,
		grade = record.grade,
		gradeName = QualityConfig.GRADES[record.grade],
		size = record.size,
		flags = record.flags,
		lucky = record.lucky == true,
		dice = diceRoll.faces,
		rolls = diceRoll.rolls, -- each die's 2–6 roll
		values = diceRoll.values, -- roll (+1 on gold dice)
		luck = diceRoll.luck, -- product of the values
		throwMult = s.throwMult, -- THROW! multiplier (luck used = luck × throwMult)
		cash = result.cash,
		range = result.range,
		firstDiscovery = result.firstDiscovery,
		guaranteed = guaranteed,
	})
end

local function throw(player: Player, s: Session, zone: number, mult: number)
	s.thrown = true
	s.throwMult = mult
	s.flow = CastFlow.new(now()) -- the lure's timings start when it lands
	local z = ThrowConfig.ZONES[zone]
	send(player, "thrown", { zone = zone, id = z.id, mult = mult })
end

local function onThrow(player: Player, clickAt: any)
	local s = casts[player]
	if not s or s.thrown then
		return
	end
	local zone, mult = ThrowMeter.judge(clickAt, s.meterStart, now(), ThrowConfig)
	throw(player, s, zone, mult)
end

local function step()
	local t = now()
	for player, s in casts do
		if WildlifeService.get(s.wild.id) ~= s.wild then
			endCast(player, "It ran off")
			continue
		end
		if not s.thrown then
			if t - s.meterStart >= ThrowConfig.TIMEOUT then
				local zone, mult = ThrowMeter.timeoutZone(ThrowConfig)
				throw(player, s, zone, mult)
			end
			continue
		end
		local inRegion = false
		local lure = s.lure
		if lure and t - lure.t <= Cfg.LURE_STALE then
			local ax, gy, az = WildlifeService.position(s.wild, t)
			inRegion = CastFlow.inRegion(lure.x, lure.y, lure.z, ax, gy, az, Cfg)
		end
		local event = CastFlow.step(s.flow, inRegion, t, Cfg)
		if event == "noticed" then
			if WildlifeService.reserve(s.wild, player, "interested") then
				send(player, "noticed", s.wild.id)
			else
				local alt = WildlifeService.alternative(s.wild.band, function(w)
					return w ~= s.wild
				end)
				endCast(player, "Someone else is luring that one")
				if alt then
					send(player, "suggest", alt.id)
				end
			end
		elseif event == "lost" then
			-- Lost interest ends the cast so you can recast right away, at it or another animal
			-- (owner, 2026-12-02). endCast releases the animal.
			endCast(player, "It lost interest - cast again!")
		elseif event == "bite" then
			local ok, reason = recheck(player, s)
			if ok then
				WildlifeService.reserve(s.wild, player, "eating")
				send(player, "bite", s.wild.id)
			else
				endCast(player, reason)
			end
		elseif event == "commit" then
			commit(player, s)
		end
	end
end

local function onStart(player: Player, wildId: any)
	if not Guard.isInt(wildId, 1, 2 ^ 31) then
		return
	end
	CarryService.clear(player) -- a new cast puts down whatever was being carried (it stays in the bag)
	local current = casts[player]
	if current and current.flow.state == "eating" then
		return send(player, "refused", "Wait - it's eating!")
	end
	if current then
		-- One animal per cast (owner bug, 2026-12-02): another animal can't be lured until this
		-- cast is cancelled or ends. Re-sending the same target is harmless.
		if current.wild.id == wildId then
			return
		end
		return send(player, "refused", "Cancel this cast first (Q / Cancel) to pick another animal")
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return send(player, "refused", "Your save isn't ready yet")
	end
	if player:GetAttribute("Training") then
		return send(player, "refused", "Leave Target Practice first")
	end
	if not atPlatform(player) then
		return send(player, "refused", "Cast from the Casting Platform")
	end
	local wild = WildlifeService.get(wildId)
	if not wild then
		return send(player, "refused", "That animal is gone")
	end
	if wild.reservedBy and wild.reservedBy ~= player then
		local alt = WildlifeService.alternative(wild.band, function(w)
			return w ~= wild
		end)
		send(player, "refused", "Someone else is luring that one")
		if alt then
			send(player, "suggest", alt.id)
		end
		return
	end
	local baitTier = CropService.equippedTier(player)
	if baitTier < 1 then
		return send(player, "refused", "Plant your carrot first - it's your bait")
	end
	local ok, why = catch.eligibility(wild.species, catch.highestBand(profile), baitTier)
	if not ok then
		return send(player, "refused", why)
	end
	if catch.bagFull(profile) then
		return send(player, "refused", "Your bag is full")
	end
	-- The target stands still while you aim (owner bug: a walking target slipped out from under
	-- the carrot, so it "didn't notice"). Reserved from the start, so nobody else can take it.
	if not WildlifeService.reserve(wild, player, "aiming") then
		return send(player, "refused", "Someone else is luring that one")
	end
	player:SetAttribute("Casting", true)
	casts[player] = {
		flow = CastFlow.new(now()),
		wild = wild,
		rodTier = (profile :: any).rod.equipped,
		baitTier = baitTier,
		lure = nil,
		thrown = false,
		meterStart = now(),
		throwMult = 1,
	}
	send(player, "aiming", wild.id)
	send(player, "meter", casts[player].meterStart)
end

local function onMoveLure(player: Player, x: any, y: any, z: any)
	local s = casts[player]
	if not s or not s.thrown or not Guard.isFiniteNumber(x) or not Guard.isFiniteNumber(y) or not Guard.isFiniteNumber(z) then
		return
	end
	-- The lure only counts over the lane, between its walls (it can't pass them; owner request),
	-- and only inside the target's own band: never over locked areas (owner bug, 2026-12-02).
	if x < laneRect.minX or x > laneRect.maxX or z < laneRect.minZ or z > laneRect.maxZ or y < -10 or y > 200 then
		return
	end
	local band = bandRects[s.wild.band]
	if band and (x < band.minX - 1 or x > band.maxX + 1 or z < band.minZ - 1 or z > band.maxZ + 1) then
		return
	end
	s.lure = { x = x, y = y, z = z, t = now() }
end

-- UnseenJson: catches the player never saw (left mid-hatch, crashed, or left while it was eating).
local function publishUnseen(player: Player, profile: any)
	local list = {}
	for _, id in profile.unseen or {} do
		local r = profile.animals[id]
		local s = r and Species.byId[r.species]
		if r and s then
			local mutation = ""
			for _, f in QualityConfig.FLAGS do
				if r.flags and r.flags[f.id] then
					mutation = f.id
				end
			end
			table.insert(list, { id = id, n = s.name, g = r.grade, sz = r.size, f = mutation })
		end
	end
	player:SetAttribute("UnseenJson", HttpService:JSONEncode(list))
end

local function onAck(player: Player, animalId: any)
	if type(animalId) ~= "string" or #animalId > 20 then
		return
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return
	end
	if catch.ack(profile, animalId) > 0 and animalId == "all" then
		publishUnseen(player, profile)
	end
end

function CastService.Init(world: WorldBuilder.World)
	platformRect = world.layout.platform
	laneEndZ = world.layout.lane.maxZ
	laneRect = world.layout.lane
	bandRects = world.layout.bands
end

function CastService.Start()
	NetService.on("StartCast", onStart)
	NetService.on("MoveLure", onMoveLure)
	NetService.on("Throw", onThrow)
	NetService.on("AckCatch", onAck)
	DataService.onLoaded(function(player, profile)
		publishUnseen(player, profile)
	end)
	-- C2: an animal already eating the bait is the player's, even if they leave right now.
	DataService.beforeRelease(function(player)
		local s = casts[player]
		if s and s.flow.state == "eating" then
			commit(player, s, true)
		end
	end)
	NetService.on("CancelCast", function(player: Player)
		local s = casts[player]
		if s and s.flow.state ~= "eating" then
			endCast(player, nil)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		-- Handler order isn't guaranteed: whichever of this and DataService's leave save runs
		-- first, an eating catch is committed while the profile is still writable.
		local s = casts[player]
		if s and s.flow.state == "eating" and DataService.canMutate(player) then
			commit(player, s, true)
		end
		casts[player] = nil
		WildlifeService.releaseAll(player)
	end)
	SimulationService.register("Cast", function()
		if next(casts) then
			step()
		end
	end)
	print("[CastService] ready")
end

return CastService
