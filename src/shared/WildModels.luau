--!strict
-- WildModels: graybox animals from Roblox primitives (no asset ids), chunky stud-voxel style:
-- body block, separate cube head, square eyes, species traits (tall rabbit ears, beaks, horns).
-- Parts are named so the client can animate them: Body, Head, Ear*, Leg*. Pivot = feet centre,
-- facing -Z (LookVector). Replaced by lihfolk-stud-voxel models in the art pass.

local WildModels = {}

type Look = { color: string, accent: string?, kind: string, scale: number, ear: number?, beak: string?, horns: boolean? }

local LOOKS: { [string]: Look } = {
	chick = { color = "#FFD83A", kind = "bird", scale = 0.8, beak = "#FF8A1F" },
	rabbit = { color = "#B88A62", accent = "#F2E3D0", kind = "quad", scale = 0.9, ear = 2.2 },
	mouse = { color = "#9A9AA6", accent = "#F2B8C6", kind = "quad", scale = 0.6, ear = 0.6 },
	duck = { color = "#F4F4F4", kind = "bird", scale = 1, beak = "#FFB21F" },
	sheep = { color = "#F7F2E6", accent = "#3A3333", kind = "quad", scale = 1.3, ear = 0.4 },
	cow = { color = "#F7F7F7", accent = "#2B2B2B", kind = "quad", scale = 1.7, ear = 0.4, horns = true },
	pig = { color = "#F5A5B8", kind = "quad", scale = 1.2, ear = 0.5 },
	goat = { color = "#E3D3B5", kind = "quad", scale = 1.2, ear = 0.5, horns = true },
	pony = { color = "#A8693E", accent = "#4A2E1D", kind = "quad", scale = 1.6, ear = 0.6 },
	goose = { color = "#EDEDED", kind = "bird", scale = 1.2, beak = "#FF8A1F" },
	hedgehog = { color = "#8A6243", accent = "#E8CFA8", kind = "quad", scale = 0.7, ear = 0.3 },
	alpaca = { color = "#F2E4C8", kind = "quad", scale = 1.5, ear = 0.8 },
	fox = { color = "#F07A26", accent = "#FFFFFF", kind = "quad", scale = 1, ear = 0.9 },
	squirrel = { color = "#B0582E", kind = "quad", scale = 0.7, ear = 0.7 },
	raccoon = { color = "#8C8C94", accent = "#2B2B2B", kind = "quad", scale = 1, ear = 0.6 },
	deer = { color = "#C08A55", accent = "#F2E3D0", kind = "quad", scale = 1.6, ear = 0.6, horns = true },
	owl = { color = "#8A6243", accent = "#E8CFA8", kind = "bird", scale = 1, beak = "#FFB21F" },
	badger = { color = "#7A7A80", accent = "#FFFFFF", kind = "quad", scale = 1, ear = 0.3 },
	skunk = { color = "#232326", accent = "#FFFFFF", kind = "quad", scale = 0.9, ear = 0.4 },
	beaver = { color = "#7A4E2E", kind = "quad", scale = 1, ear = 0.3 },
	wolf = { color = "#8E949C", accent = "#E6E6E6", kind = "quad", scale = 1.4, ear = 0.9 },
	bear = { color = "#5E3B22", accent = "#C9A27A", kind = "quad", scale = 2, ear = 0.6 },
	lynx = { color = "#C9A26B", kind = "quad", scale = 1.2, ear = 1 },
	moose = { color = "#4A3121", kind = "quad", scale = 2.2, ear = 0.6, horns = true },
}
local FALLBACK: Look = { color = "#C8C8C8", kind = "quad", scale = 1, ear = 0.5 }

local function block(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs -- stud world (built-in studs, no asset ids)
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = model
end

-- Main and accent colours of a species (the hatch egg is tinted with them).
function WildModels.colorsOf(speciesId: string): (Color3, Color3)
	local look = LOOKS[speciesId] or FALLBACK
	local main = Color3.fromHex(look.color)
	return main, Color3.fromHex(look.accent or look.beak or look.color)
end

-- Built at the origin facing -Z; the caller pivots it into place each frame.
function WildModels.build(speciesId: string): (Model, number)
	local look = LOOKS[speciesId] or FALLBACK
	local s = look.scale
	local main = Color3.fromHex(look.color)
	local accent = Color3.fromHex(look.accent or look.color):Lerp(main, 0.15)
	local model = Instance.new("Model")
	model.Name = speciesId
	local height: number
	if look.kind == "bird" then
		local bodyH = 1.6 * s
		block(model, "Body", Vector3.new(1.8, bodyH, 1.8) * Vector3.new(s, 1, s), CFrame.new(0, 0.5 * s + bodyH / 2, 0), main)
		local headY = 0.5 * s + bodyH + 0.55 * s
		block(model, "Head", Vector3.new(1.2, 1.1, 1.2) * s, CFrame.new(0, headY, -0.3 * s), main)
		block(model, "Beak", Vector3.new(0.6, 0.35, 0.6) * s, CFrame.new(0, headY - 0.1 * s, -1.05 * s), Color3.fromHex(look.beak or "#FF8A1F"))
		for _, side in { -1, 1 } do
			block(model, if side < 0 then "LegL" else "LegR", Vector3.new(0.3, 0.55, 0.3) * s, CFrame.new(side * 0.45 * s, 0.27 * s, 0), Color3.fromHex(look.beak or "#FF8A1F"))
			block(model, "Eye", Vector3.new(0.22, 0.28, 0.06) * s, CFrame.new(side * 0.3 * s, headY + 0.15 * s, -0.92 * s), Color3.new(0.05, 0.05, 0.05))
		end
		height = headY + 0.6 * s
	else
		local legH = 0.8 * s
		local bodyH = 1.2 * s
		local bodyL = 2.2 * s
		block(model, "Body", Vector3.new(1.4 * s, bodyH, bodyL), CFrame.new(0, legH + bodyH / 2, 0), main)
		block(model, "Belly", Vector3.new(1.0 * s, 0.3 * s, bodyL * 0.7), CFrame.new(0, legH + 0.1 * s, 0), accent)
		local headY = legH + bodyH + 0.35 * s
		local headZ = -bodyL / 2 - 0.2 * s
		block(model, "Head", Vector3.new(1.1, 1.0, 1.0) * s, CFrame.new(0, headY, headZ), main)
		block(model, "Muzzle", Vector3.new(0.6, 0.4, 0.3) * s, CFrame.new(0, headY - 0.2 * s, headZ - 0.6 * s), accent)
		for i, pos in { { -0.45, -0.7 }, { 0.45, -0.7 }, { -0.45, 0.7 }, { 0.45, 0.7 } } do
			block(model, "Leg" .. i, Vector3.new(0.4 * s, legH, 0.4 * s), CFrame.new(pos[1] * s, legH / 2, pos[2] * s), main:Lerp(Color3.new(0, 0, 0), 0.15))
		end
		for _, side in { -1, 1 } do
			block(model, "Eye", Vector3.new(0.2, 0.26, 0.06) * s, CFrame.new(side * 0.28 * s, headY + 0.15 * s, headZ - 0.53 * s), Color3.new(0.05, 0.05, 0.05))
			local ear = (look.ear or 0.5) * s
			block(model, if side < 0 then "EarL" else "EarR", Vector3.new(0.3 * s, ear, 0.25 * s), CFrame.new(side * 0.3 * s, headY + 0.5 * s + ear / 2, headZ + 0.1 * s), main)
			if look.horns then
				block(model, "Horn", Vector3.new(0.2, 0.6, 0.2) * s, CFrame.new(side * 0.5 * s, headY + 0.75 * s, headZ), Color3.fromHex("#E8DCC0"))
			end
		end
		block(model, "Tail", Vector3.new(0.35, 0.35, 0.5) * s, CFrame.new(0, legH + bodyH * 0.7, bodyL / 2 + 0.2 * s), accent)
		height = headY + 0.5 * s + (look.ear or 0.5) * s
	end
	model.WorldPivot = CFrame.new()
	return model, height
end

return WildModels
