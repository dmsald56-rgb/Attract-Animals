--!strict
-- Ledger: pure coin rules on a profile (no requires). The only code that changes coins.
-- One-time rewards are guarded by a flag set in the same step, so repeat events, replays after
-- a disconnect or double requests can never pay twice. Every change is recorded (last 50).

local Ledger = {}

local MAX_ENTRIES = 50

export type Entry = { t: number, delta: number, reason: string }

local function record(profile: any, delta: number, reason: string, now: number)
	if type(profile.ledger) ~= "table" then
		profile.ledger = {}
	end
	table.insert(profile.ledger, { t = now, delta = delta, reason = reason })
	while #profile.ledger > MAX_ENTRIES do
		table.remove(profile.ledger, 1)
	end
end

local function validAmount(amount: any): boolean
	return typeof(amount) == "number" and amount == amount and amount > 0 and amount % 1 == 0 and amount < 1e9
end

-- Adds coins. With `onceFlag`, pays only the first time. Returns paid, reasonIfNot.
function Ledger.grant(profile: any, amount: number, reason: string, onceFlag: string?, now: number): (boolean, string?)
	if not validAmount(amount) then
		return false, "bad amount"
	end
	if onceFlag and profile.flags[onceFlag] then
		return false, "already paid"
	end
	profile.coins += amount
	if onceFlag then
		profile.flags[onceFlag] = true
	end
	record(profile, amount, reason, now)
	return true, nil
end

-- Removes coins if the balance covers it. Returns spent, reasonIfNot.
function Ledger.spend(profile: any, amount: number, reason: string, now: number): (boolean, string?)
	if not validAmount(amount) then
		return false, "bad amount"
	end
	if profile.coins < amount then
		return false, "not enough coins"
	end
	profile.coins -= amount
	record(profile, -amount, reason, now)
	return true, nil
end

return table.freeze(Ledger)
