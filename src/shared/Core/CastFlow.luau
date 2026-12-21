--!strict
-- CastFlow: the server-side cast state machine (V6 §6), pure and time-driven:
--   aiming → interested → eating → (commit)   with "lost" back to aiming.
-- `step(cast, inRegion, now, cfg)` advances one cast and returns an event name or nil:
--   "noticed"  the animal turns toward the lure (reserve it)
--   "lost"     the lure left the region too long (free the reservation)
--   "bite"     the animal reaches up and starts eating
--   "commit"   eating finished: recheck everything, then grant the catch
-- The caller owns the rechecks and rewards; this module only decides timing.

export type Cast = {
	state: string, -- "aiming" | "interested" | "eating" | "done"
	since: number, -- when the current state began
	inSince: number?, -- when the lure entered the region (aiming)
	outSince: number?, -- when the lure left the region (interested)
}

local CastFlow = {}

function CastFlow.new(now: number): Cast
	return { state = "aiming", since = now, inSince = nil, outSince = nil }
end

function CastFlow.step(cast: Cast, inRegion: boolean, now: number, cfg: any): string?
	if cast.state == "aiming" then
		if inRegion then
			cast.inSince = cast.inSince or now
			if now - (cast.inSince :: number) >= cfg.INTEREST_AFTER then
				cast.state, cast.since, cast.outSince = "interested", now, nil
				return "noticed"
			end
		else
			cast.inSince = nil
		end
	elseif cast.state == "interested" then
		if inRegion then
			cast.outSince = nil
			if now - cast.since >= cfg.BITE_AFTER then
				cast.state, cast.since = "eating", now
				return "bite"
			end
		else
			cast.outSince = cast.outSince or now
			if now - (cast.outSince :: number) >= cfg.LOSE_AFTER then
				cast.state, cast.since, cast.inSince, cast.outSince = "aiming", now, nil, nil
				return "lost"
			end
		end
		if now - cast.since >= cfg.RESERVE_TIME then
			cast.state, cast.since, cast.inSince, cast.outSince = "aiming", now, nil, nil
			return "lost"
		end
	elseif cast.state == "eating" then
		-- Once it bites, the lure no longer matters: the animal is eating.
		if now - cast.since >= cfg.EAT_TIME then
			cast.state, cast.since = "done", now
			return "commit"
		end
	end
	return nil
end

-- Is the lure inside the feeding region above an animal standing at (ax, groundY, az)?
function CastFlow.inRegion(lx: number, ly: number, lz: number, ax: number, groundY: number, az: number, cfg: any): boolean
	local dx, dz = lx - ax, lz - az
	local h = ly - groundY
	return dx * dx + dz * dz <= cfg.FEED_RADIUS * cfg.FEED_RADIUS and h >= cfg.FEED_MIN_HEIGHT and h <= cfg.FEED_MAX_HEIGHT
end

return CastFlow
