--!strict
-- Client bootstrap: the only LocalScript. Starts controllers and UI.

local Client = script.Parent

print("[Client] Main started")

local function start(name: string, fn: () -> ())
	local ok, err = xpcall(fn, debug.traceback)
	if ok then
		print(("[Client] %s ready"):format(name))
	else
		warn(("[Client] %s failed to start:\n%s"):format(name, tostring(err)))
	end
end

start("Restyle", function()
	require(Client.UI.Restyle).start()
end)

start("Music", function()
	require(Client.Audio.MusicController).start()
end)

start("Hud", function()
	require(Client.UI.Hud).start()
end)

start("Crops", function()
	require(Client.Crops.CropController).start()
end)

start("Wildlife", function()
	require(Client.Wildlife.WildView).start()
end)

start("Reveal", function()
	require(Client.UI.Reveal).start()
end)

start("RodShop", function()
	require(Client.UI.RodShopPanel).start()
end)

start("Index", function()
	require(Client.UI.IndexPanel).start()
end)

start("Advent", function()
	require(Client.UI.AdventPanel).start()
end)

start("VisitPanel", function()
	require(Client.UI.VisitPanel).start()
end)

start("InspectCard", function()
	require(Client.UI.InspectCard).start()
end)

start("MissedCard", function()
	require(Client.UI.MissedCard).start()
end)

start("PenFullBar", function()
	require(Client.UI.PenFullBar).start()
end)

start("BagFullBar", function()
	require(Client.UI.BagFullBar).start()
end)

start("RewardPop", function()
	require(Client.Effects.RewardPop).start()
end)

start("CarryBar", function()
	require(Client.UI.CarryBar).start()
end)

start("AuraSpinner", function()
	require(Client.Effects.AuraSpinner).start()
end)

start("Chances", function()
	require(Client.UI.ChancesPanel).start()
end)

start("Bag", function()
	require(Client.UI.BagPanel).start()
end)

start("Training", function()
	require(Client.Training.TrainingController).start()
end)

start("ThrowMeter", function()
	require(Client.Cast.ThrowMeterUI).start()
end)

start("IntroShots", function()
	require(Client.Cast.IntroShots).start()
end)

start("Cast", function()
	require(Client.Cast.CastController).start()
end)

-- M1 prototype controllers (placement tray, rabbit view, M1 clue card) are retired by V6 (D-017)
-- and not started; A3–A6 bring back placement, animals and clues for the new loop.
