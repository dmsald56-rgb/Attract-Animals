--!strict
-- Rods, permanent bait plants and personal training stations (V6 §11). Prices are exact decimal
-- strings ("0" = free). Rod dice come from Core/Dice (one function for shop, HUD, reveal, tests);
-- `gold`/`white` here are the brief's table, kept so a test proves the formula matches it.

local function e(lead: string, zeros: number): string
	return lead .. string.rep("0", zeros)
end

export type Rod = { tier: number, id: string, name: string, gold: number, white: number, price: string, baseGain: number }
export type Bait = { tier: number, id: string, name: string, price: string, icon: string }
export type Station = { tier: number, id: string, name: string, multiplier: number, price: string }

local rods: { Rod } = {
	{ tier = 1, id = "twig_caster", name = "Twig Caster", gold = 0, white = 1, price = "0", baseGain = 1 },
	{ tier = 2, id = "bamboo_rod", name = "Bamboo Rod", gold = 1, white = 0, price = "250", baseGain = 2 },
	{ tier = 3, id = "vine_caster", name = "Vine Caster", gold = 1, white = 1, price = e("1", 3), baseGain = 3 },
	{ tier = 4, id = "woodland_rod", name = "Woodland Rod", gold = 2, white = 0, price = e("4", 3), baseGain = 5 },
	{ tier = 5, id = "iron_caster", name = "Iron Caster", gold = 2, white = 1, price = e("1", 4), baseGain = 8 },
	{ tier = 6, id = "golden_rod", name = "Golden Rod", gold = 3, white = 0, price = e("3", 4), baseGain = 12 },
	{ tier = 7, id = "frost_rod", name = "Frost Rod", gold = 3, white = 1, price = e("1", 5), baseGain = 20 },
	{ tier = 8, id = "crystal_caster", name = "Crystal Caster", gold = 4, white = 0, price = e("3", 5), baseGain = 35 },
	{ tier = 9, id = "magma_rod", name = "Magma Rod", gold = 4, white = 1, price = e("1", 6), baseGain = 60 },
	{ tier = 10, id = "dragon_rod", name = "Dragon Rod", gold = 5, white = 0, price = e("3", 6), baseGain = 100 },
	{ tier = 11, id = "void_caster", name = "Void Caster", gold = 5, white = 1, price = e("1", 7), baseGain = 175 },
	{ tier = 12, id = "galaxy_rod", name = "Galaxy Rod", gold = 6, white = 0, price = e("3", 7), baseGain = 300 },
	{ tier = 13, id = "divine_rod", name = "Divine Rod", gold = 6, white = 1, price = e("1", 8), baseGain = 500 },
	{ tier = 14, id = "celestial_rod", name = "Celestial Rod", gold = 7, white = 0, price = e("3", 8), baseGain = 800 },
	{ tier = 15, id = "cosmic_rod", name = "Cosmic Rod", gold = 7, white = 1, price = e("1", 9), baseGain = 1200 },
	{ tier = 16, id = "infinity_rod", name = "Infinity Rod", gold = 8, white = 0, price = e("3", 9), baseGain = 2000 },
}

local bait: { Bait } = {
	{ tier = 1, id = "carrot", name = "Carrot", price = "0", icon = "🥕" },
	{ tier = 2, id = "strawberry", name = "Strawberry", price = "250", icon = "🍓" },
	{ tier = 3, id = "blueberry", name = "Blueberry", price = e("1", 3), icon = "🫐" },
	{ tier = 4, id = "sunflower", name = "Sunflower", price = e("4", 3), icon = "🌻" },
	{ tier = 5, id = "bamboo", name = "Bamboo", price = e("15", 3), icon = "🎍" },
	{ tier = 6, id = "golden_apple", name = "Golden Apple", price = e("6", 4), icon = "🍏" },
	{ tier = 7, id = "frostberry", name = "Frostberry", price = e("25", 4), icon = "❄️" },
	{ tier = 8, id = "coral_bloom", name = "Coral Bloom", price = e("1", 6), icon = "🪸" },
	{ tier = 9, id = "ember_pepper", name = "Ember Pepper", price = e("4", 6), icon = "🌶️" },
	{ tier = 10, id = "ancient_fern", name = "Ancient Fern", price = e("15", 6), icon = "🌿" },
	{ tier = 11, id = "moonflower", name = "Moonflower", price = e("6", 7), icon = "🌙" },
	{ tier = 12, id = "crystal_lotus", name = "Crystal Lotus", price = e("25", 7), icon = "🪷" },
	{ tier = 13, id = "starfruit", name = "Starfruit", price = e("1", 9), icon = "⭐" },
	{ tier = 14, id = "nebula_orchid", name = "Nebula Orchid", price = e("4", 9), icon = "🌌" },
	{ tier = 15, id = "world_tree", name = "World Tree", price = e("15", 9), icon = "🌳" },
}

local stations: { Station } = {
	{ tier = 1, id = "wooden", name = "Wooden", multiplier = 1, price = "0" },
	{ tier = 2, id = "stone", name = "Stone", multiplier = 2, price = "500" },
	{ tier = 3, id = "copper", name = "Copper", multiplier = 5, price = "2500" },
	{ tier = 4, id = "iron", name = "Iron", multiplier = 10, price = e("1", 4) },
	{ tier = 5, id = "golden", name = "Golden", multiplier = 25, price = e("5", 4) },
	{ tier = 6, id = "diamond", name = "Diamond", multiplier = 50, price = e("25", 4) },
	{ tier = 7, id = "emerald", name = "Emerald", multiplier = 100, price = e("1", 6) },
	{ tier = 8, id = "obsidian", name = "Obsidian", multiplier = 250, price = e("5", 6) },
	{ tier = 9, id = "magma", name = "Magma", multiplier = 500, price = e("25", 6) },
	{ tier = 10, id = "crystal", name = "Crystal", multiplier = 1000, price = e("1", 8) },
	{ tier = 11, id = "galaxy", name = "Galaxy", multiplier = 5000, price = e("1", 9) },
	{ tier = 12, id = "celestial", name = "Celestial", multiplier = 10000, price = e("1", 10) },
}

return {
	rods = rods,
	bait = bait,
	stations = stations,
}
