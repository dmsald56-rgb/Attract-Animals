--!strict
return function(t: any, M: any)
	local Biomes, Species, Gear, Dice, B = M.Biomes, M.Species, M.Gear, M.Dice, M.BigNum

	t.test("15 biomes with strictly rising gates ending at 1No", function()
		t.eq(#Biomes.list, 15)
		for i = 2, #Biomes.list do
			t.ok(B.lt(Biomes.list[i - 1].entry, Biomes.list[i].entry), "gate " .. i)
			t.eq(Biomes.list[i].band, i)
		end
		t.eq(Biomes.list[1].entry, "0")
		t.eq(Biomes.RANGE_CAP, B.pow10(30))
		t.eq(Biomes.byId.volcano.entry, "5" .. string.rep("0", 15))
	end)

	t.test("180 species, 12 per biome, unique ids", function()
		t.eq(#Species.list, 180)
		local per = {}
		for _, s in Species.list do
			per[s.biome] = (per[s.biome] or 0) + 1
			t.ok(Biomes.byId[s.biome], "biome of " .. s.id)
		end
		for _, b in Biomes.list do
			t.eq(per[b.id], 12, b.id)
		end
	end)

	t.test("tuned bands have stats and a carrot-compatible species", function()
		for _, biome in { "meadow", "woodland" } do
			local carrot = false
			for _, s in Species.list do
				if s.biome == biome then
					t.ok(s.baseCash and s.baseCash > 0 and s.baseCash % 1 == 0, s.id .. " cash")
					t.ok(s.baitTier and s.baitTier >= 1 and s.baitTier <= #Gear.bait, s.id .. " bait")
					carrot = carrot or s.baitTier == 1
				end
			end
			t.ok(carrot, biome .. " has a carrot species")
		end
		t.eq(Species.byId.chick.baseCash, 2)
	end)

	t.test("16 rods, 15 bait plants, 12 stations, dice match the table", function()
		t.eq(#Gear.rods, 16)
		t.eq(#Gear.bait, 15)
		t.eq(#Gear.stations, 12)
		for i, rod in Gear.rods do
			t.eq(rod.tier, i)
			local d = Dice.forTier(i)
			t.eq(d.gold, rod.gold, rod.name .. " gold")
			t.eq(d.white, rod.white, rod.name .. " white")
			t.ok(B.isCanonical(rod.price))
			if i > 1 then
				t.ok(rod.baseGain > Gear.rods[i - 1].baseGain)
			end
		end
		t.eq(Gear.rods[1].price, "0")
		t.eq(Gear.bait[1].price, "0")
		t.eq(Gear.stations[1].price, "0")
	end)
end
