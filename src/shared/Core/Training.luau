--!strict
-- Training: personal training station rules (V6/V7 §8). Pure; dependencies passed in.
-- While training, about once per second a completed tick pays RangeCurve.trainGain(highest
-- unlocked band, rod, station). Elapsed time is settled in whole ticks and bounded per settlement
-- (MAX_TICKS), so a server hitch or a stale timer can never pay a burst. Each tick uses the band
-- reached so far (a gate crossed mid-settlement applies from the next tick). Station upgrades are
-- bought with earned cash; the caller settles pending ticks under the old stats first.
-- Profile fields: range, cash, rod.equipped, station (tier, 1 = Wooden, free).

export type Deps = { BigNum: any, NumberFormat: any, RangeCurve: any, Gear: any, Biomes: any }
export type Session = { lastTick: number }

local TICK_SECONDS = 1
local MAX_TICKS = 3

local Training = {}

function Training.new(deps: Deps)
	local B = deps.BigNum
	local stations = deps.Gear.stations
	local api = {}

	function api.start(now: number): Session
		return { lastTick = now }
	end

	function api.gainPerTick(profile: any): string
		local band = deps.RangeCurve.bandFor(profile.range)
		return deps.RangeCurve.trainGain(band, profile.rod.equipped, profile.station)
	end

	-- Pays whole elapsed ticks. Returns total Range gained (string) and the number of ticks.
	function api.settle(session: Session, profile: any, now: number): (string, number)
		local ticks = math.floor((now - session.lastTick) / TICK_SECONDS)
		if ticks <= 0 then
			return "0", 0
		end
		session.lastTick += ticks * TICK_SECONDS
		ticks = math.min(ticks, MAX_TICKS)
		local total = "0"
		for _ = 1, ticks do
			local gain = api.gainPerTick(profile)
			local before = profile.range
			local after = deps.RangeCurve.apply(before, gain)
			profile.range = after
			total = B.add(total, (B.sub(after, before)) :: string)
		end
		return total, ticks
	end

	-- Buys a better station with earned cash. Returns ok, reason?.
	function api.buyStation(profile: any, tier: any): (boolean, string?)
		if type(tier) ~= "number" or tier % 1 ~= 0 or not stations[tier] then
			return false, "Unknown station"
		end
		local st = stations[tier]
		if tier <= profile.station then
			return false, ("You already have a %s station or better"):format(st.name)
		end
		local left = B.sub(profile.cash, st.price)
		if not left then
			return false, ("You need %s for the %s station"):format(deps.NumberFormat.cash(st.price), st.name)
		end
		profile.cash = left
		profile.station = tier
		return true, nil
	end

	-- What the training panel shows (progress is a display-only fraction).
	function api.info(profile: any): any
		local band = deps.RangeCurve.bandFor(profile.range)
		local nextBiome, remaining = deps.RangeCurve.nextGate(profile.range)
		local progress = 1
		if nextBiome then
			local from = tonumber(deps.Biomes.list[band].entry) or 0
			local to = tonumber(nextBiome.entry) or 1
			local now = tonumber(profile.range) or 0
			progress = math.clamp((now - from) / math.max(to - from, 1), 0, 1)
		end
		local st = stations[profile.station]
		local nextSt = stations[profile.station + 1]
		return {
			gain = api.gainPerTick(profile),
			stationTier = profile.station,
			stationName = st.name,
			multiplier = st.multiplier,
			nextBiome = if nextBiome then nextBiome.name else nil,
			remaining = remaining,
			progress = progress,
			nextStation = if nextSt then { tier = nextSt.tier, name = nextSt.name, price = nextSt.price, multiplier = nextSt.multiplier } else nil,
		}
	end

	function api.sanitize(profile: any)
		if type(profile.station) ~= "number" or profile.station % 1 ~= 0 or not stations[profile.station] then
			profile.station = 1
		end
	end

	return api
end

Training.TICK_SECONDS = TICK_SECONDS
Training.MAX_TICKS = MAX_TICKS

return Training
