--!strict
-- Auras for late-game items (owner, 2026-12-02: late rods and plants must look worth the grind).
-- Rods tiers 9–16 (held rod) and plants tiers 11–15 (planted crop). Particle textures are Roblox's
-- built-in engine textures (rbxasset://, shipped with the client, no upload, no asset ids).
-- Rings: small Neon blocks in a circle that spin (client AuraSpinner).

export type Spec = {
	colors: { string }, -- particle colour start → end
	texture: string,
	rate: number, -- particles per second
	size: number, -- studs
	speed: number,
	lifetime: number,
	light: string?, -- PointLight colour
	ring: string?, -- ring colour (nil = no ring)
	rings: number?, -- how many rings (stacked, alternating spin)
	spin: number?, -- ring spin, radians per second
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local rods: { [number]: Spec } = {
	[9] = { colors = { "#FFB03A", "#FF4A10" }, texture = FIRE, rate = 18, size = 0.45, speed = 1.5, lifetime = 0.8, light = "#FF7A2E" },
	[10] = { colors = { "#FFD83A", "#E8242E" }, texture = FIRE, rate = 22, size = 0.5, speed = 2, lifetime = 0.8, light = "#FF5A2E", ring = "#FF8A3A", rings = 1, spin = 1.5 },
	[11] = { colors = { "#D2A8FF", "#3A0A6A" }, texture = SMOKE, rate = 16, size = 0.6, speed = 0.6, lifetime = 1.4, light = "#A04DFF", ring = "#A04DFF", rings = 2, spin = 2.2 },
	[12] = { colors = { "#FF7AD9", "#6AB8FF" }, texture = SPARKLE, rate = 26, size = 0.35, speed = 0.8, lifetime = 1.6, light = "#C48CFF", ring = "#FFD24A", rings = 1, spin = 1.2 },
	[13] = { colors = { "#FFF6C8", "#FFC83D" }, texture = SPARKLE, rate = 30, size = 0.4, speed = 1.2, lifetime = 1.4, light = "#FFE9A8", ring = "#FFF6C8", rings = 1, spin = 0.8 },
	[14] = { colors = { "#EEF4FF", "#8FA8FF" }, texture = SPARKLE, rate = 30, size = 0.35, speed = 0.9, lifetime = 1.8, light = "#B8C8FF", ring = "#D8DDE8", rings = 2, spin = 1.4 },
	[15] = { colors = { "#FF8AE6", "#8E3FE0" }, texture = SPARKLE, rate = 36, size = 0.45, speed = 1.4, lifetime = 1.6, light = "#E04AB8", ring = "#FFD0F0", rings = 2, spin = 1.8 },
	[16] = { colors = { "#A8FFF5", "#2FF0DC" }, texture = SPARKLE, rate = 48, size = 0.5, speed = 1.6, lifetime = 1.8, light = "#2FF0DC", ring = "#2FF0DC", rings = 3, spin = 2.6 },
}

local plants: { [string]: Spec } = {
	moonflower = { colors = { "#FFF6C8", "#C8B8FF" }, texture = SPARKLE, rate = 14, size = 0.4, speed = 0.6, lifetime = 2, light = "#E8E0FF" },
	crystal_lotus = { colors = { "#D8FBFF", "#4FE8FF" }, texture = SPARKLE, rate = 18, size = 0.45, speed = 0.8, lifetime = 2, light = "#4FE8FF", ring = "#4FE8FF", rings = 1, spin = 0.9 },
	starfruit = { colors = { "#FFF6C8", "#FFD83A" }, texture = SPARKLE, rate = 22, size = 0.5, speed = 1, lifetime = 1.8, light = "#FFD83A", ring = "#FFD83A", rings = 1, spin = 1.2 },
	nebula_orchid = { colors = { "#FF8AD6", "#7AC8FF" }, texture = SMOKE, rate = 14, size = 0.8, speed = 0.4, lifetime = 2.4, light = "#B48CFF", ring = "#B48CFF", rings = 2, spin = 1.0 },
	world_tree = { colors = { "#A8FFF5", "#FFD83A" }, texture = SPARKLE, rate = 34, size = 0.55, speed = 1.2, lifetime = 2.4, light = "#2FF0DC", ring = "#2FF0DC", rings = 2, spin = 0.7 },
}

return {
	rods = rods,
	plants = plants,
	TAG = "AuraSpin", -- CollectionService tag on spinning ring centres
}
