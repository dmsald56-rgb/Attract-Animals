--!strict
-- Quality: base-grade rolls and guarantees (V6 §7, luck model D-038). Pure: config and the random
-- source are passed in (`rng()` returns [0, 1)). The grade comes from the odds row of the highest
-- biome unlocked; bait moves (bait − 1)% of each grade up one; then luck: the chance of reaching
-- each grade ≥ Uncommon becomes 1 − (1 − p)^E, where E = Dice.effective(luck). Guarantees only
-- raise a floor.

export type Config = {
	GRADES: { string },
	GRADE_ODDS: { { number } },
	LEGENDARY_GRADE: number,
	LEGENDARY_BY_CATCH: number,
	DIVINE_GRADE: number,
	DIVINE_ON_STREAK: number,
}

-- Saved per profile, committed with the catch receipt.
export type GuaranteeState = { lifetimeCatches: number, hadLegendary: boolean, divineStreak: number }

export type RollContext = {
	oddsRow: number, -- from the highest biome unlocked
	baitTier: number,
	effective: number, -- Dice.effective(luck), ≥ 1
	divineEligible: boolean, -- highest biome unlocked ≥ Enchanted Forest
}

export type RollResult = { grade: number, guaranteed: string?, state: GuaranteeState }

local Quality = {}

function Quality.new(config: Config)
	local api = {}
	local top = #config.GRADES

	-- Per-grade probabilities (0–1) after the bait bump, before luck.
	function api.drawOdds(oddsRow: number, baitTier: number): { number }
		local base = config.GRADE_ODDS[oddsRow]
		assert(base, "unknown odds row")
		local q = (baitTier - 1) / 100
		local out = table.create(top, 0)
		for g = 1, top do
			local p = base[g] / 1000
			if g < top then
				out[g] += p * (1 - q)
				out[g + 1] += p * q
			else
				out[g] += p
			end
		end
		return out
	end

	-- P(grade ≥ k) for every k with luck applied (index 1 = 1).
	function api.tails(oddsRow: number, baitTier: number, effective: number): { number }
		local odds = api.drawOdds(oddsRow, baitTier)
		local tails = table.create(top, 0)
		local acc = 0
		for g = top, 1, -1 do
			acc += odds[g]
			tails[g] = acc
		end
		tails[1] = 1
		for g = 2, top do
			tails[g] = math.min(tails[g - 1], 1 - (1 - tails[g]) ^ effective)
		end
		return tails
	end

	function api.chanceAtLeast(oddsRow: number, baitTier: number, effective: number, threshold: number): number
		return api.tails(oddsRow, baitTier, effective)[threshold]
	end

	function api.roll(rng: () -> number, ctx: RollContext, state: GuaranteeState): RollResult
		local tails = api.tails(ctx.oddsRow, ctx.baitTier, math.max(1, ctx.effective))
		local u = rng()
		local grade = 1
		for g = top, 2, -1 do
			if u < tails[g] then
				grade = g
				break
			end
		end

		local catchNumber = state.lifetimeCatches + 1
		local guaranteed: string? = nil
		if not state.hadLegendary and catchNumber >= config.LEGENDARY_BY_CATCH and grade < config.LEGENDARY_GRADE then
			grade = config.LEGENDARY_GRADE
			guaranteed = "legendary"
		end
		local streak = state.divineStreak
		if ctx.divineEligible and streak + 1 >= config.DIVINE_ON_STREAK and grade < config.DIVINE_GRADE then
			grade = config.DIVINE_GRADE
			guaranteed = "divine"
		end
		if ctx.divineEligible then
			streak = if grade == config.DIVINE_GRADE then 0 else streak + 1
		end
		return {
			grade = grade,
			guaranteed = guaranteed,
			state = {
				lifetimeCatches = catchNumber,
				hadLegendary = state.hadLegendary or grade >= config.LEGENDARY_GRADE,
				divineStreak = streak,
			},
		}
	end

	return api
end

return Quality
