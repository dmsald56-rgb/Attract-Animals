--!strict
-- EconomyService: the single place coins change (rules in Economy/Ledger). Checks the profile
-- is writable, applies the ledger rule, publishes the Coins attribute and logs the change.

local Workspace = game:GetService("Workspace")

local Server = script.Parent.Parent
local DataService = require(Server.Data.DataService)
local Ledger = require(script.Parent.Ledger)

local EconomyService = {}

-- Grants coins; with onceFlag, only the first time ever. Returns true if paid now.
function EconomyService.grant(player: Player, amount: number, reason: string, onceFlag: string?): boolean
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return false
	end
	local ok, why = Ledger.grant(profile, amount, reason, onceFlag, Workspace:GetServerTimeNow())
	if ok then
		DataService.sync(player)
		print(("[EconomyService] +%d to %s (%s) -> %d"):format(amount, player.Name, reason, profile.coins))
	elseif why ~= "already paid" then
		warn(("[EconomyService] Grant refused for %s: %s"):format(player.Name, tostring(why)))
	end
	return ok
end

-- Spends coins if the balance covers it. Returns true if spent.
function EconomyService.spend(player: Player, amount: number, reason: string): (boolean, string?)
	local profile = DataService.get(player)
	if not profile or not DataService.canMutate(player) then
		return false, "Saving is paused - please rejoin"
	end
	local ok, why = Ledger.spend(profile, amount, reason, Workspace:GetServerTimeNow())
	if ok then
		DataService.sync(player)
		print(("[EconomyService] -%d from %s (%s) -> %d"):format(amount, player.Name, reason, profile.coins))
	end
	return ok, why
end

return EconomyService
