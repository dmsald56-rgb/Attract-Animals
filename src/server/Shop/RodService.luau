--!strict
-- RodService: buys and equips rods with earned cash (rules in Shared/Core/RodShop).
-- Remotes BuyRod(tier) / EquipRod(tier) → ShopResult(action, ok, reason, tier). Validates types,
-- profile writable and rate limits (NetService); no distance check (buying from the HUD Shop
-- button is fine: earned cash only). Publishes Player attributes RodTier, RodName, RodsOwned
-- ("1,2,3"); clients build the shop cards with the same pure module, so previews match.
-- A cast in progress keeps the rod it started with (CastService snapshots the tier).
-- The equipped rod is held in the right hand (Shared/HeldRodModel, late tiers with auras); it is
-- hidden while the player carries a caught animal (attribute Carrying). A running trail on the
-- root (D-061) takes the rod's accent → tip colours.


local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local Dice = require(Shared.Core.Dice)
local RangeCurve = require(Shared.Core.RangeCurve)
local RodShop = require(Shared.Core.RodShop)
local Biomes = require(Shared.Config.Catalog.Biomes)
local Gear = require(Shared.Config.Catalog.Gear)
local Economy = require(Shared.Config.Economy)
local HeldRodModel = require(Shared.HeldRodModel)
local RodLooks = require(Shared.Config.RodLooks)
local Tuning = require(Shared.Config.Tuning)
local Players = game:GetService("Players")

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local NetService = require(Server.Net.NetService)
local Guard = require(Server.Net.Guard)

local RodService = {}

local range = RangeCurve.new({ BigNum = BigNum, Biomes = Biomes, Gear = Gear, Economy = Economy })
local shop = RodShop.new({ BigNum = BigNum, NumberFormat = NumberFormat, Gear = Gear, Dice = Dice, RangeCurve = range })

-- Puts the equipped rod in the character's right hand (replaces any held rod).
local function holdRod(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild("HeldRod")
	if old then
		old:Destroy()
	end
	local tier = player:GetAttribute("RodTier")
	if typeof(tier) ~= "number" or player:GetAttribute("Carrying") ~= nil then
		return
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local model = HeldRodModel.build(tier)
	local handle = model.PrimaryPart :: BasePart
	-- R15 hand: grip in the palm; R6 arm: grip at the bottom of the arm. Rod points forward and up.
	local drop = if hand.Name == "RightHand" then -0.15 else -1
	model:PivotTo(hand.CFrame * CFrame.new(0, drop, 0) * CFrame.Angles(math.rad(35), 0, 0))
	local weld = Instance.new("Weld")
	weld.Name = "RodGrip"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = CFrame.new(0, drop, 0) * CFrame.Angles(math.rad(35), 0, 0)
	weld.Parent = handle
	model.Parent = character
end

-- Running trail on the root (D-061): two attachments + a Trail, recoloured when the rod changes.
-- Server-made so everyone sees it; a Trail draws only while the character is moving.
local function setTrail(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local tier = player:GetAttribute("RodTier")
	local look = RodLooks[math.clamp(if typeof(tier) == "number" then tier else 1, 1, #RodLooks)]
	local existing = root:FindFirstChild("RunTrail")
	local trail: Trail
	if existing and existing:IsA("Trail") then
		trail = existing
	else
		local cfg = Tuning.Trail
		local a0 = Instance.new("Attachment")
		a0.Name = "RunTrailTop"
		a0.Position = Vector3.new(0, cfg.HEIGHT / 2 - 0.4, 0.4)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Name = "RunTrailBottom"
		a1.Position = Vector3.new(0, -cfg.HEIGHT / 2 - 0.4, 0.4)
		a1.Parent = root
		local t = Instance.new("Trail")
		t.Name = "RunTrail"
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = cfg.LIFETIME
		t.MinLength = 0.2
		t.FaceCamera = true
		t.LightEmission = cfg.LIGHT_EMISSION
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, cfg.WIDTH / cfg.HEIGHT), NumberSequenceKeypoint.new(1, 0) })
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
		t.Parent = root
		trail = t
	end
	trail.Color = ColorSequence.new(Color3.fromHex(look.accent), Color3.fromHex(look.tip))
end

local function publish(player: Player, profile: any)
	local owned = {}
	for tier = 1, #Gear.rods do
		if shop.owns(profile, tier) then
			table.insert(owned, tostring(tier))
		end
	end
	player:SetAttribute("RodTier", profile.rod.equipped)
	player:SetAttribute("RodName", Gear.rods[profile.rod.equipped].name)
	player:SetAttribute("RodsOwned", table.concat(owned, ","))
	player:SetAttribute("LuckySnipes", tonumber(profile.luckySnipes) or 0) -- Lucky Snipe charges (D-048)
	holdRod(player)
	setTrail(player)
end

local function handle(player: Player, action: string, tier: any)
	if not Guard.isInt(tier, 1, #Gear.rods) then
		return
	end
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return NetService.fire("ShopResult", player, action, false, "Your save isn't ready yet", tier)
	end
	local fn = if action == "buy" then shop.buy else shop.equip
	local ok, reason = fn(profile, tier)
	if ok then
		publish(player, profile)
		DataService.sync(player)
		print(("[RodService] %s %s %s (cash %s)"):format(player.Name, if action == "buy" then "bought" else "equipped", Gear.rods[tier].name, profile.cash))
	end
	NetService.fire("ShopResult", player, action, ok, reason, tier)
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("RightHand", 5)
		character:WaitForChild("HumanoidRootPart", 5)
		holdRod(player)
		setTrail(player)
	end)
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		holdRod(player)
	end)
end

function RodService.Start()
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	DataService.onLoaded(function(player, profile)
		shop.sanitize(profile)
		publish(player, profile)
	end)
	NetService.on("BuyRod", function(player, tier)
		handle(player, "buy", tier)
	end)
	NetService.on("EquipRod", function(player, tier)
		handle(player, "equip", tier)
	end)
	print("[RodService] ready")
end

return RodService
