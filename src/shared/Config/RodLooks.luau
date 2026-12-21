--!strict
-- Colours of the held rod stand-in per tier (from the Blender item models' palettes, tools/
-- item_models.py). The held rod is built from parts until the owner uploads the FBX meshes
-- (assets/export/items/rods, docs/Asset Registry.md); then MeshParts replace these parts.

export type Look = { shaft: string, accent: string, grip: string, reel: string, tip: string, glowTip: boolean? }

local looks: { Look } = {
	{ shaft = "#8A5530", accent = "#5CC23E", grip = "#DCBD8C", reel = "#C58C48", tip = "#6B3E20" }, -- Twig Caster
	{ shaft = "#6CC43F", accent = "#D8EEA8", grip = "#3A2A1E", reel = "#4FAE36", tip = "#D8EEA8" }, -- Bamboo Rod
	{ shaft = "#B07A44", accent = "#3F9A2C", grip = "#E0C79A", reel = "#C8955A", tip = "#8F5F32" }, -- Vine Caster
	{ shaft = "#4A3322", accent = "#6FAE3A", grip = "#33231A", reel = "#A8743F", tip = "#FFB02E" }, -- Woodland Rod
	{ shaft = "#4A4F58", accent = "#D8DDE4", grip = "#24272C", reel = "#D8DDE4", tip = "#D8DDE4" }, -- Iron Caster
	{ shaft = "#E6A10E", accent = "#FFD95A", grip = "#2A2420", reel = "#FFC21A", tip = "#FFF3B0", glowTip = true }, -- Golden Rod
	{ shaft = "#8FD0FF", accent = "#FFFFFF", grip = "#2C3E5C", reel = "#C8ECFF", tip = "#A8F4FF", glowTip = true }, -- Frost Rod
	{ shaft = "#7A3FD1", accent = "#C08CFF", grip = "#2A1C40", reel = "#9A66E8", tip = "#E2C8FF", glowTip = true }, -- Crystal Caster
	{ shaft = "#2B2B2E", accent = "#FF6A1A", grip = "#1C1C1F", reel = "#45454A", tip = "#FFB03A", glowTip = true }, -- Magma Rod
	{ shaft = "#C81E2C", accent = "#FF8A3A", grip = "#3A1418", reel = "#E8424A", tip = "#FFD83A", glowTip = true }, -- Dragon Rod
	{ shaft = "#18141F", accent = "#A04DFF", grip = "#0F0C14", reel = "#2E2638", tip = "#D2A8FF", glowTip = true }, -- Void Caster
	{ shaft = "#1C2A5C", accent = "#FFD24A", grip = "#14204A", reel = "#2A3C7A", tip = "#FFF3C8", glowTip = true }, -- Galaxy Rod
	{ shaft = "#F6F0E0", accent = "#FFC83D", grip = "#E0D4B8", reel = "#FFC83D", tip = "#FFF6C8", glowTip = true }, -- Divine Rod
	{ shaft = "#1A2050", accent = "#D8DDE8", grip = "#10153A", reel = "#28306E", tip = "#EEF4FF", glowTip = true }, -- Celestial Rod
	{ shaft = "#C0309A", accent = "#8E3FE0", grip = "#2A1238", reel = "#E04AB8", tip = "#FFF0FA", glowTip = true }, -- Cosmic Rod
	{ shaft = "#30353E", accent = "#2FF0DC", grip = "#1F2329", reel = "#454C57", tip = "#A8FFF5", glowTip = true }, -- Infinity Rod
}

return looks
