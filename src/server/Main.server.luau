--!strict
-- Server bootstrap: the only server Script. Builds the world, then Init()s and Start()s services.
-- Order matters: remotes exist before handlers register; data starts before plots so the
-- DataStatus attribute is set as early as possible.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Server = script.Parent
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tuning = require(Shared.Config.Tuning)

local WorldBuilder = require(Server.World.WorldBuilder)
local Atmosphere = require(Server.World.Atmosphere)
local NetService = require(Server.Net.NetService)
local DataService = require(Server.Data.DataService)
local MemoryAdapter = require(Server.Data.MemoryAdapter)
local DataStoreAdapter = require(Server.Data.DataStoreAdapter)
local PlotService = require(Server.Plots.PlotService)
local SimulationService = require(Server.Sim.SimulationService)
local CropService = require(Server.Crops.CropService)
local WildlifeService = require(Server.Wildlife.WildlifeService)
local CastService = require(Server.Cast.CastService)
local HabitatService = require(Server.Habitat.HabitatService)
local CarryService = require(Server.Habitat.CarryService)
local IndexRewardService = require(Server.Habitat.IndexRewardService)
local SettingsService = require(Server.Settings.SettingsService)
local AdventService = require(Server.Events.AdventService)
local FirstSessionService = require(Server.Tutorial.FirstSessionService)
local RodService = require(Server.Shop.RodService)
local PlantService = require(Server.Shop.PlantService)
local TrainingService = require(Server.Training.TrainingService)
local LeaderboardService = require(Server.Social.LeaderboardService)
-- M1 prototype services (berry bush placement, rabbit ecology, M1 tutorial) are retired by V6
-- (D-017) and no longer started; their modules stay until A3–A6 replace them.

print("[Attract an Animal] Server starting")
local world = WorldBuilder.build()
Atmosphere.apply()

local adapter
local mode = Tuning.Data.ADAPTER
if mode == "auto" then
	-- C1: save to the DataStore when this server can reach it; otherwise (Studio without API
	-- access, unpublished place) fall back to memory and say so loudly.
	local ok, err = DataStoreAdapter.available(Tuning.Data.STORE_NAME)
	if ok then
		mode = "datastore"
	else
		mode = "memory"
		warn("[DataService] DataStore unavailable, progress will NOT be saved: " .. tostring(err)
			.. "  -> Publish the place and turn on Game Settings > Security > Enable Studio Access to API Services.")
	end
end
if mode == "datastore" then
	adapter = DataStoreAdapter.new(Tuning.Data.STORE_NAME)
elseif mode == "memory" then
	adapter = MemoryAdapter.new()
else
	error("Unknown data adapter: " .. tostring(Tuning.Data.ADAPTER))
end

NetService.Init()
DataService.Init(adapter)
PlotService.Init(world)
WildlifeService.Init(world)
CastService.Init(world)
FirstSessionService.Init(world)

NetService.Start()
DataService.Start()
PlotService.Start()
CropService.Start()
WildlifeService.Start()
CastService.Start()
HabitatService.Start()
CarryService.Start()
IndexRewardService.Start()
SettingsService.Start()
AdventService.Start()
FirstSessionService.Start()
RodService.Start()
PlantService.Start()
TrainingService.Start()
LeaderboardService.Start()
SimulationService.Start()

-- Camera zoom-out limit (owner, 2026-12-02): close enough that the map never shrinks to a toy.
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
StarterPlayer.CameraMaxZoomDistance = Tuning.Camera.MAX_ZOOM
local function limitZoom(player: Player)
	player.CameraMaxZoomDistance = Tuning.Camera.MAX_ZOOM
end
Players.PlayerAdded:Connect(limitZoom)
for _, player in Players:GetPlayers() do
	limitZoom(player)
end

print(("[Attract an Animal] Server ready - %d plots, data adapter: %s"):format(#world.plots, DataService.adapterLabel()))

-- Studio-only unit tests: set the Workspace attribute RunTests = true before pressing Play.
if RunService:IsStudio() and Workspace:GetAttribute("RunTests") == true then
	task.spawn(function()
		require(Server.Dev.TestRunner).run()
	end)
end
