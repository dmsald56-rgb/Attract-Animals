--!strict
-- Catch: who can be caught, what a catch rolls, and how it is committed to a profile (V6 §6–§8).
-- Pure: every dependency is passed in. `apply` is repeat-safe: a transaction id already in the
-- profile's receipts returns the same animal instead of granting twice.
--
-- Profile fields used (save v3): animals { [id]: record }, nextAnimalId, index { [speciesId]: true },
-- receipts { { txn, animalId } } (last RECEIPTS_KEPT), guarantee, cash, range, rod.equipped.

export type Record = {
	species: string,
	grade: number,
	size: string,
	flags: { [string]: boolean },
	rod: number,
	bait: number,
	caughtAt: number,
	luck: number?,
	lucky: boolean?, -- a Lucky Snipe charge was used (D-048)
	placed: boolean,
	favorite: boolean,
}

export type Deps = {
	BigNum: any,
	NumberFormat: any,
	Quality: any, -- Quality.new(config) api
	Traits: any, -- Traits.new(config) api
	RangeCurve: any, -- RangeCurve.new(...) api
	Dice: any,
	Biomes: any,
	Species: any,
	Gear: any,
	Economy: any,
	Wildlife: any,
	QualityConfig: any?, -- enables the first-catch showpiece rule (FIRST_CATCH_ONE_IN)
	IndexLog: any?, -- IndexLog.new(...) api: records sizes / mutations found per species (C4)
}

local RECEIPTS_KEPT = 50
local UNSEEN_KEPT = 10 -- C2: catches the player hasn't seen yet (shown on the next join)

local Catch = {}

function Catch.new(deps: Deps)
	local B = deps.BigNum
	local api = {}

	function api.bandOf(speciesId: string): number
		local s = deps.Species.byId[speciesId]
		return deps.Biomes.byId[s.biome].band
	end

	function api.highestBand(profile: any): number
		return deps.RangeCurve.bandFor(profile.range)
	end

	-- Can this player cast at this species with this bait? Returns ok, lockedText?
	-- Both conditions are listed when both fail ("Woodland · 120 Range", "Strawberry bait · tier 2").
	function api.eligibility(speciesId: string, highestBand: number, baitTier: number): (boolean, string?)
		local s = deps.Species.byId[speciesId]
		if not s or not s.baitTier then
			return false, "This animal can't be caught yet"
		end
		local reasons = {}
		local band = api.bandOf(speciesId)
		if band > highestBand then
			local biome = deps.Biomes.list[band]
			table.insert(reasons, ("%s · %s Range"):format(biome.name, deps.NumberFormat.short(biome.entry)))
		end
		if baitTier < s.baitTier then
			local bait = deps.Gear.bait[s.baitTier]
			table.insert(reasons, ("%s bait · tier %d"):format(bait.name, bait.tier))
		end
		if #reasons > 0 then
			return false, table.concat(reasons, "  ·  ")
		end
		return true, nil
	end

	function api.bagCount(profile: any): number
		local n = 0
		for _, a in profile.animals do
			if not a.placed then
				n += 1
			end
		end
		return n
	end

	function api.bagFull(profile: any): boolean
		return api.bagCount(profile) >= deps.Wildlife.BAG_MAX
	end

	-- Rolls the rod's dice for luck (D-038), then grade and traits for a cast snapshot.
	-- Returns record, new guarantee state, guaranteed?, and the dice roll (faces, rolls, values,
	-- luck) for the dice animation.
	-- `throwMult` = the THROW! skill check's luck multiplier (D-052: 0.5 / 1 / 2; nil = 1). It
	-- scales the dice luck used for size and mutation; the dice faces themselves are unchanged.
	function api.roll(rng: () -> number, profile: any, speciesId: string, rodTier: number, baitTier: number, now: number, throwMult: number?): (Record, any, string?, any)
		local band = api.highestBand(profile)
		local dice = deps.Dice.roll(rng, rodTier)
		local luck = dice.luck * (if type(throwMult) == "number" and throwMult > 0 then throwMult else 1)
		local effective = deps.Dice.effective(luck)
		local ctx = {
			oddsRow = deps.Biomes.list[band].oddsRow,
			baitTier = baitTier,
			effective = effective,
			divineEligible = band >= deps.Biomes.DIVINE_GUARANTEE_FROM_BAND,
		}
		-- Rarity is fixed per species (owner, 2026-12-02): no grade roll, no grade guarantees; only
		-- size and mutation vary. The guarantee state still counts lifetime catches.
		local _ = ctx
		local g = profile.guarantee or { lifetimeCatches = 0, hadLegendary = false, divineStreak = 0 }
		local fixedGrade = (deps.Species.byId[speciesId] :: any).rarity or 1
		local result = {
			grade = fixedGrade,
			guaranteed = nil :: string?,
			state = { lifetimeCatches = (g.lifetimeCatches or 0) + 1, hadLegendary = g.hadLegendary == true, divineStreak = g.divineStreak or 0 },
		}
		-- Lucky Snipe (Robux charges, D-048): fixed mutation/size tables for this cast.
		local lucky = (tonumber(profile.luckySnipes) or 0) > 0
		local traits = deps.Traits.roll(rng, luck, lucky)
		-- First catch ever: redraw until it is at least 1 in FIRST_CATCH_ONE_IN (owner, 2026-12-02).
		local qc = deps.QualityConfig
		local lifetime = profile.guarantee and profile.guarantee.lifetimeCatches or 0
		if qc and qc.FIRST_CATCH_ONE_IN and lifetime == 0 and not lucky then
			local target = 1 / qc.FIRST_CATCH_ONE_IN
			local best = deps.Traits.benchmark(result.grade, traits.size, traits.flags)
			local tries = 0
			while best > target and tries < (qc.FIRST_CATCH_REROLLS or 0) do
				tries += 1
				local r2 = result -- the grade is fixed; only size and mutation are redrawn
				local t2 = deps.Traits.roll(rng, luck, false)
				local p2 = deps.Traits.benchmark(r2.grade, t2.size, t2.flags)
				if p2 < best then
					result, traits, best = r2, t2, p2
				end
			end
		end
		local record: Record = {
			species = speciesId,
			grade = result.grade,
			size = traits.size,
			flags = traits.flags,
			rod = rodTier,
			bait = baitTier,
			caughtAt = now,
			placed = false,
			favorite = false,
			luck = luck,
			lucky = if lucky then true else nil,
		}
		return record, result.state, result.guaranteed, dice
	end

	-- Commits a rolled catch. Returns ok, reason?, result { animalId, duplicate, firstDiscovery, cash, range, atCap }.
	function api.apply(profile: any, txn: string, record: Record, guaranteeState: any): (boolean, string?, any)
		for _, r in profile.receipts do
			if r.txn == txn then
				return true, nil, { animalId = r.animalId, duplicate = true }
			end
		end
		if api.bagFull(profile) then
			return false, "Your bag is full", nil
		end
		local id = "A" .. profile.nextAnimalId
		profile.nextAnimalId += 1
		profile.animals[id] = record
		if record.lucky and (tonumber(profile.luckySnipes) or 0) > 0 then
			profile.luckySnipes -= 1
		end

		local firstDiscovery = not profile.index[record.species]
		profile.index[record.species] = true
		-- C4 (D-064): the Index variant record (NEW sticker on a first discovery)
		if deps.IndexLog then
			deps.IndexLog.record(profile, record, firstDiscovery)
		end
		local cash = deps.Economy.CATCH_CASH
		if firstDiscovery then
			cash = B.add(cash, deps.Economy.DISCOVERY_CASH)
		end
		profile.cash = B.add(profile.cash, cash)
		local gain = deps.RangeCurve.catchGain(api.bandOf(record.species), record.rod)
		local before = profile.range
		local after, atCap = deps.RangeCurve.apply(before, gain)
		profile.range = after
		profile.guarantee = guaranteeState

		table.insert(profile.receipts, { txn = txn, animalId = id })
		-- C2 (D-059): unseen until the client acknowledges the hatch (AckCatch).
		if type(profile.unseen) == "table" then
			table.insert(profile.unseen, id)
			while #profile.unseen > UNSEEN_KEPT do
				table.remove(profile.unseen, 1)
			end
		end
		while #profile.receipts > RECEIPTS_KEPT do
			table.remove(profile.receipts, 1)
		end
		return true, nil, {
			animalId = id,
			duplicate = false,
			firstDiscovery = firstDiscovery,
			cash = cash,
			range = (B.sub(after, before)) :: string,
			atCap = atCap,
		}
	end

	-- C2: the player saw this catch (or "all"). Returns how many were removed.
	function api.ack(profile: any, animalId: string): number
		if type(profile.unseen) ~= "table" then
			return 0
		end
		if animalId == "all" then
			local n = #profile.unseen
			table.clear(profile.unseen)
			return n
		end
		local i = table.find(profile.unseen, animalId)
		if i then
			table.remove(profile.unseen, i)
			return 1
		end
		return 0
	end

	return api
end

return Catch
