--!strict
-- TrainingService: personal training stations (V7 §8; rules in Shared/Core/Training).
--   StartTraining()  owner stands in their own station circle, not casting → training starts
--   StopTraining()   Leave; also stops on leaving the circle, death, respawn or disconnect
--   BuyStation(tier) settles pending ticks under the old stats, then upgrades with earned cash
-- Ticks are settled on the shared tick (≈1 Range payout per second, bounded per settlement).
-- Attributes: Training (bool), StationTier, TrainInfo (JSON for the panel). Event TrainingUpdate
-- (gain, ticks) drives the client's arc + floating "+N Range". Casting and training are mutually
-- exclusive (attributes Casting / Training, checked by both services).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local RangeCurve = require(Shared.Core.RangeCurve)
local Training = require(Shared.Core.Training)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Gear = require(Shared.Config.Catalog.Gear)
local Economy = require(Shared.Config.Economy)
local WorldConfig = require(Shared.Config.World)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local PlotService = require(Server.Plots.PlotService)
local NetService = require(Server.Net.NetService)
local Guard = require(Server.Net.Guard)
local SimulationService = require(Server.Sim.SimulationService)

local TrainingService = {}

local range = RangeCurve.new({ BigNum = BigNum, Biomes = Biomes, Gear = Gear, Economy = Economy })
local rules = Training.new({ BigNum = BigNum, NumberFormat = NumberFormat, RangeCurve = range, Gear = Gear, Biomes = Biomes })

local STATION_COLORS = { "#C58C48", "#9AA0A6", "#D9864A", "#B8C2CC", "#FFC83D", "#7FE3FF", "#3DDC84", "#3A2B4A", "#FF6A1F", "#B44DFF", "#3A2BA8", "#FFE9A8" }
local CIRCLE_MARGIN = 3

type Active = { session: Training.Session, profile: any }
local active: { [Player]: Active } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function pad(player: Player): BasePart?
	local plot = PlotService.getPlot(player)
	local p = plot and plot.folder:FindFirstChild("StationPad")
	return if p and p:IsA("BasePart") then p else nil
end

local function inCircle(player: Player): boolean
	local character = player.Character
	-- lihfolk-ignore: findfirstchild-chain (nil-checked by `character and`)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p = pad(player)
	if not root or not p then
		return false
	end
	local d = Vector3.new(root.Position.X - p.Position.X, 0, root.Position.Z - p.Position.Z)
	return d.Magnitude <= WorldConfig.STATION_RADIUS + CIRCLE_MARGIN
end

local function publish(player: Player, profile: any)
	local info = rules.info(profile)
	player:SetAttribute("StationTier", profile.station)
	player:SetAttribute("TrainInfo", HttpService:JSONEncode(info))
	local p = pad(player)
	if p then
		p.Color = Color3.fromHex(STATION_COLORS[profile.station] or "#C58C48")
	end
	-- Target Practice board: "🎯 Wooden > Stone" + price, or MAX (the click cursor hides at MAX).
	local plot = PlotService.getPlot(player)
	local board = plot and plot.folder:FindFirstChild("TargetBoard")
	if board then
		local st, nextSt = Gear.stations[profile.station], Gear.stations[profile.station + 1]
		local tierText = board:FindFirstChild("TierText", true)
		local priceText = board:FindFirstChild("PriceText", true)
		if tierText and tierText:IsA("TextLabel") then
			tierText.Text = if nextSt then ("🎯 %s > %s"):format(st.name, nextSt.name) else ("🎯 %s MAX"):format(st.name)
		end
		if priceText and priceText:IsA("TextLabel") then
			priceText.Text = if nextSt then NumberFormat.cash(nextSt.price) else "MAX"
		end
		local click = board:FindFirstChild("UpgradeTarget")
		if click and click:IsA("ClickDetector") then
			click.MaxActivationDistance = if nextSt then 40 else 0
		end
	end
end

local function stop(player: Player, reason: string?)
	local a = active[player]
	if not a then
		return
	end
	if DataService.canMutate(player) then
		local gained = rules.settle(a.session, a.profile, now())
		if gained ~= "0" then
			DataService.sync(player)
		end
	end
	active[player] = nil
	player:SetAttribute("Training", nil)
	publish(player, a.profile)
	NetService.fire("TrainingResult", player, "stop", true, reason)
end

local function onStart(player: Player)
	if active[player] then
		return
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return NetService.fire("TrainingResult", player, "start", false, "Your save isn't ready yet")
	end
	if player:GetAttribute("Casting") then
		return NetService.fire("TrainingResult", player, "start", false, "Finish your cast first")
	end
	if not inCircle(player) then
		return NetService.fire("TrainingResult", player, "start", false, "Stand in your Target Practice circle")
	end
	active[player] = { session = rules.start(now()), profile = profile }
	player:SetAttribute("Training", true)
	publish(player, profile)
	NetService.fire("TrainingResult", player, "start", true, nil)
	print(("[TrainingService] %s started training (%s station)"):format(player.Name, Gear.stations[profile.station].name))
end

local function onBuy(player: Player, tier: any)
	if not Guard.isInt(tier, 1, #Gear.stations) then
		return
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return NetService.fire("TrainingResult", player, "buy", false, "Your save isn't ready yet")
	end
	local a = active[player]
	if a then
		rules.settle(a.session, profile, now()) -- settle under the old station first
	end
	local ok, reason = rules.buyStation(profile, tier)
	if ok then
		publish(player, profile)
		DataService.sync(player)
		print(("[TrainingService] %s upgraded to the %s station"):format(player.Name, Gear.stations[tier].name))
	end
	NetService.fire("TrainingResult", player, "buy", ok, reason, tier)
end

local function tick(t: number)
	for player, a in active do
		if not player.Parent or not DataService.canMutate(player) then
			active[player] = nil
			continue
		end
		if not inCircle(player) then
			stop(player, "You left the Target Practice circle")
			continue
		end
		local gained, ticks = rules.settle(a.session, a.profile, t)
		if ticks > 0 then
			DataService.sync(player)
			NetService.fire("TrainingUpdate", player, gained, ticks)
			publish(player, a.profile)
		end
	end
end

-- One click / tap on your own Target Practice board buys the next target tier (owner, 2026-12-02;
-- controllers use the training panel's Upgrade button). Same server checks as BuyStation.
local function wireBoard(player: Player)
	local plot = PlotService.getPlot(player)
	local board = plot and plot.folder:FindFirstChild("TargetBoard")
	if not board then
		return
	end
	local old = board:FindFirstChild("UpgradeTarget")
	if old then
		old:Destroy() -- the plot changed hands: drop the previous owner's detector
	end
	local click = Instance.new("ClickDetector")
	click.Name = "UpgradeTarget"
	click.MaxActivationDistance = 40
	click.MouseClick:Connect(function(who)
		if who ~= player then
			NetService.fire("TrainingResult", who, "buy", false, "That's not your target", nil)
			return
		end
		local profile = DataService.get(player)
		if profile then
			onBuy(player, profile.station + 1)
		end
	end)
	click.Parent = board
end

function TrainingService.Start()
	DataService.onLoaded(function(player, profile)
		rules.sanitize(profile)
		publish(player, profile)
	end)
	PlotService.onAssigned(function(player)
		wireBoard(player)
		local profile = DataService.get(player)
		if profile then
			publish(player, profile)
		end
	end)
	NetService.on("StartTraining", onStart)
	NetService.on("StopTraining", function(player)
		stop(player, nil)
	end)
	NetService.on("BuyStation", onBuy)
	Players.PlayerRemoving:Connect(function(player)
		stop(player, nil)
	end)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterRemoving:Connect(function()
			stop(player, nil)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterRemoving:Connect(function()
			stop(player, nil)
		end)
	end
	SimulationService.register("Training", tick)
	print("[TrainingService] ready")
end

return TrainingService
