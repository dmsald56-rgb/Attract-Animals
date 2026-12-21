--!strict
-- Advent: pure rules for the Christmas calendar (Config/Advent). No requires; config, BigNum and
-- the rod list are passed in. State lives in the profile: advent = { year, opened, lastDay }.
--   opened  = doors opened so far (0–24)
--   lastDay = UTC day number (os.time() // 86400) of the last opened door (-1 = never)

export type State = { year: number, opened: number, lastDay: number }
export type Status = { active: boolean, opened: number, ready: boolean, nextDoor: number?, secondsToNext: number }

local DAY = 86400

local Advent = {}

local function fresh(cfg: any, state: any): State
	if type(state) ~= "table" or state.year ~= cfg.YEAR then
		return { year = cfg.YEAR, opened = 0, lastDay = -1 }
	end
	return state
end

function Advent.status(cfg: any, state: any, now: number): Status
	local s = fresh(cfg, state)
	local today = now // DAY
	local active = now >= cfg.STARTS and now < cfg.ENDS
	local more = s.opened < #cfg.DOORS
	local ready = active and more and s.lastDay ~= today
	return {
		active = active,
		opened = s.opened,
		ready = ready,
		nextDoor = if more then s.opened + 1 else nil,
		secondsToNext = if ready then 0 else (today + 1) * DAY - now,
	}
end

-- Cash for a door: cashPct % of the next rod's price (or the equipped rod's when it is the best).
function Advent.cashFor(cfg: any, BigNum: any, rods: { { price: string } }, rodTier: number, door: any): string
	if not door.cashPct then
		return "0"
	end
	local target = rods[math.min(rodTier + 1, #rods)]
	local cash = (BigNum.divSmall(BigNum.mulSmall(target.price, door.cashPct), 100))
	if BigNum.compare(cash, tostring(cfg.MIN_CASH)) < 0 then
		cash = tostring(cfg.MIN_CASH)
	end
	return cash
end

-- Opens today's door. Mutates `profile.advent`, `profile.cash`, `profile.luckySnipes`.
-- Returns ok, reason?, reward { door, cash, lucky }.
function Advent.claim(cfg: any, BigNum: any, rods: any, profile: any, now: number): (boolean, string?, any)
	local st = Advent.status(cfg, profile.advent, now)
	if not st.active then
		return false, "The Advent Calendar isn't open right now", nil
	end
	if not st.nextDoor then
		return false, "You opened every door - Merry Christmas!", nil
	end
	if not st.ready then
		return false, "Come back tomorrow for the next door", nil
	end
	local s = fresh(cfg, profile.advent)
	local door = cfg.DOORS[st.nextDoor]
	local cash = Advent.cashFor(cfg, BigNum, rods, profile.rod and profile.rod.equipped or 1, door)
	local lucky = door.lucky or 0
	s.opened += 1
	s.lastDay = now // DAY
	profile.advent = s
	if cash ~= "0" then
		profile.cash = BigNum.add(profile.cash, cash)
	end
	if lucky > 0 then
		profile.luckySnipes = (tonumber(profile.luckySnipes) or 0) + lucky
	end
	return true, nil, { door = st.nextDoor, cash = cash, lucky = lucky }
end

return Advent
