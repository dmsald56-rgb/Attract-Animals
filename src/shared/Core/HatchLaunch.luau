--!strict
-- HatchLaunch: numbers for the P5 egg launch (D-057). Pure: the Hatch config is passed in.
--   plan(oneIn, cfg)       → { duration, height, decades } for a catch that is "1 in oneIn"
--   counterAt(a, oneIn)    → the counter shown at progress a (0–1): climbs on a log scale 1 → oneIn
--   heightAt(a, height)    → altitude at progress a (eases in, so the egg accelerates)
--   layerAt(value, cfg)    → index of the sky layer reached by counter value `value`

export type Config = {
	LAUNCH_MIN_TIME: number,
	LAUNCH_MAX_TIME: number,
	LAUNCH_TIME_PER_DECADE: number,
	LAUNCH_BASE_HEIGHT: number,
	LAUNCH_HEIGHT_PER_DECADE: number,
	LAUNCH_MAX_HEIGHT: number,
	LAUNCH_LAYERS: { { oneIn: number, name: string, tint: string, alpha: number } },
}

export type Plan = { duration: number, height: number, decades: number }

local HatchLaunch = {}

local function decadesOf(oneIn: number): number
	if oneIn ~= oneIn or oneIn <= 1 then
		return 0
	end
	if oneIn == math.huge then
		return 12
	end
	return math.log10(oneIn)
end

function HatchLaunch.plan(oneIn: number, cfg: Config): Plan
	local d = decadesOf(oneIn)
	return {
		duration = math.min(cfg.LAUNCH_MIN_TIME + d * cfg.LAUNCH_TIME_PER_DECADE, cfg.LAUNCH_MAX_TIME),
		height = math.min(cfg.LAUNCH_BASE_HEIGHT + d * cfg.LAUNCH_HEIGHT_PER_DECADE, cfg.LAUNCH_MAX_HEIGHT),
		decades = d,
	}
end

function HatchLaunch.counterAt(a: number, oneIn: number): number
	local d = decadesOf(oneIn)
	local t = math.clamp(a, 0, 1)
	-- ease-out so the last digits settle instead of jumping at the end
	local eased = 1 - (1 - t) ^ 2
	return math.max(1, math.floor(10 ^ (d * eased) + 0.5))
end

function HatchLaunch.heightAt(a: number, height: number): number
	local t = math.clamp(a, 0, 1)
	return height * t * t * (3 - 2 * t) -- smoothstep: slow lift-off, fast middle, gentle top
end

function HatchLaunch.layerAt(value: number, cfg: Config): number
	local index = 1
	for i, layer in cfg.LAUNCH_LAYERS do
		if value >= layer.oneIn then
			index = i
		end
	end
	return index
end

return HatchLaunch
