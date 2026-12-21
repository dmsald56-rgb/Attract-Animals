--!strict
-- AdventService: the Christmas Advent Calendar (rules in Shared/Core/Advent, doors in
-- Config/Advent). Remote ClaimAdvent() → AdventResult(ok, reason?, door?, cash?, lucky?).
-- Server time only (os.time, UTC days); the client never sends a date. Publishes Player
-- attributes AdventActive, AdventOpened, AdventReady, AdventNextAt (UTC seconds).

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Core.BigNum)
local NumberFormat = require(Shared.Core.NumberFormat)
local Advent = require(Shared.Core.Advent)
local AdventConfig = require(Shared.Config.Advent)
local Gear = require(Shared.Config.Catalog.Gear)

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local NetService = require(Server.Net.NetService)

local AdventService = {}

local function publish(player: Player, profile: any)
	local now = os.time()
	local st = Advent.status(AdventConfig, profile.advent, now)
	player:SetAttribute("AdventActive", st.active)
	player:SetAttribute("AdventOpened", st.opened)
	player:SetAttribute("AdventReady", st.ready)
	player:SetAttribute("AdventNextAt", now + st.secondsToNext)
	-- the next door's preview (cash scales with the rod), for the calendar card
	local door = if st.nextDoor then AdventConfig.DOORS[st.nextDoor] else nil
	player:SetAttribute("AdventNextCash", if door then Advent.cashFor(AdventConfig, BigNum, Gear.rods, profile.rod.equipped, door) else "0")
end

local function claim(player: Player)
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return NetService.fire("AdventResult", player, false, "Your save isn't ready yet")
	end
	local ok, reason, reward = Advent.claim(AdventConfig, BigNum, Gear.rods, profile, os.time())
	if not ok then
		publish(player, profile)
		return NetService.fire("AdventResult", player, false, reason)
	end
	player:SetAttribute("LuckySnipes", tonumber(profile.luckySnipes) or 0)
	publish(player, profile)
	DataService.sync(player)
	print(("[AdventService] %s opened door %d: +%s cash, +%d Lucky Snipe"):format(player.Name, reward.door, NumberFormat.cash(reward.cash), reward.lucky))
	NetService.fire("AdventResult", player, true, nil, reward.door, reward.cash, reward.lucky)
end

function AdventService.Start()
	DataService.onLoaded(function(player, profile)
		publish(player, profile)
	end)
	NetService.on("ClaimAdvent", function(player: Player)
		-- No payload; the server decides the day.
		claim(player)
	end)
	-- Midnight rollover: refresh everyone's "door ready" flag once a minute (cheap, no per-frame work).
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in Players:GetPlayers() do
				local profile = DataService.get(player)
				if profile then
					publish(player, profile)
				end
			end
		end
	end)
	print("[AdventService] ready")
end

return AdventService
