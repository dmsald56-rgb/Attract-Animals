--!strict
-- Wander: pure walk legs for wild animals (no requires). A leg moves from (fromX, fromZ) to
-- (toX, toZ) starting at `start` for `duration` seconds, then the animal rests until `nextAt`.
-- The server keeps legs as attributes; clients render positions from the same legs, so motion
-- is smooth without per-frame network traffic (D-008 pattern).

export type Leg = { fromX: number, fromZ: number, toX: number, toZ: number, start: number, duration: number, nextAt: number }
export type Rect = { minX: number, maxX: number, minZ: number, maxZ: number }

local Wander = {}

function Wander.position(leg: Leg, now: number): (number, number)
	if leg.duration <= 0 or now >= leg.start + leg.duration then
		return leg.toX, leg.toZ
	end
	if now <= leg.start then
		return leg.fromX, leg.fromZ
	end
	local a = (now - leg.start) / leg.duration
	return leg.fromX + (leg.toX - leg.fromX) * a, leg.fromZ + (leg.toZ - leg.fromZ) * a
end

-- Standing still at (x, z) from now on (used while an animal is reserved by a lure).
function Wander.hold(x: number, z: number, now: number): Leg
	return { fromX = x, fromZ = z, toX = x, toZ = z, start = now, duration = 0, nextAt = math.huge }
end

-- Next leg from the current position, staying inside `area`. `rng()` returns [0, 1).
function Wander.nextLeg(rng: () -> number, x: number, z: number, area: Rect, now: number, cfg: any): Leg
	local angle = rng() * math.pi * 2
	local dist = cfg.WANDER_STEP * (0.35 + 0.65 * rng())
	local tx = math.clamp(x + math.cos(angle) * dist, area.minX, area.maxX)
	local tz = math.clamp(z + math.sin(angle) * dist, area.minZ, area.maxZ)
	local speed = cfg.SPEED_MIN + (cfg.SPEED_MAX - cfg.SPEED_MIN) * rng()
	local length = math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2)
	local duration = length / speed
	local pause = cfg.PAUSE_MIN + (cfg.PAUSE_MAX - cfg.PAUSE_MIN) * rng()
	return { fromX = x, fromZ = z, toX = tx, toZ = tz, start = now, duration = duration, nextAt = now + duration + pause }
end

-- A straight walk from (x, z) to (tx, tz) at `speed` studs/s, resting `pause` seconds after
-- (used to walk out of a burrow into the band and back into a burrow to leave).
function Wander.toward(x: number, z: number, tx: number, tz: number, now: number, speed: number, pause: number?): Leg
	local length = math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2)
	local duration = if speed > 0 then length / speed else 0
	return { fromX = x, fromZ = z, toX = tx, toZ = tz, start = now, duration = duration, nextAt = now + duration + (pause or 0) }
end

-- Waypoints for crossing the band from a burrow at x = fromX to the far side (toward toX):
-- `steps` points inside `area`, each further across in x, zig-zagging in z (owner, 2026-12-02:
-- animals come out of one burrow, cross the lane and disappear into the burrow on the other side).
function Wander.crossRoute(rng: () -> number, fromX: number, toX: number, area: Rect, steps: number): { { number } }
	local x0 = if toX >= fromX then area.minX else area.maxX
	local x1 = if toX >= fromX then area.maxX else area.minX
	local out = {}
	for k = 1, steps do
		local a = (k - 0.5 + (rng() - 0.5) * 0.6) / steps
		table.insert(out, { x0 + (x1 - x0) * a, area.minZ + (area.maxZ - area.minZ) * rng() })
	end
	return out
end

-- Has the leg's walk finished at `now`?
function Wander.arrived(leg: Leg, now: number): boolean
	return now >= leg.start + leg.duration
end

-- Index of the nearest point in `points` ({ {x, z} }) to (x, z).
function Wander.nearest(points: { { number } }, x: number, z: number): number
	local best, bestD = 1, math.huge
	for i, p in points do
		local d = (p[1] - x) ^ 2 + (p[2] - z) ^ 2
		if d < bestD then
			best, bestD = i, d
		end
	end
	return best
end

-- Facing angle (radians, around Y) of a leg, for turning the model toward where it walks.
function Wander.heading(leg: Leg): number
	local dx, dz = leg.toX - leg.fromX, leg.toZ - leg.fromZ
	if dx * dx + dz * dz < 1e-6 then
		return 0
	end
	return math.atan2(-dx, -dz)
end

return Wander
