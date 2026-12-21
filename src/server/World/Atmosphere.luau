--!strict
-- Atmosphere: golden-hour lighting with a big bright sun at the far end of the lane (owner
-- reference, 2026-12-02). The sun's direction comes from ClockTime + GeographicLatitude, so at
-- startup we search both for the setting that puts the sun low over the lane (+Z), then add a
-- large sun disc (Sky.SunAngularSize), bloom, sun rays and a warm haze. No asset ids: the Sky
-- keeps Roblox's default textures. Tunables live in Config/World.SUN.

local Lighting = game:GetService("Lighting")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local WorldConfig = require(Shared.Config.World)
local DecorConfig = require(Shared.Config.Decor)
local Workspace = game:GetService("Workspace")

local Atmosphere = {}

local function child<T>(className: string, name: string): T
	local existing = Lighting:FindFirstChildOfClass(className)
	if existing then
		return existing :: any
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return inst :: any
end

-- Finds the ClockTime/latitude whose sun direction is closest to `want` (unit vector).
local function aimSun(want: Vector3)
	local bestClock, bestLat, bestDot = 7, 0, -2
	for lat = -66, 66, 3 do
		Lighting.GeographicLatitude = lat
		for clock = 4, 20, 0.25 do
			Lighting.ClockTime = clock
			local d = Lighting:GetSunDirection():Dot(want)
			if d > bestDot then
				bestClock, bestLat, bestDot = clock, lat, d
			end
		end
	end
	Lighting.GeographicLatitude = bestLat
	Lighting.ClockTime = bestClock
	return bestDot
end

function Atmosphere.apply()
	local cfg = WorldConfig.SUN
	local want = Vector3.new(0, math.tan(math.rad(cfg.ELEVATION)), 1).Unit -- down the lane, low
	local match = aimSun(want)

	Lighting.Brightness = cfg.BRIGHTNESS
	Lighting.OutdoorAmbient = Color3.fromHex(cfg.OUTDOOR_AMBIENT) -- lifts the faces in the sun's shadow
	Lighting.Ambient = Color3.fromHex(cfg.AMBIENT)
	Lighting.ColorShift_Top = Color3.fromHex(cfg.SUN_TINT)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.GlobalShadows = true

	local sky = child("Sky", "GoldenSky") :: Sky
	sky.SunAngularSize = cfg.SUN_SIZE
	sky.CelestialBodiesShown = true
	sky.StarCount = 0

	local atmo = child("Atmosphere", "GoldenHaze") :: Atmosphere
	atmo.Density = 0.28
	atmo.Offset = 0.2
	atmo.Color = Color3.fromHex("#FFD9A8")
	atmo.Decay = Color3.fromHex("#FFA65C")
	atmo.Glare = 0.9
	atmo.Haze = 1.4

	local bloom = child("BloomEffect", "SunBloom") :: BloomEffect
	bloom.Intensity = 0.8
	bloom.Size = 36
	bloom.Threshold = 1.6 -- only the sun and neon bloom, never the studded ground

	local rays = child("SunRaysEffect", "SunRays") :: SunRaysEffect
	rays.Intensity = 0.14
	rays.Spread = 0.55

	-- P6 (D-058): a gentle grade (a little more contrast and colour, warm tint) and soft clouds.
	local grade = child("ColorCorrectionEffect", "WarmGrade") :: ColorCorrectionEffect
	grade.Contrast = DecorConfig.GRADE.contrast
	grade.Saturation = DecorConfig.GRADE.saturation
	grade.TintColor = Color3.fromHex(DecorConfig.GRADE.tint)
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
		clouds.Cover = DecorConfig.CLOUDS.cover
		clouds.Density = DecorConfig.CLOUDS.density
		clouds.Color = Color3.fromHex(DecorConfig.CLOUDS.color)
		clouds.Parent = terrain
	end

	print(("[Atmosphere] golden hour - ClockTime %.2f, latitude %d, sun match %.2f"):format(Lighting.ClockTime, Lighting.GeographicLatitude, match))
end

return Atmosphere
