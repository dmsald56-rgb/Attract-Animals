--!strict
-- Quality and trait tables (V6 §7). Probabilities are integer per-mille (‰) so rows sum exactly to
-- 1000; cash factors are integer hundredths (100 = 1×). Used by Core/Quality, Core/Traits and
-- Core/Income, and by the UI so previews match the server.

return {
	GRADES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Secret", "Divine" },
	-- Per-draw odds by odds row (Config/Catalog/Biomes.oddsRow of the highest biome unlocked).
	GRADE_ODDS = {
		{ 320, 240, 180, 120, 80, 40, 15, 5 }, -- Meadow–Jungle
		{ 100, 160, 210, 200, 160, 100, 50, 20 }, -- Savanna–Prehistoric
		{ 80, 120, 180, 200, 180, 120, 80, 40 }, -- Enchanted Forest–Celestial
	},
	GRADE_CASH = { 100, 115, 135, 160, 200, 240, 300, 400 },

	-- Guarantees (grade floors; a higher natural result is kept).
	LEGENDARY_GRADE = 5,
	LEGENDARY_BY_CATCH = 6, -- first Legendary-or-better by the 6th lifetime catch
	DIVINE_GRADE = 8,
	DIVINE_ON_STREAK = 12, -- 12th consecutive eligible catch without Divine (from band 11)
	-- First catch ever is a showpiece (owner, 2026-12-02): at least 1 in FIRST_CATCH_ONE_IN on the
	-- collection benchmark. The roll is redrawn from the normal odds (up to FIRST_CATCH_REROLLS
	-- times) until it qualifies, so the first animal varies (an Epic, a Huge, a Shiny…); if none
	-- qualifies, the rarest draw is kept.
	FIRST_CATCH_ONE_IN = 50,
	FIRST_CATCH_REROLLS = 400,

	-- Sizes and mutations are driven by the rod's dice (owner reference tables, 2026-12-02, D-048).
	-- x = log2(luck) where luck = product of the dice values (Core/Dice). `mult` is the money
	-- multiplier shown to players; `cash` is the same in integer hundredths; `scale` = model size.
	SIZES = {
		{ id = "normal", name = "Normal size", mult = 1, scale = 1, cash = 100 },
		{ id = "big", name = "BIG!", mult = 2, scale = 1.5, cash = 200 },
		{ id = "large", name = "LARGE!", mult = 3, scale = 2, cash = 300 },
		{ id = "huge", name = "HUGE!", mult = 5, scale = 2.6, cash = 500 },
		{ id = "massive", name = "MASSIVE!!", mult = 10, scale = 3.4, cash = 1000 },
		{ id = "gigantic", name = "GIGANTIC!!", mult = 20, scale = 4.2, cash = 2000 },
		{ id = "colossal", name = "COLOSSAL!!!", mult = 30, scale = 5, cash = 3000 },
	},
	-- P(size >= Big, Large, Huge, Massive, Gigantic, Colossal) at dice luck x = log2(luck).
	-- Between anchors each tail is interpolated log-linearly; outside them it is clamped.
	-- Rounded from the owner's reference: x = 8.2 is 2 Gold + 1 Normal all 6s, x = 16.6 is
	-- 5 Gold + 1 Normal all 6s, x = 22.5 is the best rod (8 Gold) all 6s.
	SIZE_ANCHORS = {
		{ x = 1, tails = { 0.30, 0.05, 0.010, 0.0020, 0.0004, 0.0001 } },
		{ x = 4, tails = { 0.70, 0.20, 0.060, 0.0100, 0.0020, 0.0008 } },
		{ x = 8.2, tails = { 1, 0.585, 0.170, 0.0353, 0.0073, 0.0020 } },
		{ x = 12.5, tails = { 1, 0.95, 0.30, 0.060, 0.0125, 0.0035 } },
		{ x = 16.6, tails = { 1, 1, 0.767, 0.171, 0.036, 0.010 } },
		{ x = 22.5, tails = { 1, 1, 0.95, 0.40, 0.10, 0.03 } },
	},

	-- Mutations (one per animal, exclusive). `share` = the mutation's part of "any mutation";
	-- shares sum to 1. Saved records keep them in `flags` ({ [id] = true }, at most one).
	FLAGS = {
		{ id = "silver", name = "Silver", mult = 1.5, cash = 150, share = 0.445 },
		{ id = "gold", name = "Gold", mult = 3, cash = 300, share = 0.245 },
		{ id = "ruby", name = "Ruby", mult = 5, cash = 500, share = 0.175 },
		{ id = "rainbow", name = "Rainbow", mult = 10, cash = 1000, share = 0.135 },
	},
	-- P(any mutation) at dice luck x, interpolated linearly, clamped at the ends.
	MUTATION_ANCHORS = {
		{ x = 1, p = 0.15 },
		{ x = 8.2, p = 0.274 },
		{ x = 12.5, p = 0.30 },
		{ x = 16.6, p = 0.38 },
		{ x = 22.5, p = 0.45 },
	},

	-- Lucky Snipe (Robux item, one charge per cast): fixed tables, always a mutation and at least Huge.
	LUCKY = {
		FLAGS = { gold = 0.30, ruby = 0.30, rainbow = 0.40 },
		SIZES = { huge = 0.10, massive = 0.45, gigantic = 0.30, colossal = 0.15 },
	},

	-- Variant rarity badges: rarest qualifying wins. `atMost` = benchmark probability ≤ 1/denominator.
	VARIANT_PROFILE_ODDS_ROW = 3, -- fixed comparison profile: late biome, starter rod, carrot, ordinary draw
	VARIANT_PROFILE_X = 1.9, -- dice luck of that profile: the average log2 of one Normal die (2–6)
	VARIANT_BADGES = {
		{ name = "Showpiece", atMost = 10000 },
		{ name = "Prestige", atMost = 1000 },
		{ name = "Exceptional", atMost = 100 },
		{ name = "Special", atMost = 20 },
	},
	VARIANT_DEFAULT = "Standard",
}
