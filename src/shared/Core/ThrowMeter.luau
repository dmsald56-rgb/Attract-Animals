--!strict
-- ThrowMeter: the THROW! skill-check rules (D-052). Pure: the config is passed in, no requires.
-- Server and client share it: the client draws the marker from server time, the server judges the
-- click time the client reports, clamped into [max(start, now - MAX_LAG), now], so a late or
-- invented time can't pick a zone the marker wasn't near.

export type Config = {
	PERIOD: number,
	ZONES: { { id: string, name: string, halfWidth: number, mult: number, color: string } },
	MAX_LAG: number,
	TIMEOUT: number,
}

local ThrowMeter = {}

-- Marker position 0–1 at time `t` for a meter that started at `start` (triangle sweep 0 → 1 → 0).
function ThrowMeter.position(t: number, start: number, period: number): number
	local phase = ((t - start) / period) % 1
	if phase < 0 then
		phase += 1
	end
	return if phase < 0.5 then phase * 2 else 2 - phase * 2
end

-- Index of the zone the position falls in (1 = centre zone).
function ThrowMeter.zoneAt(pos: number, cfg: Config): number
	local d = math.abs(math.clamp(pos, 0, 1) - 0.5)
	for i, zone in cfg.ZONES do
		if d <= zone.halfWidth + 1e-9 then
			return i
		end
	end
	return #cfg.ZONES
end

-- Clamps a reported click time into what the server can believe.
function ThrowMeter.clampTime(clickAt: any, start: number, now: number, cfg: Config): number
	local lo = math.max(start, now - cfg.MAX_LAG)
	if type(clickAt) ~= "number" or clickAt ~= clickAt or clickAt == math.huge or clickAt == -math.huge then
		return now
	end
	return math.clamp(clickAt, lo, now)
end

-- Judges a throw: returns the zone index and its luck multiplier.
function ThrowMeter.judge(clickAt: any, start: number, now: number, cfg: Config): (number, number)
	local t = ThrowMeter.clampTime(clickAt, start, now, cfg)
	local index = ThrowMeter.zoneAt(ThrowMeter.position(t, start, cfg.PERIOD), cfg)
	return index, cfg.ZONES[index].mult
end

-- The zone a timed-out throw gets (the outermost one).
function ThrowMeter.timeoutZone(cfg: Config): (number, number)
	return #cfg.ZONES, cfg.ZONES[#cfg.ZONES].mult
end

return ThrowMeter
