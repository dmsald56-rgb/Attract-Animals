--!strict
-- Dice: rod tier → dice, and the luck roll (owner rules, 2026-12-02, D-038). Pure, no requires.
-- Tier n (1–16): gold = floor(n/2), white = n mod 2 (V6 counts). Display order is gold first.
-- Luck roll: every die rolls 2–6; a gold die adds +1 to its roll; luck = product of the values.
-- Example (3 gold + 1 white, rolls 4, 6, 2, 2): 5 × 7 × 3 × 2 = ×210.
-- Effective luck E = 1 + log2(luck) × scale: rare outcomes are rolled E times (see Quality/Traits),
-- so big luck is strong without making every catch a maximum.

local Dice = {}

Dice.MAX_TIER = 16
Dice.MIN_ROLL = 2
Dice.MAX_ROLL = 6
Dice.GOLD_BONUS = 1
Dice.EFFECTIVE_SCALE = 0.5

export type DiceSet = { gold: number, white: number, faces: { string } }
export type LuckRoll = { faces: { string }, rolls: { number }, values: { number }, luck: number }

function Dice.forTier(tier: number): DiceSet
	assert(type(tier) == "number" and tier % 1 == 0 and tier >= 1 and tier <= Dice.MAX_TIER, "rod tier must be 1–16")
	local gold = tier // 2
	local white = tier % 2
	local faces = {}
	for _ = 1, gold do
		table.insert(faces, "gold")
	end
	for _ = 1, white do
		table.insert(faces, "white")
	end
	return { gold = gold, white = white, faces = faces }
end

-- Luck from given rolls (used by the roll below and by tests / the UI preview).
function Dice.luckOf(faces: { string }, rolls: { number }): (number, { number })
	local luck = 1
	local values = {}
	for i, face in faces do
		local v = rolls[i] + (if face == "gold" then Dice.GOLD_BONUS else 0)
		values[i] = v
		luck *= v
	end
	return luck, values
end

-- Possible values of each die of a tier (for the chances panel: Traits.average).
function Dice.valueLists(tier: number): { { number } }
	local lists = {}
	for _, face in Dice.forTier(tier).faces do
		local bonus = if face == "gold" then Dice.GOLD_BONUS else 0
		local values = {}
		for r = Dice.MIN_ROLL, Dice.MAX_ROLL do
			table.insert(values, r + bonus)
		end
		table.insert(lists, values)
	end
	return lists
end

-- Luck of the best roll (every die shows MAX_ROLL).
function Dice.bestLuck(tier: number): number
	local faces = Dice.forTier(tier).faces
	local rolls = table.create(#faces, Dice.MAX_ROLL)
	return (Dice.luckOf(faces, rolls))
end

-- Rolls every die of the rod. `rng()` returns [0, 1).
function Dice.roll(rng: () -> number, tier: number): LuckRoll
	local faces = Dice.forTier(tier).faces
	local rolls = {}
	for i = 1, #faces do
		rolls[i] = Dice.MIN_ROLL + math.floor(rng() * (Dice.MAX_ROLL - Dice.MIN_ROLL + 1))
	end
	local luck, values = Dice.luckOf(faces, rolls)
	return { faces = faces, rolls = rolls, values = values, luck = luck }
end

-- How many times a rare outcome is effectively rolled with this luck (≥ 1).
function Dice.effective(luck: number): number
	if luck <= 1 then
		return 1
	end
	return 1 + math.log(luck, 2) * Dice.EFFECTIVE_SCALE
end

return Dice
