--!strict
-- Studio test runner: runs the same pure specs as `lune run tools/run-tests` from
-- ServerStorage.Tests, with modules passed in (pure modules never require each other).

local ServerStorage = game:GetService("ServerStorage")

local Server = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local TestRunner = {}

function TestRunner.run()
	local tests = ServerStorage:FindFirstChild("Tests")
	if not tests then
		warn("[TestRunner] ServerStorage.Tests not found (is Rojo connected?)")
		return
	end
	local Runner = require(tests:WaitForChild("Runner") :: ModuleScript)
	local modules = {
		Grid = require(Shared.Grid),
		PlotSlots = require(Shared.PlotSlots),
		Reachability = require(Shared.Reachability),
		PlacementRules = require(Shared.PlacementRules),
		BushGrowth = require(Shared.BushGrowth),
		Items = require(Shared.Config.Items),
		Features = require(Shared.Config.Features),
		Predicates = require(Shared.Ecology.Predicates),
		RabbitBrain = require(Server.Ecology.RabbitBrain),
		Ledger = require(Server.Economy.Ledger),
		TutorialFlow = require(Server.Tutorial.TutorialFlow),
		ProfileSchema = require(Server.Data.ProfileSchema),
		MemoryAdapter = require(Server.Data.MemoryAdapter),
		Guard = require(Server.Net.Guard),
		BigNum = require(Shared.Core.BigNum),
		NumberFormat = require(Shared.Core.NumberFormat),
		Dice = require(Shared.Core.Dice),
		Quality = require(Shared.Core.Quality),
		Traits = require(Shared.Core.Traits),
		Advent = require(Shared.Core.Advent),
		Visit = require(Shared.Core.Visit),
		Leaderboard = require(Shared.Core.Leaderboard),
		AdventConfig = require(Shared.Config.Advent),
		Income = require(Shared.Core.Income),
		RangeCurve = require(Shared.Core.RangeCurve),
		QualityConfig = require(Shared.Config.Quality),
		Economy = require(Shared.Config.Economy),
		Biomes = require(Shared.Config.Catalog.Biomes),
		Species = require(Shared.Config.Catalog.Species),
		Gear = require(Shared.Config.Catalog.Gear),
		MapLayout = require(Shared.Core.MapLayout),
		WorldConfig = require(Shared.Config.World),
		Crops = require(Shared.Core.Crops),
		Wander = require(Shared.Core.Wander),
		CastFlow = require(Shared.Core.CastFlow),
		Catch = require(Shared.Core.Catch),
		Habitat = require(Shared.Core.Habitat),
		FirstSession = require(Shared.Core.FirstSession),
		RodShop = require(Shared.Core.RodShop),
		PlantShop = require(Shared.Core.PlantShop),
		Training = require(Shared.Core.Training),
		ThrowMeter = require(Shared.Core.ThrowMeter),
		ThrowMeterConfig = require(Shared.Config.ThrowMeter),
		HatchLaunch = require(Shared.Core.HatchLaunch),
		HatchConfig = require(Shared.Config.Hatch),
		Scatter = require(Shared.Core.Scatter),
		WildlifeConfig = require(Shared.Config.Wildlife),
		IndexRewards = require(Shared.Core.IndexRewards),
		IndexRewardsConfig = require(Shared.Config.IndexRewards),
		Sell = require(Shared.Core.Sell),
		IndexLog = require(Shared.Core.IndexLog),
		IndexClues = require(Shared.Config.IndexClues),
		Settings = require(Shared.Core.Settings),
		SettingsConfig = require(Shared.Config.Settings),
	}
	local specs = {}
	for _, child in tests:GetChildren() do
		if child:IsA("ModuleScript") and child.Name:match("%.spec$") then
			table.insert(specs, { name = child.Name, fn = require(child) :: any })
		end
	end
	table.sort(specs, function(a, b)
		return a.name < b.name
	end)
	Runner.run(specs, modules, print)
end

return TestRunner
