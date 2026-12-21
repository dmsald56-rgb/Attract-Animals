--!strict
-- FirstSessionService: publishes the one-line first-session prompt (Player attribute Hint) once
-- a second from facts only (Shared/Core/FirstSession): bait unlocked, catches, residents placed,
-- standing at the casting platform. After the first resident it shows the next real goal (next
-- rod and what it changes, catches to the next biome). Replaces the M1 TutorialService and the
-- A3 crop hint; nothing is saved, so reconnecting always resumes at the right step.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local Dice = require(Shared.Core.Dice)
local RangeCurve = require(Shared.Core.RangeCurve)
local FirstSession = require(Shared.Core.FirstSession)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Gear = require(Shared.Config.Catalog.Gear)
local Economy = require(Shared.Config.Economy)
local WildlifeConfig = require(Shared.Config.Wildlife)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local SimulationService = require(Server.Sim.SimulationService)
local WorldBuilder = require(Server.World.WorldBuilder)

local FirstSessionService = {}

local range = RangeCurve.new({ BigNum = BigNum, Biomes = Biomes, Gear = Gear, Economy = Economy })
local guide = FirstSession.new({ BigNum = BigNum, NumberFormat = NumberFormat, RangeCurve = range, Gear = Gear, Biomes = Biomes, Dice = Dice })

local platform: { minX: number, maxX: number, minZ: number, maxZ: number }
local last = 0

local function atPlatform(player: Player): boolean
	local character = player.Character
	-- lihfolk-ignore: findfirstchild-chain (nil-checked by `character and` and below)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local p, m = root.Position, WildlifeConfig.PLATFORM_MARGIN
	return p.X >= platform.minX - m and p.X <= platform.maxX + m and p.Z >= platform.minZ - m and p.Z <= platform.maxZ + m
end

local function facts(player: Player, profile: any): FirstSession.Facts
	local placed, owned = 0, 0
	for _, a in profile.animals do
		owned += 1
		if a.placed then
			placed += 1
		end
	end
	return {
		baitUnlocked = next(profile.crops.baitUnlocked) ~= nil,
		catches = math.max(owned, profile.guarantee.lifetimeCatches),
		placed = placed,
		atPlatform = atPlatform(player),
	}
end

local function tick(t: number)
	if t - last < 1 then
		return
	end
	last = t
	for _, player in Players:GetPlayers() do
		local profile = DataService.get(player)
		if profile and player:GetAttribute("PlotId") ~= nil then
			local text = guide.prompt(facts(player, profile), profile)
			if player:GetAttribute("Hint") ~= text then
				player:SetAttribute("Hint", text)
			end
		end
	end
end

function FirstSessionService.Init(world: WorldBuilder.World)
	platform = world.layout.platform
end

function FirstSessionService.Start()
	SimulationService.register("FirstSession", tick)
	print("[FirstSessionService] ready")
end

return FirstSessionService
