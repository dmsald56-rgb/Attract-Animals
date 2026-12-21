--!strict
-- HabitatService: residents and passive income (V6 §8; rules in Shared/Core/Habitat).
--   * PlaceAnimal / StoreAnimal move an owned animal between bag and pen (capacity 4)
--   * settles income every second on the shared tick and before every pen change; no offline
--     earnings (incomeAt resets on load)
--   * residents wander the resident area: Configuration nodes in Plot_n/Animals ("Res_<id>")
--     with the same leg attributes as wild animals plus AnimalId and Scale (clients render them)
--   * UpgradeCapacity (remote, and the click on the plot's wooden upgrade board) buys the
--     next +2 pen upgrade with earned cash (Core/Habitat.upgradeCapacity; owner only)
--   * C3 (D-063): SellAnimal(id, confirmed?) sells a bag animal for 60 s of its income; valuable
--     ones (rarity, size, mutation, last of a species) need confirmed = true. SellAll(true) sells
--     every plain duplicate in the bag (never favourites, the carried animal or the last of a
--     species). SetFavorite(id, on) marks ♥ animals that never sell. Rules in Shared/Core/Sell.
--   * publishes Player attributes IncomeRate, PenCount, Capacity, CapacityPrice, BagCount and the plot sign
--     “<Name>'s habitat / n/4 animals · $x/s”

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local IncomeModule = require(Shared.Core.Income)
local HabitatModule = require(Shared.Core.Habitat)
local SellModule = require(Shared.Core.Sell)
local Wander = require(Shared.Core.Wander)
local QualityConfig = require(Shared.Config.Quality)
local Species = require(Shared.Config.Catalog.Species)
local WorldConfig = require(Shared.Config.World)
local WildlifeConfig = require(Shared.Config.Wildlife)
local Economy = require(Shared.Config.Economy)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local PlotService = require(Server.Plots.PlotService)
local NetService = require(Server.Net.NetService)
local Guard = require(Server.Net.Guard)
local SimulationService = require(Server.Sim.SimulationService)
local WorldBuilder = require(Server.World.WorldBuilder)
local CarryService = require(script.Parent.CarryService)

local HabitatService = {}

local income = IncomeModule.new({ BigNum = BigNum, Quality = QualityConfig })
local rules = HabitatModule.new({ BigNum = BigNum, Income = income, Species = Species, Wildlife = WildlifeConfig, Economy = Economy })
local selling = SellModule.new({ BigNum = BigNum, Habitat = rules, Economy = Economy })

local SIZE_SCALE: { [string]: number } = {}
for _, s in QualityConfig.SIZES do
	SIZE_SCALE[s.id] = s.scale
end
local MAX_SHOWN_SCALE = 3.4 -- sizes are much bigger now (P2); still capped so COLOSSAL fits the pen

type Resident = { node: Configuration, leg: Wander.Leg }
type Active = { plot: WorldBuilder.PlotInfo, profile: any, area: Wander.Rect, residents: { [string]: Resident }, prompt: ClickDetector? }

local active: { [Player]: Active } = {}
local loaded: { [Player]: any } = {}
local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end
local lastSettle = 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function residentArea(plot: WorldBuilder.PlotInfo): Wander.Rect
	local r = WorldConfig.RESIDENT_AREA
	local half = WorldConfig.PLOT_SIZE / 2
	-- Plot frame: right = +X, forward = into the plot (−Z). Depth is measured from the front edge.
	local centre = plot.cframe * CFrame.new(r.x, 0, -(-half + r.depth))
	local inset = 2
	return {
		minX = centre.X - r.width / 2 + inset,
		maxX = centre.X + r.width / 2 - inset,
		minZ = centre.Z - r.length / 2 + inset,
		maxZ = centre.Z + r.length / 2 - inset,
	}
end

local function publishLeg(node: Configuration, leg: Wander.Leg)
	node:SetAttribute("FromX", leg.fromX)
	node:SetAttribute("FromZ", leg.fromZ)
	node:SetAttribute("ToX", leg.toX)
	node:SetAttribute("ToZ", leg.toZ)
	node:SetAttribute("LegStart", leg.start)
	node:SetAttribute("LegDuration", leg.duration)
end

local function syncResidents(a: Active)
	local folder = a.plot.folder:FindFirstChild("Animals")
	if not folder then
		return
	end
	-- Remove residents that are no longer placed.
	for id, res in a.residents do
		local record = a.profile.animals[id]
		if not record or not record.placed then
			res.node:Destroy()
			a.residents[id] = nil
		end
	end
	-- Add newly placed ones.
	local t = now()
	for id, record in a.profile.animals do
		if record.placed and not a.residents[id] then
			local s = Species.byId[record.species]
			local node = Instance.new("Configuration")
			node.Name = "Res_" .. id
			node:SetAttribute("AnimalId", id)
			node:SetAttribute("Species", record.species)
			node:SetAttribute("SpeciesName", if s then s.name else record.species)
			node:SetAttribute("Scale", math.min(SIZE_SCALE[record.size] or 1, MAX_SHOWN_SCALE))
			node:SetAttribute("GroundY", WorldConfig.PLOT_TOP + 0.2)
			node:SetAttribute("State", "wander")
			-- Read-only details for the inspect card (B5; owners and visitors alike).
			node:SetAttribute("Grade", record.grade)
			node:SetAttribute("Size", record.size)
			local mutation = ""
			for _, f in QualityConfig.FLAGS do
				if record.flags and record.flags[f.id] then
					mutation = f.id
				end
			end
			node:SetAttribute("Mutation", mutation)
			node:SetAttribute("Rate", rules.rateOf(record))
			local x = rng:NextNumber(a.area.minX, a.area.maxX)
			local z = rng:NextNumber(a.area.minZ, a.area.maxZ)
			local leg = Wander.hold(x, z, t)
			leg.nextAt = t + rng:NextNumber(0, 2)
			publishLeg(node, leg)
			node.Parent = folder
			a.residents[id] = { node = node, leg = leg }
		end
	end
end

local function publish(player: Player, a: Active)
	local profile = a.profile
	local rate = rules.totalRate(profile)
	local placed = rules.placedCount(profile)
	player:SetAttribute("IncomeRate", rate)
	player:SetAttribute("PenCount", placed)
	player:SetAttribute("Capacity", profile.capacity)
	local price = rules.capacityPrice(profile)
	player:SetAttribute("CapacityPrice", price or "")
	if a.prompt then
		a.prompt.MaxActivationDistance = if price then 40 else 0 -- no click cursor once the pen is maxed
	end
	local board = a.plot.folder:FindFirstChild("CapacityBoard")
	local penText = board and board:FindFirstChild("PenText", true)
	local priceText = board and board:FindFirstChild("PriceText", true)
	if penText and penText:IsA("TextLabel") then
		penText.Text = if price then ("🐾 %d > %d"):format(profile.capacity, profile.capacity + Economy.CAPACITY_STEP) else ("🐾 %d MAX"):format(profile.capacity)
	end
	if priceText and priceText:IsA("TextLabel") then
		priceText.Text = if price then NumberFormat.cash(price) else "MAX"
	end
	player:SetAttribute("BagCount", rules.bagCount(profile))
	-- Compact list for the client bag panel (ids sorted so the order is stable).
	local ids = {}
	for id in profile.animals do
		table.insert(ids, id)
	end
	table.sort(ids, function(x, y)
		return (tonumber(string.sub(x, 2)) or 0) < (tonumber(string.sub(y, 2)) or 0)
	end)
	local list = {}
	for _, id in ids do
		local r = profile.animals[id]
		local flags = {}
		for _, f in QualityConfig.FLAGS do
			if r.flags and r.flags[f.id] then
				table.insert(flags, f.id)
			end
		end
		local s = Species.byId[r.species]
		table.insert(list, {
			id = id,
			n = if s then s.name else r.species,
			g = r.grade,
			sz = r.size,
			f = flags,
			p = r.placed == true,
			r = rules.rateOf(r),
			fv = r.favorite == true, -- ♥ (never sells)
			vl = selling.valuable(profile, id), -- selling asks for a confirmation
			v = selling.priceOf(r), -- sell price
		})
	end
	player:SetAttribute("AnimalsJson", HttpService:JSONEncode(list))
	-- Discovered species for the Index (comma list of species ids).
	local found = {}
	for speciesId in profile.index do
		table.insert(found, speciesId)
	end
	table.sort(found)
	player:SetAttribute("IndexList", table.concat(found, ","))
	-- For the Visit list (B5): public plot summary.
	a.plot.folder:SetAttribute("AnimalCount", placed)
	a.plot.folder:SetAttribute("IncomeRate", rate)
	a.plot.signLabel.Text = ("%s's habitat\n%d/%d animals · %s"):format(player.DisplayName, placed, profile.capacity, NumberFormat.cashPerSecond(rate))
end

local upgrade: (Player) -> ()

local function activate(player: Player, plot: WorldBuilder.PlotInfo, profile: any)
	profile.incomeAt = now() -- no offline earnings
	local a: Active = { plot = plot, profile = profile, area = residentArea(plot), residents = {} }
	active[player] = a
	-- Wooden upgrade board in front of the fence: click / tap it to buy the next pen upgrade (owner
	-- only; owner, 2026-12-02: one click, no hold-E prompt). Controllers use Pets → +2 Pen.
	local board = plot.folder:FindFirstChild("CapacityBoard")
	if board then
		local prompt = Instance.new("ClickDetector")
		prompt.Name = "UpgradePen"
		prompt.MaxActivationDistance = 40
		prompt.MouseClick:Connect(function(who)
			if who ~= player then
				NetService.fire("HabitatResult", who, "capacity", false, "That's not your pen", nil)
				return
			end
			upgrade(player)
		end)
		prompt.Parent = board
		a.prompt = prompt
	end
	syncResidents(a)
	publish(player, a)
end

local function tryActivate(player: Player)
	local profile = loaded[player]
	local plot = PlotService.getPlot(player)
	if profile and plot and not active[player] then
		activate(player, plot, profile)
	end
end

local function tick(t: number)
	local settleNow = t - lastSettle >= 1
	if settleNow then
		lastSettle = t
	end
	for player, a in active do
		if settleNow and DataService.canMutate(player) then
			local paid = rules.settle(a.profile, t)
			if paid ~= "0" then
				DataService.sync(player)
			end
		end
		for _, res in a.residents do
			if t >= res.leg.nextAt then
				local x, z = Wander.position(res.leg, t)
				res.leg = Wander.nextLeg(roll, x, z, a.area, t, WildlifeConfig)
				publishLeg(res.node, res.leg)
			end
		end
	end
end

local function result(player: Player, action: string, ok: boolean, reason: string?, id: string?)
	NetService.fire("HabitatResult", player, action, ok, reason, id)
end

local function change(player: Player, action: string, id: any)
	if not Guard.isString(id, 16) then
		return
	end
	local a = active[player]
	if not a or not DataService.canMutate(player) then
		return result(player, action, false, "Your save isn't ready yet", id)
	end
	local fn = if action == "place" then rules.place else rules.store
	local ok, reason = fn(a.profile, id, now())
	if not ok then
		return result(player, action, false, reason, id)
	end
	syncResidents(a)
	publish(player, a)
	DataService.sync(player)
	CarryService.sync(player, a.profile)
	print(("[HabitatService] %s %s %s"):format(player.Name, if action == "place" then "placed" else "stored", id))
	result(player, action, true, nil, id)
end

-- C3 selling (rules in Core/Sell). Every change saves soon (cash moved).
local function afterSale(player: Player, a: Active)
	syncResidents(a)
	publish(player, a)
	DataService.sync(player)
	DataService.saveSoon(player)
	CarryService.sync(player, a.profile)
end

local function sellOne(player: Player, id: any, confirmed: any)
	if not Guard.isString(id, 16) or (confirmed ~= nil and typeof(confirmed) ~= "boolean") then
		return
	end
	local a = active[player]
	if not a or not DataService.canMutate(player) then
		return result(player, "sell", false, "Your save isn't ready yet", id)
	end
	local record = a.profile.animals[id]
	local name = if record and Species.byId[record.species] then Species.byId[record.species].name else "animal"
	local ok, reason, price = selling.sell(a.profile, id, confirmed == true)
	if not ok then
		return result(player, "sell", false, reason, id) -- "confirm" = the client asks first
	end
	afterSale(player, a)
	print(("[HabitatService] %s sold %s (%s) for %s"):format(player.Name, id, name, tostring(price)))
	result(player, "sell", true, ("Sold %s for %s"):format(name, NumberFormat.cash(price :: string)), id)
end

local function sellAll(player: Player, confirmed: any)
	if confirmed ~= true then
		return
	end
	local a = active[player]
	if not a or not DataService.canMutate(player) then
		return result(player, "sellall", false, "Your save isn't ready yet", nil)
	end
	local carrying = player:GetAttribute("Carrying")
	local count, total = selling.sellAll(a.profile, if typeof(carrying) == "string" then carrying else nil)
	if count == 0 then
		return result(player, "sellall", false, "Nothing to sell: favourites, special animals and the last of each kind stay", nil)
	end
	afterSale(player, a)
	print(("[HabitatService] %s sold %d animals for %s"):format(player.Name, count, total))
	result(player, "sellall", true, ("Sold %d animal%s for %s"):format(count, if count == 1 then "" else "s", NumberFormat.cash(total)), nil)
end

local function setFavorite(player: Player, id: any, on: any)
	if not Guard.isString(id, 16) or typeof(on) ~= "boolean" then
		return
	end
	local a = active[player]
	if not a or not DataService.canMutate(player) then
		return result(player, "favorite", false, "Your save isn't ready yet", id)
	end
	local ok, reason = selling.setFavorite(a.profile, id, on)
	if not ok then
		return result(player, "favorite", false, reason, id)
	end
	publish(player, a)
	DataService.sync(player)
	result(player, "favorite", true, nil, id)
end

-- Buys the next +2 pen upgrade with earned cash (rules in Core/Habitat).
upgrade = function(player: Player)
	local a = active[player]
	if not a or not DataService.canMutate(player) then
		return result(player, "capacity", false, "Your save isn't ready yet", nil)
	end
	local ok, reason, price = rules.upgradeCapacity(a.profile, now())
	if not ok then
		if reason == "Not enough cash" and price then
			reason = ("You need %s for a bigger pen"):format(NumberFormat.cash(price))
		end
		return result(player, "capacity", false, reason, nil)
	end
	publish(player, a)
	DataService.sync(player)
	print(("[HabitatService] %s upgraded their pen to %d"):format(player.Name, a.profile.capacity))
	result(player, "capacity", true, nil, nil)
end

function HabitatService.Start()
	DataService.onLoaded(function(player, profile)
		loaded[player] = profile
		tryActivate(player)
	end)
	PlotService.onAssigned(function(player)
		tryActivate(player)
	end)
	PlotService.onReleased(function(player)
		local a = active[player]
		if a then
			if DataService.canMutate(player) then
				rules.settle(a.profile, now())
			end
			for _, res in a.residents do
				res.node:Destroy()
			end
		end
		if a and a.prompt then
			a.prompt:Destroy()
		end
		active[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		loaded[player] = nil
	end)
	NetService.on("PlaceAnimal", function(player, id)
		change(player, "place", id)
	end)
	NetService.on("StoreAnimal", function(player, id)
		change(player, "store", id)
	end)
	NetService.on("SellAnimal", sellOne)
	NetService.on("SellAll", sellAll)
	NetService.on("SetFavorite", setFavorite)
	NetService.on("UpgradeCapacity", function(player)
		upgrade(player)
	end)
	NetService.on("PlaceBest", function(player)
		local a = active[player]
		if not a or not DataService.canMutate(player) then
			return result(player, "best", false, "Your save isn't ready yet", nil)
		end
		local moved = rules.placeBest(a.profile, now())
		syncResidents(a)
		publish(player, a)
		DataService.sync(player)
		CarryService.sync(player, a.profile)
		result(player, "best", true, if moved == 0 then "Your best animals are already home" else nil, nil)
	end)
	SimulationService.register("Habitat", tick)
	print("[HabitatService] ready")
end

-- For the catch reveal: this animal's cash/s and whether the pen has room.
function HabitatService.describe(player: Player, animalId: string): (string, boolean)
	local a = active[player]
	if not a then
		return "0", true
	end
	local record = a.profile.animals[animalId]
	local rate = if record then rules.rateOf(record) else "0"
	return rate, rules.placedCount(a.profile) >= a.profile.capacity
end

-- After a catch: refresh bag counts.
function HabitatService.refresh(player: Player)
	local a = active[player]
	if a then
		publish(player, a)
	end
end

return HabitatService
