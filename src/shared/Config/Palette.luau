--!strict
-- Project palette (docs/Art Direction.md). Coral is reserved for ripe berries and rabbit ear tips.

local Palette = {
	Meadow = Color3.fromHex("#79BA58"),
	ShadedLeaf = Color3.fromHex("#39735A"),
	Soil = Color3.fromHex("#946343"),
	Water = Color3.fromHex("#64C6C9"),
	Canvas = Color3.fromHex("#FFF1D4"),
	Ink = Color3.fromHex("#253A34"),
	BerryCoral = Color3.fromHex("#ED776C"),
}

-- Derived tones (kept close to the base palette).
Palette.DarkSoil = Palette.Soil:Lerp(Palette.Ink, 0.45)
Palette.Trail = Palette.Soil:Lerp(Palette.Canvas, 0.45)
Palette.Wood = Palette.Soil:Lerp(Palette.Ink, 0.2)
Palette.LightLeaf = Palette.Meadow:Lerp(Palette.ShadedLeaf, 0.35)

-- V6 stud-world material sheet (docs/Art Direction.md).
Palette.Grass = Color3.fromHex("#79D92B")
Palette.GrassLight = Color3.fromHex("#94E83B")
Palette.Dirt = Color3.fromHex("#8C5839")
Palette.Leaves = Color3.fromHex("#42AD28")
Palette.Plank = Color3.fromHex("#C58C48")
Palette.Sky = Color3.fromHex("#39B8F4")
Palette.Gold = Color3.fromHex("#FFC83D")
Palette.Path = Color3.fromHex("#E3C98F")
Palette.Awning = Color3.fromHex("#E8473C")

return table.freeze(Palette)
