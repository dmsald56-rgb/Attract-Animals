--!strict
-- IndexRewardService: Index area completion rewards (rules in Shared/Core/IndexRewards, values in
-- Config/IndexRewards, D-062). Remote ClaimIndexReward(biomeId) → IndexRewardResult(ok, reason?,
-- biomeId?, cash?, lucky?). Validates the id (string, known area), save writable, rate limit
-- (NetService); the server decides completeness from profile.index. Publishes Player attributes
-- IndexClaimed ("meadow,woodland") and IndexReady (areas with a reward waiting), refreshed when
-- HabitatService republishes IndexList (a new species was discovered).
-- C4 (D-064): also the Index variant record (Core/IndexLog): fills it once for old saves
-- (indexLogBackfill), publishes IndexLogJson ({ [speciesId]: { n, s, f, b, nw } }) and IndexNew
-- (species with a NEW sticker), and handles IndexViewed(biomeId) (clears NEW for that area).
-- `refresh(player)` after every catch (CastService).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local IndexRewards = require(Shared.Core.IndexRewards)
local IndexRewardsConfig = require(Shared.Config.IndexRewards)
local IndexLog = require(Shared.Core.IndexLog)
local Traits = require(Shared.Core.Traits)
local QualityConfig = require(Shared.Config.Quality)
local Species = require(Shared.Config.Catalog.Species)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Gear = require(Shared.Config.Catalog.Gear)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local NetService = require(Server.Net.NetService)

local IndexRewardService = {}

local rules = IndexRewards.new({ BigNum = BigNum, Species = Species.list, Biomes = Biomes.list, Rods = Gear.rods, Config = IndexRewardsConfig })

local indexLog = IndexLog.new({ Traits = Traits.new(QualityConfig), Sizes = QualityConfig.SIZES, Flags = QualityConfig.FLAGS })

local speciesOfBiome: { [string]: { string } } = {}
for _, sp in Species.list do
	speciesOfBiome[sp.biome] = speciesOfBiome[sp.biome] or {}
	table.insert(speciesOfBiome[sp.biome], sp.id)
end

local function publishLog(player: Player, profile: any)
	local out = {}
	for id, e in profile.indexLog or {} do
		local sizes, flags = {}, {}
		for k in e.s do
			table.insert(sizes, k)
		end
		for k in e.f do
			table.insert(flags, k)
		end
		out[id] = { n = e.n, s = sizes, f = flags, b = e.b, nw = e.nw }
	end
	player:SetAttribute("IndexLogJson", HttpService:JSONEncode(out))
	player:SetAttribute("IndexNew", indexLog.newCount(profile))
end

local function publish(player: Player, profile: any)
	publishLog(player, profile)
	local claimed = {}
	for _, b in Biomes.list do
		if rules.state(profile, b.id) == "claimed" then
			table.insert(claimed, b.id)
		end
	end
	player:SetAttribute("IndexClaimed", table.concat(claimed, ","))
	player:SetAttribute("IndexReady", rules.readyCount(profile))
end

local function claim(player: Player, biomeId: any)
	if typeof(biomeId) ~= "string" or #biomeId > 30 then
		return
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return NetService.fire("IndexRewardResult", player, false, "Your save isn't ready yet")
	end
	local ok, reason, reward = rules.claim(profile, biomeId)
	if not ok or not reward then
		publish(player, profile)
		return NetService.fire("IndexRewardResult", player, false, reason)
	end
	player:SetAttribute("LuckySnipes", tonumber(profile.luckySnipes) or 0)
	publish(player, profile)
	DataService.sync(player)
	DataService.saveSoon(player)
	print(("[IndexRewardService] %s completed %s: +%s cash, +%d Lucky Snipe"):format(player.Name, biomeId, NumberFormat.cash(reward.cash), reward.lucky))
	NetService.fire("IndexRewardResult", player, true, nil, biomeId, reward.cash, reward.lucky)
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("IndexList"):Connect(function()
		local profile = DataService.get(player)
		if profile then
			publish(player, profile)
		end
	end)
end

local function viewed(player: Player, biomeId: any)
	if typeof(biomeId) ~= "string" or not speciesOfBiome[biomeId] then
		return
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return
	end
	if indexLog.markViewed(profile, speciesOfBiome[biomeId]) > 0 then
		publishLog(player, profile)
		DataService.sync(player)
	end
end

-- After a catch: republish the log, NEW count and reward state.
function IndexRewardService.refresh(player: Player)
	local profile = DataService.get(player)
	if profile then
		publish(player, profile)
	end
end

function IndexRewardService.Start()
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	DataService.onLoaded(function(player, profile)
		if profile.indexLogBackfill then -- old save (v9 or earlier): fill from the animals owned
			indexLog.backfill(profile)
			profile.indexLogBackfill = false
			print(("[IndexRewardService] %s: Index log filled from the animals owned (%d variants)"):format(player.Name, indexLog.variantsFound(profile)))
		end
		publish(player, profile)
	end)
	NetService.on("IndexViewed", viewed)
	NetService.on("ClaimIndexReward", claim)
	print("[IndexRewardService] ready")
end

return IndexRewardService
