--!strict
-- PlantService: buys bait plants with earned cash (rules in Shared/Core/PlantShop). A purchase
-- grants a placeable plant (the HUD Plant card appears); planting it unlocks its bait (CropService).
-- Remote BuyPlant(plantId) → ShopResult("plant", ok, reason, plantId). Validates types, profile
-- writable, rate limit (NetService). Clients build the plant cards with the same pure module.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local RangeCurve = require(Shared.Core.RangeCurve)
local PlantShop = require(Shared.Core.PlantShop)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Species = require(Shared.Config.Catalog.Species)
local Gear = require(Shared.Config.Catalog.Gear)
local Economy = require(Shared.Config.Economy)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local NetService = require(Server.Net.NetService)
local Guard = require(Server.Net.Guard)
local CropService = require(Server.Crops.CropService)

local PlantService = {}

local range = RangeCurve.new({ BigNum = BigNum, Biomes = Biomes, Gear = Gear, Economy = Economy })
local shop = PlantShop.new({ BigNum = BigNum, NumberFormat = NumberFormat, Gear = Gear, Species = Species, Biomes = Biomes, RangeCurve = range })

function PlantService.Start()
	NetService.on("BuyPlant", function(player: Player, plantId: any)
		if not Guard.isString(plantId, 32) then
			return
		end
		local profile = DataService.get(player)
		if not profile or not DataService.canMutate(player) then
			return NetService.fire("ShopResult", player, "plant", false, "Your save isn't ready yet", plantId)
		end
		local ok, reason = shop.buy(profile, plantId)
		if ok then
			CropService.refresh(player)
			DataService.sync(player)
			print(("[PlantService] %s bought a %s (cash %s)"):format(player.Name, plantId, (profile :: any).cash))
		end
		NetService.fire("ShopResult", player, "plant", ok, reason, plantId)
	end)
	print("[PlantService] ready")
end

return PlantService
